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
signal view                    # to the list of banners (Mines) and back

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
## (24.12, being tried on two) the keeper himself, drawn whole for the sky (sky/fig_<sign>_soft|_full.png, art/mines_sky/figures):
## his stars on his joints, in thousandths of the drawing, the lines his skeleton. Beaten once: the lines whole; twice: his
## body glows softly behind them; three times: the engraving
const KEEPER := {
	1: [[762,25, 828,108, 912,80, 745,310, 655,425, 715,565, 400,455, 495,530, 390,660, 170,555, 55,710, 225,890, 470,928, 690,868, 803,920], [[0,1,2],[1,3,6,9,10,11,12,13,14],[3,4,5],[6,7,8]]],
	3: [[245,96, 390,110, 687,206, 471,233, 298,206, 387,325, 520,350, 693,356, 573,543, 288,705, 117,951, 736,718, 896,945], [[0,1,2],[1,4,5,6],[2,7,6],[3,6,8],[8,9,10],[8,11,12]]],
}
const SPAN := 226.0            # a constellation across, points
const GOLD := Color(1.0, 0.86, 0.60)
const STEP := 27.0             # degrees from one mine to the next, in two rows
const ROWS := [5.0, 36.0]
const LOW := 1.0               # how far down and up one can look, degrees
const HIGH := 52.0
const PIC_H := 268.0           # a card's picture above the info panel, and the whole card about
const CARD_H := 446.0
const PIC_TOP := [0.27, 0.25, 0.17, 0.22, 0.20, 0.14, 0.20, 0.42]   # where each mine's picture is cut from, in its widths
const AIM := 5.0               # a mine turned to stands this much under the middle

static var _stars: MultiMesh

var yaw := 0.0
var pit := 0.0
var _mats: Array[ShaderMaterial] = []
var _fig: Control
var _glow: Control
var _plates := {}              # mine -> its name on a plate under it
var _arrows: Array[Button] = []   # the mine before and the one after, always in the same two places
var _look := []                # [yaw, pitch] being turned to, radians; the yaw not wrapped, so a whole way round can be asked
var _goal := -1                # the mine it is being turned to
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
var _foot := 170.0            # the arrows' row and the tabs
var _nav := 84.0
var _tx := {}
var _dark: ColorRect
var _shade: GradientTexture2D
var _panes: Array = []         # the settlement's windows: x, y, w, h in shares of its picture
static var test_look := []     # (a snapshot key: `sky_at=lon,lat`)

static func place(a: int) -> Vector2:
	return Vector2(a * STEP, ROWS[a % 2])

func _ready() -> void:
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	_layer(bg, "sky_night")
	_mats[0].set_shader_parameter("night", load(DIR + "night.png"))
	_mats[0].set_shader_parameter("noise", load(DIR + "noise.png"))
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
	for n: Array in [["far", "far"], ["middle", "mid"], ["near", "near"], ["noise", "noise"]]:
		_mats[2].set_shader_parameter(n[0], load(DIR + String(n[1]) + ".png"))
	# (the strips are drawn for a phone's points: on a coarser screen their smaller copies, or they would crawl)
	_mats[2].set_shader_parameter("lod", maxf(0.0, log(1700.0 / 90.0 * 57.3 / (_focal() * get_viewport_transform().get_scale().y)) / log(2.0)))
	# the drawn keepers shine out of the sky: sky_figure
	_glow = Control.new()
	_glow.size = size
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/sky_figure.gdshader")
	_glow.material = gm
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_fig = Control.new()
	_fig.size = size
	_fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fig.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_fig.draw.connect(_draw_figures)
	add_child(_fig)
	_tx.star = load(DIR + "star.png")
	_tx.hamlet = load(DIR + "hamlet.png")
	_panes = JSON.parse_string(FileAccess.get_file_as_string(DIR + "hamlet.json"))
	# only the engravings there are to show
	for a: int in SIGNS:
		if not Atlas.is_open(a) or wins(a) == 0: continue
		if _drawn(a):
			if wins(a) > 1: _tx[a] = load(DIR + "fig_%s_%s.png" % [SIGNS[a], "full" if wins(a) > 2 else "soft"])
			continue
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
	_interface()
	_make_arrows()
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
	var low := Control.new()
	low.custom_minimum_size = Vector2(0, 6)
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(low)
	var nav := Chrome.nav_bar("map", func(id: String): go.emit(id))
	root.add_child(nav)
	_top = 10.0 + UI.safe_top() + bar.get_combined_minimum_size().y
	_nav = nav.get_combined_minimum_size().y
	_foot = _nav + 62.0 + SWITCH.y + 4.0
	shade.size = Vector2(size.x, _top + 26.0)
	add_child(view_switch(self, _nav, true))
	_dark = ColorRect.new()
	_dark.size = size
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)

## the two looks of the tab - the sky, the stack of banners (Mines) - on one plate: a star, a bar, a stack; the one shown
## is lit. In the middle, over the two arrows; on the list, where there are none, down on the tabs' bar: switched, it floats
## from the one place to the other (opened, it is simply there)
const SWITCH := Vector2(112, 42)
static var _switched := false
static func view_switch(host: Control, nav: float, sky: bool) -> Control:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Kit.box("btn_dark", 0.0))
	p.size = SWITCH
	var high := host.size.y - nav - 54.0 - 8.0 - SWITCH.y
	var low := host.size.y - nav - 8.0 - SWITCH.y
	p.position = Vector2(roundf((host.size.x - SWITCH.x) / 2.0), high if sky else low)
	if _switched:
		_switched = false
		p.position.y = low if sky else high
		p.ready.connect(func():
			# (the screen's first frames are long ones: they would eat the start of it)
			for i in 2: await p.get_tree().process_frame
			if is_instance_valid(p): p.create_tween().tween_property(p, "position:y", high if sky else low, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT))
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.draw.connect(func():
		p.draw_set_transform(Vector2(SWITCH.x / 2.0 + 3.0, 9.0), PI / 2)
		Kit.bar(p, Rect2(0, 0, SWITCH.y - 18.0, 6))
		p.draw_set_transform(Vector2.ZERO))
	for k in 2:
		var on := sky == (k == 0)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.size = Vector2(SWITCH.x / 2.0, SWITCH.y)
		b.position.x = k * SWITCH.x / 2.0
		# (drawn, not a child: a child is put on whole points, and both signs stood a hair low and aside; the middle here is
		# the middle of the rim one sees, its lower edge in shadow)
		var sign := Kit.tex("icons/star" if k == 0 else "icons/stack")
		var at := b.size / 2.0 + Vector2(0.4 if k == 0 else -0.6, -0.2)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.draw.connect(func(): b.draw_texture_rect(sign, Rect2(at - Vector2(13, 13), Vector2(26, 26)), false, Color(1.0, 0.86, 0.58) if on else Color(1, 1, 1, 0.42)))
		b.pressed.connect(func():
			if on: return
			Sfx.buzz(8)
			Sfx.play("tab")
			_switched = true
			host.emit_signal("view"))
		p.add_child(b)
	return p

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
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Kit.icon("collection", 19))
	h.add_child(Kit.label("%d/%d" % [Atlas.found_in(a), (Data.AREAS[a].pool as Dictionary).size()], UI.NOTE, UI.body_bold, Kit.CREAM))
	var gap := Control.new()
	gap.custom_minimum_size.x = 5
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gap)
	h.add_child(_rubies(a, 15.0))
	v.add_child(h)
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

## the mines reached stand in a ring: one arrow to the one before, one to the one after, by name; tapped fast, each tap is
## one mine further (counted from the one being turned to, not from where the sky is by then). One mine reached: none.
## Two: the arrow only on the side where the other one is
func _make_arrows() -> void:
	if _plates.size() < 2: return
	for side: int in [-1, 1]:
		var b := Kit.button("", "btn_dark", UI.TEXT, 0.0)
		# (the name in the middle of what the arrow leaves)
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			if not b.has_theme_stylebox(st): continue
			var bx: StyleBox = b.get_theme_stylebox(st)   # (Kit.button's own, not shared)
			bx.content_margin_left = 26.0 if side < 0 else 8.0
			bx.content_margin_right = 8.0 if side < 0 else 26.0
		b.size = Vector2((size.x - 34.0) / 2.0, 46)
		b.position = Vector2(12.0 if side < 0 else size.x - 12.0 - b.size.x, size.y - _nav - 54.0)
		b.draw.connect(func():
			var x := b.size.x - 19.0 if side > 0 else 19.0
			var s: float = 5.0 * side
			b.draw_polyline(PackedVector2Array([Vector2(x - s, 17), Vector2(x + s * 0.4, 23), Vector2(x - s, 29)]), Kit.AMBER, 2.2, true))
		b.pressed.connect(_step.bind(side))
		_arrows.append(b)
		add_child(b)

## the mine in the middle, or the one the sky is turning to
func _centre() -> int:
	if _goal >= 0: return _goal
	var best := 0
	var near := INF
	for a: int in _plates:
		var d := absf(wrapf(deg_to_rad(place(a).x) - yaw, -PI, PI))
		if d < near:
			near = d
			best = a
	return best

func _step(side: int) -> void:
	var a := posmod(_centre() + side, _plates.size())
	_goal = a
	_turn_to(place(a), side if _plates.size() > 2 else 0)

static func wins(a: int) -> int:
	return mini(3, Awards.tier_of(a))

# ---------------------------------------------------------------- turning it

func _focal() -> float:
	return size.y * 0.5 * (1.0 + 0.10 * _lift + 2.6 * _dive * _dive)

func _mid() -> Vector2:
	return Vector2(size.x / 2.0, lerpf((_top + size.y - _foot) / 2.0 - 4.0, _top + _over() / 2.0, _lift))

## the sky left free over an open card, points
func _over() -> float:
	return size.y - _nav - 10.0 - CARD_H - _top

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

## `way`: turn that way round even if it is the longer one (the arrows: from the last mine on to the first)
func _turn_to(at: Vector2, way := 0) -> void:
	var from: float = _look[0] if _look and way != 0 else yaw
	var d := wrapf(deg_to_rad(at.x) - from, -PI, PI)
	if way > 0 and d < -0.001: d += TAU
	elif way < 0 and d > 0.001: d -= TAU
	_look = [from + d, deg_to_rad(at.y + AIM * (1.0 if _sel < 0 else 0.0))]
	_spin = Vector2.ZERO

func _process(dt: float) -> void:
	_t += dt
	dt = minf(dt, 0.05)
	if _look and not _down:
		var dx := float(_look[0]) - yaw
		var dy := float(_look[1]) - pit
		var k := 1.0 - exp(-dt * 6.0)
		yaw += clampf(dx * k, -dt * 5.0, dt * 5.0)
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
	_glow.queue_redraw()
	_place_plates()

func _place_plates() -> void:
	for a: int in _plates:
		var s := _see(place(a))
		var p: Control = _plates[a]
		p.visible = s.z > 0.3 and _dive < 0.05
		p.position = (Vector2(s.x - p.size.x / 2.0, s.y + SPAN * 0.5 + 4.0)).round()
		p.modulate.a = clampf((size.y - _foot - p.position.y - 14.0) / 26.0, 0.0, 1.0) * _in * (1.0 - _lift)
	if _arrows.is_empty(): return
	var c := _centre()
	for i in 2:
		var b := _arrows[i]
		b.text = String(Data.AREAS[posmod(c + (-1 if i == 0 else 1), _plates.size())].n)
		b.modulate.a = _in * (1.0 - _lift)
		var on: bool = _sel < 0 and _dive <= 0.0 and (_plates.size() > 2 or (c == 1) == (i == 0))
		if b.visible != on: b.visible = on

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
		_goal = -1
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

## (`old_fig`: the engravings from the medals, to compare)
static func _drawn(a: int) -> bool:
	return KEEPER.has(a) and not "old_fig" in OS.get_cmdline_user_args()

func _size_now() -> float:
	return SPAN * (lerpf(1.0, clampf(_over() / (SPAN + 8.0), 0.55, 1.0), _lift) + 2.6 * _dive * _dive)

func _draw_glow() -> void:
	for a: int in _plates:
		if not _drawn(a) or not _tx.has(a): continue
		var s := _see(place(a))
		if s.z < 0.3 or s.x < -SPAN or s.x > size.x + SPAN: continue
		var z := _size_now()
		var k := (0.92 if wins(a) > 2 else 0.90) + 0.07 * sin(_t * 0.7 + a)
		_glow.draw_texture_rect(_tx[a], Rect2(Vector2(s.x, s.y) - Vector2(z, z) / 2.0, Vector2(z, z)), false, Color(1, 1, 1, k * _in))

func _draw_figures() -> void:
	var star: Texture2D = _tx.star
	for a: int in _plates: _draw_hamlet(a)
	for a: int in _plates:
		var s := _see(place(a))
		if s.z < 0.3 or s.x < -SPAN or s.x > size.x + SPAN: continue
		var z := _size_now()
		var drawn := _drawn(a)
		var at := Vector2(s.x, s.y)
		var w := wins(a)
		var me := a == Save.area()
		var box := Rect2(at - Vector2(z, z) / 2.0, Vector2(z, z))
		# a little deeper night behind it, so the gold reads over the Milky Way
		if not drawn: _fig.draw_texture_rect(_shade, box.grow(z * 0.16), false, Color(0.006, 0.014, 0.040, (0.62 if w > 1 else 0.42) * _in))
		if w > 0 and SIGNS.has(a) and not drawn:
			var im: Texture2D = _tx[String(SIGNS[a]) + ("_full" if w > 2 else "_line")]
			var k := 0.92 if w > 2 else 0.95 if w == 2 else 0.34
			_fig.draw_texture_rect(im, box, false, Color(1.0, 0.95, 0.86, k * _in))
		var f: Array = KEEPER[a] if drawn else FIG[a]
		var unit := 1000.0 if drawn else 429.0
		var pts := PackedVector2Array()
		for i in range(0, (f[0] as Array).size(), 2):
			pts.append(box.position + Vector2(float(f[0][i]), float(f[0][i + 1])) / unit * z)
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
					_fig.draw_line(p + d * 8.0, p + d * (8.0 + to), Color(GOLD, (0.42 if w > 2 else 0.62) if drawn and w > 1 else 0.34 if w > 1 else 0.80), 1.2, true)
				elif to > 2.0:
					var n := maxi(1, roundi(long / 6.5))
					for k in n + 1:
						if k * long / n > to: break
						_fig.draw_circle(p + d * (8.0 + k * long / n), 0.85, Color(GOLD, 0.62), true, -1.0, true)
				run -= 1.0
		for i in pts.size():
			var b := fposmod(i * 0.37 + a * 0.19, 1.0)
			var r := (21.0 + 19.0 * b) * (1.12 if me else 1.0) * (0.86 + 0.14 * sin(_t * (1.1 + 1.3 * b) + i * 2.1 + a) + 0.22 * pow(maxf(0.0, sin(_t * (0.5 + 0.35 * b) + i * 2.9 + a)), 14.0))
			_fig.draw_texture_rect(star, Rect2(pts[i] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.84, 0.55 + 0.45 * _in))
		# the beaten keeper's lines: a glint runs along them now and then, one line after another
		if w > 0 and _lift < 0.5:
			var n := (f[1] as Array).size()
			var beat := fposmod(_t + a * 2.7, 9.0) / 3.4
			if beat < 1.0:
				var l: Array = f[1][int((_t + a * 2.7) / 9.0) % n]
				var at_l := beat * (l.size() - 1)
				var i := mini(int(at_l), l.size() - 2)
				var g := pts[int(l[i])].lerp(pts[int(l[i + 1])], at_l - i)
				var r := 26.0 * sin(beat * PI)
				_fig.draw_texture_rect(star, Rect2(g - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.88, 0.62, 0.95 * _in))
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
		if c[0].distance_to(c[8]) > 2.0:
			_fig.draw_polyline_colors(c, cl, 1.8, true)
			var r := 11.0 * clampf((1.0 - u) / 0.3, 0.0, 1.0)
			if r > 0.5: _fig.draw_texture_rect(star, Rect2(c[8] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.92, 0.96, 1.0))

## the settlement of a mine reached, on the near hills under its constellation. Its people are up: every window has its own
## unsteady lamp, one goes out and another comes on, smoke leans from the chimney, now and then someone walks out with a lantern
func _draw_hamlet(a: int) -> void:
	var c := _see(Vector2(place(a).x + 5.0 * sin(a * 2.4 + 1.0), -20.6))
	if c.z < 0.3 or c.x < -90.0 or c.x > size.x + 90.0 or c.y > size.y: return
	var star: Texture2D = _tx.star
	var tx: Texture2D = _tx.hamlet
	var w := 172.0
	var h := w * tx.get_height() / tx.get_width()
	var flip := a % 2 == 1
	var o := Vector2(c.x - w / 2.0, c.y - h)
	var dim := 1.0 - 0.6 * _lift
	# the smoke first, behind the roofs: soft puffs rising, spreading, leaning with the wind
	var ch := Vector2(o.x + w * (0.33 if flip else 0.67), o.y + h * 0.22)
	for k in 7:
		var u := fposmod(_t * 0.085 + k / 7.0 + a * 0.13, 1.0)
		var r := 2.5 + 11.0 * u
		var p := ch + Vector2(16.0 * u * u + 2.2 * sin(_t * 0.6 + u * 7.0) * u, -52.0 * u)
		_fig.draw_texture_rect(_shade, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.50, 0.60, 0.72, 0.46 * sin(minf(1.0, u * 1.15) * PI) * dim))
	if flip: _fig.draw_set_transform(Vector2(c.x * 2.0, 0), 0.0, Vector2(-1, 1))
	_fig.draw_texture_rect(tx, Rect2(o, Vector2(w, h)), false)
	_fig.draw_set_transform(Vector2.ZERO)
	for k in _panes.size():
		var q: Array = _panes[k]
		# each lamp's own spell: lit for some while, dark for less, fading between
		var spell := 11.0 + 7.0 * fposmod(k * 0.618, 1.0)
		var u := fposmod(_t / spell + k * 0.37 + a * 0.21, 1.0)
		var on := clampf(minf(u, 0.74 - u) * spell * 1.6, 0.0, 1.0)
		if on <= 0.0: continue
		on *= (0.84 + 0.10 * sin(_t * (5.0 + k) + k * 9.0) + 0.06 * sin(_t * (13.0 + k * 2.0))) * dim
		var x: float = q[0] if not flip else 1.0 - float(q[0]) - float(q[2])
		var pane := Rect2(o + Vector2(x * w, float(q[1]) * h), Vector2(float(q[2]) * w, float(q[3]) * h))
		# (the adit's own lantern is a flame, not a pane)
		if float(q[3]) < 0.1: _fig.draw_rect(pane, Color(1.0, 0.74, 0.36, on))
		var r := 16.0
		_fig.draw_texture_rect(star, Rect2(pane.get_center() - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.60, 0.24, 0.85 * on))
	# the lantern: out of the adit, along the hill, a stop, and home
	var walk := fposmod(_t + a * 9.0, 34.0)
	if walk < 24.0:
		var u := walk / 24.0
		var go_ := smoothstep(0.0, 0.42, u) * (1.0 - smoothstep(0.58, 1.0, u))
		var side := -1.0 if flip else 1.0
		var p := Vector2(c.x + side * (4.0 + 92.0 * go_), c.y - 3.5 + 4.0 * go_ - 0.9 * absf(sin(_t * 3.4)) * (1.0 if u < 0.42 or u > 0.58 else 0.0))
		var r := 8.0 * minf(1.0, minf(u, 1.0 - u) * 14.0) * (1.2 + 0.1 * sin(_t * 9.0))
		_fig.draw_texture_rect(star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.76, 0.42, dim))

# ---------------------------------------------------------------- a mine's card

## built as a find's card is (Reveal.stone_card): the mine's picture up to the frame, its name and place in the corner over
## it, the info panel over the picture's foot - the species, the keeper, the ways in. The frame - the windows' calm gold
## (a find's metals tell a gene's rarity: a mine has none)
func open(a: int) -> void:
	_sel = a
	_goal = a
	_turn_to(place(a))
	var A: Dictionary = Data.AREAS[a]
	var v := Ov.find_card()
	(Ov.get("_dim") as ColorRect).self_modulate.a = 0.35
	var card: PanelContainer = Ov.get("_card")
	var rim_box := Kit.box("window", Reveal.CARD_PAD)
	rim_box.fill = null
	card.add_theme_stylebox_override("panel", rim_box)
	card.remove_child(v)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", int(-Reveal.INFO_R))
	card.add_child(outer)
	var pic := _picture(a, PIC_H + Reveal.INFO_R)
	outer.add_child(pic)
	var over: Control = pic.get_child(1)
	var head := VBoxContainer.new()
	head.position = Vector2(20, 13)
	head.add_theme_constant_override("separation", -5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for w: Array in [[String(A.n), UI.NAME, Color("#f6eddb")], [String(A.get("sub", "")), UI.NOTE, Color("#d9cdb4")]]:
		var l := Kit.label(w[0], w[1], UI.body_bold, w[2])
		l.add_theme_constant_override("outline_size", 0)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 3)
		head.add_child(l)
	over.add_child(head)
	Reveal.metal = "gold"
	var x := Reveal.thin_close(true)
	x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	x.position = Vector2(-52, 9)
	x.pressed.connect(func(): Ov.close())
	over.add_child(x)
	v.add_theme_constant_override("separation", 12)
	var info := Reveal.lining(v)
	outer.add_child(info)
	card.add_child(Reveal._info_rim(card, info))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var have := Atlas.found_in(a)
	var all := (A.pool as Dictionary).size()
	row.add_child(_fact(Kit.icon("collection", 44), "%d of %d" % [have, all], "stones found", Kit.AMBER if have == all else Kit.CREAM))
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
	v.add_child(row)
	var bs := HBoxContainer.new()
	bs.add_theme_constant_override("separation", 10)
	var b := Ov.btn("Dig on" if a == Save.area() else "Go there", "green", func(): _enter(a))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bs.add_child(b)
	if bool(Save.d.boss_won[a]):
		var f := Ov.btn("Fight again", "ruby", func():
			Ov.close()
			replay.emit(a))
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bs.add_child(f)
	v.add_child(bs)
	Ov.keep_clear(size.y - _nav - 10.0 - CARD_H, _nav + 10.0)
	if not Ov.closed.is_connected(_shut): Ov.closed.connect(_shut)

## (snapshot keys: `ui=card_first`, `ui=card_here`)
func _card_first() -> void: open(0)
func _card_here() -> void: open(Save.area())

func _shut() -> void:
	_sel = -1
	_look = [yaw, pit + deg_to_rad(AIM)]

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

## the mine as it stands now - its surface with what is built on it - cut to the card's round corners, a shade at the top
## under the name
func _picture(a: int, h: float) -> Control:
	var hole := PanelContainer.new()
	hole.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var st := StyleBoxFlat.new()
	st.bg_color = Color.WHITE
	st.corner_radius_top_left = int(Reveal.CARD_R - Reveal.CARD_PAD)
	st.corner_radius_top_right = int(Reveal.CARD_R - Reveal.CARD_PAD)
	st.anti_aliasing = true
	hole.add_theme_stylebox_override("panel", st)
	var dir: String = MineView.DIRS[a]
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "mine.json"))
	var parts: Array = [[load(dir + "surface.png"), Vector2.ZERO]]
	var built: Array = Save.d.built[a]
	for p: String in J.places:
		var s := MineView.job_steps(a) if p in built else MineView.job_step(a, p)
		if s < 1 or not ResourceLoader.exists(dir + "place/%s_%d.png" % [p, s]): continue
		parts.append([load(dir + "place/%s_%d.png" % [p, s]), Vector2(float(J.places[p][0]), float(J.places[p][1])) * float(J.K)])
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(320, h)
	pic.clip_contents = true
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.draw.connect(func():
		var k := pic.size.x / (parts[0][0] as Texture2D).get_width()
		pic.draw_set_transform(Vector2(0, -float(PIC_TOP[a]) * pic.size.x), 0.0, Vector2(k, k))
		for q: Array in parts: pic.draw_texture(q[0], q[1])
		pic.draw_set_transform(Vector2.ZERO)
		for i in 23:
			pic.draw_rect(Rect2(0, i * 4, pic.size.x, 4), Color(0, 0, 0, 0.55 * (1.0 - i / 23.0))))
	hole.add_child(pic)
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.add_child(over)
	return hole

## down into a mine: the sky rushes past its keeper, the dark, the mine
func _enter(a: int) -> void:
	if _dive > 0.0: return
	if Ov.holder(): Ov.close()
	Sfx.play("tab")
	Sfx.buzz(8)
	_turn_to(place(a))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_dive", 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_dark, "color:a", 1.0, 0.30).set_delay(0.25)
	tw.chain().tween_callback(func():
		if a == Save.area(): go.emit("home")
		else: pick.emit(a))
