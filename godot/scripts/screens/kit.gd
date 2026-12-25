class_name Kit
extends RefCounted
## The drawn UI kit (art/ui_kit: GPT sheets cut by kit_cut.py → assets/ui/kit): dark slate in iron and aged brass.
## Frames are KitBox nine-patches, so every plate, button and window keeps its corners on any phone and any size.

const DIR := "res://assets/ui/kit/"
## frame -> [left, top, right, bottom corners (picture px), picture px per point]
const FRAMES := {
	window = [78, 78, 78, 78, 3.0], card = [48, 48, 48, 48, 3.4], tab = [36, 36, 36, 36, 3.0], tile = [36, 36, 36, 36, 3.0], small = [36, 36, 36, 36, 3.0], row = [36, 36, 36, 36, 3.0],
	speech = [96, 112, 48, 44, 3.4], bar = [40, 36, 40, 36, 4.0], bar_bed = [40, 36, 40, 36, 4.0], bar_fill = [40, 36, 40, 36, 4.0], load_fill = [40, 36, 40, 36, 4.0], load_bed = [40, 36, 40, 36, 4.0],
	tab_on = [36, 36, 36, 36, 3.0], tile_on = [36, 36, 36, 36, 3.0], small_on = [36, 36, 36, 36, 3.0], row_on = [36, 36, 36, 36, 3.0],
	# (23.12) the buttons: the find card's, in the windows' calm gold (art/astra/find_frame.py); "<frame>_down": pressed
	btn_green = [42, 42, 42, 42, 3.0], btn_ruby = [42, 42, 42, 42, 3.0], btn_gold = [42, 42, 42, 42, 3.0], btn_dark = [42, 42, 42, 42, 3.0],
	 title = [56, 36, 56, 36, 3.0], capsule = [72, 44, 72, 44, 3.2],
	sq_gold = [42, 42, 42, 42, 3.0], sq_dark = [42, 42, 42, 42, 3.0],
	bubble = [46, 46, 46, 46, 3.0],
	# the same parchment drawn as a tall sheet (an achievement's sheet): its middle hardly stretches
	# (art/ui_kit/gen_parchment_tall.sh → cut_parchment.py)
	parchment_tall = [72, 72, 72, 72, 2.75],   # the guide's parchment note (GuideBubble; art/ui_kit/bubble/cut.py)
}
## plates whose round ends must keep their shape: scaled to the height, stretched only sideways (KitBox.fit_h)
const FIT_H := ["capsule", "bar", "bar_bed", "bar_fill", "load_fill", "load_bed"]
## plates with a round rivet on each short end: half the rivet's height in picture px, kept as drawn (KitBox.pin)
const PIN := {}
## panels drawn as a hollow frame over a tiled slate (art/ui_kit/slate_fill.py, hollow_frame.py; the tile —
## slate_tile.py): frame -> [frame picture, tile, how far in the tile starts (picture px)]. Their own slate middle,
## repeated to fit, showed its joins as stripes (playtest 31.10).
## (24.12, the user) the screens' own stone under all of them; a card (a row or a cell in a window) a shade deeper, as sunk in it
const FILLS := {window = ["window_gold", "stone_big", 13.0, 59.0], card = ["card", "stone_big", 8.0, 26.0], title = ["title", "stone_big", 7.0, 20.0],
	capsule = ["capsule", "stone_big", 4.0, 60.0]}
## where a small plate's stone is cut: an even stretch of it (24.12: its corner, where every plate began, falls from light
## to dark within a plate's width - it read as a shade inside)
const STONE_AT := Vector2(0, 780)
## frames whose middle is seamless (art/ui_kit/seam_mid.py) and repeats along these axes instead of stretching
const TILE := {}
const CREAM := Color("#f3e6c8")       # text on slate
const AMBER := Color("#e6c47e")       # calm brass, like the frames (was #ffc95a)
const DIM := Color("#a89c86")
const ON_GREEN := Color("#f6ffe8")

static var _tex := {}

## any picture by its path, kept like the kit's own
static func tex_at(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]

## a note that floats over other things (a ribbon's sheet, a toast): round, for it is not a button; its own stone, a
## shadow under it, the rim of what it belongs to - metal: a find's (Reveal.METALS), "" the interface's calm gold
static func note(metal := "", pad := 10.0) -> KitBox:
	var b := box("title", pad)
	if metal != "": b.tex = tex("find/%s/note" % metal)
	b.shadow = StyleBoxFlat.new()
	# (25.12, the user: a strip of light between the frame's foot and its shadow) the shadow lies 3 pt lower than the note:
	# hollow, it began that much under the frame. Filled, it goes on beneath it
	b.shadow.bg_color = Color(0, 0, 0, 0)
	b.shadow.set_corner_radius_all(9)
	b.shadow.shadow_color = Color(0, 0, 0, 0.6)
	b.shadow.shadow_size = 10
	b.shadow.shadow_offset = Vector2(0, 3)
	return b

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(DIR + name + ".png")
	return _tex[name]

## a frame as a style box; pad: the inner margin (points) around what sits in it, -1: just inside the frame.
## "<frame>_calm" is the same frame with calmer brass, matching the card frame's rim (art/ui_kit/calm_rim.py)
static func box(name: String, pad := -1.0, tint := Color.WHITE) -> KitBox:
	var pic := name
	name = name.trim_suffix("_calm").trim_suffix("_down")
	var f: Array = FRAMES[name]
	var b := KitBox.new()
	b.tex = tex(pic)
	if FILLS.has(name):
		var fl: Array = FILLS[name]
		b.tex = tex(fl[0])
		b.fill = tex(fl[1])
		b.fill_inset = float(fl[2])
		b.fill_r = float(fl[3])
		b.fill_k = 3.0 / float(f[4])     # (3 px a point: the stone is as wide as the screen, and never starts over in a wide card)
		if name != "window": b.fill_at = STONE_AT
		if name == "card": b.fill_tint = Color(0.74, 0.74, 0.75)
	b.margin = Vector4(float(f[0]), float(f[1]), float(f[2]), float(f[3]))
	b.s = float(f[4])
	b.modulate = tint
	b.tile = false     # tiled slate showed its seams as bands; stretched it reads as one stone
	b.fit_h = name in FIT_H
	b.pin = float(PIN.get(name, 0.0))
	var tl: String = TILE.get(name, "")
	b.tile_x = "x" in tl
	b.tile_y = "y" in tl
	var m := Vector4(b.margin.x, b.margin.y, b.margin.z, b.margin.w) / b.s
	if pad >= 0.0: m = Vector4(pad, pad, pad, pad)
	b.content_margin_left = m.x
	b.content_margin_top = m.y
	b.content_margin_right = m.z
	b.content_margin_bottom = m.w
	# (a button's face sits a point high on its socket, and goes two down when pressed: the words with it)
	if name.begins_with("btn_") or name.begins_with("sq_"):
		var dy := 1.0 if pic.ends_with("_down") else -1.0
		b.content_margin_top = maxf(0.0, m.y + dy)
		b.content_margin_bottom = maxf(0.0, m.w - dy)
	return b

## an icon from the kit (icons/<name>), fitted into a square of `size` points
static func icon(name: String, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("icons/" + name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return t

## the icon of a resource: coins, lives, iron, or the mine's own ore (gold at Old Adit, copper at Copper Mountain,
## pyrite ammonites at Whalebone Cove - gen_ammonite.sh, sulphur at Fire Horizon - art/ui_kit/gen_sulphur.sh, coal at
## Proval - art/ui_kit/gen_coal.sh)
static func res_icon(kind: String, size: float) -> TextureRect:
	return icon(res_name(kind), size)

static func res_name(kind: String) -> String:
	if kind in ["coin", "heart", "iron"]: return kind
	return {1: "copper", 2: "ammonite", 3: "sulphur", 4: "coal", 5: "silver", 6: "bone", 7: "flint"}.get(Save.area(), "gold")

## a button in a kit frame: btn_green (the main action), btn_gold, btn_dark, sq_gold, sq_dark, card, tab...
## Pressed it sinks a little darker; disabled it greys out.
static func button(text: String, frame := "btn_dark", font_size := 18, pad := -1.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", UI.display)
	b.add_theme_font_size_override("font_size", UI.step(font_size))
	var kind := frame.trim_suffix("_calm")
	var fc := ON_GREEN if kind in ["btn_green", "btn_ruby"] else Color("#211606") if kind in ["btn_gold", "sq_gold"] else CREAM
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fc)
	b.add_theme_color_override("font_disabled_color", Color("#94928b"))   # (every plate goes dark when off: a gold one's dark ink was lost on it)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.42))
	b.add_theme_constant_override("outline_size", 3 if kind != "btn_gold" else 0)
	b.add_theme_stylebox_override("normal", box(frame, pad))
	b.add_theme_stylebox_override("hover", box(frame, pad))
	var down := kind + "_down" if kind.begins_with("btn_") or kind.begins_with("sq_") or kind.trim_suffix("_on") in ["tab", "tile", "small", "row"] else frame
	for st in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, box(down, pad, Color.WHITE if down != frame else Color(0.78, 0.74, 0.68)))
	# (off: the plate standing as it stands, faded into the ground — 23.12, the user: sunk and dark it looked like a hole)
	b.add_theme_stylebox_override("disabled", box("btn_dark" if kind.begins_with("btn_") else frame, pad, Color(0.72, 0.72, 0.72, 0.42)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sfx.buzz(8)
		Sfx.play("click"))
	# (10.12) a price in its text (UI.price): the coin drawn in the gap left for it
	b.draw.connect(func(): _coin_in(b))
	return b

static func _coin_in(b: Button, coin: Texture2D = null) -> void:
	var at := b.text.find("\u2003")
	if at < 0: return
	var f := b.get_theme_font("font")
	var fs := b.get_theme_font_size("font_size")
	var tw := f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var st := b.get_theme_stylebox("normal")
	var ml := st.get_margin(SIDE_LEFT) if st else 0.0
	var mr := st.get_margin(SIDE_RIGHT) if st else 0.0
	var mt := st.get_margin(SIDE_TOP) if st else 0.0
	var mb := st.get_margin(SIDE_BOTTOM) if st else 0.0
	var x0 := ml + (b.size.x - ml - mr - tw) * 0.5
	var pre := f.get_string_size(b.text.substr(0, at), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# (10.12: the coin stands halfway between the dot before it and the number after it — the same gap on each side)
	var dot := b.text.rfind("·", at)
	var l := x0 + (f.get_string_size(b.text.substr(0, dot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if dot >= 0 else pre)
	var e := at + 1
	while e < b.text.length() and b.text[e] in [" ", "\u2009"]: e += 1
	var rgt := x0 + f.get_string_size(b.text.substr(0, e), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var c := Vector2((l + rgt) * 0.5, mt + (b.size.y - mt - mb) * 0.5)
	# (a size bigger than the letters, and a soft dark shadow under it: gold on the gold plate it got lost)
	var r := fs * 0.5 * 1.15
	var ct := coin if coin else tex("icons/" + res_name("coin"))
	# (25.12, the user: "a little flattened") the coin is taller than wide: its own shape, not a square
	var cs := ct.get_size() / maxf(ct.get_width(), ct.get_height()) * r * 2.2
	var rc := Rect2(c - cs * 0.5, cs)
	var al := 0.4 if b.disabled else 1.0
	for k in 3:
		var g := 1.5 + 1.2 * k
		b.draw_texture_rect(ct, Rect2(rc.position + Vector2(0.6, 1.2) - Vector2(g, g) * 0.5, rc.size + Vector2(g, g)), false, Color(0, 0, 0, 0.16 * al))
	b.draw_texture_rect(ct, rc, false, Color(1, 1, 1, al))

## a square button with a kit icon in it (close, plus, minus, gear...)
static func icon_button(name: String, size := 44.0, frame := "sq_dark") -> Button:
	var b := button("", frame, 16, 0.0)
	b.custom_minimum_size = Vector2(size, size)
	var ic := icon(name, size * 0.56)
	ic.size = Vector2(size * 0.56, size * 0.56)
	ic.position = Vector2(size * 0.22, size * 0.22)
	b.add_child(ic)
	b.draw.connect(func(): ic.modulate = Color(1, 1, 1, 0.35) if b.disabled else Color.WHITE)
	return b

## a label in the kit's colours: cream on slate, with a dark outline so it reads over the pictures
static func label(text: String, size := 16, font: Font = null, col := CREAM) -> Label:
	var l := UI.label(text, size, font if font else UI.body_bold, col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 4)
	return l

## the old miner's lantern hanging on a chain inside the top-left corner of a frame (the level window), swinging and
## flickering (KitLantern); `on` is a plain Control (not a container) holding the frame at its origin
static func lantern(on: Control, height := 60.0) -> void:
	var l := KitLantern.new(height)
	# the hook is behind the frame's rim: the chain comes out from under it and lies in its shade (24.12, the user: hung on
	# the face of the brass, the lantern looked stuck on)
	l.hook = Vector2(40, 1)
	l.behind = true
	l.position = l.hook
	# in an open card's holder: it follows the card's own opening (Ov.card fades and grows it)
	for c in on.get_children():
		if c is PanelContainer: l.follow = c
	if l.follow:
		l.modulate.a = l.follow.modulate.a
		var strip := Control.new()     # the frame's top rim once more, over the chain (only the brass: its shade is not doubled)
		strip.clip_contents = true
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.position = Vector2(-14, -l.hook.y)
		strip.size = Vector2(28, KitLantern.RIM)
		var fr := Control.new()
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fr.position = Vector2(14.0 - l.hook.x, 0)
		var st := box("window", 0.0) as KitBox
		st.fill = null
		fr.draw.connect(func():
			if is_instance_valid(l.follow): fr.draw_style_box(st, Rect2(Vector2.ZERO, l.follow.size)))
		l.follow.resized.connect(fr.queue_redraw)
		strip.add_child(fr)
		l.add_child(strip)
	on.add_child(l)

## a thin rule under a title: the bar with notched tails that runs under the genes (23.12: one line for all of the game)
static func rule(width := 220.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 8)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(func(): bar(c, Rect2(0, 1, c.size.x, 6)))
	return c

static func bar(c: CanvasItem, at: Rect2) -> void:
	var t := tex("underline")
	var ts := t.get_size()
	var e := ts.y * 0.5            # one end, its tail, in texture px
	var ep := at.size.y * 0.5      # and in points
	c.draw_texture_rect_region(t, Rect2(at.position, Vector2(ep, at.size.y)), Rect2(0, 0, e, ts.y))
	c.draw_texture_rect_region(t, Rect2(at.position + Vector2(ep, 0), Vector2(at.size.x - ep * 2, at.size.y)), Rect2(e, 0, ts.x - e * 2, ts.y))
	c.draw_texture_rect_region(t, Rect2(at.position + Vector2(at.size.x - ep, 0), Vector2(ep, at.size.y)), Rect2(ts.x - e, 0, e, ts.y))

## a screen's name (the mine's, the museum's…) on a slate plate in its frame; `sub`: a line under it (where the mine is)
static func title_plate(n: String, sub := "") -> Control:
	var p := PanelContainer.new()
	var st := box("title", 0.0)
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 1 if sub == "" else 3
	st.content_margin_bottom = 3 if sub == "" else 5
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(label(n, UI.FIGURE, UI.display, AMBER))
	if sub != "": v.add_child(label(sub, UI.TINY, UI.body_bold, DIM))
	for l: Label in v.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(v)
	return p

## the head of a screen that is a list (24.12, the user): one plate the whole way under the counters, so nothing is left bare
## beside the portrait — the name, a figure on the right. The way back is a button of its own before it (Chrome.list_under_bar)
## `worth`: a sum after the note, with the coin
static func head_plate(n: String, note: String, worth := "") -> Control:
	var p := PanelContainer.new()
	var st := box("title", 0.0)
	st.content_margin_left = 16
	st.content_margin_right = 14
	st.content_margin_top = 5
	st.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := label(n, UI.FIGURE, UI.display, AMBER)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	# the figures stand on the name's own line (24.12, the user): centred by their height, the smaller letters hung above it
	var side := MarginContainer.new()
	var foot := func(f: Font, s: int) -> float: return (f.get_ascent(s) - f.get_descent(s)) / 2.0
	var drop: float = foot.call(UI.display, UI.FIGURE) - foot.call(UI.body_bold, UI.NOTE)
	side.add_theme_constant_override("margin_top", roundi(drop * 2.0))
	var c := HBoxContainer.new()
	c.add_theme_constant_override("separation", 3)
	c.add_child(label(note, UI.NOTE, UI.body_bold, DIM))
	if worth != "":
		var gap := Control.new()
		gap.custom_minimum_size.x = 4
		c.add_child(gap)
		c.add_child(icon("coin", 16))
		c.add_child(label(worth, UI.NOTE, UI.body_bold, AMBER))
	side.add_child(c)
	h.add_child(side)
	p.add_child(h)
	return p

## a small label standing on a picture: the depth marks' own cast plate, an icon if there is one, a word or a count
static func plaque(text: String, ic := "", size := UI.NOTE, font: Font = null) -> PanelContainer:
	var p := PanelContainer.new()
	var st := box("title", 0.0)
	st.content_margin_left = 8 if ic != "" else 11
	st.content_margin_right = 11
	st.content_margin_top = 2
	st.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ic != "": h.add_child(icon(ic, 18))
	var l := label(text, size, font, CREAM)
	l.name = "text"
	h.add_child(l)
	p.add_child(h)
	return p

## a plate hung under the top bar on two brass chains from the middles of its coins' and ore capsules (the bar's
## "hooks"), as wide as the chains are apart; it sways a touch about the chains' tops
## `from` (0 or more): a wide one (head_plate): on the two ores' counters, from this far past the iron's left end to the bar's end
static func hanging(p: Control, bar: Control, from := -1.0) -> Control:
	var wide := from >= 0.0
	var hooks: Array = bar.get_meta("hooks", [])
	if wide:
		var caps: Dictionary = bar.get_meta("caps")
		hooks = [caps.iron, caps.ore]
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# the chains: from the hooks to the plate (drawn behind it)
	var ch := KitMetal.Taut.new()
	slot.add_child(ch)
	var sw := Control.new()     # the plate (a plain Control, so nothing resets it)
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(sw)
	# (24.12, the user: its edges ran in waves. Turned by half a degree, a rim is a stair of pixels, and the stairs crawl along
	# it with the sway; the letters jump likewise. So the plate is a picture of its own, drawn straight and twice as fine as the
	# screen, and that picture is turned: every edge comes out smooth)
	const PAD := 5.0
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.gui_disable_input = true
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	vp.add_child(p)
	p.position = Vector2(PAD, PAD)
	var pic := TextureRect.new()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.add_child(vp)
	pic.position = Vector2(-PAD, -PAD)
	sw.add_child(pic)
	pic.texture = vp.get_texture()
	const INSET := 24.0         # from the plate's ends to its chains
	const LINKS_SHOWN := 4.0    # links of chain left showing between the capsules and the plate
	const NARROW := 0.75        # the plate is this much of the chains' span: quieter, the chains lean in a little
	var ends := func() -> Array:
		# the hooks in the slot's own space: [left x, right x, top y]
		var a: Control = hooks[0]
		var b: Control = hooks[1]
		var ga := a.get_global_rect()
		var gb := b.get_global_rect()
		var o := slot.get_global_rect().position
		# under the middle of the capsule's slate, where its number is centred (Chrome.capsule)
		return [ga.position.x + Chrome.capsule_mid(ga.size.x) - o.x, gb.position.x + Chrome.capsule_mid(gb.size.x) - o.x, ga.end.y - 5.0 - o.y]
	var fit := func():
		p.custom_minimum_size.x = 0.0     # (its own need, not the width given before the bar was laid out)
		var m := p.get_combined_minimum_size()
		if hooks.size() == 2:
			var apart: float = (hooks[1] as Control).get_global_rect().get_center().x - (hooks[0] as Control).get_global_rect().get_center().x
			m.x = maxf(m.x, (apart + INSET * 2) * NARROW)
			if wide: m.x = maxf(m.x, bar.get_global_rect().end.x - (hooks[0] as Control).get_global_rect().position.x - from)
		p.custom_minimum_size.x = m.x
		slot.custom_minimum_size = m
		sw.size = m
		p.size = m
		var full := (m + Vector2(PAD, PAD) * 2.0).ceil()
		pic.size = full
		vp.size_2d_override = Vector2i(full)
		var px := slot.get_viewport().get_screen_transform().get_scale().x if slot.is_inside_tree() else 3.0
		vp.size = Vector2i((full * clampf(px, 1.0, 4.0) * 2.0).ceil())
	bar.resized.connect(func(): fit.call_deferred())
	# the bar over the chains: they come out from behind the capsules
	bar.z_index = 1
	var pull := [Callable()]
	# the plate's middle under the middle between the chains (the slot itself is centred on the screen)
	var place := func():
		if hooks.size() == 2 and slot.is_inside_tree():
			var e: Array = ends.call()
			sw.position.x = (float(e[0]) + float(e[1])) / 2 - sw.size.x / 2
			# pulled up close under the capsules: two links of chain show between them and the plate
			sw.position.y = float(e[2]) + 5.0 + (LINKS_SHOWN - (1.0 if wide else 0.0)) * 5.0 - 2.0
			if wide: sw.position.x = (hooks[0] as Control).get_global_rect().position.x + from - slot.get_global_rect().position.x
			sw.position = sw.position.round()
		pull[0].call()
	slot.item_rect_changed.connect(func(): place.call_deferred())
	fit.call()
	slot.tree_entered.connect(func(): fit.call_deferred())
	pull[0] = func():
		# in the slot's space: the hooks stay put, the chains' ends come down to the plate
		var xs: Array = [sw.position.x + INSET, sw.position.x + sw.size.x - INSET]
		var top := sw.position.y - 30.0
		if hooks.size() == 2 and slot.is_inside_tree():
			var e: Array = ends.call()
			xs = [float(e[0]), float(e[1])]
			top = float(e[2])
		sw.pivot_offset = Vector2((float(xs[0]) + float(xs[1])) / 2 - sw.position.x, top - sw.position.y)
		var xf := sw.get_transform()
		# down to the plate's own ends (it is narrower than the hooks are apart)
		var at: Array = [INSET * NARROW, sw.size.x - INSET * NARROW]
		if wide: at = [maxf(13.0, float(xs[0]) - sw.position.x), float(xs[1]) - sw.position.x]     # (straight down, clear of the corner)
		ch.pull([[Vector2(float(xs[0]), top), xf * Vector2(float(at[0]), 5)], [Vector2(float(xs[1]), top), xf * Vector2(float(at[1]), 5)]])
	var push := [0.0]
	var swing := func(r: float):
		sw.rotation = r + float(push[0])
		pull[0].call()
	var tw := sw.create_tween().set_loops()
	tw.tween_method(swing, -0.012, 0.012, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_method(swing, 0.012, -0.012, 2.2).set_trans(Tween.TRANS_SINE)
	# a push from the side (the atlas's page turned: AtlasPages): it swings off and settles
	slot.set_meta("push", func(k: float) -> void:
		sw.create_tween().tween_method(func(t: float) -> void: push[0] = k * 0.035 * sin(t * 6.0) * exp(-t * 2.2), 0.0, 2.6, 2.6))
	return slot

## tabs in the kit: a row of slate tiles in iron, the chosen one lit warm in brass (Collection, Depot)
static func tabs(list: Array, active: String, on_pick: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	for t in list:
		var id: String = t[0]
		var on := id == active
		var b := button(t[1], "small_on" if on else "small", 14, 0.0)
		b.add_theme_font_override("font", UI.body_bold)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, AMBER if on else DIM)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(func(): if not on: on_pick.call(id))
		h.add_child(b)
	return h
