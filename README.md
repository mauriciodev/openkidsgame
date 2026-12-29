# Open Kids Game

A mobile app that brings many small kids' games together in one place, like a
games website, but built for phones and tablets.

**Status:** early. The home screen and seven games work: Party Path (a
storytelling board game for 1 to 4 people), memory match, pop the balloons, a
jigsaw, a piano with songs to follow, finding an animal in a crowd, and
building an animal from its parts.

## Goals

- One home screen where kids pick a game by picture, not by reading.
- Adding a game should not require changing the home screen.
- Games work offline.
- Safe for kids: no ads, tracking or external links in the kids' area.

## Running it

Built with [Godot](https://godotengine.org) 4.7.2 (standard version, GDScript).

```bash
godot --path . --import                              # once after cloning
godot --path .                                       # play
godot --path . --editor                              # open the editor
godot --headless --path . res://tests/run_tests.tscn # run the tests
```

### Web version

Needs Godot's 4.7.2 `web_nothreads` export templates. The check also needs
[uv](https://docs.astral.sh/uv/) and Chromium or Chrome.

```bash
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
uv run python -m http.server 8000 --directory build/web # play at localhost:8000
uv run tools/web_check.py # click through it, screenshots in build/web_check
```

### Publishing to GitHub Pages

The build happens on your computer. Pushing it makes GitHub publish it.

```bash
uv run tools/build_pages.py # test, build and commit to the gh-pages branch
git push origin gh-pages    # publish
```

You stay on your current branch throughout. After the first push, open the
repository's **Settings > Pages**, choose **Deploy from a branch**, and select
`gh-pages` and `/ (root)`.

### On a phone or tablet

The website can be installed from the browser's menu with **Add to Home
Screen**. It then opens full screen from its own icon. In a browser, the button
beside the sound button fills the screen, where the browser allows it.

After the first visit the published site also works offline. When a new version
is out, the game downloads it in the background and changes to it on the home
screen, never during a game.

### Playing the piano from a keyboard

`A S D F G H J K` are the white keys, and `W E T Y U` the black ones above them.

### Links to each game

On the web, add `#` and the game's id to the address to open it directly:
`#party_path`, `#memory`, `#balloons`, `#jigsaw`, `#piano`, `#find_animal` or
`#build_animal`.
The browser's back button returns to the previous screen.

### Which version is running?

The bottom of the home screen shows the date and id of the commit the build was
made from. A `+` means it included uncommitted changes, and `dev` means the game
is running straight from the source.

Python is only for development tools. Add packages with `uv add`, not `pip`.

## Documentation

- [Architecture](docs/ARCHITECTURE.md): framework choice, structure, UI rules
- [Adding a game](docs/ADDING_A_GAME.md): the steps, plus preparing art
- [Roadmap](docs/ROADMAP.md): what gets built, in order

## License

[MIT](LICENSE)
