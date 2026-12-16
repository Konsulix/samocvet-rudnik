class_name Mines
extends Control
## The Mines tab (16.12): a screen of its own, like the other tabs (it was a card over the mine). The mines in order,
## each a banner of its own painted picture (the atlas's banners, assets/atlas/banner_<a>.png) in a brass frame: its
## name, its jobs built and kinds found, the boss's sign (an empty socket while he stands, a lock on a mine not
## reached). The one you work in is bigger and lit, "You are here"; the ones not reached dark; the last one "???".
## Concept: art/ui_redesign/mines/concept_a.png. A tap on a reached mine goes there (Main._go_mine).

signal go(screen: String)
signal pick(a: int)

var scroll: ScrollContainer
var _here: Control

func _ready() -> void:
	size = get_viewport_rect().size
	var bg := Atlas.SlateBg.new()
	bg.size = size
	add_child(bg)
	var root := VBoxContainer.new()
	root.size = size
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var pad := MarginContainer.new()
	for side in ["left", "right"]: pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_top", 10 + int(UI.safe_top()))
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	pad.add_child(col)
	col.add_child(Chrome.top_bar())
	scroll = UI.scroller()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 2)
	list.add_child(top)
	for a in Data.AREAS.size():
		list.add_child(_banner(a))
	list.add_child(_banner(-1))
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, 16)
	list.add_child(tail)
	root.add_child(Chrome.nav_bar("map", func(id: String): go.emit(id)))
	# the mine you work in in view (it may be far down the list)
	_center.call_deferred()

func _center() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_here) or not scroll: return
	var y := _here.position.y + _here.size.y / 2.0 - scroll.size.y / 2.0
	scroll.scroll_vertical = int(maxf(0.0, y))

## one mine's banner; a = -1: the mines still to come
func _banner(a: int) -> Control:
	var w := size.x - 24.0
	var cur := a == Save.area()
	var open := a >= 0 and Atlas.is_open(a)
	var h := w / (2.05 if cur else 2.7 if open else 3.4)
	var b := Atlas._picture_box(a, h, 0.0 if open else 0.5)
	var over := Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(over)
	# the name and the progress low on the left, over the picture's shade
	var t := VBoxContainer.new()
	t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	t.grow_vertical = Control.GROW_DIRECTION_BEGIN
	t.offset_left = 13
	t.offset_bottom = -9
	t.add_theme_constant_override("separation", 3)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(t)
	var nm := "???" if a < 0 else String(Data.AREAS[a].n)
	t.add_child(Atlas._shadowed(nm, 22 if cur else 19, Kit.AMBER if cur else Kit.CREAM if open else Kit.DIM))
	if open:
		var A: Dictionary = Data.AREAS[a]
		var jobs: Array = A.get("tasks", [])
		var built := 0
		for j: Array in jobs:
			if (Save.d.built[a] as Array).has(j[0]): built += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if jobs.size(): row.add_child(_chip("build", "%d/%d" % [built, jobs.size()]))
		row.add_child(_chip("collection", "%d/%d" % [Atlas.found_in(a), (A.pool as Dictionary).size() if A.pool is Dictionary else (A.pool as Array).size()]))
		t.add_child(row)
	elif a >= 0:
		t.add_child(Atlas._shadowed("Not reached yet", 12, Color(Kit.DIM, 0.9)))
	over.add_child(Atlas._emblem(Atlas._sign(a, open), 0.5 if cur else 0.58, b))
	if cur:
		_here = b
		_lit(b, over)
	if open:
		b.gui_input.connect(func(e: InputEvent): if Atlas._tapped(e):
			Sfx.play("tab")
			Sfx.buzz(8)
			if cur: go.emit("home")
			else: pick.emit(a))
	return b

## a small dark plate: an icon and a count
func _chip(icon: String, txt: String) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.025, 0.02, 0.72)
	st.border_color = Color(Kit.AMBER, 0.35)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 5
	st.content_margin_right = 8
	st.content_margin_top = 1
	st.content_margin_bottom = 1
	st.anti_aliasing = true
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Kit.icon(icon, 18))
	h.add_child(Kit.label(txt, 12, UI.body_bold, Kit.CREAM))
	p.add_child(h)
	return p

## the mine you work in: a warm glow round its frame, breathing, and "You are here" with a lantern in its corner
func _lit(b: Control, over: Control) -> void:
	# rings of brass light drawn round the frame, fainter outward (a filled shadow would cover the picture)
	var ring := Control.new()
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func():
		for i in 6:
			var st := StyleBoxFlat.new()
			st.draw_center = false
			st.set_corner_radius_all(15 + i * 2)
			st.set_border_width_all(2)
			st.set_expand_margin_all(i * 2.0 - 1.0)
			st.border_color = Color(1.0, 0.74, 0.32, 0.85 if i == 0 else 0.28 * pow(0.62, i))
			st.anti_aliasing = true
			ring.draw_style_box(st, Rect2(Vector2.ZERO, ring.size)))
	over.add_child(ring)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "modulate:a", 0.5, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	var tag := PanelContainer.new()
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0.05, 0.035, 0.02, 0.85)
	ts.border_color = Color(Kit.AMBER, 0.7)
	ts.set_border_width_all(1)
	ts.set_corner_radius_all(7)
	ts.content_margin_left = 4
	ts.content_margin_right = 9
	ts.content_margin_top = 1
	ts.content_margin_bottom = 1
	ts.anti_aliasing = true
	tag.add_theme_stylebox_override("panel", ts)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(Kit.icon("lantern", 20))
	h.add_child(Kit.label("You are here", 12, UI.body_bold, Kit.AMBER))
	tag.add_child(h)
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tag.offset_right = -12
	tag.offset_top = 10
	over.add_child(tag)
