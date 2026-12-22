# Общий модуль common/loom (Keeper's loom) — как подключить


Взять [скрипт](../godot/scripts/astra/common/loom.gd), его `KEY` и `LABEL`. Вызвать привязку только при выпадении гена. Пример аквамарина с рисунком [WEAVE](../godot/scripts/astra/aquamarine.gd) выглядит так.

```gdscript
const Loom := preload("res://scripts/astra/common/loom.gd")
Loom.bind(mat, sd, lead.frame, lead.height, lot.hand, WEAVE,
    {metal=Vector3(1.23,0.222,0.062), density=1.0, thick=1.07, low=0.105, high=0.946})
```

`frame` задаёт оси призмы, Y идёт от основания, высота измеряется в радиусах, `hand` равен ±1. Рисунок содержит до четырёх нитей по девять узлов `Vector4` на каждую. Компоненты по порядку задают смещение поперёк, долю высоты, глубину к зрителю и радиус нити. У модуля свой поток случайных чисел.

* `metal` задаёт линейный RGB, `density` — долю нитей от 0 до 1 с округлением вверх, `thick` — множитель радиуса.
* `low/high` ограничивают высоту, `width` масштабирует рисунок по горизонтали и в глубину, `side/depth` сдвигают его в радиусах. `speed` задаёт число проходов в секунду, по умолчанию 0,12.

Подключить [шейдер](../godot/shaders/astra/common/loom.gdshaderinc) и в ветке гена смешать результат с телом по альфе. Здесь `p,d` — начало и единичное направление луча в призме, `reach` — путь до выхода, `pixel` — размер пикселя в тех же единицах, `frame` переводит из призмы в пространство камеры.

```glsl
#include "res://shaders/astra/common/loom.gdshaderinc"
// Внутри функции расчёта включений
vec4 wire = loom(p,d,reach,pixel,frame,absorption*0.39,time);
body = mix(body,wire.rgb,wire.a);
```

