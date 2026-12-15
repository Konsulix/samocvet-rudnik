# Сканы породы и освещение

Все материалы — с [Poly Haven](https://polyhaven.com), лицензия CC0 (можно использовать без ограничений).

- `rock_pitted_mossy` — пористый песчаник (известняк в игре)
- `rock_boulder_cracked` — растрескавшийся валун (железняк)
- `rock_face_03` — тёмная скала (базальт)
- `lichen_rock` — камень с лишайником (кварцит)
- `../hdri/studio_small_09_1k.hdr` — фотостудия для отражений
- раковины ископаемых (`SpecFossil`, шейдер `fossil.gdshader`) — сканы, непохожие на породу, чтобы раковина не
  сливалась с плитой: `marble_rock_02` (кремовый известняк), `marble_rock_03` (бурый кальцит), `rock_surface`
  (серая и пиритовая), `dark_rock` (тёмная)
- окаменелое дерево (`SpecWood`, шейдер `branch.gdshader`): `bark_willow_02` (кора опаловых веточек)

Разрешение 1K, чтобы телефону хватало памяти. Карта высот (`_disp_`) выдавливает рельеф в геометрии породы.

## Растения (`assets/plants/`)

Модели с Poly Haven, CC0: `moss_01` (веточки мха), `grass_bermuda_01` (травинки и проростки),
`grass_medium_02` (пучки травы), `fern_02` (папоротник). Цветовые карты взяты в PNG с прозрачностью;
у папоротника прозрачность склеена из отдельной карты Alpha.

## Подушка мха (`assets/plants/moss_bed/`)

Своя бесшовная текстура: в Blender рассыпаны ~2600 сканированных веточек `moss_01` (Poly Haven, CC0)
плиткой с переносом через края и отрендерены сверху — цвет, нормали, высота.
Скрипт: `prototype/tools/blender/bake_moss_bed.py`.

## Эффекты (`assets/fx/`)

`lightning_strands.png` — «lightnings» by hdst, OpenGameArt, CC0. Рваные нити разряда:
ими ломается ядро молнии и рвутся края свечения.

## Золото кинцуги (`assets/textures/gold/`)

Своя бесшовная текстура чеканного золота (вмятины, царапины, налёт в бороздках):
`prototype/tools/make_gold.py`. Цвет — тот же, что у самородного золота.

## Серебро серебряного канта (`assets/textures/silver/`)

Та же своя бесшовная текстура чеканного металла, в серебре, с чёрным налётом в бороздках:
`prototype/tools/make_gold.py <out> silver`.

## Сканы ископаемых (дерево, янтарь, фульгурит)

Poly Haven (polyhaven.com), CC0: `bark_willow_02`, `pine_bark` (кора спилов и веточек), `grey_oak_veneer_02`
(волокно бока плиты и излома), `dense_sand` (песчаная корка фульгурита), `mud_cracked_dry_03` (растрескавшаяся
корка янтаря).
ambientCG (ambientcg.com), CC0: `tree_end/` — TreeEnd001–004 (торцы брёвен: кольца, лучи, трещины на грани спила,
берётся только яркость), `onyx/` — Onyx006/010/013/015 (полосы халцедона, агатовых линз, каймы и разводы яшмы),
`weathered_wood/wood_040.jpg` — Wood040 (выветренное волокно коряги).
- `marble_cliff_05/`, `rock_04/` — Poly Haven (CC0), https://polyhaven.com/a/marble_cliff_05, https://polyhaven.com/a/rock_04 — white gypsum rock and Etna lava of the Fire Horizon finds.

- `sakura_bark/`, `jolcham_oak_bark_01/` — Poly Haven (https://polyhaven.com/a/sakura_bark, https://polyhaven.com/a/jolcham_oak_bark_01), CC0. Bark of the trees on the skulls (`shaders/bark.gdshader`).
- `concrete_moss/` — Poly Haven (CC0), Rob Tuytel, https://polyhaven.com/a/concrete_moss — the moss on the spring card's brass frame (`shaders/card_spring_frame.gdshader`).
