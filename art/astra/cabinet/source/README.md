# Из чего сделаны поверхности

Цветовые карты JPG (Diffuse) с Poly Haven, [CC0](https://polyhaven.com/license). Дерево в разрешении 2K, штукатурка 1K.

- [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks) — Dimitrios Savva и Rico Cilliers. Старое волокно балок.
- [Weathered Planks](https://polyhaven.com/a/weathered_planks) — Dimitrios Savva и Dario Barresi. Царапины и потёртости.
- [Wood Planks](https://polyhaven.com/a/wood_planks) — Amal Kumar. Рисунок дубовых досок.
- [Grey Plaster 02](https://polyhaven.com/a/grey_plaster_02) — Rob Tuytel. Шероховатость штукатурки.

`../surfaces.py` раскраивает снимки по отдельным доскам и собирает из них 16 полос для своей карты дерева. Рельеф, надрезы, потёртости и цвет в игре рассчитываются отдельно. Штукатурка и камень используют сканы Poly Haven уже из [коллекции игры](../../../../godot/assets/textures/CREDITS.md) — `concrete_moss`, `rock_pitted_mossy`, `rock_04`, `rock_face_03` (все CC0).

Дымка Млечного Пути взята из самой игры, из `godot/assets/ui/sky/night.png`. Её проекцию и россыпь звёзд строит `../outside.py`. Два отдельных дальних плана созданы для кабинета в ImageGen. `spruces.png` — безлюдный заснеженный ельник, `pass.png` — долина с рекой и огнями посёлка. Оригиналы с прозрачным небом скрипт копирует в игру без обработки. Движение камеры, снег, луна и подсветка — в шейдере.

## Мебель и ткани

[prints.py](../prints.py) собирает `prints.png` из плоских рисунков на утверждённых листах [ковра](../things/carpet.jpg), [гобелена](../things/tapestry.jpg) и [книги на столе](../things/desk.jpg). В тот же атлас попали две исходные текстуры `lap` и `plate` из [игрового станка](../../../../godot/assets/lapidary/machine.glb). Складки, кисти, переплёт и страницы построены в Blender. Находки в витрине игра получает из коллекции игрока при открытии экрана.

[upholstery.py](../upholstery.py) формирует бесшовную карту `nap.png` 512 × 512. В RGB записаны потёртости и наклоны поверхности кожи, в альфа-канале — переплетение нитей и ворс. [illuminate.py](../illuminate.py) рассчитывает обе карты света по геометрии всей комнаты.
