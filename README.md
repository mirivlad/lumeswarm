# Lumeswarm / Светорой

Мобильная вертикальная sci-fi аркада с развивающимся роем дронов. Godot 4, GDScript, Android-first. Проект в разработке.

## Запуск прототипа

Открыть project.godot в Godot 4 и нажать F6/F5 (F5 запускает главную сцену). Управление: перетаскивание пальцем или мышью, стрелки на клавиатуре; огонь автоматический. Escape — пауза. После набора опыта выбрать один из трёх перков.

Проверка:
```sh
godot --headless --path . --editor --import
godot --headless --path . -- --smoke
```

Сейчас: технический прототип 0.1.0-dev, временная процедурная графика. Не готовый Android-релиз. Музыка и финальные ассеты пока не включены.

См. [план разработки](docs/ROADMAP.md) и [арт и аудио](docs/ART_AUDIO.md).

## Android 0.1.0 — Test Flight

Первая тестовая сборка: Android 7.0+, ARM64. Сборка выполняется Godot 4.7.2 и стандартным Android export template, без Gradle. Для подписи требуется отдельный постоянный ключ Lumeswarm; см. tools/build_android.sh. Музыка находится локально и включена в тестовую APK, но не распространяется как свободно лицензированные исходные ассеты.

Визуальная часть: шесть подготовленных спрайтов (четыре используются в бою), процедурные туманности и потоки с параллаксом, звёзды, плазменные шлейфы, светящиеся снаряды, ударные волны и частицы. Это не финальная графика.

### 0.1.1 Android packaging repair
The standard Godot 4.7.2 exporter output has a duplicate provider authority and a missing themed icon resource. The build script repairs both before zipalign and signing; see `tools/fix_android_export.py`. The repaired package includes ARM64 and ARMv7. Run `tests/check_android_package.py APK /path/to/aapt2` for the soundtrack-included build.

### 0.2.0 — Beyond
Three rotating sectors with different procedural backgrounds and enemy combinations. After 55 seconds in each sector a guardian boss appears; defeating it opens the next sector. Waves include a lull. Seven enemy archetypes, enemy projectile patterns and telegraphed sniper attacks. Twelve perks total, including five new weapons/support upgrades. Damage feedback has been strengthened and Android vibration enabled. Current specialized enemies share the existing sprite families; additional art, artifacts and persistent upgrade trees are future work.

### Desktop test builds
Portable Linux x86_64 and Windows x86_64 ZIP archives include the executable and embedded game resources/music. Extract the archive before launching. Use left mouse drag or arrow keys, Space to start/retry, Escape to pause. Build with `tools/build_desktop.sh` using the matching Godot export templates. Linux startup was tested under Xvfb; Windows runtime testing is pending.

### 0.2.1 — Balance and evolutions
24 ranked perks with weighted blue/purple/red rarity (70/25/5 per draw when all tiers available). Cards explain current and next values and caps. Core, drone, missile and lightning scaling are independent. Offscreen enemies are protected until visible; XP and hull upgrades are less generous. Three boss archetypes (Prism, Matriarch, Obelisk) with distinct attack patterns and minimum attack opportunities in each of three phases. Boss visuals combine existing sprite assets with new formations; individually drawn boss art is still planned. Wave-phase labels removed.

### 0.2.2 — Flight balance
Ordinary enemies retreat after two attack volleys, a bounded attack pass, or reaching the lower field; they no longer linger behind the player. Drones target visible enemies in every direction and lead moving targets. Fixed wave and projectile budgets, reduced early enemy HP and projectile speed, more accessible XP, smaller core hitbox and recovery clearance. Early levels grant one hull point; sector completion restores two. All 24 perks and three boss variants remain.

### 0.2.3 — Horizons
Five rotating biomes and bosses. Ordinary waves stop at 55 seconds without deleting the remaining ships or their projectiles. After boss defeat a 5.8-second cinematic shows destruction, smoke, portal entry and emergence in the next biome; existing enemies retreat and collected/uncollected experience and upgrades are retained. The next sector begins only after the cinematic. Three color-coded elite traits: blue three-point shield, amber +30% movement speed, violet extra projectiles. Elite variants appear from sector two. Slightly more frequent ordinary volleys and denser waves, still bounded. The two new bosses use original procedural formations of existing sprites and distinct attack patterns.

### 0.3.0 — Odyssey
Twenty procedural biomes and twenty named bosses with three-phase profiles drawn from thirteen implemented combat mechanics. Boss entry depends on ordinary enemies destroyed within the current sector, not elapsed time: 22 through 36 kills for the first eight sectors, then bounded variable thresholds (31–53). Escaped and collision-destroyed enemies do not count toward the quota. Existing foes remain on boss arrival. Faster parallax layers and near-field visual motifs enhance forward flight. Bosses use existing art combined with procedural shapes and different colors; audio reuses the eight-track soundtrack. No change to the 24-perk progression system in this release. Balance in later sectors and actual mobile performance need player testing.

### 0.3.1 — Boss art and audio options
Main menu has Start, Options, Exit. Options are accessible from the pause screen as well; music and sound effects have separate 0–100% sliders, independent bus gain and mute at zero. Settings are persisted in user://audio.cfg. Mouse, touch and keyboard navigation are supported. Result screen can return to the main menu. Boss textures are loaded by stable biome ID from assets/sprites/bosses/<id>.png, used for both battle and destruction. All 20 individual 384×384 PNG textures are included in the repository. Release build scripts verify every expected asset against assets/sprites/bosses.sha256; no release should use fallback artwork.

### 0.3.2 — Impact
Boss hazard warnings remain precise, but activation creates a separate animated impact (light, expanding shock fronts, smoke, electrical fringes, camera shake) followed by a cosmetic fading residue. Chain lightning uses branching animated polylines, endpoint effects and a longer 0.62 s visual lifetime. Lasers, enemy destruction, hull impact and engine exhaust have been enhanced. All parallax layers move faster. New synthesized boss impact and electrical SFX follow the existing SFX slider. No intended change to combat damage, quotas, hitboxes or perk balance. Cosmetic effects are bounded and do not consume gameplay RNG. Device performance and readability still need manual playtesting.

### 0.3.3 — Endurance
The kill quota is no longer capped: 22 + 2 per completed sector, with increasing random variation from sector nine onward. Ordinary formations grow by one ship every four sectors (during lull phases every twelve); simultaneous enemies and projectiles still have performance budgets. Sector 20 onward bosses use two distinct mechanics per attack cycle, sector 30 onward three, with existing telegraphs and safe lanes. Early gameplay remains unchanged. Current runs are automatically saved locally every five seconds, on perk choices, on completed portal transitions, pause, backgrounding and normal exit. The menu offers Continue and a confirmed New Run; pause offers Save and Main Menu. A versioned, checksummed snapshot with a previous-copy backup retains ship statistics, RNG, active enemies/projectiles, boss phase, hazards, portal and pending perk choices. Defeat removes the active run; previous versions did not save active runs. No cross-device synchronization.

### 0.3.4 — Resonance
Boss encounters begin after a random 120–180 seconds of sector combat, independent of kills. New bosses have 150% of the previous hull. The expanding waves and late-sector combined attacks remain. Six boss sound cues use four dedicated priority audio voices. Four new combat tracks and two new boss tracks expand the full soundtrack to fourteen tracks, with rotation even for large swarms. A custom Lumeswarm boot splash replaces the default Godot logo. Existing 0.3.3 run saves are supported; the deadline is migrated and an already spawned boss retains its existing hull. Original MP3 masters are not exported. Automatic tests cover timing, save migration, soundtrack selection, splash configuration and earlier gameplay.

### 0.4.0 — Evolution
48 perks, including eight repeatable masteries and six legendary weapon evolutions. Railgun, splash missiles, electrical missile synergy, frozen-enemy explosions, improved drone targeting and defensive upgrades. Twenty accumulating boss relics provide passive rewards in the current run. Enemy hull grows with sector and phase, with accelerated growth after sector 10, independent of player level or build. Boss hull grows faster in later sectors; XP rewards also scale. Old run saves retain their ranks and current health; relics are earned from future boss victories, not retroactively. Existing object-count and rate limits remain. Progression tested through level 600; synthetic builds at sectors 20, 40 and 80 tested in combat. This is not a full campaign balance guarantee.

### 0.4.1 — Flow
Combat music uses a separate randomly shuffled queue of eight full-length compositions, with no repeats until all available tracks have played. The final 1.8 seconds overlap the next track using an equal-power crossfade. Bosses use their own three-track shuffled queue; interrupted combat music resumes at its previous position after victory, including the portal transition. The queue and playback position are saved with the run; older snapshots without music state start a new shuffled queue. Menus and defeat retain their own music. No switching based on HP, drones or biome. The boss countdown is hidden (random 120–180 second arrival unchanged); numeric XP replaces it. Newly spawned ordinary enemies and bosses have 15% higher movement speed and rounded integer hull, with existing attack timings and projectile velocities unchanged. Existing saved enemies retain their current stats.

### 0.4.2 — Resistance
Combat tuning: ordinary enemy hull is multiplied by 1.5–2.5 by class, boss hull doubles relative to 0.4.1. Ranged enemies open fire 0.4–0.9 seconds after entering their firing zone (snipers additionally telegraph for 1.05 seconds). Rammers track the player, telegraph a locked charge direction for 0.5 seconds, then dive; missed attacks exit normally. Mixed formations grow in later sectors; the introductory sector has lower simultaneous enemy and projectile budgets. Bosses interleave aimed volleys with special attacks; a phase requires at least nine seconds and three completed special attacks (four from sector 11). Pending specials finish before phase changes. Boss attack timing and rammer state are stored in the existing snapshot dictionaries; old saves load with default values for new fields and preserve existing enemy hull. No change to music or perk progression.

### 0.4.3 — Equilibrium
After playtesting Resistance, newly spawned enemy and boss hull is reduced by 20% (integer rounding), hostile projectile budgets by 20%, projectile speed by 10%, and repeat ranged volleys are 20% less frequent. Spawn intervals are 15% longer; formation composition and size remain. Rammers warn for 0.65 seconds and charge more slowly, still reaching stationary targets. Sniper warning is 1.2 seconds. Fast first shots, boss special attack combinations and minimum phase duration/count remain. Existing saved enemies and projectiles retain their stored health and velocity. This is a subjective balance adjustment, not an exact mathematical reduction of total difficulty.

### 0.4.4 — Choice
Options now offers three persistent difficulty profiles: Easy uses the 0.4.1 combat parameters and legacy attack behavior; Normal uses 0.4.3; Hard uses 0.4.2. The selection is available from the main menu and pause menu, with touch, mouse and keyboard input. Difficulty is a global preference, defaulting to Normal when absent from older configuration files. Newly spawned enemies use the selected profile, while existing enemies retain their hull and attack behavior to avoid interrupting telegraphed attacks. Wave and projectile budgets apply immediately, and newly fired projectiles use the selected speed. Old saved entities without a profile retain their saved hull and use Normal behavior. Progress, perks, music and boss arrival interval remain unchanged.
