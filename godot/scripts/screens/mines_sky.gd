class_name MinesSky
extends Control
## The Mines tab as a night sky (24.12): the player stands inside a sphere and turns it with a finger. Every mine reached is
## the constellation of the one who lives in it; tapped, it turns to the middle and its card opens - what is found there,
## how often its keeper was beaten, the way in and his fight again. What is still ahead is not shown at all.
## One kit for all mines: the sky, one star, one line, the plate; a mine's own are only its keeper's emblem
## (assets/atlas/emblem_*: prototype/tools/sky/etch.py makes the two engravings) and the stars' places on it (FIG).
## The keeper not beaten yet: the lines are only dotted in; once: drawn, and he can just be made out; twice: his outline; three
## times: the whole engraving in gold.

signal go(screen: String)
signal pick(a: int)
signal replay(a: int)

const DIR := "res://assets/ui/sky/"
const SIGNS := {0: "poloz", 1: "mistress", 2: "kraken", 3: "brontes", 4: "apprentice", 7: "shubin"}
## a mine's stars on its engraving (429 across) and the lines between them
const FIG := {
	0: [[115,100, 170,45, 270,30, 325,110, 250,190, 150,240, 70,290, 160,395, 290,385, 355,310, 280,260, 205,300], [[0,1,2,3,4,5,6,7,8,9,10,11]]],
	1: [[62,125, 170,40, 215,110, 240,180, 135,330, 330,180, 320,290, 270,350, 385,260, 300,385, 110,360], [[0,1,2,3,5,8,9,10],[3,4],[5,6,7]]],
	2: [[105,70, 210,30, 310,70, 215,190, 210,330, 150,140, 272,140, 190,400, 275,310, 340,200, 358,110], [[4,3,1],[0,5,3,6,2],[7,8,9,10]]],
	3: [[105,110, 205,62, 300,100, 205,135, 130,170, 30,290, 85,300, 125,240, 330,370, 410,160, 300,215, 340,235, 225,275], [[0,1,2,3,0],[4,5,6,7,4],[7,8],[9,10,11,12]]],
	4: [[200,30, 110,130, 200,200, 310,130, 400,220, 205,420, 20,220, 205,270], [[1,2,3,4,5,6,1],[2,7,5],[0,2]]],
	5: [[215,150, 215,250, 120,70, 40,150, 310,70, 390,150, 110,195, 20,270, 320,195, 410,270, 130,320, 90,415, 300,320, 340,415], [[0,1],[0,2,3],[0,4,5],[0,6,7],[0,8,9],[1,10,11],[1,12,13]]],
	6: [[215,15, 110,90, 65,215, 120,345, 215,400, 310,345, 365,215, 320,90, 160,300, 225,205, 280,120], [[0,1,2,3,4,5,6,7,0],[8,9,10]]],
	7: [[220,20, 215,70, 75,150, 365,150, 75,350, 355,350, 275,185, 235,250, 110,330, 312,185], [[0,1],[2,1,3,5,4,2],[9,6,7,8]]],
}
const SPAN := 226.0            # a constellation across, points
const GOLD := Color(1.0, 0.86, 0.60)
const STEP := 27.0             # degrees from one mine to the next, in two rows
const ROWS := [5.0, 36.0]
const LOW := 1.0               # how far down and up one can look, degrees
const HIGH := 52.0
const AIM := 5.0               # a mine turned to stands this much under the middle

static var _land: ImageTexture
static var _stars: MultiMesh

var yaw := 0.0
var pit := 0.0
var _mats: Array[ShaderMaterial] = []
var _fig: Control
var _plates := {}              # mine -> its name on a plate under it
var _edge := {}                # mine -> the button at the screen's edge while it is out of sight
var _look := []                # [lon, lat] being turned to
var _spin := Vector2.ZERO
var _down := false
var _moved := 0.0
var _last := Vector2.ZERO
var _press_t := 0.0
var _sel := -1
var _lift := 0.0               # a card is open: the sky rises to clear it
var _dive := 0.0               # going down into a mine
var _in := 0.0                 # the lines draw themselves when the screen opens
var _t := 0.0
var _fall := [-1.0, 0.0, 0.0, 0.0]   # a falling star: when, lon, lat, its lean
var _next_fall := 4.0
var _top := 90.0
var _foot := 170.0
var _tx := {}
var _dark: ColorRect
var _dig: Button
var _shade: GradientTexture2D
static var test_look := []     # (a snapshot key: `sky_at=lon,lat`)

static func place(a: int) -> Vector2:
	return Vector2(a * STEP, ROWS[a % 2])

func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	_layer(bg, "sky_night")
	_mats[0].set_shader_parameter("night", load(DIR + "night.png"))
	var st := MultiMeshInstance2D.new()
	st.multimesh = _make_stars()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky_stars.gdshader")
	st.material = sm
	_mats.append(sm)
	add_child(st)
	RenderingServer.canvas_item_set_custom_rect(st.get_canvas_item(), true, Rect2(-20000, -20000, 40000, 40000))
	var ridge := ColorRect.new()
	_layer(ridge, "sky_ridge")
	_mats[2].set_shader_parameter("land", _make_land())
	_fig = Control.new()
	_fig.size = size
	_fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_fig.draw.connect(_draw_figures)
	add_child(_fig)
	_tx.star = load(DIR + "star.png")
	# only the engravings there are to show
	for a: int in SIGNS:
		if not Atlas.is_open(a) or wins(a) == 0: continue
		var e: String = String(SIGNS[a]) + ("_full" if wins(a) > 2 else "_line")
		_tx[e] = load(DIR + e + ".png")
	for n: String in ["ruby_1", "socket"]: _tx[n] = load("res://assets/atlas/board/%s.png" % n)
	var sg := Gradient.new()
	sg.set_color(0, Color.WHITE)
	sg.set_color(1, Color(1, 1, 1, 0))
	sg.add_point(0.45, Color(1, 1, 1, 0.80))
	sg.add_point(0.75, Color(1, 1, 1, 0.25))
	_shade = GradientTexture2D.new()
	_shade.gradient = sg
	_shade.fill = GradientTexture2D.FILL_RADIAL
	_shade.fill_from = Vector2(0.5, 0.5)
	_shade.fill_to = Vector2(1.0, 0.5)
	_shade.width = 128
	_shade.height = 128
	for a in Data.AREAS.size():
		if not Atlas.is_open(a): continue
		_plates[a] = _plate(a)
		add_child(_plates[a])
		_edge[a] = _edge_button(a)
		add_child(_edge[a])
	_interface()
	var here := place(Save.area())
	yaw = deg_to_rad(here.x)
	pit = deg_to_rad(here.y + AIM)
	if test_look.size() == 2:
		yaw = deg_to_rad(float(test_look[0]))
		pit = deg_to_rad(float(test_look[1]))
	create_tween().tween_property(self, "_in", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	_turn(0.0)

func _layer(r: ColorRect, shader: String) -> void:
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	m.set_shader_parameter("area", size)
	r.material = m
	_mats.append(m)
	add_child(r)

# ---------------------------------------------------------------- the sky's own things, made once a launch

## the stars: many faint, few bright (each step a third as many), thicker along the Milky Way; most white, some blue, some amber
static func _make_stars() -> MultiMesh:
	if _stars: return _stars
	const N := 14000
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = N
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var night := (load(DIR + "night.png") as Texture2D).get_image()
	if night.is_compressed(): night.decompress()
	var ns := night.get_size()
	var i := 0
	while i < N:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if d.y < -0.3: continue
		var glow := night.get_pixel(int((atan2(d.x, d.z) / TAU + 0.5) * ns.x) % ns.x, clampi(int((0.5 - asin(d.y) / PI) * 1.5 * ns.y), 0, ns.y - 1)).b
		var mag := pow(rng.randf(), 7.5)              # 0 faint .. 1 bright
		if mag < 0.25 and rng.randf() > 0.06 + maxf(0.0, glow - 0.24) * 2.6: continue
		var tone := rng.randf()
		var c := Color(0.86, 0.92, 1.0) if tone < 0.55 else Color(0.66, 0.80, 1.0) if tone < 0.78 else Color(1.0, 0.90, 0.72) if tone < 0.94 else Color(1.0, 0.74, 0.54)
		var s := 1.5 + mag * 2.8 if mag < 0.72 else 6.0 + (mag - 0.72) * 42.0
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mm.set_instance_color(i, Color(c, lerpf(0.30, 1.0, minf(1.0, mag * 1.6 + rng.randf() * 0.35))))
		mm.set_instance_custom_data(i, Color(d.x, d.y, d.z, s))
		i += 1
	_stars = mm
	return mm

## the four ranges' heights all the way round, degrees over the horizon (sky_ridge)
static func _make_land() -> ImageTexture:
	if _land: return _land
	const W := 8192
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0
	n.fractal_octaves = 5
	var ridged := FastNoiseLite.new()
	ridged.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ridged.frequency = 1.0
	ridged.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridged.fractal_octaves = 6
	ridged.seed = 7
	var h := PackedFloat32Array()
	h.resize(W * 4)
	for x in W:
		var a := float(x) / W * TAU
		var p := Vector2(cos(a), sin(a))
		h[x * 4] = -15.5 + 6.5 * ridged.get_noise_3d(p.x * 1.7, p.y * 1.7, 1.0) + 2.0 * n.get_noise_2d(p.x * 1.1, p.y * 1.1)
		h[x * 4 + 1] = -18.0 + 4.6 * ridged.get_noise_3d(p.x * 2.6, p.y * 2.6, 9.0)
		h[x * 4 + 2] = -21.0 + 3.0 * n.get_noise_3d(p.x * 3.0, p.y * 3.0, 4.0)
		h[x * 4 + 3] = -24.6 + 2.4 * n.get_noise_3d(p.x * 2.0, p.y * 2.0, 8.0)
	# the wood on the last two: firs, each a spire with ragged sides
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for lane: Array in [[2, 760, 0.55, 1.15, 0.16], [3, 620, 0.9, 2.5, 0.30]]:
		var ground := PackedFloat32Array()
		ground.resize(W)
		for x in W: ground[x] = h[x * 4 + int(lane[0])]
		for k in int(lane[1]):
			var c := rng.randi() % W
			if n.get_noise_2d(cos(float(c) / W * TAU) * 4.0 + 20.0, sin(float(c) / W * TAU) * 4.0) < -0.14: continue
			var tall := rng.randf_range(float(lane[2]), float(lane[3]))
			var half := tall * float(lane[4]) * rng.randf_range(0.75, 1.2) * W / 360.0
			for dx in range(-int(half) - 1, int(half) + 2):
				var u := absf(dx) / maxf(half, 0.5)
				if u > 1.0: continue
				var x := posmod(c + dx, W)
				var y := ground[c] + tall * (1.0 - u) - 0.12 * tall * (0.5 + 0.5 * sin(u * 26.0 + k))
				h[x * 4 + int(lane[0])] = maxf(h[x * 4 + int(lane[0])], y)
	var im := Image.create_from_data(W, 1, false, Image.FORMAT_RGBAF, h.to_byte_array())
	im.convert(Image.FORMAT_RGBAH)     # (32-bit floats are not smoothed on every phone)
	_land = ImageTexture.create_from_image(im)
	return _land

# ---------------------------------------------------------------- the interface over it

func _interface() -> void:
	# the counters over the sky, darker behind them, as over the mine
	var gr := Gradient.new()
	gr.set_color(0, Color(0.01, 0.015, 0.03, 0.85))
	gr.set_color(1, Color(0.01, 0.015, 0.03, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 4
	gt.height = 64
	gt.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var root := VBoxContainer.new()
	root.size = size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in ["left", "right"]: pad.add_theme_constant_override("margin_" + s, 12)
	pad.add_theme_constant_override("margin_top", 10 + int(UI.safe_top()))
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pad)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(col)
	var bar := Chrome.top_bar()
	col.add_child(bar)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_dig = _dig_button()
	col.add_child(_dig)
	var low := Control.new()
	low.custom_minimum_size = Vector2(0, 6)
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(low)
	var nav := Chrome.nav_bar("map", func(id: String): go.emit(id))
	root.add_child(nav)
	_top = 10.0 + UI.safe_top() + bar.get_combined_minimum_size().y
	_foot = nav.get_combined_minimum_size().y + 90.0
	shade.size = Vector2(size.x, _top + 26.0)
	_dark = ColorRect.new()
	_dark.size = size
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)

## the way back to the mine being dug: the big button of the mine's screen, its mark, the name, a line under it
func _dig_button() -> Button:
	var a := Save.area()
	var b := Kit.button("", "btn_green", 20, 0.0)
	b.custom_minimum_size = Vector2(0, 70)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Kit.icon("play", 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(Kit.label(String(Data.AREAS[a].n), UI.TITLE, UI.display, Kit.ON_GREEN))
	v.add_child(Kit.label("Dig on at %d m" % Data.depth_m(a, int(Save.d.depth_sel[a])), UI.NOTE, UI.body_bold, Color("#d8f0c8")))
	h.add_child(v)
	b.add_child(h)
	b.pressed.connect(func(): _enter(a))
	return b

## a mine's name under its constellation, on the depth marks' own plate, the keeper's rubies under the name
func _plate(a: int) -> Control:
	var p := PanelContainer.new()
	var st := Kit.box("title", 0.0)
	st.content_margin_left = 13
	st.content_margin_right = 13
	st.content_margin_top = 3
	st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Kit.label(String(Data.AREAS[a].n), UI.TEXT, UI.display, Kit.AMBER if a == Save.area() else Kit.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(_rubies(a, 15.0))
	p.add_child(v)
	p.reset_size()
	return p

func _rubies(a: int, d: float) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 3:
		var t := TextureRect.new()
		t.texture = _tx["ruby_1" if k < wins(a) else "socket"]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(d, d)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(t)
	return h

## a mine out of sight: its name on a small button at that edge; tapped, the sky turns to it
func _edge_button(a: int) -> Button:
	var b := Kit.button(String(Data.AREAS[a].n), "btn_dark", UI.NOTE, 0.0)
	b.custom_minimum_size = Vector2(b.get_combined_minimum_size().x + 50.0, 38)
	b.draw.connect(func():
		var r: bool = b.get_meta("right", false)
		var x := b.size.x - 17.0 if r else 17.0
		var s := 4.5 if r else -4.5
		b.draw_polyline(PackedVector2Array([Vector2(x - s, 13), Vector2(x + s * 0.4, 19), Vector2(x - s, 25)]), Kit.AMBER, 2.2, true))
	b.reset_size()
	b.visible = false
	b.pressed.connect(func():
		Sfx.play("tab")
		_turn_to(place(a)))
	return b

static func wins(a: int) -> int:
	return mini(3, Awards.tier_of(a))

# ---------------------------------------------------------------- turning it

func _focal() -> float:
	return size.y * 0.5 * (1.0 + 0.10 * _lift + 2.6 * _dive * _dive)

func _mid() -> Vector2:
	return Vector2(size.x / 2.0, lerpf((_top + size.y - _foot) / 2.0 + 6.0, _top + 150.0, _lift))

## where a place on the sphere is seen: x, y in points, z over 0 in front of the eye
func _see(at: Vector2) -> Vector3:
	var lo := deg_to_rad(at.x) - yaw
	var la := deg_to_rad(at.y)
	var x := cos(la) * sin(lo)
	var z0 := cos(la) * cos(lo)
	var y := sin(la) * cos(pit) - z0 * sin(pit)
	var z := sin(la) * sin(pit) + z0 * cos(pit)
	var k := _focal() / maxf(z, 0.05)
	return Vector3(_mid().x + x * k, _mid().y - y * k, z)

func _turn_to(at: Vector2) -> void:
	_look = [at.x, at.y + AIM * (1.0 - _lift)]
	_spin = Vector2.ZERO

func _process(dt: float) -> void:
	_t += dt
	dt = minf(dt, 0.05)
	if _look and not _down:
		var dx := wrapf(deg_to_rad(float(_look[0])) - yaw, -PI, PI)
		var dy := deg_to_rad(float(_look[1])) - pit
		var k := 1.0 - exp(-dt * 6.0)
		yaw += dx * k
		pit += dy * k
		if absf(dx) + absf(dy) < 0.0005: _look = []
	elif not _down and _spin.length() > 0.00002:
		yaw += _spin.x * dt * 60.0
		pit += _spin.y * dt * 60.0
		_spin *= exp(-dt * 4.2)
	if not _look: pit = clampf(pit, deg_to_rad(LOW), deg_to_rad(HIGH))
	_lift = move_toward(lerpf(_lift, 1.0 if _sel >= 0 else 0.0, 1.0 - exp(-dt * 8.0)), 1.0 if _sel >= 0 else 0.0, dt * 0.05)
	if _next_fall > 0.0 and _t > _next_fall:
		_next_fall = _t + randf_range(7.0, 16.0)
		_fall = [_t, rad_to_deg(yaw) + randf_range(-18, 18), rad_to_deg(pit) + randf_range(4, 24), randf_range(-1.0, 1.0)]
	_turn(dt)

func _turn(_dt: float) -> void:
	for m in _mats:
		m.set_shader_parameter("yaw", yaw)
		m.set_shader_parameter("pit", pit)
		m.set_shader_parameter("mid", _mid())
		m.set_shader_parameter("focal", _focal())
	_fig.queue_redraw()
	_place_plates()

func _place_plates() -> void:
	_dig.modulate.a = 1.0 - _lift
	var out: Array[Array] = []
	for a: int in _plates:
		var s := _see(place(a))
		var p: Control = _plates[a]
		var seen := s.z > 0.3 and s.x > -SPAN * 0.45 and s.x < size.x + SPAN * 0.45 and s.y > -40.0 and s.y < size.y - _foot + SPAN * 0.3
		p.visible = s.z > 0.3 and _dive < 0.05
		p.position = (Vector2(s.x - p.size.x / 2.0, s.y + SPAN * 0.5 + 4.0)).round()
		p.modulate.a = clampf((size.y - _foot - p.position.y - 14.0) / 26.0, 0.0, 1.0) * _in * (1.0 - _lift)
		if not seen: out.append([a, s, absf(wrapf(deg_to_rad(place(a).x) - yaw, -PI, PI))])
	# the two nearest on each side
	out.sort_custom(func(x: Array, y: Array) -> bool: return float(x[2]) < float(y[2]))
	if _sel >= 0 or _dive > 0.0: out.clear()
	# (hidden and shown again within a frame, a button forgets it is being pressed: each is set once)
	var on := {}
	var n := [0, 0]
	for o: Array in out:
		var a: int = o[0]
		var right := wrapf(deg_to_rad(place(a).x) - yaw, -PI, PI) > 0.0
		var k: int = n[int(right)]
		if k > 1: continue
		n[int(right)] = k + 1
		var b: Button = _edge[a]
		on[a] = true
		if bool(b.get_meta("right", false)) != right:
			b.set_meta("right", right)
			b.queue_redraw()
		b.modulate.a = _in
		b.position = Vector2(size.x - b.size.x - 12.0 if right else 12.0, size.y - _foot - 44.0 - k * 44.0)
		# a mine's own plate passing there goes first
		for q: Control in _plates.values():
			if not q.visible or q.modulate.a < 0.05: continue
			var near := q.get_rect().grow(2.0)
			if near.intersects(b.get_rect()): on.erase(a)
	for a: int in _edge: (_edge[a] as Button).visible = on.has(a)

func _gui_input(e: InputEvent) -> void:
	var press := false
	var lift := false
	var at := Vector2.ZERO
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		press = e.pressed
		lift = not e.pressed
		at = e.position
	elif e is InputEventScreenTouch and e.index == 0:
		press = e.pressed
		lift = not e.pressed
		at = e.position
	elif (e is InputEventMouseMotion or e is InputEventScreenDrag) and _down:
		var d: Vector2 = e.position - _last
		_last = e.position
		_moved += d.length()
		var turn := Vector2(-d.x / _focal() / maxf(0.35, cos(pit)), d.y / _focal())
		yaw += turn.x
		pit = clampf(pit + turn.y, deg_to_rad(LOW), deg_to_rad(HIGH))
		_spin = _spin * 0.5 + turn * 0.5
		accept_event()
		return
	if press:
		_down = true
		_moved = 0.0
		_last = at
		_press_t = _t
		_look = []
		_spin = Vector2.ZERO
		accept_event()
	elif lift and _down:
		_down = false
		_spin = _spin.limit_length(0.03)
		if _moved < 10.0 and _t - _press_t < 0.5:
			_spin = Vector2.ZERO
			var best := -1
			var near := SPAN * 0.56
			for a: int in _plates:
				var s := _see(place(a))
				var l := Vector2(s.x, s.y + 14.0).distance_to(at)
				if s.z > 0.3 and l < near:
					near = l
					best = a
			if best >= 0: open(best)
		accept_event()

# ---------------------------------------------------------------- the constellations

func _draw_figures() -> void:
	var star: Texture2D = _tx.star
	# the mines' own lights far below, on the hills under their constellations
	for a: int in _plates:
		for k in 7:
			var g := _see(Vector2(place(a).x + (k - 3) * 0.85 + 0.35 * sin(a * 3.0 + k * 5.0) + 6.0 * sin(a * 2.4 + 1.0), -18.9 - 0.75 * absf(sin(a * 7.0 + k * 2.3))))
			if g.z < 0.3 or g.y > size.y - _foot + 20.0: continue
			var r := (15.0 if k == 3 else 8.5) * (0.94 + 0.06 * sin(_t * (2.0 + k * 0.7) + a * 4.0 + k))
			_fig.draw_texture_rect(star, Rect2(Vector2(g.x - r, g.y - r), Vector2(r, r) * 2.0), false, Color(1.0, 0.64, 0.28, 1.0 - 0.6 * _lift))
	for a: int in _plates:
		var s := _see(place(a))
		if s.z < 0.3 or s.x < -SPAN or s.x > size.x + SPAN: continue
		var z := SPAN * (1.0 + 0.10 * _lift + 2.6 * _dive * _dive)
		var at := Vector2(s.x, s.y)
		var w := wins(a)
		var me := a == Save.area()
		var box := Rect2(at - Vector2(z, z) / 2.0, Vector2(z, z))
		# a little deeper night behind it, so the gold reads over the Milky Way
		_fig.draw_texture_rect(_shade, box.grow(z * 0.16), false, Color(0.006, 0.014, 0.040, (0.62 if w > 1 else 0.42) * _in))
		if w > 0 and SIGNS.has(a):
			var im: Texture2D = _tx[String(SIGNS[a]) + ("_full" if w > 2 else "_line")]
			var k := 0.92 if w > 2 else 0.95 if w == 2 else 0.34
			_fig.draw_texture_rect(im, box, false, Color(1.0, 0.95, 0.86, k * _in))
		var f: Array = FIG[a]
		var pts := PackedVector2Array()
		for i in range(0, (f[0] as Array).size(), 2):
			pts.append(box.position + Vector2(float(f[0][i]), float(f[0][i + 1])) / 429.0 * z)
		# the lines stop short of the stars, as on the old charts; the keeper not beaten yet - only dotted in
		for l: Array in f[1]:
			var run := (l.size() - 1) * _in
			for i in l.size() - 1:
				if run <= 0.0: break
				var p: Vector2 = pts[int(l[i])]
				var q: Vector2 = pts[int(l[i + 1])]
				var long := p.distance_to(q) - 16.0
				var d := (q - p).normalized()
				var to := long * minf(1.0, run)
				if w > 0:
					_fig.draw_line(p + d * 8.0, p + d * (8.0 + to), Color(GOLD, 0.34 if w > 1 else 0.80), 1.2, true)
				elif to > 2.0:
					var n := maxi(1, roundi(long / 6.5))
					for k in n + 1:
						if k * long / n > to: break
						_fig.draw_circle(p + d * (8.0 + k * long / n), 0.85, Color(GOLD, 0.62), true, -1.0, true)
				run -= 1.0
		for i in pts.size():
			var b := fposmod(i * 0.37 + a * 0.19, 1.0)
			var r := (21.0 + 19.0 * b) * (1.12 if me else 1.0) * (0.90 + 0.10 * sin(_t * (1.4 + b) + i * 2.1 + a))
			_fig.draw_texture_rect(star, Rect2(pts[i] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.84, 0.55 + 0.45 * _in))
	# a falling star
	var u := (_t - float(_fall[0])) / 0.75
	if u >= 0.0 and u < 1.35 and float(_fall[0]) >= 0.0:
		var c := PackedVector2Array()
		var cl := PackedColorArray()
		for i in 9:
			var v := clampf(u - 0.35 * (1.0 - i / 8.0), 0.0, 1.0)
			var g := _see(Vector2(float(_fall[1]) + float(_fall[3]) * 16.0 * v, float(_fall[2]) - 9.0 * v))
			c.append(Vector2(g.x, g.y))
			cl.append(Color(0.9, 0.95, 1.0, 0.85 * i / 8.0 * clampf((1.35 - u) / 0.4, 0.0, 1.0)))
		if c[0].distance_to(c[8]) > 2.0: _fig.draw_polyline_colors(c, cl, 1.4, true)

# ---------------------------------------------------------------- a mine's card

func open(a: int) -> void:
	_sel = a
	_look = [place(a).x, place(a).y]
	_spin = Vector2.ZERO
	var A: Dictionary = Data.AREAS[a]
	var v := Ov.card(350)
	(Ov.get("_dim") as ColorRect).self_modulate.a = 0.35
	# the picture fills the window up to its rim, as the stone does on its own card, and sinks into the plate's stone
	var frame: PanelContainer = Ov.get("_card")
	frame.add_theme_stylebox_override("panel", Kit.box("window", 5.0))
	v.add_theme_constant_override("separation", 0)
	v.add_child(_picture(a, 150.0))
	var m := MarginContainer.new()
	for s in ["left", "right"]: m.add_theme_constant_override("margin_" + s, 15)
	m.add_theme_constant_override("margin_bottom", 14)
	m.add_theme_constant_override("margin_top", -26)
	v.add_child(m)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 10)
	m.add_child(c)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", -4)
	head.add_child(UI.title(String(A.n), UI.NAME))
	head.add_child(Ov.text(String(A.get("sub", "")), UI.NOTE, Kit.DIM))
	c.add_child(head)
	c.add_child(Kit.rule(220))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var have := Atlas.found_in(a)
	var all := (A.pool as Dictionary).size()
	row.add_child(_fact(Kit.icon("collection", 44), "%d of %d" % [have, all], "stones found", Kit.AMBER if have == all else Kit.CREAM))
	var cut := Control.new()
	cut.custom_minimum_size = Vector2(8, 0)
	cut.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cut.draw.connect(func():
		cut.draw_set_transform(Vector2(7, 2), PI / 2)
		Kit.bar(cut, Rect2(0, 0, cut.size.y - 4, 6)))
	row.add_child(cut)
	var w := wins(a)
	var em := TextureRect.new()
	em.texture = load("res://assets/atlas/emblem_%s.png" % (Atlas._sign(a, true)))
	em.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	em.custom_minimum_size = Vector2(52, 52)
	em.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var boss := _fact(em, "", "keeper beaten" if w > 0 else "keeper not met" if not AtlasBoard.fight_open(a) else "keeper waits", Kit.CREAM)
	var words: VBoxContainer = boss.get_child(1)
	words.get_child(0).queue_free()
	var rb := _rubies(a, 21.0)
	(rb as HBoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	words.add_child(rb)
	words.move_child(rb, 0)
	words.add_theme_constant_override("separation", 2)
	row.add_child(boss)
	c.add_child(row)
	var bs := HBoxContainer.new()
	bs.add_theme_constant_override("separation", 10)
	var here := a == Save.area()
	var b := Ov.btn("Dig on" if here else "Go there", "green", func(): _enter(a))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bs.add_child(b)
	if bool(Save.d.boss_won[a]):
		var f := Ov.btn("Fight again", "ruby", func():
			Ov.close()
			replay.emit(a))
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bs.add_child(f)
	c.add_child(bs)
	Ov.cross()
	Ov.keep_clear(_mid_card_top(), _foot - 84.0)
	if not Ov.closed.is_connected(_shut): Ov.closed.connect(_shut)

## (snapshot keys: `ui=card_first`, `ui=card_here`)
func _card_first() -> void: open(0)
func _card_here() -> void: open(Save.area())

func _mid_card_top() -> float:
	return _top + 268.0

func _shut() -> void:
	_sel = -1
	_look = [rad_to_deg(yaw), rad_to_deg(pit) + AIM]

func _fact(ic: Control, fig: String, note: String, col: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.custom_minimum_size = Vector2(1, 0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", -4)
	v.add_child(Kit.label(fig, UI.FIGURE, UI.display, col))
	v.add_child(Kit.label(note, UI.NOTE, UI.body_bold, Kit.DIM))
	h.add_child(v)
	return h

## the mine's picture, cut to the window's round corners, melting into the stone below
func _picture(a: int, h: float) -> Control:
	var hole := Panel.new()
	hole.custom_minimum_size = Vector2(0, h)
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var st := StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.corner_radius_top_left = 16
	st.corner_radius_top_right = 16
	st.anti_aliasing = true
	hole.add_theme_stylebox_override("panel", st)
	var pic := ColorRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky_card.gdshader")
	var tx: Texture2D = load("res://assets/atlas/banner_%d.png" % a)
	m.set_shader_parameter("pic", tx)
	pic.material = m
	pic.resized.connect(func():
		var r := Atlas._cover(tx.get_size(), pic.size)
		m.set_shader_parameter("part", Vector4(r.position.x / tx.get_width(), r.position.y / tx.get_height(), r.size.x / tx.get_width(), r.size.y / tx.get_height())))
	hole.add_child(pic)
	return hole

## down into a mine: the sky rushes past its keeper, the dark, the mine
func _enter(a: int) -> void:
	if _dive > 0.0: return
	if Ov.holder(): Ov.close()
	Sfx.play("tab")
	Sfx.buzz(8)
	_look = [place(a).x, place(a).y]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_dive", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_dark, "color:a", 1.0, 0.30).set_delay(0.25)
	tw.chain().tween_callback(func():
		if a == Save.area(): go.emit("home")
		else: pick.emit(a))
