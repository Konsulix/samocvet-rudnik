extends Node
## Shared look: fonts, the app theme, glass panels and the chunky game buttons.

## Two voices (25.12): Alegreya, a book type, says names, titles and buttons; Inter says figures, genes, notes and sentences.
## Both files are scaled to one letter height (Alegreya x1.18 with the line height of x1.04, Inter x0.94), so a size means the same in either.
var display: FontVariation   # Alegreya bold - names, titles, buttons
var body: FontVariation      # Inter - sentences and notes
var body_bold: FontVariation # Inter bold - genes, captions, words on tiles
var speech: FontVariation    # Alegreya medium - what a person says (the story scenes)
var figure: FontVariation    # Inter bold - a figure standing alone: moves, goals, coins, damage
var theme: Theme

const GOLD := Color("#e6c47e")   # calm brass, one with Kit.AMBER
const INK := Color("#f3e6c8")    # words: warm ivory (23.12, one with Kit.CREAM; was a cold white)
const MUTED := Color("#a89c86")  # notes: warm grey (was a bluish one)

## The six sizes of the interface's words (docs/ui-system.md). Every label and button asks here (`step`), so a size off the
## scale cannot be set by hand: 14 becomes 15, 20 becomes 22. Bigger than NAME are only the numbers of an event (a grade,
## a combo) — those are left as they are.
const TINY := 11      # on tiles and tabs
const NOTE := 13      # captions, genes, notes
const TEXT := 15      # sentences
const FIGURE := 18    # numbers and buttons
const TITLE := 22     # a window's title, a section
const NAME := 26      # a stone's or a boss's name
func step(size: int) -> int:
	if size > 30: return size
	return TINY if size <= 11 else NOTE if size <= 13 else TEXT if size <= 16 else FIGURE if size <= 19 else TITLE if size <= 23 else NAME
const GOOD := Color("#4cd480")

func _ready() -> void:
	body = _font("res://assets/fonts/Inter.ttf", 500)
	body_bold = _font("res://assets/fonts/Inter.ttf", 700)
	figure = body_bold
	display = _font("res://assets/fonts/Alegreya.ttf", 700)
	display.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}   # figures of one height
	display.fallbacks = [body_bold]
	display.spacing_space = 1     # its own word space is narrow: "Level 5" ran together
	speech = display.duplicate() as FontVariation
	speech.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	theme = Theme.new()
	theme.default_font = body
	theme.default_font_size = TEXT
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_stylebox("normal", "Button", glass(14))
	theme.set_stylebox("hover", "Button", glass(14, 0.75))
	theme.set_stylebox("pressed", "Button", glass(14, 0.85))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("disabled", "Button", glass(14, 0.4))
	theme.set_stylebox("panel", "PanelContainer", glass(16))
	get_tree().root.theme = theme
	# On iPhone (Metal, baked shaders) whatever the stock canvas shader draws after the first item with a custom
	# shader in a layer is lost: plates, text, buttons. So nothing is drawn with the stock shader at all: every
	# canvas item without a material of its own gets the stones' plain one (it draws exactly what the stock one does).
	get_tree().node_added.connect(_plain)

func _plain(n: Node) -> void:
	var ci := n as CanvasItem
	if ci == null or ci.material != null or ci.use_parent_material: return
	if ci.clip_children != CanvasItem.CLIP_CHILDREN_DISABLED: return
	ci.material = BoardSprites.plain_material()

## the screen's unsafe edges in layout units: the Dynamic Island / notch on top, the home indicator below.
## Only phones report them; screenshots on a desktop can fake one with the notch=TOP,BOTTOM key.
var fake_insets := Vector2(-1, -1)

func safe_top() -> float:
	return _insets().x

func safe_bottom() -> float:
	return _insets().y

func _insets() -> Vector2:
	if fake_insets.x >= 0.0:
		return fake_insets
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var win := DisplayServer.window_get_size()
	if win.y <= 0:
		return Vector2.ZERO
	var sa := DisplayServer.get_display_safe_area()
	var k := get_tree().root.get_visible_rect().size.y / float(win.y)
	return Vector2(maxf(0.0, sa.position.y) * k, maxf(0.0, win.y - sa.end.y) * k)

## a scroll area for touch: dragged with the finger, no desktop-style scroll bars
## a list that scrolls under the finger from anywhere on it, rows and buttons included (DragScroll)
func scroller(horizontal := false) -> ScrollContainer:
	var sc := DragScroll.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if horizontal else ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if horizontal else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	return sc

func _font(path: String, weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(path)
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

func glass(radius := 16, alpha := 0.66) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.055, 0.08, 0.125, alpha)
	s.border_color = Color(1, 1, 1, 0.14)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	s.set_content_margin_all(10)
	return s

## the big game button: gold, green, purple or plain glass
func button_style(kind: String, pressed := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	var top: Color = {gold = Color("#ffd77a"), green = Color("#4fcf6c"), purple = Color("#b48cff"), red = Color("#ff7a7a")}.get(kind, Color("#2c3c5a"))
	var edge: Color = {gold = Color("#7a4c08"), green = Color("#0f4a22"), purple = Color("#3e1f78"), red = Color("#6a1a1a")}.get(kind, Color("#0a0f18"))
	s.bg_color = top
	s.set_corner_radius_all(18)
	s.border_color = edge
	s.border_width_bottom = 2 if pressed else 6
	s.set_content_margin_all(12)
	s.content_margin_top = 14 if pressed else 12
	s.shadow_color = Color(top, 0.35) if kind in ["gold", "green"] else Color(0, 0, 0, 0.3)
	s.shadow_size = 10
	return s

## a quiet button for cards: dark glass with a thin coloured rim and coloured text (soft_gold, soft_green, ...);
## ghost_gold, ghost_purple...: quieter still, a neutral hairline and only the text in colour
func soft_style(c: Color, a: float, rim := 0.55) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(c, a)
	s.set_corner_radius_all(16)
	s.set_border_width_all(1)
	s.border_color = Color(c, rim)
	s.set_content_margin_all(10)
	return s

func button(text: String, kind := "glass", font_size := 20) -> Button:
	var b := Button.new()
	b.text = text
	if kind.begins_with("soft_") or kind.begins_with("ghost_"):
		var ghost := kind.begins_with("ghost_")
		var c: Color = {gold = GOLD, green = GOOD, purple = Color("#b48cff")}.get(kind.get_slice("_", 1), INK)
		b.add_theme_font_override("font", body_bold)
		b.add_theme_font_size_override("font_size", step(font_size))
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(st, c.lightened(0.15))
		b.add_theme_color_override("font_disabled_color", Color(c, 0.4))
		var bc := Color.WHITE if ghost else c
		var a0 := 0.03 if ghost else 0.08
		var rim := 0.12 if ghost else 0.55
		b.add_theme_stylebox_override("normal", soft_style(bc, a0, rim))
		b.add_theme_stylebox_override("hover", soft_style(bc, a0 * 1.8, rim))
		b.add_theme_stylebox_override("pressed", soft_style(bc, a0 * 3.0, rim))
		b.add_theme_stylebox_override("disabled", soft_style(bc, a0 * 0.4, rim))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(func():
			Sfx.buzz(8)
			Sfx.play("click"))
		return b
	b.add_theme_font_override("font", display if kind != "glass" else body_bold)
	b.add_theme_font_size_override("font_size", step(font_size))
	var dark := kind in ["gold", "green"]
	var fc := Color("#2a1a00") if kind == "gold" else Color("#06260f") if kind == "green" else INK
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fc)
	b.add_theme_color_override("font_disabled_color", Color(fc, 0.5) if dark else MUTED)
	if kind == "glass":
		b.add_theme_stylebox_override("normal", glass(16, 0.7))
		b.add_theme_stylebox_override("hover", glass(16, 0.8))
		b.add_theme_stylebox_override("pressed", glass(16, 0.9))
		b.add_theme_stylebox_override("disabled", glass(16, 0.35))
	else:
		b.add_theme_stylebox_override("normal", button_style(kind))
		b.add_theme_stylebox_override("hover", button_style(kind))
		b.add_theme_stylebox_override("pressed", button_style(kind, true))
		var dis := button_style(kind)
		dis.bg_color = Color(dis.bg_color, 0.45)
		b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sfx.buzz(8)
		Sfx.play("click"))
	return b

# ---------------------------------------------------------------- the stone look (marble and slate)

const STONE_INK := Color("#3b332a")       # text on marble
const STONE_MUTED := Color("#7d7264")

## a pale marble surface: buttons, pills, the moves disc
func marble(radius := 18, raised := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#ece6dc")
	s.border_color = Color("#cfc4b2")
	s.set_border_width_all(1)
	s.border_width_bottom = 4 if raised else 1
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.25, 0.18, 0.1, 0.22)
	s.shadow_size = 10
	s.shadow_offset = Vector2(3, 5)
	s.set_content_margin_all(10)
	return s

## dark slate with a thin gold rim: the goals panel
func slate(radius := 22) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#2c2f33")
	s.border_color = Color("#c9a35a")
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.2, 0.14, 0.08, 0.3)
	s.shadow_size = 12
	s.shadow_offset = Vector2(3, 6)
	s.set_content_margin_all(10)
	return s

func marble_button(text: String, font_size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", body_bold)
	b.add_theme_font_size_override("font_size", step(font_size))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, STONE_INK)
	b.add_theme_stylebox_override("normal", marble())
	b.add_theme_stylebox_override("hover", marble())
	var pr := marble(18, false)
	pr.bg_color = Color("#e2dbcf")
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sfx.buzz(8)
		Sfx.play("click"))
	return b

## how the game writes: the first letter big, the rest as in a sentence; names as names; never in capitals (24.12, the user)
func sentence(t: String) -> String:
	return t.substr(0, 1).to_upper() + t.substr(1)

func label(text: String, size := 16, font: Font = null, col := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else body)
	l.add_theme_font_size_override("font_size", step(size))
	l.add_theme_color_override("font_color", col)
	return l

# words over a picture (the board, a scene): one thin dark edge and a soft shadow for all of them (24.12: edges of 2 to 10,
# black and brown), and three colours - brass for praise and cascades, cream for plain numbers, ruby for blows and losses
const EDGE := 4
const EDGE_COL := Color(0.06, 0.04, 0.03, 0.88)
const RUBY := Color("#ff6b57")
func over_picture(l: Label) -> Label:
	l.add_theme_constant_override("outline_size", EDGE)
	l.add_theme_color_override("font_outline_color", EDGE_COL)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 7)
	return l

## a word in letters of brass (shaders/brass_text.gdshader), `fs` in points, not on the ladder; a glint crosses it once
func brass(text: String, fs: int, box: Vector2) -> Label:
	var l := over_picture(label(text, fs, display, Color.WHITE))
	l.add_theme_font_size_override("font_size", fs)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = box
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/brass_text.gdshader")
	m.set_shader_parameter("top", box.y * 0.5 - fs * 0.40)
	m.set_shader_parameter("foot", box.y * 0.5 + fs * 0.36)
	m.set_shader_parameter("wide", box.x)
	m.set_shader_parameter("glint", 0.0)
	l.material = m
	l.ready.connect(func(): l.create_tween().tween_property(m, "shader_parameter/glint", 1.0, 0.7).from(0.0).set_delay(0.12))
	return l

func title(text: String, size := TITLE) -> Label:
	var l := label(text, size, display)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 4)
	return l

## a Control that paints itself with `fn(ci)` — handy for icons drawn with GemArt
func icon(size_px: float, fn: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size_px, size_px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# icons are big sprites drawn small; and on iPhone a sprite with mipmaps whose sides are not a power of two
	# (the find's block, 287 px) came out plain white under the plain linear filter
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.draw.connect(func(): fn.call(c))
	return c

## (20.11) from five digits on, short: 10.5k, 123k, 1.2M (rounded down: never more than there is)
func fmt(n: int) -> String:
	var a := absi(n)
	var sg := "-" if n < 0 else ""
	if a >= 1000000:
		return sg + (("%.1f" % (floorf(a / 100000.0) / 10.0)).trim_suffix(".0") if a < 10000000 else str(a / 1000000)) + "M"
	if a >= 10000:
		return sg + (("%.1f" % (floorf(a / 100.0) / 10.0)).trim_suffix(".0") if a < 100000 else str(a / 1000)) + "k"
	var s := str(a)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out

func plural(n: int, one: String, many: String) -> String:
	return one if absi(n) == 1 else many

func coins(n: int) -> String:
	return "%s %s" % [fmt(n), plural(n, "coin", "coins")]

## (10.12) a price on a kit button: a coin drawn in place of the word — the em space here is where Kit.button puts it
const COIN := " · \u2003\u2009 "   # (25.12: a thin space more, the coin did not breathe; the dot kept, the coin just before the number: «Sell · ◆287»)
func price(n: int) -> String:
	return COIN + fmt(n)

func moves_text(n: int) -> String:
	return "%d %s" % [n, plural(n, "move", "moves")]
