# Из чего сделаны поверхности

Три цветовые карты 2K, JPG (Diffuse) с Poly Haven, [CC0](https://polyhaven.com/license). Снимки Димитриоса Саввы и Амала Кумара.

- [Weathered Brown Planks](https://polyhaven.com/a/weathered_brown_planks) — Dimitrios Savva и Rico Cilliers. Старое волокно балок.
- [Weathered Planks](https://polyhaven.com/a/weathered_planks) — Dimitrios Savva и Dario Barresi. Царапины и потёртости.
- [Wood Planks](https://polyhaven.com/a/wood_planks) — Amal Kumar. Рисунок дубовых досок.

`../surfaces.py` раскраивает снимки по отдельным доскам и собирает из них 16 полос для своей карты дерева. Рельеф, надрезы, потёртости и цвет в игре рассчитываются отдельно. Штукатурка и камень используют сканы Poly Haven уже из [коллекции игры](../../../../godot/assets/textures/CREDITS.md) — `concrete_moss`, `rock_pitted_mossy`, `rock_04`, `rock_face_03` (все CC0).

Небо, горы и дальние склоны взяты из самой игры, из `godot/assets/ui/sky`. Остальные карты создают скрипты в родительской папке.
