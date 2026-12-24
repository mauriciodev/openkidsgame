# Instructions for coding agents

Open Kids Game is a collection of small kids' games in one app, made with Godot
4.7.2 and GDScript. Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) before
changing the structure, and [docs/ADDING_A_GAME.md](docs/ADDING_A_GAME.md)
before adding a game.

## Commands

Run these from the project folder.

```bash
godot --headless --path . --import                   # after a clone, or after adding or moving files
godot --path .                                       # play (--language pt_BR for Portuguese)
godot --headless --path . res://tests/run_tests.tscn # tests

# Check the web version in a browser, with screenshots in build/web_check/
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
uv run tools/web_check.py
```

If titles show up as keys like `APP_TITLE`, or cards are missing, run the import.

## When the work is done

1. Run the tests. For visual changes, also run the web check and look at the
   screenshots, in portrait and landscape.
2. Update the README and docs if they no longer match.
3. Commit to `main`.
4. **Always build the page:** `uv run tools/build_pages.py`. It needs a clean
   working tree and commits the site to the local `gh-pages` branch.
5. Don't push. Tell the user it's ready: `git push origin main gh-pages`.

## Git

- Work on `main`. Run `git branch --show-current` before editing: the user may
  have left the folder on `gh-pages` after publishing. If so, and there are no
  changes there, switch back to `main`.
- Never switch to `gh-pages` or edit it by hand.
- Check `git status` before committing, and leave out files you don't recognize.
- One commit per finished change, with a short message such as "Add balloon
  popping game".
- Commit the `.import` and `.uid` files that Godot creates.

## Rules

- The repository and website are public. Never add names or details of real
  people, especially children.
- Every text goes in `i18n/strings.csv`, in English and Brazilian Portuguese.
- Games must work without reading where possible, with large touch targets and
  no harsh failure.
- No ads, tracking or external links.
- Draw art as SVG in the style of `core/art/animals/`: flat colors, thick dark
  outlines. Jigsaw pictures are the exception: detailed generated scenes, as JPG.
- Python is only for tools. Manage it with `uv` (`uv add`, `uv run`), not `pip`.
