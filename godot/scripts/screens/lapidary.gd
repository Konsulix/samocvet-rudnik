class_name Lapidary
extends CanvasLayer
## The lapidary's wheel (16.12, branch `cutting`). A clear crystal is cut into a round brilliant by hand, and the
## player sees it happen. The scene: a workshop table, a grinding lap spinning on it, the stone held above it. The
## stone starts as a rough crystal of its own habit (a quartz a hexagonal prism with its point, a fluorite a cube, a
## garnet a dodecahedron, the rest a rough chunk) and is drawn as the meeting of planes (shaders/gem_carve.gdshader):
## every facet cut is one more plane, slid into the stone — its corner ground away on screen.
## The cut goes by groups, as a cutter works: the table, the girdle round, the pavilion, the crown (on the later mines'
## stones the small facets apart): six steps on an Old Adit stone, up to 14 further down (GemCuts.PLANS). Inside a group any facet in any order: a swipe turns the stone to the next facet
## still to cut and it snaps there (facing the player and down to the lap). The facet to cut shows on the stone as
## the part it will take away, ringed white. Under the scene a bar with a mark running to and fro: a tap in the zone
## grinds the facet — dead centre Perfect (a clean plane), the zone Good (a hair deep), outside it a chip (a piece
## breaks off the stone, and stays in the gem). The stone sets how hard: a hard species gives a wide zone, a soft one
## a narrow zone and a quick mark, a chipped find narrows it. On the pavilion and the crown, the facet opposite the one
## just cut is easier (Symmetry). Three Perfects in a row: Flow for two facets. Three chips (four on a long cut) and it cracks: finished as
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
	whewellite = 2.5, hauyne = 5.5}
## the rough's shape by species
const PRISM := ["quartz", "smoky", "amethyst", "japan_quartz", "morion", "enhydro", "beryl", "aquamarine", "emerald",
	"tourmaline", "apatite", "natrolite", "vanadinite", "aragonite", "celestine", "sapphire", "ruby"]
const CUBE := ["fluorite"]
const DODECA := ["garnet", "pyrope", "rhodochrosite", "hauyne"]
const OCTA := ["cuprite", "diamond", "alexandrite"]

const CENTRE := Vector3(0, -0.27, 0)    # the gem's middle (the rough is laid round it)
## the stone over the lap's working edge (front right of the disc), small against the machine: the camera closes in
## on it while cutting (FRAME_CUT) — the whole machine only on the choosing screen (FRAME_CHOOSE)
const STONE_K := 0.055
const STONE_X := 0.17
const STONE_Y := 0.33
const STONE_Z := 0.06
const DIP := 0.035                       # how far it comes down onto the disc on a grind
## [zoom, point of the wide view, destination on screen]. ZERO follows the stone.
const FRAME_CHOOSE := [1.0, Vector2(195, 422), Vector2(195, 422)]
const FRAME_CUT := [4.15, Vector2.ZERO, Vector2.ZERO]
const LIFT := Vector3(0, 0.157, 0)
const TRAY_OPEN := 410.0
const TRAY_WORK := 194.0
const DIAL_HEIGHT := 288.0
const GILT := Color("#ebc584")
const PAPER_INK := Color("#32211d")
const RUSSET := Color("#873517")
var _ledger := false
var _case_mat: ShaderMaterial
const TRAY_RESULT := 354.0
## the painted lap (assets/ui/lapidary_bg.png, its machine painted by art/lapidary/gen_machine.sh into an ellipse the
## 3D camera sees; measured on the painting after): its disc in 3D (x, y, z, radius) — where the stone's shadow falls —
## and the disc's ellipse on the screen at zoom 1, points
const DISC_3D := Vector4(0.0, 0.1, -0.1, 0.76)
const DISC_SCREEN := Rect2(18, 586, 354, 54)
## the model's own numbers (art/lapidary/model3d/NOTES.md): disc radius 1, its top at y 0, feet at -0.45; the flywheel
## and its crank turn round an axle along (0.916, 0, 0.401) through their own pivots
## concept B (art/lapidary/machine2: concept_b.png, TASK.md, NOTES.md): disc radius 1, top at 0, paws at -0.512, the
## crank on the left; everything turns from the crank's angle by the model's ratios
const CAM_POS := Vector3(0.0, 1.25, 3.4)
const CAM_AT := Vector3(0.0, 0.12, -0.15)
const MACHINE_K := 0.32
const MACHINE_Z := 0.45            # on the bench, towards its front edge (z 1.25)
const MACHINE_YAW := 0.5
const MACHINE_X := 0.2
const MACHINE_FEET := 0.76
const CRANK_SPEED := 1.1                # rad/s of the crank (the disc 7.7 times that)
const R_PULLEY := 357.0 / 62.0
const R_OUT := 399.0 / 62.0          # GearB; the shaft and the spindle turn it back (bevel pairs)
const BELT_TRAVEL := 0.714 * 16.0 / 5.64118472    # belt UV per crank radian
## the stone over the disc in the machine's own units (the model's task puts the drip's landing left of it and nearer
## the player — on view)
const STONE_IN := Vector3(0.563, 0.14, 0.39)
var _crank := 0.0
var _parts := {}                 # name -> [node, axis, ratio]
var _stone_at := Vector3.ZERO
## the ghost hand on the crank (the model's Hand: its origin the grip; it orbits the crank's axle without turning)
const CRANK_PIVOT := Vector3(-1.69, 0.45, -0.93)
const ARM_END := 0.62
const BURN_OUT := 0.55
const BURN_HOLD := 0.9
const BURN_IN := 1.0
var _hand: Node3D
var _hand_rest := Vector3.ZERO
var _hand_b0 := Basis.IDENTITY
var _hand_tip: Node3D
var _hand_mat: ShaderMaterial
var _flames: Array = []          # [MeshInstance3D, ShaderMaterial, power]
var _crank_v := 0.0              # the crank's speed now: it stops when the hand lets go
var _flare := 0.0                # 0..1 its fire flaring
var _let_go := 0.0               # seconds the crank stands (the hand burnt away)
var _film_mat: ShaderMaterial
var _shade: MeshInstance3D       # its soft shadow on the disc
const Swarf = preload("res://scripts/astra/lap_swarf.gd")
var _swarf: Swarf
var _burn_t := -1.0              # seconds since the hand was poked (it burns away and comes back), -1 none
const DRIP_EVERY := 1.6
const DROP_R := 0.011              # a drop's radius (scene units)
const SPLASH_L := 0.3              # the smear's length on the disc
const SPLASH_W := 0.11             # the wet patch it leaves on the disc
const SPLASH_T := 3.2
const DISC_R := 1.0                # the model's disc radius
var _hub_node: Node3D
var _crank_node: Node3D
var _belt_mats: Array = []       # the belt's materials: their UV runs along the loop, scrolled to make it run
var _drip_tip: Node3D            # where the drip can's water leaves (the model's DripTip)
var _drops: Array = []           # [MeshInstance3D, speed] falling drops
var _drip_t := 1.0
var _splash: Array = []          # [MeshInstance3D, age, radians] rings where a drop met the disc
const PERFECT := 0.3
## chips a stone bears before it cracks: a long cut one more (_apply_cut)
const CHIPS := 3
const CHIPS_LONG := 4
const LONG := 12                   # steps
## (23.12) the zone by hardness: flatter than it was — a calcite cracked under nearly every hand, a quartz hardly ever
const ZONE_SOFT := 0.135           # Mohs 3
const ZONE_HARD := 0.011           # and a point more
const FLOW_AT := 3
const FLOW_STEPS := 2
const SYM_K := 1.35
const GRADES := [[0.93, "S"], [0.82, "A"], [0.66, "B"], [0.46, "C"], [0.0, "D"]]
const S_SHORT := 0.95              # an S on a cut of under nine steps: next to every one perfect
const GRADE_COL := {S = Color("#ffd36a"), A = Color("#9ff0a8"), B = Color("#9fd0ff"), C = Color("#d8c8b0"), D = Color("#c08a7a")}
## test key lapi_auto=P: taps by itself (Perfect with chance P), swipes now and then; for snapshots
static var auto := -1.0

var stone: Dictionary
var _root: Control
var _vp: SubViewport
var _dens := 1.0

## a 3D point on screen, in points (the 3D view is _dens times denser)
func _scr(p: Vector3) -> Vector2:
	return _cam.unproject_position(p) / _dens
var _cam: Camera3D
var _holder: Node3D
var _spin: Node3D
var _gem: MeshInstance3D
var _mat: ShaderMaterial
var _wheel: MeshInstance3D
var _bar: Control
var _step_l: Label
var _group_l: Label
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
## (22.12, the user: a cut with no clock is no task) the stone heats on the wheel: the needle's passes are numbered.
## The first finds the whole zone, each next a narrower one; after HEAT_PASSES the stone overheats and chips by itself.
## It cools between facets, never by turning to another. (23.12, the user: from the first gem on — but there it starts
## with the note that tells of it, on the second facet.) While a note is up the needle and the heat stand (_held).
const HEAT_PASSES := 3.0
const HEAT_ZONE := 0.35           # how much of the zone the heat takes in the end
var _heat := 0.0
var _hot := true
var _note_due := false             # the first note is on its way: the needle waits for it
var _heat_hold := -1.0
var _busy := false
var _over := false
var _press := Vector2.ZERO
var _pressed := false
var _dragging := false
var _cur0 := 0
var _rng := RandomNumberGenerator.new()
var _auto_t := 0.0
var _auto_at := 0.0
var _total := 0
var _bears := CHIPS
var _done_n := 0

static var _gem_pts: PackedVector3Array

const BG := "res://assets/ui/lapidary_bg.png"
## (16.12, the user: rather a 3D machine) the lap modelled by Codex in Blender (art/lapidary/model3d/TASK.md): when it
## is there it stands on the bench before the plain workshop, its disc and flywheel turning; else the painted one
const MACHINE := "res://assets/lapidary/machine.glb"
var _machine: Node3D
var _disc_node: Node3D
var _fly_node: Node3D
var _painted := false
var _drawer: TextureRect
var _rays: Control
var _glints: Control
var _diag: Control
var _chips_c: Control
var _arrows: Array[Label] = []
var _hum: AudioStreamPlayer
var _hum_out := false
const HUM_DB := -18.0
var _shake := 0.0
var _bar_flash := 0.0
var _bar_col := Color.WHITE
var _quit_at := -10.0
var _lift_from := Vector3.ZERO
var _inspection_from := Vector2.ZERO
var _inspection_scale := 1.0
var _look := Quaternion.IDENTITY   # the finished gem turned by the finger, on top of its own pose
var _look_v := Vector2.ZERO        # and running on after it (points of drag a second)
var _looked := false               # once taken in hand it sways by itself no more
var _pose_t := 0.0
var _final := 0.0           # seconds since the gem was finished (it rises and turns, rays behind it)
var _chip_at: Array = []    # the facings (model space) where chips flew: red on the map
# the cut chosen (GemCuts): its planes as they sit in this rough (turned and grown to fit it), its steps
var _cut := "brilliant"
var _planes: Array[Vector4] = []
var _groups: Array = []
var _fits := {}             # cut id -> GemCuts.fit
var _local_faces: Array = []
var _gpts := PackedVector3Array()
var _choosing := true
var _disc_fx: Array = []
var _spin_a := 0.0
var _wet := 0.0
var _tiles := {}            # cut id -> its tile
var _bgt: TextureRect
var _alpine := false
var _grotto := false
const Vault = preload("res://scripts/astra/lap_vault.gd")
var _vault: Vault
const Study = preload("res://scripts/screens/lap_study.gd")
var _study: Study                  # the cabinet itself behind the stone (27.12); `lapi_room=vault` - the old vault
var _arriving := false             # the lens on its way from the middle of the room to the bench
var _svc: SubViewportContainer
var _room: ShaderMaterial
var _bench_finish: Texture2D
var _task_light: Light3D
var _rim: DirectionalLight3D
var _bounce: OmniLight3D
var _fill: DirectionalLight3D
var _elapsed := 0.0
var _zoom := 1.0
var _choose_ui: Array[Control] = []
var _cut_ui: Array[Control] = []
var _desc: Label
var _choice: Label

static func can_cut(s: Dictionary) -> bool:
	if s.get("cut", "") != "" or s.get("gulp", false) or s.get("legend", false): return false
	if s.get("form", "") == "skull" or String(s.get("kind", "crystal")) in ["fossil", "nugget"]: return false
	return MOHS.has(String(s.get("sid", "")))

var _cabinet: Cabinet3D

static func run(s: Dictionary, cabinet: Cabinet3D = null) -> bool:
	var l := Lapidary.new()
	l.stone = s
	l._cabinet = cabinet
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
	for i in (_groups[g][1][s] as Array): out.append(_planes[int(i)])
	return out

## which way a step's facets face (model space): the stone turns it to the lap
func _facing(g: int, s: int) -> Vector3:
	var f := Vector3.ZERO
	for p: Vector4 in _step_planes(g, s): f += Vector3(p.x, p.y, p.z)
	if f.length() < 0.01: f = Vector3(0, 1, 0)
	return f.normalized()

var _stock: Array = []
var _surface: Array = []
var _points := PackedVector3Array()

func _reshape() -> void:
	var pl := _rough.duplicate()
	var kinds := PackedFloat32Array()
	kinds.resize(pl.size())
	for c in _cuts:
		pl.append(c[0])
		kinds.append(float(c[1]))
	if _stock.is_empty(): _stock = GemCuts.shave([], _rough)
	_surface = GemCuts.shave(_stock, pl)
	_points = GemCuts.points(_surface)
	_gem.mesh = GemCuts.surface(_surface, pl, kinds)
	_mat.set_shader_parameter("crust", GemCuts.crust(_surface, _rough.size()))
	GemCuts.set_shell(_mat, _surface, pl, kinds)

func _push_planes() -> void:
	if not _mat: return
	var tg := PackedVector4Array()
	if _choosing:
		# the cut chosen, its girdle traced on the rough: how it sits in the crystal
		for g in _groups.size():
			if String(_groups[g][0]) == "Girdle":
				for st: Array in (_groups[g][1] as Array):
					for i in st:
						if tg.size() < 16: tg.append(_planes[int(i)])
	elif not _over and not _busy:
		for p: Vector4 in _step_planes(_g, _cur): tg.append(p)
	_mat.set_shader_parameter("target", tg)
	_mat.set_shader_parameter("n_target", tg.size())

# ---------------------------------------------------------------- the scene

func _ready() -> void:
	layer = 30
	_rng.randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lapi_auto="): auto = float(a.split("=")[1])
	_ledger = "lapi_ui=ledger" in OS.get_cmdline_user_args()
	_alpine = "lapi_room=alpine" in OS.get_cmdline_user_args()
	_grotto = not _alpine and "lapi_room=grotto" in OS.get_cmdline_user_args()
	var panel := "ivory" if _alpine else ("slate" if _grotto else "walnut")
	_bench_finish = load("res://assets/lapidary/%s.webp" % panel)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_input_at)
	add_child(_root)
	var vs := _root.get_viewport_rect().size
	# Keep the old illustrated machine as a fallback without the GLB.
	var bgc := ColorRect.new()
	bgc.color = Color(0.03, 0.028, 0.03)
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bgc)
	var model := ResourceLoader.exists(MACHINE) and not ("lapi_painted" in OS.get_cmdline_user_args())
	if model or ResourceLoader.exists(BG):
		var bg := TextureRect.new()
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bench := ShaderMaterial.new()
		if model:
			_room = bench
			if _alpine or _grotto:
				_room.shader = load("res://shaders/lap_room.gdshader")
				_room.set_shader_parameter("alpine", _alpine)
				_room.set_shader_parameter("grotto", _grotto)
				bg.texture = load("res://assets/lapidary/%s.webp" % ("alpine" if _alpine else "grotto"))
				bg.offset_bottom = -TRAY_WORK
				bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			else:
				if "lapi_room=vault" in OS.get_cmdline_user_args():
					_room.shader = load("res://shaders/lap_vault.gdshader")
					_vault = Vault.new()
					_root.add_child(_vault)
					bg.texture = _vault.get_texture()
				else:
					_room.shader = load("res://shaders/lap_study.gdshader")
					_study = Study.new()
					if _cabinet:
						_study.origin = _cabinet._camera.global_transform
						_study.room.weather = _cabinet.weather
					_root.add_child(_study)
					bg.texture = _study.get_texture()
			bg.stretch_mode = TextureRect.STRETCH_SCALE
		else:
			bg.texture = load(BG)
			bench.shader = load("res://shaders/lap_bench.gdshader")
		bg.material = bench
		_root.add_child(bg)
		_bgt = bg
		_painted = true
		# the painted disc's life: under the 3D (it is on the painting), scaled with it (children of the picture)
		for m in ([] if model else [1, 0]):
			var fx := ColorRect.new()
			fx.position = DISC_SCREEN.position
			fx.size = DISC_SCREEN.size
			fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/lap_disc_fx.gdshader")
			sm.set_shader_parameter("mode", m)
			sm.set_shader_parameter("contact", Vector2(0.0, 0.45))
			fx.material = sm
			bg.add_child(fx)
			_disc_fx.append(fx)
	var svc := SubViewportContainer.new()
	# the 3D renders at the screen's real pixel density (a stretched container drew it
	# at point size: on a 3x phone the machine and the stone came out blurred)
	_dens = maxf(1.0, _root.get_viewport().get_final_transform().get_scale().x)
	_svc = svc
	svc.stretch = false
	svc.position = Vector2.ZERO
	svc.size = vs * _dens
	svc.scale = Vector2.ONE / _dens
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(svc)
	_vp = SubViewport.new()
	_vp.size = Vector2i((vs * _dens).ceil())
	_vp.own_world_3d = true
	_vp.transparent_bg = _painted
	_vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(_vp)
	_build_scene()
	# light rays behind the finished gem (shown at the end)
	_rays = Control.new()
	_rays.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rays.material = FxLayer.add_material()
	_rays.draw.connect(_draw_rays)
	_root.add_child(_rays)
	_root.move_child(_rays, svc.get_index())
	_glints = Control.new()
	_glints.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glints.material = FxLayer.add_material()
	_glints.draw.connect(_draw_glints)
	_root.add_child(_glints)
	# The felt case folds down to the dial. The ledger slides to a shorter page.
	_drawer = TextureRect.new()
	_drawer.texture = _bench_finish
	_drawer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_drawer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drawer.size = Vector2(vs.x, TRAY_OPEN)
	_case_mat = ShaderMaterial.new()
	_case_mat.shader = load("res://shaders/lap_case.gdshader")
	_case_mat.set_shader_parameter("ledger", _ledger)
	_case_mat.set_shader_parameter("points", _drawer.size)
	_case_mat.set_shader_parameter("rim", Kit.tex("window_gold"))
	_case_mat.set_shader_parameter("rim_s", float(Kit.FRAMES.window[4]))
	_case_mat.set_shader_parameter("rim_m", float(Kit.FRAMES.window[0]))
	_drawer.material = _case_mat
	_drawer.position.y = vs.y - TRAY_OPEN
	_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_drawer)
	var title := _line(41, 22 if _ledger else 30, Kit.CREAM)
	title.text = Stones.name_of(stone)
	title.add_theme_font_override("font", UI.display)
	title.add_theme_constant_override("outline_size", 3)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.position.x = 48
	title.size.x = vs.x - 96
	var sub := _line(73 if _ledger else 77, 12, GILT)
	sub.text = "LAPIDARY    /    MOHS %s" % _mohs_text() if _ledger else "Lapidary    ·    Mohs %s" % _mohs_text()
	var x := Reveal.thin_close()
	x.position = Vector2(vs.x - 46, 44)
	x.pressed.connect(_close_pressed)
	_root.add_child(x)
	# the facet map: the gem from above (the crown) and from below (the pavilion), filling in as it is cut
	_diag = Control.new()
	_diag.position = Vector2(vs.x * 0.5 - 150, vs.y - (158 if _ledger else 163))
	_diag.size = Vector2(300, 88)
	_diag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diag.draw.connect(_draw_diag)
	_root.add_child(_diag)
	# turn arrows either side of the stone
	for side in [-1, 1]:
		var ar := Kit.label("‹" if side < 0 else "›", 44, UI.display, Kit.AMBER)
		ar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ar.size = Vector2(44, 70)
		ar.position = Vector2(3 if side < 0 else vs.x - (106 if _ledger else 51), vs.y * 0.36)
		ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ar.add_theme_constant_override("outline_size", 6)
		ar.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		_root.add_child(ar)
		_arrows.append(ar)
	_group_l = _engraved(vs.y - 86, 15, true)
	_group_l.add_theme_font_override("font", UI.display)
	_step_l = _engraved(vs.y - (148 if _ledger else 179), 22 if _ledger else 25)
	_step_l.add_theme_font_override("font", UI.figure)
	_chips_c = Control.new()
	_chips_c.position = Vector2(vs.x * 0.5 - 60, vs.y - (112 if _ledger else 121))
	_chips_c.size = Vector2(120, 22)
	_chips_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chips_c.draw.connect(_draw_chips)
	_root.add_child(_chips_c)
	_flow_l = _line(111, 14, Color("#ffd36a"))
	_bar = Control.new()
	if _ledger:
		_bar.size = Vector2(44, minf(335, vs.y*0.41))
		_bar.position = Vector2(vs.x - 58, vs.y*0.4 - _bar.size.y*0.5)
	else:
		_bar.size = Vector2(vs.x - 22, vs.x*0.35)
		_bar.position = Vector2(11, vs.y - DIAL_HEIGHT + 5)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_root.add_child(_bar)
	_hint = _engraved(vs.y - 55, 13)
	_hum_start()
	_rough = rough_of(String(stone.sid), int(stone.get("id", 1)))
	# the stone hangs high enough that no turn of it ever dips a corner into the steel (its farthest point from its
	# middle, the dip of a grind and a little air under it)
	if _machine:
		var reach := 0.0
		for q in GemCuts.points(GemCuts.faces(_rough)): reach = maxf(reach, (q - CENTRE).length())
		_stone_at.y = _machine.position.y + reach * STONE_K + DIP + 0.015
		_holder.position = _stone_at
		# the stone's soft shadow on the steel under it (darker and tighter the lower it comes)
		_shade = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		_shade.mesh = pm
		_shade.material_override = _water_mat(2)
		(_shade.material_override as ShaderMaterial).set_shader_parameter("powder", _gem_col())
		(_shade.material_override as ShaderMaterial).render_priority = -3
		_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_scene_root().add_child(_shade)
		if _disc_node:
			var film := MeshInstance3D.new()
			var sheet := PlaneMesh.new()
			sheet.size = Vector2.ONE
			film.scale = Vector3.ONE * (2.0 * MACHINE_K * DISC_R)
			film.mesh = sheet
			_film_mat = _water_mat(4)
			_film_mat.set_shader_parameter("powder", _gem_col())
			_film_mat.set_shader_parameter("grit",preload("res://assets/lapidary/skin.png"))
			_film_mat.render_priority = -2
			film.material_override = _film_mat
			film.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_scene_root().add_child(film)
			film.global_position = _disc_node.global_position + Vector3.UP * 0.001
			_swarf = Swarf.new()
			_scene_root().add_child(_swarf)
			_swarf.global_position = _disc_node.global_position
			_swarf.setup(MACHINE_K*DISC_R,_gem_col(),_water_mat(1))
	for c in GemCuts.LIST: _fits[c[0]] = GemCuts.fit(GemCuts.make(String(c[0])).planes, _rough, CENTRE)
	_cut_ui = [_diag, _step_l, _bar, _flow_l, _chips_c, _group_l, _hint]
	_build_choose()
	_apply_cut("brilliant")
	_set_mode(true)
	var fc := _frame_of(FRAME_CHOOSE)
	_set_frame(float(fc[0]), fc[1], fc[2])
	# (test keys: lapi_cut=<id> chooses it; with lapi_auto the cut begins by itself)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lapi_cut="): _apply_cut(a.split("=")[1])
	if _study: _arrive_at_bench()
	if auto >= 0.0:
		get_tree().create_timer(3.2 if _study else 1.5).timeout.connect(_start_cutting)
	if "lapi_drag" in OS.get_cmdline_user_args(): _test_drag.call_deferred()
	# (test key lapi_poke=S) a real tap on the ghost hand S seconds in
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("lapi_poke="):
			get_tree().create_timer(float(arg.split("=")[1])).timeout.connect(func() -> void:
				var at := _scr(_hand.global_position.lerp(_hand_tip.global_position, 0.3))
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				ev.position = at
				_input_at(ev))

## The lens goes from the middle of the cabinet to the bench; the tray, the names and the stone come when it is there.
func _arrive_at_bench() -> void:
	_arriving = true
	_svc.modulate.a = 0.0
	var late: Array[Control] = []
	for n in _root.get_children():
		if n is Control and n != _bgt and n != _svc and not n is ColorRect:
			late.append(n)
			(n as Control).modulate.a = 0.0
	var rest_y := _drawer.position.y
	_drawer.position.y = _vs().y
	if _cabinet:
		_cabinet._shade.hide()
		_root.hide()
	else:
		_bgt.modulate = Color.BLACK
	_study.follow()
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var tw := create_tween()
	_root.show()
	tw.tween_property(_bgt, "modulate", Color.WHITE, 0.22)
	tw.parallel().tween_property(_study, "arrive", 1.0, 1.0 if _cabinet else 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: _arriving = false)
	tw.tween_property(_svc, "modulate:a", 1.0, 0.25)
	tw.parallel().tween_property(_drawer, "position:y", rest_y, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for c in late: tw.parallel().tween_property(c, "modulate:a", 1.0, 0.22).set_delay(0.0 if c == _drawer else 0.22)

## (test key lapi_drag) a finger drags the stone sideways for a second and lets go: it turns after it, then settles
func _test_drag() -> void:
	await get_tree().create_timer(1.5).timeout
	_cur0 = _cur
	for k in 40:
		_turn(Vector2(7, 1.5))
		await get_tree().process_frame
	_settle()

func _line(y: float, sz: int, col: Color) -> Label:
	var l := Kit.label("", sz, UI.body, col)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(_root.get_viewport_rect().size.x, sz + 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l

func _ink(accent := false) -> Color:
	if _ledger: return RUSSET if accent else PAPER_INK
	return GILT if accent else Kit.CREAM

func _engraved(y: float, sz: int, accent := false) -> Label:
	var label := _line(y, sz, _ink(accent))
	label.add_theme_constant_override("outline_size", 0)
	return label

func _mohs_text() -> String:
	var m: float = MOHS.get(String(stone.sid), 6.0)
	return str(int(m)) if is_equal_approx(m, floorf(m)) else str(m)

func _std(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m

func _light_bench(w: Node3D) -> void:
	# A single shadow caster. Narrow pool from the left in the vault,
	# long parallel shadows from the right under the open sky.
	if _alpine:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.74, 2.15, 0)
		sun.directional_shadow_max_distance = 6.0
		sun.shadow_opacity = 0.82
		sun.light_color = Color("#ffe4bb")
		_task_light = sun
	else:
		var lamp := SpotLight3D.new()
		lamp.position = Vault.WICK if _vault else Vector3(-0.59, 1.18, 0.24)
		lamp.basis = Basis.looking_at(Vector3(0.13,0.12,0.48) - lamp.position)
		lamp.spot_range = 3.2 if _vault else 2.6
		if _vault:
			lamp.light_specular = 0.045
			lamp.shadow_bias = 0.032
			lamp.shadow_blur = 0.6
		lamp.spot_angle = 49.0 if _vault else 40.0
		lamp.spot_angle_attenuation = 1.65
		lamp.light_color = Color("#ffbc78")
		if _grotto:
			lamp.light_color = Color("#8afaff")
			lamp.position = Vector3(0.65, 1.21, -0.02)
			lamp.basis = Basis.looking_at(Vector3(0,0.12,0.55) - lamp.position)
		_task_light = lamp
	_task_light.shadow_enabled = true
	if _vault: _task_light.shadow_opacity = 0.92
	w.add_child(_task_light)
	_rim = DirectionalLight3D.new()
	_rim.rotation = Vector3(-0.55, -0.75, 0) if _alpine else Vector3(-0.37, 2.32, 0)
	_rim.light_color = Color("#c0ebff") if _alpine else Color("#50cfff")
	w.add_child(_rim)
	if not _alpine:
		_fill = DirectionalLight3D.new()
		_fill.rotation = Vector3(-0.61, -0.72, 0) if _vault else Vector3(-0.47, -0.68, 0)
		_fill.light_color = Color("#ffc58e")
		if _grotto:
			_fill.light_color = Color("#ffe4c5")
			_rim.rotation = Vector3(-0.15, -2.02, 0)
			_rim.light_color = Color("#23ffdd")
		w.add_child(_fill)
	# Light spilled back onto the instrument by the fresh face.
	_bounce = OmniLight3D.new()
	_bounce.omni_range = 0.38
	_bounce.omni_attenuation = 0.65
	w.add_child(_bounce)
	if _study: return       # (the cabinet has its own bench)
	var table := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(2.65, 2.5)
	table.mesh = tm
	table.position = Vector3(0, -0.09, 0.81)
	var finish := _std(Color.WHITE, 0.06, 0.72)
	if _room:
		if _alpine:
			finish.albedo_texture = load("res://assets/lapidary/verde.webp")
			finish.albedo_color = Color("#d4d8df")
			finish.roughness = 0.53
		else:
			if _vault:
				finish.albedo_color = Color("#d0bbb4")
				finish.roughness = 0.89
				finish.metallic = 0.0
				finish.metallic_specular = 0.12
			finish.albedo_texture = _bench_finish
			finish.uv1_scale = Vector3(0.73, 0.65, 1)
			finish.uv1_offset = Vector3(0.13, 0.16, 0)
		# A raised brass lip gives the stone slab a finite edge in profile.
		var rail := MeshInstance3D.new()
		var moulding := CylinderMesh.new()
		moulding.height = tm.size.x
		moulding.radial_segments = 12
		moulding.top_radius = 0.012
		moulding.bottom_radius = moulding.top_radius
		rail.mesh = moulding
		rail.material_override = _std(Color("#c2823a"), 0.74, 0.31)
		rail.rotation.z = PI*0.5
		rail.position = Vector3(0, 0.001, -tm.size.y*0.5)
		table.add_child(rail)
	else:
		finish.shadow_to_opacity = true
		finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		finish.albedo_color = Color.BLACK
	table.material_override = finish
	w.add_child(table)

# A slow shift of viewpoint while comparing the samples. The cutting
# reference stays fixed even if the player chooses during this movement.
func _survey() -> Transform3D:
	var look := Vector3(0, 0.23, 0.36)
	var orbit := Basis(Vector3.UP, 0.092*sin(_elapsed*0.68) - 0.022)
	return Transform3D(orbit * Basis.looking_at(CAM_AT - CAM_POS), look + orbit*(CAM_POS - look))

# Orbit the real lens round the resting stone. Rotating its basis and
# origin together keeps this point fixed in the off-axis frustum.
func _track_cut() -> void:
	if not _room: return
	if _choosing:
		if _vault or _study: _cam.transform = _survey()
		return
	var approach := smoothstep(1.0, float(FRAME_CUT[0]), _zoom)
	var k := approach * (1.0 - smoothstep(0.0, 0.68, _final))
	var yaw := (0.325 if _alpine else 0.087) * k
	var pitch := (0.153 if _alpine else -0.043) * k
	if _grotto:
		yaw = 0.17 * k
		pitch = -0.085 * k
	if _vault or _study:
		yaw = 0.119 * k
		pitch = -0.057 * k
	var orbit := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var end := Transform3D(orbit * Basis.looking_at(CAM_AT - CAM_POS), _stone_at + orbit * (CAM_POS - _stone_at))
	_cam.transform = _survey().interpolate_with(end, approach) if (_vault or _study) else end

func _light_work(dt: float) -> void:
	_elapsed += dt
	var flame := 1.0 + 0.044*sin(7.7*_elapsed) + 0.023*sin(18.5*_elapsed)
	var reveal := smoothstep(0.0, 0.66, _final)
	var strike := _pressure if not _over else 0.0
	var energy := 1.86 if _alpine else 6.35*flame
	if _vault: energy = 3.05 * flame
	if _grotto: energy = 8.2 + 0.52*sin(1.7*_elapsed)
	_task_light.light_energy = energy * (1.0 - 0.94*reveal)
	if _fill: _fill.light_energy = (1.57 if _vault else 1.24) * (1.0 - 0.88*reveal)
	_rim.light_energy = (0.59 if _alpine else 1.12) * (1.0 - 0.86*reveal)
	_bounce.position = _holder.position + Vector3(0, 0.012, 0.036)
	_bounce.light_color = _gem_col().lightened(0.23).lerp(_bar_col, strike)
	_bounce.light_energy = 0.027 + 0.102*strike + reveal*0.75
	if _room:
		if _vault: _vault.light_flame(flame, _elapsed)
		if _over: _room.set_shader_parameter("reveal", reveal)

func _build_scene() -> void:
	var w := Node3D.new()
	_vp.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR if _painted else Environment.BG_COLOR
	env.background_color = Color(0.025, 0.027, 0.035)
	# Only the machine samples this sky, through the metal reflections.
	var sky := Sky.new()
	var skm := ProceduralSkyMaterial.new()
	skm.ground_bottom_color = Color(0.08, 0.07, 0.06)
	if _alpine:
		skm.sky_top_color = Color("#6aacca")
		skm.sky_horizon_color = Color("#ffefdb")
		skm.ground_horizon_color = Color("#9c7951")
		skm.ground_bottom_color = Color("#26314a")
	else:
		skm.sky_top_color = Color("#192734")
		skm.sky_horizon_color = Color("#73543c")
		skm.ground_horizon_color = Color("#192b34")
	if _grotto:
		skm.sky_top_color = Color("#024768")
		skm.sky_horizon_color = Color("#48c6cb")
		skm.ground_horizon_color = Color("#142545")
	skm.sun_angle_max = 14.0
	sky.sky_material = skm
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.36 if _alpine else 0.27
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	_cam = Camera3D.new()
	# The original work frame is also the neutral lens for final inspection.
	_cam.fov = 50.0
	_cam.transform = Transform3D(Basis.looking_at(CAM_AT - CAM_POS, Vector3.UP), CAM_POS)
	w.add_child(_cam)
	if _vault: _vault.build(env, _room, _vp.size, _cam)
	if _study: _study.build(_room, _vp.size, _cam)
	_light_bench(w)
	# The original instrument, with its feet on the new worktop.
	if ResourceLoader.exists(MACHINE) and not ("lapi_painted" in OS.get_cmdline_user_args()):
		_machine = (load(MACHINE) as PackedScene).instantiate()
		_machine.scale = Vector3.ONE * MACHINE_K
		# (its feet on the bench, at -0.09)
		_machine.position = Vector3(MACHINE_X, -0.09 + MACHINE_FEET * MACHINE_K, MACHINE_Z)
		_machine.rotation.y = MACHINE_YAW
		for e in [["Flywheel", Vector3.RIGHT, 1.0], ["Crank", Vector3.RIGHT, 1.0], ["Pulley", Vector3.RIGHT, R_PULLEY],
				["GearA", Vector3.BACK, -R_PULLEY], ["GearB", Vector3.BACK, R_OUT], ["Shaft", Vector3.RIGHT, -R_OUT],
				["Spindle", Vector3.UP, -R_OUT], ["Disc", Vector3.UP, -R_OUT], ["Hub", Vector3.UP, -R_OUT]]:
			var nd := _machine.find_child(String(e[0]), true, false) as Node3D
			if nd: _parts[e[0]] = [nd, e[1], e[2], nd.quaternion]
		_stone_at = _machine.transform * STONE_IN
		_hand = _machine.find_child("Hand", true, false) as Node3D
		if _study and _hand:
			# (the water hand of the cabinet turns this crank)
			_hand.free()
			_hand = null
		if _hand:
			_hand_rest = _hand.position
			_hand_b0 = _hand.basis
			var gm := ShaderMaterial.new()
			gm.shader = load("res://shaders/ghost_hand.gdshader")
			var top := _hand.find_child("ArmTop", true, false) as Node3D
			if top:
				# (the arm is long: it ends in fire part way up, below the cut tiles)
				var tip := Node3D.new()
				_hand.add_child(tip)
				tip.position = top.position * ARM_END * 0.86   # (its root inside the arm's burning end)
				gm.set_shader_parameter("arm_len", top.position.length() * ARM_END)
				top = tip
				_hand_tip = tip
				_hand_mat = gm
				# the spirit-fire on the arm's open end: two flames facing the camera, one behind the other
				for fi in 2:
					var fl := MeshInstance3D.new()
					var qm := QuadMesh.new()
					qm.size = Vector2(0.9, 1.4) * (1.0 - 0.3 * fi)
					qm.center_offset = Vector3(0, qm.size.y * 0.32, 0)
					fl.mesh = qm
					var fm := ShaderMaterial.new()
					fm.shader = load("res://shaders/ghost_flame.gdshader")
					fm.set_shader_parameter("seed", 7.0 * fi)
					fm.set_shader_parameter("power", 1.0 - 0.25 * fi)
					fl.material_override = fm
					fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					top.add_child(fl)
					_flames.append([fl, fm, 1.0 - 0.25 * fi])
			for mi in ([_hand] if _hand is MeshInstance3D else []) + _hand.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).material_override: continue
				(mi as MeshInstance3D).material_override = gm
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(_machine)
		_disc_node = _machine.find_child("Disc", true, false) as Node3D
		_fly_node = _machine.find_child("Flywheel", true, false) as Node3D
		_hub_node = _machine.find_child("Hub", true, false) as Node3D
		_crank_node = _machine.find_child("Crank", true, false) as Node3D
		_drip_tip = _machine.find_child("DripTip", true, false) as Node3D
		var belt := _machine.find_child("Belt", true, false)
		if belt:
			for mi in ([belt] if belt is MeshInstance3D else []) + belt.find_children("*", "MeshInstance3D", true, false):
				var bm := mi as MeshInstance3D
				for k in bm.mesh.get_surface_count():
					var m0 := bm.get_active_material(k)
					if m0 is StandardMaterial3D:
						var m1 := (m0 as StandardMaterial3D).duplicate() as StandardMaterial3D
						bm.set_surface_override_material(k, m1)
						_belt_mats.append(m1)
		for n in _machine.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if _study: _study.lay(_machine)
	# the lap is painted (the background): here only an unseen disc on its top that catches the stone's shadow
	elif _painted:
		var dc := MeshInstance3D.new()
		var dcm := CylinderMesh.new()
		dcm.top_radius = DISC_3D.w
		dcm.bottom_radius = DISC_3D.w
		dcm.height = 0.01
		dcm.radial_segments = 64
		dc.mesh = dcm
		var dmat := StandardMaterial3D.new()
		dmat.shadow_to_opacity = true
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.albedo_color = Color(0, 0, 0)
		dc.material_override = dmat
		dc.position = Vector3(DISC_3D.x, DISC_3D.y, DISC_3D.z)
		w.add_child(dc)
	else:
		_wheel = MeshInstance3D.new()
		var wm := CylinderMesh.new()
		wm.top_radius = 0.66
		wm.bottom_radius = 0.66
		wm.height = 0.08
		wm.radial_segments = 96
		_wheel.mesh = wm
		var wmat := ShaderMaterial.new()
		wmat.shader = load("res://shaders/lap_wheel.gdshader")
		_wheel.material_override = wmat
		_wheel.position = Vector3(DISC_3D.x, DISC_3D.y - 0.04, DISC_3D.z)
		w.add_child(_wheel)
	# the stone hangs over the lap by itself (16.12, the user: no rod — cleaner)
	_holder = Node3D.new()
	if _stone_at == Vector3.ZERO: _stone_at = Vector3(STONE_X, STONE_Y, STONE_Z)
	_holder.position = _stone_at
	w.add_child(_holder)
	_spin = Node3D.new()
	_holder.add_child(_spin)
	_gem = MeshInstance3D.new()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/gem_carve.gdshader")
	_mat.set_shader_parameter("skin", preload("res://assets/lapidary/skin.png"))
	var col: Color = Stones.gem_colour(stone).srgb_to_linear()   # (21.12: an Astra stone's own colour)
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
	if g >= _groups.size():
		_finish(false)
		return
	_g = g
	_left = range((_groups[g][1] as Array).size())
	if g == 1: _coach_heat.call_deferred()
	if g == 2: _coach_swipe.call_deferred()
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
	# The timing and facet selection stay in the original work frame,
	# independent of the cinematography.
	var to_cam := (CAM_POS - _holder.position).normalized()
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
	_zone_w = (ZONE_SOFT + ZONE_HARD * (m - 3.0)) * (0.65 + 0.35 * integ) * float(GemCuts.ZONE_K.get(_cut, 1.0))
	# (a pear's point: the hardest place to grind)
	if _cut == "pear" and (_fits[_cut].basis as Basis).inverse() * _facing(_g, _cur) * Vector3(1, 0, 1) != Vector3.ZERO and ((_fits[_cut].basis as Basis).inverse() * _facing(_g, _cur)).x > 0.6: _zone_w *= 0.75
	_speed = 0.75 + 0.03 * _done_n + (0.2 if m < 4.0 else 0.0)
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
	_group_l.text = String(_groups[_g][0])
	if _left.size() > 1: _group_l.text += "  ·  %d left" % _left.size()
	_step_l.text = "%d / %d" % [_done_n + 1, _total]
	var extra := []
	if _sym: extra.append("Symmetry: easier")
	if _flow > 0: extra.append("FLOW ×%d" % _flow)
	elif _streak > 0: extra.append("Perfect streak %d / %d" % [_streak, FLOW_AT])
	_flow_l.text = " · ".join(extra)
	_hint.text = ("Drag to turn   ·   " if _left.size() > 1 else "") + "Tap in green   ·   Gold is perfect"
	_busy = false
	_push_planes()

## the drip can feeding the lap: a drop grows at the spout, falls, and wets the turning disc (a ring spreads, the
## slurry gets wetter); a little faster while the stone grinds
func _drip(dt: float) -> void:
	if not _drip_tip or not _disc_node: return
	var top := _disc_node.global_position.y
	_drip_t -= dt * (1.6 if _pressure > 0.0 else 1.0)
	if _drip_t <= 0.0:
		_drip_t = DRIP_EVERY * randf_range(0.7, 1.3)
		var d := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 16
		sm.rings = 8
		d.mesh = sm
		d.material_override = _water_mat(1)
		_scene_root().add_child(d)
		d.global_position = _drip_tip.global_position
		d.scale = Vector3.ONE * 0.002
		_drops.append([d, 0.0, 0.0])
	for e in _drops.duplicate():
		var d := e[0] as MeshInstance3D
		e[2] = float(e[2]) + dt
		if float(e[2]) < 0.45:
			# it swells at the nozzle, hangs a moment
			d.scale = Vector3.ONE * lerpf(0.004, DROP_R, smoothstep(0.0, 0.4, float(e[2])))
			continue
		e[1] = float(e[1]) + dt * 9.0
		d.global_position.y -= float(e[1]) * dt
		d.scale = Vector3(DROP_R * 0.85, DROP_R * (1.0 + float(e[1]) * 0.35), DROP_R * 0.85)
		if d.global_position.y <= top + DROP_R:
			_drops.erase(e)
			var at := d.global_position
			d.queue_free()
			_wet = minf(1.0, _wet + 0.08)
			# the drop bursts in a little crown of droplets ...
			var disc_c := _disc_node.global_position
			_swarf.splash(at,_crank_v*R_OUT)
			# ... and the turning steel carries the water round as a wet arc on the drop's radius, which dries
			var r := MeshInstance3D.new()
			var qm := PlaneMesh.new()
			qm.size = Vector2.ONE
			r.mesh = qm
			var wm := _water_mat(3)
			r.material_override = wm
			var dr := DISC_R * MACHINE_K
			var loc := Vector3(at.x - disc_c.x, 0.0, at.z - disc_c.z)
			var a0 := atan2(loc.z, loc.x)
			wm.set_shader_parameter("seed", randf() * 50.0)
			wm.set_shader_parameter("ring_r", loc.length() / dr)
			wm.set_shader_parameter("ang0", a0)
			wm.set_shader_parameter("spin_dir", 1.0)
			_scene_root().add_child(r)
			r.global_basis = Basis.IDENTITY.scaled(Vector3(dr * 2.0, 1.0, dr * 2.0))
			r.global_position = Vector3(disc_c.x, top + 0.003, disc_c.z)
			_splash.append([r, 0.0, 0.0])
	for e in _splash.duplicate():
		var r := e[0] as MeshInstance3D
		e[1] = float(e[1]) + dt
		var k := float(e[1]) / SPLASH_T
		if k >= 1.0:
			_splash.erase(e)
			r.queue_free()
			continue
		e[2] = minf(float(e[2]) + dt * absf(_crank_v) * R_OUT, TAU)
		(r.material_override as ShaderMaterial).set_shader_parameter("age", k)
		(r.material_override as ShaderMaterial).set_shader_parameter("run", e[2])

func _scene_root() -> Node3D:
	return _holder.get_parent() as Node3D

func _water_mat(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lap_water.gdshader")
	m.set_shader_parameter("mode", mode)
	return m

## the zone as it is now: the hotter the stone, the narrower
func _zone() -> float:
	return _zone_w * (1.0 - HEAT_ZONE * smoothstep(0.5, 0.97, _heat))

## a note is read, or about to come: nothing runs and nothing is ground
func _held() -> bool:
	return _note_due or Coach.up(self)

func _warm(dt: float) -> void:
	if _busy or _over or _choosing:
		_heat = move_toward(_heat, 0.0, dt * 2.6)
	elif _hot and not _held() and (Coach.off or auto >= 0.0 or Save.told("t_lapi_heat")):
		var was := _heat
		_heat += dt * _speed / HEAT_PASSES
		if was < 0.667 and _heat >= 0.667: Sfx.buzz(15)
		if _heat >= 1.0: _hit(true)
	if _heat_hold >= 0.0: _heat = _heat_hold
	_mat.set_shader_parameter("heat", _heat)

func _process(dt: float) -> void:
	if not _held(): _t += dt * _speed
	var u := fmod(_t, 2.0)
	_mark = u if u < 1.0 else 2.0 - u
	if _bar: _bar.queue_redraw()
	if _wheel: _wheel.rotation.y -= dt * 7.0
	# the ghost hand: turning the crank it leans on the handle; poked, it lets go and the wheel runs down
	_let_go -= dt
	_crank_v = move_toward(_crank_v, 0.0 if _let_go > 0.0 else CRANK_SPEED, dt * (1.4 if _let_go > 0.0 else 0.8))
	if _burn_t >= 0.0:
		_burn_t += dt
		if _burn_t > BURN_OUT + BURN_HOLD + BURN_IN: _burn_t = -1.0
		elif _burn_t < BURN_OUT + BURN_HOLD: _flare = maxf(_flare, 0.7)   # (the fire left alone burns high)
	_flare = move_toward(_flare, 0.0, dt * 0.9)
	if _study:
		# one shaft: the cabinet's wheel, with the water hand on it, turns everything here
		_crank_v = _study.room.wheel.speed
		_crank = _study.room.wheel.angle
	else: _crank += dt * _crank_v
	if _hum: _hum_turn()
	for k in _parts:
		var e: Array = _parts[k]
		(e[0] as Node3D).quaternion = Quaternion(e[1] as Vector3, _crank * float(e[2])) * (e[3] as Quaternion)
	for bm in _belt_mats: (bm as StandardMaterial3D).uv1_offset.x = -fposmod(_crank * BELT_TRAVEL, 1.0)
	if _hand: _drive_hand()
	_drip(dt)
	_stroke(dt)
	_warm(dt)
	if _swarf: _swarf.step(dt,_crank_v*R_OUT,_cam.global_position)
	_track_cut()
	# the painted disc turning: its glints and the slurry the stone leaves (lap_disc_fx)
	_spin_a += dt * 7.0
	_wet = move_toward(_wet, 0.15, dt * 0.06)
	for fx in _disc_fx:
		var sm := (fx as ColorRect).material as ShaderMaterial
		sm.set_shader_parameter("spin", _spin_a)
		sm.set_shader_parameter("wet", _wet)
	if _mat: _mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	if _choosing and not _dragging and _spin: _goal = (Quaternion(Vector3.UP, dt * 0.35) * _goal).normalized()
	# a chip shakes the scene; the bar flashes the colour of the last grade
	_shake = move_toward(_shake, 0.0, dt * 2.5)
	if _cam:
		_cam.h_offset = _rng.randf_range(-1, 1) * _shake * 0.011
		_cam.v_offset = _rng.randf_range(-1, 1) * _shake * 0.011
	_bar_flash = move_toward(_bar_flash, 0.0, dt * 3.0)
	var ak := 0.35 + 0.65 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if (_left.size() > 1 and not _over) else 0.0
	for ar in _arrows: ar.modulate.a = move_toward(ar.modulate.a, ak, dt * 4.0)
	if _diag: _diag.queue_redraw()
	_rays.queue_redraw()
	if _over:
		# the finished gem off the wheel: up, its table to the player, turning slowly, the rays behind it
		_final += dt
		var lift := smoothstep(0.0, 0.68, _final)
		var present := smoothstep(0.14, 0.84, _final)
		_holder.position = _lift_from.lerp(_stone_at + LIFT, lift)
		_holder.scale = Vector3.ONE * lerpf(1.0, _inspection_scale, present)
		var dst := Vector2(_vs().x * 0.5, (_vs().y - 246.0) * 0.5)
		_set_frame(float(FRAME_CUT[0]), _base_point(_holder.position), _inspection_from.lerp(dst, lift))
		if not _looked: _pose_t = _final
		elif not _pressed:
			_look_by(_look_v * dt)
			_look_v *= exp(-dt * 2.2)
		var tilt := 1.12 + 0.15 * sin(_pose_t * 1.53)
		var yaw := 0.34 * sin(_pose_t * 1.78)
		_goal = _look * Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, tilt) * Quaternion(Vector3.UP, sin(_pose_t * 1.07) * 0.56) * Quaternion((_fits[_cut].basis as Basis).inverse())
		if _film_mat: _slurry(dt,Vector2.ZERO)
		if _bgt and not _room: _bgt.modulate = Color.WHITE.lerp(Color("#75617b"), lift)
		_mat.set_shader_parameter("sweep", smoothstep(0.7,1.58,_final))
		_glints.queue_redraw()
	_light_work(dt)
	if auto >= 0.0 and not _busy and not _over and not _choosing:
		_auto_t += dt
		if _auto_t > 0.9 and _left.size() > 1 and _rng.randf() < 0.004:
			_swipe(1)
		var d := absf(_mark - _zone_c) / (_zone() * 0.5)
		if _auto_t > 0.6 and absf(d - _auto_at) < 0.08: _hit()

## the ghost hand on the crank: its grip goes round with the handle; the wrist leans into the stroke (pressing on the
## way down, trailing on the way up), the arm breathes; pulled back off the handle when poked, its fire flaring
func _drive_hand() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var f := 0.0
	var grip := CRANK_PIVOT + Quaternion(Vector3.RIGHT, _crank) * (_hand_rest - CRANK_PIVOT)
	var away := Vector3(0.05, 0.22, -0.5) * f + Vector3(0.0, 0.025 * sin(t * 2.1), 0.0)
	_hand.position = grip + away
	var lean := 0.12 * sin(_crank) * (_crank_v / CRANK_SPEED) + 0.04 * sin(t * 1.7)
	_hand.basis = _hand_b0 * Basis(Vector3.RIGHT, lean + 0.7 * f) * Basis(Vector3.FORWARD, 0.25 * f * sin(t * 9.0) * (1.0 - f) + 0.2 * f)
	var breath := 0.5 + 0.5 * sin(t * 2.6)
	if _hand_mat:
		_hand_mat.set_shader_parameter("power", 2.4 * (1.0 + 0.7 * _flare))
		_hand_mat.set_shader_parameter("gone", _gone())
	for e in _flames:
		var k := 1.0 + 0.08 * breath + 0.9 * _flare
		(e[0] as Node3D).scale = Vector3(1.0 + 0.4 * _flare, k, 1.0)
		(e[1] as ShaderMaterial).set_shader_parameter("power", float(e[2]) * (1.0 + 1.4 * _flare))

## how much of the hand is burnt away: up from the fingers (BURN_OUT), nothing but the fire (BURN_HOLD), back down
func _gone() -> float:
	if _burn_t < 0.0: return 0.0
	if _burn_t < BURN_OUT: return smoothstep(0.0, 1.0, _burn_t / BURN_OUT)
	if _burn_t < BURN_OUT + BURN_HOLD: return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (_burn_t - BURN_OUT - BURN_HOLD) / BURN_IN)

## is a screen point on the ghost arm (from its grip up to its fire)?
func _on_hand(pos: Vector2) -> bool:
	if not _hand or not _hand_tip or not _hand.is_visible_in_tree(): return false
	var a := _scr(_hand.global_position)
	var b := _scr(_hand_tip.global_position)
	var ab := b - a
	var k := clampf((pos - a).dot(ab) / maxf(ab.length_squared(), 1.0), 0.0, 1.0)
	return (a + ab * k).distance_to(pos) < 26.0

## poked, the ghost hand burns away into its fire — from the fingers up — the crank stands and the wheel runs down;
## a moment later it gathers again out of the fire, from the arm down to the fingers, takes the handle and cranks on
func _poke_hand() -> void:
	if _burn_t >= 0.0: return
	_burn_t = 0.0
	_let_go = BURN_OUT + BURN_HOLD + BURN_IN * 0.7
	_flare = 1.0
	Sfx.play("candle_gust")
	Sfx.play("candle_light")
	Sfx.buzz(25)

## a finger on the screen: a tap grinds; a drag turns the stone freely after the finger, and let go it settles on
## the facet still to cut (of the group) that faces the lap most
func _input_at(e: InputEvent) -> void:
	if _over:
		_look_at(e)
		return
	var down := false
	var up := false
	var pos := Vector2.ZERO
	var rel := Vector2.ZERO
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = (e as InputEventMouseButton).pressed
		up = not down
		pos = (e as InputEventMouseButton).position
	elif e is InputEventScreenTouch:
		down = (e as InputEventScreenTouch).pressed
		up = not down
		pos = (e as InputEventScreenTouch).position
	elif e is InputEventMouseMotion and _pressed:
		rel = (e as InputEventMouseMotion).relative
		pos = (e as InputEventMouseMotion).position
	elif e is InputEventScreenDrag:
		rel = (e as InputEventScreenDrag).relative
		pos = (e as InputEventScreenDrag).position
	if _arriving: return
	if down and _study and _study.touch(pos, _dens): 
		Sfx.buzz(6)
		return
	if down and _on_hand(pos):
		_poke_hand()
		return
	if down:
		_press = pos
		_pressed = true
		_dragging = false
		_cur0 = _cur
	elif up and _pressed:
		_pressed = false
		if _dragging:
			_dragging = false
			_settle()
		elif (pos - _press).length() < 16.0 and not _choosing:
			_hit()
	elif rel != Vector2.ZERO and _pressed and not _busy:
		if not _dragging and (pos - _press).length() >= 16.0: _dragging = true
		if _dragging: _turn(rel)

## the finished gem in the player's hand: a drag turns it any way, let go it runs on a little
func _look_at(e: InputEvent) -> void:
	if _final < 0.7: return
	if (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch:
		_pressed = e.pressed
		if _pressed: _look_v = Vector2.ZERO
		return
	var rel := Vector2.ZERO
	if e is InputEventMouseMotion and _pressed: rel = (e as InputEventMouseMotion).relative
	elif e is InputEventScreenDrag: rel = (e as InputEventScreenDrag).relative
	if rel == Vector2.ZERO: return
	_looked = true
	_look_by(rel)
	_look_v = _look_v.lerp(rel / maxf(get_process_delta_time(), 0.004), 0.4)

func _look_by(rel: Vector2) -> void:
	var b := _cam.global_transform.basis
	_look = (Quaternion(b.y.normalized(), rel.x * 0.012) * Quaternion(b.x.normalized(), rel.y * 0.012) * _look).normalized()

## the stone after the finger: round the screen's up for a sideways drag, round its right for an upright one
func _turn(rel: Vector2) -> void:
	var right := _cam.global_transform.basis.x
	var q := Quaternion(Vector3.UP, rel.x * 0.012) * Quaternion(right, rel.y * 0.012)
	_spin.quaternion = (q * _spin.quaternion).normalized()
	_goal = _spin.quaternion
	if _choosing: return
	# the facet nearest the lap now shows as the one to cut, while the finger is still on
	var n := _nearest(_left)
	if n != _cur:
		_cur = n
		_push_planes()
		Sfx.play("click")

func _settle() -> void:
	if _choosing: return
	_cur = _nearest(_left)
	_aim()
	# (the same facet as before the drag keeps its zone: turning the stone is no way to move the zone)
	if _cur != _cur0: _next_step()
	else: _push_planes()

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

func _extent(n: Vector3, limit: float) -> float:
	for p in _points: limit = maxf(limit, n.dot(p))
	return limit

func _hit(burnt := false) -> void:
	if _busy or _over or _held(): return
	_busy = true
	_auto_t = 0.0
	var d := 9.0 if burnt else absf(_mark - _zone_c) / (_zone() * 0.5)
	var score: float
	var deep := 0.0
	var chip := false
	if d <= PERFECT:
		score = 1.0
		_streak += 1
		Sfx.play("reveal", 2)
		Sfx.play("lap_grind")
		Sfx.buzz(25)
		_hitstop(0.07)
	elif d <= 1.0:
		score = 0.7 - 0.2 * (d - PERFECT) / (1.0 - PERFECT)
		deep = 0.025 * (d - PERFECT) / (1.0 - PERFECT)
		_streak = 0
		Sfx.play("lap_grind")
		Sfx.buzz(12)
	else:
		score = 0.15
		_streak = 0
		_chips += 1
		chip = true
		Sfx.play("lap_chip")
		Sfx.buzz(60)
		_shake = 1.0
		_chip_at.append(_facing(_g, _cur))
	_scores.append(score)
	_flow_l.text = ""
	if _flow > 0: _flow -= 1
	if _streak >= FLOW_AT and _flow == 0:
		_flow = FLOW_STEPS
		_streak = 0
		_flow_l.text = "FLOW ×%d" % _flow
	# the step's planes slide in from outside the stone; a Good one a hair deep; a chip takes a piece too
	var idx := []
	var from := []
	var to := []
	for p: Vector4 in _step_planes(_g, _cur):
		var q := p
		q.w -= deep
		var s0 := q
		s0.w = _extent(Vector3(q.x, q.y, q.z), q.w)
		_cuts.append([s0, 1])
		idx.append(_cuts.size() - 1)
		from.append(s0.w)
		to.append(q.w)
	if chip:
		var f := _facing(_g, _cur)
		var side := f.cross(Vector3(0.31, 0.77, 0.56)).normalized()
		var n := (f + side * _rng.randf_range(-0.9, 0.9) + f.cross(side) * _rng.randf_range(-0.9, 0.9)).normalized()
		var cw := _reach(n) - _rng.randf_range(0.05, 0.09)
		var start := _extent(n, cw)
		_cuts.append([Vector4(n.x, n.y, n.z, start), 2])
		idx.append(_cuts.size() - 1)
		from.append(start)
		to.append(cw)
	_reveal_age = 0.0
	_mat.set_shader_parameter("stroke_score", score)
	_mat.set_shader_parameter("polish", 0.0)
	_mat.set_shader_parameter("fresh", float(_rough.size() + _cuts.size() - idx.size()))
	_anim = {idx = idx, from = from, to = to, t = 0.0, last = -1.0}
	_stroke_q = _spin.quaternion
	_hit_mark = _mark
	_wet = minf(1.0, _wet + 0.22)
	_bar_flash = 1.0
	_bar_col = Color("#ffd36a") if score >= 1.0 else (Color("#9ff0a8") if not chip else Color("#ff7a5c"))
	_pop("Perfect" if score == 1.0 else (("Overheated" if burnt else "Chip") if chip else "Good"), _bar_col)
	if _chips_c: _chips_c.queue_redraw()
	_last_dir = _facing(_g, _cur)
	_done_n += 1
	_left.erase(_cur)
	_push_planes()
	if _chips >= _bears:
		await get_tree().create_timer(0.45).timeout
		_finish(true)
		return
	await get_tree().create_timer(0.42).timeout
	if _over: return
	if _left.is_empty():
		_start_group(_g + 1)
	else:
		_cur = _nearest(_left)
		_aim()
		_next_step()

func _quality() -> float:
	if _scores.is_empty(): return 1.0
	var s := 0.0
	for x in _scores: s += x
	return s / _scores.size()

## Press, grind, lift. Use the actual support point each frame, including
## while a sloping face is cutting away what used to be the lowest corner.
var _contact := Vector3.ZERO
var _contact_age := 10.0
var _reveal_age := 10.0
var _pressure := 0.0
var _hit_mark := 0.0
var _stroke_q := Quaternion.IDENTITY
var _burst := 0
# Points in the rotating disc frame. z is time since deposition, w is
# load. Sample by distance, keeping both edges of a rocking stroke.
var _slip := PackedVector4Array()
var _last_slip := Vector2.ZERO

func _slurry(dt: float, loc: Vector2) -> void:
	var angle := _crank*R_OUT
	for i in range(_slip.size()-1,-1,-1):
		var spot := _slip[i]
		spot.z += dt
		if spot.z > 1.65: _slip.remove_at(i)
		else: _slip[i] = spot
	if _pressure > 0.0:
		var patch := loc.rotated(-angle)
		if _last_slip == Vector2.ZERO: _last_slip = patch
		var distance := patch.distance_to(_last_slip)
		if distance >= 0.055 or _contact_age == 0.0:
			var n := clampi(ceili(distance/0.089),1,6)
			for j in n:
				var p := _last_slip.lerp(patch,float(j+1)/n)
				_slip.append(Vector4(p.x,p.y,0,_pressure))
			_last_slip = patch
		while _slip.size() > 36: _slip.remove_at(0)
	else:
		_last_slip = Vector2.ZERO
	_film_mat.set_shader_parameter("spin",angle)
	_film_mat.set_shader_parameter("deposits",_slip)
	_film_mat.set_shader_parameter("drop_count",_slip.size())

func _stroke(dt: float) -> void:
	if not _over and _reveal_age < 0.61:
		_reveal_age += dt
		var fast: bool = _scores.back() == 1.0
		_mat.set_shader_parameter("polish", smoothstep(0.27, 0.51 if fast else 0.56, _reveal_age))
	_contact_age += dt
	_pressure = 0.0
	var depth := 0.0
	var turn := _spin.quaternion.slerp(_goal, minf(1.0, dt * (24.0 if _looked else 7.0))).normalized()
	if not _anim.is_empty():
		_anim.t = minf(1.0, float(_anim.t) + dt / 0.4)
		var t: float = _anim.t
		depth = smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.74, 1.0, t))
		_pressure = smoothstep(0.23, 0.31, t) * (1.0 - smoothstep(0.69, 0.81, t))
		# Rock into the wheel, then roll back through the light.
		var aim := (_goal * _facing(_g, _cur)).normalized()
		var seat := smoothstep(0.15,0.4,t)*(1.0-smoothstep(0.49,0.78,t))
		var roll := lerpf(0.43,0.31,smoothstep(0.42,0.76,t))
		var press := Quaternion(aim,aim.slerp(Vector3.DOWN,lerpf(roll,1.0,seat))) * _goal
		turn = _stroke_q.slerp(_goal, smoothstep(0.0, 0.25, t)).slerp(press, depth)
		var k := smoothstep(0.22, 0.76, t)
		var idx: Array = _anim.idx
		for j in idx.size():
			var p: Vector4 = _cuts[idx[j]][0]
			p.w = lerpf(float(_anim.from[j]), float(_anim.to[j]), k)
			_cuts[idx[j]][0] = p
		if k != float(_anim.last):
			_reshape()
			_anim.last = k
		if t >= 1.0:
			_stock = _surface
			_anim = {}
	_spin.quaternion = turn.normalized()
	if _over: return
	var y := _stone_at.y + 0.006 * sin(Time.get_ticks_msec() * 0.003)
	if not _disc_node:
		_holder.position.y = y - DIP * depth
		return
	var top := _disc_node.global_position.y
	var down := _spin.basis.inverse() * Vector3.DOWN
	var reach := -INF
	var point := Vector3.ZERO
	for v in _points:
		var h := down.dot(v - CENTRE)
		if h > reach:
			reach = h
			point = v - CENTRE
	# When the face is flush, centre the spray over the contact patch.
	if depth > 0.99:
		point = Vector3.ZERO
		var n := 0
		for v in _points:
			if down.dot(v - CENTRE) >= reach - 0.003:
				point += v - CENTRE
				n += 1
		point /= maxi(1, n)
	var floor_y := top + reach * STONE_K
	_holder.position.y = lerpf(maxf(y, floor_y), floor_y, depth)
	var gap := _holder.position.y - floor_y
	var foot := _holder.position + _spin.basis * point * STONE_K
	_shade.global_position = _holder.position.lerp(foot, depth * 0.56)
	_shade.global_position.y = top + 0.002
	var size := STONE_K * (3.5 + gap * 6.0)
	_shade.scale = Vector3(size, 1.0, size * 0.9)
	(_shade.material_override as ShaderMaterial).set_shader_parameter("spin", _crank*2.6)
	(_shade.material_override as ShaderMaterial).set_shader_parameter("dark", 0.96 * clampf(1.0 - gap * 5.3, 0.38, 1.0))
	var patch := Vector2.ZERO
	if _pressure > 0.0:
		_contact = _holder.position + _spin.basis * point * STONE_K
		_contact.y = top + 0.001
		var loc := _contact - _disc_node.global_position
		patch = Vector2(loc.x,loc.z) / (MACHINE_K * DISC_R)
		_film_mat.set_shader_parameter("contact",patch)
		_film_mat.set_shader_parameter("strike", _scores.back())
		if _contact_age > 0.32:
			_contact_age = 0.0
			_burst = 0
			_mat.set_shader_parameter("impact", _gem.to_local(_contact))
		while _burst < 5 and _contact_age >= _burst * 0.041:
			_swarf.burst(_contact,_crank_v*R_OUT,_scores.back(),_burst,_done_n)
			_burst += 1
	_slurry(dt,patch)
	if not _scores.is_empty() and _scores.back() < 0.5:
		var crack := smoothstep(0.075,0.145,_reveal_age) * (1.0-smoothstep(0.25,0.44,_reveal_age))
		_mat.set_shader_parameter("shock",crack)
	_mat.set_shader_parameter("load_k",_pressure)
	_mat.set_shader_parameter("touch",_contact)
	_film_mat.set_shader_parameter("pressure", _pressure)

## Enamel inset with a rolled metal lip and slotted screws. Drawn with
## the normal UI material, including the line work on the gauge.
func _inset(bg: Color, rim: Color, radius: int, width := 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = rim
	st.set_border_width_all(width)
	st.set_corner_radius_all(radius)
	return st

# Normalised travel is identical on the two instruments. Use the same
# centre, width and perfect fraction as _hit, including the last frozen tap.
const ARC := 0.96
const GREEN := Color("#4bd99e")
const GOLD := Color("#ffda72")
const HOT := Color("#ff7a3c")

func _draw_bar() -> void:
	if _over: return
	var mark := _hit_mark if _busy else _mark
	if _ledger: _draw_rule(mark)
	else: _draw_dial(mark)

func _dial_angle(t: float) -> float:
	return -PI*0.5 + (2.0*t - 1.0)*ARC

func _draw_dial(mark: float) -> void:
	var radius := (_bar.size.x + 22.0)*0.572
	var c := Vector2(_bar.size.x*0.5, radius-5)
	var r := radius-33
	var lo := _dial_angle(0)
	var hi := _dial_angle(1)
	var angle := _dial_angle(_zone_c)
	var half := _zone()*ARC
	# Black enamel, a double bezel and the inner division marks.
	for band in [[0, 37, "#291909"], [0, 34, "#ae7541"], [0, 31, "#e4c28a"],
			[0, 29, "#0b1115"], [-11, 1, "#765333"], [12, 1, "#765333"]]:
		_bar.draw_arc(c, r+float(band[0]), lo-0.037, hi+0.037, 104, Color(band[2]), band[1], true)
	var zone := (GREEN.lightened(0.27) if _flow > 0 else GREEN).lerp(HOT, 0.55 * smoothstep(0.35, 0.95, _heat))
	# the heat: the dial's black enamel reddens from both ends and closes at the top
	if _heat > 0.01:
		var hc := Color("#8a2408").lerp(Color("#ff2a12"), smoothstep(0.5, 0.97, _heat))
		if _heat > 0.667: hc = hc.lightened(0.16 + 0.16 * sin(Time.get_ticks_msec() * 0.02))
		var reach := (hi - lo) * 0.5 * minf(_heat, 1.0)
		for k in 14:   # (its front fades out)
			var a0 := reach * k / 14.0
			var a1 := reach * (k + 1) / 14.0
			var al := 0.8 * smoothstep(0.0, 0.35, 1.0 - (k + 0.5) / 14.0)
			_bar.draw_arc(c, r, lo + a0, lo + a1, 6, Color(hc, al), 27, false)
			_bar.draw_arc(c, r, hi - a1, hi - a0, 6, Color(hc, al), 27, false)
	_bar.draw_arc(c, r, angle-half, angle+half, 36, zone.darkened(0.37), 25, true)
	_bar.draw_arc(c, r, angle-half, angle+half, 36, zone, 19, true)
	_bar.draw_arc(c, r+7, angle-half, angle+half, 36, zone.lightened(0.51), 2, true)
	var middle := half*PERFECT
	_bar.draw_arc(c, r, angle-middle, angle+middle, 20, GOLD, 26, true)
	_bar.draw_arc(c, r+5, angle-middle, angle+middle, 20, Color("#fff9d1"), 8, true)
	for i in 61:
		var a := _dial_angle(i/60.0)
		var unit := Vector2.from_angle(a)
		var inside := absf(a-angle) < half
		_bar.draw_line(c+unit*(r-12), c+unit*(r-12 + (9 if i%5 == 0 else 4)),
			Color("#343025") if inside else GILT, 1.4 if i%5 == 0 else 0.8, true)
		if i%10 == 0:
			_bar.draw_circle(c+unit*(r+7.5), 1.5, PAPER_INK if inside else GILT, true,-1,true)
	if _bar_flash > 0:
		_bar.draw_arc(c,r,lo,hi,84,Color(_bar_col,0.31*_bar_flash),26,true)
	var axis := Vector2.from_angle(_dial_angle(mark))
	var at := c + axis*r
	_pointer(at, axis, false)

func _draw_rule(mark: float) -> void:
	var h := _bar.size.y
	var length := h-34.0
	var y := h-17.0
	var top := y-length*(_zone_c+_zone()*0.5)
	var span := _zone()*length
	var c := Vector2(22, h*0.5)
	var glass := _inset(Color("#051a20eb"), Color("#aa7741"), 12)
	glass.shadow_color = Color("#00000087")
	glass.shadow_size = 4
	_bar.draw_style_box(glass,Rect2(8,4,28,h-8))
	_bar.draw_line(Vector2(22,y),Vector2(22,17),Color("#b6936488"),1,true)
	for k in [-1,1]:
		var end := c+Vector2(0,k*(h*0.5-9))
		_star(_bar,end,Vector2.DOWN,9,GILT)
		_bar.draw_circle(end,2,Color("#ffecc4"))
		var a := Vector2(22+k*11,16)
		_bar.draw_line(a,a+Vector2.DOWN*(h-32),GILT,0.8,true)
	var zone := (GREEN.lightened(0.27) if _flow > 0 else GREEN).lerp(HOT, 0.55 * smoothstep(0.35, 0.95, _heat))
	if _heat > 0.01:
		var hc := Color("#ffb347").lerp(Color("#ff3b1f"), smoothstep(0.35, 0.9, _heat))
		_bar.draw_rect(Rect2(3, y - length * minf(_heat, 1.0), 3, length * minf(_heat, 1.0)), hc)
	_bar.draw_rect(Rect2(10,top,24,span),zone.darkened(0.27))
	_bar.draw_rect(Rect2(11,top,22,span),zone)
	_bar.draw_rect(Rect2(10,top+span*(1-PERFECT)*0.5,24,span*PERFECT),GOLD)
	_bar.draw_rect(Rect2(10,top+span*0.5-1,24,2),Color("#fffce1"))
	for i in 41:
		var at := Vector2(32,y-i*length/40.0)
		var ink := PAPER_INK if at.y >= top and at.y <= top+span else GILT
		_bar.draw_line(at,at-Vector2(9 if i%5==0 else 4,0),ink,1,true)
	if _bar_flash > 0:
		_bar.draw_rect(Rect2(10,17,24,length),Color(_bar_col,0.42*_bar_flash))
	_pointer(Vector2(22,y-mark*length),Vector2.RIGHT,true)

func _pointer(at: Vector2, axis: Vector2, upright: bool) -> void:
	var side := axis.orthogonal()
	var needle := _bar_col if _busy else Color("#ffedb7")
	_bar.draw_line(at-axis*19,at+axis*19,Color("#250f05"),4.0,true)
	_bar.draw_line(at-axis*20,at+axis*20,Color.WHITE,1.65,true)
	for dir in [-1,1]:
		var d := axis*float(dir)
		var point := at+d*6
		var heel := at+d*(21 if upright else 25)
		var tail := at+d*(28 if upright else 30)
		var edge := PackedVector2Array([point,heel+side*7,tail,heel-side*7,point])
		_bar.draw_colored_polygon(edge.slice(0,4),needle)
		_bar.draw_colored_polygon(PackedVector2Array([point,heel+side*7,tail]),needle.darkened(0.37))
		_bar.draw_polyline(edge,Color("#43200f"),1.4,true)
		_bar.draw_line(point,tail,Color("#fffaeb"),1,true)

func _draw_chips() -> void:
	if _over: return
	_chips_c.draw_string(UI.body, Vector2(4.0 - 9.0 * (_bears - CHIPS),16), "Chips", HORIZONTAL_ALIGNMENT_CENTER, 43, 13, _ink())
	for i in _bears:
		var c := Vector2(62.0 + i * 21.0 - (_bears - CHIPS) * (9.0 + i * 1.5), 11)
		var lost := i < _chips
		if _ledger:
			var shape := PackedVector2Array([c+Vector2.UP*8,c+Vector2.RIGHT*6,c+Vector2.DOWN*8,c+Vector2.LEFT*6])
			if lost: _chips_c.draw_colored_polygon(shape, RUSSET)
			_chips_c.draw_polyline(shape+PackedVector2Array([shape[0]]),RUSSET,1.3,true)
			if lost:
				_chips_c.draw_line(c+Vector2(-6,8),c+Vector2(6,-8),RUSSET,2.1,true)
			continue
		var edge := Color("#fd7450") if lost else _ink(true)
		_chips_c.draw_circle(c,7,Color("#a8311a") if lost else Color("#102229"),true,-1,true)
		_chips_c.draw_arc(c,7,0,TAU,32,edge,1.2,true)
		if lost:
			_chips_c.draw_polyline(PackedVector2Array([c+Vector2(2,-7), c+Vector2(-2,0), c+Vector2(2,0), c+Vector2(-3,7)]),
				Color("#fff1da"),1.55,true)
		else:
			_chips_c.draw_circle(c,2,Color("#dac8a175"),true,-1,true)

func _gem_col() -> Color:
	if not _mat: return Color.WHITE
	return (_mat.get_shader_parameter("body") as Color).linear_to_srgb()

# ---------------------------------------------------------------- the facet map

## the facet map of the chosen cut: each plane's face in the gem's own space, seen from above (the crown) or below
## (the pavilion); the girdle a band round the crown's — {plane: [side, PackedVector2Array polygon or its angle]}
var _map_cache := {}
var _map_k := 1.0
func _map() -> Dictionary:
	if not _map_cache.is_empty(): return _map_cache
	var reach := 0.01
	for f: PackedVector3Array in _local_faces:
		for p in f: reach = maxf(reach, Vector2(p.x, p.z).length())
	_map_k = 1.0 / reach
	for i in _local_faces.size():
		var f: PackedVector3Array = _local_faces[i]
		if f.size() < 3: continue
		var c := Vector3.ZERO
		for q in f: c += q
		c /= f.size()
		var n := (f[1] - f[0]).cross(f[2] - f[0]).normalized()
		if n.dot(c - Vector3(0, -0.27, 0)) < 0: n = -n
		var side := 0 if n.y > 0.08 else (1 if n.y < -0.08 else 2)
		var poly := PackedVector2Array()
		for q in f: poly.append(Vector2(q.x, q.z if side != 1 else -q.z) * _map_k)
		_map_cache[i] = [side, poly]
	return _map_cache

func _plane_state() -> Dictionary:
	var st := {}
	if _choosing: return st
	for g in _groups.size():
		for si in (_groups[g][1] as Array).size():
			var done := g < _g or (g == _g and not (si in _left))
			var cur := g == _g and si == _cur and not _over and not _busy
			for p in (_groups[g][1][si] as Array):
				st[int(p)] = 2 if cur else (1 if (done or _over) else 0)
	return st

func _map_color(state: int, plane: int, gem: Color, pulse: float) -> Color:
	if _ledger:
		if state == 0: return Color("#e1c595")
		if state == 2: return Color("#dc5928").lerp(Color("#ffed9d"), pulse)
		return gem.darkened(0.39).lerp(gem.lightened(0.28), sin(plane * 13.31) * 0.5 + 0.5)
	if state == 0: return Color("#292930")
	if state == 1: return gem.darkened(0.24).lerp(gem.lightened(0.42), sin(plane * 13.31) * 0.5 + 0.5)
	return Color("#ffb444").lerp(Color.WHITE, pulse)

func _draw_diag() -> void:
	var st := _plane_state()
	var r := 30.0 if _ledger else 28.0
	var centres := [Vector2(42, 34), Vector2(258, 34)]
	var cy := -1 if _ledger else -24
	_diag.draw_string(UI.display, Vector2(76, cy), String(GemCuts.info(_cut)[1]), HORIZONTAL_ALIGNMENT_CENTER, 148, 12, _ink(true))
	var gem := _gem_col()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	for c in centres:
		if _ledger:
			for dir in [Vector2.RIGHT, Vector2.DOWN]:
				_diag.draw_line(c-dir*41,c+dir*41,Color("#8237139e"),0.84,true)
			_diag.draw_arc(c,r+5,0,TAU,60,Color("#67331c8e"),0.9,true)
			continue
		_diag.draw_circle(c, r + 4, Color("#061517"))
		_diag.draw_arc(c, r + 5, 0, TAU, 56, Color("#805f3d"), 1.0, true)
		for j in 24:
			var dir := Vector2.from_angle(j*TAU/24.0)
			_diag.draw_line(c + dir*(r+2),c + dir*(r+4),Color("#bd965c"),0.9,true)
		if _done_n:
			_diag.draw_arc(c, r + 5, -PI * 0.5, -PI * 0.5 + TAU * _done_n / maxf(_total, 1), 56, GILT, 2.2, true)
	var m := _map()
	for pl in m:
		var side: int = m[pl][0]
		var tris: PackedVector2Array = m[pl][1]
		var s: int = st.get(int(pl), 0)
		if side != 2 and tris.size() >= 3:
			var poly := PackedVector2Array()
			for q in tris: poly.append(centres[side] + q * r)
			var colp := _map_color(s, pl, gem, pulse)
			if Geometry2D.triangulate_polygon(poly).is_empty(): continue
			_diag.draw_colored_polygon(poly, colp)
			_diag.draw_polyline(poly + PackedVector2Array([poly[0]]), Color("#402a20c7") if _ledger else Color(0.7, 0.55, 0.3, 0.45), 1.0, true)
			continue
		var col := _map_color(s, pl, gem, pulse)
		if side == 2:
			# the girdle: a band round the crown's map
			var band := PackedVector2Array()
			for q in tris: band.append(centres[0] + q * r)
			if band.size() >= 2: _diag.draw_polyline(band, col, 3.0, true)
			continue
	# where chips flew: red marks
	for f: Vector3 in _chip_at:
		var side := 0 if f.y >= 0.0 else 1
		var fl := (_fits[_cut].basis as Basis).inverse() * f
		side = 0 if fl.y >= 0.0 else 1
		var p := Vector2(fl.x, fl.z if side == 0 else -fl.z)
		if p.length() > 0.01: p = p.normalized() * 0.8
		_diag.draw_circle(centres[side] + p * r, 3.0, Color(1.0, 0.35, 0.25))
	for k in 2:
		_diag.draw_string(UI.body, centres[k] + Vector2(-30, r + 17), "crown" if k == 0 else "pavilion", HORIZONTAL_ALIGNMENT_CENTER, 60, 11, _ink())

# ---------------------------------------------------------------- juice

## a grade's word flies up from the stone
func _pop(t: String, col: Color) -> void:
	var at := _scr(_holder.position)
	var notice := t.length() > 10
	var l := Kit.label(t, 16 if notice else (23 if _ledger else 34), UI.display, col)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(200, 40)
	l.position = Vector2(_vs().x*0.5 - 100 if notice else at.x - 100, maxf(150.0, at.y - 135.0))
	l.pivot_offset = Vector2(100, 20)
	l.scale = Vector2.ONE * 0.86
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(l, "position:y", l.position.y - 24, 0.52)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)

## the world stops for a blink on a clean cut
func _hitstop(sec: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(sec, true, false, true).timeout
	Engine.time_scale = 1.0

## the wheel sings lower under the stone pressed to it, and falls silent when the drive stops
func _hum_turn() -> void:
	var k := clampf(_crank_v / CRANK_SPEED, 0.0, 1.0)
	_hum.pitch_scale = lerpf(0.55, 1.0, k) * (1.0 - 0.07 * _pressure) * (1.0 + 0.16 * _heat)
	if not _hum_out: _hum.volume_db = HUM_DB + linear_to_db(maxf(0.001, smoothstep(0.0, 0.7, k)))

func _hum_start() -> void:
	if Save.d.get("mute", false): return
	var st: AudioStream = load("res://assets/audio/sfx/lap_run.ogg")
	if st is AudioStreamOggVorbis: (st as AudioStreamOggVorbis).loop = true
	_hum = AudioStreamPlayer.new()
	_hum.stream = st
	_hum.volume_db = -60.0
	add_child(_hum)
	_hum.play()

## ✕: pressed twice, the cut stops there — the gem is finished as it is (leaving is no way to undo a chip)
func _close_pressed() -> void:
	if _over: return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _quit_at < 2.5:
		_finish(true)
		return
	_quit_at = now
	_pop("Tap ✕ again to stop", Kit.CREAM)

# Motes in the light behind the lap. Keep their clock separate from
# the timing gauge, whose speed varies by stone and streak.
func _draw_air() -> void:
	var vs := _vs()
	var focus := smoothstep(1.0, float(FRAME_CUT[0]), _zoom)
	var span := lerpf(vs.y - TRAY_OPEN, vs.y * 0.88, focus)
	var source := Vector2(vs.x * (0.87 if _alpine else 0.25), span * (0.18 if _alpine else 0.34))
	if _vault:
		# Project a band of dust between the chimney and the worktop.
		# Dust near the rim moves faster than that along the shelves.
		for i in 58:
			var age := fposmod(_elapsed*(0.058+0.009*(i%5))+i*0.618, 1.0)
			var travel := fposmod(i*0.427 + age*0.11, 1.0)
			var at := Vault.WICK + Vector3(travel*1.17,0.11*sin(i*1.72)+age*0.23-0.21*travel,0.72*fposmod(i*0.81,1.0))
			var p := _scr(at + Vector3(0.027*sin(i+6.0*age),0,0))
			var k := sin(PI*age) * (0.54+0.46*sin(_elapsed*2.7+i*1.6))
			var hue := Color("#ffc368")
			if i%4 == 0:
				_rays.draw_texture_rect(FxLayer.puff(),Rect2(p-Vector2.ONE*6,Vector2.ONE*12),false,Color(hue,k*0.54))
			_rays.draw_circle(p,0.49+k*0.84,Color(hue,k*0.78),true,-1.0,true)
		return
	var hue := Color("#fff9d8") if _alpine else Color("#ffb951")
	if _grotto: hue = Color("#56ffef")
	for i in 29:
		var age := fposmod(_elapsed * (0.07 + (i % 5) * 0.011) + i * 0.619, 1.0)
		var dist := fposmod(i*0.4283 + age * 0.12, 1.0)
		var p := source + Vector2(vs.x * dist * (-1 if _alpine else 1), span * 0.32 * dist)
		p += Vector2(9.0*sin(i + age*6.0), 55*sin(i*1.72) - 70*age)
		var shine := sin(PI*age) * (0.55 + 0.45*sin(_elapsed*2.7 + i*1.6))
		if i % 4 == 0:
			_rays.draw_texture_rect(FxLayer.puff(), Rect2(p - Vector2.ONE*6, Vector2.ONE*12), false, Color(hue, shine*0.45))
		_rays.draw_circle(p, 0.62 + 0.7*shine, Color(hue, shine*0.75), true, -1.0, true)

# Two armillary rings catch the returning sun. All their lines are
# behind the real mesh, including on incomplete and asymmetric cuts.
func _draw_orbits(c: Vector2, k: float) -> void:
	var radius := minf(_vs().x*0.395, (_vs().y-462.0)*0.41) * k
	var accent := Color("#ffd688")
	var arc := smoothstep(0.52, 1.45, _final)
	if arc < 0.01: return
	for ring in 2:
		var a := PI*ring - PI*0.5 - 0.14*_final
		_rays.draw_arc(c,radius + ring*6,a,a + TAU*arc,112,Color(accent,0.46*arc),1.1,true)
		var axis := Vector2.from_angle(0.41 - 0.84*ring + 0.09*_final)
		var path := PackedVector2Array()
		for n in 97:
			var u := TAU*n/96.0
			path.append(c + radius*(1.55*cos(u)*axis + 0.48*sin(u)*axis.orthogonal()))
		_rays.draw_polyline(path,Color("#88dcff",0.46*arc),1.2,true)
	for j in 48:
		var d := Vector2.from_angle(j*TAU/48.0 + _final*0.13)
		var p := c + d*(radius+3.0)
		_rays.draw_line(p - d*1.5, p + d*(8 if j%4 == 0 else 1.5),Color(accent,0.54*arc),1.1,true)
		if j%12 == 0:
			_star(_rays,p,d,12.0*arc,Color(accent,arc))
	var sun := c + Vector2.from_angle(-2.9 + _final*0.53)*radius
	_rays.draw_texture_rect(FxLayer.puff(), Rect2(sun-Vector2.ONE*32,Vector2.ONE*64),false,Color(accent,arc*0.52))
	_star(_rays,sun,Vector2.from_angle(0.11),16.0*arc,Color("#fff5d5",arc*0.80))

func _draw_rays() -> void:
	if not _over:
		if _room and not _study: _draw_air()
		return
	var c := _scr(_holder.position)
	var k := smoothstep(0.08, 0.87, _final)
	if k < 0.01: return
	var gem := _gem_col().lightened(0.38)
	var burst := exp(-18.0*pow(_final - 0.94, 2.0))
	var spread := (512.0 + burst*124.0) * k
	if _alpine:
		_draw_orbits(c, k)
	elif _grotto:
		# Flecks of mineral light rise from the rim into the crevasse.
		for i in 23:
			var u := fposmod(_final*0.27 + i*0.38197, 1.0)
			var axis := Vector2.from_angle(i*2.4 + _final*0.07)
			var p := c + axis*(114.0 + u*102.0 + 22*burst) - Vector2(0, 42*u)
			var hue := gem.lerp(Color("#33ffe5"),0.6 + 0.4*sin(i))
			var light := sin(PI*u)*k
			var d := Vector2.from_angle(i + u)*lerpf(4,13,light)
			var side := d.orthogonal()*0.32
			_rays.draw_texture_rect(FxLayer.puff(), Rect2(p - Vector2.ONE*21, Vector2.ONE*42), false, Color(hue,light*0.38))
			_rays.draw_polygon(PackedVector2Array([p-d,p+side,p+d,p-side]),
				PackedColorArray([Color(hue,0),Color(hue,light*0.44),Color(hue,light*0.86),Color(hue,0)]))
	else:
		# The lamp dies back and the stone casts fans of coloured light.
		for i in 7:
			var a := i*TAU/7.0 + sin(_final*1.5 + i)*0.31
			var axis := Vector2.from_angle(a)
			var d := axis*lerpf(228.0,360.0,burst)
			var side := axis.orthogonal()*(11.0 + 8.0*sin(i*2.0 + _final))
			var hue := gem.lerp(Color("#ffb861"),0.5 + 0.5*sin(i*2.4))
			var peak := c + axis*113.0
			_rays.draw_polygon(PackedVector2Array([c,peak+side,c+d+side*2, c+d-side,peak-side]),
				PackedColorArray([Color(hue,0),Color(hue,k*0.38),Color(hue,0),Color(hue,0),Color(hue,k*0.06)]))
	_rays.draw_texture_rect(FxLayer.puff(), Rect2(c-Vector2.ONE*179,Vector2.ONE*358), false, Color(gem,0.44*k + 0.48*burst))
	_rays.draw_texture_rect(FxLayer.puff(), Rect2(c - Vector2.ONE * spread/2, Vector2.ONE * spread), false, Color(gem, 0.62*k))
	for i in 23:
		var a := i * TAU / 23.0 + _final * 0.072 + 0.12 * sin(i * 42.0)
		var d := Vector2.from_angle(a) * (219.0 + 74.0 * sin(i*0.98))
		var w := d.orthogonal() * (0.012 + 0.07 * absf(sin(i * 35.0)))
		var alpha := (0.082 + 0.045 * sin(i * 3.2 + _final * 1.8)) * k
		var col := Color(gem, alpha)
		_rays.draw_polygon(PackedVector2Array([c, c+d-w, c+d+w]),
			PackedColorArray([col, Color(gem,0), Color(gem,0)]))

func _star(node: Control, at: Vector2, axis: Vector2, radius: float, color: Color) -> void:
	if radius < 0.8: return
	var size := Vector2.ONE * radius * 2.4
	node.draw_texture_rect(FxLayer.puff(), Rect2(at - size*0.5,size),false,Color(color,color.a*0.56))
	for vec: Vector2 in [axis,axis.orthogonal()*0.76]:
		var d := vec * radius
		var w := d.orthogonal() * 0.087
		node.draw_colored_polygon(PackedVector2Array([at-d,at-w,at+d,at+w]),color)

func _draw_glints() -> void:
	if not _over or _final < 0.55: return
	var c := _scr(_holder.position)
	var k := smoothstep(0.55,0.98,_final)
	var gold := Color("#ffe4a0")
	# Motes lifting out of the cone of light.
	for i in (22 if _alpine else 55):
		var u := fposmod(_final * 0.34 + 0.619*i, 1.0)
		var a := i * 2.4 + u*0.31
		var p := c + Vector2.from_angle(a)*(132.0 + u*68.0 + 14.0*sin(i*2.7)) - Vector2(0, u*23)
		var shine := k * sin(u*PI) * (0.44 + 0.36*sin(_final*4.2 + i*11.4))
		if not _alpine and i%6 == 0:
			_star(_glints, p, Vector2.from_angle(a), 10*shine, Color(gold,shine))
		_glints.draw_circle(p,0.72+0.81*shine,Color(gold,shine),true,-1.0,true)
	# Select the supporting vertex of each glint in screen space.
	var dirs := [Vector2(-0.74,-0.67),Vector2(0.92,-0.39),Vector2(0.33,0.94)]
	var box := _gem.global_transform
	for i in 3:
		var shine := k*pow(maxf(0.0,cos((_final-0.98)*3.1-i*2.094)),4.0)
		if shine < 0.05: continue
		var dir: Vector2 = dirs[i]
		var local := box.basis.transposed() * (_cam.global_basis * Vector3(dir.x,-dir.y,0))
		var pt := Vector3.ZERO
		var best := -INF
		for point in _points:
			var d := point.dot(local)
			if d > best:
				best = d
				pt = point
		var at := _scr(box * pt)
		_star(_glints, at, Vector2.from_angle(-0.22+0.13*sin(_final*2.5)), 6.0 + 26.0*shine, Color(1,0.96,0.8,shine))


# ---------------------------------------------------------------- teaching

func _coach_tap() -> void:
	if auto >= 0.0 or Coach.off or Save.told("t_lapi_tap"): return
	_note_due = true
	await get_tree().create_timer(0.8).timeout
	_note_due = false
	if not is_inside_tree() or _over: return
	var scale_rect := _bar.get_global_transform() * Rect2(Vector2.ZERO, _bar.size)
	Coach.note(self, "t_lapi_tap", "Tap when the needle is in the green: the wheel grinds the glowing facet. Gold middle — Perfect.", scale_rect.grow(8), 31, null, true)

func _coach_heat() -> void:
	if auto >= 0.0 or not _hot: return
	var scale_rect := _bar.get_global_transform() * Rect2(Vector2.ZERO, _bar.size)
	Coach.note(self, "t_lapi_heat", "The wheel heats the stone. Don't wait: every pass the green gets narrower, and an overheated stone chips.", scale_rect.grow(8), 31, null, true)

func _coach_swipe() -> void:
	if auto >= 0.0: return
	var vs := _root.get_viewport_rect().size
	Coach.note(self, "t_lapi_swipe", "Swipe to turn the stone: cut the facets in any order. The one opposite the last is easier.", Rect2(0, vs.y * 0.2, vs.x, vs.y * 0.4), 31, null, true)

func _grade(q: float) -> String:
	for g in GRADES:
		var need := S_SHORT if g[1] == "S" and _total < 9 else float(g[0])
		if q >= need: return String(g[1])
	return "D"

func _finish(cracked: bool) -> void:
	if _over: return
	if not _anim.is_empty():
		for j in _anim.idx.size():
			_cuts[_anim.idx[j]][0].w = _anim.to[j]
		_anim.clear()
	_mat.set_shader_parameter("polish", 1.0)
	_mat.set_shader_parameter("load_k",0.0)
	_mat.set_shader_parameter("shock",0.0)
	_inspection_from = _scr(_holder.position)
	_lift_from = _holder.position
	_over = true
	if _choosing:
		_choosing = false
		for control in _choose_ui: control.hide()
		_catalog.queue_free()
		_group_l.show()
		_flow_l.show()
	if _shade: _shade.hide()
	if _film_mat:
		_film_mat.set_shader_parameter("pressure", 0.0)
	_busy = true
	var q := _quality()
	if cracked:
		var left := _total - _scores.size()
		q = (q * _scores.size() + 0.25 * left) / _total
	var g := _grade(q)
	# (a prototype's numbers, not tuned: D ~ as it was or less, C ~x1.3, B ~x1.9, A ~x2.6, S ~x3.3; a cracked stone x0.75)
	var mult := (0.6 + 2.9 * pow(q, 1.6)) * (0.75 if cracked else 1.0) * float(GemCuts.info(_cut)[3])
	var old := int(stone.value)
	stone.cut = _cut
	# (how the gem sits in the rough: the card turns it back table up)
	var fb: Basis = _fits[_cut].basis
	stone.cut_b = [fb.x.x, fb.x.y, fb.x.z, fb.y.x, fb.y.y, fb.y.z, fb.z.x, fb.z.y, fb.z.z]
	stone.cq = snappedf(q, 0.01)
	stone.grade = g
	stone.value = roundi(float(old) * mult)
	# the gem as it came off the wheel: every plane cut (a Good one a hair deep, the chips), so its card shows this
	# very stone — a cracked one rough where the wheel never got (SpecGem.build)
	var fs := []
	for c in _cuts:
		var p: Vector4 = c[0]
		fs.append([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001), snappedf(p.w, 0.0001), int(c[1])])
	# Use the same rounded planes for the final inspection and later card.
	stone.facets = fs
	for i in fs.size():
		var f: Array = fs[i]
		_cuts[i][0] = Vector4(f[0], f[1], f[2], f[3])
	_stock.clear()
	_surface.clear()
	_reshape()
	var radius := 0.01
	for p in _points: radius = maxf(radius, p.distance_to(CENTRE))
	var anchor := _stone_at + LIFT
	var depth := (anchor - CAM_POS).dot((CAM_AT - CAM_POS).normalized())
	var unit := _vs().y * 0.5 * STONE_K / (depth * tan(deg_to_rad(25.0)))
	_inspection_scale = minf(_vs().x * 0.335, (_vs().y - 462.0) * 0.35) / (radius * unit * float(FRAME_CUT[0]))
	# its colour as it was on the wheel (the card draws the same stone, not the specimen's own tint)
	var bc: Color = _mat.get_shader_parameter("body")
	stone.gem_col = [snappedf(bc.r, 0.001), snappedf(bc.g, 0.001), snappedf(bc.b, 0.001), int("zoned" in stone.get("traits", []))]
	var dye := Color(stone.gem_col[0], stone.gem_col[1], stone.gem_col[2])
	_mat.set_shader_parameter("body", dye)
	_mat.set_shader_parameter("display", 1.0)
	if stone.gem_col[3]: _mat.set_shader_parameter("body2", SpecMat.offset_hsl(dye, 0.33, 0.0, 0.05))
	# what is left of the specimen's weight: a gem, in carats (a few percent of the rough; less if it cracked)
	stone.ct = _carats(_cut, q, cracked)
	# its chips show in its condition too
	var integ := int(stone.get("integ", 100))
	integ = mini(integ, 100 - 13 * _chips)
	if cracked: integ = mini(integ, 45)
	stone.integ = integ
	Save.persist()
	_push_planes()
	var tw := create_tween()
	tw.tween_method(func(k: float): if _mat: _mat.set_shader_parameter("flash", k), 0.21, 0.0, 0.31)
	# done: the gem rises and turns its table to the player (_process), rays behind it
	for n in _holder.get_children():
		if n != _spin: (n as Node3D).visible = false
	if _hum:
		var ht := create_tween()
		_hum_out = true
		ht.tween_property(_hum, "volume_db", -60.0, 1.2)
	Sfx.play("reveal", 4 if g == "S" else 3 if g == "A" else 1)
	Sfx.buzz(120)
	_bar.visible = false
	_chips_c.visible = false
	_diag.hide()
	var pull := create_tween().set_parallel()
	if not _ledger: pull.tween_method(_arch, 1.0, 0.0, 0.34)
	pull.tween_property(_drawer,"position:y",_vs().y - TRAY_RESULT,0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flow_l.text = ""
	_hint.hide()
	_group_l.text = "Stone cracked" if cracked else "%s cut" % GemCuts.info(_cut)[1]
	_show_appraisal(g, old, pull)

func _draw_grade(seal: Control, grade: String) -> void:
	var c := seal.size * 0.5
	var ink := Color("#972e1c") if _ledger else Color(GRADE_COL[grade])
	if not _ledger:
		seal.draw_circle(c,43,Color("#051318"),true,-1,true)
		for i in 64:
			var dir := Vector2.from_angle(TAU*i/64)
			seal.draw_line(c+dir*40,c+dir*46,Color(ink,0.42),0.7,true)
		for i in 16:
			var d := Vector2.from_angle(TAU*i/16)
			var n := d.orthogonal()
			var peak := c + d*(54 if i%2 == 0 else 46)
			var base := c + d*37
			var tint := ink.lerp(Color("#fff2c9"), 0.46+0.38*d.dot(Vector2(-0.75,-0.65)))
			seal.draw_colored_polygon(PackedVector2Array([peak,base+n*8,base]),tint)
			seal.draw_colored_polygon(PackedVector2Array([peak,base,base-n*8]),ink.darkened(0.48))
	else:
		seal.draw_arc(c,49,0,TAU,92,ink,2.4,true)
		seal.draw_arc(c,45,0,TAU,92,ink,0.9,true)
		for i in 50:
			var a := Vector2.from_angle(TAU*i/50)
			seal.draw_line(c+a*40,c+a*44,ink,0.9,true)
	for r in [35,38]:
		seal.draw_arc(c,r,0,TAU,96,ink,1.2,true)
	seal.draw_string(UI.body_bold, Vector2(0,37),"Grade",HORIZONTAL_ALIGNMENT_CENTER,seal.size.x,UI.TINY,ink)
	seal.draw_string(UI.display, Vector2(0,78),grade,HORIZONTAL_ALIGNMENT_CENTER,seal.size.x,48,ink)

func _draw_appraisal(page: Control, perfect: int) -> void:
	var w := page.size.x
	if _ledger:
		for y in [78, 206]:
			page.draw_line(Vector2(24,y),Vector2(w-24,y),RUSSET,1.1,true)
		var tally := [perfect, _scores.size()-perfect-_chips, _chips]
		for i in 3:
			var y := 115 + i*32
			page.draw_string(UI.body,Vector2(w*0.46,y),["Perfect","Good","Chips"][i],HORIZONTAL_ALIGNMENT_LEFT,110,UI.TEXT,PAPER_INK)
			page.draw_string(UI.figure,Vector2(w-99,y),str(tally[i]),HORIZONTAL_ALIGNMENT_RIGHT,56,UI.FIGURE,PAPER_INK)
			if i != 2: page.draw_line(Vector2(w*0.46,y+8),Vector2(w-41,y+8),Color(RUSSET,0.42),0.9,true)
		return
	var c := Vector2(w*0.5,79)
	for sign_x in [-1,1]:
		var arm: Vector2 = Vector2.RIGHT * sign_x
		for i in 3:
			var p := c + Vector2(0,(i-1)*5)
			page.draw_line(p + arm * 65, p + arm * (140 if i == 1 else 112),Color("#8d7048"),1.0,true)
		_star(page,c+arm*125,arm,7,GILT)
	var line := "%d perfect    ·    %d good    ·    %d %s" % [perfect, _scores.size()-perfect-_chips, _chips, "chip" if _chips == 1 else "chips"]
	page.draw_string(UI.body,Vector2(0,211),line,HORIZONTAL_ALIGNMENT_CENTER,w,UI.TEXT,Kit.CREAM)

func _show_appraisal(g: String, old: int, pull: Tween) -> void:
	var vs := _vs()
	var y := vs.y - TRAY_RESULT
	_step_l.hide()
	_group_l.position.y = y + (19 if _ledger else 135)
	_group_l.add_theme_font_override("font",UI.display)
	_group_l.add_theme_font_size_override("font_size",UI.NAME)
	_group_l.size.y = 33
	_flow_l.position.y = y + (50 if _ledger else 170)
	_flow_l.add_theme_color_override("font_color", _ink())
	_flow_l.add_theme_constant_override("outline_size",0)
	_flow_l.text = "%s ct   ·   %s" % [str(float(stone.ct)),String(Stones.condition(int(stone.integ))[1])]
	var page := Control.new()
	page.draw.connect(_draw_appraisal.bind(page,_scores.count(1.0)))
	page.position.y = y
	page.size = Vector2(vs.x,TRAY_RESULT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(page)
	var seal := Control.new()
	seal.size = Vector2(110,110)
	seal.pivot_offset = seal.size*0.5
	seal.position = Vector2(vs.x*(0.253 if _ledger else 0.5), y+(142 if _ledger else 79))-seal.pivot_offset
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.draw.connect(_draw_grade.bind(seal,g))
	seal.scale = Vector2.ONE*(1.28 if _ledger else 1.14)
	seal.rotation = -0.38
	seal.modulate.a = 0.0
	_root.add_child(seal)
	var val := _engraved(y + 221,21,true)
	val.add_theme_font_override("font",UI.figure)
	val.text = UI.coins(old)
	for element: Control in [page,_group_l,_flow_l,val]:
		element.modulate.a = 0.0
		var lag := 0.63 if element == _group_l and not _ledger else 0.35
		pull.tween_property(element,"modulate:a",1.0,0.29).set_delay(lag)
	await get_tree().create_timer(0.5).timeout
	var stw := seal.create_tween().set_parallel()
	stw.tween_property(seal, "modulate:a", 1.0, 0.1)
	stw.tween_property(seal, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	stw.tween_property(seal, "rotation", -0.14 if _ledger else 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await stw.finished
	Sfx.play("build")
	Sfx.buzz(40)
	_shake = 0.5
	var gleam := seal.create_tween()
	gleam.tween_property(seal,"scale",Vector2.ONE*0.94,0.062)
	gleam.tween_property(seal,"scale",Vector2.ONE,0.12).set_trans(Tween.TRANS_BACK)
	# the price runs up (or down) to what it is now
	var now := int(stone.value)
	var vt := create_tween()
	vt.tween_method(func(v: float): if is_instance_valid(val): val.text = "%s  →  %s" % [UI.coins(old), UI.coins(roundi(v))], float(old), float(now), 1.0)
	Sfx.play("coin")
	var b := _action("View stone", func():
		if _arriving: return
		if _cabinet and _study:
			_arriving = true
			set_process(false)
			var back := create_tween().set_parallel()
			for child in _root.get_children():
				if child is Control and child != _bgt:
					back.tween_property(child, "modulate:a", 0.0, .18)
			back.tween_property(_room, "shader_parameter/reveal", 0.0, .25)
			back.tween_property(_study, "arrive", 0.0, .9).set_delay(.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			await back.finished
			_cabinet._shade.show()
		done.emit(true)
		queue_free())
	if auto >= 0.0:
		await get_tree().create_timer(3.0).timeout
		# (test key lapi_look: a finger turns the finished gem)
		if "lapi_look" in OS.get_cmdline_user_args():
			var ev := InputEventScreenDrag.new()
			ev.relative = Vector2(9, 4)
			for k in 24:
				_input_at(ev)
				await get_tree().process_frame
			await get_tree().create_timer(4.0).timeout
		if is_instance_valid(b): b.pressed.emit()

# ---------------------------------------------------------------- choosing the cut

func _reach(n: Vector3) -> float:
	var m := -1e9
	for p in _gpts: m = maxf(m, n.dot(p))
	return m

## how long a cut the stone asks for: by the mine it was found in
func _tier() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lapi_tier="): return int(a.get_slice("=", 1))   # (test key)
	return int(stone.get("area", 0))

## the cut's planes into this rough: turned and grown to keep the most stone (GemCuts.fit)
func _apply_cut(id: String) -> void:
	_cut = id
	var d := GemCuts.make(id)
	var f: Dictionary = _fits[id]
	_planes.clear()
	for p: Vector4 in d.planes: _planes.append(GemCuts.moved(p, f.basis, f.s, CENTRE))
	_groups = GemCuts.steps(id, _tier(), d.rings)
	# (22.12) what her crystal kept inside shows through the first window ground (scripts/astra/gem_inside.gd)
	var inner := Stones.gem_inner(stone)
	if _mat and inner.size():
		preload("res://scripts/astra/gem_inside.gd").dress(_mat, inner, int(stone.get("astra_seed", stone.id)), f.basis, f.s, CENTRE, String(stone.sid), _gem, id)
	_reshape()
	_local_faces = GemCuts.faces(d.planes)
	_gpts = GemCuts.points(GemCuts.faces(_planes))
	_total = GemCuts.count(_groups)
	_bears = CHIPS_LONG if _total >= LONG else CHIPS
	_map_cache = {}
	for k in _tiles: (_tiles[k] as Control).queue_redraw()
	if _desc:
		var inf := GemCuts.info(id)
		var captions := {"rose":"Flat base, domed crown. Quick and forgiving.",
			"brilliant":"Round, all fire. The classic.", "oval":"Keeps more of a long crystal.",
			"emerald":"Long, straight facets need a steady hand.",
			"princess":"Sharp corners chip easily.", "pear":"Take care at the tip of the drop."}
		_desc.text = captions.get(id, String(inf[4]))
		if _choice: _choice.text = "%s  ·  %d steps  ·  %s" % [inf[1], _total, ["Easy", "Medium", "Hard"][int(inf[2])-1]]
	_push_planes()

## the carats a cut keeps of this rough (its volume in it against the round brilliant's at size 1)
func _carats(id: String, q := 1.0, cracked := false) -> float:
	var base := clampf(float(stone.get("g", 100)) * 0.1, 1.5, 250.0)
	return snappedf(base * float(_fits[id].keep) * (0.75 + 0.25 * q) * (0.7 if cracked else 1.0), 0.1)

## A single still life of all six cuts. Render once, in the stone's actual
## colours, then sample each cell on its tile without six running cameras.
const CELL := Vector2(76,54)
const GRID_COLS := 3
var _catalog: SubViewport
var _cells := {}

func _showcase() -> void:
	var rows := ceili(float(GemCuts.LIST.size()) / GRID_COLS)
	var span := CELL * Vector2(GRID_COLS,rows)
	_catalog = SubViewport.new()
	_catalog.own_world_3d = true
	_catalog.transparent_bg = true
	var density := clampi(roundi(_dens),1,3)
	_catalog.msaa_3d = Viewport.MSAA_4X
	_catalog.size = Vector2i(span) * density
	_catalog.render_target_update_mode = SubViewport.UPDATE_ONCE
	_root.add_child(_catalog)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position.z = 100
	cam.size = span.y
	cam.environment = Environment.new()
	cam.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_catalog.add_child(cam)
	for i in GemCuts.LIST.size():
		var id: String = GemCuts.LIST[i][0]
		var planes: Array[Vector4] = GemCuts.make(id).planes
		var fs := GemCuts.shave([],planes)
		var kinds := PackedFloat32Array()
		kinds.resize(planes.size())
		kinds.fill(1.0)
		var stonelet := MeshInstance3D.new()
		var mat := _mat.duplicate() as ShaderMaterial
		mat.set_shader_parameter("display", 1.0)
		GemCuts.set_shell(mat, fs, planes, kinds)
		stonelet.mesh = GemCuts.surface(fs,planes,kinds)
		stonelet.material_override = mat
		var cell := Vector2(i % GRID_COLS, floori(float(i)/GRID_COLS)) * CELL
		_cells[id] = Rect2(cell * density, CELL * density)
		var rect := Rect2()
		var pose := Basis(Vector3.RIGHT, 1.42)
		for p in GemCuts.points(fs):
			var q := pose * p
			rect = rect.expand(Vector2(q.x,q.y))
		var scale_k := minf(68.0/rect.size.x,46.0/rect.size.y)
		stonelet.basis = pose.scaled(Vector3.ONE * scale_k)
		var pos := (cell + (CELL-span)*0.5) * Vector2(1,-1) - rect.get_center()*scale_k
		stonelet.position = Vector3(pos.x,pos.y,0)
		_catalog.add_child(stonelet)


func _bare_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	return b

func _action(caption: String, on_press: Callable) -> Button:
	if not _ledger:
		# (23.12, the user) the kit's own: green, the one thing to do here
		var kb := Kit.button(caption, "btn_green", 18)
		kb.size = Vector2(214, 49)
		kb.position = Vector2((_vs().x - 214) * 0.5, _vs().y - 82)
		kb.pressed.connect(on_press)
		_root.add_child(kb)
		return kb
	var b := _bare_button()
	b.size = Vector2(214,49)
	b.position = Vector2((_vs().x-b.size.x)*0.5,_vs().y-82)
	b.pressed.connect(on_press)
	b.draw.connect(func():
		var w := b.size.x
		var h := b.size.y
		var k := 6 if _ledger else 12
		var oct := PackedVector2Array([Vector2(k,0), Vector2(w-k,0), Vector2(w,k), Vector2(w,h-k),
			Vector2(w-k,h), Vector2(k,h), Vector2(0,h-k), Vector2(0,k)])
		var top := Color("#216563") if _ledger else Color("#ffde97")
		var base := Color("#083d43") if _ledger else Color("#c38643")
		if b.button_pressed:
			top = top.darkened(0.22)
			base = base.darkened(0.17)
		b.draw_polygon(oct,PackedColorArray([top,top,top,base,base,base,base,top]))
		b.draw_polyline(oct+PackedVector2Array([oct[0]]),Color("#442414") if _ledger else GILT,1.3,true)
		var ink := Color("#fff1c8") if _ledger else Color("#2d170c")
		var inset := PackedVector2Array()
		for q in oct:
			inset.append(q+(b.size*0.5-q)*Vector2(0.041,0.158))
		b.draw_polyline(inset+PackedVector2Array([inset[0]]),Color(ink,0.5),0.9,true)
		for x in [22,w-22]:
			var p := Vector2(x,h*0.5)
			b.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5,p+Vector2.RIGHT*3,p+Vector2.DOWN*5,p+Vector2.LEFT*3]),Color(ink,0.75))
		b.draw_string(UI.display, Vector2(0,31),caption,HORIZONTAL_ALIGNMENT_CENTER,w,18,ink)
	)
	b.button_down.connect(b.queue_redraw)
	b.button_up.connect(b.queue_redraw)
	_root.add_child(b)
	return b

func _build_choose() -> void:
	_showcase()
	var vs := _vs()
	var grid := GridContainer.new()
	grid.columns = 1 if _ledger else GRID_COLS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 0 if _ledger else 4)
	grid.position = Vector2(20, vs.y - (374 if _ledger else 353))
	_root.add_child(grid)
	_choose_ui.append(grid)
	for cut in GemCuts.LIST:
		var id: String = cut[0]
		var b := _bare_button()
		b.custom_minimum_size = Vector2(vs.x-40,44) if _ledger else Vector2(floorf((vs.x-44)/3),108)
		var steps := GemCuts.count(GemCuts.steps(id, _tier()))
		b.draw.connect(_draw_tile.bind(b, id, steps))
		b.pressed.connect(func():
			Sfx.play("click")
			_apply_cut(id))
		grid.add_child(b)
		_tiles[id] = b
	if _ledger:
		grid.draw.connect(_ledger_head.bind(grid))
	else:
		_choice = _engraved(vs.y - 388, 16, true)
		_choice.add_theme_font_override("font", UI.display)
		_choose_ui.append(_choice)
	_desc = _engraved(vs.y - (111 if _ledger else 128), 12 if _ledger else 13)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desc.position.x = 24
	_desc.size = Vector2(vs.x - 48, 30 if _ledger else 38)
	if _ledger: _desc.add_theme_constant_override("line_spacing",-3)
	_choose_ui.append(_desc)
	_choose_ui.append(_action("Start cutting", _start_cutting))
	var tip := _line(vs.y - 442, 12, Kit.CREAM)
	tip.text = "Drag to turn the rough   ·   Outline shows the cut"
	_choose_ui.append(tip)

func _ledger_head(grid: GridContainer) -> void:
	var w := grid.size.x
	var ink := Color("#753822")
	for entry in [[0.10,"CUT"],[0.47,"CARATS"],[0.64,"VALUE"],[0.79,"STEPS"],[0.93,"LEVEL"]]:
		grid.draw_string(UI.body_bold,Vector2(w*entry[0]-30,-8),entry[1],HORIZONTAL_ALIGNMENT_CENTER,60,UI.TINY,ink)
	grid.draw_line(Vector2(0,-2),Vector2(w,-2),ink,1.2,true)
	for x in [0.375,0.56,0.718,0.86]:
		grid.draw_line(Vector2(w*x,-19),Vector2(w*x,grid.size.y),Color(ink,0.38),0.8,true)

func _draw_tile(b: Button, id: String, steps: int) -> void:
	var on := id == _cut
	var w := b.size.x
	var h := b.size.y
	var inf := GemCuts.info(id)
	var gem := _gem_col()
	var name_cut := String(inf[1])
	var weight := str(_carats(id))
	var price := "×%s" % str(inf[3])
	var level := int(inf[2])
	if _ledger:
		var ink := Color("#fff4d8") if on else PAPER_INK
		if on:
			b.draw_rect(Rect2(0,1,w,h-2),Color("#123e41f2"))
			b.draw_rect(Rect2(0,1,3,h-2),Color("#983d23"))
		b.draw_line(Vector2(0,h),Vector2(w,h),Color("#763b226b"),0.84,true)
		b.draw_texture_rect_region(_catalog.get_texture(),Rect2(Vector2(3,5),CELL*0.61),_cells[id])
		b.draw_string(UI.display,Vector2(50,28), name_cut,HORIZONTAL_ALIGNMENT_LEFT,w*0.37-49,UI.FIGURE,ink)
		for entry in [[0.47,weight],[0.64,price],[0.79,str(steps)]]:
			b.draw_string(UI.display if on else UI.body,Vector2(w*entry[0]-28,27),entry[1],HORIZONTAL_ALIGNMENT_CENTER,56,UI.TEXT,ink)
		b.draw_string(UI.body,Vector2(w*0.93-27,26),["Easy","Medium","Hard"][level-1],HORIZONTAL_ALIGNMENT_CENTER,54,11,ink)
		return
	var c := Vector2(w*0.5,32)
	if on:
		b.draw_style_box(_inset(Color("#05191eaa"), Color("#bc9252"), 10),Rect2(3,0,w-6,h))
		for side in [-1,1]:
			var p := c+Vector2(side*(w*0.5-4),20)
			_star(b,p,Vector2.DOWN,6,GILT)
		b.draw_texture_rect(FxLayer.puff(),Rect2(c-Vector2(54,44),Vector2(108,88)),false,Color(gem,0.51))
	b.draw_texture_rect(FxLayer.puff(),Rect2(c-Vector2(44,8),Vector2(88,44)),false,Color(0,0,0,0.94))
	b.draw_texture_rect_region(_catalog.get_texture(),Rect2(c - CELL*0.5,CELL),_cells[id])
	if on: _star(b,c+Vector2(-16,-16),Vector2.from_angle(0.18),8.0,Color("#fff6dc"))
	b.draw_string(UI.display,Vector2(0,74),name_cut,HORIZONTAL_ALIGNMENT_CENTER,w,UI.FIGURE,GILT if on else Kit.CREAM)
	b.draw_string(UI.body,Vector2(0,91),"%s ct · %s" % [weight,price],HORIZONTAL_ALIGNMENT_CENTER,w,UI.NOTE,Color("#d3e2d9"))
	for i in 3:
		var dc := Vector2(w*0.5-10+i*10,99)
		var pt := PackedVector2Array([dc+Vector2.UP*2.7,dc+Vector2.RIGHT*2.7,dc+Vector2.DOWN*2.7,dc+Vector2.LEFT*2.7])
		b.draw_colored_polygon(pt,GILT if i < level else Color("#496665"))

func _arch(k: float) -> void:
	_case_mat.set_shader_parameter("arch", k)

func _set_mode(choosing: bool) -> void:
	_choosing = choosing
	for c in _choose_ui: if is_instance_valid(c): c.visible = choosing
	for c in _cut_ui: if is_instance_valid(c): c.visible = not choosing
	if not choosing:
		var enter := create_tween().set_parallel()
		if not _ledger:
			enter.tween_method(_arch, 0.0, 1.0, 0.4)
		enter.tween_property(_drawer, "position:y", _vs().y - (TRAY_WORK if _ledger else DIAL_HEIGHT), 0.44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for c in _cut_ui:
			c.modulate.a = 0
			enter.tween_property(c, "modulate:a", 1.0, 0.18).set_delay(0.28)
	_push_planes()

## Close in on the wheel and begin the cut.
func _start_cutting() -> void:
	if not _choosing or _arriving: return
	_heat_hold = -1.0
	_hot = true
	for a in OS.get_cmdline_user_args():
		# (test key lapi_heat=0|1 — off, on; 0.9 — held at that)
		if a.begins_with("lapi_heat="):
			_hot = float(a.get_slice("=", 1)) > 0.0
			if fmod(float(a.get_slice("=", 1)), 1.0) > 0.0: _heat_hold = float(a.get_slice("=", 1))
	Sfx.play("click")
	_set_mode(false)
	_catalog.queue_free()
	_spin.quaternion = Quaternion.IDENTITY
	_goal = Quaternion.IDENTITY
	var tw := create_tween()
	var f0 := _frame_now()
	if _vault or _study: _cam.transform = Transform3D(Basis.looking_at(CAM_AT - CAM_POS), CAM_POS)
	var f1 := _frame_of(FRAME_CUT)
	# Interpolate one projected point, rather than both ends of a crop:
	# the crystal no longer sweeps out of frame behind the gauge.
	var start := (f0[2] as Vector2) + ((f1[1] as Vector2) - (f0[1] as Vector2)) * float(f0[0])
	tw.tween_method(func(t: float) -> void: _set_frame(lerpf(f0[0], f1[0], t), f1[1], start.lerp(f1[2], t)), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_start_group(0)
	_coach_tap.call_deferred()

## a zoom of the 3D camera (its field of view narrower) and the same zoom of the painting round the screen's middle
func _set_zoom(z: float) -> void:
	_set_frame(z, _vs() * 0.5, _vs() * 0.5)

var _fr := [1.0, Vector2.ZERO, Vector2.ZERO]

func _vs() -> Vector2:
	return get_viewport().get_visible_rect().size

## the frame's points at zoom 1 (the stone's own point resolved: where the zoom-1 camera sees it)
func _frame_of(f: Array) -> Array:
	if f == FRAME_CHOOSE:
		var mid := _vs()*0.5
		var fit := clampf((_vs().y - 526.0) / 318.0, 0.45, _vs().x / 390.0)
		# (in the cabinet a little further off and to the right: the hand on its crank is in the picture)
		if _study: return [fit * 0.86 * 844.0 / _vs().y, mid, Vector2(mid.x + 30.0, _vs().y - 445.0 - 162.0 * fit)]
		return [fit * 844.0 / _vs().y, mid, Vector2(mid.x, _vs().y - 445.0 - 162.0 * fit)]
	var p := f[1] as Vector2
	if p == Vector2.ZERO:
		p = _base_point(_holder.global_position)
	var at: Vector2 = f[2]
	if at == Vector2.ZERO:
		at = Vector2(_vs().x * 0.5 - 31, _vs().y * 0.418)
		if not _ledger: at = Vector2(_vs().x*0.5, _vs().y * 0.39)
	return [float(f[0]), p, at]

func _frame_now() -> Array:
	return _fr

## where the zoom-1, unshifted camera sees a point (the picture's own coordinates)
func _base_point(w: Vector3) -> Vector2:
	var vs := _vs()
	var t := _cam.global_transform.affine_inverse() * w
	var f := (vs.y * 0.5) / tan(deg_to_rad(25.0))
	return Vector2(vs.x * 0.5 + f * t.x / -t.z, vs.y * 0.5 - f * t.y / -t.z)

## Shift the frustum to keep p framed at the requested screen position.
func _set_frame(z: float, p: Vector2, at: Vector2) -> void:
	_zoom = z
	_fr = [z, p, at]
	var vs := _vs()
	var near := 0.05
	var h1 := 2.0 * near * tan(deg_to_rad(25.0))       # the near plane's height at zoom 1
	var k := h1 / vs.y                                # its units per point at zoom 1
	var c := p + (vs * 0.5 - at) / z                  # the zoom-1 point at the screen's middle
	_cam.projection = Camera3D.PROJECTION_FRUSTUM
	_cam.near = near
	_cam.size = h1 / z
	_cam.frustum_offset = Vector2((c.x - vs.x * 0.5) * k, -(c.y - vs.y * 0.5) * k)
	if _room:
		var focus := smoothstep(1.0, float(FRAME_CUT[0]), z)
		_room.set_shader_parameter("focus", focus)
		if not _vault and not _study: _room.set_shader_parameter("height_ratio", (vs.y - TRAY_WORK) / lerpf(vs.y - TRAY_OPEN, vs.y * 0.88, focus))
	elif _bgt:
		(_bgt.material as ShaderMaterial).set_shader_parameter("focus", smoothstep(1.0,3.8,z))
		_bgt.pivot_offset = Vector2.ZERO
		_bgt.scale = Vector2.ONE * z
		_bgt.position = at - p * z
