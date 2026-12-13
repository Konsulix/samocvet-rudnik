class_name CardDeathless
extends Control
## (12.12) Deathless (a human skull's legend: it falls to shards every seven seconds and gathers itself again —
## SpecSkullFx.Shatter) and its card. Now and then the card falls apart with it: the letters of the name one by
## one, the figures, the badges, the buttons come off and drop, knock, bounce and lie in a heap at the bottom of the
## panel; the frame, the window and the slate stay, empty. When the skull rises, the heap rises too — the last to
## fall first, the buttons last — each piece lit as it flies home by the light that runs along the skull's cracks.
## And sometimes it gathers itself not quite right: two letters of the name changed over, a figure askew, a badge
## upside down, a button off its place — and a moment later it all clicks into place.
## Not every round of the skull: the first about 20 s after the card opens, then every ~28 s; a tap on the skull and
## it falls at once (the skull with it). While the card lies in a heap its buttons are not pressed. The ✕ stays.
## Everything that falls is a picture of itself taken off the screen: the real labels and buttons stay where they
## are, hidden, and come back when the pieces are home.
## (12.12, the user's choice of two) While it lies in a heap a finger plays with it: a touch knocks the pieces up, a
## drag pushes them about; they settle again, and it all gathers itself anyway. And sometimes a needle falls out of
## the skull among them — Koschei's death. Tap it and it snaps: the light in the skull's cracks goes out, and this
## once it gathers itself slowly and grey, as if it hardly could (a secret award, «Death in a Needle»). Then it is
## deathless again.
## Keys: `dl_needle` the needle every time; `dl_break=S` its needle tapped S s after the card lies down;
## `dl_poke=S` a finger dragged through the heap S s after it lies down. And `dl_every=S` the card falls every S seconds (the first after S); `dl_tap=S` a tap every S seconds;
## `dl_glitch=swap|tilt|flip|shift|none` this wrong assembly every time.

const RIBBON_DIFF := preload("res://shaders/ribbon_diff.gdshader")
const FIRST := 20.0           # the first fall, after the card opens (s)
const EVERY := 28.0           # and then
const G := 2600.0             # gravity, pt/s²
const NEEDLE_P := 0.3          # how often the needle falls out
const POKE_R := 36.0           # a finger reaches the pieces this near
const LIE := 6.5              # from the fall to the rise (the skull waits in shards with it)
const RISE := 0.7             # one piece's flight home
const RISE_ALL := 1.25        # the whole heap's rising, from the first piece's start to the last's
const GLITCH_P := 0.5         # how often it gathers itself wrong
const HOLD_WRONG := 0.9       # the wrong assembly stands this long, then clicks right
const SNAP := 0.18
const LIFE := Color(0.45, 1.0, 0.75)   # bone.gdshader life_col: the light along the cracks

static var test_glitch := ""

var card: Control
var view: SpecView
var info: Control
var shatter: Node
var _needle: Dictionary = {}    # the needle's piece, while there is one
var _dead := false             # its needle broken: this round it gathers itself slowly and grey
var _rise_k := 1.0
var _drag := false
var _drag_at := Vector2.ZERO
var _test_needle := false
var _test_break := -1.0
var _test_poke := -1.0
var _down_t := 0.0
var _wrapped := false
var _fall_t := 0.0             # since the card began to fall
var _grp := 0                  # which word a letter was of (the wrong assembly changes over two of one word)
var _box: Control              # the falling copies
var _clip: Control             # the needle's: the panel, so it comes out from behind its rim
var _ground: StaticBody2D      # the panel's floor and sides, while it lies in a heap
var _glow: Control             # the light over the pieces as they fly home (additive)
var _pieces := []              # {node, size, home, aim, aim_r, pile, pile_r, delay, dur, land, rise_at, src, kind}
var _hidden := []              # [node, modulate.a, mouse_filter]
var _state := "whole"          # whole · falling · down · rising · wrong · snapping
var _st := 0.0                 # since the state began
var _since := 0.0              # since the last fall (or the card opened)
var _armed := false
var _next := FIRST
var _prev_t := -1.0
var _glitch := ""
var _clacks := 0.0
var _tap_every := 0.0
var _tap_in := 0.0
var _motes := []               # [pos, vel, born]
var _t := 0.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "deathless" or card_.has_meta("deathless_card"): return
	var sh := _find(p)
	if sh == null: return
	card_.set_meta("deathless_card", true)
	# (a tap on this skull is its: the callouts open from the badges, Reveal)
	p.set_meta("deathless_tap", true)
	var c := CardDeathless.new()
	c.card = card_
	c.view = view_
	c.info = info_
	c.shatter = sh
	card_.add_child(c)

static func _find(n: Node) -> Node:
	if n is SpecSkullFx.Shatter: return n
	for c in n.get_children():
		var f := _find(c)
		if f: return f
	return null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 6
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dl_every="):
			_next = float(ar.get_slice("=", 1))
		if ar.begins_with("dl_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("dl_glitch="): test_glitch = ar.get_slice("=", 1)
		if ar == "dl_needle": _test_needle = true
		if ar.begins_with("dl_break="): _test_break = float(ar.get_slice("=", 1))
		if ar.begins_with("dl_poke="): _test_poke = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	_box = Control.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	view.tapped.connect(_tap)
	tree_exiting.connect(_restore)

func _every() -> float:
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("dl_every="): return float(ar.get_slice("=", 1))
	return EVERY

## a tap on the skull: it falls now, and the card with it (if the skull is down already, at its next fall)
func _tap() -> void:
	if _state != "whole": return
	_armed = true
	var st := float(shatter.get("t"))
	if st > 2.95 and st < 5.2:
		shatter.set("t", 5.2)
		_prev_t = 5.2
	Sfx.buzz(14)

# ---------------------------------------------------------------- the fall

func _fall() -> void:
	_state = "falling"
	_since = 0.0
	_next = _every()
	_pieces.clear()
	_grp = 0
	_fall_t = 0.0
	_st = -10.0   # (held while the ribbons are taken off the screen)
	var to_me := get_global_transform().affine_inverse()
	# the silk ribbons in the panel's corners (the record's red, the last example's green): they are drawn against the
	# panel and cut by its shape, so they are taken off the screen — once with them, once without; what differs is
	# the ribbon, and how much it differs is how solid it is
	var ribbons: Array = info.find_children("*", "RecordRibbon", true, false).filter(func(n: Node) -> bool: return (n as Control).is_visible_in_tree())
	if not ribbons.is_empty():
		await RenderingServer.frame_post_draw
		if not is_instance_valid(info): return
		var vp := get_viewport()
		# (13.12: read back without stopping for the GPU — GpuRead; the copy is what was on screen when asked for)
		var with_img := await GpuRead.image(vp.get_texture())
		if not is_instance_valid(info) or with_img == null: return
		for rb: RecordRibbon in ribbons: rb.visible = false
		await RenderingServer.frame_post_draw
		if not is_instance_valid(info): return
		var without := await GpuRead.image(vp.get_texture())
		if not is_instance_valid(info) or without == null: return
		var bounds := Rect2i(Vector2i.ZERO, with_img.get_size())
		for rb: RecordRibbon in ribbons:
			var hang := rb._hang()
			var top := (rb.get_global_transform().affine_inverse() * info.global_position).y
			hang = hang.intersection(Rect2(hang.position.x, top, hang.size.x, hang.end.y - top))   # (its top is under the rim)
			var g := Rect2(rb.get_global_transform() * hang.position, hang.size)
			var xf := vp.get_final_transform() * rb.get_global_transform_with_canvas()
			var pr := Rect2i(xf * hang).intersection(bounds)
			if pr.size.x < 2 or pr.size.y < 2: continue
			var a_img := with_img.get_region(pr)
			var b_img := without.get_region(pr)
			# (13.12: the difference is taken by the GPU as it draws — a pixel loop in GDScript held the frame)
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(a_img)
			var dm := ShaderMaterial.new()
			dm.shader = RIBBON_DIFF
			dm.set_shader_parameter("without", ImageTexture.create_from_image(b_img))
			tr.material = dm
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.size = g.size
			_add(tr, to_me * g.get_center(), g.size, "bit", null)
			_hidden.append([rb, 1.0, rb.mouse_filter, true])
			rb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# the ✕ falls too (a copy drawn the same way); the real one stays where it was, unseen, and still closes the card
	for x: Node in card.find_children("*", "Button", true, false):
		if x.has_meta("thin_close") and (x as Control).is_visible_in_tree():
			var xb := x as Button
			var xc := Button.new()
			xc.size = xb.size
			for st in ["normal", "hover", "pressed", "focus"]: xc.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			xc.draw.connect(func() -> void: Reveal.draw_thin_close(xc))
			_add(xc, to_me * xb.get_global_rect().get_center(), xb.size, "bit", null)
			_hidden.append([xb, xb.modulate.a, xb.mouse_filter])
			xb.modulate.a = 0.0
	# the name, letter by letter (the user: every word falls apart into letters, not the title only)
	var nl := Reveal._name_l
	if is_instance_valid(nl) and card.is_ancestor_of(nl) and nl.is_visible_in_tree() and nl.text.strip_edges() != "":
		var clip := Rect2(nl.get_global_rect())
		var par := nl.get_parent() as Control
		if par and par.clip_contents: clip = clip.intersection(par.get_global_rect())
		_spell(nl, nl.text, _text_box(nl), func() -> Label: return _letter_of(nl), to_me, clip, "letter")
		_hide(nl)
	# and the short rule in the rarity's colour under the name
	for r: Node in card.find_children("*", "ColorRect", true, false):
		if r.has_meta("name_rule") and (r as Control).is_visible_in_tree():
			var rc := r as Control
			var rcp := rc.duplicate(Node.DUPLICATE_SCRIPTS) as Control
			rcp.size = rc.size
			_add(rcp, to_me * rc.get_global_rect().get_center(), rc.size, "bit", rc)
			_hide(rc)
	# the panel: its words and figures letter by letter, a badge's brass bar on its own, the buttons' plates, their
	# words letter by letter and their coin
	var items: Array = info.find_children("*", "Control", true, false).filter(func(n: Node) -> bool:
		if not (n is Label or n is BaseButton): return false
		if not (n as Control).is_visible_in_tree(): return false
		var up := n.get_parent()
		while up and up != info:
			if up is BaseButton: return false
			up = up.get_parent()
		return (n as Control).size.x > 2.0 and (n is BaseButton or (n as Label).text.strip_edges() != ""))
	# (13.12) a hundred copies made in one frame held it ~0.1 s: made a few frames over now (the fall's clock waits —
	# _st held — as it did for the ribbons; each word is hidden as its own copies are made, so nothing is missing)
	var slice := Time.get_ticks_usec()
	for n: Control in items:
		if Time.get_ticks_usec() - slice > 8000:
			await get_tree().process_frame
			if not is_instance_valid(info) or not is_instance_valid(n): return
			slice = Time.get_ticks_usec()
		if n is Button:
			var b := n as Button
			var cp := b.duplicate(Node.DUPLICATE_SCRIPTS) as Button
			cp.size = b.size
			cp.text = ""
			_add(cp, to_me * b.get_global_rect().get_center(), b.size, "button", b)
			var plate: Dictionary = _pieces.back()
			var n0 := _pieces.size()
			if b.text.strip_edges() != "": _button_words(b, to_me)
			for k in range(n0, _pieces.size()): (_pieces[k] as Dictionary).plate = plate
		elif n is Label:
			var l := n as Label
			var whole := Rect2(l.get_global_rect()).grow(4.0)
			if l.get_line_count() > 1 or not _spell(l, l.text, _text_box(l), func() -> Label: return _letter_of(l), to_me, whole, "letter"):
				var cp2 := l.duplicate(Node.DUPLICATE_SCRIPTS) as Control
				cp2.size = l.size
				_add(cp2, to_me * l.get_global_rect().get_center(), l.size, "word", l)
			if l.has_meta("chip"): _chip_bar(l, to_me)
		_hide(n)
	if _pieces.is_empty():
		_state = "whole"
		return
	# Koschei's death falls out of it now and then: a needle, from the skull in the window
	_needle = {}
	if _test_needle or rng.randf() < NEEDLE_P:
		var nd := Control.new()
		nd.size = Vector2(40.0, 7.5)
		nd.draw.connect(func() -> void: _draw_needle(nd))
		# (the user: it showed itself too plainly) it is not seen to fall from the skull: it slips out from behind
		# the panel's rim, as if from under the heap of bones in the window, and goes back the same way
		var vr := to_me * view.get_global_rect()
		var ir := to_me * info.get_global_rect()
		if not is_instance_valid(_clip):
			_clip = Control.new()
			_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_clip.clip_contents = true
			add_child(_clip)
			move_child(_clip, _box.get_index() + 1)
		_clip.position = ir.position
		_clip.size = ir.size
		var at := Vector2(vr.get_center().x + rng.randf_range(-40.0, 40.0), ir.position.y - 26.0)
		_add(nd, at, nd.size, "needle", null, Vector2.ZERO, _clip)
		_needle = _pieces.back()
	_heap()
	if not _needle.is_empty(): (_needle.node as Node).get_parent().move_child(_needle.node as Node, -1)
	Sfx.play("dl_fall")
	Sfx.buzz(30)
	_st = 0.0

## a letter of a label: a copy of it (its font, colour, outline, shadow) with no box and no drawing of its own
static func _letter_of(l: Label) -> Label:
	var c := l.duplicate(Node.DUPLICATE_SCRIPTS) as Label
	c.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	c.clip_text = false
	c.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	c.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	c.custom_minimum_size = Vector2.ZERO
	return c

## a text cut into its letters, each a piece of its own (the spaces left out); box: where the line stands in src.
## false if it could not be (no font)
func _spell(src: Control, text: String, box: Rect2, make: Callable, to_me: Transform2D, clip: Rect2, kind: String) -> bool:
	var font := src.get_theme_font("font")
	var fs := src.get_theme_font_size("font_size")
	if font == null: return false
	var fh := font.get_height(fs)
	_grp += 1
	for i in text.length():
		var ch := text[i]
		if ch in [" ", "\u2003", "\u2009", "\u00a0"]: continue
		var x0 := box.position.x + font.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w < 1.0: continue
		var lr := Rect2(x0, box.position.y, w, fh)
		var g := Rect2(src.get_global_transform() * lr.position, lr.size)
		if not clip.intersects(g): continue
		var l: Label = make.call()
		l.text = ch
		l.size = lr.size
		_add(l, to_me * g.get_center(), lr.size, kind, null)
		(_pieces.back() as Dictionary).grp = _grp
	return true

## a badge's brass bar under its word (Reveal.chip draws it from the label's draw signal), as a piece of its own
func _chip_bar(l: Label, to_me: Transform2D) -> void:
	var col := l.get_theme_color("font_color")
	var tint := Color.WHITE if col.is_equal_approx(Kit.AMBER) else Color(0.4, 0.37, 0.33, 0.55) if col.is_equal_approx(Kit.DIM) else Color(0.85, 0.8, 0.74, 0.85)
	var h := 6.0
	var bar := Control.new()
	bar.size = Vector2(l.size.x, h)
	var tex := Kit.tex("underline")
	bar.draw.connect(func() -> void:
		var ts := tex.get_size()
		var e := ts.y * 4.0 / 8.0
		var ep := h * 4.0 / 8.0
		var w := bar.size.x
		bar.draw_texture_rect_region(tex, Rect2(0, 0, ep, h), Rect2(0, 0, e, ts.y), tint)
		bar.draw_texture_rect_region(tex, Rect2(ep, 0, w - ep * 2, h), Rect2(e, 0, ts.x - e * 2, ts.y), tint)
		bar.draw_texture_rect_region(tex, Rect2(w - ep, 0, ep, h), Rect2(ts.x - e, 0, e, ts.y), tint))
	var at := l.get_global_transform() * Vector2(l.size.x * 0.5, l.size.y - h * 0.5 + 0.5)
	_add(bar, to_me * at, bar.size, "bit", null)

func _add(copy: Control, home: Vector2, sz: Vector2, kind: String, src: Node, off := Vector2.ZERO, into: Control = null) -> void:
	# the copy in a holder that turns about its middle
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size = sz
	h.pivot_offset = sz * 0.5
	h.position = home - sz * 0.5
	_quiet(copy)
	# its shadow on the slate: the same thing again, dark, a little down and right (shown while it lies or falls)
	var sh := copy.duplicate(Node.DUPLICATE_SCRIPTS) as Control
	if sh is Button: sh.draw.connect(func() -> void: Kit._coin_in(sh as Button))
	_quiet(sh)
	sh.position = off + Vector2(1.5, 3.0)
	sh.modulate = Color(0.0, 0.0, 0.0, 0.0)
	h.add_child(sh)
	copy.position = off
	h.add_child(copy)
	var org := Vector2.ZERO
	if into:
		into.add_child(h)
		org = into.position
		h.position -= org
	else:
		_box.add_child(h)
	_pieces.append({node = h, size = sz, home = home, aim = home, aim_r = 0.0, pile = home, pile_r = 0.0,
		delay = 0.0, dur = 0.5, rise_at = 0.0, kind = kind, src = src, landed = false, pos = home, rot = 0.0, lit = 0.0, heap_i = 0, shade = 0.0, shadow = sh, org = org})

## the highest the heap stands between two x (from the left of the floor)
static func _top_at(cols: PackedFloat32Array, x0: float, x1: float) -> float:
	var c0 := clampi(int(x0 / 2.0), 0, cols.size() - 1)
	var c1 := clampi(int(x1 / 2.0), 0, cols.size() - 1)
	var t := 0.0
	for c in range(c0, c1 + 1): t = maxf(t, cols[c])
	return t

## a button's words, letter by letter in its own font and colour, and its coin (Kit._coin_in) as a piece of its own
func _button_words(b: Button, to_me: Transform2D) -> void:
	var f := b.get_theme_font("font")
	var fs := b.get_theme_font_size("font_size")
	var nb := b.get_theme_stylebox("normal")
	var ml := nb.get_margin(SIDE_LEFT) if nb else 0.0
	var mr := nb.get_margin(SIDE_RIGHT) if nb else 0.0
	var mt := nb.get_margin(SIDE_TOP) if nb else 0.0
	var mb := nb.get_margin(SIDE_BOTTOM) if nb else 0.0
	var tw := f.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var th := f.get_height(fs)
	var box := Rect2(ml + (b.size.x - ml - mr - tw) * 0.5, mt + (b.size.y - mt - mb - th) * 0.5, tw, th)
	var make := func() -> Label:
		var l := Label.new()
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", fs)
		l.add_theme_color_override("font_color", b.get_theme_color("font_color"))
		l.add_theme_color_override("font_outline_color", b.get_theme_color("font_outline_color"))
		l.add_theme_constant_override("outline_size", b.get_theme_constant("outline_size"))
		return l
	_spell(b, b.text, box, make, to_me, Rect2(b.get_global_rect()).grow(4.0), "letter")
	# the coin: where Kit._coin_in puts it (between the dot before the gap and the number after it)
	var at := b.text.find("\u2003")
	if at < 0: return
	var dot := b.text.rfind("·", at)
	var lx := box.position.x + (f.get_string_size(b.text.substr(0, dot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if dot >= 0 else f.get_string_size(b.text.substr(0, at), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var e := at + 1
	while e < b.text.length() and b.text[e] in [" ", "\u2009"]: e += 1
	var rx := box.position.x + f.get_string_size(b.text.substr(0, e), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var c := Vector2((lx + rx) * 0.5, mt + (b.size.y - mt - mb) * 0.5)
	var r := fs * 0.5 * 1.15 * 1.1
	var coin := TextureRect.new()
	coin.texture = Kit.tex("icons/" + Kit.res_name("coin"))
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.size = Vector2(r, r) * 2.0
	_add(coin, to_me * (b.get_global_transform() * c), coin.size, "bit", null)

## where a label's text stands in it (one line: its width by the font, placed by its alignment)
static func _text_box(l: Label) -> Rect2:
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if font == null or l.get_line_count() > 1: return Rect2(Vector2.ZERO, l.size)
	var st := l.get_theme_stylebox("normal")
	var inner := Rect2(Vector2.ZERO, l.size)
	if st:
		inner = Rect2(st.get_margin(SIDE_LEFT), st.get_margin(SIDE_TOP), l.size.x - st.get_margin(SIDE_LEFT) - st.get_margin(SIDE_RIGHT), l.size.y - st.get_margin(SIDE_TOP) - st.get_margin(SIDE_BOTTOM))
	var tw := minf(inner.size.x, font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var th := font.get_height(fs)
	var x := inner.position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: x += (inner.size.x - tw) * 0.5
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: x += inner.size.x - tw
	var y := inner.position.y
	if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER: y += (inner.size.y - th) * 0.5
	elif l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM: y += inner.size.y - th
	return Rect2(x, y, tw, th)

static func _quiet(n: Node) -> void:
	if n is Control: (n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if n is BaseButton: (n as BaseButton).focus_mode = Control.FOCUS_NONE
	for c in n.get_children(): _quiet(c)

func _hide(n: Control) -> void:
	_hidden.append([n, n.modulate.a, n.mouse_filter])
	n.modulate.a = 0.0
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _restore() -> void:
	_drop_bodies()
	for h: Array in _hidden:
		var n: Control = h[0]
		if not is_instance_valid(n): continue
		if h.size() > 3: n.visible = true
		else: n.modulate.a = float(h[1])
		n.mouse_filter = h[2]
	_hidden.clear()
	for p: Dictionary in _pieces:
		if is_instance_valid(p.node): (p.node as Node).queue_free()
	_pieces.clear()

## (12.12, the user: «this block does not look fallen apart» — laid out by a height map the pieces stood in rows and
## towers.) Now they really fall: each piece a body (Godot 2D physics) the size of its letters, dropped on the
## panel's floor between its sides; they knock, tip over, lean on one another and come to rest in a heap of their own.
func _heap() -> void:
	var ir := get_global_transform().affine_inverse() * info.get_global_rect()
	var left := ir.position.x + 8.0
	var right := ir.end.x - 8.0
	var floor_y := ir.end.y - 7.0
	_ground = StaticBody2D.new()
	# (thick, not lines: a light piece pushed hard went through a line)
	for r: Rect2 in [Rect2(left - 60.0, floor_y, right - left + 120.0, 80.0),
			Rect2(left - 80.0, ir.position.y - 700.0, 80.0, floor_y - ir.position.y + 780.0),
			Rect2(right, ir.position.y - 700.0, 80.0, floor_y - ir.position.y + 780.0)]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.get_center()
		_ground.add_child(cs)
	add_child(_ground)
	var mat := PhysicsMaterial.new()
	mat.friction = 0.85
	mat.bounce = 0.12
	var order := range(_pieces.size())
	order.sort_custom(func(a: int, b: int) -> bool: return (_pieces[a].home as Vector2).y > (_pieces[b].home as Vector2).y)
	for oi in order.size():
		var p: Dictionary = _pieces[order[oi]]
		var sz: Vector2 = p.size
		var body := RigidBody2D.new()
		body.physics_material_override = mat
		body.position = p.home
		body.mass = 3.0 if String(p.kind) == "button" else 0.4
		body.linear_damp = 0.3
		body.angular_damp = 1.5
		body.freeze = true
		body.can_sleep = true
		var cs2 := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		# (a word's box is taller than its letters: the heap would stand on air)
		rect.size = sz * (Vector2(0.96, 0.94) if String(p.kind) == "button" else Vector2(0.92, 0.62))
		cs2.shape = rect
		body.add_child(cs2)
		add_child(body)
		p.body = body
		# a tremble, then it lets go: the lower things first, a little out of step
		p.delay = 0.08 + float(oi) / float(order.size()) * 0.3 + rng.randf() * 0.12
		p.heap_i = oi
		p.vy = 0.0
	# a button's words do not touch their own plate at first: they jump off it, then it falls
	for p: Dictionary in _pieces:
		if p.has("plate"):
			var pl: Dictionary = p.plate
			(p.body as RigidBody2D).add_collision_exception_with(pl.body)
			p.delay = float(pl.delay)
			pl.delay = float(pl.delay) + 0.18
			p.jump = true
	_clacks = 0.0

func _drop_bodies() -> void:
	for p: Dictionary in _pieces:
		if p.has("body") and is_instance_valid(p.body):
			var b := p.body as RigidBody2D
			p.pile = b.position
			p.pile_r = b.rotation
			b.queue_free()
		p.erase("body")
	if is_instance_valid(_ground): _ground.queue_free()

# ---------------------------------------------------------------- the rising

func _rise() -> void:
	_drop_bodies()
	_drag = false
	_rise_k = 2.4 if _dead else 1.0
	_state = "rising"
	_st = 0.0
	# the last to fall first: the top of the heap leaves first, the buttons last
	var n := _pieces.size()
	for p: Dictionary in _pieces:
		var k := 1.0 - float(p.heap_i) / maxf(1.0, float(n - 1))
		p.rise_at = k * (RISE_ALL - RISE) * _rise_k * (1.0 if n > 1 else 0.0) + rng.randf() * 0.06
		p.aim = p.home
		p.aim_r = 0.0
	_glitch = ""
	if _dead: pass
	elif test_glitch != "":
		_glitch = "" if test_glitch == "none" else test_glitch
	elif rng.randf() < GLITCH_P:
		_glitch = ["swap", "tilt", "flip", "shift"][rng.randi() % 4]
	_apply_glitch()
	Sfx.play("dl_mend")

func _apply_glitch() -> void:
	var by := func(kind: Array) -> Array: return _pieces.filter(func(p: Dictionary) -> bool: return String(p.kind) in kind)
	match _glitch:
		"swap":
			var ls: Array = by.call(["letter"])
			# two letters that are not the same letter, near one another
			var tries := 0
			while ls.size() >= 2 and tries < 20:
				tries += 1
				var i := rng.randi() % (ls.size() - 1)
				var a: Dictionary = ls[i]
				var b: Dictionary = ls[i + 1]
				if int(a.get("grp", -1)) != int(b.get("grp", -2)): continue
				if (a.size as Vector2).is_equal_approx(b.size) and tries < 12: continue
				var ah: Vector2 = a.home
				a.aim = Vector2((b.home as Vector2).x, ah.y)
				b.aim = Vector2(ah.x, (b.home as Vector2).y)
				return
			_glitch = "tilt"
			_apply_glitch()
		"tilt":
			var ws: Array = by.call(["letter", "word", "bit"])
			if ws.is_empty():
				_glitch = ""
				return
			var w: Dictionary = ws[rng.randi() % ws.size()]
			w.aim_r = rng.randf_range(0.18, 0.3) * (1.0 if rng.randf() < 0.5 else -1.0)
			w.aim = (w.home as Vector2) + Vector2(rng.randf_range(-5.0, 5.0), 4.0)
		"flip":
			var cs: Array = by.call(["letter"])
			if cs.is_empty():
				_glitch = ""
				return
			(cs[rng.randi() % cs.size()] as Dictionary).aim_r = PI
		"shift":
			var bs: Array = by.call(["button"])
			if bs.is_empty():
				_glitch = "tilt"
				_apply_glitch()
				return
			var b2: Dictionary = bs[rng.randi() % bs.size()]
			b2.aim = (b2.home as Vector2) + Vector2(rng.randf_range(9.0, 14.0) * (1.0 if rng.randf() < 0.5 else -1.0), -3.0)
			b2.aim_r = rng.randf_range(-0.07, 0.07)

func _done() -> void:
	_restore()
	if _dead:
		_dead = false
		shatter.set("dead", 0.0)
	_state = "whole"
	_st = 0.0

## the needle: dark steel, a bright edge along it, an eye at one end, sharp at the other, a cold glint
static func _draw_needle(c: Control) -> void:
	c.draw_set_transform(Vector2.ZERO, 0.0, c.size / Vector2(38.0, 7.0))
	var w := 38.0
	var y := 3.5
	var pts := PackedVector2Array([Vector2(0.0, y - 1.6), Vector2(w * 0.82, y - 1.1), Vector2(w, y), Vector2(w * 0.82, y + 1.1), Vector2(0.0, y + 1.6)])
	c.draw_colored_polygon(pts, Color(0.44, 0.46, 0.5))
	c.draw_line(Vector2(1.0, y - 0.9), Vector2(w * 0.9, y - 0.4), Color(0.86, 0.9, 0.95, 0.9), 0.7, true)
	c.draw_arc(Vector2(3.2, y), 2.4, 0.0, TAU, 14, Color(0.3, 0.32, 0.36), 1.3, true)
	c.draw_circle(Vector2(3.2, y), 1.0, Color(0.05, 0.05, 0.06))
	c.draw_circle(Vector2(w * 0.7, y - 0.6), 1.2, Color(1.0, 1.0, 1.0, 0.7))

func _input(e: InputEvent) -> void:
	if not (_state == "falling" or _state == "down") or _st < 0.0 or not is_visible_in_tree(): return
	var press := (e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch
	var move := e is InputEventMouseMotion or e is InputEventScreenDrag
	if not (press or move): return
	var le := make_input_local(e)
	var lp: Vector2 = le.get("position")
	if press:
		var down: bool = e.get("pressed")
		if not down:
			_drag = false
			return
		# (the real ✕ still closes the card)
		for h: Array in _hidden:
			var n: Control = h[0]
			if is_instance_valid(n) and n.has_meta("thin_close") and (get_global_transform().affine_inverse() * n.get_global_rect()).has_point(lp): return
		if not _near_heap(lp): return
		get_viewport().set_input_as_handled()
		if not _needle.is_empty() and is_instance_valid(_needle.node) and (_needle.pos as Vector2).distance_to(lp) < 20.0:
			_break_needle()
			return
		_drag = true
		_drag_at = lp
		_poke(lp, Vector2(0.0, -1.0) * 320.0, true)
	elif move and _drag:
		get_viewport().set_input_as_handled()
		var vel := (lp - _drag_at) / maxf(get_process_delta_time(), 1.0 / 120.0)
		_drag_at = lp
		_poke(lp, vel.limit_length(900.0) * 0.7, false)

func _near_heap(lp: Vector2) -> bool:
	if (get_global_transform().affine_inverse() * info.get_global_rect()).has_point(lp): return true
	for p: Dictionary in _pieces:
		if (p.pos as Vector2).distance_to(lp) < POKE_R: return true
	return false

## a finger among the pieces: those near it woken and knocked (a touch: up and away from it; a drag: along with it)
func _poke(lp: Vector2, push: Vector2, pop: bool) -> void:
	var hit := false
	for p: Dictionary in _pieces:
		if not p.has("body") or not is_instance_valid(p.body): continue
		var b := p.body as RigidBody2D
		var d := (p.pos as Vector2) - lp
		if d.length() > POKE_R: continue
		var k := 1.0 - d.length() / POKE_R
		b.freeze = false
		b.sleeping = false
		p.settled = false
		p.still = 0.0
		var light := 0.35 if String(p.kind) == "button" else 1.0
		if pop: b.linear_velocity += (d.normalized() * 160.0 + push) * k * light
		else: b.linear_velocity = b.linear_velocity.lerp(push, 0.5 * k * light)
		b.angular_velocity += rng.randf_range(-6.0, 6.0) * k * light
		hit = true
	if hit:
		# (it waits while it is played with)
		_fall_t = minf(_fall_t, LIE - 1.4)
		if pop:
			Sfx.play("dl_clack")
			Sfx.buzz(10)

## the needle snaps: two halves fly, the light in the skull's cracks goes out; this round it gathers itself slowly
func _break_needle() -> void:
	var nd: Dictionary = _needle
	_needle = {}
	var at: Vector2 = nd.pos
	var r := float(nd.rot)
	if nd.has("body") and is_instance_valid(nd.body): (nd.body as Node).queue_free()
	(nd.node as Node).queue_free()
	_pieces.erase(nd)
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.2
	for half in 2:
		var c := Control.new()
		c.size = Vector2(19.0, 7.0)
		var h := half
		c.draw.connect(func() -> void:
			c.draw_set_transform(Vector2(-19.0 * h, 0.0), 0.0, Vector2.ONE)
			_draw_needle_cut(c, h))
		var off := Vector2(cos(r), sin(r)) * (half * 2 - 1) * 10.0
		_add(c, at + off, c.size, "bit", null, Vector2.ZERO, _clip if is_instance_valid(_clip) else null)
		var p: Dictionary = _pieces.back()
		var body := RigidBody2D.new()
		body.physics_material_override = mat
		body.position = at + off
		body.rotation = r
		body.mass = 0.2
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(17.0, 3.0)
		cs.shape = rect
		body.add_child(cs)
		add_child(body)
		body.linear_velocity = Vector2(cos(r), sin(r)) * (half * 2 - 1) * 220.0 + Vector2(0.0, -260.0)
		body.angular_velocity = (half * 2 - 1) * 9.0
		p.body = body
		p.heap_i = 0
		p.shade = 1.0
		p.vy = 0.0
	_dead = true
	shatter.set("dead", 1.0)
	shatter.set("slow", 0.35)
	_fall_t = minf(_fall_t, LIE - 1.8)
	for i in 14: _motes.append([at, Vector2(rng.randf_range(-120.0, 120.0), rng.randf_range(-160.0, 20.0)), _t, false])
	Sfx.play("dl_break")
	Sfx.buzz(45)
	Awards.once("deathless_needle")

## one half of the needle (the eye's half or the point's): the whole drawn and cut at its middle
static func _draw_needle_cut(c: Control, half: int) -> void:
	var w := 38.0
	var y := 3.5
	if half == 0:
		c.draw_colored_polygon(PackedVector2Array([Vector2(0.0, y - 1.6), Vector2(19.0, y - 1.4), Vector2(18.0, y + 0.3), Vector2(19.0, y + 1.4), Vector2(0.0, y + 1.6)]), Color(0.36, 0.38, 0.42))
		c.draw_arc(Vector2(3.2, y), 2.4, 0.0, TAU, 14, Color(0.3, 0.32, 0.36), 1.3, true)
		c.draw_circle(Vector2(3.2, y), 1.0, Color(0.05, 0.05, 0.06))
	else:
		c.draw_colored_polygon(PackedVector2Array([Vector2(19.0, y - 1.4), Vector2(w * 0.82, y - 1.1), Vector2(w, y), Vector2(w * 0.82, y + 1.1), Vector2(19.0, y + 1.4), Vector2(20.0, y)]), Color(0.36, 0.38, 0.42))

# ---------------------------------------------------------------- each frame

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(card) or not is_instance_valid(info) or not is_instance_valid(shatter):
		queue_free()
		return
	_t += dt
	_st += dt
	var shown := view.is_visible_in_tree()
	if not shown:
		if _state != "whole": _done()
		_prev_t = -1.0
		return
	if _tap_every > 0.0 and _state == "whole":
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_tap()
	_since += dt
	if _since >= _next and _state == "whole": _armed = true
	# the skull's own round: it falls at 5.3 s, starts to rise at 1.2 s of the next round
	var st := float(shatter.get("t"))
	# (the user: let it all lie a while longer) the skull is kept in shards until the card has lain its time
	if _state == "falling" or _state == "down":
		_fall_t += get_process_delta_time()
		# (held by setting its clock back: a slow frame can jump it past any one moment)
		if _prev_t > st + 3.0: _wrapped = true   # it went round to its time on the ground
		if _fall_t < LIE and _wrapped and st > 1.0 and st < 3.0:
			shatter.set("t", 1.0)
			st = 1.0
	if not _dead and float(shatter.get("slow")) < 1.0 and st > 3.0: shatter.set("slow", 1.0)
	if _prev_t >= 0.0:
		var crossed_fall := _prev_t < 5.3 and st >= 5.3
		if crossed_fall and _armed and _state == "whole":
			_armed = false
			_wrapped = false
			_fall()
		elif (_state == "down" or (_state == "falling" and _st > 1.0)) and _wrapped and _fall_t >= LIE and st >= 1.2 and st < 3.5:
			_rise()
	_prev_t = st
	match _state:
		"falling": _drive_fall()
		"down": _drive_down()
		"rising": _drive_rise()
		"wrong":
			_drive_still()
			if _st >= HOLD_WRONG:
				_state = "snapping"
				_st = 0.0
				Sfx.play("dl_snap")
				Sfx.buzz(12)
		"snapping": _drive_snap()
	_motes = _motes.filter(func(m: Array) -> bool: return _t - float(m[2]) < 0.9)
	for m: Array in _motes:
		m[0] = (m[0] as Vector2) + (m[1] as Vector2) * dt
		m[1] = (m[1] as Vector2) * (1.0 - 1.5 * dt)
	_place()
	queue_redraw()
	_glow.queue_redraw()

func _drive_fall() -> void:
	var resting := 0
	for p: Dictionary in _pieces:
		if not p.has("body") or not is_instance_valid(p.body): continue
		var b := p.body as RigidBody2D
		var tt := _st - float(p.delay)
		var home: Vector2 = p.home
		if b.freeze:
			if tt < 0.0:
				# it trembles before it lets go
				var k := clampf(1.0 + tt / 0.25, 0.0, 1.0)
				p.pos = home + Vector2(sin(_t * 61.0 + home.x) * 1.2, cos(_t * 53.0 + home.y) * 0.8) * k
				p.rot = sin(_t * 47.0 + home.x) * 0.03 * k
				continue
			b.freeze = false
			# (a nudge each its own way: nothing falls quite straight)
			b.linear_velocity = Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-40.0, 20.0))
			b.angular_velocity = rng.randf_range(-3.0, 3.0) * (0.3 if String(p.kind) == "button" else 1.0)
			# (a plate left without its words is knocked askew by what falls on it)
			if String(p.kind) == "button":
				b.angular_velocity = rng.randf_range(1.6, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0)
				b.linear_velocity = Vector2(rng.randf_range(-70.0, 70.0), -60.0)
			if p.get("jump", false):
				b.linear_velocity = Vector2(rng.randf_range(-90.0, 90.0), -380.0)
				b.angular_velocity = rng.randf_range(-5.0, 5.0)
		# (back in touch with its plate once it is off it)
		# (12.12, the coin jumped about: put back in touch while still inside its fallen plate, it was shoved out
		# of it in jerks) — only once it is clear of the plate; if it never is, it stays on it untouched
		if p.get("jump", false) and tt > 0.3 and p.has("plate"):
			var pl: Dictionary = p.plate
			var pb: Variant = pl.get("body")
			if pb != null and is_instance_valid(pb):
				var pr := pb as RigidBody2D
				var d := (b.position - pr.position).rotated(-pr.rotation)
				var half := (pl.size as Vector2) * 0.5 + (p.size as Vector2) * 0.5 + Vector2(3.0, 3.0)
				if absf(d.x) > half.x or absf(d.y) > half.y:
					b.remove_collision_exception_with(pr)
					p.jump = false
			else:
				p.jump = false
		var v := b.linear_velocity
		# a knock: it was falling and has stopped short
		if float(p.vy) > 260.0 and v.y < 80.0:
			_clacks += 1.0
			if int(_clacks) % 3 == 1: Sfx.play("dl_clack")
			for i in 2: _motes.append([b.position + Vector2(rng.randf_range(-6.0, 6.0), 4.0), Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-40.0, -10.0)), _t, true])
		p.vy = v.y
		p.pos = b.position
		p.rot = b.rotation
		p.shade = clampf(float(p.shade) + get_process_delta_time() * 3.0, 0.0, 1.0)
		# (once it has lain still a moment it is set down for good: a heap of light bodies never quite stops
		# shivering)
		if b.sleeping or (v.length() < 8.0 and absf(b.angular_velocity) < 0.25):
			p.still = float(p.get("still", 0.0)) + get_process_delta_time()
			if float(p.still) > 0.25 and _st > 0.8:
				b.set_deferred("freeze", true)
				p.settled = true
		else:
			p.still = 0.0
		if p.get("settled", false): resting += 1
	if _st > 1.0 and (resting == _pieces.size() or _st > 3.2):
		for p: Dictionary in _pieces:
			if p.has("body") and is_instance_valid(p.body): (p.body as RigidBody2D).set_deferred("freeze", true)
		_state = "down"
		_st = 0.0
		_down_t = 0.0

func _drive_down() -> void:
	_down_t += get_process_delta_time()
	for p: Dictionary in _pieces:
		if p.has("body") and is_instance_valid(p.body):
			var b := p.body as RigidBody2D
			p.pos = b.position
			p.rot = b.rotation
			# (stirred by a finger: it settles and is set down again)
			if not b.freeze:
				var v := b.linear_velocity
				if v.length() < 8.0 and absf(b.angular_velocity) < 0.25:
					p.still = float(p.get("still", 0.0)) + get_process_delta_time()
					if float(p.still) > 0.3: b.set_deferred("freeze", true)
				else:
					p.still = 0.0
				if float(p.get("vy", 0.0)) > 260.0 and v.y < 80.0: Sfx.play("dl_clack")
				p.vy = v.y
		else:
			p.pos = p.pile
			p.rot = p.pile_r
	# (test keys: a finger through the heap, a tap on the needle)
	if _test_poke >= 0.0 and _down_t >= _test_poke:
		_test_poke = -1.0
		var ir := get_global_transform().affine_inverse() * info.get_global_rect()
		var tw := create_tween()
		_drag = true
		_poke(Vector2(ir.position.x + 30.0, ir.end.y - 20.0), Vector2(0, -320), true)
		tw.tween_method(func(x: float) -> void:
			var lp := Vector2(lerpf(ir.position.x + 30.0, ir.end.x - 30.0, x), ir.end.y - 22.0)
			_poke(lp, Vector2(700.0, -120.0), false), 0.0, 1.0, 0.5)
	if _test_break >= 0.0 and _down_t >= _test_break and not _needle.is_empty():
		_test_break = -1.0
		_break_needle()

func _drive_still() -> void:
	for p: Dictionary in _pieces:
		p.pos = p.aim
		p.rot = p.aim_r
		p.lit = maxf(0.0, float(p.lit) - get_process_delta_time() * 1.5)

func _drive_rise() -> void:
	var all_home := true
	for p: Dictionary in _pieces:
		var tt := _st - float(p.rise_at)
		var pile: Vector2 = p.pile
		var aim: Vector2 = p.aim
		if tt < 0.0:
			# a shiver in the heap before it goes
			var k := clampf(1.0 + tt / 0.3, 0.0, 1.0)
			p.pos = pile + Vector2(sin(_t * 70.0 + pile.x) * 1.0, 0.0) * k
			p.rot = p.pile_r
			p.lit = 0.3 * k
			all_home = false
			continue
		var u := clampf(tt / (RISE * _rise_k), 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 3.0)
		var arc := sin(u * PI) * -26.0
		p.pos = pile.lerp(aim, e) + Vector2(sin(u * PI) * 8.0 * signf(aim.x - pile.x), arc)
		p.shade = 1.0 - e
		# the shortest way round to its own turn
		var from := float(p.pile_r)
		var to := float(p.aim_r)
		var d := wrapf(to - from, -PI, PI)
		p.rot = from + d * e
		p.lit = 0.0 if _dead else sin(u * PI) * 1.0 + (1.0 - u) * 0.3
		if u >= 1.0:
			p.lit = maxf(0.0, 1.0 - (tt - RISE * _rise_k) / 0.4)
			p.rot = to
			if tt < RISE * _rise_k + 0.4: all_home = false
		else:
			all_home = false
			if not _dead and rng.randf() < 0.25: _motes.append([p.pos + Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-4.0, 4.0)), Vector2(0.0, -20.0), _t, false])
	if all_home:
		if _glitch != "":
			_state = "wrong"
			_st = 0.0
		else:
			_done()

func _drive_snap() -> void:
	var u := clampf(_st / SNAP, 0.0, 1.0)
	# back to its place with a little overshoot
	var e := 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
	for p: Dictionary in _pieces:
		var aim: Vector2 = p.aim
		var home: Vector2 = p.home
		if aim == home and is_zero_approx(float(p.aim_r)): continue
		p.pos = aim.lerp(home, e)
		p.rot = lerpf(float(p.aim_r), 0.0, e)
		p.lit = 0.8 * (1.0 - u)
	if u >= 1.0:
		_done()

func _place() -> void:
	for p: Dictionary in _pieces:
		var h := p.node as Control
		if not is_instance_valid(h): continue
		var sz: Vector2 = p.size
		h.position = (p.pos as Vector2) - sz * 0.5 - (p.get("org", Vector2.ZERO) as Vector2)
		h.rotation = float(p.rot)
		var l := float(p.lit)
		# lit by the light along the skull's cracks as it flies home
		h.modulate = Color(0.5, 0.5, 0.52) if _dead and _state == "rising" else Color(1.0 + 0.18 * l * LIFE.r, 1.0 + 0.4 * l * LIFE.g, 1.0 + 0.28 * l * LIFE.b)
		var sh := p.shadow as Control
		if is_instance_valid(sh): sh.modulate = Color(0.0, 0.0, 0.0, 0.55 * float(p.shade))

func _draw() -> void:
	# bone dust where a piece knocked down
	for m: Array in _motes:
		if not bool(m[3]): continue
		var a := 1.0 - (_t - float(m[2])) / 0.9
		draw_circle(m[0], 1.2 + 2.2 * (1.0 - a), Color(0.86, 0.82, 0.72, 0.45 * a))

func _draw_glow() -> void:
	# the needle catches the light now and then: something there that is not a letter
	if not _needle.is_empty() and is_instance_valid(_needle.node):
		var out := (_needle.pos as Vector2).y > (get_global_transform().affine_inverse() * info.get_global_rect()).position.y + 4.0
		var k := pow(maxf(0.0, sin(_t * 1.3)), 16.0) * 0.7 if out else 0.0
		var a := float(_needle.rot)
		var tip := (_needle.pos as Vector2) + Vector2(cos(a), sin(a)) * 9.0
		var cold := Color(0.75, 0.88, 1.0)
		if out: _glow.draw_circle(_needle.pos, 12.0, cold * (0.03 + 0.08 * k))
		if k > 0.02:
			_glow.draw_line(tip - Vector2(7, 0) * k, tip + Vector2(7, 0) * k, cold * k, 1.2, true)
			_glow.draw_line(tip - Vector2(0, 7) * k, tip + Vector2(0, 7) * k, cold * k, 1.2, true)
			_glow.draw_circle(tip, 2.5 * k, cold * k)
	for p: Dictionary in _pieces:
		var l := float(p.lit)
		if l <= 0.01: continue
		# a soft light round it
		var sz: Vector2 = p.size
		var r := maxf(sz.x, sz.y) * 0.5 + 6.0
		for k in 3:
			_glow.draw_circle(p.pos, r * (1.0 - 0.25 * k), Color(LIFE.r, LIFE.g, LIFE.b) * (0.05 * l))
	for m: Array in _motes:
		if bool(m[3]): continue
		var a := 1.0 - (_t - float(m[2])) / 0.9
		_glow.draw_circle(m[0], 1.4 + 1.6 * (1.0 - a), Color(LIFE.r, LIFE.g, LIFE.b) * (0.5 * a))
