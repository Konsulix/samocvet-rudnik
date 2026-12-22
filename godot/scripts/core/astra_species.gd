class_name AstraSpecies
## Every species Astra builds, in one table: to bring a new one into the game, add its line here and run the gene tables
## (docs/astra-connect.md). The rest reads it: finds (Stones.astra_mark), badges and prices, awards, the lapidary's gem
## colour, guests from older mines, skulls (as soon as skull.gd has the mineral), the admin, old saves (Save._astra_port).
##   script — scripts/astra/<script>.gd; many — the plural the admin shows
##   shades — her keys that are only a shade or the species' everyday colour: no badge, no price (docs/astra-gene-matrix.md)
##   tints  — her palette names → the colour of a gem cut from such a stone (none: the species' colour)
##            (a gem darkens and reddens what it is given: look at tests/gem_colours before settling one; a colour changed
##            here goes with its old value into Save.GEM_WAS, so the gems cut before follow)
##   own    — her rocks that are the species' own (Glass Half Full)
const LIST := {
	quartz = {script = "quartz", many = "rock crystals", own = ["gneiss"]},
	smoky = {script = "smoky", many = "smoky quartzes", shades = ["smoky"], own = ["rose_granite", "leucogranite"],
		tints = {"Smoky": 0xb8946c, "Morion": 0x2a2420}},
	amethyst = {script = "amethyst2", many = "amethysts", own = ["quartzite"], tints = {"Ametrine": 0xb07ac0}},
	fluorite = {script = "fluorite", many = "fluorites", tints = {"Green": 0x2f9e5a, "Violet": 0x8a4fc8, "Blue": 0x3f73c9,
		"Honey": 0xe0a43a, "Clear": 0xdfe6ea, "Wild rose": 0xe07aa6, "Rainbow bands": 0x5fb3a0}},
	garnet = {script = "garnet", many = "garnets", shades = ["wine"],
		tints = {"Wine": 0xc8283f, "Hessonite": 0xe3a050, "Demantoid": 0x5fae3a, "Spessartine": 0xff9628}},
	gold = {script = "gold", many = "gold"},
	calcite = {script = "calcite", many = "calcites", shades = ["honey", "clear"], own = ["limestone", "dolomite"],
		tints = {"Honey": 0xe0a43a, "Clear": 0xdfe6ea, "Blue": 0x3f73c9, "Rose": 0xe8a0b4, "Tide": 0x7fc4c8, "Fig": 0xb8688f}},
	pyrite = {script = "pyrite", many = "pyrites"},
	alexandrite = {script = "alexandrite", many = "alexandrites", shades = ["green", "blue_green"],
		tints = {"Green": 0x2f9e5a, "Blue-green": 0x30c0b4}},
	# Copper Mountain (22.12)
	malachite = {script = "malachite", many = "malachites"},
	azurite = {script = "azurite", many = "azurites"},
	chrysocolla = {script = "chrysocolla", many = "chrysocollas"},
	nativecu = {script = "nativecu", many = "native coppers"},
	cuprite = {script = "cuprite", many = "cuprites",
		tints = {"Carmine cuprite": 0x8e1420, "Steely cuprite": 0x54161f, "Cochineal ore": 0xa3261c}},
	aquamarine = {script = "aquamarine", many = "aquamarines",
		tints = {"Glacier blue": 0xa9d3e2, "Shoal blue": 0x74bfd2, "Lagoon beryl": 0x4fb0b4, "Santa Maria": 0x2f7fc4}},
	emerald = {script = "emerald", many = "emeralds",
		tints = {"Taiga green": 0x14803f, "Chrome meadow": 0x22a14a, "Blue fir": 0x127a5c, "Velvet chrome": 0x0c6b35}},
}

## our species id → her script
static func scripts() -> Dictionary:
	var out := {}
	for sid: String in LIST: out[sid] = String(LIST[sid].script)
	return out

static func shades(sid: String) -> Array:
	return (LIST.get(sid, {}) as Dictionary).get("shades", [])

static func own_rock(sid: String) -> Array:
	return (LIST.get(sid, {}) as Dictionary).get("own", [])

## a gem's colour by her colour's name (sRGB); null — none of its own
static func tint(sid: String, name: String) -> Variant:
	var t: Dictionary = (LIST.get(sid, {}) as Dictionary).get("tints", {})
	return Color.hex((int(t[name]) << 8) | 0xff) if t.has(name) else null

## can her skull grow this mineral (skull.gd MINERALS)
static func on_skull(sid: String) -> bool:
	if not LIST.has(sid): return false
	var m: Dictionary = (load("res://scripts/astra/skull.gd") as GDScript).get_script_constant_map().get("MINERALS", {})
	return m.has(String(LIST[sid].script))
