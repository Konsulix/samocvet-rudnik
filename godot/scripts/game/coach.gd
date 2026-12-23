class_name Coach
extends Control
## The tutorial's show on the board (docs/onboarding.md, "показ на поле"): the screen dims but for a few holes, a gloved
## hand shows the move, one line on a slate card. The dark is cut into plain rects (_cut) that also catch touches, so only
## the holes reach what is under them; with tap_any one touch anywhere closes it instead.

signal dismissed

const DIM := Color(0.02, 0.02, 0.03, 0.66)
const HAND := "res://assets/ui/kit/icons/hand.png"
const HAND_H := 80.0
const CYCLE := 1.9
## test runs (shots, autoplay, sims) go without the tutorial (main.gd)
static var off := false

var holes: Array[Rect2] = []
var radii: Array[float] = []   # each hole's corner (a disc: half its side)
## (9.12) what the holes show: lit themselves, breathing (a button, a plate) or hopping (a stone on the board) — no
## frame drawn round them any more (a frame on a button that has its own brass frame read as a frame in a frame)
var targets: Array = []
var _base := {}                # target id -> [modulate, scale] as found
var _dim: ColorRect
var tap_any := false
var _blocks: Array[Control] = []
var _card: PanelContainer
var _hand_from := Vector2.ZERO
var _hand_to := Vector2.ZERO
var _hand_on := false
var _t := 0.0
var _fade: Tween

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# the dark: soft-edged rounded holes and a warm light round them (shaders/coach_dim.gdshader); under the hand
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.show_behind_parent = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/coach_dim.gdshader")
	_dim.material = m
	add_child(_dim)

## dim all but `rects` (screen coordinates), with a line of text by them
## targets: the things in the holes (Controls, or the board's GemNodes), lit or hopping while the tip is up
func open(rects: Array, text: String, any := false, targets_: Array = []) -> void:
	_let_go()
	holes.clear()
	radii.clear()
	# (9.12) a hole of the thing's own shape, each part on its own: the goals plate a rounded box, the moves token a
	# disc — set on a Control as metas: coach_parts (its parts), coach_r (a corner), coach_circle. Stones keep `rects`
	var parts := []
	for t in targets_:
		if t is Control: parts.append_array((t as Control).get_meta("coach_parts", [t]))
	if parts.is_empty():
		for r in rects:
			holes.append(r.grow(0.0 if not targets_.is_empty() else 2.0))
			radii.append(minf(minf(r.size.x, r.size.y) * 0.3, 16.0))
	else:
		for pc: Control in parts:
			var r := pc.get_global_rect()
			if pc.get_meta("coach_circle", false):
				var dd := minf(r.size.x, r.size.y)
				holes.append(Rect2(r.get_center() - Vector2(dd, dd) * 0.5, Vector2(dd, dd)))
				radii.append(dd * 0.5)
			else:
				holes.append(r)
				# coach_cham: the corners cut at 45 degrees, that far along each side (the kit's plates and buttons)
				if pc.has_meta("coach_cham"): radii.append(-float(pc.get_meta("coach_cham")))
				else: radii.append(float(pc.get_meta("coach_r", minf(r.size.y * 0.2, 8.0))))
	targets = targets_.filter(func(t) -> bool: return is_instance_valid(t))
	# (no hole and no touch-anywhere: nothing to dim — as before, when the dark was drawn hole by hole)
	_dim.visible = not (holes.is_empty() and not any)
	tap_any = any
	_hand_on = false
	_cut()
	_place_card(text)
	visible = true
	if _fade: _fade.kill()
	modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.3)
	queue_redraw()

## the hand presses at `from` and slides to `to` (the same point: it taps)
func hand(from: Vector2, to: Vector2) -> void:
	_hand_from = from
	_hand_to = to
	_hand_on = true
	_t = 0.0

## a first-time note, once (Save.told(id)): the screen dims but for `hole` (if any), `text` on a card; a touch on the
## hole goes through to it, with no hole any touch closes it. Over everything but the windows (layer 19)
## (layer_n: over a window — Ov is layer 20 — a note on its button goes above it)
## any: the hole only shows the thing, a touch anywhere takes the note away and does nothing else (the lapidary's: the
## game waits under it)
static func note(at: Node, id: String, text: String, hole := Rect2(), layer_n := 19, target: CanvasItem = null, any := false) -> Coach:
	if off or Save.told(id) or not at.is_inside_tree(): return null
	Save.tell(id)
	var layer := CanvasLayer.new()
	layer.layer = layer_n
	at.add_child(layer)
	var c := Coach.new()
	layer.add_child(c)
	c.open([hole] if hole.has_area() else [], text, any or not hole.has_area(), [target] if target else [])
	c.close_on_hole = not any
	c.add_to_group("coach_note")
	c.dismissed.connect(layer.queue_free)
	return c

## (22.11) a note is on the screen: the guide's bubble waits for it (a quick tap had both up at once, one over the other)
static func up(at: Node) -> bool:
	for n in at.get_tree().get_nodes_in_group("coach_note"):
		if is_instance_valid(n) and (n as Coach).visible: return true
	return false

## a note taken away by what it pointed at going (its window closed under it — a finger pressed Build just before the
## note came and let go after: the note missed the press, the button took the release)
func drop() -> void:
	if not visible: return
	close()
	dismissed.emit()

## a note's hole touched: the touch goes on to what is under it, the note goes
var close_on_hole := false
func _input(e: InputEvent) -> void:
	if not close_on_hole or not visible: return
	var pressed: bool = e is InputEventMouseButton and e.pressed
	if not pressed: return
	for h in holes:
		if h.has_point(e.position):
			close()
			dismissed.emit()
			return

func close() -> void:
	if not visible: return
	_let_go()
	for b in _blocks: b.queue_free()
	_blocks.clear()
	if _fade: _fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, 0.2)
	_fade.tween_callback(func():
		visible = false
		_hand_on = false
		if _card: _card.queue_free()
		_card = null)

## the dark as bands across the screen: in each band, the spans between the holes that cross it
func _dark() -> Array[Rect2]:
	var vp := get_viewport_rect().size
	var ys: Array[float] = [0.0, vp.y]
	for h in holes:
		ys.append(clampf(h.position.y, 0.0, vp.y))
		ys.append(clampf(h.end.y, 0.0, vp.y))
	ys.sort()
	var out: Array[Rect2] = []
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		if y1 - y0 < 0.5: continue
		var spans: Array[Vector2] = []
		for h in holes:
			if h.position.y <= y0 and h.end.y >= y1: spans.append(Vector2(h.position.x, h.end.x))
		spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var x := 0.0
		for s in spans:
			if s.x > x: out.append(Rect2(x, y0, s.x - x, y1 - y0))
			x = maxf(x, s.y)
		if x < vp.x: out.append(Rect2(x, y0, vp.x - x, y1 - y0))
	return out

func _cut() -> void:
	for b in _blocks: b.queue_free()
	_blocks.clear()
	var parts: Array[Rect2] = _dark()
	if tap_any: parts = [Rect2(Vector2.ZERO, get_viewport_rect().size)]
	for r in parts:
		var b := Control.new()
		b.position = r.position
		b.size = r.size
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(_block_input)
		add_child(b)
		_blocks.append(b)

func _block_input(e: InputEvent) -> void:
	var pressed: bool = e is InputEventMouseButton and e.pressed
	if not pressed: return
	if tap_any and modulate.a > 0.6:
		close()
		dismissed.emit()
	elif _hand_on:
		_t = 0.0   # a touch off the holes: show the move again

func _place_card(text: String) -> void:
	if _card: _card.queue_free()
	_card = null
	if text == "": return
	var vp := get_viewport_rect().size
	var top := vp.y
	var bottom := 0.0
	for h in holes:
		top = minf(top, h.position.y)
		bottom = maxf(bottom, h.end.y)
	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := Kit.box("card", 0.0)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 13
	_card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	var w := minf(vp.x - 40.0, 330.0)
	var l := Kit.label(text, 17, UI.body_bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# the wrap needs its width up front, or it measures one word per line
	l.custom_minimum_size = Vector2(w - 36.0, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if tap_any:
		var more := Kit.label("Tap to continue", 12, UI.body_bold, Kit.DIM)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(more)
	_card.add_child(v)
	_card.custom_minimum_size = Vector2(w, 0)
	add_child(_card)
	# beside the holes, on the side with more room; placed again once the wrapped text has its height
	var above := top - UI.safe_top() > vp.y - bottom - UI.safe_bottom()
	var place := func():
		if not is_instance_valid(_card): return
		var h := _card.size.y
		var y := top - h - 18.0 if above else bottom + 18.0
		if holes.is_empty(): y = (vp.y - h) / 2
		_card.position = Vector2((vp.x - w) / 2, clampf(y, UI.safe_top() + 8.0, vp.y - h - UI.safe_bottom() - 8.0))
	_card.resized.connect(place)
	place.call()

func _process(dt: float) -> void:
	if not visible: return
	_t += dt
	var now := Time.get_ticks_msec() / 1000.0
	var breath := 0.5 + 0.5 * sin(now * 2.4)
	var m := _dim.material as ShaderMaterial
	var vp := get_viewport_rect().size
	_dim.global_position = Vector2.ZERO
	_dim.size = vp
	m.set_shader_parameter("size", vp)
	var hv: Array[Vector4] = []
	var rv: Array[float] = []
	for i in mini(holes.size(), 8):
		var h := holes[i]
		hv.append(Vector4(h.position.x, h.position.y, h.size.x, h.size.y))
		rv.append(radii[i] if i < radii.size() else 8.0)
	while hv.size() < 8:
		hv.append(Vector4.ZERO)
		rv.append(0.0)
	m.set_shader_parameter("n", mini(holes.size(), 8))
	m.set_shader_parameter("holes", hv)
	m.set_shader_parameter("radii", rv)
	m.set_shader_parameter("dim", Vector4(DIM.r, DIM.g, DIM.b, DIM.a))
	# the rays out of the thing's edge, when there is a thing (a hole with nothing named in it: just the dark)
	m.set_shader_parameter("glow_k", (0.8 + 0.3 * breath) if not targets.is_empty() else 0.0)
	m.set_shader_parameter("time", now)
	_lift(now, breath)
	queue_redraw()

## the things shown, lit in themselves (shaders/coach_lit.gdshader): a rim of light along their own edge, breathing,
## and now and then a soft band of light slowly crossing them. Nothing moves (9.12: a swell and a hop on top of the
## light were too much). What they had is put back on close (_let_go)
const LIT := preload("res://shaders/coach_lit.gdshader")
const SWEEP := 5.5              # s between the bands of light
const SWEEP_T := 1.8            # s a band takes to cross
func _lift(now: float, breath: float) -> void:
	var sw := fmod(now, SWEEP) / SWEEP_T
	if sw > 1.0: sw = -1.0
	for t in targets:
		if not is_instance_valid(t): continue
		var ci := t as CanvasItem
		var id := ci.get_instance_id()
		if not _base.has(id):
			var m := ShaderMaterial.new()
			m.shader = LIT
			var mk := ShaderMaterial.new()
			mk.shader = LIT
			mk.set_shader_parameter("rim_on", 0.0)
			# what is drawn inside it (a button's text and icons) takes the band, not the rim; a piece with its own
			# shader keeps it (9.12: a dynamite's fuse sparks are quads drawn by theirs — given ours, white squares)
			var kids := []
			for n in ci.find_children("*", "CanvasItem", true, false):
				var nc := n as CanvasItem
				if nc.material is ShaderMaterial and nc.material != BoardSprites.plain_material(): continue
				kids.append([nc, nc.material, nc.use_parent_material])
				nc.use_parent_material = false
				nc.material = mk
			_base[id] = [ci.material, kids, m, mk]
			ci.material = m
		var box: Rect2
		if ci is Control:
			var c := ci as Control
			box = Rect2(c.global_position, c.size * c.get_global_transform().get_scale())
		else:
			var g := ci as Node2D
			var half := Vector2.ONE * float(g.get("S") if g.get("S") != null else 46.0) * 0.5 * g.global_scale
			box = Rect2(g.global_position - half, half * 2.0)
		for mat: ShaderMaterial in [_base[id][2], _base[id][3]]:
			mat.set_shader_parameter("rect", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
			mat.set_shader_parameter("breath", breath)
			mat.set_shader_parameter("sweep", sw)

func _let_go() -> void:
	for t in targets:
		if not is_instance_valid(t): continue
		var ci := t as CanvasItem
		var id := ci.get_instance_id()
		if _base.has(id):
			ci.material = _base[id][0]
			for k: Array in _base[id][1]:
				if is_instance_valid(k[0]):
					(k[0] as CanvasItem).material = k[1]
					(k[0] as CanvasItem).use_parent_material = k[2]
	_base.clear()
	targets = []

func _exit_tree() -> void:
	_let_go()

func _draw() -> void:
	if _hand_on: _draw_hand()

## one stroke of the hand: comes in, presses, slides (or taps twice), lifts, fades, rests
func _draw_hand() -> void:
	var k := fmod(_t, CYCLE)
	var tap := _hand_from.distance_to(_hand_to) < 1.0
	var p := _hand_from
	var press := 0.0
	var a := 1.0
	if k < 0.25:
		a = k / 0.25
	elif k < 0.4:
		press = (k - 0.25) / 0.15
	elif k < 1.05:
		press = 1.0
		var u := (k - 0.4) / 0.65
		if tap: press = 1.0 - absf(sin(u * PI * 2.0)) * 0.9
		else: p = _hand_from.lerp(_hand_to, ease(u, -2.0))
	elif k < 1.25:
		p = _hand_to
		press = 1.0 - (k - 1.05) / 0.2
	elif k < 1.55:
		p = _hand_to
		a = 1.0 - (k - 1.25) / 0.3
	else:
		return
	var s := 1.0 - 0.12 * press
	if press > 0.5:
		draw_circle(p, 14.0 + 8.0 * press, Color(Kit.AMBER, 0.22 * a))
	var tex := Kit.tex_at(HAND) if ResourceLoader.exists(HAND) else null
	draw_set_transform(p + Vector2(4, 6) * (1.0 - press), -0.32, Vector2(s, s))
	if tex:
		var h := HAND_H
		var w := h * tex.get_width() / tex.get_height()
		# the fingertip is the picture's top middle
		draw_texture_rect(tex, Rect2(-w * 0.5, -2.0, w, h), false, Color(1, 1, 1, a))
	else:
		draw_circle(Vector2.ZERO, 11.0, Color(Kit.CREAM, 0.9 * a))
		draw_arc(Vector2.ZERO, 11.0, 0, TAU, 24, Color(0, 0, 0, 0.6 * a), 2.0, true)
	draw_set_transform(Vector2.ZERO)
