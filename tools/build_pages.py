"""Build the web version and commit it to the local gh-pages branch.

    uv run tools/build_pages.py
    git push origin gh-pages

Nothing is published until you push. GitHub Pages then deploys the branch.
Your current branch and files are left alone.
"""

import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build" / "pages"
BRANCH = "gh-pages"


def godot(*arguments, **options):
    command = ["godot", "--headless", "--path", ".", *arguments]
    subprocess.run(command, cwd=ROOT, check=True, timeout=300, **options)


def git(*arguments, **variables):
    result = subprocess.run(
        ["git", *arguments], cwd=ROOT, check=True, text=True, stdout=subprocess.PIPE,
        env=os.environ | variables,
    )
    return result.stdout.strip()


def find_commit(ref):
    """The commit a ref points to, or an empty string if it doesn't exist."""
    return git("for-each-ref", "--format=%(objectname)", ref)


def build():
    godot("--import", stdout=subprocess.DEVNULL)
    godot("res://tests/run_tests.tscn")
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    # Keeps Godot from importing the exported files into the project.
    (ROOT / "build" / ".gdignore").touch()
    godot("--export-release", "Web", str(OUT / "index.html"), stdout=subprocess.DEVNULL)
    for name in ("index.html", "index.js", "index.wasm", "index.pck"):
        if not (OUT / name).is_file():
            sys.exit(f"The export did not create {name}.")
    finish_service_worker(OUT)
    # Tells GitHub Pages to serve the files as they are.
    (OUT / ".nojekyll").touch()
    # Keeps local files like .godot/ and .venv/ ignored if someone switches to the branch.
    shutil.copy(ROOT / ".gitignore", OUT)


def finish_service_worker(folder):
    """Adjust the script that keeps the game in the browser for offline play."""
    worker = folder / "index.service.worker.js"
    code = worker.read_text()
    digest = hashlib.sha256()
    for path in sorted(folder.iterdir()):
        if path != worker:
            digest.update(path.name.encode() + path.read_bytes())
    changes = (
        # Godot's version is random. This one changes only when the game does.
        (r"const CACHE_VERSION = '[^']*'", f"const CACHE_VERSION = '{digest.hexdigest()[:16]}'"),
        # Keep every file, so the game works offline after the first visit and an
        # update is complete before it replaces the old version. Ask the server
        # instead of trusting the browser's recent copies, or an update could
        # keep files from the version before it.
        (r"cache\.addAll\(CACHED_FILES\)",
         "cache.addAll(FULL_CACHE.map((name) => new Request(name, { cache: 'no-cache' })))"),
        (r"self\.fetch\(event\.request\)", "self.fetch(event.request, { cache: 'no-cache' })"),
    )
    for pattern, replacement in changes:
        code, count = re.subn(pattern, replacement, code)
        if count != 1:
            sys.exit(f"Godot's service worker has changed: {pattern} was found {count} times.")
    worker.write_text(code)


def store_build():
    """Store the build in git through a temporary index, and return its tree."""
    with tempfile.TemporaryDirectory() as folder:
        variables = {
            "GIT_DIR": git("rev-parse", "--absolute-git-dir"),
            "GIT_WORK_TREE": str(OUT),
            "GIT_INDEX_FILE": str(Path(folder) / "index"),
        }
        git("-C", str(OUT), "add", "--all", "--force", ".", **variables)
        return git("write-tree", **variables)


def main():
    if git("branch", "--show-current") == BRANCH:
        sys.exit(f"Switch to main first; {BRANCH} only holds the built site.")
    if git("status", "--porcelain"):
        sys.exit("Commit your changes first, so the site matches a known version.")
    source = git("rev-parse", "--short", "HEAD")
    build()

    tree = store_build()
    local = find_commit(f"refs/heads/{BRANCH}")
    parent = local or find_commit(f"refs/remotes/origin/{BRANCH}")
    if parent and git("rev-parse", f"{parent}^{{tree}}") == tree:
        if not local:
            git("update-ref", f"refs/heads/{BRANCH}", parent, "")
        print(f"The build is the same as the last one on {BRANCH}. Nothing to commit.")
        return
    parents = ["-p", parent] if parent else []
    commit = git("commit-tree", tree, *parents, "-m", f"Web build of {source}")
    git("update-ref", f"refs/heads/{BRANCH}", commit, local)
    print(f"Committed the web build of {source} to {BRANCH}. To publish it:")
    print(f"  git push origin {BRANCH}")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as error:
        sys.exit(f"Failed: {' '.join(map(str, error.cmd))}")
