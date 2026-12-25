class_name MinesSky
extends Control
## The Mines tab as a night sky (24.12): the player stands inside a sphere and turns it with a finger. Every mine reached is
## the constellation of the one who lives in it; tapped, it turns to the middle and its card opens - what is found there,
## how often its keeper was beaten, the way in and his fight again. What is still ahead is not shown at all.
## One kit for all mines: the sky, one star, one line, the plate; a mine's own are only its keeper's drawing and the places
## of his stars on it (KEEPER). His stages (25.12, the user): not beaten yet - dotted in, a piece with every depth dug, his
## head last, whole just when he can be fought; beaten once - his body glows softly behind drawn lines; twice - the whole
## engraving in gold; three times - his eyes burn and his stars are rubies. Two small figures more come with the two chases
## won (SMALL): no plate, no arrow to them, nothing says so beforehand.

signal go(screen: String)
signal pick(a: int)
signal replay(a: int)
signal view                    # to the list of banners (Mines) and back

const DIR := "res://assets/ui/sky/"
const SIGNS := ["poloz", "mistress", "kraken", "brontes", "apprentice", "spider", "koschei", "shubin"]
## the keeper himself, drawn whole for the sky (sky/fig_<sign>_soft|_full|_big.png, art/mines_sky/figures): his stars, in
## thousandths of the drawing; the lines between them in the order he grows with the depths, his head last; the small stars
## where a line only bends. No line leaves the body (measured on the pictures: 25.12)
const KEEPER := [
	[[750,848, 480,915, 240,860, 115,700, 280,575, 560,605, 770,560, 730,425, 500,350, 320,230, 460,100, 668,83, 775,105], [[0,1,2,3,4,5,6,7,8,9,10,11,12]], [12]],
	[[690,867, 470,928, 242,908, 120,840, 58,715, 170,555, 400,455, 492,530, 390,660, 745,310, 655,425, 715,565, 822,120, 775,66, 905,82], [[0,1,2,3,4,5,6],[6,7,8],[6,9],[9,10,11],[9,12],[12,13],[12,14]], [3,14]],
	[[150,935, 299,887, 427,820, 482,719, 473,604, 495,535, 885,60, 798,134, 672,197, 592,263, 110,330, 174,373, 205,450, 330,490, 904,443, 733,466, 765,735, 702,769, 624,730, 585,621, 403,433, 180,170, 31,152, 126,36, 375,855, 747,168, 564,432, 765,735, 564,354, 258,484], [[0,1,24,2,3,4,5],[6,7,25,8,9,28,26,5],[5,13,29,12,11,10],[5,15,14],[5,19,18,17,27],[5,20,21],[21,22],[21,23]], [1,2,4,7,8,11,12,13,15,17,18,19,24,25,26,28,29]],
	[[117,951, 288,705, 573,543, 890,940, 792,850, 745,725, 520,350, 693,356, 687,206, 387,325, 298,206, 390,110, 245,96, 471,233], [[0,1,2],[3,4,5,2],[2,6],[6,7,8],[6,9,10,11],[8,11],[11,12],[6,13]], [4]],
	[[240,925, 263,850, 400,745, 612,450, 820,940, 737,751, 408,660, 420,555, 485,335, 610,285, 108,234, 202,227, 326,281, 466,275, 764,242, 796,194, 830,130, 860,45, 582,180, 770,860, 398,300, 155,226], [[0,1,2,3],[4,19,5,3],[6,7,8,9],[3,9],[9,13,20,12,11,21,10],[9,14,15,16,17],[9,18]], [1,11,12,13,15,19,20,21]],
	[[247,932, 225,879, 207,766, 258,646, 397,596, 512,450, 757,919, 776,874, 801,766, 754,654, 624,599, 26,548, 79,421, 191,327, 358,465, 973,562, 936,424, 827,332, 662,462, 47,299, 92,210, 236,117, 247,238, 952,299, 917,232, 779,120, 767,235, 505,60, 512,600, 854,169, 268,421], [[0,1,2,3,4,5],[6,7,8,9,10,5],[11,12,13,30,14,5],[15,16,17,18,5],[19,20,21,22,5],[23,24,29,25,26,5],[5,27],[5,28]], [1,3,4,7,9,10,12,14,16,18,20,22,24,26,29,30]],
	[[350,945, 445,700, 560,500, 690,940, 627,705, 520,370, 410,515, 189,505, 650,455, 715,409, 763,345, 378,325, 388,230, 385,16, 540,270, 300,548], [[0,1,2],[3,4,2],[2,5],[5,6,15,7],[5,8,9,10],[5,11,12,13],[5,14]], [6,9,15]],
	[[284,960, 250,225, 237,60, 388,936, 371,826, 400,600, 705,940, 608,905, 600,820, 580,480, 620,155, 707,330, 752,302, 850,250, 838,178, 430,60], [[0,1,2],[3,4,5],[6,7,8,9,10],[10,11,12,13,14],[5,15],[1,15],[10,15]], [4,7,11]],
]
## where the eyes are and how big: they burn once he is beaten three times
const EYES := [[[670,84,10]], [[830,110,8]], [[406,435,17]], [[472,232,14]], [[580,174,6]],
	[[478,594,14],[534,594,14],[452,577,8],[560,575,8],[449,605,6],[561,607,6]], [[530,271,6],[552,270,5]], [[591,171,7],[621,152,6]]]
## the small figures: the drawing, where it stands, its name (shown a while when tapped), its stars
const SMALL := {
	maiden = ["The Fire Maiden", Vector2(-3, 38), Color(1.0, 0.90, 0.76), [[343,871, 571,950, 429,771, 100,643, 871,643, 479,350, 429,271, 150,371, 657,314, 821,314, 386,26, 871,107, 493,164], [[0,2],[1,2],[3,2,4],[2,5,6],[6,7],[6,8,9],[6,10,11],[6,12]], []]],
	plesio = ["The Plesiosaur", Vector2(54, 39), Color(0.90, 0.93, 0.92), [[25,97, 103,117, 267,300, 425,483, 183,780, 850,377, 583,450, 633,550, 717,642, 817,903, 972,683, 858,742], [[0,1,2,3,7,8,11],[4,3,6,5],[9,8,10]], [6]]],
}
const SMALL_SPAN := 98.0
const SPAN := 226.0            # a constellation across, points
const GOLD := Color(1.0, 0.86, 0.60)
const STEP := 27.0             # degrees from one mine to the next, in two rows
const ROWS := [5.5, 36.5]
const LOW := 1.0               # how far down and up one can look, degrees
const HIGH := 52.0
const PIC_H := 268.0           # a card's picture above the info panel, and the whole card about
const CARD_H := 446.0
const PIC_TOP := [0.27, 0.25, 0.17, 0.22, 0.20, 0.14, 0.20, 0.42]   # where each mine's picture is cut from, in its widths
const AIM := 5.0               # a mine turned to stands this much under the middle
# turning by finger: how much further than the finger the sky goes; a flick's push - radians a second at most, how fast it
# dies (across, up and down); two strong flicks are the whole way round
const TURN := 1.5
const FLICK := 6.5
const DRAG := Vector2(3.0, 6.5)
const ZOOM := 3.0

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
var _want := Vector2.ZERO      # where the finger has brought it; the sky follows a hair behind, evenly
var _spin := Vector2.ZERO      # radians a second
var _path: Array = []          # the finger's last moves: when, how far
var _whirl: SkyWhirl         # flick after flick: the sky's own secret
var _held := false             # touched while whirling: it flies on under the finger
var _zoom := 1.0
var _zoom_to := 0.0            # being brought closer or back by itself
var _touch := {}               # the fingers down: which, where
var _pinched := false
var _tap_t := -9.0
var _tap_at := Vector2.ZERO
var _holds := {}               # mine -> what carries its plate: a Node2D, for a Control stands only on whole points and trembled
var _edges := {}               # keeper or small one -> its lines one by one, [from, to], as they grow
var _old := {}                 # mine -> how many of its lines were there at the last look
var _switch: Control
var _tag: Label                # a small figure's name
var _tag_of := ""
var _tag_t := -9.0
var _near := -1                # looked at close: the keeper whose big drawing is here
var _big: Texture2D
var _down := false
var _moved := 0.0
var _last := Vector2.ZERO
var _press_t := 0.0
var _move_t := 0.0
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
static var test_zoom := 1.0    # (`sky_zoom=2.6`, with sky_at)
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
	# only the figures there are to show
	for a in SIGNS.size():
		if Atlas.is_open(a) and wins(a) > 0: _tx[a] = load(DIR + "fig_%s_%s.png" % [SIGNS[a], "full" if wins(a) > 1 else "soft"])
	for id: String in SMALL:
		if not small_won(id): continue
		_tx[id] = load(DIR + "fig_%s_full.png" % id)
		_edges[id] = _lines(SMALL[id][3])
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
		_edges[a] = _lines(KEEPER[a])
		_plates[a] = _plate(a)
		_holds[a] = Node2D.new()
		_holds[a].add_child(_plates[a])
		add_child(_holds[a])
	_tag = Kit.label("", UI.TEXT, UI.display, Kit.CREAM)
	_tag.modulate.a = 0.0
	var hold := Node2D.new()
	hold.add_child(_tag)
	add_child(hold)
	_interface()
	_make_arrows()
	_note_seen()
	var here := place(Save.area())
	yaw = deg_to_rad(here.x)
	pit = deg_to_rad(here.y + AIM)
	if test_look.size() == 2:
		yaw = deg_to_rad(float(test_look[0]))
		pit = deg_to_rad(float(test_look[1]))
		if test_zoom > 1.0: _zoom = test_zoom
	if "sky_fall" in OS.get_cmdline_user_args(): _next_fall = 1.5      # (a snapshot key)
	_want = Vector2(yaw, pit)
	_whirl = SkyWhirl.new(self)
	add_child(_whirl)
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
	_foot = _nav + (62.0 if _plates.size() > 1 else 8.0) + SWITCH.y + 4.0
	shade.size = Vector2(size.x, _top + 26.0)
	_switch = view_switch(self, _nav, true, _plates.size() > 1)
	add_child(_switch)
	_dark = ColorRect.new()
	_dark.size = size
	_dark.color = Color(0, 0, 0, 0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)

## the two looks of the tab - the sky, the stack of banners (Mines) - on one plate: a star, a bar, a stack; the one shown
## is lit. In the middle, over the two arrows; where there are none (the list; one mine reached) - down on the tabs' bar:
## switched, it floats from the one place to the other (opened, it is simply there)
const SWITCH := Vector2(112, 42)
static var _switched := false
static func view_switch(host: Control, nav: float, sky: bool, arrows := false) -> Control:
	var p := Kit.button("", "btn_dark", UI.TEXT, 0.0)
	p.size = SWITCH
	var low := host.size.y - nav - 8.0 - SWITCH.y
	var high := low - 54.0 if arrows else low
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
	# the whole plate is one button (24.12, the user): wherever it is tapped, it goes to the other look
	p.pressed.connect(func():
		_switched = true
		host.emit_signal("view"))
	# (drawn, not children: a child is put on whole points, and both signs stood a hair low and aside; the middle here is
	# the middle of the rim one sees, its lower edge in shadow)
	var signs: Array = [Kit.tex("icons/star"), Kit.tex("icons/stack")]
	p.draw.connect(func():
		for k in 2:
			var at := Vector2(SWITCH.x * (0.25 + 0.5 * k) + (0.4 if k == 0 else -0.6), SWITCH.y / 2.0 - 0.2)
			p.draw_texture_rect(signs[k], Rect2(at - Vector2(13, 13), Vector2(26, 26)), false, Color(1.0, 0.86, 0.58) if sky == (k == 0) else Color(1, 1, 1, 0.42)))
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
	h.add_child(_rubies(a, 17.0))
	v.add_child(h)
	p.add_child(v)
	p.reset_size()
	return p

static func _rubies(a: int, d: float) -> Control:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in 3:
		var t := TextureRect.new()
		t.texture = Kit.tex("gem_ruby" if k < wins(a) else "gem_socket")
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER   # (round: the row, taller than they are, had drawn them out)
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
		var l := Kit.label("", UI.TEXT, UI.display, Kit.CREAM)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.42))
		l.add_theme_constant_override("outline_size", 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(26.0 if side < 0 else 8.0, -1)
		l.size = Vector2(b.size.x - 34.0, b.size.y)
		b.add_child(l)
		b.button_down.connect(func(): l.position.y = 0.0)
		b.button_up.connect(func(): l.position.y = -1.0)
		b.set_meta("name", l)
		b.pressed.connect(_step.bind(side))
		_arrows.append(b)
		add_child(b)

## the name on an arrow gives way to the next as the words on the atlas's plate do (AtlasPages.go_to): out, changed, in. Asked
## again before it is done, it goes on from where it is to the newest name
func _say(b: Button, t: String) -> void:
	if b.get_meta("says", "") == t: return
	var l: Label = b.get_meta("name")
	var first := not b.has_meta("says")
	b.set_meta("says", t)
	if first:
		l.text = t
		return
	if b.has_meta("tw"): (b.get_meta("tw") as Tween).kill()
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 0.1 * l.modulate.a)
	tw.tween_callback(func(): l.text = t)
	tw.tween_property(l, "modulate:a", 1.0, 0.16)
	b.set_meta("tw", tw)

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

## how much of the keeper's figure is dotted in before he is beaten: a share with every depth dug, all of it when the last
## job is built and he can be fought
static func grown(a: int) -> float:
	if wins(a) > 0: return 1.0
	var n := Data.depths(a).size()
	var k := int(Save.d.depth[a]) if a < (Save.d.depth as Array).size() else 0
	var tasks: Array = Data.AREAS[a].get("tasks", [])
	if k >= n - 1 and (k >= tasks.size() or String((tasks[k] as Array)[0]) in (Save.d.built[a] as Array)): return 1.0
	return float(k + 1) / float(n + 1)

## a chase won, its figure is in the sky. The plesiosaur: he has swallowed a find once, and none is in him now; the maiden:
## caught at least once
static func small_won(id: String) -> bool:
	if "sky_small" in OS.get_cmdline_user_args(): return true
	if id == "maiden": return Awards.n("maiden_caught") > 0
	if not Save.told("gulp"): return false
	for st: Dictionary in Save.d.coll:
		if st.get("gulp", false): return false
	return true

static func _lines(f: Array) -> Array:
	var out: Array = []
	for l: Array in f[1]:
		for i in l.size() - 1: out.append([int(l[i]), int(l[i + 1])])
	return out

func _shown(a: int) -> int:
	return maxi(1, roundi(_edges[a].size() * grown(a)))

## what has grown since the last look is drawn before the player's eyes; the rest is simply there
func _note_seen() -> void:
	var seen: Dictionary = Save.d.get("sky_seen", {})
	var changed := false
	for a: int in _plates:
		var n := _shown(a)
		_old[a] = mini(n, int(seen.get(str(a), n)))
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("sky_old="): _old[a] = mini(n, int(arg.trim_prefix("sky_old=")))
		if int(seen.get(str(a), -1)) != n:
			seen[str(a)] = n
			changed = true
	if changed:
		Save.d["sky_seen"] = seen
		Save.persist()

# ---------------------------------------------------------------- turning it

func _focal() -> float:
	return size.y * 0.5 * (1.0 + 0.10 * _lift + 2.6 * _dive * _dive) * _zoom

## the plates and buttons: gone when one looks close
func _ui() -> float:
	return clampf(1.0 - (_zoom - 1.0) / 0.35, 0.0, 1.0)

func _mid() -> Vector2:
	return Vector2(size.x / 2.0, lerpf((_top + size.y - _foot) / 2.0 - 4.0, _top + _over() / 2.0, _lift))

## the sky left free over an open card, points
func _over() -> float:
	return size.y - _nav - 10.0 - CARD_H - _top

## where a place on the sphere is seen: x, y in points, z over 0 in front of the eye (`back`: the land's own, SkyWhirl.slip)
func _see(at: Vector2, back := 0.0) -> Vector3:
	var lo := deg_to_rad(at.x) - yaw + back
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
	if _zoom_to > 0.0:
		_set_zoom(lerpf(_zoom, _zoom_to, 1.0 - exp(-dt * 9.0)), _tap_at)
		if absf(_zoom - _zoom_to) < 0.004: _zoom_to = 0.0
	if _whirl.busy(): pass
	elif _look and not _down:
		var dx := float(_look[0]) - yaw
		var dy := float(_look[1]) - pit
		var k := 1.0 - exp(-dt * 6.0)
		yaw += clampf(dx * k, -dt * 5.0, dt * 5.0)
		pit += dy * k
		if absf(dx) + absf(dy) < 0.0005: _look = []
		_want = Vector2(yaw, pit)
	else:
		if (not _down or _held) and _spin != Vector2.ZERO:
			_want += _spin * dt
			# (a finger lying still on it brakes it)
			var brake := 11.0 if _held and _t - maxf(_press_t, _move_t) > 0.12 else DRAG.x * _whirl.drag()
			_spin *= Vector2(exp(-dt * brake), exp(-dt * DRAG.y))
			if _spin.length() < 0.002: _spin = Vector2.ZERO
		_want.y = clampf(_want.y, deg_to_rad(LOW), deg_to_rad(HIGH))
		# (the phone's touches do not come in step with the frames: followed to the letter, the sky would go in jerks)
		var k := 1.0 - exp(-dt * 38.0)
		yaw += (_want.x - yaw) * k
		pit += (_want.y - pit) * k
	_whirl.step(dt)
	_look_close()
	_lift = move_toward(lerpf(_lift, 1.0 if _sel >= 0 else 0.0, 1.0 - exp(-dt * 8.0)), 1.0 if _sel >= 0 else 0.0, dt * 0.05)
	if _next_fall > 0.0 and _t > _next_fall:
		_next_fall = _t + randf_range(7.0, 16.0)
		# (its end over the mountains: it burns out in the open sky)
		# (and towards the middle, or it would burn out past the edge of the screen)
		var aside := randf_range(-15, 15)
		_fall = [_t, rad_to_deg(yaw) + aside, maxf(24.0, rad_to_deg(pit) + randf_range(6, 24)), -signf(aside) * randf_range(0.3, 1.0)]
	_turn(dt)

func _turn(_dt: float) -> void:
	var slip := _whirl.slip if _whirl else 0.0
	for m in _mats:
		m.set_shader_parameter("yaw", yaw)
		m.set_shader_parameter("pit", pit)
		m.set_shader_parameter("mid", _mid())
		m.set_shader_parameter("focal", _focal())
	_mats[2].set_shader_parameter("yaw", yaw - slip)
	if _whirl:
		var v := absf(_whirl.speed)
		for i in 2:
			_mats[i].set_shader_parameter("trail", _whirl.trail)
			_mats[i].set_shader_parameter("flash", _whirl.flash())
		_mats[0].set_shader_parameter("net", 1.0 - smoothstep(4.0, 9.0, v))
		_mats[2].set_shader_parameter("smear", 3.2 * smoothstep(5.0, 13.0, v) * (1.0 - 0.6 * _whirl.strain()))
		_fig.modulate.a = _whirl.calm()
		_glow.modulate.a = _fig.modulate.a
	_fig.queue_redraw()
	_glow.queue_redraw()
	_place_plates()

func _place_plates() -> void:
	var ui := _ui()
	for a: int in _plates:
		var s := _see(place(a))
		var p: Control = _plates[a]
		var h: Node2D = _holds[a]
		h.visible = s.z > 0.3 and _dive < 0.05 and ui > 0.0
		h.position = Vector2(s.x - p.size.x / 2.0, s.y + _size_now() * 0.5 + 4.0)
		h.modulate.a = clampf((size.y - _foot - h.position.y - 14.0) / 26.0, 0.0, 1.0) * _in * (1.0 - _lift) * ui * (_whirl.calm() if _whirl else 1.0)
	if is_instance_valid(_switch):
		_switch.modulate.a = ui
		_switch.visible = ui > 0.0
	if _tag_of != "":
		var s := _see(SMALL[_tag_of][1]) if SMALL.has(_tag_of) else _see(_whirl.ember(), _whirl.slip)
		var u := _t - _tag_t
		(_tag.get_parent() as Node2D).position = Vector2(s.x - _tag.size.x / 2.0, s.y + (_small_now() * 0.54 if SMALL.has(_tag_of) else 16.0))
		_tag.modulate.a = smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(2.6, 3.4, u)) if s.z > 0.3 else 0.0
		if u > 3.4: _tag_of = ""
	if _arrows.is_empty(): return
	var c := _centre()
	for i in 2:
		var b := _arrows[i]
		# (whirled round, the names would only flicker)
		if not _whirl or absf(_whirl.speed) < 5.0: _say(b, String(Data.AREAS[posmod(c + (-1 if i == 0 else 1), _plates.size())].n))
		b.modulate.a = _in * (1.0 - _lift) * ui
		var on: bool = _sel < 0 and _dive <= 0.0 and ui > 0.0 and (not _whirl or not _whirl.busy()) and (_plates.size() > 2 or (c == 1) == (i == 0))
		if b.visible != on: b.visible = on

## closer or further about a place on the screen: what is under the fingers stays under them
func _set_zoom(z: float, at: Vector2) -> void:
	var spot := _under(at)
	_zoom = clampf(z, 1.0, ZOOM)
	var from := Vector2(yaw, pit)
	for i in 3:
		var s := _see(spot)
		yaw += (s.x - at.x) / _focal() / maxf(0.35, cos(pit))
		pit = clampf(pit - (s.y - at.y) / _focal(), deg_to_rad(LOW), deg_to_rad(HIGH))
	_want += Vector2(yaw, pit) - from

## the place on the sphere under a point of the screen, degrees (_see, the other way)
func _under(at: Vector2) -> Vector2:
	var p := (at - _mid()) / _focal()
	var v := Vector3(p.x, -p.y, 1.0).normalized()
	var y := v.y * cos(pit) + v.z * sin(pit)
	var z := -v.y * sin(pit) + v.z * cos(pit)
	return Vector2(rad_to_deg(atan2(v.x, z) + yaw), rad_to_deg(asin(clampf(y, -1.0, 1.0))))

## looked at close, the engraving is changed for the drawing at its full size (loaded aside, dropped when one steps back)
func _look_close() -> void:
	if _zoom < 1.2:
		_near = -1
		_big = null
		return
	var a := _centre()
	if a != _near:
		_near = a
		_big = null
		if wins(a) > 1: ResourceLoader.load_threaded_request(DIR + "fig_%s_big.png" % SIGNS[a])
	elif _big == null and wins(a) > 1:
		var f := DIR + "fig_%s_big.png" % SIGNS[a]
		if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_LOADED: _big = ResourceLoader.load_threaded_get(f)

func _gui_input(e: InputEvent) -> void:
	if _whirl.busy():
		# (it has been let go of: the show is its own)
		_touch.clear()
		_down = false
		_held = false
		_pinched = false
		accept_event()
		return
	var press := false
	var lift := false
	var at := Vector2.ZERO
	# two fingers: closer and further, and along with them
	if e is InputEventScreenTouch:
		if e.pressed: _touch[e.index] = e.position
		else: _touch.erase(e.index)
		if _touch.size() == 2 and e.pressed:
			_pinched = true
			_zoom_to = 0.0
			_look = []
			_spin = Vector2.ZERO
	if e is InputEventScreenDrag and _touch.has(e.index):
		if _touch.size() >= 2 and _sel < 0:
			var ks := _touch.keys()
			var p0: Vector2 = _touch[ks[0]]
			var q0: Vector2 = _touch[ks[1]]
			_touch[e.index] = e.position
			var p1: Vector2 = _touch[ks[0]]
			var q1: Vector2 = _touch[ks[1]]
			_set_zoom(_zoom * p1.distance_to(q1) / maxf(20.0, p0.distance_to(q0)), (p1 + q1) / 2.0)
			var d := (p1 + q1 - p0 - q0) / 2.0
			_want += Vector2(-d.x / maxf(0.35, cos(pit)), d.y) / _focal()
			accept_event()
			return
		_touch[e.index] = e.position
	if _pinched:
		# (the finger left behind does not throw the sky about; the next touch is a new one)
		if _touch.is_empty() and not e is InputEventScreenDrag:
			_pinched = false
			_down = false
			_path.clear()
		accept_event()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_to = 0.0
		if _sel < 0: _set_zoom(_zoom * (1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12), e.position)
		accept_event()
		return
	if e is InputEventMagnifyGesture:
		if _sel < 0: _set_zoom(_zoom * e.factor, e.position)
		accept_event()
		return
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
		# (close to, the sky keeps to the finger, or the figure would run off the screen)
		var gain := lerpf(TURN, 1.0, clampf((_zoom - 1.0) / 0.8, 0.0, 1.0))
		var turn := Vector2(-d.x / maxf(0.35, cos(pit)), d.y) * gain / _focal()
		_want += turn
		if d.length() > 0.5: _move_t = _t
		if _held and turn.x * _spin.x < 0.0 and _moved > 10.0:
			_held = false
			_spin = Vector2.ZERO
		if d != Vector2.ZERO: _path.append([Time.get_ticks_usec(), turn])
		if _path.size() > 24: _path.pop_front()
		accept_event()
		return
	if press:
		# (a touch comes twice, as itself and as the mouse it stands for)
		if not _down:
			_path.clear()
			_moved = 0.0
			_press_t = _t
			_held = absf(_spin.x) > SkyWhirl.CARRY and _look.is_empty()
		_down = true
		_last = at
		_look = []
		_goal = -1
		_zoom_to = 0.0
		if not _held:
			_spin = Vector2.ZERO
			_want = Vector2(yaw, pit) if _moved == 0.0 else _want
		accept_event()
	elif lift and _down:
		_down = false
		_spin = _whirl.join(_spin.x if _held else 0.0, _flick())
		if _moved < 10.0 and _t - _press_t < 0.5:
			_spin = Vector2.ZERO
			# (a touch on the flying sky only stops it)
			if not _held: _tapped(at)
		_held = false
		accept_event()

## how fast the finger left the glass, over its last moments; one that had stopped throws nothing. Across: a slow move ends
## where it was left, a quick one flies on - the quicker, the further
func _flick() -> Vector2:
	var now := Time.get_ticks_usec()
	var way := Vector2.ZERO
	var from := 0
	for m: Array in _path:
		if now - int(m[0]) > 90000: continue
		# (the first one's own way was gone before its moment)
		if from == 0: from = int(m[0])
		else: way += m[1]
	if _path.is_empty() or now - int(_path[-1][0]) > 60000 or from == 0 or now - from < 4000: return Vector2.ZERO
	var v := way / (maxf(16000.0, now - from) / 1000000.0)
	v.x *= lerpf(0.30, 1.0, smoothstep(2.0, 12.0, absf(v.x) * _zoom))
	return Vector2(clampf(v.x, -FLICK / _zoom, FLICK / _zoom), clampf(v.y, -2.5 / _zoom, 2.5 / _zoom))

## a tap: a mine's plate or its figure - its card; a small figure - its name; twice on the bare sky (or anywhere, looking
## close) - closer and back
func _tapped(at: Vector2) -> void:
	var twice := _t - _tap_t < 0.4 and at.distance_to(_tap_at) < 40.0
	_tap_t = _t
	_tap_at = at
	if _zoom > 1.3:
		if twice:
			_tap_t = -9.0
			_zoom_to = 1.0
		return
	# (the plate looks like no button and is one: docs/ui-system.md)
	for a: int in _plates:
		if (_holds[a] as Node2D).visible and _holds[a].modulate.a > 0.3 and Rect2(_holds[a].position, _plates[a].size).grow(10.0).has_point(at):
			open(a)
			return
	if _whirl.tapped(at):
		_name_it("star", "A fallen star")
		return
	for id: String in _edges.keys().filter(func(k: Variant) -> bool: return k is String):
		var s := _see(SMALL[id][1])
		if s.z > 0.3 and Vector2(s.x, s.y).distance_to(at) < _small_now() * 0.56:
			_name_it(id, SMALL[id][0])
			Sfx.buzz(6)
			return
	var best := -1
	var near := SPAN * 0.56
	for a: int in _plates:
		var s := _see(place(a))
		var l := Vector2(s.x, s.y + 14.0).distance_to(at)
		if s.z > 0.3 and l < near:
			near = l
			best = a
	if best >= 0: open(best)
	elif twice:
		_tap_t = -9.0
		_zoom_to = 2.4

func _name_it(id: String, n: String) -> void:
	_tag_of = id
	_tag_t = _t
	_tag.text = n
	_tag.reset_size()

# ---------------------------------------------------------------- the constellations

func _size_now() -> float:
	return SPAN * (lerpf(1.0, clampf(_over() / (SPAN + 8.0), 0.55, 1.0), _lift) + 2.6 * _dive * _dive) * _zoom

func _small_now() -> float:
	return SMALL_SPAN * (1.0 + 2.6 * _dive * _dive) * _zoom

func _seen(s: Vector3, z: float) -> bool:
	return s.z > 0.3 and s.x > -z and s.x < size.x + z and s.y > -z and s.y < size.y + z

func _draw_glow() -> void:
	for a: int in _plates:
		if not _tx.has(a): continue
		var s := _see(place(a))
		var z := _size_now()
		if not _seen(s, z): continue
		var k := 0.91 + 0.07 * sin(_t * 0.7 + a)
		_glow.draw_texture_rect(_big if a == _near and _big else _tx[a], Rect2(Vector2(s.x, s.y) - Vector2(z, z) / 2.0, Vector2(z, z)), false, Color(1, 1, 1, k * _in))
	for id: String in SMALL:
		if not _edges.has(id): continue
		var s := _see(SMALL[id][1])
		var z := _small_now()
		if not _seen(s, z): continue
		# (fainter than the keepers: they are not of their rank)
		_glow.draw_texture_rect(_tx[id], Rect2(Vector2(s.x, s.y) - Vector2(z, z) / 2.0, Vector2(z, z)), false, Color(SMALL[id][2], (0.84 + 0.05 * sin(_t * 0.6)) * _in * (1.0 - 0.6 * _lift)))

func _points(f: Array, box: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(0, (f[0] as Array).size(), 2):
		pts.append(box.position + Vector2(float(f[0][i]), float(f[0][i + 1])) / 1000.0 * box.size.x)
	return pts

func _draw_figures() -> void:
	var star: Texture2D = _tx.star
	for a: int in _plates: _draw_hamlet(a)
	var near := sqrt(_zoom)
	for a: int in _plates:
		var s := _see(place(a))
		var z := _size_now()
		if not _seen(s, z): continue
		var at := Vector2(s.x, s.y)
		var w := wins(a)
		var me := a == Save.area()
		var f: Array = KEEPER[a]
		var pts := _points(f, Rect2(at - Vector2(z, z) / 2.0, Vector2(z, z)))
		var es: Array = _edges[a]
		var n := _shown(a)
		var old: int = _old[a]
		# the stars there are: 0 not yet .. 1; over 1 - just lit
		var lit := PackedFloat32Array()
		lit.resize(pts.size())
		# the lines stop short of the stars, as on the old charts; the keeper not beaten yet - only dotted in
		for i in n:
			# (the old ones all together as the screen opens, the new ones after them, one by one)
			var run := _in if i < old else clampf((_t - 1.2 - (i - old) * 0.55) / 0.5, 0.0, 1.0)
			var e: Array = es[i]
			var flare := 0.0 if i < old else 1.6 * exp(-maxf(0.0, _t - 1.7 - (i - old) * 0.55) * 1.6)
			if i < old or run > 0.0: lit[e[0]] = maxf(lit[e[0]], 1.0)
			if i < old: lit[e[1]] = maxf(lit[e[1]], 1.0)
			elif run >= 1.0: lit[e[1]] = maxf(lit[e[1]], 1.0 + flare)
			if run <= 0.0: continue
			var p := pts[e[0]]
			var q := pts[e[1]]
			var bare := minf(8.0, p.distance_to(q) * 0.24)
			var long := p.distance_to(q) - bare * 2.0
			var d := (q - p).normalized()
			var to := long * run
			if w > 0:
				_fig.draw_line(p + d * bare, p + d * (bare + to), Color(GOLD, 0.42 if w > 1 else 0.62), 1.2 * near, true)
			elif to > 1.0:
				var m := maxi(1, roundi(long / (6.5 * near)))
				for k in m + 1:
					if k * long / m > to: break
					_fig.draw_circle(p + d * (bare + k * long / m), 0.85 * near, Color(GOLD, 0.62), true, -1.0, true)
		for i in pts.size():
			if lit[i] <= 0.0: continue
			var b := fposmod(i * 0.37 + a * 0.19, 1.0)
			var r := (21.0 + 19.0 * b) * (1.12 if me else 1.0) * (0.86 + 0.14 * sin(_t * (1.1 + 1.3 * b) + i * 2.1 + a) + 0.22 * pow(maxf(0.0, sin(_t * (0.5 + 0.35 * b) + i * 2.9 + a)), 14.0))
			r *= near * (0.6 if i in f[2] else 1.0) * lit[i]
			var full := Rect2(pts[i] - Vector2(r, r), Vector2(r, r) * 2.0)
			if w < 3 or i in f[2]:
				_fig.draw_texture_rect(star, full, false, Color(1.0, 0.95, 0.84, 0.55 + 0.45 * _in))
			else:
				# a ruby set in the engraving: a small cut stone that sparkles as the star did, hardly a glow - no red spot
				_ruby(pts[i], (2.7 + 1.3 * b) * near)
				_fig.draw_texture_rect(star, full.grow(-r * 0.22), false, Color(1.0, 0.72, 0.70, 0.62 * _in))
		if w > 2: _draw_eyes(a, at, z)
		# the beaten keeper's lines: a glint runs along them now and then, one line after another
		if w > 0 and _lift < 0.5:
			var beat := fposmod(_t + a * 2.7, 9.0) / 3.4
			if beat < 1.0:
				var l: Array = f[1][int((_t + a * 2.7) / 9.0) % (f[1] as Array).size()]
				var at_l := beat * (l.size() - 1)
				var i := mini(int(at_l), l.size() - 2)
				var g := pts[int(l[i])].lerp(pts[int(l[i + 1])], at_l - i)
				var r := 26.0 * sin(beat * PI) * near
				_fig.draw_texture_rect(star, Rect2(g - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.88, 0.62, 0.95 * _in))
	for id: String in SMALL:
		if not _edges.has(id): continue
		var s := _see(SMALL[id][1])
		var z := _small_now()
		if not _seen(s, z): continue
		var f: Array = SMALL[id][3]
		var pts := _points(f, Rect2(Vector2(s.x, s.y) - Vector2(z, z) / 2.0, Vector2(z, z)))
		for i in pts.size():
			if i in f[2]: continue
			var b := fposmod(i * 0.37 + 0.3, 1.0)
			var r := (9.0 + 8.0 * b) * near * (0.84 + 0.16 * sin(_t * (1.2 + b) + i * 2.3))
			_fig.draw_texture_rect(star, Rect2(pts[i] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.95, 0.86, 0.85 * _in * (1.0 - 0.6 * _lift)))
	_draw_fall((_t - float(_fall[0])) / 1.05, _fall)
	_whirl.draw(_fig, star, _shade)

## a falling star: it slows as it goes, flares and burns out where it is, its trail melts after it (25.12, the user: its head
## used to stop dead while the tail ran on into it, as if it slid behind the edge of something)
func _draw_fall(u: float, f: Array) -> void:
	var star: Texture2D = _tx.star
	var big: float = f[4] if f.size() > 4 else 1.0
	if u >= 0.0 and u < 1.7 and float(f[0]) >= 0.0:
		var c := PackedVector2Array()
		var cl := PackedColorArray()
		var wide := PackedColorArray()
		const M := 22
		var head := 1.0 - pow(1.0 - minf(u, 1.0), 1.7)
		var live := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.62, 1.0, u))
		for i in M + 1:
			var v := head * i / M
			var g := _see(Vector2(float(f[1]) + float(f[3]) * 20.0 * big * v, float(f[2]) - 11.0 * big * v))
			c.append(Vector2(g.x, g.y))
			var back := (head - v)
			var tail := pow(clampf(1.0 - back / 0.42, 0.0, 1.0), 1.6) * live
			var glow := 0.07 * smoothstep(0.0, 0.45, v) * (1.0 - smoothstep(0.75, 1.4, u))   # what hangs in the air after it
			cl.append(Color(0.88, 0.94, 1.0, maxf(0.9 * tail, glow)))
			wide.append(Color(0.70, 0.84, 1.0, 0.20 * tail))
		if c[0].distance_to(c[M]) > 2.0:
			_fig.draw_polyline_colors(c, wide, 4.5 * big, true)
			_fig.draw_polyline_colors(c, cl, 1.5 * big, true)
		var r := big * (9.0 + 15.0 * exp(-pow((u - 0.66) / 0.10, 2.0))) * smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.66, 1.0, u))
		if r > 0.5: _fig.draw_texture_rect(star, Rect2(c[M] - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.94, 0.97, 1.0, minf(1.0, r / 5.0)))

## a cut ruby seen from above: eight facets, lit from the upper left as everything here is, the bright table in the middle
func _ruby(c: Vector2, r: float) -> void:
	var g := r * 2.6
	_fig.draw_texture_rect(_shade, Rect2(c - Vector2(g, g), Vector2(g, g) * 2.0), false, Color(0.95, 0.0, 0.07, 0.42 * _in))
	var rim := PackedVector2Array()
	for k in 9: rim.append(c + Vector2.from_angle(PI / 8.0 + TAU * k / 8.0) * r)
	for k in 8:
		var lit := 0.5 - 0.5 * sin(TAU * (k + 0.5) / 8.0 + PI / 8.0 + PI / 4.0)
		_fig.draw_colored_polygon(PackedVector2Array([c, rim[k], rim[k + 1]]), Color(0.42 + 0.55 * lit, 0.01 + 0.16 * lit, 0.05 + 0.16 * lit, _in))
	var t := PackedVector2Array()
	for k in 8: t.append(c + Vector2.from_angle(TAU * k / 8.0) * r * 0.48)
	_fig.draw_colored_polygon(t, Color(1.0, 0.30, 0.32, 0.9 * _in))
	rim.resize(9)
	_fig.draw_polyline(rim, Color(0.28, 0.0, 0.03, 0.8 * _in), 0.5, true)

## the eyes of a keeper beaten three times: embers in the engraving, now and then they flare
func _draw_eyes(a: int, at: Vector2, z: float) -> void:
	var star: Texture2D = _tx.star
	var beat := fposmod(_t + a * 3.1, 7.5)
	var up := smoothstep(0.0, 0.25, beat) * (1.0 - smoothstep(0.5, 2.0, beat))
	var k := (0.74 + 0.10 * sin(_t * 2.1 + a) + 0.05 * sin(_t * 5.3)) * _in
	for e: Array in EYES[a]:
		var p := at + (Vector2(float(e[0]), float(e[1])) / 1000.0 - Vector2(0.5, 0.5)) * z
		var r := maxf(float(e[2]) / 1000.0 * z, 1.7)
		var far := r * (2.6 + 1.6 * up)
		_fig.draw_texture_rect(_shade, Rect2(p - Vector2(far, far), Vector2(far, far) * 2.0), false, Color(1.0, 0.04, 0.05, 0.55 * k * (1.0 + 0.5 * up)))
		_fig.draw_texture_rect(_shade, Rect2(p - Vector2(r, r) * 1.15, Vector2(r, r) * 2.3), false, Color(1.0, 0.24, 0.12, k))
		var c := r * (2.0 + 2.6 * up)
		_fig.draw_texture_rect(star, Rect2(p - Vector2(c, c), Vector2(c, c) * 2.0), false, Color(1.0, 0.72, 0.55, 0.9 * k))

## the settlement of a mine reached, on the near hills under its constellation. Its people are up: every window has its own
## unsteady lamp, one goes out and another comes on, smoke leans from the chimney, now and then someone walks out with a lantern
func _draw_hamlet(a: int) -> void:
	var c := _see(Vector2(place(a).x + 5.0 * sin(a * 2.4 + 1.0), -20.6), _whirl.slip)
	if c.z < 0.3 or c.x < -90.0 * _zoom or c.x > size.x + 90.0 * _zoom or c.y > size.y: return
	var star: Texture2D = _tx.star
	var tx: Texture2D = _tx.hamlet
	var w := 172.0 * _zoom
	var h := w * tx.get_height() / tx.get_width()
	var flip := a % 2 == 1
	var o := Vector2(c.x - w / 2.0, c.y - h)
	var dim := 1.0 - 0.6 * _lift
	# the smoke first, behind the roofs: soft puffs rising, spreading, leaning with the wind
	var ch := Vector2(o.x + w * (0.33 if flip else 0.67), o.y + h * 0.22)
	for k in 7:
		var u := fposmod(_t * 0.085 + k / 7.0 + a * 0.13, 1.0)
		var r := (2.5 + 11.0 * u) * _zoom
		var p := ch + Vector2(16.0 * u * u + 2.2 * sin(_t * 0.6 + u * 7.0) * u, -52.0 * u) * _zoom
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
		var r := 16.0 * _zoom
		_fig.draw_texture_rect(star, Rect2(pane.get_center() - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.60, 0.24, 0.85 * on))
	# the lantern: out of the adit, along the hill, a stop, and home
	var walk := fposmod(_t + a * 9.0, 34.0)
	if walk < 24.0:
		var u := walk / 24.0
		var go_ := smoothstep(0.0, 0.42, u) * (1.0 - smoothstep(0.58, 1.0, u))
		var side := -1.0 if flip else 1.0
		var p := Vector2(c.x, c.y) + Vector2(side * (4.0 + 92.0 * go_), -3.5 + 4.0 * go_ - 0.9 * absf(sin(_t * 3.4)) * (1.0 if u < 0.42 or u > 0.58 else 0.0)) * _zoom
		var r := 8.0 * _zoom * minf(1.0, minf(u, 1.0 - u) * 14.0) * (1.2 + 0.1 * sin(_t * 9.0))
		_fig.draw_texture_rect(star, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.76, 0.42, dim))

# ---------------------------------------------------------------- a mine's card

## built as a find's card is (Reveal.stone_card): the mine's picture up to the frame, its name and place in the corner over
## it, the info panel over the picture's foot - the species, the keeper, the ways in. The frame - the windows' calm gold
## (a find's metals tell a gene's rarity: a mine has none)
func open(a: int) -> void:
	_sel = a
	_goal = a
	_tag_of = ""
	_tag.modulate.a = 0.0
	_turn_to(place(a))
	var A: Dictionary = Data.AREAS[a]
	var v := Ov.find_card()
	(Ov.get("_dim") as ColorRect).self_modulate.a = 0.35
	# (a find's card stands on a deep shadow, over a motley screen; here the sky is dark by itself and the shadow only ate its stars)
	for c in Ov.holder().get_children():
		if c is Panel and c.has_meta("halo"):
			var sh: StyleBoxFlat = (c as Panel).get_theme_stylebox("panel")
			sh.shadow_color = Color(0, 0, 0, 0.42)
			sh.shadow_size = 7
			sh.shadow_offset = Vector2(0, 2)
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
	var rb := _rubies(a, 22.0)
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
		# (its keeper beaten, a mine is whole: 24.12, the user)
		var s := MineView.job_steps(a) if p in built or bool(Save.d.boss_won[a]) else MineView.job_step(a, p)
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
