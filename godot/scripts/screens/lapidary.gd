class_name Lapidary
extends CanvasLayer
## The lapidary's wheel (16.12, branch `cutting`). A clear crystal is cut into a round brilliant by hand, and the
## player sees it happen. The scene: a workshop table, a grinding lap spinning on it, the stone held above it. The
## stone starts as a rough crystal of its own habit (a quartz a hexagonal prism with its point, a fluorite a cube, a
## garnet a dodecahedron, the rest a rough chunk) and is drawn as the meeting of planes (shaders/gem_carve.gdshader):
## every facet cut is one more plane, slid into the stone — its corner ground away on screen.
## The cut goes by groups, as a cutter works: the table, the girdle round, the pavilion's mains, the crown's mains,
## the small facets below and above. Inside a group any facet in any order: a swipe turns the stone to the next facet
## still to cut and it snaps there (facing the player and down to the lap). The facet to cut shows on the stone as
## the part it will take away, ringed white. Under the scene a bar with a mark running to and fro: a tap in the zone
## grinds the facet — dead centre Perfect (a clean plane), the zone Good (a hair deep), outside it a chip (a piece
## breaks off the stone, and stays in the gem). The stone sets how hard: a hard species gives a wide zone, a soft one
## a narrow zone and a quick mark, a chipped find narrows it. On the pavilion and the crown, the facet opposite the one
## just cut is easier (Symmetry). Three Perfects in a row: Flow for two facets. Three chips and it cracks: finished as
## it is. At the end its grade (S..D) by how well it went: the gem keeps it (cq, SpecGem) and its price grows by it.
##   await Lapidary.run(stone)    — true if it was cut
## Only clear stones of the species in MOHS; the rest keep the old cutting card for now.

signal done(cut: bool)

## hardness on Mohs' scale: the clear species a lapidary would facet
const MOHS := {quartz = 7.0, smoky = 7.0, amethyst = 7.0, japan_quartz = 7.0, morion = 7.0, enhydro = 7.0,
	calcite = 3.0, dogtooth = 3.0, fluorite = 4.0, gypsum = 2.0, azurite = 3.5, garnet = 7.5, pyrope = 7.5,
	beryl = 7.5, aquamarine = 7.5, emerald = 7.5, sapphire = 9.0, ruby = 9.0, diamond = 10.0, cuprite = 3.5,
	celestine = 3.0, barite = 3.0, sphalerite = 3.5, rhodochrosite = 4.0, natrolite = 5.0, cinnabar = 2.5,
	proustite = 2.5, vivianite = 1.5, apatite = 5.0, sulphur = 2.0, aragonite = 3.5, olivine = 6.5, realgar = 1.5,
	wulfenite = 3.0, vanadinite = 3.0, crocoite = 2.5, dioptase = 5.0, tourmaline = 7.0, alexandrite = 8.5,
	whewellite = 2.5}
## the rough's shape by species
const PRISM := ["quartz", "smoky", "amethyst", "japan_quartz", "morion", "enhydro", "beryl", "aquamarine", "emerald",
	"tourmaline", "apatite", "natrolite", "vanadinite", "aragonite", "celestine", "sapphire", "ruby"]
const CUBE := ["fluorite"]
const DODECA := ["garnet", "pyrope", "rhodochrosite"]
const OCTA := ["cuprite", "diamond", "alexandrite"]

## the cut, group by group: [group name, the planes of each facet step (numbers of gem_plane)]
const GROUPS := [
	["Table", [[56]]],
	["Girdle", [[57, 58, 59, 60, 61, 62, 63, 64], [65, 66, 67, 68, 69, 70, 71, 72]]],
	["Pavilion", [[0], [1], [2], [3], [4], [5], [6], [7]]],
	["Crown", [[24, 28], [25, 29], [26, 30], [27, 31]]],
	["Lower girdles", [[8, 9, 10, 11, 12, 13, 14, 15], [16, 17, 18, 19, 20, 21, 22, 23]]],
	["Stars and upper girdles", [[32, 33, 34, 35, 36, 37, 38, 39], [40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55]]],
]
const CENTRE := Vector3(0, -0.27, 0)    # the gem's middle (the rough is laid round it)
const STONE_K := 0.33                   # the stone's size in the scene
const STONE_Y := 0.62                   # held above the lap
const PERFECT := 0.3
const CHIPS := 3
const FLOW_AT := 3
const FLOW_STEPS := 2
const SYM_K := 1.35
const GRADES := [[0.93, "S"], [0.8, "A"], [0.64, "B"], [0.46, "C"], [0.0, "D"]]
const GRADE_COL := {S = Color("#ffd36a"), A = Color("#9ff0a8"), B = Color("#9fd0ff"), C = Color("#d8c8b0"), D = Color("#c08a7a")}
## test key lapi_auto=P: taps by itself (Perfect with chance P), swipes now and then; for snapshots
static var auto := -1.0

var stone: Dictionary
var _root: Control
var _vp: SubViewport
var _cam: Camera3D
var _holder: Node3D
var _spin: Node3D
var _gem: MeshInstance3D
var _mat: ShaderMaterial
var _wheel: MeshInstance3D
var _bar: Control
var _step_l: Label
var _group_l: Label
var _say: Label
var _chips_l: Label
var _flow_l: Label
var _hint: Label

var _rough: Array[Vector4] = []
var _cuts: Array = []          # [plane Vector4, kind] cut so far (kind 1 facet, 2 chip)
var _anim := {}                 # the planes sliding in: {idx, from, to, t}
var _g := 0                     # the group being cut
var _left: Array = []           # its steps still to cut (indices into the group's list)
var _cur := 0                   # the step facing the lap
var _last_dir := Vector3.ZERO   # the facing of the last step cut (for Symmetry)
var _goal := Quaternion.IDENTITY
var _scores: Array[float] = []
var _chips := 0
var _streak := 0
var _flow := 0
var _sym := false
var _t := 0.0
var _mark := 0.0
var _zone_c := 0.5
var _zone_w := 0.2
var _speed := 1.0
var _busy := false
var _over := false
var _dip := 0.0
var _press := Vector2.ZERO
var _pressed := false
var _rng := RandomNumberGenerator.new()
var _auto_t := 0.0
var _auto_at := 0.0
var _total := 0
var _done_n := 0

static var _gem_pts: PackedVector3Array

static func can_cut(s: Dictionary) -> bool:
	if s.get("cut", "") != "" or s.get("gulp", false) or s.get("legend", false): return false
	if s.get("form", "") == "skull" or String(s.get("kind", "crystal")) in ["fossil", "nugget"]: return false
	return MOHS.has(String(s.get("sid", "")))

static func run(s: Dictionary) -> bool:
	var l := Lapidary.new()
	l.stone = s
	(Engine.get_main_loop() as SceneTree).root.add_child(l)
	var r: bool = await l.done
	return r

# ---------------------------------------------------------------- the planes

## SpecGem's round brilliant as planes (model space, the girdle's radius 1): 0-7 pavilion mains, 8-23 lower girdles,
## 24-31 bezels, 32-39 stars, 40-55 upper girdles, 56 the table, 57-72 the girdle round (16 upright planes)
static func gem_plane(i: int) -> Vector4:
	if i == 56: return Vector4(0, 1, 0, 0.32)
	if i >= 57:
		var ag := (float(i - 57) + 0.5) * TAU / 16.0
		return Vector4(cos(ag), 0, sin(ag), 1.0)
	var a: float; var k: float; var r: float; var y: float; var up: float
	if i < 8:
		a = i * 0.7854; k = 0.86; r = 0.0; y = -0.86; up = -1.0
	elif i < 24:
		a = (float(i - 8) + 0.5) * 0.3927; k = 1.11; r = 1.0; y = 0.0; up = -1.0
	elif i < 32:
		a = (i - 24) * 0.7854; k = 0.727; r = 1.0; y = 0.0; up = 1.0
	elif i < 40:
		a = (float(i - 32) + 0.5) * 0.7854; k = 0.42; r = 0.56; y = 0.32; up = 1.0
	else:
		a = (float(i - 40) + 0.5) * 0.3927; k = 1.1; r = 1.0; y = 0.0; up = 1.0
	var dir := Vector3(cos(a), 0, sin(a))
	var n := Vector3(k * dir.x, up, k * dir.z).normalized()
	return Vector4(n.x, n.y, n.z, n.dot(dir * r + Vector3(0, y, 0)))

## how far the finished gem reaches along n (a chip is a plane a little inside that)
static func gem_reach(n: Vector3) -> float:
	if _gem_pts.is_empty():
		_gem_pts = (SpecGem.mesh(1.0, 1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var m := -1e9
	for p in _gem_pts: m = maxf(m, n.dot(p))
	return m

static func _pl(n: Vector3, r: float) -> Vector4:
	n = n.normalized()
	return Vector4(n.x, n.y, n.z, n.dot(CENTRE) + r)

## the rough crystal of its species, round the gem's middle (every face at least 1.08 from it: the gem fits inside)
static func rough_of(sid: String, id: int) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = id
	if sid in PRISM:
		var tw := rng.randf() * 0.5
		for k in 6:
			var a := k * TAU / 6.0 + tw
			var d := Vector3(cos(a), 0, sin(a))
			var r := rng.randf_range(1.1, 1.2)
			out.append(_pl(d, r))
			# the point: six faces leaning in, from the prism's top edge
			var cn := Vector3(d.x, 0.9, d.z).normalized()
			out.append(Vector4(cn.x, cn.y, cn.z, cn.dot(CENTRE + d * r + Vector3(0, 0.5, 0))))
		out.append(_pl(Vector3(rng.randf_range(-0.2, 0.2), -1, rng.randf_range(-0.2, 0.2)), 0.85))   # where it broke off the rock
	elif sid in CUBE:
		var tw := rng.randf() * 0.6
		for k in 4:
			var a := k * TAU / 4.0 + tw
			out.append(_pl(Vector3(cos(a), 0, sin(a)), 1.12))
		out.append(_pl(Vector3(0.1, 1, 0.05), 0.95))
		out.append(_pl(Vector3(-0.05, -1, 0.1), 0.85))
	elif sid in OCTA:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					out.append(_pl(Vector3(sx, sy * 1.1, sz), rng.randf_range(1.12, 1.25)))
	else:
		# a dodecahedron (garnet's), and for the rest the same knocked about: a rough chunk
		var rough := not (sid in DODECA)
		for a in [Vector3(1, 1, 0), Vector3(1, -1, 0), Vector3(-1, 1, 0), Vector3(-1, -1, 0), Vector3(1, 0, 1), Vector3(1, 0, -1),
				Vector3(-1, 0, 1), Vector3(-1, 0, -1), Vector3(0, 1, 1), Vector3(0, 1, -1), Vector3(0, -1, 1), Vector3(0, -1, -1)]:
			var n: Vector3 = a
			if rough: n += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.35
			out.append(_pl(n, rng.randf_range(1.1, 1.4) if rough else 1.12))
	return out

func _step_planes(g: int, s: int) -> Array:
	var out := []
	for i in (GROUPS[g][1][s] as Array): out.append(gem_plane(int(i)))
	return out

## which way a step's facets face (model space): the stone turns it to the lap
func _facing(g: int, s: int) -> Vector3:
	var f := Vector3.ZERO
	for p: Vector4 in _step_planes(g, s): f += Vector3(p.x, p.y, p.z)
	if f.length() < 0.01: f = Vector3(0, 1, 0)
	return f.normalized()

func _push_planes() -> void:
	if not _mat: return
	var pl := PackedVector4Array()
	var kd := PackedFloat32Array()
	for p in _rough:
		pl.append(p)
		kd.append(0.0)
	for c in _cuts:
		pl.append(c[0])
		kd.append(float(c[1]))
	_mat.set_shader_parameter("planes", pl)
	_mat.set_shader_parameter("kinds", kd)
	_mat.set_shader_parameter("n_planes", pl.size())
	var tg := PackedVector4Array()
	if not _over and not _busy:
		for p: Vector4 in _step_planes(_g, _cur): tg.append(p)
	_mat.set_shader_parameter("target", tg)
	_mat.set_shader_parameter("n_target", tg.size())

# ---------------------------------------------------------------- the scene

func _ready() -> void:
	layer = 30
	_rng.randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lapi_auto="): auto = float(a.split("=")[1])
	for gr in GROUPS: _total += (gr[1] as Array).size()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_input_at)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var vs := _root.get_viewport_rect().size
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.position = Vector2(0, 108)
	svc.size = Vector2(vs.x, vs.y * 0.5)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_vp)
	_build_scene()
	var title := Kit.label(Stones.name_of(stone), 22, UI.display, Kit.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 50)
	title.size = Vector2(vs.x, 30)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(title)
	var sub := Kit.label("The lapidary's wheel · Mohs %s" % _mohs_text(), 13, UI.body, Kit.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 80)
	sub.size = Vector2(vs.x, 20)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(sub)
	var y := 112.0 + vs.y * 0.5
	_group_l = _line(y - 4, 15, Kit.AMBER)
	_step_l = _line(y + 18, 13, Kit.DIM)
	_bar = Control.new()
	_bar.position = Vector2(30, y + 44)
	_bar.size = Vector2(vs.x - 60, 44)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_root.add_child(_bar)
	_say = _line(y + 96, 26, Kit.CREAM)
	_say.add_theme_font_override("font", UI.display)
	_chips_l = _line(y + 134, 14, Kit.DIM)
	_flow_l = _line(y + 156, 14, Color("#ffd36a"))
	_hint = _line(vs.y - 58, 13, Kit.DIM)
	_rough = rough_of(String(stone.sid), int(stone.get("id", 1)))
	_start_group(0)
	_spin.quaternion = _goal

func _line(y: float, sz: int, col: Color) -> Label:
	var l := Kit.label("", sz, UI.body, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(_root.get_viewport_rect().size.x, sz + 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l

func _mohs_text() -> String:
	var m: float = MOHS.get(String(stone.sid), 6.0)
	return str(int(m)) if is_equal_approx(m, floorf(m)) else str(m)

func _std(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m

func _build_scene() -> void:
	var w := Node3D.new()
	_vp.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.027, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.3, 0.28)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	_cam.position = Vector3(0.15, 1.7, 3.0)
	w.add_child(_cam)
	_cam.look_at_from_position(_cam.position, Vector3(-0.15, 0.5, 0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.8, 2.6, 1.2)
	lamp.light_color = Color(1.0, 0.86, 0.66)
	lamp.light_energy = 2.4
	lamp.omni_range = 7.0
	lamp.shadow_enabled = true
	w.add_child(lamp)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-1.0, 0.5, 0)
	key.light_energy = 0.35
	w.add_child(key)
	# the table
	var table := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(12, 12)
	table.mesh = tm
	table.position.y = -0.09
	table.material_override = _std(Color(0.16, 0.11, 0.075), 0.0, 0.85)
	w.add_child(table)
	# the lap: a steel disc spinning, the machine's rim round it, its hub
	_wheel = MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 1.75
	wm.bottom_radius = 1.75
	wm.height = 0.08
	wm.radial_segments = 96
	_wheel.mesh = wm
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/lap_wheel.gdshader")
	_wheel.material_override = wmat
	_wheel.position = Vector3(-1.05, -0.04, -0.9)
	w.add_child(_wheel)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 2.1
	rm.bottom_radius = 2.2
	rm.height = 0.12
	rm.radial_segments = 96
	rim.mesh = rm
	rim.material_override = _std(Color(0.2, 0.17, 0.12), 0.4, 0.5)
	rim.position = Vector3(-1.05, -0.1, -0.9)
	w.add_child(rim)
	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.16
	hm.bottom_radius = 0.2
	hm.height = 0.1
	hub.mesh = hm
	hub.material_override = _std(Color(0.45, 0.42, 0.38), 0.8, 0.35)
	_wheel.add_child(hub)
	hub.position.y = 0.06
	# the stone, held above the lap on a brass rod (the dop), the rod out of the top of the frame
	_holder = Node3D.new()
	_holder.position = Vector3(0, STONE_Y, 0)
	w.add_child(_holder)
	var dop := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.035
	dm.bottom_radius = 0.05
	dm.height = 1.8
	dop.mesh = dm
	dop.material_override = _std(Color(0.7, 0.5, 0.25), 0.9, 0.3)
	# (from the stone up and to the right, out of the frame: its lower end at the stone's middle)
	dop.rotation = Vector3(0, 0, -0.6)
	dop.position = Vector3(sin(0.6), cos(0.6), 0) * 0.9
	_holder.add_child(dop)
	_spin = Node3D.new()
	_holder.add_child(_spin)
	_gem = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.25
	sm.height = 4.5
	sm.radial_segments = 32
	sm.rings = 16
	_gem.mesh = sm
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/gem_carve.gdshader")
	var col: Color = Data.sp_color(String(stone.sid)).srgb_to_linear()
	_mat.set_shader_parameter("body", col)
	var trs: Array = stone.get("traits", [])
	if "zoned" in trs:
		_mat.set_shader_parameter("body2", SpecMat.offset_hsl(col, 0.33, 0.0, 0.05))
		_mat.set_shader_parameter("zone_k", 1.0)
	_mat.set_shader_parameter("seed", float(int(stone.get("id", 1)) % 997) * 0.37)
	_gem.material_override = _mat
	_gem.scale = Vector3.ONE * STONE_K
	# (the gem's middle, not the rough's, at the holder)
	_gem.position = -CENTRE * STONE_K
	_spin.add_child(_gem)

# ---------------------------------------------------------------- the cut

func _start_group(g: int) -> void:
	if g >= GROUPS.size():
		_finish(false)
		return
	_g = g
	_left = range((GROUPS[g][1] as Array).size())
	_cur = _nearest(_left)
	_aim()
	_next_step()

## the step still to cut whose facing is nearest the lap now
func _nearest(list: Array) -> int:
	var best := -2.0
	var out: int = list[0]
	var want := _lap_dir()
	for s: int in list:
		var d := (_spin.quaternion * _facing(_g, s)).dot(want)
		if d > best:
			best = d
			out = s
	return out

## where a facet being ground faces: toward the player and down to the lap
func _lap_dir() -> Vector3:
	var to_cam := (_cam.position - _holder.position).normalized()
	return (to_cam * 0.8 + Vector3(0, -0.6, 0)).normalized()

## turn the stone (the least turn) so this step faces the lap
func _aim() -> void:
	var f := (_spin.quaternion * _facing(_g, _cur)).normalized()
	var want := _lap_dir()
	var q := Quaternion(f, want) if f.dot(want) > -0.999 else Quaternion(Vector3.UP, PI)
	_goal = (q * _spin.quaternion).normalized()

func _next_step() -> void:
	var m: float = MOHS.get(String(stone.sid), 6.0)
	var integ := float(stone.get("integ", 100)) / 100.0
	_zone_w = clampf(0.09 + 0.026 * (m - 2.0), 0.08, 0.3) * (0.65 + 0.35 * integ)
	_speed = 0.75 + 0.03 * _done_n + (0.35 if m < 4.0 else 0.0)
	# the facet opposite the last one cut, on the pavilion or the crown: easier
	_sym = false
	if _g in [2, 3] and _last_dir != Vector3.ZERO and _facing(_g, _cur).dot(_last_dir) < 0.0 \
			and Vector2(_facing(_g, _cur).x, _facing(_g, _cur).z).normalized().dot(Vector2(_last_dir.x, _last_dir.z).normalized()) < -0.95:
		_sym = true
		_zone_w *= SYM_K
	if _flow > 0:
		_zone_w *= 1.6
		_speed *= 0.72
	_zone_w = minf(_zone_w, 0.5)
	_zone_c = _rng.randf_range(_zone_w * 0.5 + 0.06, 1.0 - _zone_w * 0.5 - 0.06)
	var r := _rng.randf()
	_auto_at = 0.1 if r < auto else (0.7 if r < auto + (1.0 - auto) * 0.8 else 1.3)
	_group_l.text = "%s · %d left" % [String(GROUPS[_g][0]), _left.size()]
	_step_l.text = "Facet %d of %d" % [_done_n + 1, _total]
	_chips_l.text = "Chips: " + "● ".repeat(_chips) + "○ ".repeat(CHIPS - _chips)
	var extra := []
	if _sym: extra.append("Symmetry: easier")
	if _flow > 0: extra.append("FLOW ×%d" % _flow)
	elif _streak > 0: extra.append("Perfect streak %d / %d" % [_streak, FLOW_AT])
	_flow_l.text = " · ".join(extra)
	_hint.text = ("Swipe to turn the stone · " if _left.size() > 1 else "") + "Tap when the mark is in the green"
	_busy = false
	_push_planes()

func _process(dt: float) -> void:
	_t += dt * _speed
	var u := fmod(_t, 2.0)
	_mark = u if u < 1.0 else 2.0 - u
	if _bar: _bar.queue_redraw()
	if _wheel: _wheel.rotation.y -= dt * 7.0
	if _spin:
		_spin.quaternion = _spin.quaternion.slerp(_goal, minf(1.0, dt * 7.0)).normalized()
		_dip = move_toward(_dip, 0.0, dt * 2.2)
		_holder.position.y = STONE_Y - 0.2 * sin(_dip * PI) + 0.012 * sin(Time.get_ticks_msec() * 0.003)
	if _mat: _mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	# the planes being ground in
	if not _anim.is_empty():
		_anim.t = minf(1.0, float(_anim.t) + dt / 0.32)
		var k: float = 1.0 - pow(1.0 - float(_anim.t), 2.0)
		var idx: Array = _anim.idx
		for j in idx.size():
			var p: Vector4 = _cuts[idx[j]][0]
			p.w = lerpf(float(_anim.from[j]), float(_anim.to[j]), k)
			_cuts[idx[j]][0] = p
		_push_planes()
		if float(_anim.t) >= 1.0: _anim = {}
	if auto >= 0.0 and not _busy and not _over:
		_auto_t += dt
		if _auto_t > 0.9 and _left.size() > 1 and _rng.randf() < 0.004:
			_swipe(1)
		var d := absf(_mark - _zone_c) / (_zone_w * 0.5)
		if _auto_t > 0.6 and absf(d - _auto_at) < 0.08: _hit()

func _input_at(e: InputEvent) -> void:
	if _over: return
	var down := false
	var up := false
	var pos := Vector2.ZERO
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = (e as InputEventMouseButton).pressed
		up = not down
		pos = (e as InputEventMouseButton).position
	elif e is InputEventScreenTouch:
		down = (e as InputEventScreenTouch).pressed
		up = not down
		pos = (e as InputEventScreenTouch).position
	if down:
		_press = pos
		_pressed = true
	elif up and _pressed:
		_pressed = false
		var dv := pos - _press
		if absf(dv.x) > 40.0 and absf(dv.x) > absf(dv.y):
			_swipe(-1 if dv.x < 0 else 1)
		elif dv.length() < 16.0:
			_hit()

## turn the stone to the next facet still to cut, round the stone's axis (by its facing's angle round it)
func _swipe(way: int) -> void:
	if _busy or _left.size() < 2: return
	var here := _azimuth(_cur)
	var best := -1
	var bd := 1e9
	for s: int in _left:
		if s == _cur: continue
		var d := wrapf((_azimuth(s) - here) * way, 0.0001, TAU)
		if d < bd:
			bd = d
			best = s
	if best < 0: return
	_cur = best
	_aim()
	Sfx.play("click")
	_next_step()
	_auto_t = 0.0

func _azimuth(s: int) -> float:
	var f := _facing(_g, s)
	return atan2(f.z, f.x)

func _hit() -> void:
	if _busy or _over: return
	_busy = true
	_auto_t = 0.0
	var d := absf(_mark - _zone_c) / (_zone_w * 0.5)
	var score: float
	var deep := 0.0
	var chip := false
	if d <= PERFECT:
		score = 1.0
		_streak += 1
		_say_it("Perfect!", Color("#ffd36a"))
		Sfx.play("reveal", 2)
		Sfx.buzz(25)
	elif d <= 1.0:
		score = 0.7 - 0.2 * (d - PERFECT) / (1.0 - PERFECT)
		deep = 0.025 * (d - PERFECT) / (1.0 - PERFECT)
		_streak = 0
		_say_it("Good", Color("#9ff0a8"))
		Sfx.play("rock")
		Sfx.buzz(12)
	else:
		score = 0.15
		_streak = 0
		_chips += 1
		chip = true
		_say_it("Chip!", Color("#ff7a5c"))
		Sfx.play("bad")
		Sfx.buzz(60)
	_scores.append(score)
	if _flow > 0: _flow -= 1
	if _streak >= FLOW_AT and _flow == 0:
		_flow = FLOW_STEPS
		_streak = 0
		_say_it("FLOW!", Color("#ffd36a"))
	# the step's planes slide in from outside the stone; a Good one a hair deep; a chip takes a piece too
	var idx := []
	var from := []
	var to := []
	for p: Vector4 in _step_planes(_g, _cur):
		var q := p
		q.w -= deep
		var s0 := q
		s0.w += 0.9
		_cuts.append([s0, 1])
		idx.append(_cuts.size() - 1)
		from.append(s0.w)
		to.append(q.w)
	if chip:
		var f := _facing(_g, _cur)
		var side := f.cross(Vector3(0.31, 0.77, 0.56)).normalized()
		var n := (f + side * _rng.randf_range(-0.9, 0.9) + f.cross(side) * _rng.randf_range(-0.9, 0.9)).normalized()
		var cw := gem_reach(n) - _rng.randf_range(0.05, 0.09)
		_cuts.append([Vector4(n.x, n.y, n.z, cw + 0.9), 2])
		idx.append(_cuts.size() - 1)
		from.append(cw + 0.9)
		to.append(cw)
	_anim = {idx = idx, from = from, to = to, t = 0.0}
	_dip = 1.0
	_sparks(score)
	_last_dir = _facing(_g, _cur)
	_done_n += 1
	_left.erase(_cur)
	_push_planes()
	if _chips >= CHIPS:
		await get_tree().create_timer(0.45).timeout
		_finish(true)
		return
	await get_tree().create_timer(0.42).timeout
	if _left.is_empty():
		_start_group(_g + 1)
	else:
		_cur = _nearest(_left)
		_aim()
		_next_step()

func _say_it(t: String, c: Color) -> void:
	_say.text = t
	_say.add_theme_color_override("font_color", c)
	_say.pivot_offset = _say.size * 0.5
	_say.scale = Vector2.ONE * 1.35
	var tw := create_tween()
	tw.tween_property(_say, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)

func _quality() -> float:
	if _scores.is_empty(): return 1.0
	var s := 0.0
	for x in _scores: s += x
	return s / _scores.size()

## sparks from where the stone meets the lap
func _sparks(score: float) -> void:
	var at := _cam.unproject_position(_holder.position + Vector3(0, -0.42, 0.1))
	var cont := _vp.get_parent() as Control
	var sp := CPUParticles2D.new()
	sp.position = cont.position + at * (cont.size / Vector2(_vp.size))
	sp.one_shot = true
	sp.explosiveness = 0.85
	sp.amount = 26 if score >= 1.0 else 14
	sp.lifetime = 0.6
	sp.spread = 55
	sp.direction = Vector2(1, -0.35)
	sp.initial_velocity_min = 120
	sp.initial_velocity_max = 330
	sp.gravity = Vector2(0, 600)
	sp.scale_amount_min = 1.4
	sp.scale_amount_max = 3.0
	sp.color = Color(2.0, 1.7, 1.0) if score >= 0.5 else Color(1.4, 0.6, 0.4)
	_root.add_child(sp)
	sp.emitting = true
	get_tree().create_timer(1.0).timeout.connect(sp.queue_free)

func _draw_bar() -> void:
	if _over: return
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r.grow(3), Color(0.55, 0.43, 0.25))
	_bar.draw_rect(r, Color(0.07, 0.075, 0.09))
	var w := _bar.size.x
	var zr := Rect2(Vector2((_zone_c - _zone_w * 0.5) * w, 4), Vector2(_zone_w * w, _bar.size.y - 8))
	_bar.draw_rect(zr, Color(0.25, 0.7, 0.35, 0.85) if _flow == 0 else Color(0.95, 0.75, 0.25, 0.9))
	var pr := Rect2(Vector2((_zone_c - _zone_w * 0.5 * PERFECT) * w, 4), Vector2(_zone_w * PERFECT * w, _bar.size.y - 8))
	_bar.draw_rect(pr, Color(1.0, 0.9, 0.5, 0.95))
	var x := _mark * w
	_bar.draw_rect(Rect2(Vector2(x - 6, -6), Vector2(12, _bar.size.y + 12)), Color(1, 1, 1, 0.18))
	_bar.draw_rect(Rect2(Vector2(x - 2, -6), Vector2(4, _bar.size.y + 12)), Color(1, 1, 1))

func _grade(q: float) -> String:
	for g in GRADES:
		if q >= float(g[0]): return String(g[1])
	return "D"

func _finish(cracked: bool) -> void:
	_over = true
	_busy = true
	var q := _quality()
	if cracked:
		var left := _total - _scores.size()
		q = (q * _scores.size() + 0.25 * left) / _total
	var g := _grade(q)
	# (a prototype's numbers, not tuned: D ~ as it was or less, C ~x1.3, B ~x1.9, A ~x2.6, S ~x3.3; a cracked stone x0.75)
	var mult := (0.6 + 2.9 * pow(q, 1.6)) * (0.75 if cracked else 1.0)
	var old := int(stone.value)
	stone.cut = "brilliant"
	stone.cq = snappedf(q, 0.01)
	stone.grade = g
	stone.value = roundi(float(old) * mult)
	# the gem as it came off the wheel: every plane cut (a Good one a hair deep, the chips), so its card shows this
	# very stone — a cracked one rough where the wheel never got (SpecGem.build)
	var fs := []
	for c in _cuts:
		var p: Vector4 = c[0]
		fs.append([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001), snappedf(p.w, 0.0001), int(c[1])])
	stone.facets = fs
	# its colour as it was on the wheel (the card draws the same stone, not the specimen's own tint)
	var bc: Color = _mat.get_shader_parameter("body")
	stone.gem_col = [snappedf(bc.r, 0.001), snappedf(bc.g, 0.001), snappedf(bc.b, 0.001)]
	# what is left of the specimen's weight: a gem, in carats (a few percent of the rough; less if it cracked)
	stone.ct = snappedf(clampf(float(stone.get("g", 100)) * 5.0 * 0.02, 1.5, 250.0) * (0.75 + 0.25 * q) * (0.7 if cracked else 1.0), 0.1)
	# its chips show in its condition too
	var integ := int(stone.get("integ", 100))
	integ = mini(integ, 100 - 13 * _chips)
	if cracked: integ = mini(integ, 45)
	stone.integ = integ
	Save.persist()
	_push_planes()
	var tw := create_tween()
	tw.tween_method(func(k: float): if _mat: _mat.set_shader_parameter("flash", k), 0.9, 0.0, 0.6)
	# the finished gem turns its table to the player
	_goal = Quaternion(Vector3.RIGHT, 1.1)
	Sfx.play("reveal", 4 if g == "S" else 3 if g == "A" else 1)
	Sfx.buzz(120)
	_bar.visible = false
	_chips_l.text = ""
	_flow_l.text = ""
	_hint.text = ""
	_group_l.text = "The stone cracked — finished as it is" if cracked else "Cut"
	_step_l.text = ""
	_say_it(g, GRADE_COL[g])
	_say.add_theme_font_size_override("font_size", 64)
	var vs := _root.get_viewport_rect().size
	var val := _line(_say.position.y + 72, 16, Kit.CREAM)
	val.text = "%s  →  %s" % [UI.coins(old), UI.coins(int(stone.value))]
	var b := Ov.btn("Great" if g in ["S", "A"] else "Done", "green", func():
		done.emit(true)
		queue_free())
	b.position = Vector2(vs.x * 0.5 - 90, vs.y - 110)
	b.size = Vector2(180, 52)
	_root.add_child(b)
	if auto >= 0.0:
		await get_tree().create_timer(3.0).timeout
		if is_instance_valid(b): b.pressed.emit()
