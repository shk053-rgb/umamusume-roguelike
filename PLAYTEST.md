# How to playtest

## Open and play (about 5 minutes to set up)
1. Install **Godot 4.5** (free, godotengine.org, "Download", the standard version, not .NET). It is one file, no installer: unzip and open it.
2. In the Godot window, click **Import**, pick the `project.godot` file from this folder, then **Import & Edit**.
3. Press **F5** (the play button, top right). You get the title screen: **New Run**, **Continue** (picks up from the last story scene), **Endings** (gallery, locked ones are silhouettes), a button that cycles how often Tamamo reacts (Never/Sometimes/Often; the race does not use it yet) and **Quit**.

## How to play
- **Space, Enter or a click** moves the story along. A first click finishes the line, a second moves on.
- Pick choices with the mouse.
- **Esc** (or P) pauses: Resume, Settings, Quit to title (Continue on the title screen picks the run back up). In story scenes **L**, the Log button or the mouse wheel up shows the backlog of past lines.
- **Gamepad:** A = stride and advance text, d-pad = lanes, RT or B (hold) = spurt, Y = backlog, Start = pause. **Touch (phone):** big STRIDE / UP / DOWN / HOLD SPURT buttons appear in races. Settings > Controls lists everything.
- **Skip** (top right, next to Log) fast-forwards through lines you have read in earlier runs and stops at new lines and choices. **Auto** moves on by itself after a pause that depends on how long the line is.
- In a race: **hold the HOLD TO BURST button (or Space)** and let go at the right time. Choices on the way change your stamina and timing.
- After a race press **Continue the story**.
- A full run is: opening, race 1 to race 5 with story scenes between them, then an ending, then an upgrade pick, then a new run.
- Title screen > **Settings** has music and sound volume and text speed. Sounds are quiet placeholder beeps for now (list of real sounds: `assets/audio/README.md`).
- Your upgrades are saved on your computer (`meta_save.json`). To start fresh, delete that file (in Godot: **Project > Open User Data Folder**).

## What to look for (tell Oguri what you see)
- Does the story feel too long or too short between races?
- Do choices feel like they matter? Do you notice the events (small random scenes before races 2 and 4)?
- Is the first race fair? Too easy, too hard, or "I can't tell what I did wrong"?
- Which ending did you get, and did it feel earned? Try to get a different one next run.
- Are the upgrades interesting? Do you want a different one from the three offered?
- Anything confusing, a typo, text cut off, a button that does nothing, or the game freezing.
- Note: races 1, 2, 4, 5 still use the Tamamo race as a stand-in. Art is placeholder.

## If something breaks
Look at the **Output** panel at the bottom of Godot and copy any red lines to Oguri.

## Quick checks (optional, for helpers)
- `godot --headless --path . --script tools/vn_check.gd` plays every story scene automatically.
- `godot --headless --path . --script tools/meta_check.gd` checks endings and upgrades.
- `godot --headless --path . --script tools/screens_check.gd` checks the title, endings gallery, end screen and Continue.
- `godot --headless --path . --script tools/audio_check.gd` checks the sound layer and saved settings.
- `godot --headless --path . --script tools/pause_check.gd` checks the pause menu and the story backlog.
- `godot --headless --path . --script tools/vn_qol_check.gd` checks Skip and Auto.
- `godot --headless --path . --script tools/input_check.gd` checks the key, gamepad and touch mappings.

## Web build (optional)
`tools/build_web.sh /path/to/godot` exports to `build/web/` (needs the Godot 4.5 export templates installed). Then `cd build/web && python3 -m http.server 8060` and open http://localhost:8060. Output is not committed.
