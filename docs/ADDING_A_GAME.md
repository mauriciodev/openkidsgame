# Adding a game

Use `games/memory/` as the example.

1. Create `games/<id>/` with a scene whose root is a `Control`.
2. Put its images and sounds in the same folder. Shared pieces live in `core/`:
   the animals (`Animals.ALL`), the replay button (`replay_button.tscn`) and
   the confetti (`confetti.tscn`).
   Play sounds with `Sound`, such as `Sound.pop()` or `Sound.win()`. Buttons
   already make a tap sound, and the frame has the mute button.
3. Add its title to `i18n/strings.csv`.
4. Create `games/<id>/<id>_definition.tres`, a `GameDefinition` resource.
5. Add that file to the list in `core/game_registry.gd`.
6. Add tests to `tests/run_tests.gd`.

The game then appears on the home screen. If you had to edit `hub/`, fix the
gap there for all games instead of adding a special case.

## Checklist

- [ ] Playable without reading
- [ ] Works offline
- [ ] Works in portrait and landscape, on a phone and a tablet
- [ ] No exit button of its own; the game frame has one
- [ ] No ads, tracking or external links
- [ ] Source and license recorded for every image, sound and font

## Adding a jigsaw picture

Put a square 768x768 JPG in `games/jigsaw/pictures/` and add it to `PICTURES`
in `games/jigsaw/choose_puzzle.gd`. Choose a scene with something different in
every corner, so the pieces are easy to tell apart. The current four were
generated with FLUX.2 klein 4B.

## Preparing generated art

- Make each picture on a plain background, then cut it out to a transparent PNG.
- Check the cutout over a dark color, where leftover patches show.
- Keep one style by using the same reference picture and style wording.
- For characters with moving parts, use a simple pose with the arms away from
  the body. Each part becomes its own PNG.

## Animating it

- One still image: move, squash, wobble, spin or fade it with a `Tween`.
- Separate parts: use an `AnimationPlayer` to rotate arms, head and eyes.
- Avoid frame-by-frame animation from generated images. The character changes
  slightly from one picture to the next.
