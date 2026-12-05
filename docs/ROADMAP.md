# План разработки

## Цель
Короткие мобильные забеги с непрерывным движением вперёд. Рой физически растёт; игрок ощущает скачок силы после апгрейда, затем сталкивается с новыми угрозами. Без рекламы, сетевой зависимости и искусственных таймеров.

## 0.1 — прототип
- [x] Портретный экран, относительное управление пальцем, мышь/клавиатура
- [x] Автоогонь, боевые дроны, противники, XP, выбор перков
- [x] Рост интенсивности, столкновения, гибель, повторный запуск
- [x] Пауза, локальные рекорд и кристаллы
- [ ] Проверка реального Android-устройства, экспорт APK
- [ ] Настройка ощущения управления, читаемости, темпа забега

## 0.2 — вертикальный срез
- Красивые оригинальные спрайты корабля, дронов, врагов; биолюминесцентные фоны; параллакс; взрывы и энергетические эффекты.
- Аниме-аватар ИИ, выразительные образы босса и короткие cut-in без перекрытия опасных зон.
- Один биом с законченной последовательностью волн и боссом, предупреждаемые атаки.
- Подключение пользовательской музыки, SFX, регулировки громкости, ограничение полифонии.

## 0.3 — глубина развития
- 12+ перков, 5+ артефактов, три синергии, дроны разных ролей.
- Постоянные улучшения и экипируемые артефакты, разные билды.
- Баланс волнами; после улучшения не поднимать силу врагов автоматически.
- Сохранение и восстановление незавершённого забега, версионирование профиля.

## 0.4 — MVP
- Второй биом, второй босс, обучение, настройки эффектов и доступности.
- Тестирование на Android, производительность, отсутствие зависаний/потери данных.
- Аудит лицензий и упаковка релизов. 

### 0.1.0 Test Flight
- [x] Интеграция четырёх игровых спрайтов и двух резервных
- [x] Процедурный многослойный фон и ограниченные VFX
- [x] Восемь треков в локальной тестовой сборке
- [x] Подписанная ARM64 APK; проверка подписи и содержимого
- [x] Smoke-тест и графическая проверка меню/боя на Linux
- [ ] Проверка на физическом Android-устройстве и обратная связь

### 0.1.1 — Android installer compatibility
- Stock Godot 4.7.2 exporter changed two ContentProvider authorities to the same value and removed a referenced themed-icon resource. Repair these before alignment/signing.
- Build ARM64 and ARMv7, same signing identity, version code 2.
- Check signatures, APK alignment, ZIP CRC, manifest authorities, icon resource and music.
- Provide APK and ZIP containing the identical APK as alternate transport.
- Physical phone installation still requires verification.

### 0.2.0 — Beyond
- [x] Seven ordinary enemy behaviors and a guardian boss with three attack phases
- [x] Directed waves, short lulls, escalating sectors, three rotating biomes
- [x] Enemy bullets, aimed attacks, spread volleys, telegraphed sniper beams and enemy reinforcements
- [x] Five new perks: homing missiles, chain lightning, piercing, rechargeable shield and repair drone
- [x] Damage vignette, critical hull warning, impact pulses, vibration, boss and sector announcements
- [x] Boss and victory music, nebula theme
- [x] Combat regression with 240 seconds of simulated play
- [ ] Distinct original sprite for every enemy archetype; current variants reuse existing sprites with different accents
- [ ] Device performance, game balance and further artistic refinement

### 0.2.1 — Balance and evolutions
- 24 perks, 70/25/5 weighted rarity, rank limits, prerequisite upgrades and exact before/after cards.
- Separate weapon damage and clocks, slower XP progression, visible-target damage protection.
- Three boss archetypes with distinct patterns (aimed volleys, radial rings and reinforcements, warned beams); 3 gated phases, at least 2 attacks each.
- Remove internal phase announcements; retain boss and sector announcements.
- Verify old combat tests, perk regression, distribution, visibility, all boss phases, card rendering.
- Still needs real-player balance tuning and individually drawn boss art.

### 0.2.2
- Bounded enemy attack passes and actual exit routes; rear targeting and lead aim.
- First-sector spawn and projectile budgets; fewer early simultaneous threats.
- Faster early upgrades, modest healing and clearer dodging opportunities.
- Five seeded 100-second simulations with ordinary health, no invulnerability cheat; all reached sector 2. Human playtesting still needed.

### 0.2.3 — Horizons
- Preserve existing foes and bullets at boss arrival; stop ordinary wave spawns.
- Multi-stage destruction and portal transition with smoke, shake, visual flash and ship materialization.
- Ice Belt and Rift biomes; Cryoguard and Singularity bosses.
- Three elite traits and modest increase in wave density and shooting frequency.
- Regression: preserved enemies, five biome transitions and wrap, shield absorption, swift speed, burst bullets, five boss attack patterns, rendered cinematic frames.
- Balance: four of five seeded 100-second pilot simulations survived and defeated the first boss; human testing remains necessary.

### 0.3.0 — Odyssey
- 20 distinct biome backgrounds, 20 boss phase profiles, 13 shared combat mechanics.
- Kill quota (22, +2 per sector through 36, then bounded variation), HUD counter.
- Time shapes waves only; no time-triggered boss spawning.
- Fast layered parallax with near-field motifs.
- Tested all 60 boss phases, actual hazard effects, quota progression, all biome transitions and wrap, graphical scenes.
- Five seeded 100-second simulations with ordinary health defeated the first boss. A complete unassisted 20-sector playthrough remains untested.
- Individual hand-authored boss sprites, unique music per biome, artifacts and meta-progression remain future work.

### 0.3.1
- [x] Main menu, pause options, independent music and SFX sliders, persistent settings.
- [x] Boss texture lookup by biome ID and destruction scene integration.
- [x] Menu interaction and rendering tests.
- [x] Import all 20 individual boss PNG assets and verify actual in-game rendering.
- [ ] Manual Windows and Android playtesting.

### 0.3.2 — Impact
- [x] Separate hazard warning, activation and residual effects for mines, gravity, walls, dive lanes and sweep lasers.
- [x] Layered animated lightning with branches, endpoint flashes, and 0.62-second visual lifetime; unchanged damage and targeting.
- [x] Enhanced lasers, enemy destruction and hull impact effects, smoke, sparks and shock fronts.
- [x] Faster parallax, longer star streaks, larger near-field silhouettes and longer animated engine exhaust.
- [x] Original synthesized heavy impact and electric crackle SFX using existing volume controls.
- [x] Bound cosmetic effect count (36), independent of gameplay RNG; preserve collision geometry, attack damage, timing and progression.
- [x] Regression checks and 17 rendered test frames; early seeded combat results identical to 0.3.1.
- [ ] Real-device performance and subjective effect readability; no full 20-sector manual playthrough.

### 0.3.3 — Endurance
- Uncapped growing boss kill quota with late variation.
- Increasing ordinary formation sizes and bounded simultaneous enemy/projectile budgets.
- Two combined boss mechanics starting at sector 20, three at sector 30.
- Full local run snapshot with automatic save, Continue, confirmed replacement and Save/Main Menu.
- Regression for quota growth, combined mechanics, snapshot roundtrip, portal and perk restoration, corrupt primary fallback and separate-process persistence.
- Early-game seeded combat regression unchanged. Late-game balance and real Android/Windows lifecycle testing still required.

### 0.3.4 — Resonance
- [x] Independent uniformly random 120–180 second combat deadlines; stop new ordinary waves at boss entry, retain existing enemies.
- [x] New bosses have 150% of the previous maximum hull; keep attack combinations and increasing wave sizes.
- [x] Six distinct boss sound cues with four dedicated priority voices, using the existing SFX slider.
- [x] Save deadline and migrate 0.3.3 snapshots without changing their gameplay RNG or existing boss HP.
- [x] Soundtrack selection supports four additional combat tracks and two boss tracks with fallback to original audio.
- [x] Regression tests for timing, hull, save migration, audio routing and previous mechanics.
- [x] Import six new user-supplied music tracks; verify all fourteen tracks and rotation with a large swarm.
- [x] Custom 720×1280 boot splash replacing the Godot logo, composed from existing art.
- [ ] Verify audio mix and native startup on actual hardware.
- Platform release packages: Android, Linux and Windows.

### 0.4.0 — Evolution
- [x] 48 perks, 8 repeatable masteries, 6 gold legendary evolutions, no designed level ceiling.
- [x] Railgun and missile splash, electrical missile synergy, ice bursts, evolved nova/chain lightning/swarm.
- [x] Twenty accumulating boss relics with reward notification.
- [x] Sector-driven health and XP scaling, without adaptive scaling to the player's build.
- [x] Retain save schema and existing perk ranks; no retroactive relic grants.
- [x] Automated progression through level 600, actual weapon effects and relic tests, synthetic late-sector combat and graphical checks.
- [ ] Full manual late-game balance and real Android/Windows performance.

### 0.4.1 — Flow
- [x] Shuffled full-track playlists, no immediate repetitions, separate boss themes, equal-power end-of-track crossfades.
- [x] Resume interrupted combat track after boss, save music position and queue, pause crossfade correctly.
- [x] Hide boss countdown; show numeric XP.
- [x] Increase new opponents' movement speed and hull by approximately 15%, retain attack telegraphs and saves.
- [x] Regression checks for queue, actual audio playback transitions, boss resume and save lifecycle.
- [ ] Subjective audio transition and balance evaluation on physical devices.

### 0.4.2 — Resistance
- [x] Earlier first volleys, directed telegraphed rams, flanking aim, class-specific hull.
- [x] Mixed assault formations and escalating projectile budgets; gentler introductory sector.
- [x] Doubled boss hull, supplemental volleys, completed-special and minimum-time phase gates.
- [x] Regression tests covering actual attack timings, rams reaching player, all 60 boss phases and save roundtrip.
- [ ] Human playtest and late-game tuning.

### 0.4.3 — Equilibrium
- [x] Lower hull and projectile budgets by 20%; slower hostile projectiles and repeat volleys.
- [x] More reaction time for rammer and sniper attacks; slightly longer intervals between formations.
- [x] Keep early first shots and boss phase completion gates.
- [x] Four of five fixed test pilots survive the 100-second introductory test, compared with three in 0.4.2.
- [ ] Human playtest on mouse and touchscreen.

### 0.4.4 — Choice
- [x] Persistent Easy (0.4.1), Normal (0.4.3), Hard (0.4.2) profiles, not just hull multipliers.
- [x] Difficulty controls in main/pause options; touch, mouse and keyboard navigation.
- [x] Preserve existing enemies and active attacks during a change; apply new profile to new enemies.
- [x] Historical budget, hull, first-shot, boss-gate, configuration and save compatibility tests; rendered options screenshot.
- [ ] Human playtest of all three modes on mobile.
