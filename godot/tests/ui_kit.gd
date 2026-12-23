extends Control
## The interface's showcase: every piece of the kit in every state, on one sheet (docs/ui-system.md — the rules). Look at it
## after any change of the baker (art/astra/find_frame.py), Kit or Reveal; a new screen is put together from these.
##   godot --path godot --resolution 1000x880 res://tests/ui_kit.tscn -- save=x [shot=user://ui_kit.png]

var _y := 14.0
const SIGNS := ["back", "close", "gear", "plus", "minus"]

func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	set_anchors_preset(PRESET_FULL_RECT)
	var bg := Atlas.SlateBg.new()
	add_child(bg)
	bg.size = get_window().size
	_head("Buttons: rest, pressed, off")
	for k: Array in [["btn_green", "Play"], ["btn_gold", "Sell" + UI.price(1474)], ["btn_dark", "Back"], ["btn_ruby", "Fight"]]:
		var x := 14.0
		for st in 3:
			var b := Kit.button(String(k[1]), String(k[0]), 18, 4.0)
			if st == 1: b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
			b.disabled = st == 2
			_put(b, Rect2(x, _y, 226, 50))
			x += 238
		for i in 5:
			if k[0] == "btn_green": _put(Kit.icon_button(SIGNS[i], 44), Rect2(x + i * 50, _y, 44, 44))
			if k[0] == "btn_gold":
				var q := Kit.icon_button(SIGNS[i], 44)
				q.disabled = true
				_put(q, Rect2(x + i * 50, _y, 44, 44))
		_y += 58
	_head("Containers: window, card, tab, tab chosen, ring")
	var cx := 14.0
	for k: String in ["window", "card", "tab", "tab_on"]:
		_put(_panel(k), Rect2(cx, _y, 160, 110))
		cx += 172
	var r := TextureRect.new()
	r.texture = Kit.tex("ring")
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_put(r, Rect2(cx, _y, 100, 100))
	_y += 122
	_head("Plate, capsule, rule")
	_put(Kit.title_plate("Copper Mountain"), Rect2(14, _y, 230, 30))
	_put(Chrome.capsule("coin", "1,253"), Rect2(262, _y - 3, 130, 36))
	_put(Chrome.capsule("iron", "24"), Rect2(404, _y - 3, 110, 36))
	_put(Kit.rule(220), Rect2(540, _y + 11, 220, 8))
	_y += 48
	_head("A find's metals: the frame, its buttons, gene bars, glyphs, bookmarks; a rare gene's light")
	var mx := 14.0
	for i in 5:
		var m: String = Reveal.METALS[i]
		Reveal.metal = m
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Reveal._find_box("frame", 0.0))
		_put(p, Rect2(mx, _y, 186, 250))
		var nm := Kit.label(m.capitalize(), 20, UI.body_bold, Kit.CREAM)
		_put(nm, Rect2(mx + 16, _y + 12, 120, 26))
		var ln := Control.new()
		ln.draw.connect(func(): Reveal.stroke(ln, nm, 0.0, 52.0, Data.rarity_color(i).lightened(0.2)))
		_put(ln, Rect2(mx + 16, _y + 42, 60, 2))
		_put(Reveal.thin_close(true), Rect2(mx + 138, _y + 6, 44, 44))
		_put(Reveal.thin_heart({fav = i % 2 == 0}), Rect2(mx + 104, _y + 6, 44, 44))
		var c1 := Reveal.chip("Saturn", true, false, true)
		_put(c1, Rect2(mx + 18, _y + 80, 0, 0))
		GeneGlow.put(c1, GeneGlow.SUPER)
		var c2 := Reveal.chip("Anomaly", true, false, true)
		_put(c2, Rect2(mx + 96, _y + 80, 0, 0))
		GeneGlow.put(c2, GeneGlow.RARE)
		_put(Reveal.chip("Crested irises", false, false, true), Rect2(mx + 18, _y + 112, 0, 0))
		_put(Reveal.chip("Moss", false, true, true), Rect2(mx + 128, _y + 112, 0, 0))
		_put(Reveal.find_button("Sell", "gold"), Rect2(mx + 14, _y + 146, 76, 40))
		_put(Reveal.find_button("Keep", "green"), Rect2(mx + 96, _y + 146, 76, 40))
		_put(Reveal.find_button("Cut", "dark"), Rect2(mx + 14, _y + 194, 76, 40))
		var off := Reveal.find_button("Off", "dark")
		off.disabled = true
		_put(off, Rect2(mx + 96, _y + 194, 76, 40))
		mx += 194
	Reveal.metal = "gold"
	_y += 264
	_head("Words")
	var tx := 14.0
	for w: Array in [["Name 26", 26, UI.display, Kit.CREAM], ["Title 22", 22, UI.display, Kit.CREAM], ["Figure 18", 18, UI.display, Kit.AMBER], ["Text 15", 15, UI.body, Kit.CREAM], ["Caption 13", 13, UI.body_bold, Kit.AMBER], ["Note 13", 13, UI.body, Kit.DIM], ["Tiny 11", 11, UI.body_bold, Kit.CREAM], ["Good", 18, UI.display, UI.GOOD]]:
		var l := Kit.label(String(w[0]), int(w[1]), w[2], w[3])
		_put(l, Rect2(tx, _y, 0, 0))
		tx += l.get_minimum_size().x + 26
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await get_tree().create_timer(1.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a.substr(5))
			get_tree().quit()

func _head(t: String) -> void:
	_y += 8
	_put(Kit.label(t, 13, UI.body_bold, Kit.DIM), Rect2(14, _y, 0, 0))
	_y += 24

func _panel(k: String) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Kit.box(k, 0.0))
	var l := Kit.label(k, 13, UI.body_bold, Kit.AMBER if k == "tab_on" else Kit.CREAM)
	l.set_anchors_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func _put(c: Control, r: Rect2) -> void:
	add_child(c)
	c.position = r.position
	if r.size != Vector2.ZERO:
		c.custom_minimum_size = Vector2.ZERO
		c.size = r.size
