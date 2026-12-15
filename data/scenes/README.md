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

## Story scenes (races 1 to 5 and endings)

Order: `opening_kasamatsu` -> `r1_pre` -> race `gold_junior_march` -> `r1_win` or `r1_lose` -> `r2_pre` -> race `mainichi_okan` -> `r2_win` / `r2_lose` -> `r3_pre` -> race `first_race_tamamo` -> `r3_win` / `r3_lose` -> `r4_pre` -> race `japan_cup` -> `r4_after` -> `r5_pre` -> race `arima_kinen` -> `r5_win` / `r5_lose` -> an `ending_*` scene.

- The race code should send the player to the `_win` or `_lose` scene after each race. The mapping is in `data/endings.json`.
- Only `first_race_tamamo` exists as a race so far. The others are named placeholders.
- Prep choices write stats named `prep_stamina`, `prep_burst` and `tip_belno` for the race code to read. Other stats: `mood`, `resolve`, `trust_<name>`.
- `opening_kasamatsu` still jumps to the Tamamo race. Change its `next` to `scene:r1_pre` once the Gold Junior race exists.
