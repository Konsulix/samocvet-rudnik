# Огранка III · Три мастерские

[Лист сравнения](lapidary3_check.png) · [Три огранки одновременно](lapidary3_cut.mp4) · [Журнал итераций](PROGRESS.md)

**Мой выбор — «Под лампой».** В этом варианте проще всего заметить, как на мокрой стали сначала появляется золотой отсвет, а при сколе он сменяется красным. Когда камень отрывается от круга, мастерская гаснет и свет уже расходится от самого аметиста. Этот вариант открывается по умолчанию. Для сравнения оставил ещё два.

| Сцена | Ключ запуска | Что особенно хорошо видно | Слабое место |
|---|---|---|---|
| Под лампой | `lapi_room=lamp` | Низкая точка съёмки, тёплая лампа слева, холодный край металла со стороны окна. В финале свет камня ложится веером поверх света лампы. | На тёмном экране часть привода и лапы теряются в тени. |
| Обсерватория | `lapi_room=alpine` | На зелёном мраморе видна тень маховика. Камера уходит вправо и выше, открывает водяную плёнку. Дневное небо темнеет и вокруг короны собираются кольца армиллярной сферы. | На голубой стали слабее контраст мелких искр. Солнечная точка на орбите иногда соперничает с бликом самого камня. |
| Хрустальная шахта | `lapi_room=grotto` | Свет из расщелины, сланец, камень по центру. Шкала лежит поперёк нижнего края круга. В финале в воздух поднимаются светящиеся крупинки. | Шкала закрывает часть переднего обода. Зелёный отсвет на латуни и россыпь в финале сильнее уводят сцену в фэнтези. |

Для ручной проверки подойдёт такой запуск из корня проекта. В последнем аргументе можно подставить любой из трёх ключей.

```powershell
$G = "$env:USERPROFILE\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe"
& $G --headless --path godot --import
& $G --path godot -- save=lapi quiet screen=stones fill=14 ui=lapidary lapi_room=grotto
```

## Как устроена сцена

- У станка появилась объёмная столешница с латунной кромкой. На неё падает тень от одного основного источника. Небо для отражений, боковой свет и цвет металла зависят от комнаты. При нажиме небольшой источник под камнем подсвечивает сталь в цвет оценки.
- На общем плане шесть пробных огранок лежат в гнёздах выдвижного ящика. При наезде он задвигается, остаются схема короны и павильона, счётчик, три отметки сколов и подсказка. В финале ящик снова поднимается под печать и цену. Интерфейс остаётся двухмерным. Схемы теперь дальше от заголовка, взгляд чаще уходит вниз.
- Камера поворачивается вокруг точки над диском. Для выбора ближайшей грани оставил исходное направление на игрока, чтобы ракурс не менял поведение свайпа. При подъёме камня камера возвращается к общему для трёх сцен углу. Приглушил короткую белую вспышку, чтобы в ней оставался цвет.
- Дальний план остаётся плоским. При наезде он смещается и теряет резкость отдельно от станка. У моста, лампы и гор нет собственного объёма. Свет от искр приближённый, у каждой искры отдельного источника нет.

Заготовку из второй итерации, модель, привод с призрачной рукой, посадку на сталь, воду, шлам, искры, плоскости огранки и шейдер геммы сохранил. В [lapidary.gd](../../godot/scripts/screens/lapidary.gd) менял постановку и интерфейс. Для дальнего плана добавил [lap_room.gdshader](../../godot/shaders/lap_room.gdshader). Генератор, карточку и расчёт стоимости не менял.

## Как сравнивать

На листе сверху идёт вторая итерация, ниже те же пять моментов в трёх новых мастерских. Для каждой строки снял кадры 24, 89, 247, 852 и 911 с разрешением 780 × 1688. В последнем столбце намеренно одна и та же карточка. В каждой строке это отдельный возврат из игры. В видео слева направо идут лампа, обсерватория и шахта. Первый срез виден около 2,8 с, Good около 5,8 с, скол около 8,1 с, подъём камня около 25,7 с. Видео без звука, игровые звуки прежние.

Ролик длится 32,37 с. Декодировал все 971 кадр H.264 при 30 кадрах/с, 1484 × 1104. Зависших кадров в трёх колонках не обнаружил. Сравнил по 11 кадров каждой колонки с исходными снимками после уменьшения. Наибольшая средняя абсолютная разница составила 2,96 из 255 на канал.

Снял аметист № 5005 по сценарию второй итерации. Во временном скрипте воспроизвёл порядок граней и нажатия. Для видео привязал покачивание камня, дыхание руки и пульсацию подсказок к номеру кадра, чтобы скорость записи на диск не ускоряла движение. Скрипт съёмки в игру не входит. В игре можно по-прежнему вращать камень и выбирать грани внутри группы. Число шагов берётся из огранки.

- Во всех четырёх проходах совпали моменты и оценки 19 нажатий. Получилось 17 Perfect, один Good, один скол. Ранг S, качество 0,93, состояние 87, вес 12,3 карата, цена выросла со 176 до 562 монет. Контрольная сумма 74 сохранённых плоскостей — `1900124650`.
- Отдельно проверил алмаз с розой в шахте. За 9 ходов получились A, 18,3 карата, 402 монеты. У зонального граната с изумрудной огранкой под лампой три скола подряд дали досрочный финал D, состояние 45, 5,8 карата и 133 монеты.
- Каждые 30 кадров проверял материалы потомков экрана. В начале у 28 из 31 элемента CanvasItem стоял `BoardSprites.plain_material()`, у трёх — собственный материал. Пустых материалов в проверках не было. В итоговых запусках ошибок скриптов и шейдеров нет. При выходе Godot предупреждает об оставшихся объектах ObjectDB.

## Стоимость отрисовки

Godot 4.7.2, Forward Mobile, Vulkan, NVIDIA GeForce RTX 4060 Laptop GPU. В таблице — медиана и 95-й процентиль в мс на кадр по `RenderingServer.viewport_get_measured_render_time_gpu`. На iPhone не проверял производительность, вид материалов и управление пальцем.

| Сцена | Только дальний план | 3D станка с камнем | Основной вьюпорт игры |
|---|---:|---:|---:|
| Итерация 2 | 0,270 / 0,273 | 1,461 / 6,298 | 0,510 / 2,977 |
| Под лампой | 0,380 / 0,384 | 1,563 / 8,295 | 0,658 / 4,015 |
| Обсерватория | 0,380 / 0,382 | 2,020 / 9,419 | 0,708 / 4,066 |
| Хрустальная шахта | 0,380 / 0,382 | 1,608 / 8,320 | 0,653 / 4,020 |

**Дальний план** измерил отдельно в одном запуске. Четыре варианта крупного плана поочерёдно рисовались в одном вьюпорте 780 × 1688. По четыре блока из 52 кадров на вариант, первые 20 в каждом отбросил, осталось по 128 отсчётов. Прибавка медианы **0,110 мс**. Новый шейдер берёт четыре пробы текстуры с выбором уровня детализации. Нижние 218 точек под ящиком не закрашивает. Циклов и чтения экрана нет.

**Два игровых вьюпорта** измерены на кадрах 100–759 отдельных проходов, по 660 отсчётов при 780 × 1688 с MSAA 4× в 3D. В основном вьюпорте видны и остальные слои игры. Значения сильно гуляют с нагрузкой ноутбука, рядом встречаются одинаковые отсчёты. По этой серии нельзя точно приписать всю разницу новой сцене или предсказать частоту кадров на телефоне. Столбцы складывать не следует.

Семь новых WebP по 1024 × 1024 занимают вместе 1,61 МБ в репозитории. За раз нужны две текстуры в подвале и шахте или три в обсерватории. Для RGBA8 с уровнями детализации это примерно 10,7 или 16 МиБ до учёта особенностей устройства. Исходники создал встроенным imagegen, подготовил к импорту через FFmpeg.


<details>
<summary>Семь исходных запросов к встроенному imagegen и пути к текстурам</summary>

**`godot/assets/lapidary/lamp.webp`**

> Use case: stylized-concept. A square environmental background texture for a cinematic fantasy lapidary game. A still frame from a stunning atmospheric 3D film. Interior of the jeweller's tiny workshop in a medieval stone vault at night, camera level with the top of a dark wooden table looking across it. Dominant focal point at x=24%, y=41%: ONE antique brass oil lamp with a bright glowing honey flame in a tall glass chimney and wide dark metal reflector shade, on the back shelf. Soft warm halation, haze catching a beam of amber light to the right, sparks of golden dust. A few dark glass bottles with corks and silhouettes of brass dividers on right edge, scattered small raw quartz clusters near edges. Faint cold turquoise moonlight from a slim tall arched leaded window with lattice in deep background at x=77%. Strong chiaroscuro. Deep petrol blue-black shadows in the whole centre and corners, a quiet dark empty area in middle for game object added later. Everything sits on a back shelf at y=69%, horizontally level, bottom 30% is EMPTY very dark smooth walnut wood countertop extending to bottom edge, no front edge. Rich detailed tactile materials, softened focus, artistic, moody, expensive, magical realism. No text, no humans, no central object, no machine, no UI, no border.

**`godot/assets/lapidary/walnut.webp`**

> Use case: stylized-concept. A square game texture. Product shot straight-on, orthographic, no perspective. An exquisite antique lapidary's dark walnut wood drawer FRONT PANEL fills the entire square image from edge to edge, no background. Almost all of it is EMPTY flat dark espresso brown polished walnut burl, subtle beautiful wood grain. The top 6% along the entire top edge is a thick bevelled horizontal varnished raised wood moulding with a thin strip of golden brass catching bright amber lamplight. Thin brass string inlay lines along the left and right edges. Tiny exquisite engraved antique gold filigree arabesque leafy metal corner protectors with small round brass screws in the four outermost corners taking up just 8% width each. The central 85% is absolutely EMPTY, flat rich DARK smooth wood with quiet grain for text to be added later. Very subtle golden warm illumination from upper left. Lush, tactile, weathered antique materials rendered in a gorgeous painterly cinematic fantasy RPG style. No handles, no knob, no keyhole, no lettering or type, no symbols, no central ornament, nothing in the middle. One panel, edges parallel to image edges, no margins.

**`godot/assets/lapidary/alpine.webp`**

> Use case: stylized-concept. A square environmental background texture for a cinematic fantasy lapidary game. A still frame from a stunning atmospheric 3D film. Morning high above a turquoise alpine lake and distant snow-capped rocky mountains, view out from the open arched loggia of an antique astronomer's mountain observatory, dreamlike sea of clouds, epic scale. View framed on left and right by narrow ivory marble pillars, very fine filigree brass celestial arcs and star motifs lining upper corners. On the FAR RIGHT ONLY a richly detailed antique gilded brass armillary sphere on a low stone parapet. Snowy peak in upper left third, high thin scattered clouds, a few dark pine tree tops on left below. An airy cyan sky. Strong directional warm white sunlight from the right, glints on brass, cool shadows. Large area of quiet sunlit misty aqua air in centre for game object added later. Parapet top horizontally level across image at y=69%, bottom 30% is EMPTY smooth pale ivory marble countertop extending to bottom edge, no front edge. Rich detailed tactile materials, magical realism, exquisite hand painted quality. No text, no humans, no central object, no machine, no UI, no border.

**`godot/assets/lapidary/ivory.webp`**

> Use case: stylized-concept. A square game texture. Product shot straight-on, orthographic, no perspective. An exquisite antique astronomer's drawer FRONT PANEL fills the entire square image from edge to edge, no background. Almost all of it is EMPTY flat pale ivory marble with very subtle veins. The top 6% along the entire top edge is a horizontal raised antique gold moulding with a thin strip of rich teal enamel catching bright sunlight. Fine metallic gold inlay lines along the left and right edges. Tiny exquisite engraved antique gold celestial corner ornaments with little gold stars and gold arcs, in the four outermost corners taking up just 8% width each. The central 85% is absolutely EMPTY, flat rich LIGHT ivory for text to be added later. Very subtle warm sunlight from upper right. Lush, tactile, weathered antique materials rendered in a gorgeous painterly cinematic fantasy RPG style. No handles, no knob, no keyhole, no lettering or type, no symbols or central ornament, nothing in the middle. One panel, edges parallel to image edges, no margins.

**`godot/assets/lapidary/verde.webp`**

> Use case: stylized-concept. A square diffuse texture for a 3D game, EXACTLY overhead orthographic, a seamless slab of polished deep turquoise verde antique marble on an old astronomer's workbench. Lush painterly and detailed like an expensive fantasy RPG game asset, realistic, moody teal and malachite shades, cloudy uneven mineral mottling, a few very fine veins of pale sage white mineral and occasional hairline veins of gold, subtle fine scratches, slightly worn. Inlaid antique brass decoration: at the top running across the full width right near the top edge two fine straight horizontal parallel gold lines with tiny engraved stars, a very narrow trim. In the lower half only, broad concentric arcs and fine radial ticks of an engraved golden astrolabe marking around an invisible circle centred on the slab, much wider than half the slab. Completely flat, dark, restrained, subtle tasteful gold inlay, no text, no numbers, no symbols, no 3D objects, no border on sides. Entire image filled edge to edge by the stone, flat ambient light with no shadows or reflections.

**`godot/assets/lapidary/grotto.webp`**

> Use case: stylized-concept. A square environmental background texture for a cinematic fantasy lapidary game. A still frame from a stunning atmospheric 3D film. View from a tiny makeshift workshop ledge inside an immense subterranean gemstone mine. A breathtaking forest of huge slender translucent sea-green and luminous aquamarine quartz crystals catching beams of cold cyan light from above, towering on the left and far right edges, deep black jagged rocks framing them. A small distant timber scaffolding with a rope bridge crossing the chasm, lanterns glowing like tiny copper embers, in upper right. Clouds of bright turquoise mist deep below, behind the bridge. Tiny warm sparks. A quiet area of deep dark blue negative space in middle for the game object added later, crystal clusters only at edges, tallest is at left extending into the top edge of the image. Dark vignette. Low rough black slate ledge across the full width horizontally at y=69%, bottom 30% completely dark. Luminous, moody, painterly, richly detailed tactile materials, cinematic, sophisticated realism. Palette teal and indigo, no purple or pink. No text, no humans, no central object, no machine, no UI, no border.

**`godot/assets/lapidary/slate.webp`**

> Use case: stylized-concept. A square game texture. Product shot straight-on, orthographic, no perspective. An ancient lapidary work surface panel made of one flat slab of deep midnight blue-black slate fills the entire square image from edge to edge, no background. Almost all of it is EMPTY flat dark slate with subtle weathered speckled stone grain. The top 4% along the entire top edge is a rugged chipped bevelled rock edge with a thin strip of raw glowing turquoise crystals visible inside the crack, running horizontally across it, irregular and very natural. Two tiny delicate geometric engraved silver corner inlays in the upper outermost left and right corners like art deco facets. The central 90% is absolutely EMPTY, flat rich DARK smooth slate stone with quiet grain for text to be added later. Very subtle cool blue illumination from upper left. Lush, tactile, weathered antique materials rendered in a gorgeous painterly cinematic fantasy RPG style. No lettering or type, no symbols, no central ornament, nothing in the middle. One panel, edges parallel to image edges, no margins.

</details>
