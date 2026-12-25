class_name BossHud
extends Control
## The fight's own interface over the level's: dark slate with the mine's gold, as on the mock-up (art/boss/layout.py).
## The top bar (close · the boss' name and title · moves), its health on the frame's top bar with the phase marks,
## and the bubble by its head: what it does next and in how many moves, or what it says.

const INK := Color8(240, 228, 205)
const SUB := Color8(168, 156, 134)
const SLATE := Color8(33, 34, 41)
const METAL := Color8(196, 162, 108)     # the frames' calm gold
const METAL_D := Color8(110, 84, 36)
const BAR := 48.0

var lv: Level
var name_label: Label
var sub_label: Label
var moves_label: Label
var close_btn: Control
var moves_box: Control
var hp := [1, 1]             # left, max
var hp_rect := Rect2()
var no_hp := false           # Shubin has no health: a balance scale stands there instead (BossShubin)
var bubble: Control
var bubble_target := Vector2.ZERO
var intent := {}             # {act, left}
var flower := {}             # her stone flower: {st, n (petals on), left} - a row of its own under the plan
var speech := ""
var _speech_until := 0.0
var _t := 0.0
var _unknown: Texture2D = preload("res://assets/atlas/emblem_empty.png")
var _icons := {}             # the actions' signs, loaded up front: a texture first drawn the frame it loads shows white

## a slate plate trimmed with the mine's metal
static func plate(radius := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = SLATE
	s.border_color = METAL
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.set_content_margin_all(4)
	return s

func _init(level: Level) -> void:
	lv = level
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var vp := lv.get_viewport_rect().size
	var y0 := UI.safe_top() + 2.0
	# the controls are the drawn kit's, as everywhere else (the frame, the bubble and the health bar stay the boss' own)
	var close := Kit.icon_button("close", BAR)
	close.position = Vector2(10, y0)
	close.size = Vector2(BAR, BAR)
	close.pressed.connect(lv._on_quit)
	add_child(close)
	close_btn = close
	# the boss' name over its title and depth, on the kit's title plate
	var title := PanelContainer.new()
	title.add_theme_stylebox_override("panel", Kit.box("title", 0.0))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(66, y0)
	title.size = Vector2(vp.x - 66 - 84, BAR)
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", -4)
	name_label = Kit.label("", 18, UI.display, Kit.CREAM)
	sub_label = Kit.label("", 11, UI.body_bold, Kit.AMBER)
	for l: Label in [name_label, sub_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		tv.add_child(l)
	title.add_child(tv)
	add_child(title)
	# moves: the kit's brass-ringed token, as on the level's bar
	var mv := Control.new()
	mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mv.position = Vector2(vp.x - 74, y0 - 4)
	mv.size = Vector2(64, 64)
	var ring := Kit.tex("ring")
	mv.draw.connect(func():
		mv.draw_circle(mv.size / 2 + Vector2(2, 3), 32, Color(0, 0, 0, 0.3), true, -1.0, true)
		mv.draw_texture_rect(ring, Rect2(Vector2.ZERO, mv.size), false))
	var mvv := VBoxContainer.new()
	mvv.set_anchors_preset(Control.PRESET_FULL_RECT)
	mvv.alignment = BoxContainer.ALIGNMENT_CENTER
	mvv.add_theme_constant_override("separation", -4)
	mvv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ml := Kit.label("Moves", 8, UI.body_bold, Kit.DIM)
	moves_label = Kit.label("0", 23, UI.figure, Kit.AMBER)
	for l: Label in [ml, moves_label]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mvv.add_child(l)
	mv.add_child(mvv)
	add_child(mv)
	moves_box = mv
	# the bubble draws itself (intent or words)
	bubble = Control.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.material = BoardSprites.plain_material()
	bubble.draw.connect(_draw_bubble)
	add_child(bubble)
	_icons = {coils = BoardSprites.tex("lock"), rockfall = BoardSprites.blocker(BoardSprites.granite()),
		breath = load("res://assets/board/pieces/gas.png"), crust = BoardSprites.malachite("crust_0"),
		flower = BoardSprites.flower("flower_s3")}
	if ResourceLoader.exists("res://assets/boss/kraken/arm_xs.png"):
		_icons.arm = load("res://assets/boss/kraken/arm_xs.png")
	if ResourceLoader.exists("res://assets/boss/brontes/hammer_icon.png"):
		_icons.hammer = load("res://assets/boss/brontes/hammer_icon.png")
	if ResourceLoader.exists("res://assets/board/pieces/gas.png"):
		_icons.sigh = load("res://assets/board/pieces/gas.png")
		_icons.drift = _icons.sigh
		_icons.cough = _icons.sigh
	_icons.knock = BoardSprites.blocker(BoardSprites.granite())
	if ResourceLoader.exists("res://assets/boss/mistress/lizard_0.png"):
		_icons.lizards = load("res://assets/boss/mistress/lizard_0.png")

func bar_bottom() -> float:
	return UI.safe_top() + 2.0 + BAR

func set_title(n: String, sub: String) -> void:
	name_label.text = n
	sub_label.text = sub

func set_moves(n: int) -> void:
	moves_label.text = str(n)
	moves_label.add_theme_color_override("font_color", Color("#ff5a4a") if n <= 5 else Kit.AMBER)

func set_hp(left: int, mx: int) -> void:
	if _hp_shown < 0.0: _hp_shown = float(left) / maxf(1.0, float(mx))
	hp = [left, mx]
	queue_redraw()

func set_intent(act: String, left: int) -> void:
	intent = {act = act, left = left}
	bubble.queue_redraw()

func set_flower(f: Dictionary) -> void:
	if f == flower: return
	flower = f
	bubble.queue_redraw()

func clear_intent() -> void:
	intent = {}
	bubble.queue_redraw()

## its words in the bubble for a while; the plan comes back after
func say(text: String, sec := 2.8) -> void:
	speech = text
	_speech_until = _t + sec
	bubble.queue_redraw()

func _process(dt: float) -> void:
	_t += dt
	var f := float(hp[0]) / maxf(1.0, float(hp[1]))
	if _hp_shown > f:
		_hp_shown = maxf(f, _hp_shown - dt * maxf(0.06, (_hp_shown - f) * 2.2))
		queue_redraw()
	elif _hp_shown >= 0.0: _hp_shown = f
	if speech != "" and _t >= _speech_until:
		speech = ""
		bubble.queue_redraw()

# ---------------------------------------------------------------- health on the frame

var _hp_shown := -1.0        # the pale part behind the ruby: health just lost, running after it
var _bar := {}

func _draw() -> void:
	if hp_rect.size.x <= 0 or no_hp: return
	# (23.12, the user: "still looks old") a glass tube in the kit's metal with ruby in it, a touch taller than the frame's bar
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not _bar.has("bar"):
		for k: String in ["bar", "bar_bed", "bar_fill"]: _bar[k] = Kit.box(k, 0.0)
	var r := Rect2(hp_rect.position.x, hp_rect.get_center().y - 9.0, hp_rect.size.x, 18.0)
	var ci := get_canvas_item()
	draw_style_box(_soft(9), Rect2(r.position + Vector2(0, 2), r.size))
	(_bar.bar_bed as KitBox).draw(ci, r)
	var f := clampf(float(hp[0]) / maxf(1.0, float(hp[1])), 0.0, 1.0)
	var fill: KitBox = _bar.bar_fill
	for e: Array in [[maxf(_hp_shown, f), Color(2.2, 2.0, 1.6, 0.55)], [f, Color.WHITE]]:
		if float(e[0]) <= 0.0: continue
		fill.modulate = e[1]
		fill.draw(ci, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * float(e[0])), r.size.y)))
	# where his next field begins: thin posts of the metal
	var n_st: int = lv.model.boss_stages() if lv.model.boss_on() else 3
	var posts := []
	for k in range(1, n_st):
		var x := roundf(r.position.x + r.size.x * float(k) / n_st)
		posts.append(x)
	(_bar.bar as KitBox).draw(ci, r)
	# (the tube's own rim swelling inward: cast with it, not laid on)
	for x: float in posts:
		draw_texture_rect(Kit.tex("bar_mark"), Rect2(x - 4.5, r.position.y, 9, 18), false)
	var txt := "%d / %d" % hp
	var fs := UI.TINY
	var at := Vector2(r.get_center().x - UI.figure.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2, r.get_center().y + 4)
	draw_string_outline(UI.figure, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0.12, 0.01, 0.02, 0.75))
	draw_string(UI.figure, at, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Kit.CREAM)

static func _soft(rad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.4)
	s.set_corner_radius_all(rad)
	return s

# ---------------------------------------------------------------- the bubble

## the bubble: one shape for everything, its corner and tail fixed by the head, growing only downwards.
## Its words on top (each sentence on a line of its own, long ones wrapped), its plan in a row underneath.
const BUBBLE_W := 184.0
const BUBBLE_PAD := 10.0
const LINE_H := 16.0
const SAY_FS := 13
const PLAN_H := 46.0
const ACT_NAMES := {coils = ["Coils", "locks stones"], rockfall = ["Rockfall", "drops rock"],
	breath = ["Breath", "spreads gas"], hoard = ["Hoard", "heals on gold"], lizards = ["Lizards", "steal greens"],
	crust = ["Crust", "locks stones"], flower = ["Flower", "blooms: heals"],
	tentacle = ["Tentacle", "grips stones"], ink = ["Ink", "hides stones"], tide = ["Tide", "floods the bottom"],
	hammer = ["Hammer", "metal on stones"], crucible = ["Crucibles", "full of metal"], forge = ["Billet", "laid down"],
	sigh = ["Sigh", "gas comes out"], drift = ["Drift", "gas to the bird"], cough = ["Cough", "gas bursts"],
	knock = ["Knock", "rocks fall"]}

func bubble_rect() -> Rect2:
	var vp := lv.get_viewport_rect().size
	var lines := _lines(speech)
	var h := 0.0
	if not lines.is_empty(): h += BUBBLE_PAD + lines.size() * LINE_H + 4.0
	if not intent.is_empty(): h += PLAN_H
	if not flower.is_empty(): h += PLAN_H
	return Rect2(vp.x - 10.0 - BUBBLE_W, bar_bottom() + 14.0, BUBBLE_W, maxf(h, PLAN_H))

func _lines(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	if text == "": return out
	# a sentence per line: break after . ! ? … followed by a space
	var sentences := PackedStringArray()
	var cur := ""
	for i in text.length():
		cur += text[i]
		if text[i] in [".", "!", "?", "…"] and i + 1 < text.length() and text[i + 1] == " ":
			sentences.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "": sentences.append(cur.strip_edges())
	for snt in sentences:
		out.append_array(_balanced(snt, BUBBLE_W - BUBBLE_PAD * 2.0, SAY_FS))
	return out

func _draw_bubble() -> void:
	if speech == "" and intent.is_empty(): return
	var r := bubble_rect()
	bubble.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bubble.draw_style_box(_soft(12), Rect2(r.position + Vector2(1, 4), r.size))
	# the plate and its tail are one casting ("speech"): the tail takes the first 14 pt
	if not _bar.has("speech"): _bar.speech = Kit.box("speech", 0.0)
	(_bar.speech as KitBox).draw(bubble.get_canvas_item(), Rect2(r.position.x - 14.0, r.position.y, r.size.x + 14.0, r.size.y))
	var y := r.position.y
	var lines := _lines(speech)
	if not lines.is_empty():
		for i in lines.size():
			bubble.draw_string(UI.display, Vector2(r.position.x + BUBBLE_PAD, y + BUBBLE_PAD + 12 + i * LINE_H), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, SAY_FS, INK)
		y += BUBBLE_PAD + lines.size() * LINE_H + 4.0
		if not intent.is_empty():
			bubble.draw_line(Vector2(r.position.x + 10, y), Vector2(r.end.x - 10, y), Color(METAL, 0.35), 1.0)
	if intent.is_empty(): return
	if not flower.is_empty():
		var n := int(flower.n)
		var what: String = ["Opens soon", "%d petal%s left" % [n, "" if n == 1 else "s"], "Stop it: %d left" % n][int(flower.st)]
		_plan_row(r, y, "flower", "Flower", what, int(flower.left))
		y += PLAN_H
		bubble.draw_line(Vector2(r.position.x + 10, y), Vector2(r.end.x - 10, y), Color(METAL, 0.35), 1.0)
	var nm: Array = ACT_NAMES.get(intent.act, [String(intent.act), ""])
	# (a boss whose weak colour is not the act's own - the apprentice's lizards take rubies - words it itself: "words")
	var own: Dictionary = (lv.model.boss.B as Dictionary).get("words", {}) if lv.model.boss_on() else {}
	if own.has(intent.act): nm = [nm[0], String(own[intent.act])]
	_plan_row(r, y, String(intent.act), String(nm[0]), UI.sentence(String(nm[1])), int(intent.left))

## one row of the bubble: its sign, what it is, the moves left (-1: not told, the "?")
func _plan_row(r: Rect2, y: float, act: String, what: String, sub: String, left: int) -> void:
	var cy := y + PLAN_H * 0.5
	var ic := Vector2(r.position.x + BUBBLE_PAD + 15, cy)
	_draw_act(act, ic)
	var tx := ic.x + 24
	bubble.draw_string(UI.display, Vector2(tx, cy - 1), what, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - 48 - tx, UI.TEXT, INK)
	bubble.draw_string(UI.body_bold, Vector2(tx, cy + 13), sub, HORIZONTAL_ALIGNMENT_LEFT, r.end.x - 46 - tx, UI.TINY, SUB)
	var cc := Vector2(r.end.x - 25, cy)
	if left < 0:
		bubble.draw_texture_rect(_unknown, Rect2(cc - Vector2(18, 18), Vector2(36, 36)), false)
		return
	bubble.draw_texture_rect(Kit.tex("ring"), Rect2(cc - Vector2(18, 18), Vector2(36, 36)), false)
	var n := str(left)
	var nw := UI.figure.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.FIGURE).x
	bubble.draw_string(UI.figure, Vector2(cc.x - nw / 2, cc.y + 7), n, HORIZONTAL_ALIGNMENT_LEFT, -1, UI.FIGURE, Color("#ff7a5a") if left <= 1 else INK)

## the action's sign: the board's own pieces where it has them
func _draw_act(act: String, c: Vector2) -> void:
	if act == "crucible" or act == "forge":
		ForgeView.icon(bubble, "pot" if act == "crucible" else "tube", Rect2(c - Vector2(16, 16), Vector2(32, 32)))
		return
	var t: Texture2D = _icons.get(act)
	if t:
		# kept to its own shape (a billet is a bar)
		var sz := Vector2(t.get_size())
		sz *= 30.0 / maxf(sz.x, sz.y)
		bubble.draw_texture_rect(t, Rect2(c - sz * 0.5, sz), false)
		return
	# the Kraken's: drawn here, in his sea's colours
	if act == "tentacle":
		var tx: Texture2D = _icons.get("arm")
		var pts := Bend.chain(c + Vector2(-12, 11), 34.0, 20, func(q: float) -> float: return -0.6 - q * q * 3.2)
		Bend.draw(bubble, pts, func(_q: float) -> float: return 5.0, tx, 0.0, 1.0)
		return
	if act == "ink":
		for o in [Vector2(-5, 2), Vector2(5, -3), Vector2(2, 6), Vector2(-3, -6)]:
			bubble.draw_circle(c + o, 8.0, Color(0.04, 0.04, 0.08, 0.85))
		bubble.draw_circle(c + Vector2(-4, -4), 2.0, Color(0.6, 0.8, 1.0, 0.6))
		return
	if act == "hammer":
		# a sledgehammer coming down: haft, head, a spark under it
		var hd := c + Vector2(4, -2)
		bubble.draw_line(c + Vector2(-12, 12), hd, Color8(120, 82, 48), 4.0, true)
		var head := PackedVector2Array([hd + Vector2(-9, -2), hd + Vector2(3, -12), hd + Vector2(10, -4), hd + Vector2(-2, 6)])
		bubble.draw_colored_polygon(head, Color8(40, 38, 40))
		head.append(head[0])
		bubble.draw_polyline(head, Color8(150, 140, 130), 1.5, true)
		bubble.draw_circle(c + Vector2(12, 9), 2.5, Color8(255, 190, 80))
		return
	if act == "tide":
		for k in 3:
			var wave := PackedVector2Array()
			for i in 13:
				var x := -13.0 + i * 26.0 / 12.0
				wave.append(c + Vector2(x, -6.0 + k * 7.0 + sin(x * 0.45 + k) * 2.5))
			bubble.draw_polyline(wave, Color("#7fc8e0").darkened(k * 0.2), 2.4, true)
		return
	# the hoard: three gold ingots
	for o in [Vector2(-9, 6), Vector2(9, 6), Vector2(0, -4)]:
		var p: Vector2 = c + o
		bubble.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 5), p + Vector2(8, 5), p + Vector2(5, -5), p + Vector2(-5, -5)]), Color8(232, 182, 64))
		bubble.draw_polyline(PackedVector2Array([p + Vector2(-8, 5), p + Vector2(8, 5), p + Vector2(5, -5), p + Vector2(-5, -5), p + Vector2(-8, 5)]), Color8(90, 60, 15), 1.0)
		bubble.draw_line(p + Vector2(-3, -3), p + Vector2(3, -3), Color8(255, 236, 160), 1.0)

## a sentence on as few lines as fit, their lengths evened out (no lone word left on the last line)
func _balanced(text: String, w: float, fs: int) -> PackedStringArray:
	var greedy := _wrap(text, w, fs)
	if greedy.size() != 2: return greedy
	var words := text.split(" ")
	var best := greedy
	var best_w := INF
	for i in range(1, words.size()):
		var a := " ".join(words.slice(0, i))
		var b := " ".join(words.slice(i))
		var wa := UI.display.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var wb := UI.display.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if wa <= w and wb <= w and maxf(wa, wb) < best_w:
			best_w = maxf(wa, wb)
			best = PackedStringArray([a, b])
	return best

func _wrap(text: String, w: float, fs: int) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in text.split(" "):
		var t := word if cur == "" else cur + " " + word
		if UI.display.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "": out.append(cur)
	return out
