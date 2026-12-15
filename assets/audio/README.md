# Audio

Drop real files here. Names must match exactly. `.ogg` is best (`.wav`/`.mp3` also work).
With no file, a quiet generated beep plays instead (music stays silent). Code: `scripts/audio/audio.gd`.

## sfx/ (called with `Audio.play("<name>")`)
| File | When | Feel |
|---|---|---|
| `start_gun.ogg` | race starts (after 3-2-1) | starting gate/pistol, short |
| `burst.ogg` | Oguri releases her burst | whoosh up, a rush of wind |
| `white_lightning.ogg` | Tamamo fires White Lightning | electric crackle and a bright zap |
| `finish.ogg` | race ends | finish-line bell/crowd roar |
| `blip.ogg` | VN text typing (every few letters) | tiny soft tick, very short (<50 ms) |
| `beat.ogg` | race metronome click, every stride beat | short click, quiet |
| `perfect.ogg` / `good.ogg` / `miss.ogg` | STRIDE tap graded | bright chime / soft chime / dull thud |
| `gap.ogg` | a gap opens beside Oguri | short ping |
| `overtake.ogg` | Oguri takes the gap | quick rising two-note |
| `win.ogg` | Oguri wins the race | short fanfare |

## music/ (`Audio.play_music("<name>")`, wired in `GameState.go_to` and the race screen)
`story` (title, VN, events), `race` (120 BPM), `big_moment` (White Lightning, Zone, endings), `victory` and `defeat` (stings, play once). Others loop. `Audio.start_crowd()` / `stop_crowd()` run `sfx/crowd_loop` under races, and every button plays `sfx/click`. Sources and BPM: `CREDITS.md`.

## Settings
Music and SFX volumes and text speed are on the title screen > Settings and saved in the save file.
