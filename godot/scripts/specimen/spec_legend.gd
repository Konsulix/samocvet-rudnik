class_name SpecLegend
extends RefCounted
## Legendary effects: every legendary find carries one, and all of them move, like a golden card.
## Some live in the shaders (lava veins, ultraviolet flashes, chameleon colour, a starry sky, opal fire,
## kintsugi gold); the rest are nodes built here (a beating heart of light, orbiting shards, frozen
## lightning, dripping lava). Turning parts are listed in the root's "anim" meta, which SpecView spins.

const FX := ["lava", "heart", "fluor", "levitate", "chameleon", "lightning", "starry", "opal", "kintsugi"]
const FX_N := {lava = "lava", heart = "star heart", fluor = "fluorescence", levitate = "levitation", chameleon = "chameleon",
	lightning = "living lightning", starry = "starry sky", opal = "opal fire", kintsugi = "kintsugi", dragonfire = "dragon fire",
	jellyfish = "jellyfish", discharge = "living lightning", awaken = "awakened", moon = "moon pearl", hunter = "the hunter", glow = "deep-sea glow", spring = "spring", borealis = "northern lights", frost = "frost bloom",
	yaga = "Yaga's fire", candle = "burning candle", watching = "watching eyes", deathless = "deathless", flutter = "butterfly cloud",
	fireflies = "firefly swarm", blossom = "blossoming horns", starhorn = "starlit horns", thunder = "living lightning",
	foxfire = "kitsune fire", wolfmoon = "wolf's moon", breath = "beast's breath", phoenix = "phoenix feathers",
	raveneye = "raven's eye", lavaborn = "lava awakening", amberdrop = "amber drop", roar = "the lion's roar", den = "the cave bear's den", lurker = "the lurker", ghost = "the beast's ghost",
	bloom = "crystal bloom"}
## (23.11) one living lightning: frozen in a crystal (lightning), running down a fulgurite (discharge), crackling
## between a beast's horns (thunder) — one effect to the player, its look the body's own. Counted as one in the
## living stones' collection (Awards: Once in a Blue Moon); the horns stay a beast's legend among theirs
const SAME := {discharge = "lightning", thunder = "lightning", starhorn = "starry", raveneye = "watching", hunter = "awaken", glow = "awaken", moon = "awaken"}
## (10.12) pairs of legends: two effects that tell one story together, a legend of their own with its own name.
## [the leading one, the second]: the leading one's code (its card, its price class) is the find's `fx`, the second its
## `fx2`; each pair ties its halves together in their cards (CardStarry hit by the storm, the heart's beat running along
## the gold seams, the seams in lava, the frost lit by the aurora, butterflies on the flowers). Living lightning on a
## horned skull is its thunder between the horns
const PAIRS := {storm = ["lightning", "starry"], kinheart = ["kintsugi", "heart"], kinlava = ["kintsugi", "lava"],
	polar = ["borealis", "frost"], springtide = ["blossom", "flutter"],
	# (11.12) fire and ice: lava drops on a frosted card hiss, thaw the frost round them, set into black glass
	fireice = ["frost", "lava"],
	# (11.12) a light snack: the chameleon hunts the swarm's fireflies, one glowing on inside it
	snack = ["chameleon", "fireflies"],
	# (11.12) the witch's fire: Yaga's skull with a candle on its crown — the candles burn her fire, her gaze lights them
	witch = ["yaga", "candle"],
	# (11.12) a summer night: butterflies by day, fireflies by night, on one find
	summer = ["flutter", "fireflies"],
	# (11.12) a broken sky (once "golden vein"): the kintsugi's gold seams carry the lightning — it runs along them, they crackle
	kinbolt = ["kintsugi", "lightning"],
	# (11.12) a magnetic storm: the lightning leaps between the shards flying round the card
	magnet = ["levitate", "lightning"],
	# (11.12) the deep: jellies swimming through the starry night, the stars round them waking as plankton
	deep = ["starry", "jellyfish"],
	# (11.12) the heart of the volcano: the star heart beats in a lava stone — each beat throbs through its veins of
	# lava, the card's brass heats with it, and now and then a beat pumps out a drop
	lavaheart = ["heart", "lava"],
	# (15.12) a swamp night: fireflies over the lurker's duckweed, their lights in the water; it swims to a light and
	# now and then its lunge takes a firefly instead of a word — the light dies under the water
	swamp = ["lurker", "fireflies"],
	# (15.12) a Cambrian night: jellies drift over the trilobites' silt, the plankton waking under them, a trilobite they
	# pass over rolling up as under the hunter's shadow
	cambrian = ["awaken", "jellyfish"]}
const PAIR_N := {storm = "starry storm", kinheart = "mended heart", kinlava = "seams of fire", polar = "polar night",
	springtide = "springtide", fireice = "fire and ice", snack = "a light snack", witch = "witch's fire", summer = "summer night", kinbolt = "broken sky", magnet = "magnetic storm", deep = "the deep", lavaheart = "heart of the volcano", swamp = "swamp night", cambrian = "Cambrian night"}
## how often a legend that could be a pair is one
const PAIR_P := 0.12

## the pairs a body can carry, by its pool of legends: {pair: [fx, fx2]}
static func pairs_for(fpool: Array) -> Dictionary:
	var out := {}
	for p: String in PAIRS:
		var a := String(PAIRS[p][0])
		var b := String(PAIRS[p][1])
		if a == "lightning" and "thunder" in fpool: a = "thunder"
		# (butterflies settle on any skull: the deer's spring wants only its blossom)
		if (a in fpool) and (b in fpool or (p == "springtide")): out[p] = [a, b]
	return out

## a find's legend as the player knows it: its pair, or its one effect
static func id_of(gene: Dictionary) -> String:
	var p := String(gene.get("pair", ""))
	return p if p != "" else String(gene.get("fx", ""))

static func name_of(gene: Dictionary) -> String:
	var p := String(gene.get("pair", ""))
	if p != "": return String(PAIR_N.get(p, p))
	var f := String(gene.get("fx", ""))
	return String(FX_N.get(f, f))

## the effects a find carries: its own, and a pair's second
static func both(gene: Dictionary) -> Array:
	var out := []
	if String(gene.get("fx", "")) != "": out.append(String(gene.fx))
	if String(gene.get("fx2", "")) != "": out.append(String(gene.fx2))
	return out

## (11.12) the rock's molten veins (spec.gdshaderinc lava_k): 1, or 2 — throbbing with the heart's beat (lavaheart)
static func lava_k(gene: Dictionary) -> float:
	if not has(gene, "lava"): return 0.0
	return 2.0 if String(gene.get("pair", "")) == "lavaheart" else 1.0

static func has(gene: Dictionary, fx: String) -> bool:
	return String(gene.get("fx", "")) == fx or String(gene.get("fx2", "")) == fx

## the glass's legend parameters of both halves
static func gene_params(gene: Dictionary) -> Dictionary:
	var d := {}
	for f: String in both(gene): d.merge(shader_params(f, float(gene.get("fx_v", 0.0))), true)
	var km := kin_mode(gene)
	if km > 0.0: d.kin_mode = km
	return d

## a kintsugi's seams (spec.gdshaderinc kin_mode, CardKintsugi): 0 gold; 1 the mended heart's, its beat running in
## them; 2 seams of fire, lava
static func kin_mode(gene: Dictionary) -> float:
	match String(gene.get("pair", "")):
		"kinheart": return 1.0
		"kinbolt": return 3.0
		"kinlava": return 2.0
	return 0.0

## the living effects, each once (the variants of one folded into it)
static func kinds() -> Array:
	return FX_N.keys().filter(func(k: String) -> bool: return not SAME.has(k))
## a living effect as the player counts it
static func one(fx: String) -> String:
	return String(SAME.get(fx, fx))

const FLUOR := [Color(0.35, 1.6, 0.25), Color(1.1, 0.3, 1.8), Color(0.3, 0.9, 2.0), Color(1.8, 0.9, 0.15)]
const CHAM := [Color(0.55, 0.04, 0.12), Color(0.1, 0.5, 0.15), Color(0.6, 0.35, 0.02), Color(0.15, 0.1, 0.6)]

const GLOW := "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform vec3 col = vec3(1.0);\nuniform float pulse = 0.0;\nuniform float speed = 3.0;\nvoid fragment() {\n\tfloat p = 1.0 - pulse + pulse * pow(0.5 + 0.5 * sin(TIME * speed + COLOR.r * 6.0), 3.0);\n\tALBEDO = col * p;\n}\n"

## the star heart: a soft additive ball whose edge fades out (a core, or a halo round it), beating
const HEART := "shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 col = vec3(1.0);
uniform float soft = 2.0;
uniform float swell = 0.5;
global uniform float heart_beat;
void fragment() {
	float f = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), soft);
	vec3 lit_c = col * f * (1.0 - swell + swell * heart_beat);
	// (26.11: a black ring round it on the inventory's see-through thumbnails) the light's strength in ALPHA: added
	// with an alpha of 1 the glow made its square opaque; the colour added comes out the same
	float lit_a = clamp(max(lit_c.r, max(lit_c.g, lit_c.b)), 0.0, 1.0);
	ALBEDO = lit_c / max(lit_a, 0.0001);
	ALPHA = lit_a;

}
"
static var _heart_shader: Shader

static func heart_mat(c: Color, soft: float, swell: float) -> ShaderMaterial:
	if not _heart_shader:
		_heart_shader = ShaderFiles.get_shader("legend_heart", HEART)
	var m := ShaderMaterial.new()
	m.shader = _heart_shader
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("soft", soft)
	m.set_shader_parameter("swell", swell)
	m.render_priority = 100
	return m

## the heart's colour: the opposite hue to the crystal, fully saturated, so it never melts into the stone;
## a colourless crystal gets a deep crimson. Linear, HDR-bright but short of white.
static func heart_color(col: Color) -> Color:
	var c := col.linear_to_srgb()
	var hc := Color.from_hsv(fposmod(c.h + 0.5, 1.0), 0.92, 1.0) if c.s > 0.2 else Color.from_hsv(0.985, 0.9, 1.0)
	return hc.srgb_to_linear()

static var _glow_shader: Shader
static var _over_shader: Shader
const OVER := "shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_test_disabled, depth_draw_never;
uniform vec3 col = vec3(1.0);
uniform float speed = 7.0;
void fragment() {
	float run = pow(0.5 + 0.5 * sin(TIME * speed - COLOR.r * 14.0), 6.0);
	float flick = 0.6 + 0.4 * step(0.35, fract(sin(floor(TIME * 9.0) * 12.9898) * 43758.5));
	vec3 lit_c = col * (0.35 + 1.6 * run) * flick;
	// (26.11: a black ring round it on the inventory's see-through thumbnails) the light's strength in ALPHA: added
	// with an alpha of 1 the glow made its square opaque; the colour added comes out the same
	float lit_a = clamp(max(lit_c.r, max(lit_c.g, lit_c.b)), 0.0, 1.0);
	ALBEDO = lit_c / max(lit_a, 0.0001);
	ALPHA = lit_a;

}
"

## glowing light drawn over the glass (not seen through it), so it keeps its brightness and blooms
static func over_mat(c: Color, speed := 7.0) -> ShaderMaterial:
	if not _over_shader:
		_over_shader = ShaderFiles.get_shader("legend_over", OVER)
	var m := ShaderMaterial.new()
	m.shader = _over_shader
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("speed", speed)
	m.render_priority = 100
	return m

static func shader_params(fx: String, rng_v: float) -> Dictionary:
	match fx:
		"fluor": return {fluor = 1.0, fluor_col = FLUOR[int(rng_v * FLUOR.size())]}
		"chameleon": return {cham = 1.0, cham_col = CHAM[int(rng_v * CHAM.size())]}
		"starry": return {star = 1.0}
		# (26.11: on a pale glass the fire stayed pastel — a black opal's dark body under it, no milk, no parts gone cloudy,
		# hardly a rainbow film over it)
		"opal": return {opal = 1.0, dark_body = 0.93, frost = 0.03, parts = 0.0, holo = 0.0, ir = 0.08}
		"kintsugi": return {kin = 1.0}
	return {}

## an unlit glowing material; pulse > 0 makes it throb (phase from the vertex/instance colour's red)
static func glow_mat(c: Color, pulse := 0.0, speed := 3.0) -> ShaderMaterial:
	if not _glow_shader:
		_glow_shader = ShaderFiles.get_shader("legend_glow", GLOW)
	var m := ShaderMaterial.new()
	m.shader = _glow_shader
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("pulse", pulse)
	m.set_shader_parameter("speed", speed)
	return m

static func _anim(root: Node3D, n: Node3D, ax: String, v: float) -> void:
	var a: Array = root.get_meta("anim", [])
	a.append([n, ax, v])
	root.set_meta("anim", a)

## what the heart is sized by: the crystal's width — but a thin plate (selenite's slabs, a blade) has next to none
## one way, and its heart was a speck nobody saw (7.12): never less than three tenths of the crystal's diagonal
static func heart_span(bb: AABB) -> float:
	return maxf(minf(bb.size.x, bb.size.z), bb.size.length() * 0.3)

## a heart of light inside the main crystal: a throbbing core, a real light, sparks circling it
static func heart(root: Node3D, main: Node3D, rng: Rng32, col: Color) -> void:
	if not main: return
	var bb: AABB = (main.get_meta("geo") as Geo).aabb()
	var c := bb.get_center() + Vector3(0, bb.size.y * 0.05, 0)
	var r := heart_span(bb) * 0.22
	var hc := heart_color(col)
	# a hot core, a wide halo round it; both additive with soft edges, both beating with the light
	SpecUtil.mesh(Geo.sphere(r, 24, 16), heart_mat(hc * 3.0, 1.2, 0.45), main, c)
	SpecUtil.mesh(Geo.sphere(r * 3.2, 24, 16), heart_mat(hc * 0.8, 2.6, 0.7), main, c)
	var light := OmniLight3D.new()
	light.light_color = hc.linear_to_srgb()
	light.light_energy = 2.0
	light.omni_range = bb.size.length() * 1.5
	light.position = c
	main.add_child(light)
	root.set_meta("heart_light", light)
	var orbit := Node3D.new()
	orbit.position = c
	main.add_child(orbit)
	for k in 14:
		var a := k / 14.0 * TAU
		var rr := r * (2.6 + rng.next() * 1.4)
		var p := Vector3(cos(a) * rr, (rng.next() - 0.5) * r * 3.0, sin(a) * rr)
		SpecUtil.mesh(Geo.sphere(r * (0.08 + rng.next() * 0.08), 6, 4), glow_mat(hc * 2.0, 0.7, 5.0 + rng.next() * 4.0), orbit, p)
	_anim(root, orbit, "y", 1.3)

## shards of the crystal drifting round it on slow orbits
static func levitate(root: Node3D, _mat: Material, rng: Rng32, habit: String, zcfg: Dictionary) -> void:
	# shards of clean glass: no rock clings to them
	var mat := SpecMat.make({col = Color(1, 1, 1), flat = true, glass = true, frost = 0.15, holo = 0.6, seed = rng.next() * 40.0, prio = 2})
	var bb := SpecUtil.box_of(root)
	var c := bb.get_center()
	var R := maxf(bb.size.x, bb.size.z) * 0.55 + 0.15
	# both rings on one tilt, turning together (23.11: two rings turning opposite ways at different tilts ran their
	# shards through each other); the outer one higher, its shards between the inner one's
	var tilt := Vector3.ZERO
	var spin := 0.0
	for ring in 2:
		var orbit := Node3D.new()
		orbit.position = c
		var rot := Vector3((rng.next() - 0.5) * 0.6, 0, (rng.next() - 0.5) * 0.6)
		if ring == 0: tilt = rot
		orbit.rotation = tilt
		root.add_child(orbit)
		var n := 3 + int(rng.next() * 3)
		for k in n:
			var cfg := {h = 0.3 + rng.next() * 0.3, tip = null, detail = 1}
			cfg.merge(zcfg)
			var g := RockKit.crystal(habit, rng, cfg)
			var a := float(k) / n * TAU + rng.next() * 0.4 + ring * PI / n
			var rr := R * (0.85 + ring * 0.45 + rng.next() * 0.1)
			var p := Vector3(cos(a) * rr, (rng.next() - 0.5) * bb.size.y * 0.15 + (0.2 if ring == 1 else -0.12) * bb.size.y, sin(a) * rr)
			var s := 0.35 + rng.next() * 0.3
			var sm := SpecUtil.mesh(g, mat, orbit, p, SpecUtil.eul(rng.next() * 6, rng.next() * 6, rng.next() * 6) * Basis.from_scale(Vector3.ONE * s))
			sm.set_meta("lev_shard", true)    # (the card's orbit takes these shapes: CardLevitate)
		var sp := 0.35 + rng.next() * 0.25
		if ring == 0: spin = sp
		_anim(root, orbit, "y", spin)
	root.set_meta("levitate", true)

## lightning trapped inside the crystal: it strikes, flickers and strikes again along a new path
static func lightning(main: Node3D, rng: Rng32) -> void:
	if not main: return
	var bb: AABB = (main.get_meta("geo") as Geo).aabb()
	var g: Geo = main.get_meta("geo")
	var surf := PackedVector3Array()
	for i in range(0, g.v.size(), maxi(1, g.v.size() / 300)):
		if g.v[i].y > bb.position.y + bb.size.y * 0.2:
			surf.append(g.v[i])
	var bolt := SpecBolt.new()
	main.add_child(bolt)
	# a storm in the glass: the crystal turns smoky blue-violet so the lightning stands out
	if main is MeshInstance3D and (main as MeshInstance3D).material_override is ShaderMaterial:
		var gm := SpecUtil.mat_copy((main as MeshInstance3D).material_override as ShaderMaterial)
		gm.set_shader_parameter("smoke_k", 1.0)
		gm.set_shader_parameter("smoke_col", Vector3(0.06, 0.07, 0.16))
		gm.set_shader_parameter("frost_k", 0.15)
		(main as MeshInstance3D).material_override = gm
		bolt.glass = gm
	bolt.setup(bb, int(rng.next() * 100000), Color(0.55, 0.65, 3.4), surf)

## lava: the rock's own material glows (shader); here drops of lava swell and fall from its underside,
## and embers rise
static func lava(root: Node3D, rock: MeshInstance3D) -> void:
	if not rock: return
	var g: Geo = rock.get_meta("geo")
	var bb := g.aabb()
	var low := PackedVector3Array()
	for p in g.v:
		if p.y < bb.position.y + bb.size.y * 0.3 and low.size() < 400:
			low.append(p)
	var drips := CPUParticles3D.new()
	drips.amount = 14
	drips.lifetime = 2.4
	drips.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	drips.emission_points = low
	drips.direction = Vector3.DOWN
	drips.spread = 5
	drips.gravity = Vector3(0, -1.6, 0)
	drips.initial_velocity_min = 0.0
	drips.initial_velocity_max = 0.05
	drips.local_coords = true
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.2))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1, 0.5))
	drips.scale_amount_curve = curve
	drips.scale_amount_min = 0.03
	drips.scale_amount_max = 0.05
	var dm := SphereMesh.new()
	dm.radius = 0.5
	dm.height = 1.6
	dm.material = glow_mat(Color(3.5, 1.1, 0.15))
	drips.mesh = dm
	drips.set_meta("lava_drips", true)    # (the card's lava falls from these same points: CardLava)
	root.add_child(drips)
	var embers := CPUParticles3D.new()
	embers.amount = 30
	embers.lifetime = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = bb.size * 0.45
	embers.position = bb.get_center()
	embers.direction = Vector3.UP
	embers.spread = 35
	embers.gravity = Vector3(0, 0.25, 0)
	embers.initial_velocity_min = 0.1
	embers.initial_velocity_max = 0.3
	embers.scale_amount_min = 0.008
	embers.scale_amount_max = 0.018
	embers.local_coords = true
	var em := SphereMesh.new()
	em.radius = 0.5
	em.height = 1.0
	em.radial_segments = 6
	em.rings = 3
	em.material = glow_mat(Color(4.0, 1.5, 0.3))
	embers.mesh = em
	root.add_child(embers)
