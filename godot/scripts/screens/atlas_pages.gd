class_name AtlasPages
extends Control
## The atlas as pages, one mine a page, swiped left and right (the pannable board of islands, AtlasBoard, did not work
## on a phone: one island in the middle of empty slate, small blurry stones, a useless far view).
## The mine's name hangs on its plate from the top bar, as in the mine: it stays, its words change with the page
## (`plate`). Under it a strip with every mine's boss medallion (locked ones with a lock): how many there are, tap to jump.
## A page is a spread of a collector's album: the mine's 8 species as collectible cards 3 x 3 round the boss's
## medallion (three ruby sockets - a ruby per beaten difficulty, AtlasBoard.rubies - n/m and Replay in the middle).
## Found - a small copy of the specimen card; not found - the card's back with where it turns up (AlbumCard). Cards
## found since last time turn over when their page shows; a whole mine found turns its count amber (its seal).
## Taps are hit-tested here (the cards ignore the mouse), so a swipe that starts on a card still turns the page.

const STRIP_H := 50.0
const STRIP_Y := 2.0
const TOP := STRIP_Y + STRIP_H + 2.0     # where a page's cards begin
const FOOT := 10.0
const CARD_K := 1.36       # a card's height to its width
const SIGN := 78.0         # the medallion's size on a page
const GAP := 8.0
const PAD := 12.0

var atlas: Atlas
var page := 0
var _track: Control        # all the pages side by side; its x is the swipe
var _pages: Array[Control] = []
var _strip: HBoxContainer
var _name: Label
var _sub: Label
var _words: Control
var _hung: Control         # the plate on its chains (Kit.hanging)
var _taps: Array[Array] = []   # [Control, Callable]
var _down := false
var _moved := false
var _press := Vector2.ZERO
var _x0 := 0.0
var _vx := 0.0
var _last := 0.0
var _t := 0.0
var _slide: Tween
var _built := false
var _skulls := -1          # (22.12) the men's skulls' page, after the mines'; -1 until the first one is found: no page, no hint of it
var _skull_pic: Texture2D  # the finest of them, for its place in the strip and the backs' recesses
static var start_page := -1   # a test key (-- atlas_page=N)
var _to_flip := {}         # page -> cards found since last time, face down until the page shows

func _init(at: Atlas) -> void:
	atlas = at
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP

## the hanging plate: the mine's name over where it is, as wide as the longest of them needs
func plate() -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := Kit.box("title", 0.0)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 3
	st.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", st)
	_words = VBoxContainer.new()
	_words.add_theme_constant_override("separation", -5)
	_name = Kit.label("", UI.FIGURE, UI.display, Kit.AMBER)
	_sub = Kit.label("", UI.TINY, UI.body_bold, Kit.DIM)
	var w := 0.0
	for A: Dictionary in Data.AREAS:
		w = maxf(w, UI.display.get_string_size(String(A.n), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.FIGURE).x)
		w = maxf(w, UI.body_bold.get_string_size(String(A.get("sub", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.TINY).x)
	for l: Label in [_name, _sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = ceilf(w)
		_words.add_child(l)
	p.add_child(_words)
	_say.call_deferred()
	return p

func _say() -> void:
	if not is_instance_valid(_name): return
	if page == _skulls:
		_name.text = "Skulls"
		_sub.text = "They came down before you"
	else:
		_name.text = String(Data.AREAS[page].n)
		_sub.text = String(Data.AREAS[page].get("sub", "")) if Atlas.is_open(page) else "Locked"

func _ready() -> void:
	if skull_best().size(): _skulls = Data.AREAS.size()
	page = clampi(Save.area() if start_page < 0 else start_page, 0, _count() - 1)
	start_page = -1
	resized.connect(_build)

func _process(dt: float) -> void:
	_t += dt

func _count() -> int:
	return Data.AREAS.size() + (1 if _skulls >= 0 else 0)

func _build() -> void:
	if _built or size.x < 10: return
	_built = true
	_strip = HBoxContainer.new()
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_theme_constant_override("separation", 4 if _skulls < 0 else 1)
	_strip.position = Vector2(0, STRIP_Y)
	_strip.size = Vector2(size.x, STRIP_H - 6)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	for a in _count():
		_strip.add_child(_dot(a))
	_track = Control.new()
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_track)
	move_child(_strip, -1)     # (it stands still over the pages sliding by)
	var ph := size.y
	# the page in view first, so its stones are the first rendered
	var order: Array[int] = [page]
	for a in _count():
		if a != page: order.append(a)
	_pages.resize(_count())
	for a in order:
		var p := _page(a, Vector2(size.x, ph)) if a != _skulls else _skull_page(Vector2(size.x, ph))
		p.position = Vector2(size.x * a, 0)
		_track.add_child(p)
		_pages[a] = p
	_track.position.x = -size.x * page
	_flip_page(page)
	if _skulls >= 0:
		Atlas.cutout(Spec.of_stone(skull_best()), func(t: Texture2D):
			if not is_instance_valid(self): return
			_skull_pic = t
			for d in _strip.get_children(): d.queue_redraw()
			for c in _pages[_skulls].get_children():
				if c is AlbumCard: (c as AlbumCard).set_shade(t), self)

# ---------------------------------------------------------------- the strip of medallions

func _dot(a: int) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(40, STRIP_H - 6)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if a == _skulls:
		# the men's skulls: the finest of them in a brass ring
		d.draw.connect(func():
			var c := Vector2(d.size.x / 2.0, 19)
			var on := a == page
			var r := 17.0 if on else 14.0
			var dim := Color(1, 1, 1, 1.0 if on else 0.75)
			d.draw_texture_rect(Kit.tex("ring"), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, dim)
			if _skull_pic:
				var k := r * 1.35 / maxf(_skull_pic.get_width(), _skull_pic.get_height())
				d.draw_texture_rect(_skull_pic, Rect2(c - _skull_pic.get_size() * k / 2.0, _skull_pic.get_size() * k), false, dim)
			if on: d.draw_line(Vector2(c.x - 10, d.size.y - 2), Vector2(c.x + 10, d.size.y - 2), Kit.AMBER, 2.0, true))
		_taps.append([d, func(): go_to(a)])
		return d
	var open := Atlas.is_open(a)
	var em := AtlasBoard._emblem(Atlas._sign(a, open))
	d.draw.connect(func():
		var c := Vector2(d.size.x / 2.0, 19)
		var on := a == page
		var r := 17.0 if on else 14.0
		d.draw_texture_rect(em, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 1.0 if on else (0.75 if open else 0.4)))
		if on:
			d.draw_line(Vector2(c.x - 10, d.size.y - 2), Vector2(c.x + 10, d.size.y - 2), Kit.AMBER, 2.0, true))
	_taps.append([d, func(): go_to(a)])
	return d

func go_to(a: int) -> void:
	a = clampi(a, 0, _count() - 1)
	var way := signi(a - page)
	if way != 0: Sfx.play("tab")
	page = a
	if way != 0 and is_instance_valid(_words):
		# the words change on the plate, the turn of the page gives it a push
		var tw := _words.create_tween()
		tw.tween_property(_words, "modulate:a", 0.0, 0.1)
		tw.tween_callback(_say)
		tw.tween_property(_words, "modulate:a", 1.0, 0.16)
		if is_instance_valid(_hung): (_hung.get_meta("push") as Callable).call(-way)
	if _slide: _slide.kill()
	_slide = create_tween()
	_slide.tween_property(_track, "position:x", -size.x * page, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for ch in _strip.get_children(): ch.queue_redraw()
	_flip_page(page)

# ---------------------------------------------------------------- a page: a spread of the album

func _page(a: int, sz: Vector2) -> Control:
	var p := Control.new()
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var A: Dictionary = Data.AREAS[a]
	var open := Atlas.is_open(a)
	# 3 x 3 cards, the boss's medallion in the middle one
	var ids: Array = A.pool.keys()
	ids.sort_custom(func(x, y): return int(Data.SP[x].r) < int(Data.SP[y].r) or (int(Data.SP[x].r) == int(Data.SP[y].r) and float(A.pool[x]) > float(A.pool[y])))
	var at := Stones.opens_at(a)
	var top := TOP
	# the mine's beasts' skulls (Stones.BEAST_AREAS): a fourth row under the species, a counter between them
	var beasts: Array = Stones.BEAST_AREAS.get(a, [])
	var rows := 4 if beasts.size() else 3
	var cw := (sz.x - PAD * 2 - GAP * 2) / 3.0
	var ch := cw * CARD_K
	var room := sz.y - top - FOOT
	if ch * rows + GAP * (rows - 1) > room:
		ch = (room - GAP * (rows - 1)) / rows
		cw = ch / CARD_K
	var x0 := (sz.x - cw * 3 - GAP * 2) / 2.0
	var slots := [0, 1, 2, 3, 5, 6, 7, 8]
	var n := Atlas.found_in(a) if open else 0
	# (7.12: no box of warm light round the sealed spread any more - it framed the empty cells too and read as a
	# stray frame; the seal says itself in the amber count)
	var done := open and n == ids.size()
	for i in slots.size():
		var cell: int = slots[i]
		var pos := Vector2(x0 + (cw + GAP) * (cell % 3), top + (ch + GAP) * (cell / 3))
		if i >= ids.size():
			continue
		var c := _card(String(ids[i]), Vector2(cw, ch), open, a, int(at.get(ids[i], 0)))
		c.position = pos
		p.add_child(c)
	# the middle: the medallion with its rubies, n/m (no Replay button: a tap on the medallion opens the boss's card,
	# and the empty sockets glint red now and then to say there is more to win there)
	var mid := Vector2(x0 + cw + GAP, top + ch + GAP)
	var ms := minf(cw, ch) * 0.86
	# (the medallion and its count in the middle of the cell, now there is no Replay under them)
	var my := mid.y + (ch - (ms + 22.0)) / 2.0
	# (no medallion until the boss can be fought: an empty one said nothing yet — the count alone, larger, in the middle)
	var medal := not open or (A.has("boss") and AtlasBoard.fight_open(a))
	if medal:
		var m := Medallion.new(a, open, self)
		m.size = Vector2(ms, ms)
		m.position = Vector2(mid.x + (cw - ms) / 2.0, my)
		p.add_child(m)
		_taps.append([m, func(): atlas._boss_card(a)])
	# (named like the skulls' "Bones" below, at the same size: "2/8" alone, large, read as nothing in particular)
	var cnt := Atlas._shadowed(("Stones %d/%d" if medal else "Stones
%d/%d") % [n, ids.size()], 14, Kit.AMBER if done else Kit.CREAM)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cnt.position = Vector2(mid.x, my + ms + 2) if medal else mid
	cnt.size = Vector2(cw, 20) if medal else Vector2(cw, ch)
	p.add_child(cnt)
	if beasts.size():
		var y := top + (ch + GAP) * 3
		var nb := 0
		for k in beasts.size():
			var bid := "beast_" + String(beasts[k])
			if open and Save.d.atlas.has(bid): nb += 1
			var bc := _card(bid, Vector2(cw, ch), open, a, Stones.beast_from(a))
			bc.position = Vector2(x0 + (cw + GAP) * (0 if k == 0 else 2), y)
			p.add_child(bc)
		var bl := Atlas._shadowed("Bones
%d/%d" % [nb, beasts.size()], 14, Kit.AMBER if nb == beasts.size() else Kit.CREAM)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.position = Vector2(x0 + cw + GAP, y)
		bl.size = Vector2(cw, ch)
		p.add_child(bl)
	return p

## (22.12) the men's skulls, by what they are cast in: a page of their own, there only once one is found. They belong to no
## mine (any past one's mineral can crown them, MineGuests.skull) and to no mine's seal
static func skull_ids() -> Array:
	var ids: Array = MineGuests.skins().map(func(e: Array) -> String: return String(e[0]))
	# (the barrow's kinds too once its mine is reached; and any other kind already found)
	for sk: String in Stones.SKULL_SKINS:
		if not sk in ids and (Save.reached() >= 6 or Save.d.atlas.has("skull_" + sk)): ids.append(sk)
	for sk: String in Stones.SKULL_N:
		if not sk in ids and Save.d.atlas.has("skull_" + sk): ids.append(sk)
	ids.sort_custom(func(x: String, y: String) -> bool: return float(Stones.SKULL_V[x]) < float(Stones.SKULL_V[y]))
	return ids.map(func(sk: String) -> String: return "skull_" + sk)

## the finest of them ({}: none found yet)
static func skull_best() -> Dictionary:
	var best := {}
	for sk: String in Stones.SKULL_N:
		var b: Dictionary = (Save.d.atlas.get("skull_" + sk, {}) as Dictionary).get("best", {})
		if b.size() and (best.is_empty() or int(b.value) > int(best.value)): best = b
	return best

func _skull_page(sz: Vector2) -> Control:
	var p := Control.new()
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# as a mine's page: three across, the count in the middle of the first three rows, a row more past eight kinds
	var ids := skull_ids()
	var top := TOP
	var rows := maxi(3, ceili((ids.size() + 1) / 3.0))
	var cw := (sz.x - PAD * 2 - GAP * 2) / 3.0
	var ch := cw * CARD_K
	var room := sz.y - top - FOOT
	if ch * rows + GAP * (rows - 1) > room:
		ch = (room - GAP * (rows - 1)) / rows
		cw = ch / CARD_K
	var x0 := (sz.x - cw * 3 - GAP * 2) / 2.0
	var n := 0
	for i in ids.size():
		var cell := i if i < 4 else i + 1
		if Save.d.atlas.has(ids[i]): n += 1
		var c := _card(String(ids[i]), Vector2(cw, ch), true, _skulls, 0)
		c.position = Vector2(x0 + (cw + GAP) * (cell % 3), top + (ch + GAP) * (cell / 3))
		p.add_child(c)
	var cnt := Atlas._shadowed("Skulls\n%d/%d" % [n, ids.size()], 14, Kit.AMBER if n == ids.size() else Kit.CREAM)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cnt.position = Vector2(x0 + cw + GAP, top + ch + GAP)
	cnt.size = Vector2(cw, ch)
	p.add_child(cnt)
	return p

## a species as a collectible card: found - a small copy of the specimen card (its best stone on a ground of its
## colour, name and rarity rule top-left, a rim of rarity and brass; rare ones glow); not found - the card's back
## (assets/atlas/album/back.png) with the mine's medallion and where it turns up. A card found since the album was
## last opened lies face down and turns over when its page comes into view (AlbumCard.flip, Save.d.atlas_seen).
func _card(id: String, sz: Vector2, open: bool, a: int, dl: int) -> Control:
	var e: Dictionary = Save.d.atlas.get(id, {})
	var got := open and e.has("best")
	var c := AlbumCard.new()
	c.setup(id, sz, open, a, dl, got, got and not Atlas.best_kept(id))
	if got:
		Atlas.cutout(Spec.of_stone(e.best), func(t: Texture2D): if is_instance_valid(c): c.set_stone(t))
		var seen: Array = Save.d.get("atlas_seen", [])
		if not seen.has(id):
			c.face = false
			_to_flip[a] = _to_flip.get(a, []) + [c]
	_taps.append([c, func():
		if got:
			Sfx.play("open")
			atlas._open_species(id)
		elif id.begins_with("skull_"):
			Ov.toast("Not found yet · %s" % Data.RAR[int(Stones.SKULL_TIER[id.trim_prefix("skull_")])])
		elif open:
			var dd: Array = Save.d.get("depth", [])
			if dl > (int(dd[a]) if a < dd.size() else 0): Ov.toast("Dig down to %d m to find it" % Data.depth_m(a, dl))
			else: Ov.toast("Not found yet · turns up from %d m" % Data.depth_m(a, dl))
		else:
			Ov.toast("%s is locked" % Data.AREAS[a].n)])
	return c

## the cards found since last time on page a turn over, one after another
func _flip_page(a: int) -> void:
	var cs: Array = _to_flip.get(a, [])
	if cs.is_empty(): return
	_to_flip.erase(a)
	var seen: Array = Save.d.get("atlas_seen", [])
	var k := 0
	for c: AlbumCard in cs:
		if not is_instance_valid(c): continue
		get_tree().create_timer(0.35 + k * 0.28).timeout.connect(func(): if is_instance_valid(c): c.flip())
		seen.append(c.id)
		k += 1
	Save.d["atlas_seen"] = seen
	Save.persist()

func _pill(t: String) -> Control:
	var c := Control.new()
	c.size = Vector2(68, 22)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.05, 0.04, 0.9)
		st.border_color = Color(Kit.AMBER, 0.75)
		st.set_border_width_all(1)
		st.set_corner_radius_all(11)
		st.anti_aliasing = true
		c.draw_style_box(st, Rect2(Vector2.ZERO, c.size))
		var f: Font = UI.body_bold
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string(f, Vector2((c.size.x - w) / 2.0, 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Kit.CREAM))
	return c

# ---------------------------------------------------------------- input: swipe pages, hit-test taps

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down = true
			_moved = false
			_press = e.position
			_x0 = _track.position.x
			_vx = 0.0
			_last = _t
			if _slide: _slide.kill()
		elif _down:
			_down = false
			if not _moved:
				_tap(e.global_position)
				return
			var dx := _track.position.x - (-size.x * page)
			var to := page
			if dx < -size.x * 0.18 or _vx < -500.0: to = page + 1
			elif dx > size.x * 0.18 or _vx > 500.0: to = page - 1
			go_to(to)
	elif e is InputEventMouseMotion and _down:
		var dx: float = e.position.x - _press.x
		if not _moved and absf(dx) > 8.0: _moved = true
		if _moved:
			var x := _x0 + dx
			# a little give past the first and last page
			var lo := -size.x * (_count() - 1)
			if x > 0.0: x *= 0.35
			elif x < lo: x = lo + (x - lo) * 0.35
			_track.position.x = x
			var dt := maxf(_t - _last, 1.0 / 120.0)
			_vx = lerpf(_vx, e.relative.x / dt, 0.4)
			_last = _t

func _tap(gp: Vector2) -> void:
	for t in _taps:
		var c: Control = t[0]
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(gp):
			(t[1] as Callable).call()
			return

## the boss's medallion with its three ruby sockets (AtlasBoard: sprites, a ruby per beaten difficulty), the rubies
## catching light as the page moves (ruby_glint.gdshader, phase from the page's swipe and time)
class Medallion extends Control:
	var a: int
	var open: bool
	var pages: AtlasPages
	var glints: Array[TextureRect] = []
	func _init(area: int, o: bool, p: AtlasPages) -> void:
		a = area
		open = o
		pages = p
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		var n := AtlasBoard.rubies(a) if open else 0
		var sg := size.x / 2.0
		var h := sg * AtlasBoard.RUBY_S
		var sh: Shader = load("res://shaders/ruby_glint.gdshader")
		for i in 3:
			if i >= n: continue
			var an := -PI / 2.0 + TAU * i / 3.0
			var c := Vector2(sg, sg) + Vector2(cos(an), sin(an)) * sg * AtlasBoard.RUBY_R
			var g := TextureRect.new()
			g.texture = AtlasBoard._pic("res://assets/atlas/board/ruby_%d.png" % AtlasBoard.RUBY_CUT, 96)
			g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			g.position = c - Vector2(h, h)
			g.size = Vector2(h, h) * 2.0
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = sh
			g.material = m
			g.self_modulate = Color(float(i) * 0.31 + a * 0.17, 1, 1, 1)
			add_child(g)
			glints.append(g)
	func _process(_dt: float) -> void:
		var ph := (pages._track.position.x if pages._track else 0.0) * 0.003 + pages._t * 0.045
		for g in glints:
			(g.material as ShaderMaterial).set_shader_parameter("phase", ph)
		if open and AtlasBoard.rubies(a) < 3: queue_redraw()
	## an empty socket's glint: once in FLASH_EVERY seconds, each socket at its own moment, a soft red flare rising
	## quickly and dying slowly (a ruby still to be won there)
	const FLASH_EVERY := 5.0
	func _flash(i: int) -> float:
		var t := fposmod(pages._t + float(i) * 1.9 + float(a) * 0.7, FLASH_EVERY)
		return smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.18, 1.1, t))
	func _draw() -> void:
		var sg := size.x / 2.0
		draw_texture_rect(AtlasBoard._emblem(Atlas._sign(a, open)), Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 1.0 if open else 0.7))
		if not Data.AREAS[a].has("boss") or not open or not AtlasBoard.sockets(a): return
		var n := AtlasBoard.rubies(a)
		var h := sg * AtlasBoard.RUBY_S
		for i in 3:
			var an := -PI / 2.0 + TAU * i / 3.0
			var c := Vector2(sg, sg) + Vector2(cos(an), sin(an)) * sg * AtlasBoard.RUBY_R
			var tex := "res://assets/atlas/board/ruby_%d.png" % AtlasBoard.RUBY_CUT if i < n else "res://assets/atlas/board/socket.png"
			draw_texture_rect(AtlasBoard._pic(tex, 96), Rect2(c - Vector2(h, h), Vector2(h, h) * 2.0), false, Color(1, 1, 1, 1.0 if open else 0.6))
			if open and i >= n:
				var f := _flash(i)
				if f > 0.001:
					var pf := FxLayer.puff()
					var r1 := h * 2.2
					draw_texture_rect(pf, Rect2(c - Vector2(r1, r1), Vector2(r1, r1) * 2.0), false, Color(0.95, 0.12, 0.1, 0.55 * f))
					var r2 := h * 0.9
					draw_texture_rect(pf, Rect2(c - Vector2(r2, r2), Vector2(r2, r2) * 2.0), false, Color(1.0, 0.45, 0.4, 0.75 * f))
