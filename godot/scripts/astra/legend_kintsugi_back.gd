# The original back's tape, vial and picker. Only the support has changed:
# the very same fracture mesh is seen from behind, under the fittings.
extends SubViewport

const MEND_EVERY := CardKintsugi.MEND_EVERY
const DECALS := {
	"vial": preload("res://assets/ui/card_back/vial.png"),
	"plate": preload("res://assets/ui/card_back/plate.png"),
	"tape_0": preload("res://assets/ui/card_back/tape_0.png"),
	"tape_1": preload("res://assets/ui/card_back/tape_1.png"),
	"tape_2": preload("res://assets/ui/card_back/tape_2.png"),
	"tape_3": preload("res://assets/ui/card_back/tape_3.png"),
}

var s: Dictionary
var card: Control
var v: VBoxContainer
var row: Control
var _index := -1
var _gap: Control
var _rest := {}
var _back: Texture2D
var tiles := MeshInstance2D.new()
var _logo: TextureRect         # the game's plate (the trailer's GEMCORE), in the back's upper part, a shadow under it
var _logo_sh: TextureRect
var _mend: Button
var _gauge: Control
var _vial: TextureRect
var _plate: TextureRect
var _plate_l: Label
var _tapes: Array[TextureRect] = []


func build(frame: Control, box: VBoxContainer, data: Dictionary, back: Texture2D, actions: Control) -> void:
	card = frame
	v = box
	s = data
	row = actions
	_back = back
	add_child(tiles)
	_logo_sh = TextureRect.new()
	_logo = TextureRect.new()
	for t: TextureRect in [_logo_sh, _logo]:
		t.texture = preload("res://assets/ui/card_back/logo.png")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
	_logo_sh.modulate = Color(0, 0, 0, 0.55)
	# the mending's charge: a glass vial filling with molten gold (drawn by code under the glass), a brass plate under
	# it telling how far, taped on; the Mend button taped under it
	_gauge = Control.new()
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var liquid := ShaderMaterial.new()
	liquid.shader = preload("res://shaders/astra_kintsugi_vial.gdshader")
	_gauge.material = liquid
	_gauge.draw.connect(_draw_gauge)
	add_child(_gauge)
	_vial = _sprite("vial")
	_plate = _sprite("plate")
	_plate_l = Kit.label("", 14, UI.body_bold, Color(0.16, 0.09, 0.03))
	_plate_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate_l.add_theme_constant_override("outline_size", 0)
	_plate_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.add_child(_plate_l)
	_mend = Kit.button("Mend", "btn_dark", 17, 4.0)
	_mend.add_theme_color_override("font_color", Color(0.95, 0.76, 0.38))
	_mend.pressed.connect(_mend_pick)
	add_child(_mend)


func transfer() -> void:
	if is_instance_valid(row) and row.get_parent() == v:
		_index = row.get_index()
		_gap = Control.new()
		_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_gap.custom_minimum_size = Vector2(0,row.size.y)
		v.add_child(_gap)
		v.move_child(_gap,_index)
		for b: Button in ([row] if row is Button else row.find_children("*","Button",true,false)):
			_rest[b] = [b.rotation,b.pivot_offset,b.focus_mode]
			b.focus_mode = Control.FOCUS_NONE
		row.reparent(self,false)
		card.set_meta("back_row",row)
	_layout_back()


func restore() -> void:
	if is_instance_valid(row) and row.get_parent() == self and is_instance_valid(v):
		row.reparent(v,false)
		v.move_child(row,_index)
		for b: Button in _rest:
			if not is_instance_valid(b): continue
			b.rotation = _rest[b][0]
			b.pivot_offset = _rest[b][1]
			b.focus_mode = _rest[b][2]
		card.remove_meta("back_row")
		if is_instance_valid(_gap): _gap.free()


func _sprite(n: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = DECALS[n]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t

## a strip of tape across a corner of rect r (in the back's space; `at` 0 its top-left corner, 1 its bottom-right one —
## clear of the words in the middle), on top
func _tape(r: Rect2, at: float, k: int, lean: float) -> void:
	var t := _sprite("tape_%d" % (k % 4))
	t.size = Vector2(40, 18)
	t.pivot_offset = t.size * 0.5
	t.position = (r.position + Vector2(5, 5) if at < 0.5 else r.end - Vector2(5, 5)) - t.size * 0.5
	t.rotation = lean
	_tapes.append(t)


func art_rect(sz: Vector2) -> Rect2:
	var inner := sz - Vector2.ONE * Reveal.CARD_PAD * 2.0
	var ts := Vector2(_back.get_width(), _back.get_height())
	var k := maxf(inner.x / ts.x, inner.y / ts.y) * 1.02
	var d := ts * k
	return Rect2(Vector2.ONE * Reveal.CARD_PAD + (inner - d) * 0.5, d)

## the back's layout at the card's size: the art over all of it; at the foot the buttons, each taped at its ends,
## a little crooked; above them the Mend button, taped, and above that the vial of gold with its plate
func _layout_back() -> void:
	var sz := card.size
	for t in _tapes:
		if is_instance_valid(t): t.queue_free()
	_tapes.clear()
	var w := sz.x - 40.0
	var y := sz.y - 34.0
	var tk := 0
	if is_instance_valid(row) and row.get_parent() == self:
		row.position = Vector2(20, y - 48.0)
		row.size = Vector2(w, 48)
		# (each button crooked its own way, taped at both ends: the row lays them out, its children are rects)
		var bs: Array = row.find_children("*", "Button", true, false) if not row is Button else [row]
		var lean := [-0.05, 0.04, -0.03]
		for i in bs.size():
			var b := bs[i] as Button
			var br := Rect2(row.position + b.position, b.size) if b != row else Rect2(row.position, row.size)
			b.pivot_offset = b.size * 0.5
			b.rotation = lean[i % 3]
			_tape(br, 0.0, tk, -0.75 + lean[i % 3])
			_tape(br, 1.0, tk + 1, -0.7 + lean[i % 3])
			tk += 2
		y -= 48.0 + 30.0
	var can := v.has_meta("open_stone")
	var wait := CardKintsugi.mend_wait(s)
	_mend.position = Vector2(sz.x * 0.5 - 90.0, y - 50.0)
	_mend.size = Vector2(180, 50)
	_mend.pivot_offset = _mend.size * 0.5
	_mend.rotation = 0.03
	_mend.disabled = wait > 0 or not can
	_mend.text = "Mend" if wait == 0 and can else ("Keep it to mend" if not can else "Mend")
	_tape(Rect2(_mend.position, _mend.size), 0.0, tk, -0.75)
	_tape(Rect2(_mend.position, _mend.size), 1.0, tk + 1, -0.7)
	tk += 2
	y -= 50.0 + 26.0
	# the vial: 0.8 of the card's width, its plate under its middle
	var vw := sz.x * 0.78
	var vh := vw * 167.0 / 1051.0
	_vial.size = Vector2(vw, vh)
	_vial.position = Vector2((sz.x - vw) * 0.5, y - vh - 18.0)
	_vial.pivot_offset = _vial.size * 0.5
	_vial.rotation = -0.02
	_gauge.position = _vial.position
	_gauge.size = _vial.size
	_gauge.pivot_offset = _vial.pivot_offset
	_gauge.rotation = _vial.rotation
	_plate.size = Vector2(110, 110.0 * 167.0 / 326.0)
	_plate.position = Vector2(sz.x * 0.5 - 55.0, _vial.position.y + vh - 4.0)
	_plate_l.text = "Ready" if wait == 0 else "%d / %d" % [MEND_EVERY - wait, MEND_EVERY]
	# the plate: in the middle of what is free above the vial
	var lw := (sz.x - Reveal.CARD_PAD * 2.0) * 0.82
	var lh := lw * float(_logo.texture.get_height()) / float(_logo.texture.get_width())
	var ly := (Reveal.CARD_PAD + _vial.position.y) * 0.5 - lh * 0.5
	_logo.size = Vector2(lw, lh)
	_logo.position = Vector2((sz.x - lw) * 0.5, ly)
	_logo_sh.size = _logo.size
	_logo_sh.position = _logo.position + Vector2(2, 5)
	# (the vial's tapes across its brass caps, upright)
	for e: Array in [[0.07, 1.45], [0.93, 1.7]]:
		var t := _sprite("tape_%d" % ((tk + int(e[0] > 0.5)) % 4))
		t.size = Vector2(40, 18)
		t.pivot_offset = t.size * 0.5
		t.position = _vial.position + Vector2(_vial.size.x * float(e[0]), _vial.size.y * 0.5) - t.size * 0.5
		t.rotation = float(e[1])
		_tapes.append(t)
	_gauge.queue_redraw()

## the gold in the vial: how full; the liquid itself is the shader's (the hollow of the glass is there too)
func _draw_gauge() -> void:
	var k := clampf(1.0 - float(CardKintsugi.mend_wait(s)) / MEND_EVERY, 0.0, 1.0)
	if k <= 0.0: return
	var m := _gauge.material as ShaderMaterial
	m.set_shader_parameter("extent", _gauge.size)
	m.set_shader_parameter("amount", k)
	_gauge.draw_texture_rect(preload("res://assets/ui/card_back/vial.png"), Rect2(Vector2.ZERO, _gauge.size), false)


## the stones the mending can take: kept, broken (Chipped or Damaged), not mended yet, not swallowed, not this one
func _broken() -> Array:
	var out := []
	for st: Dictionary in Save.d.coll:
		if st == s or st.get("gulp", false) or st.get("mended", false): continue
		if int(st.get("integ", 100)) >= 70: continue   # (Chipped and Damaged: a Fine stone has nothing to fill)
		out.append(st)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("value", 0)) > int(b.get("value", 0)))
	return out

## Mend: a window of the broken stones to choose from; the one chosen is mended and its card opens on it, the gold
## running into its breaks
func _mend_pick() -> void:
	if _mend.disabled or not is_inside_tree() or CardKintsugi.mend_wait(s) > 0: return
	var opener: Callable = v.get_meta("open_stone")
	var list := _broken()
	if list.is_empty():
		Ov.toast("Nothing to mend: every stone is whole")
		return
	var me := s
	var w := Ov.card(350, Color(0.9, 0.66, 0.25))
	w.add_child(UI.title("Mend with gold", 22))
	w.add_child(Kit.rule())
	w.add_child(Ov.text("Gold fills its breaks: whole again, and worth a pristine stone.", 14))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, mini(3, ceili(list.size() / 3.0)) * 142.0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	w.add_child(sc)
	for st: Dictionary in list:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 134)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in ["normal", "hover", "focus", "disabled"]: b.add_theme_stylebox_override(k, Kit.box("btn_dark", 6.0))
		b.add_theme_stylebox_override("pressed", Kit.box("btn_dark", 6.0, Color(0.78, 0.74, 0.68)))
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_top = 6
		bv.offset_bottom = -6
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_theme_constant_override("separation", 1)
		# Like Museum.photo, with a bound method so leaving the grid before
		# its thumbnail finishes simply invalidates the callback.
		var ph := TextureRect.new()
		ph.custom_minimum_size = Vector2(84,84)
		ph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Spec.thumb(Spec.of_stone(st),ph.set_texture,ph)
		ph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bv.add_child(ph)
		var nl := Kit.label(Stones.name_of(st), 12, UI.display, Kit.CREAM)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nl.custom_minimum_size = Vector2(88, 0)
		bv.add_child(nl)
		var cond: Array = Stones.condition(int(st.get("integ", 100)))
		var cl := Kit.label(String(cond[1]), 11, UI.body_bold, [UI.GOOD, Kit.CREAM, Color("#f0b040"), Color("#ff6a5a")][clampi(Stones.CONDITION.find(cond), 0, 3)])
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(cl)
		b.add_child(bv)
		b.pressed.connect(func() -> void:
			CardKintsugi.mend(st, me)
			CardKintsugi.pour_id = int(st.id)
			Ov.close()
			opener.call(st))
		grid.add_child(b)
		if CardKintsugi.test_mend and grid.get_child_count() == 1:
			CardKintsugi.test_mend = false
			b.get_tree().create_timer(1.5).timeout.connect(func() -> void: if is_instance_valid(b) and b.is_inside_tree(): b.pressed.emit())
	var bk := Kit.button("Back", "btn_dark", 17, 4.0)
	bk.custom_minimum_size = Vector2(0, 48)
	bk.pressed.connect(func() -> void: opener.call(me))
	w.add_child(bk)
