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
		tints = {"Honey": 0xe0a43a, "Clear": 0xdfe6ea, "Blue": 0x3f73c9, "Rose": 0xe8a0b4, "Turquoise": 0x7fc4c8, "Tide": 0x7fc4c8, "Fig": 0xb8688f}},
	pyrite = {script = "pyrite", many = "pyrites"},
	alexandrite = {script = "alexandrite", many = "alexandrites", shades = ["green", "blue_green"],
		tints = {"Green": 0x2f9e5a, "Blue-green": 0x30c0b4}},
	# Copper Mountain (22.12)
	malachite = {script = "malachite", many = "malachites"},
	azurite = {script = "azurite", many = "azurites"},
	chrysocolla = {script = "chrysocolla", many = "chrysocollas"},
	nativecu = {script = "nativecu", many = "native coppers"},
	cuprite = {script = "cuprite", many = "cuprites",
		tints = {"Carmine cuprite": 0xc01f3c, "Steely cuprite": 0x9c4456, "Cochineal ore": 0xe0583a}},
	aquamarine = {script = "aquamarine", many = "aquamarines",
		tints = {"Glacier blue": 0xa9d3e2, "Shoal blue": 0x74bfd2, "Lagoon beryl": 0x4fb0b4, "Santa Maria": 0x2f7fc4}},
	emerald = {script = "emerald", many = "emeralds",
		tints = {"Taiga green": 0x24a858, "Chrome meadow": 0x48cc66, "Blue fir": 0x24ac8c, "Velvet chrome": 0x1c9646}},
}

## (22.12, the names' review with the owner) What the player reads on a badge, where her builder says it otherwise: one gene one
## name, the Mistress's things all hers, no gene called as an achievement, fewer "tides". key → name; `script/key` for one species
const LABELS := {"druzy": "Druzy", "azurite_spindle": "Mistress's spindle", "chrysocolla_scroll": "Mistress's scroll",
	"nativecu_mobius": "Mistress's loop", "aquamarine_mantle": "Mistress's mantle", "cuprite_casket": "Mistress's coffer",
	"cu_bookends": "Bookends", "cuprite_fault": "Floating tip", "emerald_tide": "Malachite rings", "aquamarine_inland_tide": "Inland sea",
	"aquamarine_tidal_well": "Hopper", "maw": "Crystal maw", "feather_k": "Full plumage", "calcite/tide": "Turquoise"}
## another mineral grown on the stone: "With quartz" (alone it read as the stone's own name)
const GUESTS := ["quartz", "malachite", "azurite", "chrysocolla", "cuprite", "nativecu", "calcite", "pyrite", "garnet", "celestine",
	"tourmaline", "assoc", "aquamarine_muscovite"]
## the Mistress's own things, one to a species of her mountain (The Mistress's Casket): her key → ours
const MISTRESS := {malachite_gaze = "gaze", azurite_spindle = "spindle", chrysocolla_scroll = "scroll", nativecu_mobius = "loop",
	aquamarine_mantle = "mantle", cuprite_casket = "coffer", keepers_loom = "loom"}
## the crystals grown as stepped frames (the achievement Hopper): her key → species
const HOPPERS := {hopper = "", aquamarine_tidal_well = "aquamarine"}
## gold by how it grew (Where She Danced): the root's `composition` → the collection's
const GOLD_FORMS := {dendrite = "dendrite", leaf = "leaf", wire = "wire", hopper = "crystal", octahedron = "crystal", nugget = "nugget",
	eye = "nugget", reef = "vein"}

static func label(script: String, key: String, name: String) -> String:
	if LABELS.has(script + "/" + key): return LABELS[script + "/" + key]
	if LABELS.has(key): return LABELS[key]
	if key in GUESTS and not name.begins_with("With "): return "With " + name.substr(0, 1).to_lower() + name.substr(1)
	return name.substr(0, 1).to_upper() + name.substr(1)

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
