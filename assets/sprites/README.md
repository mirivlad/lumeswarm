# Lumeswarm sprite pack

Extract Lumeswarm_sprites.zip into the project root and import with Godot.
Transparent PNGs with padded, square canvases. Current game uses player, combat_drone, enemy_light and enemy_heavy. Replicator and guardian are reserved for later mechanics, not decorative substitutes for implemented enemies.

The project can still run without the sprite pack (geometric fallback). Once the actual files are installed, commit them with their import settings and update the asset manifest.

| Sprite | Texture | Logical draw size |
|---|---:|---:|
| player | 256x256 | 56 |
| combat_drone | 128x128 | 25 |
| enemy_light | 128x128 | 34 |
| enemy_heavy | 256x256 | 62 |
| replicator | 128x128 | future |
| guardian | 512x512 | future |

Art: original generated illustrations for Lumeswarm. No third-party sprite pack.
