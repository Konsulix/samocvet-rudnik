# Original CardFluor route. Its geometry stays cached while the ink develops.
extends SubViewport

var card: Control
var s: Dictionary
var glow: Color
var _ink_mat := ShaderMaterial.new()
var _bframe: Panel
var _aclip: Panel
var _art: TextureRect
var _dark: ColorRect
var _logo: TextureRect
var _logo_sh: TextureRect
var _plan: Control


func build(frame: Control, data: Dictionary, tint: Color, paper: Texture2D) -> void:
	card = frame
	s = data
	glow = tint
	msaa_2d = Viewport.MSAA_2X
	_bframe = Panel.new()
	_bframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bframe.add_theme_stylebox_override("panel", card.get_theme_stylebox("panel"))
	add_child(_bframe)
	_aclip = Panel.new()
	var ast := StyleBoxFlat.new()
	ast.bg_color = Color.WHITE
	ast.set_corner_radius_all(15)
	ast.anti_aliasing = true
	_aclip.add_theme_stylebox_override("panel", ast)
	_aclip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_aclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aclip)
	_art = TextureRect.new()
	_art.texture = paper
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aclip.add_child(_art)
	# the game's brass plate (the trailer's GEMCORE, as on kintsugi's back) at the paper's foot, a shadow under it
	_logo_sh = TextureRect.new()
	_logo = TextureRect.new()
	for t: TextureRect in [_logo_sh, _logo]:
		t.texture = preload("res://assets/ui/card_back/logo.png")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aclip.add_child(t)
	_logo_sh.modulate = Color(0, 0, 0, 0.5)
	# the room going dark over the paper, and the plan glowing through it
	_dark = ColorRect.new()
	_dark.color = Color(0.002, 0.004, 0.009, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aclip.add_child(_dark)
	_plan = Control.new()
	_plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink_mat.shader = preload("res://shaders/astra_fluor_ink.gdshader")
	_ink_mat.set_shader_parameter("paper",paper)
	_plan.material = _ink_mat
	_plan.draw.connect(_draw_plan)
	_aclip.add_child(_plan)
	_layout_back()
	_ink_mat.set_shader_parameter("paper_rect",Vector4(_art.position.x,_art.position.y,_art.size.x,_art.size.y))


func illuminate(dark: float, charge: float) -> void:
	_bframe.self_modulate = Color.WHITE.lerp(Color(0.26,0.28,0.31),dark)
	_dark.color.a = 0.89*dark
	_ink_mat.set_shader_parameter("charge",charge)


func _layout_back() -> void:
	var sz := card.size
	_bframe.position = Vector2.ZERO
	_bframe.size = sz
	var pad := Reveal.CARD_PAD
	_aclip.position = Vector2(pad, pad)
	_aclip.size = sz - Vector2(pad, pad) * 2.0
	# the paper covers the inside whole, keeping its own proportions
	var ts := _art.texture.get_size()
	var sc := maxf(_aclip.size.x / ts.x, _aclip.size.y / ts.y) * 1.04
	_art.size = ts * sc
	_art.position = (_aclip.size - _art.size) * 0.5
	var lw := _aclip.size.x * 0.46
	var lh := lw * float(_logo.texture.get_height()) / float(_logo.texture.get_width())
	_logo.size = Vector2(lw, lh)
	_logo.position = Vector2((_aclip.size.x - lw) * 0.5, _aclip.size.y - lh - 16.0)
	_logo_sh.size = _logo.size
	_logo_sh.position = _logo.position + Vector2(2, 4)
	for n: Control in [_dark, _plan]:
		n.position = Vector2.ZERO
		n.size = _aclip.size

## a hand's stroke: a line through these points, its pressure uneven — a wide faint glow, a thin bright core
func _ink(n: Control, pts: PackedVector2Array, col: Color, k: float, w := 1.8) -> void:
	if pts.size() < 2: return
	n.draw_polyline(pts, Color(col, 0.025 * k), w * 10.0, true)
	n.draw_polyline(pts, Color(col, 0.075 * k), w * 4.5, true)
	n.draw_polyline(pts, Color(col, 0.2 * k), w * 2.4, true)
	n.draw_polyline(pts, Color(col, 0.9 * k), w, true)

## a straight stroke drawn by an unsteady hand: a few points, each a little off the line
static func _shaky(a: Vector2, b: Vector2, rng: RandomNumberGenerator, amp := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var nrm := (b - a).orthogonal().normalized()
	var m := maxi(2, int(a.distance_to(b) / 9.0))
	for j in m + 1:
		var f := j / float(m)
		out.append(a.lerp(b, f) + nrm * rng.randf_range(-amp, amp) * (0.0 if j == 0 or j == m else 1.0))
	return out

## a line of a hand nobody can read: small loops and strokes running on
func _scrawl(n: Control, at: Vector2, len_: float, rng: RandomNumberGenerator, col: Color, k: float) -> void:
	var pts := PackedVector2Array()
	var x := 0.0
	while x < len_:
		if rng.randf() < 0.18 and pts.size() > 2:
			_ink(n, pts, col, k * 0.55, 1.1)
			pts = PackedVector2Array()
			x += rng.randf_range(4.0, 7.0)
		pts.append(at + Vector2(x, rng.randf_range(-3.2, 2.2)))
		x += rng.randf_range(1.6, 3.6)
	_ink(n, pts, col, k * 0.55, 1.1)

## the plan of the working, as a prospector drew it for himself: the code's steps as a drift — two walls, bending — from
## a lantern to a cross; a set of timber across it at every step's end (so each stretch can be counted), the rock
## hatched along its walls, and notes in a hand nobody can read
func _draw_plan() -> void:
	var code := Stones.code_of(s)
	if code.is_empty(): return
	var k := 1.0
	var done := bool(s.get("code_done", false))
	var pts: Array[Vector2] = [Vector2.ZERO]
	for d: Vector2i in code: pts.append(pts[-1] + Vector2(d.y, d.x))   # (a step: rows down, columns right)
	var lo := pts[0]
	var hi := pts[0]
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	# in the paper's empty lower half, over the plate
	var area := Rect2(_plan.size.x * 0.14, _plan.size.y * 0.5, _plan.size.x * 0.72, _plan.size.y * 0.33)
	var ext := (hi - lo).max(Vector2.ONE)
	var u := minf(minf(area.size.x / (ext.x + 0.8), area.size.y / (ext.y + 0.8)), 50.0)
	var org := area.get_center() - (lo + hi) * 0.5 * u
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s.get("id", 1)) * 7919 + 13
	var col := Color(glow.r, glow.g, glow.b, 1.0)
	var hw := clampf(u * 0.17, 4.0, 8.0)       # half the drift's width
	var P: Array[Vector2] = []
	for q in pts: P.append(org + q * u)
	var m := P.size()
	# the two walls: the way's line set off to either side, mitred at the bends, open at the lantern's end, closed
	# round the cross in a little chamber
	for side: float in [-1.0, 1.0]:
		var wall: Array[Vector2] = []
		for i in m:
			var d0 := (P[i] - P[i - 1]).normalized() if i > 0 else (P[1] - P[0]).normalized()
			var d1 := (P[i + 1] - P[i]).normalized() if i < m - 1 else d0
			var n0 := d0.orthogonal() * side
			var n1 := d1.orthogonal() * side
			var off := n0 if n0.dot(n1) > 0.99 else (n0 + n1)
			var grow := 1.5 if i == m - 1 else 1.0
			wall.append(P[i] + off * hw * grow + (d0 * hw * 1.5 if i == m - 1 else Vector2.ZERO))
		for i in m - 1:
			_ink(_plan, _shaky(wall[i], wall[i + 1], rng, 0.9), col, k * rng.randf_range(0.75, 1.0))
			# the rock, hatched along the wall's outer side — here and there
			var dir := (wall[i + 1] - wall[i]).normalized()
			var out := dir.orthogonal() * side
			if out.dot((wall[i] - P[i])) < 0.0: out = -out
			var ln := wall[i].distance_to(wall[i + 1])
			var x := rng.randf_range(3.0, 8.0)
			while x < ln - 3.0:
				if rng.randf() < 0.55:
					var h0 := wall[i] + dir * x + out * 2.0
					_plan.draw_line(h0, h0 + (out + dir * 0.7).normalized() * rng.randf_range(4.0, 7.5), Color(col, 0.33 * k), 1.1, true)
				x += rng.randf_range(4.5, 8.0)
	# the chamber's end wall, behind the cross
	var dl := (P[m - 1] - P[m - 2]).normalized()
	var nl := dl.orthogonal()
	var ec := P[m - 1] + dl * hw * 1.5
	_ink(_plan, _shaky(ec - nl * hw * 1.5, ec + nl * hw * 1.5, rng, 0.7), col, k)
	# the sets of timber: across the drift where every step ends (but the last), a little past its walls
	for i in range(1, m - 1):
		var d0 := (P[i] - P[i - 1]).normalized()
		var d1 := (P[i + 1] - P[i]).normalized()
		if d0.dot(d1) > 0.99:
			var n0 := d0.orthogonal()
			for g: float in [-1.6, 1.6]:
				_ink(_plan, _shaky(P[i] + d0 * g - n0 * (hw + 2.5), P[i] + d0 * g + n0 * (hw + 2.5), rng, 0.4), col, k * 0.85, 1.4)
		else:
			# at a bend: a prop set cornerwise
			var c0 := (d1 - d0).normalized()
			_ink(_plan, _shaky(P[i] - c0 * (hw + 2.0) * 1.3, P[i] + c0 * (hw + 2.0) * 1.3, rng, 0.4), col, k * 0.85, 1.4)
	# the lantern it starts from: a ring in the drift's mouth, rays round it
	var st := P[0]
	_plan.draw_arc(st, hw * 0.75, 0.0, TAU, 20, Color(col, 0.95 * k), 1.8, true)
	_plan.draw_circle(st, 1.6, Color(col, 0.9 * k))
	for i in 8:
		var a := i * TAU / 8.0 + 0.2
		_plan.draw_line(st + Vector2.from_angle(a) * (hw + 4.0), st + Vector2.from_angle(a) * (hw + 8.0 + 2.5 * (i % 2)), Color(col, 0.6 * k), 1.4, true)
	# the cross it ends at (solved: a tick)
	var en := P[m - 1]
	var cs := hw * 0.85
	if done:
		_ink(_plan, PackedVector2Array([en + Vector2(-cs, 0), en + Vector2(-cs * 0.2, cs), en + Vector2(cs * 1.2, -cs)]), col, k, 2.4)
	else:
		_ink(_plan, _shaky(en + Vector2(-cs, -cs), en + Vector2(cs, cs), rng, 0.5), col, k, 2.4)
		_ink(_plan, _shaky(en + Vector2(-cs, cs), en + Vector2(cs, -cs), rng, 0.5), col, k, 2.4)
	# (26.11: a north arrow with an N stood here — a hint at nothing, it only misled: gone)
	# his notes
	_scrawl(_plan, Vector2(area.position.x + 8.0, area.end.y + 9.0), 110.0, rng, col, k)
	_scrawl(_plan, Vector2(area.position.x + 4.0, area.position.y - 6.0), 64.0, rng, col, k)
