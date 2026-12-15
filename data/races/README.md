# Race tuning (data/races/<id>.json, "tuning")

Most numbers are explained by the code that reads them (scripts/race/). The ones you will
most likely want to change:

- `beat`, `perfect`, `good`: seconds between notes, and the PERFECT / GOOD hit windows.
- `gain_perfect`, `gain_good`, `miss_loss`, `auto_miss_loss`, `mom_decay`, `mom_max`: momentum.
- `gauge`: spurt gauge per PERFECT / GOOD / MISS, `start` value, and `min_power` (spurt strength at an empty gauge).
- `sweet`: the gold release window in seconds held; `overrun` (debt, mom) when SPURT is held to `max_hold`.
- `tamamo`: the rival (style, speeds, strike point, reach).

## Beginner safety net (softer floor)

Used in race 1 (Gold Junior) so a player who hits only about half the notes can still win
sometimes. All optional; leave them out for the normal rules.

- `good`: a wider GOOD window (0.22 instead of 0.15) turns near misses into hits.
- `mom_floor`: momentum never drops below this (0..1).
- `mom_curve`: below 1, low momentum gives more speed (0.5 = square root). 1 = normal.
- `auto_miss_loss`, `miss_loss`, `gauge.miss`: smaller penalties for misses.
- `catch_up` {from, per_m, max}: extra speed while more than `from` metres behind the rival.
  Not used yet (it barely helps when the rival runs from behind).

Check changes with `tools/sim_check.gd` (one race at a time with `tools/race_check.gd -- <id>`)
and the whole-run endings with `tools/career_sim.gd -- <skill> <policy> [careers] [runs]`.
