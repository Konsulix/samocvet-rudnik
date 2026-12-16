class_name Lapidary
extends CanvasLayer
## The lapidary's wheel (16.12, branch `cutting`): a clear crystal cut into a round brilliant by the player's hand,
## not by a roll. The stone lies big as its gem, rough and frosted; under it a bar with a mark running to and fro and
## a green zone on it. A tap when the mark is in the zone grinds the next group of facets (SpecGem.STAGES: the pavilion
## first, the table last) — dead centre is Perfect, in the zone Good, outside it a chip. The stone sets how hard it is:
## a hard species (quartz, garnet, beryl) gives a wide zone, a soft one (fluorite, calcite, gypsum) a narrow one and a
## quicker mark; a chipped find narrows it again. Three Perfects in a row and the wheel runs in Flow — the zone wider,
## the mark slower, for the next two stages. Three chips and the stone cracks: the cut ends there, rough where it was
## not reached. At the end its grade (S, A, B, C, D) by how well every stage went — the gem keeps it (cq: its facets
## true or lopsided, its fire, SpecGem) and its price grows by it.
##   await Lapidary.run(stone)    — true if it was cut
## Only clear stones of the species in MOHS; the rest keep the old cutting card for now (opal, malachite… get their
## own games).

signal done(cut: bool)

## hardness on Mohs' scale: the clear species a lapidary would facet
const MOHS := {quartz = 7.0, smoky = 7.0, amethyst = 7.0, japan_quartz = 7.0, morion = 7.0, enhydro = 7.0,
	calcite = 3.0, dogtooth = 3.0, fluorite = 4.0, gypsum = 2.0, azurite = 3.5, garnet = 7.5, pyrope = 7.5,
	beryl = 7.5, aquamarine = 7.5, emerald = 7.5, sapphire = 9.0, ruby = 9.0, diamond = 10.0, cuprite = 3.5,
	celestine = 3.0, barite = 3.0, sphalerite = 3.5, rhodochrosite = 4.0, natrolite = 5.0, cinnabar = 2.5,
	proustite = 2.5, vivianite = 1.5, apatite = 5.0, sulphur = 2.0, aragonite = 3.5, olivine = 6.5, realgar = 1.5,
	wulfenite = 3.0, vanadinite = 3.0, crocoite = 2.5, dioptase = 5.0, tourmaline = 7.0, alexandrite = 8.5,
	whewellite = 2.5}

const PERFECT := 0.3      # the zone's middle part that is Perfect
const CHIPS := 3          # chips before it cracks
const FLOW_AT := 3        # Perfects in a row for Flow
const FLOW_STAGES := 2
const GRADES := [[0.93, "S"], [0.8, "A"], [0.64, "B"], [0.46, "C"], [0.0, "D"]]
const GRADE_COL := {S = Color("#ffd36a"), A = Color("#9ff0a8"), B = Color("#9fd0ff"), C = Color("#d8c8b0"), D = Color("#c08a7a")}
## test keys: lapi_auto=P — the wheel taps by itself, hitting the Perfect core with chance P (else Good, sometimes
## missing); for snapshots
static var auto := -1.0

var stone: Dictionary
var _view: SpecView
var _mat: ShaderMaterial
var _bar: Control
var _root: Control
var _stage_l: Label
var _say: Label
var _chips_l: Label
var _flow_l: Label
var _hint: Label
var _step := 0
var _scores: Array[float] = []
var _chips := 0
var _streak := 0
var _flow := 0           # stages left in Flow
var _t := 0.0
var _zone_c := 0.5
var _zone_w := 0.2
var _speed := 1.0
var _mark := 0.0
var _busy := false
var _over := false
var _rng := RandomNumberGenerator.new()
var _auto_t := 0.0
var _auto_at := 0.0       # (auto) where in the zone it means to tap this stage: 0 the middle, >1 outside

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

func _ready() -> void:
	layer = 30
	_rng.randomize()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("lapi_auto="): auto = float(a.split("=")[1])
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.gui_input.connect(_input_at)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.022, 0.03, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	var vs := _root.get_viewport_rect().size
	var title := Kit.label(Stones.name_of(stone), 22, UI.display, Kit.AMBER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 54)
	title.size = Vector2(vs.x, 30)
	_root.add_child(title)
	var sub := Kit.label("The lapidary's wheel · Mohs %s" % _mohs_text(), 13, UI.body, Kit.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 84)
	sub.size = Vector2(vs.x, 20)
	_root.add_child(sub)
	_view = SpecView.new(560)
	_view.zoomable = false
	_view.size = Vector2(vs.x - 20, vs.x - 20)
	_view.position = Vector2(10, 112)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_view)
	var o := Spec.of_stone(stone)
	o.cut = "brilliant"
	o.cut_stage = 0.0
	o.cq = 1.0
	_view.built.connect(_on_built)
	_view.show_spec(o)
	var y := 112.0 + vs.x - 10.0
	_stage_l = _line(y, 15, Kit.CREAM)
	_bar = Control.new()
	_bar.position = Vector2(30, y + 30)
	_bar.size = Vector2(vs.x - 60, 46)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_root.add_child(_bar)
	_say = _line(y + 86, 26, Kit.CREAM)
	_say.add_theme_font_override("font", UI.display)
	_chips_l = _line(y + 124, 14, Kit.DIM)
	_flow_l = _line(y + 146, 14, Color("#ffd36a"))
	_hint = _line(vs.y - 60, 13, Kit.DIM)
	var hint := _hint
	hint.text = "Tap when the mark is in the green"
	_next_stage()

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

func _on_built(p: Node3D) -> void:
	for n in p.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("gem"): _mat = (n as MeshInstance3D).material_override as ShaderMaterial
	if _mat: _mat.set_shader_parameter("stage", float(_step))
	_view.spin_v = 0.35

## how hard this stage is: the zone and the mark's speed from the stone
func _next_stage() -> void:
	if _step >= SpecGem.N:
		_finish(false)
		return
	var m: float = MOHS.get(String(stone.sid), 6.0)
	var integ := float(stone.get("integ", 100)) / 100.0
	_zone_w = clampf(0.09 + 0.026 * (m - 2.0), 0.08, 0.3) * (0.65 + 0.35 * integ)
	_speed = 0.75 + 0.05 * _step + (0.35 if m < 4.0 else 0.0)
	if _flow > 0:
		_zone_w *= 1.6
		_speed *= 0.72
	_zone_c = _rng.randf_range(_zone_w * 0.5 + 0.06, 1.0 - _zone_w * 0.5 - 0.06)
	var r := _rng.randf()
	_auto_at = 0.1 if r < auto else (0.7 if r < auto + (1.0 - auto) * 0.8 else 1.3)
	_stage_l.text = "%d / %d · %s" % [_step + 1, SpecGem.N, String(SpecGem.STAGES[_step]).capitalize()]
	_chips_l.text = "Chips: " + "● ".repeat(_chips) + "○ ".repeat(CHIPS - _chips)
	_flow_l.text = "FLOW ×%d" % _flow if _flow > 0 else ("Perfect streak %d / %d" % [_streak, FLOW_AT] if _streak > 0 else "")
	_busy = false

func _process(dt: float) -> void:
	if _over: return
	_t += dt * _speed
	# to and fro along the bar, slowing a little at its ends
	var u := fmod(_t, 2.0)
	_mark = u if u < 1.0 else 2.0 - u
	_bar.queue_redraw()
	if auto >= 0.0 and not _busy:
		_auto_t += dt
		var d := absf(_mark - _zone_c) / (_zone_w * 0.5)
		if _auto_t > 0.5 and absf(d - _auto_at) < 0.08: _hit()

func _input_at(e: InputEvent) -> void:
	var pressed := (e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) \
		or (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed)
	if pressed and not _over: _hit()

func _hit() -> void:
	if _busy or _over: return
	_busy = true
	_auto_t = 0.0
	var d := absf(_mark - _zone_c) / (_zone_w * 0.5)
	var score: float
	if d <= PERFECT:
		score = 1.0
		_streak += 1
		_say_it("Perfect!", Color("#ffd36a"))
		Sfx.play("reveal", 2)
		Sfx.buzz(25)
	elif d <= 1.0:
		score = 0.7 - 0.2 * (d - PERFECT) / (1.0 - PERFECT)
		_streak = 0
		_say_it("Good", Color("#9ff0a8"))
		Sfx.play("rock")
		Sfx.buzz(12)
	else:
		score = 0.15
		_streak = 0
		_chips += 1
		_say_it("Chip!", Color("#ff7a5c"))
		Sfx.play("bad")
		Sfx.buzz(60)
	_scores.append(score)
	_sparks(score)
	if _flow > 0: _flow -= 1
	if _streak >= FLOW_AT and _flow == 0:
		_flow = FLOW_STAGES
		_streak = 0
		_say_it("FLOW!", Color("#ffd36a"))
	# the stage's facets come up polished, flashing
	if _mat:
		_mat.set_shader_parameter("stage", float(_step + 1))
		_mat.set_shader_parameter("flash_stage", float(_step))
		_mat.set_shader_parameter("quality", _quality())
		var tw := create_tween()
		tw.tween_method(func(k: float): if _mat: _mat.set_shader_parameter("flash", k), 1.0, 0.0, 0.45)
	_step += 1
	if _chips >= CHIPS:
		_finish(true)
		return
	await get_tree().create_timer(0.32).timeout
	_next_stage()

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

func _sparks(score: float) -> void:
	var sp := CPUParticles2D.new()
	sp.position = _view.position + _view.size * Vector2(0.5, 0.72)
	sp.one_shot = true
	sp.explosiveness = 0.9
	sp.amount = 18 if score >= 1.0 else 9
	sp.lifetime = 0.55
	sp.spread = 80
	sp.direction = Vector2(0, -1)
	sp.initial_velocity_min = 90
	sp.initial_velocity_max = 260
	sp.gravity = Vector2(0, 520)
	sp.scale_amount_min = 1.5
	sp.scale_amount_max = 3.2
	sp.color = Color(2.0, 1.7, 1.0) if score >= 0.5 else Color(1.4, 0.6, 0.4)
	_root.add_child(sp)
	sp.emitting = true
	get_tree().create_timer(0.9).timeout.connect(sp.queue_free)

func _draw_bar() -> void:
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
	var q := _quality()
	if cracked:
		# the stages not reached stay rough: they count as poorly done
		var left := SpecGem.N - _scores.size()
		q = (q * _scores.size() + 0.25 * left) / SpecGem.N
	var g := _grade(q)
	# (a prototype's numbers, not tuned: D ~ as it was or less, C ~x1.3, B ~x1.9, A ~x2.6, S ~x3.3; a cracked stone x0.75)
	var mult := (0.6 + 2.9 * pow(q, 1.6)) * (0.75 if cracked else 1.0)
	var old := int(stone.value)
	stone.cut = "brilliant"
	stone.cq = snappedf(q, 0.01)
	stone.grade = g
	stone.value = roundi(float(old) * mult)
	Save.persist()
	if _mat:
		_mat.set_shader_parameter("stage", float(SpecGem.N))
		_mat.set_shader_parameter("quality", q)
		_mat.set_shader_parameter("flash_stage", -1.0)
	_view.spin_v = 1.4
	Sfx.play("reveal", 4 if g == "S" else 3 if g == "A" else 1)
	Sfx.buzz(120)
	_bar.visible = false
	_chips_l.text = ""
	_flow_l.text = ""
	_hint.text = ""
	_stage_l.text = "The stone cracked — finished as it is" if cracked else "Cut"
	_say_it(g, GRADE_COL[g])
	_say.add_theme_font_size_override("font_size", 64)
	var vs := _root.get_viewport_rect().size
	var val := _line(_say.position.y + 72, 16, Kit.CREAM)
	val.text = "%s  →  %s" % [UI.coins(old), UI.coins(int(stone.value))]
	var b := Ov.btn("Great" if g in ["S", "A"] else "Done", "green", func():
		done.emit(true)
		queue_free())
	b.position = Vector2(vs.x * 0.5 - 90, vs.y - 120)
	b.size = Vector2(180, 52)
	_root.add_child(b)
	if auto >= 0.0:
		await get_tree().create_timer(3.0).timeout
		if is_instance_valid(b): b.pressed.emit()
