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
	# Whale Cove. Save IDs stay the same even where the scripts have shorter names.
	ammonite = {script = "ammonite", many = "ammonites", tints = {"Honey stone": 0xc89255, "Blue lace": 0x78a4c9, "Pyritized": 0xb69b57, "Violet agate": 0x986ebc}},
	trilobite = {script = "trilobite", many = "trilobites", tints = {"Carbon shale": 0x626774, "Pyrite": 0xb69b57, "Honey calcite": 0xe0a43a, "Black opal": 0x275275}},
	petrified_wood = {script = "wood", many = "pieces of petrified wood", tints = {"Red jasper": 0xb4452b, "Blue agate": 0x78a4c9, "Honey opal": 0xe5ac53, "Plum jasper": 0x97466d}},
	gypsum = {script = "selenite", many = "selenites", tints = {"White selenite": 0xe6e5de, "Honey": 0xe0a43a, "Celadon": 0x89c7b9, "Peach": 0xf3ad90}},
	celestine = {script = "celestine", many = "celestines", tints = {"Ice blue": 0xb5e0f0, "Sky blue": 0x72b5ed, "Vespers": 0x8069b8}},
	opal = {script = "opal", many = "precious opals", tints = {"Black opal": 0x275275, "Milk opal": 0xe6e4da, "Honey opal": 0xe5ac53, "Water opal": 0xa2d7e5}},
	amber = {script = "amber", many = "pieces of amber", tints = {"Lemon": 0xf4dd53, "Honey": 0xe0a43a, "Cognac": 0xd57326, "Cherry": 0xc82440, "Green": 0x7d9842, "Bone": 0xe7dcb0, "Black": 0x402827, "Wine": 0x932659, "Blue": 0x3984c4}},
	# Fire Horizon (27.12)
	sulphur = {script = "sulphur", many = "sulphurs", tints = {"Honey": 0xd89a24, "Golden": 0xe8b820, "Primrose": 0xe6d470, "Lemon": 0xe2d42a}},
	aragonite = {script = "aragonite", many = "aragonites",
		tints = {"Honeycomb": 0xd8a04a, "Lilac smoke": 0xa88cc0, "Wild peach": 0xe0987a, "Sea silk": 0x7cc0b4, "Hoarfrost": 0xdfe6ea}},
	obsidian = {script = "obsidian", many = "obsidians"},
	fulgurite = {script = "fulgurite", many = "fulgurites"},
	olivine = {script = "olivine", many = "olivines",
		tints = {"Sun gold": 0xb8b030, "Spring leaf": 0x8cb428, "Olive grove": 0x7a9a30, "Citron": 0xb4c040}},
	realgar = {script = "realgar", many = "realgars", tints = {"Persimmon": 0xe06a28, "Poppy red": 0xd83a1c, "Carmine": 0xb82424}},
	hematite = {script = "hematite", many = "hematites"},
	hauyne = {script = "hauyne", many = "hauynes"},
	# Proval (27.12)
	siderite = {script = "siderite", many = "siderites", tints = {"Honey": 0xd89a40, "Coffee": 0x7a4c2c, "Chestnut": 0xb06a34, "Bronze": 0x9a7038}},
	barite = {script = "barite", many = "barites",
		tints = {"Cornflower": 0x5c8cd0, "Wild honey": 0xd8a040, "Tea rose": 0xd88a98, "Glacial lake": 0x50a8a0, "Nacre": 0xdfe6ea}},
	galena = {script = "galena", many = "galenas"},
	sphalerite = {script = "sphalerite", many = "sphalerites", tints = {"Ruby blende": 0xc83a30, "Black jack": 0x3a2a24, "Cleiophane": 0x8cb440}},
	chalcedony = {script = "agate", many = "Svalbard agates",
		tints = {"Soundings": 0x3c9484, "Polar dusk": 0x8468b4, "Blue ice": 0x5c94d0, "Sea smoke": 0x8aa0b4}},
	fern = {script = "fern", many = "fossil ferns"},
	rhodochrosite = {script = "rhodochrosite", many = "rhodochrosites", tints = {"Raspberry": 0xe03a5a, "Rose": 0xe8788c, "Cherry": 0xc82440}},
}

## (22.12, the names' review with the owner) What the player reads on a badge, where her builder says it otherwise: one gene one
## name, the Mistress's things all hers, no gene called as an achievement, fewer "tides". key → name; `script/key` for one species
const LABELS := {"druzy": "Druzy", "azurite_spindle": "Mistress's spindle", "chrysocolla_scroll": "Mistress's scroll",
	"nativecu_mobius": "Mistress's loop", "aquamarine_mantle": "Mistress's mantle", "cuprite_casket": "Mistress's coffer",
	"cu_bookends": "Bookends", "cuprite_fault": "Floating tip", "emerald_tide": "Malachite rings", "aquamarine_inland_tide": "Inland sea",
	"aquamarine_tidal_well": "Hopper", "maw": "Crystal maw", "feather_k": "Full plumage", "calcite/tide": "Turquoise"}
## another mineral grown on the stone: "With quartz" (alone it read as the stone's own name)
const GUESTS := ["quartz", "malachite", "azurite", "chrysocolla", "cuprite", "nativecu", "calcite", "pyrite", "garnet", "celestine",
	"tourmaline", "assoc", "aquamarine_muscovite", "rhodo_quartz", "sph_galena", "sulphur_celestine", "sulphur_aragonite"]
## the Mistress's own things, one to a species of her mountain (The Mistress's Casket): her key → ours
const MISTRESS := {malachite_gaze = "gaze", azurite_spindle = "spindle", chrysocolla_scroll = "scroll", nativecu_mobius = "loop",
	aquamarine_mantle = "mantle", cuprite_casket = "coffer", keepers_loom = "loom"}
## the crystals grown as stepped frames (the achievement Hopper): her key → species
const HOPPERS := {hopper = "", aquamarine_tidal_well = "aquamarine"}
## gold by how it grew (Where She Danced): the root's `composition` → the collection's
const GOLD_FORMS := {dendrite = "dendrite", leaf = "leaf", wire = "wire", hopper = "crystal", octahedron = "crystal", nugget = "nugget",
	eye = "nugget", reef = "vein"}

## (22.12, owner: "a badge goes to druzy and not to the butterfly") how high a gene stands among the card's five badges, and how
## bright its badge is (Reveal): our points where it is ours (Worth), these where they say nothing of its worth; +0.6 if an
## achievement collects it. Not the price (Stones.astra_points)
const RANK := {planet = 3.0, king = 9.0, prince = 5.0, skin = 4.0, feather_k = 4.5, maw = 1.6, mineral = 0.1, hopper = 2.0,
	aquamarine_tidal_well = 2.0, chlorite = 1.6, tufts = 0.5, life_moss = 0.5, life_lichen = 0.3, life_ferns = 0.5,
	phantom = 1.5, twin = 1.5, irid = 1.3, inkspots = 1.3,
	life_flowers = 1.0, life_mushrooms = 1.3, living_tide = 2.0, pseudo = 2.4}
const RANK_OWN := 1.5      # a gene of her own, a colour, another mineral on the stone
const RANK_AWARD := 0.6

static func rank(s: Dictionary, key: String, name: String) -> float:
	var r := RANK_OWN
	if MISTRESS.has(key): r = 2.4
	elif RANK.has(key): r = float(RANK[key])
	elif key.begins_with("life_fly_"): r = float(Worth.FLY.get(key.trim_prefix("life_fly_"), 1.4)) + (0.3 if "×" in name else 0.0)
	elif Worth.TRAIT.has(key): r = float(Worth.TRAIT[key])
	elif Worth.ACC.has(key) and not key in GUESTS: r = float(Worth.ACC[key])
	return r + (RANK_AWARD if Awards.collects(s, key, name) else 0.0)

## the stone's badges (an: key → name, those in `grown`), the worthiest first: [[key, rank]…]. A second and a third kind of
## butterfly give way to the stone's own genes
static func ranked(s: Dictionary, an: Dictionary, grown: Dictionary) -> Array:
	var out: Array = []
	for k: String in an:
		if grown.has(k): out.append([k, rank(s, k, String(an[k])) - 0.001 * out.size()])
	var down := func(x: Array, y: Array) -> bool: return float(x[1]) > float(y[1])
	out.sort_custom(down)
	var flies := 0
	for e: Array in out:
		if not String(e[0]).begins_with("life_fly_"): continue
		if flies > 0: e[1] = float(e[1]) - 0.7
		flies += 1
	out.sort_custom(down)
	return out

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

## our species id of her script ("": none)
static func sid_of(script: String) -> String:
	for sid: String in LIST:
		if String(LIST[sid].script) == script: return sid
	return ""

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
