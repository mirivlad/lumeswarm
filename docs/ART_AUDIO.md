# Художественное и звуковое направление

Техно-биолюминесцентная sci-fi эстетика: тёмная бездна, холодные светящиеся корабли и живые аномалии. Аниме-стилизация — выразительные формы, cel shading, динамические линии, ИИ-аватары, портреты боссов, cut-in при редких событиях. Не превращать игру в гачу. Читаемость опасностей важнее эффектов. Оригинальные спрайты, не копировать известных персонажей.

## Звук
Пользователь предоставляет восемь музыкальных композиций: меню, основной бой, давление, могущество, второй биом, босс, гибель, победа. Проверить реальные BPM, громкость и петли; независимые треки не считать синхронными stems. Переходы кроссфейдом или на музыкальной границе. Музыкальные события не должны задерживать игровые действия.

Звуки интерфейса, XP, уровня, артефакта, дрона — синтезируемые короткие эффекты. Взрывы, тяжёлые импакты и механика — открытые наборы, затем обработка.
- https://kenney.nl/assets/sci-fi-sounds
- https://kenney.nl/assets/digital-audio
- https://kenney.nl/assets/ui-audio
- https://kenney.nl/assets/impact-sounds
- https://freesound.org/ (фильтр CC0; CC-BY только с атрибуцией)
- https://opengameart.org/content/sci-fi-sounds

Проверять лицензию каждого файла и фиксировать источник, автора, лицензию, модификации в ASSET_LICENSES.md. Не использовать NC и ассеты с запретом распространения исходников. Пользовательская музыка включается после проверки прав на распространение. Пока никакие сторонние файлы не скачаны. Семь временных SFX генерируются скриптом tools/generate_sfx.py.

Godot audio buses: Master / Music / SFX / UI. Ограничение повторов звуков, вариации тембра, громкости, музыкальные pickup-звуки в тональности фактического трека.

## Music controller (prototype)
Two players on Music bus; fade between independent arrangements, no assumed beat alignment.
Menu and game-over events select tracks. Combat intensity uses damage, enemy density and swarm size, with a 12-second minimum hold and pressure hysteresis. Backgrounding/pause pauses playback. The second biome, boss and victory IDs are reserved until gameplay implements those events. User music is optional, local-only pending rights review.
