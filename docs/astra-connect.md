# Как подключить новый вид Астры к игре

Перенос вида — это одна запись и три команды. Делать, когда вид принят и влит.

1. **Запись** в `godot/scripts/core/astra_species.gd` (`AstraSpecies.LIST`): наш id вида, её скрипт, множественное число для админки;
   если есть — `shades` (оттенки без плашки), `tints` (имя палитры из меты `astra_palette` → цвет огранённой геммы), `own` (родная порода).
2. **Таблицы генов** (секунды, если у построителя есть `static func genes(seed)`):
   ```
   godot --headless --path godot res://tests/astra_census.tscn -- save=c quick sp=<скрипт> n=1500 out=user://c.json
   godot --headless --path godot res://tests/astra_census.tscn -- save=c merge=user://c.json
   godot --headless --path godot res://tests/astra_census.tscn -- save=c seeds=user://c.json
   ```
   Остальные виды в `gene_index.json` (админка) и `seed_genes.json` (гости) остаются как были.
3. **Проверка**: `res://tests/astra_check.tscn` (общие гены) и `res://tests/port_check.tscn -- save=c area=<рудник> n=60 [sp=<вид>]` — находки
   рудника строятся Астрой, цена, вес, метки ачивок, растения. Плюс карточки глазами.

Само собой подхватывают: находки (`Stones.astra_mark`), плашки и цена, вес, ачивки, цвет геммы, гости из прошлых рудников,
админка, перевод старых сохранений (`Save._astra_port`, каждый вид один раз), слой жизни. Черепа — как только минерал появится в
`skull.gd MINERALS`; до того такой череп строит прежний построитель.

Руками остаётся одно: проверить в `awards.gd` строки, завязанные на вид, — есть ли у её камня то, что они просят.
