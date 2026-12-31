class_name SpecGenome
extends RefCounted
## The recipe a specimen is grown from. Every find is a mix of a handful of genes:
## the host rock and its colour, the crystal form, the crystal colour and size, and the rare traits
## (silver rims, eaten edges, gold flecks, bubbles, a twin, an anomaly, moss...).
## The genes are read from the find's seed and traits, so the same find always grows the same way,
## and the reveal card can tell the player what they got.

const ROCK_N := {basalt = "basalt", slate = "black slate", shale = "grey shale", black_shale = "black shale", siltstone = "siltstone", marl = "cream marl", concretion = "ironstone concretion", ironstone = "ironstone", limestone = "limestone", quartzite = "quartzite", gypsum = "white gypsum rock", lava = "Etna lava"}
const FORM_N := {single = "single crystal", cluster = "cluster", columnar = "columnar", radial = "radial spray", rosette = "rosette",
	floater = "floater", slabs = "slabs", hopper = "hopper cubes", pile = "rubble pile", hexplates = "hex plates",
	tablets = "window panes", barrels = "barrels", jackstraw = "jackstraw needles", balls = "blade balls", fans = "blade fans", staircase = "hopper staircase", grapes = "bubble crust", pencils = "pencils", slice = "polished slice",
	geode = "geode", nugget = "nugget", botryoid = "botryoidal", vein = "vein in quartz", spray = "column spray", platestack = "plate stack", gwindel = "gwindel", septaria = "septarian nodule", hair = "hair sprays", coxcomb = "cockscomb", starburst = "star discs", sawn = "sawn and polished", dendrite = "metal tree", xenolith = "lava bomb", obsidian = "volcanic glass", simetite = "simetite", petrified_wood = "petrified wood", fulgurite = "fulgurite", fern = "fossil leaf", flower_quartz = "flower in stone", amber = "amber", trilobite = "trilobite", pearl = "pearl"}
const SIZE_N := ["small", "medium", "large", "giant"]
## the traits a skull shows (the rest are lost on it, of): moss, and the colour of its crystals
const SKULL_SEEN := ["moss", "aurora", "anomaly", "irid"]
const ACC_N := {pompom = "fibre puffs", straw = "golden strands", lichen = "lichen", needles = "needles", crust = "crystal crust",
	dust = "hematite dust", inkspots = "dark inclusions", clouds = "colour clouds", fronds = "fern fronds", flowers = "flowers", mushrooms = "mushrooms",
	halves = "both halves", inner_light = "inner light", pocket = "crystal pocket",
	nacre = "ammolite nacre", sutures = "suture lines", ch_calcite = "honey calcite fill", ch_white = "white calcite fill",
	ch_pyrite = "pyrite fill", ch_agate = "agate fill", ch_ammolite = "ammolite mosaic fill",
	rings = "growth rings", opal = "opal", bark = "bark", checks = "cracks", sea = "sea-worn", celestine = "celestine blades", sulphur = "sulphur crust", orpiment = "orpiment", rockcrystal = "quartz crystals", barite = "barite blades", ob_black = "jet-black glass", ob_snowflake = "snowflake obsidian",
	ob_mahogany = "mahogany obsidian", ob_rainbow = "rainbow sheen", ob_tears = "Apache tears",
	cu_float = "float copper", cu_slab = "polished slab", cu_bookends = "bookend pair",
	heart_amethyst = "amethyst heart", heart_quartz = "quartz heart", heart_citrine = "citrine heart",
	glow_core = "glowing crystal heart", grain = "twisted grain", fungi = "jelly fungus", sand = "fused sand crust", glass = "lightning glass",
	sk_gilt = "gold leaf", sk_gold = "molten gold", sk_silver = "molten silver", sk_copper = "molten copper", sk_kintsugi = "kintsugi",
	sk_glass = "glass skull", sk_crown = "crystal crown", sk_frost = "cloudy crystals", sk_wax = "waxy crystals", sk_broken = "broken skull",
	sk_chipped = "chipped", sk_grave = "grave bone", sk_ash = "charred bone", sk_stream = "spring from the eye", sk_roots = "tree roots",
	fly_monarch = "monarch", fly_apollo = "Apollo", fly_peacock = "peacock", fly_swallowtail = "swallowtail",
	mimetite = "mimetite crust", pseudo = "pseudomorph", assoc = "association", 	tm_watermelon = "watermelon", tm_bicolour = "bicolour", tm_tricolour = "tricolour", tm_blue_cap = "blue cap", tm_rubellite = "rubellite",
	tm_indicolite = "indicolite", tm_verdelite = "verdelite", tm_paraiba = "Paraiba neon", tm_slice = "polished slice",
	fly_bluetiger = "blue tiger", fly_hawkmoth = "hawk-moth", fly_chestnut = "chestnut tiger", fly_bluebottle = "bluebottle", fly_silkmoth = "oak silkmoth", fly_spangle = "spangle", sk_agate = "agate bone", sk_opal = "opal bone", sk_pyrite = "pyrite bone", sk_geode = "skull geode",
	sk_maw = "crystal maw", sk_lapis = "lapis mosaic", sk_feathers = "feather cloak", sk_sugar = "sugar druse", sk_rhodo = "rhodochrosite bone", sk_horn = "horns", sk_coins = "obols on the eyes", sk_diadem = "Koschei's diadem", sk_lantern = "fireflies inside", sk_pile = "a pile of skulls",
	flower = "flower", trapiche = "trapiche star", cats_eye = "cat's eye", sprout = "living druse", pararealgar = "pararealgar powder", stone = "clear quartz", gold_dust = "gold dust", insect = "insect", leaves = "leaves", fern = "fern frond", feather = "feather"}

## the layouts without a rock floor (SpecimenBuilder: has_base)
const SPROUT_P := 0.05   # how many crystal finds on a rock are a living druse
const SPROUT_HABITS := ["prism", "blade", "barrel", "scaleno", "cube", "rhomb", "octa", "dodeca", "dipyr", "tetra", "hexbarrel", "hexbevel"]
const SPROUT_FORMS := ["single", "cluster", "pile", "slabs", "hopper"]
const NO_BASE := ["floater", "radial", "columnar", "geode", "nugget", "botryoid", "vein", "obsidian", "sawn", "septaria", "spray", "slice"]
## the showy minerals built as one lit mesh (SpecForms): no glass to hold an effect, no crystal to twin
const ONE_MESH := ["balls", "fans", "staircase", "grapes"]

## extra traits the 3D port adds to the prototype's list (looks that change the price)
const EXTRA_TRAITS := [
	{id = "silver", n = "silver rim", p = 0.1, m = 1.35},
	{id = "goldfleck", n = "gold flecks", p = 0.07, m = 1.7},
	{id = "anomaly", n = "anomalous", p = 0.03, m = 2.5},
	# never rolled with the others: the species' own stream gives it (Stones.roll, SpecLooks.odd)
	{id = "atypical", n = "atypical habit", p = 0.0, m = 1.5},
	# a pocket of water sealed in the crystal, its gas bubble rising as the stone turns (SpecimenBuilder.Enhydro)
	{id = "enhydro", n = "enhydro", p = 0.025, m = 1.7},
	# a ghost of green chlorite inside the crystal; rusty limonite stains climbing its foot
	{id = "chlorite", n = "chlorite phantom", p = 0.03, m = 1.4},
	{id = "limonite", n = "limonite stains", p = 0.04, m = 1.15},
]

static func of(o: Dictionary) -> Dictionary:
	var seed_v: int = maxi(1, int(o.get("seed", 1)))
	var rng := Rng32.new((seed_v * 40503 + 977) % 4294967296)
	var sid: String = o.get("sid", "quartz")
	var habit: String = Data.HABIT.get(sid, "prism")
	var kind: String = o.get("kind", "crystal")
	var tr: Array = o.get("traits", [])
	# a pseudomorph (SpecLooks.PSEUDO): this species in the crystals of the one it replaced — that one's habit and
	# layouts, its own body
	var pseudo := "" if String(o.get("form", "")) == "skull" else String(o.get("pseudo", SpecLooks.pseudo_of(seed_v, sid, kind)))
	if pseudo != "": habit = Data.HABIT.get(pseudo, "prism")
	var look := SpecLooks.shape_of(sid, pseudo)
	var metal := habit == "nugget" or sid in ["pyrite", "hematite", "galena"] or look.has("metal_col")
	var elongated := habit in ["prism", "blade", "barrel", "scaleno"]
	var druse := kind == "druse"
	var form := ""
	var odd_habit := ""
	var fossil := SpecFossil.genes(seed_v, sid, tr, o) if habit == "fossil" else SpecObsidian.genes(seed_v, o) if habit == "obsidian" else {}
	# Apache tears sit in a real rock (perlite, SpecObsidian._tears): it takes what grows on rock, the rest of the
	# obsidians are bare glass
	var tears := habit == "obsidian" and String(fossil.get("kind", "")) == "tears"
	if habit == "fossil": form = sid
	elif habit == "obsidian": form = "obsidian"
	elif kind == "geode": form = "geode"
	elif habit == "nugget": form = "nugget"
	# (some lumps are sawn and polished: malachite's eyes — SpecLooks sawn, its own stream)
	elif habit == "botryoid": form = "sawn" if Rng32.new((seed_v * 2246822519 + 31) % 4294967296).next() < float(look.get("sawn", 0.0)) else "botryoid"
	elif "atypical" in tr and SpecLooks.odd(sid).size():
		# a layout not the species' own (SpecLooks.odd), sometimes with another crystal: the body stays its own
		var odd: Array = Stones.pick_w(SpecLooks.odd(sid).map(func(f: Array) -> Array: return [f, float(f[1])]), rng)
		form = String(odd[0])
		if odd.size() > 2: odd_habit = String(odd[2])
	elif "floater" in tr and elongated: form = "floater"
	else:
		var opts := []
		if look.has("forms"):
			# the species' own layouts (a druse leans to the crowded ones)
			for f: Array in look.forms:
				opts.append([f[0], float(f[1]) * (2.5 if druse and f[0] == "cluster" else 1.0)])
		else:
			match habit:
				"prism", "barrel":
					opts = [["single", 2.0], ["columnar", 3.0], ["cluster", 5.0 if druse else 1.0], ["slabs", 2.0], ["radial", 1.0 if druse else 0.4],
						["hexplates", 2.0 if habit == "barrel" else 0.6], ["pile", 1.0]]
				"blade":
					opts = [["rosette", 3.0], ["slabs", 3.0], ["cluster", 4.0 if druse else 0.5], ["single", 1.0], ["hexplates", 0.8]]
				"scaleno":
					opts = [["single", 2.0], ["cluster", 4.0 if druse else 0.8], ["columnar", 1.0], ["pile", 2.0], ["slabs", 1.0]]
				"cube":
					if metal: opts = [["cluster", 3.0], ["single", 2.0], ["columnar", 1.0], ["pile", 1.0]]
					else: opts = [["hopper", 3.0], ["cluster", 3.0 if druse else 0.8], ["single", 1.5], ["pile", 2.0]]
				_:
					opts = [["single", 3.0], ["cluster", 4.0 if druse else 1.0], ["pile", 3.0]]
		form = Stones.pick_w(Stones.depth_forms(opts, int(o.get("dl", -1))), rng)
	# a twin and a sceptre are built on a crystal standing alone (SpecimenBuilder "single"): a crowded layout gives way
	# to one, or the gene would be rolled, priced and never grown (tests/grow_audit)
	# (21.11, playtest: «where is the atypical habit?») not when the layout is the atypical one: it stays, the twin goes
	if form in ["cluster", "columnar", "pile", "slabs", "hexplates", "hopper"] and not "atypical" in tr and ("twin" in tr or ("scepter" in tr and habit in ["prism", "blade"])):
		form = "single"
	# (21.11, tests/pair_audit: not over an atypical layout — that stays, the moss or coral goes: lost below)
	if ("moss" in tr or "coral" in tr) and form in ["floater", "radial"] and not "atypical" in tr:
		form = "cluster" if druse else "single"
	var rock: String
	if form == "nugget": rock = "quartzite" if rng.next() < 0.6 else "basalt"
	elif habit == "fossil" and fossil.has("rock"): rock = fossil.rock
	elif habit == "fossil": rock = "slate" if fossil.get("crushed", false) else Stones.pick_w([["limestone", 4.0], ["slate", 3.0], ["ironstone", 1.5]], rng)
	else: rock = Stones.pick_w(look.get("rock", [["basalt", 3.0], ["slate", 2.5], ["ironstone", 1.5], ["limestone", 1.5], ["quartzite", 1.0]]), rng)
	if o.has("rock_t"): rock = String(o.rock_t)   # (tests: the rock pinned — spec_gallery rock=)
	# lustre: most crystals are glassy; some grow dark and oily, like hematite-coated quartz or tourmaline
	var lustre := "metal" if metal else "fossil" if habit == "fossil" else "glass"
	if not metal and not (form in ["geode", "nugget", "botryoid", "sawn"]) and rng.next() < float(look.get("dark", 0.05)) and habit != "fossil":
		lustre = "dark"
	var dark_cols := [Color(0.012, 0.045, 0.045), Color(0.015, 0.035, 0.02), Color(0.012, 0.018, 0.045), Color(0.04, 0.026, 0.018), Color(0.02, 0.02, 0.022)]
	var dark_col: Color = dark_cols[int(rng.next() * dark_cols.size())]
	if form == "nugget" and rng.next() < 0.7:
		form = "vein"
	# native copper also grows as a little tree of twigs (its own stream: no other gene moves)
	# (and gold as crystalline gold: twigs set with bright platelets)
	if sid in ["nativecu", "gold"] and form in ["nugget", "vein"] and Rng32.new((seed_v * 2654435761 + 57) % 4294967296).next() < (0.45 if sid == "nativecu" else 0.3):
		form = "dendrite"
	# (25.11) native copper the Keweenaw way (SpecCopper): a float lump worn through to copper windows, a sawn and
	# polished slab — its own stream; cu=<kind> pins it (tests)
	var cu := {}
	if sid == "nativecu" and (form in ["nugget", "vein"] or o.has("cu")):
		var ck := String(o.get("cu", SpecCopper.kind_of(seed_v)))
		if ck != "" and ck != "none":
			form = "nugget"
			cu = SpecCopper.genes(seed_v, ck, o)
	# accents: the small things that make it interesting, two or three at most, each with its own colours
	var acc := []
	var apool := [["pompom", 0.8], ["straw", 0.8], ["lichen", 0.9], ["needles", 0.55], ["crust", 0.55], ["dust", 0.35], ["fronds", 0.6], ["flowers", 0.45]]
	# (not in an opaque rose of petals either: nothing inside it shows)
	if lustre == "glass" and pseudo == "" and not (form in ["geode", "nugget", "botryoid", "vein", "sawn"]) and not (form == "rosette" and (look.has("rose") or look.has("rose_metal"))):
		apool.append_array([["inkspots", 0.9], ["clouds", 1.0]])
	# (the nodules and lumps sitting in rock keep the whole shared layer on their rind or rock)
	# (a sawn and polished lump grows nothing: flowers and lichen on its back read wrong on a stone that polished)
	if form in ["sawn", "slice"] or String(o.get("form", "")) in ["sawn", "slice"] or cu.size():   # (no copper form grows puffs or straw: pink puffs on a copper sheet, 25.11)
		apool = []
	# (20.11) a black or a jelly opal is a loose piece of opal (SpecimenBuilder._opal_seam, the same draw): no rock for
	# flowers, lichen or moss — "wild rose" on a bare opal; an opal egg's shell neither
	if sid == "opal":
		var show_o: String = Stones.pick_w([["boulder", 6.0], ["black", 2.5], ["jelly", 2.0]], Rng32.new((seed_v * 3266489917 + 59) % 4294967296))
		if show_o != "boulder" or String(o.get("kind", "")) == "geode" or form == "geode":
			apool = []
	# (a geode's shell takes puffs and straw; a bare botryoidal lump has nothing for them to stand on)
	if form == "geode" and not sid in ["flintstone", "jadeite", "hyalite", "opal"]:
		apool = [["pompom", 0.6], ["straw", 0.5]]
	if form == "botryoid" and not sid in ["flintstone", "jadeite", "hyalite", "opal"]:
		apool = []
	# the layouts with no rock floor (SpecimenBuilder has_base): no crust, needles or dust to lie on it
	if form in NO_BASE:
		apool = apool.filter(func(a: Array) -> bool: return not (a[0] in ["crust", "needles", "dust"]))
	# and where there is no rock at all (a spray of needles, a vein, a floater) no lichen or plants either
	if form in ["floater", "radial", "vein", "slice"]:
		apool = apool.filter(func(a: Array) -> bool: return not (a[0] in ["lichen", "fronds", "flowers"]))
	# a fossil without its slab of rock has nowhere for things to grow (a fossil leaf lies on a split rock)
	var on_rock: bool = fossil.get("show", "") == "matrix" or (sid == "fern" and fossil.get("show", "") in ["slab", "nodule"])
	if habit == "fossil" and not on_rock:
		apool = []
	# an ammonite or a trilobite on its slab lies on the sea floor (SpecSea: sunlight through the water, bubbles, sea
	# lilies): no land life there — mushrooms, flowers, ferns, moss, lichen, grass, butterflies — only what the sea leaves
	var sea_floor := on_rock and sid in ["ammonite", "trilobite"]
	if sea_floor:
		apool = apool.filter(func(a: Array) -> bool: return a[0] in ["crust", "dust", "bubbles"])
	# (16.12, playtest) a fossil leaf's slab: only land plants round the print — no crust, hematite beads or puffs.
	# (lichen read as black holes on the pale stone: none)
	if sid == "fern" and apool.size():
		apool = [["fronds", 1.2], ["flowers", 1.1]]
	# nor on a lump of glass; on the perlite of Apache tears only lichen and dry grass
	# (17.12, playtest) nor on a crescent geode: puffs, straw, flowers fell anywhere on the ring
	if form == "geode" and String(o.get("gshape", geo_shape(seed_v, sid))) == "crescent":
		apool = []
	if habit == "obsidian":
		apool = [["lichen", 1.6], ["straw", 1.0]] if tears else []
	# the species' own say (SpecLooks): accents that do not suit it, and how often anything grows on it at all — or
	# nothing does where its rock is hidden (the desert and iron roses)
	var no_acc: Array = SpecLooks.never(sid)
	if no_acc.size():
		apool = apool.filter(func(a: Array) -> bool: return not (a[0] in no_acc))
	# the accents it loves weigh more (SpecLooks.AFFINITY)
	var lv := SpecLooks.love(sid)
	if lv.size():
		apool = apool.map(func(a: Array) -> Array: return [a[0], float(a[1]) * float(lv.get(a[0], 1.0))])
	# a skull (SpecSkull) takes the quiet ones: lichen, fronds, flowers — no puffs, straw or needles on bone
	if o.get("form", "") == "skull":
		apool = apool.filter(func(a: Array) -> bool: return a[0] in ["lichen", "fronds", "flowers", "inkspots", "clouds"])
		# on gold, a mosaic or glass nothing of the shared layer grows
		var sko := {}
		for k in ["skin"]:
			if o.has(k): sko[k] = o[k]
		if String(SpecSkull.genes(seed_v, sko).skin) in ["gold", "silver", "copper", "kintsugi", "glass", "lapis", "feathers"]:
			apool = []
	# (a sawn and polished face keeps nothing growing on it)
	var bare := form == "rosette" and look.has("rose")
	if o.get("form", "") == "skull" and apool.is_empty(): bare = true   # (a gold / mosaic / glass skull: no mushrooms either)
	if Rng32.new((seed_v * 1103515245 + 13) % 4294967296).next() > float(look.get("growths", 1.0)):
		bare = true
	if bare:
		apool = []
	# a trilobite's slab holds the sea's own life: big puffs and sprays would bury the animal
	if sid == "trilobite":
		apool = apool.filter(func(a: Array) -> bool: return not (a[0] in ["pompom", "straw", "needles"]))
	# (a fossil leaf: something always grows round it — the plants make the slab)
	var n_acc := int(Stones.pick_w([[0, 2.0], [1, 4.0], [2, 3.0], [3, 1.2]], rng))
	# (16.12, «poor — more plants»: two to all three of its kinds)
	if sid == "fern": n_acc = 2
	for k in n_acc:
		if apool.is_empty(): break
		var a: String = Stones.pick_w(apool, rng)
		if not a in acc: acc.append(a)
	acc.append_array(SpecFossil.accents(fossil))
	# emerald's trapiche: a rare one with a dark six-spoked wheel through it (its own stream)
	if look.has("trapiche") and form in ["single", "columnar"] and Rng32.new((seed_v * 3266489917 + 151) % 4294967296).next() < float(look.trapiche):
		acc.append("trapiche")
	# alexandrite's cat's eye (chrysoberyl's chatoyancy): a rare one, a line of light across it (its own stream)
	if look.has("cats_eye") and Rng32.new((seed_v * 2246822519 + 167) % 4294967296).next() < float(look.cats_eye):
		acc.append("cats_eye")
	# (21.11) a living druse: a tap on the card and new crystals shoot up over the rock, glow, and sink back into it
	# (SpecView._sprout). Crystals standing on a rock only; its own stream
	if habit in SPROUT_HABITS and form in SPROUT_FORMS and not o.get("form", "") == "skull" 			and Rng32.new((seed_v * 2654435761 + 311) % 4294967296).next() < SPROUT_P:
		acc.append("sprout")
	# the species' companions (celestine blades on sulphur, sulphur on aragonite, orpiment on realgar): each on its
	# own stream, so no other gene moves
	var withs: Array = look.get("with", [])
	for wi in withs.size():
		var w: Array = withs[wi]
		if Rng32.new((seed_v * 2654435761 + 211 + wi * 97) % 4294967296).next() < float(w[2]):
			acc.append(String(w[3]))
	if habit == "obsidian": acc.append_array(SpecObsidian.accents(seed_v, o))
	acc.append_array(SpecCopper.accents(cu))
	if pseudo != "": acc.append("pseudo")
	# an association (SpecLooks.assoc_of): another species of the mine on the same rock; only where there is a rock
	var assoc := ""
	if String(o.get("form", "")) != "skull" and pseudo == "" and habit != "fossil":
		if not form in NO_BASE:
			assoc = String(o.get("assoc", SpecLooks.assoc_of(seed_v, sid)))
		elif form in SpecLooks.PERCH_FORMS and lustre != "dark" and not SpecLooks.of(sid).has("opaque") and not SpecLooks.of(sid).has("metal_col"):
			# no rock, but a clear crystal a metal can perch on
			assoc = String(o.get("assoc", SpecLooks.assoc_of(seed_v, sid, true)))
			if not assoc in SpecLooks.PERCH: assoc = ""
	if assoc != "": acc.append("assoc")
	# (19.11) an opal egg's rarer sides: both halves of it found, a light inside it, a pocket of crystals in its heart
	if sid == "opal" and form == "geode":
		var er := Rng32.new((seed_v * 2246822519 + 401) % 4294967296)
		if er.next() < 0.25: acc.append("halves")
		if er.next() < 0.2: acc.append("inner_light")
		if er.next() < 0.2: acc.append("pocket")
	# the way a tourmaline's colour runs along it (SpecForms.TOURM), or a polished slice: its own gene
	if sid == "tourmaline" and form in ["pencils", "slice"] and String(o.get("form", form)) == form:
		acc.append("tm_slice" if form == "slice" else "tm_" + String(SpecForms.tourm_of(seed_v)[0]).replace(" ", "_"))
	var palette := {
		pompom = int(rng.next() * SpecAccents.POMPOM.size()),
		straw = int(rng.next() * SpecAccents.STRAW.size()),
		lichen = int(rng.next() * SpecAccents.LICHEN.size()),
		clouds = int(rng.next() * SpecAccents.CLOUDS.size()),
		moss = int(Stones.pick_w([[0, 4.0], [1, 2.0], [2, 1.0], [3, 1.5], [4, 0.8]], rng)),
		frond = int(Stones.pick_w([[0, 3.0], [1, 2.0], [2, 1.0]], rng)),
		flower = int(rng.next() * SpecAccents.FLOWER.size()),
	}
	# tests and showcases may pin a gene
	form = o.get("form", form)
	lustre = o.get("lustre", lustre)
	# a legendary find always carries one living effect, one that suits its body
	var fx := ""
	# (9.12: and a swarm of fireflies — like the butterflies, not the skulls' alone: SpecSkullFx._swarm round any find)
	var fpool := ["fluor", "levitate", "jellyfish", "fireflies"]
	if not (form in ["floater", "radial", "geode", "botryoid", "vein", "nugget", "sawn", "staircase", "slice"]): fpool.append("lava")
	# (2.12) dragon fire is the ammonite's alone — its ammolite the dragon's scales (CardDragon). It showed as three
	# different things on three bodies: flames inside amber (weak — amber and the flower in quartz have none now) and
	# opal flowing in petrified wood, which is the opal fire — and is called so, with the opal's card (CardOpal)
	if habit == "fossil": fpool = ["jellyfish", "fireflies"]
	if sid == "ammonite": fpool = ["dragonfire", "jellyfish"]
	if sid == "petrified_wood" and not (String(fossil.get("show", "")) == "driftwood" and String(fossil.get("core", "")) != "opal"):
		fpool = ["opal", "jellyfish", "fireflies"]
	# a fulgurite's own: the lightning that made it runs through it still
	# (29.11: no jellyfish — its many open branches never hide one long enough to swap it onto the card)
	if sid == "fulgurite": fpool = ["discharge"]
	# a fossil leaf greens again, light running up its veins
	if sid == "fern": fpool = ["spring", "spring", "jellyfish"]
	# a trilobite's pyrite legs walk again; a pearl glows like the moon
	if sid == "trilobite":
		# (11.12: the hunter and the deep-sea glow are gone — neither a legend; the awakened one walks out on its card)
		# (14.12: the moon pearl is no legend of its own either — an awakened one's oysters glow, their pearls flashing
		# with the plankton on its card)
		fpool = ["awaken", "awaken", "jellyfish"]
	if sid == "pearl": fpool = ["moon", "jellyfish"]
	# obsidian is its own glass, opaque: only what lives outside it, or lights its skin
	if habit == "obsidian": fpool = ["jellyfish", "fluor", "fireflies"]
	# Proval's own, from the polar night: the northern lights over the find, frost growing over it
	if sid in ["siderite", "barite", "galena", "sphalerite", "chalcedony", "rhodochrosite"]:
		fpool.append_array(["borealis", "borealis", "frost", "frost"])
	# (9.12) and a cloud of butterflies, the skulls' no more: wherever butterflies may rest on a find
	if form != "skull" and not bare and not (habit == "fossil" and not on_rock) and not sea_floor: fpool.append("flutter")
	# the effects that live inside clear glass (opal fire, a star heart, a night sky...)
	var in_glass := ["heart", "chameleon", "lightning", "starry", "opal", "kintsugi"]
	var glassy := not metal and not habit in ["fossil", "obsidian"] and not (form in ["geode", "botryoid", "vein", "nugget", "sawn"]) and not form in ONE_MESH and pseudo == ""
	if lustre == "glass" and glassy:
		fpool.append_array(in_glass)
	# (30.11) crystal bloom — the living druse grown to a legend: a tap and crystals of the stone's own kind grow not
	# only out of its rock but out of its card's frame, ribbon and rim (CardBloom). Where a living druse can be:
	# crystals standing on a rock
	if habit in SPROUT_HABITS and form in SPROUT_FORMS: fpool.append("bloom")
	# a skull's own living things (SpecSkullFx): Yaga's fire in the eyes, a candle burning on the crown, eyes that
	# follow you, cracks healing with light, a cloud of butterflies, a swarm of fireflies
	# (25.11: and the chameleon — its skeleton on its twig in the card's corner, CardChameleon)
	# (27.11: and kintsugi — the skull its gold-seamed mosaic, the card cracking and mended)
	if form == "skull": fpool = ["yaga", "yaga", "candle", "watching", "deathless", "flutter", "fireflies", "chameleon", "kintsugi"]
	# an animal's skull: its own kind's legends (SpecBeastFx), and a swarm of fireflies
	if form == "skull" and String(o.get("beast", "")) != "":
		fpool = SpecBeastFx.pool(String(o.beast)) + ["fireflies", "chameleon", "kintsugi", "watching"]
	if o.get("legend", false):
		fx = fpool[int(rng.next() * fpool.size())]
	# an effect given from outside (the admin's finds, tests) is kept when the body can show it — a glass effect on a
	# stone that rolled the dark opaque lustre makes it glassy — and otherwise swapped for one of its own: starry sky
	# on a gold nugget or dragon fire on a crystal would show nothing at all
	var want: String = o.get("fx", "")
	# (9.12) the starlit horns are the starry sky now: a skull found with them keeps its stars
	if want == "starhorn": want = "starry"
	# (11.12) and the raven's eye the watching eyes
	if want == "raveneye": want = "watching"
	if want == "hunter" or want == "glow" or (want == "moon" and sid == "trilobite"): want = "awaken"
	if want != "":
		# (31.12) a legend on Astra's stone was chosen when the find was rolled and her model carries it, whatever our own
		# body of that seed would be: it stood as fireflies in the awards and the price of about one lava in fifty
		if Stones.ASTRA_LEGENDS.has(want) and String(o.get("astra_fx", "")) == String(Stones.ASTRA_LEGENDS[want]):
			fx = want
		elif want in in_glass and glassy and not o.has("lustre"):
			lustre = "glass"
			fx = want
		elif want in fpool or o.has("lustre"):
			fx = want
	# a crystal bloom's stone is a living druse too (its own crystals grow by the same tap); pinned from outside on a
	# stone whose form was pinned after the pool was made: only where a druse can be
	if fx == "bloom":
		if not (habit in SPROUT_HABITS and form in SPROUT_FORMS and form != "skull"): fx = fpool[0]
		elif not "sprout" in acc: acc.append("sprout")
	# (10.12) a pair of legends: two that tell one story together (SpecLegend.PAIRS — a storm under the stars, a heart
	# mended with gold, seams of fire, the polar night, the deer's spring), one effect to the player with a name of its
	# own. Rarely, where the body carries both halves, on its own stream (no find that already exists changes); or
	# pinned from outside (the admin, tests) by the pair's name
	var fx2 := ""
	var pair := ""
	var can := SpecLegend.pairs_for(fpool)
	var want_p := String(o.get("fx", ""))
	if SpecLegend.PAIRS.has(want_p) and can.has(want_p): pair = want_p
	elif o.get("legend", false) and not o.has("fx") and can.size():
		var pr := Rng32.new((seed_v * 2654435761 + 1213) % 4294967296)
		if pr.next() < SpecLegend.PAIR_P: pair = String(can.keys()[int(pr.next() * can.size())])
	if pair != "":
		fx = String((can[pair] as Array)[0])
		fx2 = String((can[pair] as Array)[1])
		if fx in in_glass and glassy: lustre = "glass"
	# mushrooms on the host rock: decided on their own random stream, so adding this gene changed
	# no other gene of any stone that already existed
	var shroom: int = o.get("shroom", SpecFungi.roll(seed_v))
	# a species that loves them (vivianite on its bog bones) gets a second roll; one that never takes them, none
	if shroom < 0 and lv.has("mushrooms") and not o.has("shroom"):
		for k in int(float(lv.mushrooms)) - 1:
			shroom = SpecFungi.roll(seed_v + 7919 * (k + 1))
			if shroom >= 0: break
	if "mushrooms" in no_acc: shroom = -1
	# (a fossil leaf's slab: little mushrooms on a third of them, on its rim — on its own stream, 16.12)
	if sid == "fern":
		shroom = -1
		if Rng32.new((seed_v * 1597334677 + 613) % 4294967296).next() < 0.35:
			for k in 24:
				shroom = SpecFungi.roll(seed_v + 7919 * (k + 1))
				if shroom >= 0: break
	if shroom >= 0 and not bare and not form in ["slice"] and not form == "sawn" and not (form in ["floater", "radial", "geode", "nugget", "vein", "botryoid", "obsidian"] and not sid in ["flintstone", "jadeite", "hyalite", "opal"]) and not "mushrooms" in acc \
			and not (habit == "fossil" and not on_rock) and not sea_floor:
		acc.append("mushrooms")
	else:
		shroom = -1
	# which mushroom: of the find's own mine (24.12, Nature; the honey fungus is the petrified wood's alone, SpecWood)
	if shroom >= 0 and not o.has("shroom"): shroom = Nature.mushroom(Nature.area_of(sid), seed_v)
	# (25.11, playtest: a legendary starry-sky fluorite — a heap of moss, grass and toadstools, its crystal rusty and
	# buried) a legend that lives in the crystal's glass is the find: the rock keeps only small things, nothing tall
	# or thick grows over it, and what would cover the glass (rust stains, moss over the crystals) is not rolled
	var legend_glass := fx in in_glass or fx == "fluor"
	if legend_glass and form != "skull" and not o.has("accents"):
		acc = acc.filter(func(a: String) -> bool: return not a in ["fronds", "flowers", "straw", "pompom", "mushrooms", "needles", "crust"])
		shroom = -1
	# butterflies resting on the find or flying round it — any find, the kinds of its species' mine (SpecButterfly), on
	# their own stream; a skull decides its own below
	var fly_kinds: Array = []
	if o.get("form", "") != "skull" and not bare and not (habit == "fossil" and not on_rock) and not sea_floor:
		# (a cloud of butterflies: a dozen, of any mine's kinds where its own mine has none)
		var fo := o
		if fx == "flutter" or fx2 == "flutter":
			fo = o.duplicate()
			fo.flies = 12
		# (a fossil leaf's slab: butterflies on every third, any mine's kinds — its own stream, 16.12)
		if sid == "fern":
			var fr3 := Rng32.new((seed_v * 3266489917 + 521) % 4294967296)
			fo = o.duplicate()
			fo.flies = (1 + int(fr3.next() * 3.0)) if fr3.next() < 0.34 else 0
		fly_kinds = SpecButterfly.for_find(seed_v, sid, fo)
		for k: String in fly_kinds:
			if not "fly_" + k in acc: acc.append("fly_" + k)
	var size_k := int(Stones.pick_w([[0, 2.0], [1, 4.0], [2, 2.5], [3, 0.6]], rng))
	# a skull's own genes (SpecSkull): its coat, crystals, moss and trees, stream, roots, butterflies — read once its
	# legend is known (a fire in the eyes leaves no room for crystals there)
	if o.get("form", "") == "skull":
		var sk_o := {}
		for k in SpecSkull.KEYS:
			if o.has(k): sk_o[k] = o[k]
		sk_o.fx = fx
		sk_o.fx2 = fx2
		sk_o.fly_area = Nature.area_of(sid)
		var skg := SpecSkull.genes(seed_v, sk_o)
		# (27.11) a coat known only with the legend (kintsugi): nothing of the shared layer on it either
		if String(skg.skin) in ["gold", "silver", "copper", "kintsugi", "glass", "lapis", "feathers"]:
			acc = acc.filter(func(a: String) -> bool: return not a in ["lichen", "fronds", "flowers", "inkspots", "clouds", "mushrooms"])
			shroom = -1
		acc.append_array(SpecSkull.accents(skg))
		fly_kinds = skg.fly_kinds
	var anomaly := "anomaly" in tr and not "anomaly" in SpecLooks.never(sid)   # (not on native metal: 20.11)
	# a skull's own genes pinned from outside (tests, the admin): SpecSkull.genes reads them
	var skull_o := {}
	for k in SpecSkull.KEYS:
		if o.has(k): skull_o[k] = o[k]
	skull_o.fx = fx
	skull_o.fx2 = fx2
	skull_o.fly_area = Nature.area_of(sid)
	# the species' own crystals by turns (SpecLooks habits: calcite's rhombs, nailheads and dogteeth), on their own
	# stream so no other gene moves
	if odd_habit == "" and look.has("habits"):
		odd_habit = String(Stones.pick_w((look.habits as Array).map(func(h: Array) -> Array: return [h[0], float(h[1])]), Rng32.new((seed_v * 2246822519 + 97) % 4294967296)))
	# the traits this body cannot show (tests/grow_audit): not priced, not named (Stones.roll drops them from the find)
	var hb := odd_habit if odd_habit != "" else habit
	var lost := []
	if "twin" in tr and form != "single": lost.append("twin")
	# (21.11, tests/pair_audit) an aurora is the rainbow film at its strongest: beside it the plain film shows nothing more
	if "irid" in tr and "aurora" in tr and not "irid" in lost: lost.append("irid")
	# (21.11, tests/pair_audit over every mine's finds) what lies on the rock, where there is none: the silver rim of
	# its ridges, coral and moss under the crystals; limonite's rust at a foot in the rock, by a crystal floating free
	for t in ["silver", "coral", "moss"]:
		if t in tr and form in NO_BASE and not t in lost: lost.append(t)
	if "limonite" in tr and form in ["floater", "radial"] and not "limonite" in lost: lost.append("limonite")
	# gold flecks are seen inside clear glass or lying on the rock: in an opaque or deep-coloured body (realgar's red)
	# with no rock, nowhere
	var deep_body: bool = look.has("opaque") or float((look.get("glass", {}) as Dictionary).get("tint", 0.0)) >= 0.8
	if "goldfleck" in tr and deep_body and form in NO_BASE and not "goldfleck" in lost: lost.append("goldfleck")
	# a twin and a sceptre on one lone crystal: the sceptre's head took the twin out of sight — the sceptre stays
	if "twin" in tr and "scepter" in tr and not "twin" in lost and not "scepter" in lost: lost.append("twin")
	# an atypical crowd (rays, a heap, plates): the main crystal is one small one among many — what lives inside one
	# crystal's glass (rutile, a phantom, chlorite, a water bubble) is not seen
	# (and the crowd covers its rock: the silver rim, coral and moss under it, limonite's rust at the feet unseen)
	if "atypical" in tr and form in ["radial", "pile", "slabs", "hexplates", "platestack", "spray", "rosette"]:
		for t in ["rutile", "phantom", "chlorite", "enhydro", "silver", "coral", "moss", "limonite"]:
			if t in tr and not t in lost: lost.append(t)
	if "scepter" in tr and "atypical" in tr and not form in ["single", "floater"] and not "scepter" in lost: lost.append("scepter")
	if "scepter" in tr and not (form in ["single", "floater"] and hb in ["prism", "blade"]): lost.append("scepter")
	if "floater" in tr and form != "floater": lost.append("floater")
	# (17.12, playtest) a crescent geode (after Astra) is a ring of rind with crystals at its lip: what lies on a rock or
	# coats the crystals — a string of bubbles, white druzy flakes, moss, the silver rim — fell anywhere on it
	if form == "geode" and String(o.get("gshape", geo_shape(seed_v, sid))) == "crescent":
		for t in ["bubbles", "druzy", "moss", "coral", "silver", "limonite", "chlorite"]:
			if t in tr and not t in lost: lost.append(t)
	# (17.12) Astra's amethyst (all but its crescent geode, SpecimenBuilder._astra_amethyst): her body shows a twin or
	# a sceptre on any of her habits and one zone (aurora, phantom, rutile, ametrine for zoned); the film, druzy, a
	# floater, an anomaly, the atypical habit and the inclusions she shows too (SpecimenBuilder._astra_amethyst)
	if sid == "amethyst" and form != "geode":
		if "scepter" in tr and "scepter" in lost and not "twin" in tr: lost.erase("scepter")
		var zone_seen := false
		for t in ["aurora", "phantom", "rutile", "zoned"]:
			if t in tr and not t in lost:
				if zone_seen: lost.append(t)
				zone_seen = true
		# one habit on her body: a floater (its own form), else a twin, a sceptre, the atypical cathedral — in that order
		var habit_seen := form == "floater"
		for t in ["twin", "scepter", "atypical"]:
			if t in tr and not t in lost:
				if habit_seen: lost.append(t)
				habit_seen = true
	for t: String in tr:
		if t in SpecLooks.never(sid) and not t in lost: lost.append(t)
	for t in ["irid", "aurora"]:
		# (17.12: a pyrite's film is its tarnish — a rainbow over the brass, scripts/specimen/pyrite.gd)
		# (only on its new body: a legend that lives in our glass keeps the old one — SpecimenBuilder.PY_FX_OK)
		if sid == "pyrite" and not form in ["geode", "skull"] and pseudo == "" and (fx == "" or fx in ["jellyfish", "fireflies", "flutter"]) and (fx2 == "" or fx2 in ["jellyfish", "fireflies", "flutter"]): continue
		if t in tr and not t in lost and (lustre in ["metal", "dark", "fossil"] or habit == "obsidian") and form != "botryoid": lost.append(t)
	if "bubbles" in tr and (form in ["radial", "floater", "obsidian", "simetite"] or (habit == "fossil" and not on_rock)): lost.append("bubbles")
	if "moss" in tr and (form in NO_BASE or sea_floor): lost.append("moss")   # (no moss on the sea floor)
	if "silver" in tr and form in ["botryoid", "geode"]: lost.append("silver")
	# (20.11, playtest: «where is the limonite?») rusty stains on a rock that is itself rust-brown ironstone: not seen
	if "limonite" in tr and rock == "ironstone": lost.append("limonite")
	# (19.11) no water pocket in a dark crystal (nothing inside it shows) nor in one with a phantom (one thing inside)
	if "enhydro" in tr and (lustre == "dark" or "phantom" in tr) and not "enhydro" in lost: lost.append("enhydro")
	# (21.11, playtest: «phantom and chlorite phantom?») a chlorite phantom is a phantom — dusted green — so one ghost
	# inside: the green one stays, the plain one goes (two shrunk crystals in one, two callouts into the same spot)
	if "chlorite" in tr and "phantom" in tr and not "phantom" in lost: lost.append("phantom")
	if fx in ["heart", "chameleon", "lightning", "starry", "opal", "kintsugi", "fluor"] and form != "skull" and habit != "fossil":
		# (7.12: + the druzy coat — its white grains over the faces hid a star heart whole)
		for t: String in ["limonite", "moss", "coral", "druzy"]:
			if t in tr and not t in lost: lost.append(t)
	# a desert rose (gypsum full of sand) or an iron rose is opaque petals: nothing inside it shows — no water bubble,
	# phantom, rutile, chlorite (it was rolled and named on the card, an "enhydro" on a rose of sand)
	if form == "rosette" and (look.has("rose") or look.has("rose_metal")):
		for t: String in SpecLooks.IN_GLASS:
			if t in tr and not t in lost: lost.append(t)
	# (26.11) a skull's crystals are small - a crown, an eye, teeth: what lives inside a crystal's glass or sits on
	# its faces (a phantom, rutile, a druzy coat, zoning...) is not seen there, so it is not rolled, priced, named or
	# counted for the awards. What is seen stays: moss on the bone, the crystals' colour (SKULL_SEEN)
	if form == "skull":
		for t: String in tr:
			if not t in SKULL_SEEN and not t in lost: lost.append(t)
	return {
		lost = lost,
		pseudo = pseudo,
		assoc = assoc,
		habit = odd_habit if odd_habit != "" else habit,
		skull = skull_o,
		form = form,
		fossil = fossil,
		cu = cu,
		lustre = lustre,
		fx = fx,
		fx2 = fx2,
		pair = pair,
		fx_v = rng.next(),
		accents = o.get("accents", acc),
		# where moss, lichen and little plants settle: over the rock, or only in its pits and pockets
		nest = o.get("nest", "hollows" if rng.next() < 0.5 else "surface"),
		# a crumbling, spongy host rock
		# (a fossil leaf's rock is split flat: no crumbs lying on its face)
		loose = 0.0 if sid == "fern" else o.get("loose", 0.45 + rng.next() * 0.55 if rng.next() < 0.28 else 0.0),
		palette = palette,
		shroom = shroom,
		shroom_seed = seed_v,
		flora = int(o.get("flora", Nature.flower(Nature.area_of(sid), seed_v))),   # (which flowers, where the "flowers" gene grows any)
		fly_kinds = fly_kinds,
		dark_col = dark_col,
		rock = rock,
		size = size_k,
		scale = [0.8, 1.0, 1.18, 1.4][size_k],
		silv = 0.8 + rng.next() * 0.5 if "silver" in tr else 0.0,   # native silver along the rock's ridges
		gold = "goldfleck" in tr,
		anomaly = anomaly,
		hue = (0.25 + rng.next() * 0.5) * (1.0 if rng.next() < 0.5 else -1.0) if anomaly else 0.0,
		# the traits the species always has (its look, not named on the card)
		sig = look.get("sig", []),
		holo = 1.6 if "aurora" in tr else 0.9 if "irid" in tr else 0.3 if anomaly else 0.15 + rng.next() * 0.25,
		# a geode's shape (SpecimenBuilder._geode): its own stream, nothing else moves
		gshape = String(o.get("gshape", geo_shape(seed_v, sid))) if form == "geode" else "",
	}

## a geode's shape (23.11): the open half as before, a whole one with a window broken in it, a tall cathedral, a thin
## slab. An opal egg stays a half (its face of opal is built on the half's lip)
const GEO_SHAPES := [["half", 4.0], ["window", 2.0], ["cathedral", 1.5], ["slab", 1.5], ["crescent", 0.0]]
static func geo_shape(seed_v: int, sid: String) -> String:
	if sid == "opal": return "half"
	var opts := []
	for e: Array in GEO_SHAPES:
		var w := float(e[1])
		# (amethyst and celestine stand as cathedrals; an agate is mostly cut in slabs)
		if e[0] == "cathedral" and sid in ["amethyst", "celestine"]: w *= 2.5
		if e[0] == "slab" and sid in ["chalcedony"]: w *= 2.5
		# (17.12, after Astra) a broken geode seen as a crescent: amethyst's, for now
		if e[0] == "crescent" and sid == "amethyst": w = 3.0
		opts.append([e[0], w])
	return Stones.pick_w(opts, Rng32.new((seed_v * 1597334677 + 419) % 4294967296))

## the lines for the reveal card: what the find is made of
static func describe(g: Dictionary) -> Array:
	var lus := {glass = "vitreous", dark = "dark, oily", metal = "metallic"}
	var cug: Dictionary = g.get("cu", {})
	var fname: String = SpecCopper.NAMES.get("bookends" if cug.get("pair", false) else String(cug.get("kind", "")), FORM_N.get(g.form, g.form))
	var out := [["Form", fname], ["Lustre", lus.get(g.lustre, "")], ["Rock", ROCK_N.get(g.rock, g.rock) + (", crumbly" if float(g.loose) > 0.0 else "")], ["Size", SIZE_N[int(g.size)]]]
	if g.fx != "":
		out.push_front(["Legendary effect", SpecLegend.name_of(g)])
	if g.accents.size():
		var names := []
		for a in g.accents: names.append(ACC_N.get(a, a))
		out.append(["Growths", ", ".join(names)])
	return out
