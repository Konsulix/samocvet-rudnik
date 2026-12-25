class_name Mines
extends Control
## (24.12) The second look of the tab: the first is the night sky (MinesSky); the switch over the tabs goes between them,
## the choice is kept (Save.d.mines_list).
## The Mines tab (16.12): a screen of its own, like the other tabs (it was a card over the mine). The mines in order,
## each a banner of its own painted picture (the atlas's banners, assets/atlas/banner_<a>.png) in a brass frame: its
## name, the kinds found, the boss's sign (an empty socket while he stands, a lock on a mine not
## reached). The one you work in is lit, a lantern hanging in its corner; the ones not reached dark; the last one "???".
## Concept: art/ui_redesign/mines/concept_a.png. A tap on a reached mine goes there (Main._go_mine).

signal go(screen: String)
signal pick(a: int)
signal view

var scroll: ScrollContainer
var _here: Control
var _top := 0.0      # how much of the list the top bar covers

func _ready() -> void:
	size = get_viewport_rect().size
	var bg := Atlas.SlateBg.new()
	bg.size = size
	add_child(bg)
	var root := VBoxContainer.new()
	root.size = size
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var under := Chrome.list_under_bar(self, root)
	scroll = under.scroll
	_top = under.top
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	(under.box as Control).add_child(list)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 2)
	list.add_child(top)
	for a in Data.AREAS.size():
		# (24.12, the user) a mine not reached is no more than the last, "???": what lies ahead is not told here either
		list.add_child(_banner(a if Atlas.is_open(a) else -1))
	list.add_child(_banner(-1))
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, 62)   # (the last banner clear of the switch of views)
	list.add_child(tail)
	var nav := Chrome.nav_bar("map", func(id: String): go.emit(id))
	root.add_child(nav)
	add_child(MinesSky.view_switch(self, nav.get_combined_minimum_size().y, false))
	# the mine you work in in view (it may be far down the list)
	_center.call_deferred()

func _center() -> void:
	await get_tree().process_frame
	if not is_instance_valid(_here) or not scroll: return
	var y := _here.position.y + _top + _here.size.y / 2.0 - (scroll.size.y + _top) / 2.0
	scroll.scroll_vertical = int(maxf(0.0, y))

## one mine's banner; a = -1: the mines still to come
func _banner(a: int) -> Control:
	var w := size.x - 24.0
	var cur := a == Save.area()
	var open := a >= 0 and Atlas.is_open(a)
	var h := w / 2.7   # every banner the same height: the medallions line up, one size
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
		# (only the kinds found: the jobs are all built in a mine you have passed — the boss opens after the last one)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(Kit.plaque("%d/%d" % [Atlas.found_in(a), (A.pool as Dictionary).size() if A.pool is Dictionary else (A.pool as Array).size()], "collection"))
		t.add_child(row)
	elif a >= 0:
		t.add_child(Atlas._shadowed("Not reached yet", 12, Color(Kit.DIM, 0.9)))
	var em := Atlas._emblem(Atlas._sign(a, open), 0.58, b)
	over.add_child(em)
	# the keeper's rubies on the medallion, as in the atlas and at the same places on its ring (25.12, the user)
	if open:
		var n := MinesSky.wins(a)
		em.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		em.draw.connect(func():
			var sg := em.size.x / 2.0
			for i in 3:
				var an := -PI / 2.0 + TAU * i / 3.0
				var c := em.size / 2.0 + Vector2(cos(an), sin(an)) * sg * AtlasBoard.RUBY_R
				em.draw_texture_rect(Kit.tex("gem_ruby" if i < n else "gem_socket"), Rect2(c - Vector2(10, 10), Vector2(20, 20)), false))
	if cur:
		_here = b
		_lit(b)
	if open:
		b.gui_input.connect(func(e: InputEvent): if Atlas._tapped(e):
			Sfx.play("tab")
			Sfx.buzz(8)
			if cur: go.emit("home")
			else: pick.emit(a))
	return b

## the mine you work in: a warm glow round its frame, breathing, and a lantern hanging in its corner
func _lit(b: Control) -> void:
	# one soft light behind the frame, round as the frame is (24.12, the user: it was six drawn rings over it, their corners
	# tighter than the brass)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(1.0, 0.7, 0.3, 0.5)
	st.set_corner_radius_all(24)
	st.shadow_color = Color(1.0, 0.7, 0.3, 0.42)
	st.shadow_size = 9
	ring.draw.connect(func(): ring.draw_style_box(st, Rect2(Vector2.ONE, ring.size - Vector2.ONE * 2.0)))
	b.add_child(ring)
	b.move_child(ring, 0)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "modulate:a", 0.5, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	# a miner's lantern hanging in the top-left corner: you dig here (no words needed)
	var l := KitLantern.new(40.0)
	l.hook = Vector2(34, 1)
	l.position = l.hook
	l.behind = true
	# under the banner's frame, over its picture (Atlas._picture_box: the picture, then the rim)
	var under := Control.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(l)
	b.add_child(under)
	b.move_child(under, 2)
