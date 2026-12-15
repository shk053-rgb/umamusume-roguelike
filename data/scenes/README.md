# Scene files

Each `.json` here is one visual-novel scene. `GameState.go_to("scene:<file name>")` plays it.

- `next`: where to go when the steps run out, like `"race:first_race_tamamo"` or `"scene:another_scene"`.
- `backgrounds`: placeholder backgrounds by id: two colours for a gradient and a label.
- `steps`: played in order. A step can have any of these:
  - `"bg": "<background id>"` changes the background.
  - `"look": "color"` or `"look": "bw"` switches to black-and-white manga style. Add `"accent": "#3d7fe0"` to keep one colour (for example Oguri's blue eyes).
  - `"show": [{"id": "oguri", "at": "left|center|right", "expr": "neutral|smile|surprised|sad|serious"}]` shows or updates characters.
  - `"hide": ["belno"]` removes characters.
  - `"cg": "<id>"` shows a full-screen picture from `assets/cg/<id>.webp` over everything; `"cg": ""` or a new `"bg"` removes it.
  - `"fx"` adds a manga-style effect to the step: `"fx": "shake"`, `"fx": ["flash", "speed_lines"]`, or with options `"fx": [{"name": "zoom", "who": "oguri", "amount": 1.3}]`. Names: `shake` (screen jolt, `amount` px, default 14), `flash` (white flash), `speed_lines` (radial ink lines, `dur` seconds, default 1.4), `zoom` (a shown portrait punches in then settles; needs `who`), `slide` (the new bg/cg panel slides in from the right; put it on the step that changes the bg or cg). Effects end by themselves; tapping to advance or Skip mode snaps them to the end, so they never block. Use sparingly, for peaks (White Lightning, the Zone, a vow, a breakdown, ending reveals). `scene_check` rejects unknown names. Code: `scripts/vn/vn_fx.gd`.
  - Then one of:
    - `"say": "<character id>", "text": "..."` for a spoken line.
    - `"narrate": "..."` for a narrator line.
    - `"choice": "<question>", "options": [{"text": "...", "effects": {"resolve": 1}, "then": [steps]}]`. The `effects` are added to the run's story stats (`mood`, `resolve`, `trust_<character>`). The `then` steps play right after the pick.
    - `"goto": "race:<id>"` or `"scene:<id>"` jumps right away.

Characters (names, placeholder colours) are in `data/characters.json`.

## Story scenes (races 1 to 5 and endings)

Order: `opening_kasamatsu` -> `r1_pre` -> race `gold_junior_march` -> `r1_win` or `r1_lose` -> `r2_pre` -> race `mainichi_okan` -> `r2_win` / `r2_lose` -> `r3_pre` -> race `first_race_tamamo` -> `r3_win` / `r3_lose` -> `r4_pre` -> race `japan_cup` -> `r4_after` (third-place path: `r4_break` -> `r4_surge` -> `r4_nakayama`; or `r4_after_win` / `r4_after_2nd`) -> `r5_pre` (a redirect to `r5_retire` -> `r5_dicta` -> `r5_prep`) -> race `arima_kinen` -> `r5_win` / `r5_lose` -> an `ending_*` scene.

- The race code should send the player to the `_win` or `_lose` scene after each race. The mapping is in `data/endings.json`.
- Only `first_race_tamamo` exists as a race so far. The others are named placeholders.
- Prep choices write stats named `prep_stamina`, `prep_burst` and `tip_belno` for the race code to read. Other stats: `mood`, `resolve`, `trust_<name>`.
- `opening_kasamatsu` still jumps to the Tamamo race. Change its `next` to `scene:r1_pre` once the Gold Junior race exists.

## Meta layer (upgrades, events, endings)

- `Meta` (autoload, `scripts/meta/meta.gd`): rolls 1-2 events per run (shown before `r2_pre` and `r4_pre`), counts race results, picks the ending, saves to `user://meta_save.json`.
- After a race, the result panel's "Continue the story" calls `GameState.finish_race(won, dominant)`. It goes to `r<N>_win`/`r<N>_lose` from `data/endings.json`.
- `r5_win`/`r5_lose` use `"next": "ending:pick"`, which picks the ending scene from `data/endings.json` rules. Each ending scene ends with `"next": "end:summary"` (the upgrade pick screen, then a new run).
- The race can read `Meta.mods()` (stamina, burst_secs, tired_secs, zone, zone_from_race, tamamo_reach), `Meta.tamamo_mood()` and `Meta.zone_open(race_number)`. Not hooked into the race physics yet.
- Races with no `data/races/<id>.json` yet fall back to the Tamamo race (`GameState.race_path()`).
- Content: `data/progression/upgrades.json`, `data/events/*.json`. Check logic with `godot --headless --path . --script tools/meta_check.gd`.

## Memory-aware lines (gates)
A step shaped like `{"if": "<condition>", "then": [steps]}` plays its `then` steps only when the condition is true. The current VN player skips unknown steps, so these lines stay hidden until the integration wires them. Use them for subtle variants: a déjà vu flicker, or "Have we done this before?".

Condition format: atoms joined by `and` / `or` (and binds tighter), optional `not` in front of an atom.
- `runs_completed >= N` (also `>`, `<`, `<=`, `==`): finished runs, from `save.runs`.
- `best_wins >= N`: best win count, from `save.best_wins`.
- `last_ending == X` or `!= X`: ending of the previous run, from `save.memory[-1].ending`. X is the ending scene id without `ending_`: `dominant`, `win_most`, `win_few`, `lose_most`, `cooked` (cooked = the "lose all" ending).
- `last_wins >= N`: wins in the previous run (`save.memory[-1].wins`).
- `ending_seen X`: X is in `save.endings_seen`.
- `raceN_won`, `raceN_dominant`: result of race N (1 to 5) in the current run, e.g. `race4_won`.
- `raceN_place <= K` (also `>=`, `==`, `<`, `>`): finishing place in race N. It is false until the race code passes the place to `GameState.finish_race(won, dominant, place)` (the third argument is optional; `sim.place_of_me()` has it). Write the third-or-worse version as the default and gate the better ones.
- `beat_tamamo_before`: needs one new save field, `save.flags.beat_tamamo`, set when Race 3 is won in any run.
- All conditions are false on a first run.

Where they are used now: `opening_kasamatsu`, `r1_pre`, `r2_pre`, `r3_pre` (two), `r4_pre`, `r4_after`, `r5_pre`, `ending_win_most`. `tools/scene_check.gd` checks the `then` steps and walks them as if the gate were true.

Branching on results: Race 4 uses gated `goto` steps at the top of `r4_after` to jump to `r4_after_win` or `r4_after_2nd`. Race 3 uses gated lines in `r3_lose` and `r3_win`.

`save.scenes_seen` lists every scene the VN player has shown (across runs). The codex reads it.

## Draft routes (disabled)

`data/routes.json` lists the story routes and whether each is `enabled`. Everything is off for now. Scenes of a route carry `"route": "<id>"` and start with that route's prefix (`inari_1` to `inari_4` for the Inari One draft, from the concept doc outline). They are checked by `scene_check` and `vn_check` like any other scene (they are exempt from the "unreachable" warning) but nothing starts them until a route is enabled and the title / new-run flow reads `GameState.route_enabled(id)` and the route's `start`. All Inari wording is a guess; the facts used are her look, dislikes (lines, flattery) and that she wants to beat Oguri.
