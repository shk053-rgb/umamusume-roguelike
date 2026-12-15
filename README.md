# Umamusume Roguelike

A roguelike racing and training game with original horse-girl characters, built in Godot 4.

## Open the project
1. Install [Godot 4.5 or newer](https://godotengine.org/download) (the standard version, not .NET).
2. Clone this repo, or download it as a ZIP and unzip it.
3. Open Godot, click **Import**, and select the `project.godot` file in this folder.
4. Press **F5** (or the ▶ button) to run. The opening story scene plays, then the first race.

## Story scenes
Visual-novel scenes are JSON files in `data/scenes/` (format guide: `data/scenes/README.md`). Click, Space or Enter advances text. Choices change the run's story stats (mood, resolve, trust), kept in the `GameState` autoload.

## First race prototype
One race, Oguri Cap vs Tamamo Cross. Controls:
- **STRIDE**: tap on the beat (listen for the click). Space, F, Enter, or tap the track. On-beat taps build momentum (speed); misses lose some.
- **Lanes**: W/S or the arrow keys. Tuck behind a runner to draft (saves stamina). When you are stuck behind someone, a GAP arrow flashes: take it quickly for an overtake boost.
- **SPURT**: hold J or Shift (or the button) once. Be more than her reach ahead when Tamamo's White Lightning fires.
- Tap, Space or Enter also advances dialogue.
- Balance numbers, dialogue and choices are in `data/races/first_race_tamamo.json`. Change them there, not in code.
- Check balance without opening the editor: `godot --headless --script res://tools/sim_check.gd` (bots of different skill race 150 times each)
- A quick-play web version of the same race lives at https://claude.ai/artifact/5eqvH9QRrbRUwQrfGrZakj

## Folders
- `scenes/` scenes, `scripts/` GDScript code, `data/` JSON game data, `assets/` art, audio and fonts.

See `CLAUDE.md` for the game concept and coding conventions.
