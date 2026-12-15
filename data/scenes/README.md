# Scene files

Each `.json` here is one visual-novel scene. `GameState.go_to("scene:<file name>")` plays it.

- `next`: where to go when the steps run out, like `"race:first_race_tamamo"` or `"scene:another_scene"`.
- `backgrounds`: placeholder backgrounds by id: two colours for a gradient and a label.
- `steps`: played in order. A step can have any of these:
  - `"bg": "<background id>"` changes the background.
  - `"look": "color"` or `"look": "bw"` switches to black-and-white manga style. Add `"accent": "#3d7fe0"` to keep one colour (for example Oguri's blue eyes).
  - `"show": [{"id": "oguri", "at": "left|center|right", "expr": "neutral|smile|surprised|sad|serious"}]` shows or updates characters.
  - `"hide": ["belno"]` removes characters.
  - Then one of:
    - `"say": "<character id>", "text": "..."` for a spoken line.
    - `"narrate": "..."` for a narrator line.
    - `"choice": "<question>", "options": [{"text": "...", "effects": {"resolve": 1}, "then": [steps]}]`. The `effects` are added to the run's story stats (`mood`, `resolve`, `trust_<character>`). The `then` steps play right after the pick.
    - `"goto": "race:<id>"` or `"scene:<id>"` jumps right away.

Characters (names, placeholder colours) are in `data/characters.json`.
