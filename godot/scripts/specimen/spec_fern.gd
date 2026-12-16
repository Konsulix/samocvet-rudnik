class_name SpecFern
extends RefCounted
## Fossil leaves from Svalbard's coal measures (the plant beds round Pyramiden): a split slab of shale with a leaf laid
## flat on it as a thin film — a tree-fern frond (pinnae of tongue-shaped pinnules), ginkgo fans, sprigs of dawn
## redwood or a jointed horsetail. The film is what makes it: glossy black carbon on grey mudstone, gold pyrite on black
## shale, pale silver on black, or rusty iron on buff stone. Sometimes both halves of the split (the leaf and its
## pressed counterpart), sometimes leaf litter round it. Legendary "spring": light runs up its veins and it greens as if
## alive. The leaf film: shaders/fern_film.gdshader; the slab: the generator's rock material on its own shape.
## (16.12) The plants are pictures now — a scan and GPT photographs of real prints (assets/specimen/fern_prints) cut
## out by prototype/tools/fossil_plants/plant_mask.py — laid on a plate of shale of its own (_slab: straight broken
## edges, stepped beds) or a split ironstone concretion with its rusty rind; the stone's colour follows the film (_tone).

const U := preload("res://scripts/specimen/spec_util.gd")
const FILM_SHADER := preload("res://shaders/fern_film.gdshader")

const PLANT := ["fern", "ginkgo", "redwood", "horsetail", "palm", "annularia", "lepido"]
const PLANT_N := {fern = "tree fern", ginkgo = "ginkgo leaves", redwood = "dawn redwood", horsetail = "horsetail",
	palm = "fan palm", annularia = "star leaves", lepido = "scale-tree bark"}
## the film: its colour, and the stone it lies on
const FILM := [
	{name = "carbon film", col = 0x141110, stone = 0x8e8a80},
	{name = "pyritized", col = 0xd8ac48, stone = 0x34322f},
	{name = "silver film", col = 0xa9aeb0, stone = 0x2e2c2a},
	{name = "iron-stained", col = 0x8e3c16, stone = 0x7a664a},
	{name = "natural cast", col = 0xd6c6a2, stone = 0xd6c6a2},
	{name = "kaolinite", col = 0xece6da, stone = 0x8c8070},
	{name = "brown film", col = 0x4a2812, stone = 0xdccdaa},
	{name = "ammolite leaf", col = 0x1a1410, stone = 0x34322f},
	{name = "opal leaf", col = 0x101828, stone = 0x8a7a5a},
]
## crystals grown over the leaf where it rotted away: their colour, metal, shape
const CRYS := {
	pyrite = {name = "pyrite crystals", col = 0xe8c060, metal = 1.0, rough = 0.18, shape = "cube"},
	quartz = {name = "quartz druse", col = 0xc8d4dc, metal = 0.0, rough = 0.04, shape = "point"},
	amethyst = {name = "amethyst druse", col = 0xa060d8, metal = 0.0, rough = 0.06, shape = "point"},
	calcite = {name = "calcite crystals", col = 0xf0c070, metal = 0.0, rough = 0.12, shape = "point"},
}
## how far the split rock is tipped up to the viewer (the film's shader reads the rock's coordinates after it)
const LEAN := 0.9
## (16.12) plants taken from scans of real slabs (Digital Atlas of Ancient Life, CC0; plant_mask.py): their shape, relief
## and own lines in one picture each, drawn by the film's shader (part 6). A plant with none here is still drawn in code.
const PRINTS := {fern = ["fern", "neuro"], ginkgo = ["ginkgo_g"], redwood = ["meta"], horsetail = ["equi"], lepido = ["lepido_g"],
	annularia = ["annul2"], palm = ["palm"]}
const PRINT_DIR := "res://assets/specimen/fern_prints/"
static var _print_meta := {}
static var _print_tex := {}
const GUEST_N := {dragonfly = "dragonfly", fish = "little fish"}

static func genes(seed_v: int, tr: Array, o: Dictionary = {}) -> Dictionary:
	var rng := Rng32.new((seed_v * 2246822519 + 59) % 4294967296)
	var g := {kind = "fern"}
	g.plant = PLANT[int(Stones.pick_w([[0, 4.0], [1, 2.0], [2, 1.6], [3, 1.0], [4, 1.6], [5, 1.8], [6, 1.2]], rng))]
	g.film = int(Stones.pick_w([[0, 3.0], [1, 1.5], [2, 2.0], [3, 1.5], [4, 2.0], [6, 2.0], [7, 1.1], [8, 0.8]], rng))
	g.pair = rng.next() < 0.2
	g.litter = rng.next() < 0.4
	g.seed = int(rng.next() * 100000.0)
	# the later genes on their own stream: how it is shown (a split ironstone nodule), its film there, a visitor
	var r2 := Rng32.new((seed_v * 1597334677 + 211) % 4294967296)
	var nod: bool = r2.next() < 0.3 and g.plant in ["fern", "annularia", "redwood", "horsetail"]
	var nf := int(Stones.pick_w([[0, 2.0], [3, 1.2], [4, 2.0], [5, 2.5]], r2))
	var np := r2.next() < 0.65
	var gr := r2.next()
	var dn := r2.next()
	g.show = "nodule" if nod else "slab"
	if nod:
		g.film = nf
		g.pair = np
		g.litter = false
	g.guest = "" if nod else "dragonfly" if gr < 0.09 else "fish" if gr < 0.16 else ""
	# the rock it split from: grey mudstone under carbon, black shale under pyrite and silver, ironstone under rust,
	# pale limestone (or white gypsum) under a cast and the Green River brown
	var rk := r2.next()
	# crystals grown into the hollow the leaf left
	var cr := r2.next()
	var ck := r2.next()
	g.crystals = "" if cr > 0.28 else String(Stones.pick_w([["pyrite", 3.0], ["amethyst", 2.5], ["calcite", 2.0], ["quartz", 1.0]], Rng32.new(int(ck * 100000.0))))
	g.fire_h = r2.next()
	# black manganese dendrites branching in from the slab's edge (they would not show on black shale)
	g.dendrites = not nod and dn < 0.35
	if "irid" in tr or "aurora" in tr:
		g.film = 1
		g.show = "slab"
	for k in ["plant", "film", "pair", "litter", "show", "guest", "dendrites", "crystals"]:
		if o.has(k): g[k] = o[k]
	# which scan of the plant (on its own stream: the genes above stay as they were)
	var r3 := Rng32.new((seed_v * 3266489917 + 97) % 4294967296)
	var pr: Array = PRINTS.get(g.plant, [])
	g.print = String(pr[int(r3.next() * pr.size()) % pr.size()]) if pr.size() else ""
	if o.has("print"): g.print = o.print
	# (16.12, playtest: «too perfect — in life a print is a fragment») how much of it was lost: a few nearly whole (rare,
	# dear), most worn and broken in patches; and a third too big for the slab, cut off by its broken edge. Own stream
	var r4 := Rng32.new((seed_v * 2654435761 + 433) % 4294967296)
	var fr := r4.next()
	var fv := r4.next()
	g.frag = 0.06 if fr < 0.25 else 0.15 + fv * 0.35
	var bg := r4.next()
	var bk := r4.next()
	var bs := r4.next()
	g.big = 0.0 if bg > 0.3 else 1.15 + bk * 0.2
	g.big_off = (bs - 0.5) * 2.0
	if o.has("frag"): g.frag = float(o.frag)
	if o.has("big"): g.big = float(o.big)
	# (a scanned slab brings its own scraps: no leaf litter drawn in code beside it)
	if g.print != "": g.litter = false
	# what does not go together: a big palm or a strip of bark will not fit a nodule; kaolinite is a nodule's film
	if g.show == "nodule" and g.plant in ["ginkgo", "palm", "lepido"]: g.show = "slab"
	if g.show == "nodule":
		g.guest = ""
		g.dendrites = false
	if g.show == "nodule" or String(g.guest) != "": g.big = 0.0
	if int(g.film) in [1, 2]: g.dendrites = false
	if int(g.film) == 5 and g.show != "nodule": g.film = 4
	# (16.12) bark is solid: in pyrite, ammolite or opal it lost its cushions and read as a blot — carbon instead
	if g.plant == "lepido" and int(g.film) in [1, 7, 8] and not o.has("film"): g.film = 0
	# (and as a pale cast on pale stone its pattern hardly showed: iron-stained instead)
	if g.plant == "lepido" and int(g.film) == 4 and not o.has("film"): g.film = 3
	g.rock = ["shale", "black_shale", "black_shale", "siltstone", "marl" if rk < 0.6 else "gypsum", "ironstone", "marl", "black_shale", "siltstone"][int(g.film)]
	# (crystals would be lost on a film that glitters or burns with colour already)
	if int(g.film) in [1, 7, 8] and not o.has("crystals"): g.crystals = ""
	if g.show == "nodule": g.rock = "concretion"
	return g

static func accents(g: Dictionary) -> Array:
	var out := ["film", "plant"]
	if g.get("show", "") == "nodule": out.append("nodule")
	if g.get("pair", false): out.append("pair")
	if g.get("litter", false): out.append("litter")
	if String(g.get("guest", "")) != "": out.append("guest")
	if g.get("dendrites", false): out.append("dendrites")
	if String(g.get("crystals", "")) != "": out.append("crystals")
	return out

static func gene_name(id: String, g: Dictionary) -> String:
	match id:
		"film": return FILM[int(g.film)].name
		"plant": return PLANT_N.get(g.plant, "")
		"pair": return "part & counterpart"
		"litter": return "leaf litter"
		"nodule": return "ironstone nodule"
		"guest": return GUEST_N.get(g.get("guest", ""), "")
		"dendrites": return "manganese dendrites"
		"crystals": return String((CRYS.get(g.get("crystals", ""), {}) as Dictionary).get("name", ""))
	return ""

## rk: on a rock, what the film needs to be drawn as the rock itself ({scan, col (linear), to_film}); a nodule has none
static func film_mat(f: Dictionary, mould: bool, spring: bool, stone_c: Color, rk: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FILM_SHADER
	var fc := Color.hex(int(FILM[int(f.film)].col) << 8 | 0xff)
	# a cast is the stone itself
	if int(f.film) == 4: fc = stone_c
	m.set_shader_parameter("film_col", fc)
	m.set_shader_parameter("stone_col", stone_c)
	m.set_shader_parameter("film", int(f.film))
	m.set_shader_parameter("mould", 1.0 if mould else 0.0)
	m.set_shader_parameter("spring", 1.0 if spring and not mould else 0.0)
	m.set_shader_parameter("seed", float(int(f.seed) % 97))
	m.set_shader_parameter("fire_h", float(f.get("fire_h", 0.3)))
	if String(f.get("print", "")) != "":
		m.set_shader_parameter("print_tex", print_tex(String(f.print)))
		# a solid print (bark, a stem) is read by its pattern: its own lines drawn strongly
		m.set_shader_parameter("print_lines", clampf(float(print_meta(String(f.print)).get("cover", 0.2)) * 2.2, 0.4, 0.95))
	m.set_shader_parameter("frag", float(f.get("frag", 0.3)))
	if rk.size():
		var i: int = rk.scan
		var rc: Color = rk.col
		m.set_shader_parameter("rocky", 1.0)
		m.set_shader_parameter("scan_diff", SpecMat.scan_tex(i, "diff"))
		m.set_shader_parameter("scan_nrm", SpecMat.scan_tex(i, "nor_gl"))
		m.set_shader_parameter("scan_rough", SpecMat.scan_tex(i, "rough"))
		m.set_shader_parameter("rock_col", Vector3(rc.r, rc.g, rc.b))
		m.set_shader_parameter("scan_grey", 1.0)
		m.set_shader_parameter("to_film", rk.to_film)
		m.set_shader_parameter("lean_a", LEAN)
		m.set_shader_parameter("peel", [0.5, 0.25, 0.4, 0.6, 0.0, 0.3, 0.5, 0.22, 0.15][int(f.film)])
	return m

static func build(b: RefCounted, gene: Dictionary, use_rock: Callable, st: Dictionary) -> MeshInstance3D:
	var f: Dictionary = gene.fossil
	var nod: bool = f.get("show", "") == "nodule"
	var root: Node3D = b.root
	var spring: bool = gene.fx == "spring"
	var pair: bool = f.get("pair", false)
	# the generator's own rock, split along a bedding plane: a flat face for the leaf, the living rock round it
	var srng := Rng32.new(int(f.seed) * 19 + 3)
	# (a nodule: a rounded ironstone lump split through its middle)
	var rk: MeshInstance3D = use_rock.call("chunk" if nod else "slab" if srng.next() < 0.7 else "chunk")
	_tone(b, rk, f, srng)
	var stone_c: Color = (rk.get_meta("base", Color(0.3, 0.3, 0.3)) as Color).linear_to_srgb()
	# (16.12) a plate of shale (or a split nodule) of its own, not the generator's bun: a broad flat face for the plant
	var sp := _slab(rk, st, srng, nod)
	# the plant's long axis along the face's longer side, sized to sit inside it
	var ea: float = maxf(sp.ex, sp.ez)
	var eb: float = minf(sp.ex, sp.ez)
	var k := ea / 0.95
	var rx := eb * 0.95 / k
	var rz := ea * 0.95 / k
	var yaw := PI * 0.5 if sp.ex >= sp.ez else 0.0
	yaw += (srng.next() - 0.5) * 0.25
	# (a plant too big for its slab: it runs off the broken edge at one end)
	var big := float(f.get("big", 0.0))
	var shift := Vector3.ZERO
	if big > 1.0:
		rx *= big
		rz *= big
		shift = Basis(Vector3.UP, yaw) * Vector3(0, 0, (big - 1.0) * rz / big * k * 0.45 * float(f.get("big_off", 0.0)))
	var t1 := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), Vector3(sp.cx, 0.0, sp.cz) + shift)
	var halves := [[t1, false, 0.0, Transform3D.IDENTITY]]
	# the rock's top as heights: the leaf is laid over its relief, not printed on a plane
	var hf := _hfield(rk.get_meta("geo"))
	var scan := int(RockKit.SCAN_OF.get(String(gene.rock), 0))
	var rcol: Color = rk.get_meta("base", Color(0.3, 0.3, 0.3))
	if pair:
		# the counterpart: the other half of the split, its face the mirror of this one, laid beside it
		var rg: Geo = rk.get_meta("geo")
		var dz := rg.aabb().size.z * 1.04
		var mir := Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3.BACK), Vector3(0, 0, dz))
		U.mesh(_mirror(rg, dz), rk.material_override, root)
		halves.append([mir * t1, true, dz, mir])
	var main: MeshInstance3D = null
	for h: Array in halves:
		var mould: bool = h[1]
		var leaf := Node3D.new()
		root.add_child(leaf)
		leaf.transform = h[0]
		var made := _plant(f, rx, rz, mould)
		# (the plant stops at the slab's broken edge, raggedly: COLOR.a how far inside the face a point is)
		_clip(made.g, t1, sp)
		if made.gq: _clip(made.gq, t1, sp)
		_drape(made.g, h[0], hf, mould, float(h[2]), 0.006)
		for key in ["pts", "lit", "gpts", "dpts"]:
			_drape_pts(made[key], h[0], hf, mould, float(h[2]))
		var rkd := {scan = scan, col = rcol, to_film = (h[0] as Transform3D).basis.inverse()}
		if nod:
			# the concretion's iron-rich rind round the face's rim, rusty, in a band of its own
			var rg := _rind(sp.outline as PackedVector2Array)
			var rx3: Transform3D = h[3]
			_drape(rg, rx3, hf, mould, float(h[2]), 0.002)
			var rd := {scan = scan, col = rcol, to_film = rx3.basis.inverse()}
			U.mesh(rg, film_mat({film = 3, seed = int(f.seed) + 3}, false, false, stone_c, rd), leaf.get_parent()).transform = rx3
		var mi := U.mesh(made.g, film_mat(f, mould, spring, stone_c, rkd), leaf)
		if spring:
			# (15.12) the card's spring comes and goes with it (CardSpring drives the film's life)
			var ms: Array = root.get_meta("spring_mats", [])
			ms.append(mi.material_override)
			root.set_meta("spring_mats", ms)
		if made.gq:
			_drape(made.gq, h[0], hf, mould, float(h[2]), 0.0065)
			var gf := f.duplicate()
			gf.print = "dfly" if f.guest == "dragonfly" else "fish"
			U.mesh(made.gq, film_mat(gf, mould, false, stone_c, rkd), leaf)
		if made.gd:
			_drape(made.gd, h[0], hf, mould, float(h[2]), 0.0045)
			var dl := Node3D.new()
			leaf.add_child(dl)
			var dm := film_mat({film = 0, seed = f.seed}, false, false, stone_c, rkd)
			dm.set_shader_parameter("film_col", Color(0.07, 0.05, 0.04))
			dm.set_shader_parameter("relief", 0.25)
			U.mesh(made.gd, dm, dl)
		if main == null:
			main = mi
			# what grows round it (lichen, ferns, flowers, moss) keeps to the bare stone of the face's rim, off the plant
			var grid := String(print_meta(String(f.get("print", ""))).get("grid", ""))
			var inv := t1.affine_inverse()
			var bare := (sp.face_pts as Array).filter(func(p: Vector3) -> bool: return _cover_at(made.scan, grid, inv * p) < 0.12)
			if bare.size() > 8:
				# (16.12) gathered at one end of the slab, a little at the other — a forest floor round the print, not a
				# sprinkling all round its rim
				var cr := Rng32.new(int(f.seed) * 41 + 9)
				var a1 := cr.next() * TAU
				var a2 := a1 + PI + (cr.next() - 0.5) * 1.2
				var near := func(p: Vector3, a: float, w: float) -> bool:
					return absf(wrapf(atan2(p.z - float(sp.cz), p.x - float(sp.cx)) - a, -PI, PI)) < w
				var main_c := bare.filter(func(p: Vector3) -> bool: return near.call(p, a1, 0.85))
				var side_c := bare.filter(func(p: Vector3) -> bool: return near.call(p, a2, 0.5))
				if main_c.size() < 6: main_c = bare
				if side_c.size() < 4: side_c = main_c
				# (and the counterpart beside it has its own: a third of what grows, on its mirrored rim)
				var mir_x: Transform3D = (halves[1] as Array)[3] if halves.size() > 1 else Transform3D.IDENTITY
				var two := halves.size() > 1
				st.pick = func() -> Vector3:
					var src: Array = main_c if srng.next() < 0.72 else side_c
					var q: Vector3 = src[int(floor(srng.next() * src.size()))]
					return mir_x * q if two and srng.next() < 0.35 else q
				st.pick_any = st.pick
			_marks(b, root, leaf, made)
			if nod:
				var lx0 := U.rel_xform(leaf, root)
				b._mark("nodule", lx0 * Vector3(rx * 0.9, 0.0, 0.0), (lx0.basis * Vector3.UP).normalized())
			if String(f.get("crystals", "")) != "":
				var lx := U.rel_xform(leaf, root)
				for cp in _crystals(mi, leaf, String(f.crystals), k, Rng32.new(int(f.seed) * 23 + 1), made.scan):
					b._mark("crystals", lx * (cp as Vector3), (lx.basis * Vector3.UP).normalized())
		else:
			var xf2 := U.rel_xform(leaf, root)
			b._mark("pair", xf2 * Vector3.ZERO, xf2.basis * Vector3.UP)
	if spring:
		root.set_meta("dim", true)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.5, 1.0, 0.4)
		lamp.light_energy = 0.3
		lamp.omni_range = 2.2
		lamp.position = Vector3(sp.cx, sp.y0 + 0.6, sp.cz)
		root.add_child(lamp)
		root.set_meta("spring_lamp", lamp)
	return main

## everything the leaf film holds, in the plant's own frame (its face an ellipse rx × rz round the origin)
static func _plant(f: Dictionary, rx: float, rz: float, mould: bool) -> Dictionary:
	var rng := Rng32.new(int(f.seed) * 7 + 5)
	var g := Geo.new()
	var pts := []
	var scan := {}
	# (16.12) every plant is a picture now (PRINTS): the two draws the code-drawn plants took first stay, so each find
	# keeps the turn of its picture
	rng.next()
	rng.next()
	var guest_k := String(f.get("guest", "")) != ""
	if guest_k:
		# a visitor beside it: the plant takes one end of the face, the visitor the other
		pts = _scan(g, rng, String(f.print), rx, rz * 0.66, scan)
		var oz := -rz * 0.33
		for i in g.v.size():
			g.v[i].z += oz
		pts = pts.map(func(pt: Vector3) -> Vector3: return pt + Vector3(0, 0, oz))
		scan.oz = oz
	else:
		pts = _scan(g, rng, String(f.print), rx, rz, scan)
	var lit := []
	var gpts := []
	var gq: Geo = null
	if guest_k:
		# (16.12) beside a plant from a picture, the visitor is a picture too (art/fossil_plants_gpt), on its own sheet
		var gs := _guest_scan(Rng32.new(int(f.seed) * 31 + 17), "dfly" if f.guest == "dragonfly" else "fish", rx, rz, scan)
		gq = gs.g
		gpts = gs.pts
	# a film lying flat: its normal straight up, whichever way its triangles wind (the trunk keeps its round ones)
	var had := g.own_n.size()
	g.own_n.resize(g.v.size())
	for i in range(had, g.v.size()):
		g.own_n[i] = Vector3.UP
	var gd: Geo = null
	var dpts := []
	if f.get("dendrites", false):
		gd = Geo.new()
		# (on the slab, not on a plant made too big for it; 16.12)
		var bk := maxf(float(f.get("big", 0.0)), 1.0)
		dpts = _dendrites(gd, Rng32.new(int(f.seed) * 11 + (3 if mould else 1)), rx / bk, rz / bk)
		gd.own_n.resize(gd.v.size())
		gd.own_n.fill(Vector3.UP)
	return {g = g, pts = pts, lit = lit, gpts = gpts, gd = gd, dpts = dpts, scan = scan, gq = gq}

static func print_meta(name: String) -> Dictionary:
	if _print_meta.is_empty():
		var fa := FileAccess.open(PRINT_DIR + "prints.json", FileAccess.READ)
		if fa: _print_meta = JSON.parse_string(fa.get_as_text()) as Dictionary
	return _print_meta.get(name, {})

static func print_tex(name: String) -> Texture2D:
	if not _print_tex.has(name): _print_tex[name] = load(PRINT_DIR + name + ".png")
	return _print_tex[name]

## a plant from a scan: one sheet the size of the face (its picture's own proportions, the long side along the face),
## finely divided so it lies over the rock's relief; the shader cuts the plant out of it. Turned end for end or
## mirrored at random. UV the picture, UV2.x how far along the plant (for the spring's wave), COLOR.b part 6.
static func _scan(g: Geo, rng: Rng32, name: String, rx: float, rz: float, info: Dictionary = {}) -> Array:
	var md := print_meta(name)
	var asp := float(md.get("aspect", 1.0))
	# the picture's long side along z (the face's long side)
	var tall := asp < 1.0
	var la := asp if not tall else 1.0 / asp
	var hl := rz * 1.08
	var hs := hl / la
	# (the picture's corners are bare stone: it may stand a little past the face's ellipse there)
	if hs > rx * 1.18:
		hs = rx * 1.18
		hl = hs * la
	var fu := rng.next() < 0.5
	var fv := rng.next() < 0.5
	info.merge({name = name, hs = hs, hl = hl, tall = tall, fu = fu, fv = fv}, true)
	var nx := 28
	var nz := int(clampf(28.0 * hl / hs, 28.0, 72.0))
	var b0 := g.v.size()
	for j in nz + 1:
		for i in nx + 1:
			var a := float(i) / nx
			var c := float(j) / nz
			g.v.append(Vector3((a * 2.0 - 1.0) * hs, 0.0004, (c * 2.0 - 1.0) * hl))
			# picture coordinates: its long side runs with c
			var pu := c if not tall else a
			var pv := a if not tall else c
			if fu: pu = 1.0 - pu
			if fv: pv = 1.0 - pv
			g.rp.append(Vector3(pu, pv, c))
			g.col.append(Color(0, rng.next(), 0.6, 0))
	for j in nz:
		for i in nx:
			var q := b0 + j * (nx + 1) + i
			g.idx.append_array([q, q + nx + 1, q + 1, q + 1, q + nx + 1, q + nx + 2])
	# the callouts' points: on the plant itself
	var out := []
	for pt: Array in md.get("pts", []):
		var pu := float(pt[0])
		var pv := float(pt[1])
		if fu: pu = 1.0 - pu
		if fv: pv = 1.0 - pv
		var c := pu if not tall else pv
		var a := pv if not tall else pu
		out.append(Vector3((a * 2.0 - 1.0) * hs, 0.0, (c * 2.0 - 1.0) * hl))
	return out

## a nodule face's rind: rings from well inside its outline out to the rim, UV.x how far out (part 10 of the film shader)
static func _rind(out: PackedVector2Array) -> Geo:
	var g := Geo.new()
	var M := out.size()
	var R := 10
	for r in R + 1:
		var t := 0.55 + 0.45 * float(r) / R
		for i in M:
			var p := out[i] * t
			g.v.append(Vector3(p.x, 0.0, p.y))
			g.rp.append(Vector3(t, 0.0, 0.0))
			g.col.append(Color(0, 0.5, 1.0, 0))
	for r in R:
		for i in M:
			var j := (i + 1) % M
			var a := r * M + i
			var b := r * M + j
			g.idx.append_array([a, a + M, b, b, a + M, b + M])
	return g

## where a scanned plant lies on the face (0..1 from its picture's coarse grid; 0 off the picture)
static func _cover_at(scan: Dictionary, grid: String, p: Vector3) -> float:
	if grid.length() != 1024: return 0.0
	var a := p.x / float(scan.hs) * 0.5 + 0.5
	var c := (p.z - float(scan.get("oz", 0.0))) / float(scan.hl) * 0.5 + 0.5
	if a < 0.0 or a >= 1.0 or c < 0.0 or c >= 1.0: return 0.0
	var pu := c if not scan.tall else a
	var pv := a if not scan.tall else c
	if scan.fu: pu = 0.999 - pu
	if scan.fv: pv = 0.999 - pv
	return float(int(grid[int(pv * 32.0) * 32 + int(pu * 32.0)])) / 9.0

## a visitor from a picture (a dragonfly, a little fish): its own sheet where the plant leaves the face barest, turned any way
static func _guest_scan(rng: Rng32, name: String, rx: float, rz: float, scan: Dictionary) -> Dictionary:
	var grid := String(print_meta(String(scan.get("name", ""))).get("grid", ""))
	var s := minf(rx, rz) * 0.5
	var best := Vector3.ZERO
	var bc := INF
	if scan.has("oz"):
		s = minf(rx * 0.85, rz * 0.36)
		best = Vector3((rng.next() - 0.5) * rx * 0.2, 0, rz * 0.62)
		bc = -1.0
	for k in (36 if bc > 0.0 else 0):
		var a := rng.next() * TAU
		var r := 0.3 + rng.next() * 0.42
		var q := Vector3(sin(a) * rx * r, 0, cos(a) * rz * r)
		var c := 0.0
		for dx in [-1.0, 0.0, 1.0]:
			for dz in [-1.0, 0.0, 1.0]:
				c += _cover_at(scan, grid, q + Vector3(dx, 0, dz) * s * 0.6)
		if c < bc:
			bc = c
			best = q
	var gg := Geo.new()
	var pts := _scan(gg, rng, name, s, s)
	var bs := Basis(Vector3.UP, rng.next() * TAU)
	for i in gg.v.size():
		gg.v[i] = bs * gg.v[i] + best
	pts = pts.map(func(pt: Vector3) -> Vector3: return bs * pt + best)
	gg.own_n.resize(gg.v.size())
	gg.own_n.fill(Vector3.UP)
	return {g = gg, pts = pts}

static func _marks(b: RefCounted, root: Node3D, leaf: Node3D, made: Dictionary) -> void:
	var xf := U.rel_xform(leaf, root)
	var up := (xf.basis * Vector3.UP).normalized()
	var pts: Array = made.pts
	for k in mini(3, pts.size()):
		b._mark("film", xf * (pts[int(k * pts.size() / 3)] as Vector3), up)
	if pts.size(): b._mark("plant", xf * (pts[0] as Vector3), up)
	if (made.lit as Array).size(): b._mark("litter", xf * (made.lit[0] as Vector3), up)
	for p in made.gpts:
		b._mark("guest", xf * (p as Vector3), up)
	for p in made.dpts:
		b._mark("dendrites", xf * (p as Vector3), up)

## (16.12) the stone's colour by its film, as real ones are: carbon on grey shale, pyrite and silver on black, rust on
## buff siltstone, the Green River's brown on cream; each a little its own
const TONE := [0x6e6a64, 0x403e3b, 0x3c3a38, 0x7e705a, 0x867c68, 0x5a4430, 0x908670, 0x403e3b, 0x7a7060]
static func _tone(b: RefCounted, rk: MeshInstance3D, f: Dictionary, rng: Rng32) -> void:
	var c := Color.hex(int(TONE[int(f.film)]) << 8 | 0xff)
	if f.get("show", "") == "nodule": c = Color.hex(0x7c6a56ff) if int(f.film) != 5 else Color.hex(0x6e5a48ff)
	var v := 0.88 + rng.next() * 0.24
	c = Color(c.r * v, c.g * v, c.b * v).srgb_to_linear()
	# the rock's shader multiplies its photo by this colour (sd·0.2 + sd·d_col·2.5): ask for what makes the stone come
	# out the colour wanted, whatever the photo's own cast
	var mn: Vector3 = SpecMat.SCAN_MEAN[int(RockKit.SCAN_OF.get(String(f.get("rock", "shale")), 6))]
	# (16.12) the photo taken grey (scan_grey): its own patches of blue and brown made the slab's sides look like
	# different stones glued on — the colour is this one alone
	mn = Vector3.ONE * (mn.x * 0.3 + mn.y * 0.5 + mn.z * 0.2)
	c = Color(maxf(0.0, (c.r - 0.2 * mn.x) / (2.5 * mn.x)), maxf(0.0, (c.g - 0.2 * mn.y) / (2.5 * mn.y)), maxf(0.0, (c.b - 0.2 * mn.z) / (2.5 * mn.z)))
	rk.set_meta("base", c)
	b.dt.col = c
	var m := rk.material_override as ShaderMaterial
	while m:
		m.set_shader_parameter("d_col", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("scan_grey", 1.0)
		m = m.next_pass as ShaderMaterial

## (16.12) the stone itself, made here rather than taken from the generator's round lump: a broken plate of shale —
## a broad flat face it split along, an outline of straight broken edges with a bite or two out of it, its sides
## stepped in beds — or, for a nodule, a flattened ironstone egg split through its middle, its half a smooth dome
## under the face. Returns the face's middle and reach; the rock's own Geo is replaced (it is drawn in _finish).
static func _slab(rk: MeshInstance3D, st: Dictionary, rng: Rng32, nod: bool) -> Dictionary:
	var nz := FastNoiseLite.new()
	nz.seed = int(rng.next() * 100000.0)
	nz.frequency = 1.0
	nz.fractal_octaves = 3
	var M := 160
	var a := 0.95
	var bz := 0.6 + rng.next() * 0.16
	var T := 0.2 + rng.next() * 0.06 if not nod else 0.3
	var yt := T * 0.5
	# the outline: a handful of straight broken edges (a nodule: a smooth oval)
	var out := PackedVector2Array()
	if nod:
		for i in M:
			var t := TAU * i / M
			# an egg, a little lumpy: fuller at one end, pinched here and there
			var egg := 1.0 + 0.1 * cos(t) * (1.0 if bz > 0.68 else -1.0)
			out.append(Vector2(cos(t) * a, sin(t) * bz * egg) * (1.0 + nz.get_noise_2d(cos(t) * 1.2, sin(t) * 1.2) * 0.09))
	else:
		var n := 6 + int(rng.next() * 4)
		var off := rng.next() * TAU
		var cn := PackedVector2Array()
		for i in n:
			var t := off + TAU * (i + (rng.next() - 0.5) * 0.55) / n
			cn.append(Vector2(cos(t) * a, sin(t) * bz) * (0.84 + rng.next() * 0.22))
		var L := PackedFloat32Array()
		var tot := 0.0
		for i in n:
			L.append(tot)
			tot += cn[i].distance_to(cn[(i + 1) % n])
		var e := 0
		for m in M:
			var s := tot * m / M
			while e < n - 1 and L[e + 1] <= s: e += 1
			var ln := cn[e].distance_to(cn[(e + 1) % n])
			out.append(cn[e].lerp(cn[(e + 1) % n], (s - L[e]) / maxf(ln, 1e-6)))
		# a broken edge is never quite straight: a little wander and fine teeth
		var bites := int(rng.next() * 2.4)
		var bt := []
		for k in bites:
			bt.append([rng.next() * TAU, 0.18 + rng.next() * 0.25, 0.07 + rng.next() * 0.09])
		for m in M:
			var p := out[m]
			var ang := atan2(p.y / bz, p.x / a)
			var r := 1.0 + nz.get_noise_1d(m * 0.35) * 0.02 + nz.get_noise_1d(m * 1.6 + 300.0) * 0.006
			for b: Array in bt:
				var d := absf(wrapf(ang - float(b[0]), -PI, PI)) / float(b[1])
				if d < 1.0: r -= float(b[2]) * (1.0 - d * d) * (1.0 - d * d)
			out[m] = p * r
	var g := Geo.new()
	# a strip from ring A down (or out) to ring B: its triangles turned to face out (along-ring × A→B)
	var strip := func(A: PackedVector3Array, B: PackedVector3Array, ka: float, kb: float) -> void:
		var b0 := g.v.size()
		for i in M:
			g.v.append(A[i])
			g.col.append(Color(ka, 0.5, ka))
		for i in M:
			g.v.append(B[i])
			g.col.append(Color(kb, 0.5, kb))
		for i in M:
			var j := (i + 1) % M
			var q := [b0 + i, b0 + M + i, b0 + j, b0 + j, b0 + M + i, b0 + M + j]
			var want := (A[j] - A[i]).cross(B[i] - A[i])
			if want.length_squared() < 1e-14: want = (B[j] - B[i]).cross(B[i] - A[i])
			for t in 2:
				var pa := g.v[q[t * 3]]
				var pb := g.v[q[t * 3 + 1]]
				var pc := g.v[q[t * 3 + 2]]
				if (pc - pb).cross(pa - pb).dot(want) < 0.0:
					g.idx.append_array([q[t * 3], q[t * 3 + 2], q[t * 3 + 1]])
				else:
					g.idx.append_array([q[t * 3], q[t * 3 + 1], q[t * 3 + 2]])
	# the face: rings from the middle out, gently uneven; a slab's rim flaked down here and there
	var K := 30
	var ring := func(t: float) -> PackedVector3Array:
		var rr := PackedVector3Array()
		for i in M:
			var p := out[i] * t
			var y := yt + nz.get_noise_2d(p.x * 1.6 + 50.0, p.y * 1.6) * 0.014 + nz.get_noise_2d(p.x * 7.0, p.y * 7.0 + 90.0) * 0.003
			if not nod:
				var fl := maxf(0.0, nz.get_noise_1d(i * 0.35 + 600.0) * 2.2 - 0.25)
				y -= fl * 0.035 * smoothstep(0.86, 1.0, t)
			y -= 0.006 * smoothstep(0.95, 1.0, t)
			rr.append(Vector3(p.x, y, p.y))
		return rr
	var prev: PackedVector3Array = ring.call(0.0)
	var shade := func(t: float) -> float:
		# a nodule's face: a darker rind of iron round its rim, a faint ring inside it
		if not nod: return 1.0
		return 1.0 - 0.6 * smoothstep(0.78, 0.97, t) - 0.12 * (1.0 - absf(t - 0.7) / 0.06) * float(absf(t - 0.7) < 0.06)
	for k in range(1, K + 1):
		var cur: PackedVector3Array = ring.call(float(k) / K)
		strip.call(prev, cur, shade.call(float(k - 1) / K), shade.call(float(k) / K))
		prev = cur
	var rim := prev
	var sides := []
	if nod:
		# the half egg under it: a smooth rusty dome
		var J := 12
		var last := rim
		for j in range(1, J + 1):
			var ph := PI * 0.5 * float(j) / J
			var rr := PackedVector3Array()
			for i in M:
				var p := out[i] * (cos(ph) * 0.97 + 0.03)
				var y := yt - 0.004 - T * sin(ph) * (1.0 + nz.get_noise_2d(p.x * 2.0, p.y * 2.0 + 30.0) * 0.08)
				rr.append(Vector3(p.x, y, p.y))
			strip.call(last, rr, 0.8, 0.8 - 0.25 * ph)
			sides.append(rr)
			last = rr
	else:
		# (16.12, playtest: stepped beds read as blocks glued together) the side is one broken surface from the face's
		# rim down: rough in both directions, a faint bedding in its shading only, darker towards the bottom
		var J := 7
		var top := rim
		for j in range(1, J + 1):
			var t := float(j) / J
			var rr := PackedVector3Array()
			for i in M:
				var o := nz.get_noise_2d(i * 0.09, t * 3.0 + 900.0) * 0.03 + nz.get_noise_2d(i * 0.45, t * 9.0 + 400.0) * 0.008 - 0.012 * t
				var p := out[i] * (1.0 + o)
				rr.append(Vector3(p.x, yt - 0.006 - (T - 0.006) * t + nz.get_noise_2d(i * 0.2, t * 5.0 + 70.0) * 0.006, p.y))
			var bed := 0.04 * sin(t * 17.0 + nz.get_noise_1d(t * 3.0 + 11.0) * 4.0)
			var ka := 0.9 - 0.16 * float(j - 1) / J + bed
			var kb := 0.9 - 0.16 * t + bed
			strip.call(top, rr, ka, kb)
			sides.append(rr)
			top = rr
		rim = top
	# the bottom: a rough broken underside, bulging and pitted, not a sawn plane. A ring turning under the edge, then
	# the rest filled from a grid of points (rings drawn in to the middle met there in a pinched star of creases)
	var last_r: PackedVector3Array = sides[-1]
	var under := PackedVector3Array()
	var under2 := PackedVector2Array()
	for i in M:
		var q := last_r[i]
		var x := q.x * 0.9
		var z := q.z * 0.9
		under.append(Vector3(x, q.y - (0.004 if nod else 0.018), z))
		under2.append(Vector2(x, z))
	strip.call(last_r, under, 0.72, 0.6)
	var ub := g.v.size()
	for i in M:
		g.v.append(under[i])
		g.col.append(Color(0.6, 0.5, 0.6))
	var y_u := under[0].y
	var cpts := PackedVector2Array(under2)
	var step := 0.07
	var x0 := -a
	while x0 <= a:
		var z0 := -bz * 1.2
		while z0 <= bz * 1.2:
			var q := Vector2(x0 + (nz.get_noise_2d(x0 * 9.0, z0 * 9.0) * 0.4) * step, z0 + (nz.get_noise_2d(z0 * 9.0 + 7.0, x0 * 9.0) * 0.4) * step)
			if Geometry2D.is_point_in_polygon(q / 0.97, under2):
				cpts.append(q)
				var dep := 0.035 + nz.get_noise_2d(q.x * 2.0 + 200.0, q.y * 2.0) * 0.02 + nz.get_noise_2d(q.x * 7.0, q.y * 7.0 + 300.0) * 0.006
				if nod: dep = 0.006
				g.v.append(Vector3(q.x, y_u - dep, q.y))
				g.col.append(Color(0.55, 0.5, 0.55))
			z0 += step
		x0 += step
	var tri := Geometry2D.triangulate_delaunay(cpts)
	for t in range(0, tri.size(), 3):
		var ia := tri[t]
		var ib := tri[t + 1]
		var ic := tri[t + 2]
		if not Geometry2D.is_point_in_polygon((cpts[ia] + cpts[ib] + cpts[ic]) / 3.0, under2): continue
		var va := g.v[ub + ia]
		var vb := g.v[ub + ib]
		var vc := g.v[ub + ic]
		# facing down
		if (vb - va).cross(vc - va).y > 0.0:
			g.idx.append_array([ub + ia, ub + ic, ub + ib])
		else:
			g.idx.append_array([ub + ia, ub + ib, ub + ic])
	rk.set_meta("geo", g)
	rk.mesh = null
	st.rock_geo = g
	# what grows on it: on the face, in a band inside its rim (build() keeps only the bare stone off the plant there)
	var face_pts := []
	for kk in range(23, 29):
		var rr: PackedVector3Array = ring.call(float(kk) / K)
		for i in range(0, M, 2):
			face_pts.append(rr[i])
	st.pick = func() -> Vector3: return face_pts[int(floor(rng.next() * face_pts.size()))]
	st.pick_any = st.pick
	st.nrm = func(_w: Vector3) -> Vector3: return Vector3.UP
	st.hollows = []
	# the face's middle, and the ellipse that fits inside its outline (the plant is laid within it)
	var c := Vector2.ZERO
	for p in out:
		c += p
	c /= M
	var ex := a
	var ez := bz
	for p in out:
		var d := p - c
		var dn := Vector2(d.x / a, d.y / bz)
		var r := dn.length()
		if r < 1e-4: continue
		if absf(dn.x) / r > 0.82: ex = minf(ex, absf(d.x))
		if absf(dn.y) / r > 0.82: ez = minf(ez, absf(d.y))
	# the outline's radius round the middle, by angle (it is star-shaped from there): how far in a point lies
	var rtab := PackedFloat32Array()
	rtab.resize(360)
	rtab.fill(0.0)
	for i in M:
		var d := out[i] - c
		var bi := int(fposmod(atan2(d.y, d.x), TAU) / TAU * 360.0) % 360
		rtab[bi] = maxf(rtab[bi], d.length())
	for _pass in 3:
		for i in 360:
			if rtab[i] <= 0.0: rtab[i] = maxf(rtab[(i + 359) % 360], rtab[(i + 1) % 360])
	return {y0 = yt, cx = c.x, cz = c.y, ex = ex * 0.97, ez = ez * 0.97, outline = out, rtab = rtab, face_pts = face_pts}

## a picture's sheet against the slab's outline: COLOR.a 1 well inside the face, 0 at its broken edge and past it
static func _clip(g: Geo, t1: Transform3D, sp: Dictionary) -> void:
	var rt: PackedFloat32Array = sp.rtab
	var cx: float = sp.cx
	var cz: float = sp.cz
	for i in g.v.size():
		var p := t1 * g.v[i]
		var d := Vector2(p.x - cx, p.z - cz)
		var bi := int(fposmod(atan2(d.y, d.x), TAU) / TAU * 360.0) % 360
		var c := g.col[i]
		c.a = clampf((rt[bi] * 0.975 - d.length()) / 0.06, 0.0, 1.0)
		g.col[i] = c

## the rock mirrored left to right (its triangles turned back the right way out), moved dz along
static func _mirror(g: Geo, dz: float) -> Geo:
	var m := Geo.new()
	m.v = g.v.duplicate()
	for i in m.v.size():
		m.v[i] = Vector3(-m.v[i].x, m.v[i].y, m.v[i].z + dz)
	m.col = g.col.duplicate()
	m.rp = g.rp.duplicate()
	for i in m.rp.size():
		m.rp[i] = Vector3(-m.rp[i].x, m.rp[i].y + dz, m.rp[i].z)
	m.own_n = g.own_n.duplicate()
	m.idx = g.idx.duplicate()
	for t in range(0, m.idx.size(), 3):
		var s := m.idx[t + 1]
		m.idx[t + 1] = m.idx[t + 2]
		m.idx[t + 2] = s
	return m

## the camera looks nearly level: hold the split face up to the viewer, with everything that grew on the rock
static func lean(b: RefCounted, gene: Dictionary) -> void:
	var root: Node3D = b.root
	root.set_meta("face", true)
	# (16.12) a print is a picture: it faces the viewer and only rocks a little, or it is seen edge-on half the time
	root.set_meta("face_at", 0.0)
	root.set_meta("sway", 0.38)
	var pv := Node3D.new()
	var kids := root.get_children()
	root.add_child(pv)
	pv.basis = Basis(Vector3.RIGHT, LEAN)
	for k: Node in kids:
		k.reparent(pv, false)
	var grown: Dictionary = b.grown
	for id: String in grown:
		for m: Array in grown[id]:
			m[0] = pv.basis * (m[0] as Vector3)
			m[1] = pv.basis * (m[1] as Vector3)

## a stem along a polyline: width w0 at its start to w1 at its end
static func _stem(g: Geo, pts: Array, w0: float, w1: float, u0: float, u1: float) -> void:
	var b0 := g.v.size()
	var n := pts.size()
	for i in n:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var c: Vector3 = pts[mini(i + 1, n - 1)]
		var d := Vector2(c.x - a.x, c.z - a.z).normalized()
		var p := Vector2(-d.y, d.x)
		var t := float(i) / (n - 1)
		var hw := lerpf(w0, w1, t) * 0.5
		var q: Vector3 = pts[i]
		for s in [-1.0, 1.0]:
			g.v.append(Vector3(q.x + p.x * hw * float(s), q.y + 0.001, q.z + p.y * hw * float(s)))
			g.rp.append(Vector3(t, float(s), lerpf(u0, u1, t)))
			g.col.append(Color(1, 0, 0, 1))
	for i in n - 1:
		var a := b0 + i * 2
		g.idx.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])

static func _rot(d: Vector2, a: float) -> Vector2:
	return Vector2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a))

static func _fan(g: Geo, at: Vector3, d: Vector2, R: float, th: float, notch: bool, rnd: float) -> void:
	var na := 36
	var nr := 8
	var b0 := g.v.size()
	for i in nr + 1:
		var t := float(i) / nr
		for j in na + 1:
			var s := float(j) / na * 2.0 - 1.0
			var a := s * th
			var r := R * t * (1.0 - (0.4 * exp(-pow(s / 0.09, 2.0)) if notch else 0.0)) * (1.0 + 0.025 * sin(s * 23.0 + rnd * 9.0) * t)
			var q := Vector2(at.x, at.z) + _rot(d, a) * r
			g.v.append(Vector3(q.x, at.y + 0.001, q.y))
			g.rp.append(Vector3(t, s, 0.2 + t * 0.8))
			g.col.append(Color(0, rnd, 0.5, 1))
	for i in nr:
		for j in na:
			var p0 := b0 + i * (na + 1) + j
			var p1 := p0 + na + 1
			g.idx.append_array([p0, p1, p0 + 1, p0 + 1, p1, p1 + 1])

static func _inside(p: Vector3, rx: float, rz: float, k := 0.84) -> bool:
	return pow(p.x / (rx * k), 2) + pow(p.z / (rz * k), 2) < 1.0

## manganese dendrites: black mossy trees branching in from the slab's edge along the bedding plane, finer and finer
static func _dendrites(g: Geo, rng: Rng32, rx: float, rz: float) -> Array:
	var out := []
	var nroot := 2 + int(rng.next() * 3)
	var a0 := rng.next() * TAU
	for k in nroot:
		var a := a0 + (rng.next() - 0.5) * 1.6 + (PI if k % 2 else 0.0)
		var at := Vector3(sin(a) * rx * 0.86, 0, cos(a) * rz * 0.86)
		var d := Vector2(-sin(a), -cos(a)).rotated((rng.next() - 0.5) * 0.6)
		_dendro(g, rng, at, d, (0.2 + rng.next() * 0.14) * minf(rx, rz), 0.02, 0, rx, rz)
		out.append(at + Vector3(d.x, 0, d.y) * 0.12)
	return out

static func _dendro(g: Geo, rng: Rng32, at: Vector3, d: Vector2, l: float, w: float, depth: int, rx: float, rz: float) -> void:
	var pts := [at]
	var p := at
	var dd := d
	for i in 6:
		dd = dd.rotated((rng.next() - 0.5) * 0.7)
		p += Vector3(dd.x, 0, dd.y) * l / 6.0
		pts.append(p)
	_stem(g, pts, w, w * 0.6, 0.0, 1.0)
	# a little blot where twigs crowd
	if depth >= 3:
		_fan(g, p, dd, w * (2.5 + rng.next() * 2.0), PI, false, rng.next())
	# (16.12: four branches at five levels made up to 800 thousand points — a build of 6 s, the inventory's cards
	# waiting on it. Capped: no deeper than 4, and the whole tree no bigger than ~30 thousand points)
	if depth >= 4 or not _inside(p, rx, rz, 0.95) or g.v.size() > 30000: return
	var nk := 3 + int(rng.next() * 2)
	for k in nk:
		var t := 0.25 + 0.75 * float(k + 1) / nk
		var q: Vector3 = pts[int(t * 6.0)]
		var side := 1.0 if k % 2 == 0 else -1.0
		_dendro(g, rng, q, dd.rotated(side * (0.25 + rng.next() * 0.45)), l * (0.5 + rng.next() * 0.15), w * 0.66, depth + 1, rx, rz)

## crystals grown over the leaf: a crowd of little cubes (pyrite) or points (quartz, amethyst, calcite) on the film,
## catching the light one by one. In the leaf's frame (scaled k): sizes divided by k.
static func _crystals(mi: MeshInstance3D, leaf: Node3D, kind: String, k: float, rng: Rng32, scan: Dictionary = {}) -> Array:
	var cd: Dictionary = CRYS[kind]
	var pts := RockKit.surf_pts(mi, 700, rng, Callable(), leaf)
	# a plant from a scan is one sheet: only where its picture says the plant is
	if scan.size():
		var grid := String(print_meta(String(scan.name)).get("grid", ""))
		if grid.length() == 1024:
			pts = pts.filter(func(pn: Array) -> bool: return _cover_at(scan, grid, pn[0] as Vector3) >= 0.66)
			# (sparser: crystals on a scanned plant should dress it, not bury it)
			pts = pts.slice(0, maxi(1, pts.size() * 2 / 5))
	if pts.is_empty():
		return []
	var col := Color.hex(int(cd.col) << 8 | 0xff)
	var m := SpecMat.make({col = col, metal = float(cd.metal), rough = float(cd.rough), flat = true, holo = 0.0 if float(cd.metal) > 0.5 else 0.35, seed = 5.0})
	var cube: bool = cd.shape == "cube"
	var geo: Geo = Geo.box(1, 1, 1) if cube else Geo.octa(1).scale(0.55, 1.5, 0.55)
	var place := func(i: int) -> Array:
		var p: Vector3 = pts[i][0]
		var s := (0.004 + pow(rng.next(), 2.2) * 0.014) / k
		var c := col * (0.8 + rng.next() * 0.45)
		c.a = 1.0
		var bs := Basis.from_euler(Vector3(rng.next() * 6.3, rng.next() * 6.3, rng.next() * 6.3))
		if not cube:
			bs = Basis(Vector3.UP, rng.next() * 6.3) * Basis(Vector3.RIGHT, (rng.next() - 0.5) * 1.6)
		return [Transform3D(bs * Basis.from_scale(Vector3.ONE * s), p + Vector3(0, s * 0.3, 0)), c]
	U.inst(geo, m, pts.size(), place, leaf)
	var out := []
	for i in mini(3, pts.size()):
		out.append(pts[i * pts.size() / 3][0])
	return out

## the rock's top as a grid of heights (root space): the highest surface over each cell, then widened a cell (so a
## film laid on it rides over the little bumps rather than sinking into them) and a smoothed copy (for normals and
## for the bark's trunk, which follows the rock's lie, not its grain)
static func _hfield(g: Geo, n := 140) -> Dictionary:
	var bb := g.aabb()
	var cs := maxf(bb.size.x, bb.size.z) / float(n - 1)
	var nx := int(bb.size.x / cs) + 3
	var nz := int(bb.size.z / cs) + 3
	var x0 := bb.position.x - cs
	var z0 := bb.position.z - cs
	var hd := PackedFloat32Array()
	hd.resize(nx * nz)
	hd.fill(-1e9)
	var tops := 0.0
	var ntop := 0
	for t in range(0, g.idx.size(), 3):
		var a := g.v[g.idx[t]]
		var b := g.v[g.idx[t + 1]]
		var c := g.v[g.idx[t + 2]]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(den) < 1e-12: continue
		var i0 := int((minf(a.x, minf(b.x, c.x)) - x0) / cs)
		var i1 := int((maxf(a.x, maxf(b.x, c.x)) - x0) / cs) + 1
		var j0 := int((minf(a.z, minf(b.z, c.z)) - z0) / cs)
		var j1 := int((maxf(a.z, maxf(b.z, c.z)) - z0) / cs) + 1
		for j in range(maxi(j0, 0), mini(j1, nz - 1) + 1):
			var pz := z0 + j * cs
			for i in range(maxi(i0, 0), mini(i1, nx - 1) + 1):
				var px := x0 + i * cs
				var l1 := ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / den
				var l2 := ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / den
				var l3 := 1.0 - l1 - l2
				if l1 < -0.001 or l2 < -0.001 or l3 < -0.001: continue
				var y := l1 * a.y + l2 * b.y + l3 * c.y
				var k := j * nx + i
				if y > hd[k]: hd[k] = y
	for k in hd.size():
		if hd[k] > -1e8:
			tops += hd[k]
			ntop += 1
	var fall := tops / maxf(1.0, ntop)
	# widen: the max over each cell's neighbours (rows, then columns)
	var w1 := hd.duplicate()
	for j in nz:
		for i in nx:
			var m := hd[j * nx + i]
			if i > 0: m = maxf(m, hd[j * nx + i - 1])
			if i < nx - 1: m = maxf(m, hd[j * nx + i + 1])
			w1[j * nx + i] = m
	var hw := w1.duplicate()
	for j in nz:
		for i in nx:
			var m := w1[j * nx + i]
			if j > 0: m = maxf(m, w1[(j - 1) * nx + i])
			if j < nz - 1: m = maxf(m, w1[(j + 1) * nx + i])
			hw[j * nx + i] = m
	# smooth: a box blur over valid cells, 4 cells each way (rows, then columns)
	var r := 4
	var s1 := PackedFloat32Array()
	s1.resize(nx * nz)
	for j in nz:
		for i in nx:
			var sum := 0.0
			var cnt := 0
			for q in range(maxi(0, i - r), mini(nx - 1, i + r) + 1):
				var v := hw[j * nx + q]
				if v > -1e8:
					sum += v
					cnt += 1
			s1[j * nx + i] = sum / cnt if cnt else -1e9
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			var sum := 0.0
			var cnt := 0
			for q in range(maxi(0, j - r), mini(nz - 1, j + r) + 1):
				var v := s1[q * nx + i]
				if v > -1e8:
					sum += v
					cnt += 1
			hs[j * nx + i] = sum / cnt if cnt else -1e9
	return {x0 = x0, z0 = z0, cs = cs, nx = nx, nz = nz, hd = hw, hs = hs, fall = fall}

## a height off the grid at (x, z): bilinear over the valid corners
static func _hat(H: Dictionary, x: float, z: float, smooth := false) -> float:
	var arr: PackedFloat32Array = H.hs if smooth else H.hd
	var nx: int = H.nx
	var nz: int = H.nz
	var fx := clampf((x - float(H.x0)) / float(H.cs), 0.0, nx - 1.001)
	var fz := clampf((z - float(H.z0)) / float(H.cs), 0.0, nz - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	# (the four corners in turn, written out: a list of lists here was twenty small arrays made per point of the film,
	# and a frond of half a million points took ten seconds to lay down)
	var k := j * nx + i
	var sum := 0.0
	var wsum := 0.0
	var v := arr[k]
	var w := (1.0 - tx) * (1.0 - tz)
	if v > -1e8:
		sum += v * w
		wsum += w
	v = arr[k + 1]
	w = tx * (1.0 - tz)
	if v > -1e8:
		sum += v * w
		wsum += w
	v = arr[k + nx]
	w = (1.0 - tx) * tz
	if v > -1e8:
		sum += v * w
		wsum += w
	v = arr[k + nx + 1]
	w = tx * tz
	if v > -1e8:
		sum += v * w
		wsum += w
	return sum / wsum if wsum > 0.0001 else float(H.fall)

static func _hnorm(H: Dictionary, x: float, z: float) -> Vector3:
	var e: float = H.cs * 1.5
	var dx := _hat(H, x + e, z, true) - _hat(H, x - e, z, true)
	var dz := _hat(H, x, z + e, true) - _hat(H, x, z - e, true)
	return Vector3(-dx, 2.0 * e, -dz).normalized()

## lay a film (built flat in the leaf's frame xf) over the rock: every point set down on the rock's top just above
## it, its normal the rock's there. The counterpart lies on the mirrored rock moved dz: its heights are the first's
## read through the mirror. The bark's trunk (its own round normals) is lifted whole onto the rock's lie.
static func _drape(g: Geo, xf: Transform3D, H: Dictionary, mir: bool, dz: float, eps: float) -> void:
	var inv := xf.affine_inverse()
	if g.own_n.size() != g.v.size():
		g.own_n.resize(g.v.size())
		g.own_n.fill(Vector3.UP)
	g.bary.resize(g.v.size())
	for i in g.v.size():
		var w := xf * g.v[i]
		var qx := -w.x if mir else w.x
		var qz := w.z - dz if mir else w.z
		var nr := _hnorm(H, qx, qz)
		if mir: nr.x = -nr.x
		if g.own_n[i] != Vector3.UP:
			# the trunk: follows the rock's lie as a whole, keeps its own round normal
			w.y += _hat(H, qx, qz, true)
			g.v[i] = inv * w
			g.bary[i] = w
			continue
		w.y += _hat(H, qx, qz) + eps
		g.v[i] = inv * w
		g.bary[i] = w
		g.own_n[i] = (inv.basis * nr).normalized()
	g._mesh = null

## the callouts' points set down on the rock the same way
static func _drape_pts(pts: Array, xf: Transform3D, H: Dictionary, mir: bool, dz: float) -> void:
	var inv := xf.affine_inverse()
	for i in pts.size():
		var w := xf * (pts[i] as Vector3)
		w.y = _hat(H, -w.x if mir else w.x, w.z - dz if mir else w.z) + 0.006
		pts[i] = inv * w
