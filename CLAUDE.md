# CLAUDE.md

## Game concept
A roguelike racing and training game. The player trains a horse-girl runner
through a short career (a "run"): pick training each turn, manage stamina and
mood, take random events, and race. Each run ends with a final race or a loss;
unlocks carry over between runs.

**Characters:** this is a personal, non-commercial fan project. The owner chose
to use real Umamusume characters (Oguri Cap vs Tamamo Cross first), following
Cinderella Gray. Character names live in `data/` JSON, not in code.

## Engine
Godot 4.5+ with GDScript, GL Compatibility renderer, 1280x720 window.

## Folder layout
- `scenes/` — `.tscn` scenes, one per screen or reusable piece (`main.tscn` is the entry scene).
- `scripts/` — GDScript files, named in `snake_case.gd`, mirroring the scene they drive.
- `data/` — JSON game data (characters, skills, events, races). Balance changes go here, not in code.
- `assets/art`, `assets/audio`, `assets/fonts` — game-ready assets only.

## Conventions
- Keep scripts small and focused: one job per file, aim for under ~150 lines.
- Content lives in JSON under `data/`; scripts load and interpret it.
- Use static typing in GDScript (`var hp: int`, `func f() -> void`).
- Use signals between scenes instead of reaching into other nodes' children.
- Don't edit `.godot/` (generated cache, git-ignored).
- The owner is a beginner: explain changes briefly in plain language.
