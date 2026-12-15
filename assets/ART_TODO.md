# Art TODO (generated audit)

Note: a `default.webp` counts as neutral. Scope: every `show`, `bg` and `cg` step in `data/scenes/*.json`, plus the codex (`data/codex.json`) and the race cutscene panels. Counts are uses across all scenes (a scene that gets replayed counts once). Missing files fall back (neutral, then the drawn placeholder), so nothing crashes, but they look wrong.

Format: `assets/characters/<id>/<expression>.webp` (id folder per `data/art.json`; `dicta` lives in `dicta_striker`). Canonical expressions: neutral, smug, shocked, determined, crying. Scene names smile/surprised/serious/sad map to smug/shocked/determined/crying.

## Character expressions missing (most used first)

| Uses | Character | Expression | Now | Description |
|---|---|---|---|---|
| 11 | Kitahara (`kitahara`) | `smug` | shows neutral | Kitahara, confident grin / smile |
| 10 | Oguri Cap (`oguri`) | `crying` | shows neutral | Oguri Cap, tears, sad, hurting |
| 8 | Belno Light (`belno`) | `smug` | shows neutral | Belno Light, confident grin / smile |
| 6 | Musaka (`musaka`) | `determined` | shows neutral | Musaka, serious, focused, jaw set |
| 6 | Kitahara (`kitahara`) | `crying` | shows neutral | Kitahara, tears, sad, hurting |
| 5 | Tamamo Cross (`tamamo`) | `crying` | shows neutral | Tamamo Cross, tears, sad, hurting |
| 5 | Fujimasa March (`march`) | `determined` | shows neutral | Fujimasa March, serious, focused, jaw set |
| 3 | Musaka (`musaka`) | `shocked` | shows neutral | Musaka, wide eyes, surprised |
| 2 | Norn Ace (`norn`) | `smug` | shows neutral | Norn Ace, confident grin / smile |
| 2 | Kitahara (`kitahara`) | `shocked` | shows neutral | Kitahara, wide eyes, surprised |
| 1 | Teacher (`teacher`) | `determined` | shows neutral | Teacher, serious, focused, jaw set |
| 1 | Shibasaki (`shibasaki`) | `determined` | drawn placeholder | Shibasaki, serious, focused, jaw set |
| 1 | Masami Komiyama (`oldman`) | `neutral` | drawn placeholder | Masami Komiyama, calm, default face |
| 1 | Masami Komiyama (`oldman`) | `determined` | drawn placeholder | Masami Komiyama, serious, focused, jaw set |
| 1 | Masami Komiyama (`oldman`) | `crying` | drawn placeholder | Masami Komiyama, tears, sad, hurting |
| 1 | Norn Ace (`norn`) | `shocked` | shows neutral | Norn Ace, wide eyes, surprised |
| 1 | Mom (`mom`) | `smug` | drawn placeholder | Mom, confident grin / smile |
| 1 | Mom (`mom`) | `crying` | drawn placeholder | Mom, tears, sad, hurting |
| 1 | Fujimasa March (`march`) | `shocked` | shows neutral | Fujimasa March, wide eyes, surprised |
| 1 | Dicta Striker (`dicta`) | `determined` | shows neutral | Dicta Striker, serious, focused, jaw set |
| 1 | Belno Light (`belno`) | `crying` | shows neutral | Belno Light, tears, sad, hurting |

## Characters with no portrait at all

- `mom` (Mom), 2 uses. Needs at least `neutral.webp` (see the look in `data/characters.json`).
- `oldman` (Masami Komiyama), 3 uses. Needs at least `neutral.webp` (see the look in `data/characters.json`).
- `shibasaki` (Shibasaki), 1 uses. Needs at least `neutral.webp` (see the look in `data/characters.json`).

## Backgrounds (`assets/bg/<id>.webp`)

| Uses | Id | Status | Description |
|---|---|---|---|
| 18 | `tok` | have | Tokyo racecourse |
| 8 | `kas` | have | Kasamatsu track, late afternoon |
| 6 | `trk` | have | Tracen Academy track |
| 6 | `dorm` | have | Tracen dorm |
| 3 | `blk` | have | Dark, near-black |
| 2 | `dusk` | have | Track at dusk |
| 1 | `nakayama` | **MISSING** | Nakayama racecourse, empty morning, the uphill finish (used in r4_nakayama) |
| 2 | `gym` | **MISSING** | Old training hall |
| 1 | `regional_stands` | have | Regional track, the stands |
| 1 | `cafeteria` | have | Kasamatsu academy cafeteria |
| 1 | `academy_track` | have | Kasamatsu academy track |
| 1 | `night` | have | Night track |
| 1 | `home` | **MISSING** | Tamamo's small home |
| 1 | `stands` | **MISSING** | Tokyo stands, empty |
| 1 | `hosp` | **MISSING** | Hospital room |

## CGs (`assets/cg/<id>.webp`)

- `ending_cooked` x1: have
- `ending_dominant` x1: have
- `ending_lose_most` x1: have
- `ending_win_few` x1: have
- `ending_win_most` x1: have

CG files not used by a scene before (now wired in r1_win, r3_win, r3_lose, r4_after, r4_after_win, r5_win) (maybe for cutscenes/codex): `march_crying_after_race1`, `oguri_gray_phantom`, `oguri_zone_flicker`, `tamamo_white_lightning`, `tenno_sho_head_on`.

## Codex

- Codex cards use `neutral` (or `default`) portraits. Only `shibasaki`, `mom` and `oldman` have neither (listed above). `tony_bianca` and `michelle_my_baby` now have `characters.json` entries.
- Race card backgrounds missing: none.

## Not covered
- `data/events/*.json` and `data/races/cutscenes.json` name no art ids. The cutscenes use plain labels (Kasamatsu track, Tokyo racecourse, ...) that match existing backgrounds `kas`, `tok`; they are not wired into the race screen yet, and they use no CG ids.

## Inari route (draft, disabled)

- `assets/characters/inari/` (`neutral`, `smug`, `determined`, `crying`, `shocked`): Inari One, small, tall ears, dark brown twin tails, teal eyes, purple kimono-style uniform, rope choker, wooden sandals, white kitsune mask on the right side of the head. Used in `inari_1` to `inari_4`.
- `assets/bg/festival.webp`: summer festival street at night, paper lanterns, goldfish and shooting stalls (used in `inari_4`).
