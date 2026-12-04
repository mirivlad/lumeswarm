# Soundtrack

The optional soundtrack is provided separately. Extract the prepared music archive into the project root (it contains assets/music/01_menu.ogg etc.). Import in Godot 4 before running/exporting. The source-only project also runs without music.

| File | Role |
|---|---|
| 01_menu.ogg | Menu |
| 02_gameplay.ogg | Gameplay |
| 03_pressure.ogg | High pressure |
| 04_power.ogg | Swarm power |
| 05_nebula.ogg | Second biome (future) |
| 06_boss.ogg | Boss (future) |
| 07_defeat.ogg | Defeat |
| 08_victory.ogg | Victory (future) |

Audio is not tracked in the public repo until redistribution rights are verified. Preserve original masters separately. Prepared tracks use Vorbis, stereo, 48 kHz, target -16 LUFS / -1.5 dBTP pre-encoding. Full-track looping is provisional, not verified seamless loops. The two result tracks are complete songs, not short stings.

## 0.3.4 — Optional soundtrack expansion
| File | Role |
|---|---|
| 09_crystal.ogg | Melodic high-energy combat |
| 10_forge.ogg | Industrial combat |
| 11_abyss.ogg | Dark atmospheric combat |
| 12_storm.ogg | Fast intense combat |
| 13_boss_iron.ogg | Heavy boss combat |
| 14_boss_void.ogg | Anomalous boss combat |

Original eight tracks remain supported; absent optional tracks fall back to existing cues. All six supplied masters are present on the release build host, prepared with tools/prepare_music.py. Original MP3s are preserved locally and excluded from exports; all fourteen Ogg tracks are used.
