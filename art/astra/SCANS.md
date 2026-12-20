# Astra · сканы для аметиста

Источники и условия использования приведены по файлам [fungi/CREDITS.md](../../godot/assets/specimen/fungi/CREDITS.md) и [fern3d/CREDITS.md](../../godot/assets/specimen/fern3d/CREDITS.md) из проекта. Модели уже были облегчены, развёрнуты и снабжены запечёнными картами цвета и нормалей.

| Файлы | Скан и автор | Лицензия |
|---|---|---|
| `frond_a`, `frond_b` | [Asian Royal Fern, Osmunda japonica](https://sketchfab.com/3d-models/86c2963c7e4c4f719caf11f70d025b66) · ffish.asia / floraZia.com | CC0 |
| `agaric_gold_a`, `agaric_gold_b` | Amanita muscaria mushroom · JevinJ · [первый](https://sketchfab.com/3d-models/fc4ad155dc954025886425388f714135) и [второй](https://sketchfab.com/3d-models/e5964d20519f41afba07e01cf1aa96a4) сканы | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `agaric_red` | [Fly Agaric Mushroom](https://sketchfab.com/3d-models/d6c3876f091b4de49a38553a177bab0f) · timothyhsu | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `bolete_wine` | [Orange-cap boletus (mushroom)](https://sketchfab.com/3d-models/733f5aa1fba94b139b01691b12559353) · Ivga | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `bolete_suede`, `panther_0`, `panther_1`, `panther_2` | Suede Bolete и White Panther Cap · [ffishAsia-and-floraZia](https://sketchfab.com/ffishAsia-and-floraZia) | CC0 |

[Подготовка геометрии](bake_scans.gd) сохраняет вершины, индексы, UV, нормали и касательные из импортированных OBJ в сжатые ресурсы `godot/assets/astra/*_scan.res`. Генератор располагает и масштабирует их, корректирует края вблизи кварца, меняет оттенок и затенение материала. Исходные текстуры подключаются из проекта.

Для молодого побега [отдельный скрипт](make_shoot.gd) строит двустороннюю сетку переменной толщины по маске `fern3d/shoot.png`. Источник этого изображения отдельно в файле о вайях не указан. Для мха использованы цвет и нормали из фотосканов `textures/concrete_moss` (CC0 по материалам проекта).

Оба скрипта запускаются с флагами `--headless --path godot --script` и абсолютным путём к выбранному файлу после импорта проекта. Для игры повторять подготовку не требуется.
