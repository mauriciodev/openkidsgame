"""Build the web version on this computer and publish it to GitHub Pages.

    uv run tools/deploy_pages.py --dry-run   build everything, publish nothing
    uv run tools/deploy_pages.py             build and publish

The gh-pages branch holds one commit that is replaced on every deploy, so old
copies of the engine don't pile up. No other branch is touched.
"""

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "pages"
BRANCH = "gh-pages"


def run(*command, **options):
    subprocess.run(command, cwd=ROOT, check=True, **options)


def git(*arguments, **variables):
    result = subprocess.run(
        ["git", *arguments], cwd=ROOT, check=True, text=True, stdout=subprocess.PIPE,
        env=os.environ | variables,
    )
    return result.stdout.strip()


def build():
    run("godot", "--headless", "--path", ".", "--import", stdout=subprocess.DEVNULL)
    run("godot", "--headless", "--path", ".", "res://tests/run_tests.tscn", timeout=120)
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    # Keeps Godot from importing the exported files into the project.
    (ROOT / "build" / ".gdignore").touch()
    run(
        "godot", "--headless", "--path", ".",
        "--export-release", "Web", str(OUT / "index.html"),
        stdout=subprocess.DEVNULL,
    )
    for name in ("index.html", "index.js", "index.wasm", "index.pck"):
        if not (OUT / name).is_file():
            sys.exit(f"The export did not create {name}.")
    # Tells GitHub Pages to serve the files as they are.
    (OUT / ".nojekyll").touch()


def commit_build():
    """Store the build as a commit without parents, leaving the user's files and index alone."""
    source = git("rev-parse", "--short", "HEAD")
    with tempfile.TemporaryDirectory() as folder:
        variables = {
            "GIT_DIR": git("rev-parse", "--absolute-git-dir"),
            "GIT_WORK_TREE": str(OUT),
            "GIT_INDEX_FILE": str(Path(folder) / "index"),
        }
        git("-C", str(OUT), "add", "--all", "--force", ".", **variables)
        tree = git("write-tree", **variables)
    return git("commit-tree", tree, "-m", f"Deploy web build of {source}")


def main():
    parser = argparse.ArgumentParser(description="Build and publish to GitHub Pages.")
    parser.add_argument("--dry-run", action="store_true", help="build, but publish nothing")
    options = parser.parse_args()

    if not options.dry_run and git("status", "--porcelain"):
        sys.exit("Commit your changes first, so the site matches a known version.")
    build()
    commit = commit_build()
    print(git("ls-tree", "-r", "-l", commit))
    if options.dry_run:
        print(f"Dry run: built commit {commit[:7]}, nothing published.")
        return
    run("git", "push", "--force", "origin", f"{commit}:refs/heads/{BRANCH}")
    print(f"Published to {BRANCH}. The site can take a few minutes to update.")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(f"Failed: {' '.join(map(str, error.cmd))}")
