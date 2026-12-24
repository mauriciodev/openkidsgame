# Architecture

## Framework

**Godot 4.7, GDScript, Compatibility renderer.** The games are the heart of
the app, and Godot has animation, particles, physics and a visual editor built
in. The Compatibility renderer suits 2D games on older, cheaper devices.

Flutter + Flame was the main alternative. It offers more ready-made app UI, but
this app has only a few such screens.

## Structure

```text
core/       shared by everything: registry, navigation, game frame, theme
hub/        home screen and its game cards
games/      one folder per game, including its art
i18n/       strings.csv, one column per language
tests/      run_tests.tscn
```

## How the app expands

Each game describes itself in a `GameDefinition` resource, and
`core/game_registry.gd` lists them. The home screen draws one card per entry.

`Navigator` opens a game inside `core/game_frame.tscn`, which supplies the
title and exit button. The game fills the space below. On the web it also keeps
the address in step, so every game has a link made from its id, such as
`#jigsaw`. Changing a game's id breaks links people have shared.

1. `hub/` never mentions a specific game.
2. A game uses `core/`, never `hub/` or another game.

`category` and `min_age` are stored for future filters. Nothing uses them yet.

## Screen sizes

- The base size is 720x720 with `canvas_items` stretch and `expand` aspect. The
  shorter side is always 720 units and the longer side grows, so portrait and
  landscape both work.
- The home screen picks 2 to 6 columns from the available width.
- `SafeArea` keeps content away from notches and rounded corners.
- Games must lay themselves out again when their `resized` signal fires.

## UI rules for kids

- Main touch targets are at least 120 units.
- Pictures and spoken audio come first; text is support.
- Mistakes get gentle feedback, with no harsh sounds or lost progress.
- Never use color as the only cue.
- Settings and any external link sit behind a parental gate.

## Privacy

Progress stays on the device, with no accounts or analytics. Before release,
check the current Google Play Families policy, Apple Kids Category rules, and
children's privacy law in the launch countries (such as COPPA, GDPR and LGPD).
