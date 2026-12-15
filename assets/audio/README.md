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

## music/ (called with `Audio.play_music("<name>")`, no calls wired in yet)
`title`, `story`, `race`, `race_final` (last stretch), `ending`. Loop them.

## Settings
Music and SFX volumes and text speed are on the title screen > Settings and saved in the save file.
