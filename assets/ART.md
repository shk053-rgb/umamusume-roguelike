# Dropping in final art

1. Put the finished images in one folder, e.g. `game-art\final\`. Names: `oguri_neutral.png`, `tamamo_determined.png`, ... (character id from `data/characters.json`, then expression) and `tok.png`, `trk.png`, ... for backgrounds (id from the scene files; a `bg_` prefix is fine). Subfolders such as `oguri\neutral.png` also work.
2. Run the import script from the project folder:
   - Windows: `powershell -ExecutionPolicy Bypass -File tools\import_art.ps1 -Source "C:\path\to\game-art\final"`
   - Mac/Linux/Git Bash: `tools/import_art.sh /path/to/game-art/final`
3. Open the project in Godot once (it imports the pictures), then play. Anything with no picture keeps the drawn placeholder.

Expressions: `neutral`, `smug`, `shocked`, `determined`. Scenes still use the older names `smile`, `surprised`, `serious`, `sad`; `data/art.json` maps them (surprised to shocked, serious to determined, smile to smug) and falls back to `neutral`. Check with `godot --headless --path . --script tools/art_check.gd`.
