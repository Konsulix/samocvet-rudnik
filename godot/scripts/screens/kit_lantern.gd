class_name KitLantern
extends Control
## The old miner's lantern hanging inside a window's top-left corner. A real one (23.12): turned brass, a glass globe, a
## flame that lights the metal round it (KitMetal), on a chain of real links that hangs, swings in the draughts, leans
## with the phone and swings off when touched. Its origin is the hook.

const LINKS := 4
const LINK := 5.4          # one chain link, points
const G := 420.0           # how hard it hangs: a swing of about two seconds
const STEP := 1.0 / 120.0
const RIM := 5.0           # how deep the window's brass rim is, points (window_gold.png: 15 px)
const FLAME := -0.585      # the flame's middle, in the lantern's own height
var height := 60.0
var links := LINKS         # a longer chain: `reach_top`
var _t := randf() * 10.0
var _glow: Texture2D
## the window it hangs in (Kit.lantern): it opens with it - fades in and grows from its middle as the card does, so
## the lantern never shows before its window
var follow: Control
var hook := Vector2.ZERO
var behind := false        # it hangs from behind a window's rim: the rim's shade lies on the chain

## the frame it hangs in is a wall to it: its inner side, left of the hook (points; none - no wall). Tilted far, the lantern
## leans on the brass from within and stays there (25.12, the user: it swung out over the frame)
var wall := -INF
var _g := Vector3(0, -1, 0)
static var test_tilt := INF        # (a snapshot key: `tilt=0.4`, the phone held askew)

var _st: KitMetal.Stage
var _body: Node3D
var _chain: MultiMeshInstance3D
var _gold: ShaderMaterial
var _flame_m: ShaderMaterial
var _glass_m: ShaderMaterial
var _p := PackedVector3Array()     # the chain's joints and, last, the lantern's weight
var _q := PackedVector3Array()     # where they were a step ago
var _left := 0.0
var _spin := 0.2
var _spin_v := 0.0
var _r := Rect2()

func _init(h := 60.0) -> void:
	height = h
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.3, Color(1, 1, 1, 0.42))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 128
	gt.height = 128
	_glow = gt
	_st = KitMetal.Stage.new(0.13)
	add_child(_st)
	_build()
	_hang()

static var _metal_mesh: ArrayMesh
static var _glass_mesh: ArrayMesh

## the brass of it, one unit high, the top of its handle at the origin: a barn lantern of the old make. Made once a run
static func _brass() -> ArrayMesh:
	if _metal_mesh: return _metal_mesh
	var s := KitMetal.Shape.new()
	# the handle, iron, over the cap from shoulder to shoulder; a wooden grip on it, waisted where the chain holds it
	s.stuff = 2.0
	var bail := PackedVector3Array()
	for k in 33:
		var t := PI * k / 32.0
		bail.append(Vector3(cos(t) * 0.232, sin(t) * 0.262 - 0.27, 0))
	s.wire(bail, 0.0105)
	s.stuff = 3.0
	var across := Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, -0.012, 0))
	s.turn([[0.0, 0.088], [0.016, 0.088], [0.021, 0.08], [0.025, 0.06], [0.0255, 0.036], [0.021, 0.018], [0.018, 0.0], [0.021, -0.018], [0.0255, -0.036], [0.025, -0.06], [0.021, -0.08], [0.016, -0.088], [0.0, -0.088]], 0.003, 20, across)
	s.stuff = 0.0
	# the cap: knob, dome, its rolled brim; the chimney under it with a bead; the hood over the globe
	s.turn([[0.0, -0.094], [0.018, -0.096], [0.026, -0.106], [0.024, -0.118], [0.014, -0.126], [0.03, -0.134], [0.066, -0.142], [0.1, -0.158], [0.126, -0.18], [0.142, -0.206],
		[0.158, -0.212], [0.16, -0.222], [0.14, -0.226], [0.092, -0.226], [0.092, -0.288], [0.1, -0.292], [0.104, -0.3], [0.1, -0.308], [0.092, -0.312], [0.092, -0.33],
		[0.118, -0.346], [0.146, -0.372], [0.158, -0.398], [0.166, -0.402], [0.166, -0.414], [0.15, -0.418], [0.12, -0.418]], 0.006, 48, Transform3D.IDENTITY, [[-0.238, -0.276, 0.6]], [[-0.134, -0.207], [-0.338, -0.4]])
	# the gallery that holds the globe, the burner's cone in it
	s.turn([[0.0, -0.664], [0.018, -0.664], [0.02, -0.68], [0.046, -0.692], [0.066, -0.712], [0.07, -0.73], [0.11, -0.734]])
	s.turn([[0.12, -0.722], [0.142, -0.722], [0.15, -0.728], [0.15, -0.74], [0.136, -0.746], [0.128, -0.752], [0.128, -0.77], [0.15, -0.776]], 0.006, 48, Transform3D.IDENTITY, [[-0.728, -0.74, 0.3]])
	# the tank: a rolled seam above and below, a foot
	s.turn([[0.1, -0.768], [0.17, -0.776], [0.206, -0.79], [0.222, -0.804], [0.23, -0.81], [0.23, -0.822], [0.219, -0.828], [0.226, -0.842], [0.2305, -0.858], [0.232, -0.874], [0.2305, -0.89], [0.226, -0.906], [0.218, -0.922], [0.216, -0.926],
		[0.228, -0.932], [0.232, -0.942], [0.228, -0.952], [0.222, -0.956], [0.24, -0.968], [0.244, -0.98], [0.238, -0.99], [0.0, -0.992]], 0.006, 56, Transform3D.IDENTITY, [], [[-0.772, -0.803], [-0.827, -0.927]])
	# the air pipes: out of the tank, up past the globe, bent over into the chimney; collars where they join
	for e: float in [-1.0, 1.0]:
		var pipe := KitMetal.curve([[0.168 * e, -0.8], [0.2 * e, -0.772], [0.236 * e, -0.744], [0.252 * e, -0.7], [0.256 * e, -0.6], [0.256 * e, -0.44], [0.252 * e, -0.36], [0.23 * e, -0.304], [0.186 * e, -0.272], [0.088 * e, -0.26]])
		s.stuff = 1.0
		s.wire(pipe, 0.0205, false, Vector3.BACK, 14, 0.25)
		s.stuff = 0.0
		for y: float in [-0.69, -0.4]:
			s.turn([[0.018, 0.016], [0.027, 0.014], [0.029, 0.0], [0.027, -0.014], [0.018, -0.016]], 0.003, 16, Transform3D(Basis.IDENTITY, Vector3(0.2545 * e, y, 0)))
		# the ear the handle turns on
		s.turn([[0.0, 0.014], [0.014, 0.012], [0.02, 0.0], [0.014, -0.012], [0.0, -0.014]], 0.003, 12, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.24 * e, -0.285, 0)))
	# the guard: two hoops round the globe, crossed wires before and behind it
	s.stuff = 2.0
	for y: float in [-0.5, -0.63]:
		var hoop := PackedVector3Array()
		for k in 48: hoop.append(Vector3(cos(TAU * k / 48) * 0.25, y, sin(TAU * k / 48) * 0.196))
		s.wire(hoop, 0.0078, true, Vector3.UP, 8)
	s.stuff = 0.0
	# the filler's cap on the tank's shoulder, the little wheel that turns the wick
	var tilt := Basis(Vector3.BACK, -0.45) * Basis(Vector3.RIGHT, 0.55)
	s.turn([[0.0, 0.03], [0.026, 0.028], [0.034, 0.022], [0.034, 0.006], [0.028, 0.002], [0.028, -0.02]], 0.004, 20, Transform3D(tilt, Vector3(0.1, -0.776, 0.135)), [[0.022, 0.006, 0.3]])
	var out := Basis(Vector3.RIGHT, PI / 2) * Basis.IDENTITY
	s.turn([[0.0, 0.05], [0.026, 0.049], [0.03, 0.044], [0.03, 0.036], [0.026, 0.031], [0.006, 0.03], [0.006, -0.03]], 0.003, 16, Transform3D(Basis(Vector3.UP, -0.5) * out, Vector3(-0.07, -0.752, 0.13)))
	_metal_mesh = s.mesh()
	var g := KitMetal.Shape.new()
	g.turn([[0.128, -0.414], [0.14, -0.44], [0.162, -0.482], [0.176, -0.53], [0.18, -0.575], [0.174, -0.625], [0.158, -0.672], [0.136, -0.71], [0.128, -0.728]], 0.001, 48)
	_glass_mesh = g.mesh()
	return _metal_mesh

func _build() -> void:
	_gold = KitMetal.gold()
	_gold.set_shader_parameter("flame_r", height * 0.5)
	_body = Node3D.new()
	_st.root.add_child(_body)
	var b := Node3D.new()
	b.scale = Vector3.ONE * height
	b.name = "b"
	_body.add_child(b)
	KitMetal.piece(_brass(), b, _gold)
	# the flame, the globe over it
	_flame_m = ShaderMaterial.new()
	_flame_m.shader = preload("res://shaders/lantern_flame.gdshader")
	_flame_m.render_priority = 0
	var q := QuadMesh.new()
	q.size = Vector2(0.24, 0.25)
	var fl := KitMetal.piece(q, _body, _flame_m)
	fl.name = "flame"
	fl.scale = Vector3.ONE * height
	fl.position = Vector3(0, FLAME + 0.022, 0) * height
	_glass_m = ShaderMaterial.new()
	_glass_m.shader = preload("res://shaders/lantern_glass.gdshader")
	_glass_m.render_priority = 1
	KitMetal.piece(_glass_mesh, b, _glass_m)

## the chain and the lantern at rest under the hook
func _hang() -> void:
	if _chain: _chain.queue_free()
	_chain = KitMetal.links(links, LINK, _st.root)
	(_chain.material_override as ShaderMaterial).set_shader_parameter("flame_r", height * 0.5)
	_p.resize(links + 2)
	for i in links + 1: _p[i] = Vector3(0, -i * LINK, 0)
	_p[links + 1] = _p[links] + Vector3(sin(_t) * 2.0, -height * 0.6, 0)
	_q = _p.duplicate()
	var wide := minf(height * 2.8, (links * LINK + height) * 1.25 + height * 0.7)
	_r = Rect2(-wide / 2, -5, wide, links * LINK + height * 1.12 + 8)
	_st.frame(_r)

## hangs from `top_y` (parent's y, e.g. the screen's edge) on a longer chain; the lantern stays where it hung
func reach_top(top_y: float) -> void:
	var low := position.y + LINKS * LINK
	# the hook stays on the screen (just past its edge the whole lantern dropped out of the picture)
	links = maxi(LINKS, floori((low - top_y) / LINK))
	position.y = low - links * LINK
	_hang()

func _process(dt: float) -> void:
	_t += dt
	if is_instance_valid(follow):
		modulate.a = follow.modulate.a
		scale = follow.scale
		position = follow.position + follow.pivot_offset + (hook - follow.pivot_offset) * follow.scale
	_left = minf(_left + dt, 0.1)
	while _left >= STEP:
		_left -= STEP
		_step()
	_pose()
	queue_redraw()

func _step() -> void:
	# down: the phone's own, when it says (held askew the lantern hangs true); draughts come and go
	var down := Vector3(0, -1, 0)
	var g := Input.get_gravity()
	if test_tilt != INF: g = Vector3(test_tilt, -sqrt(1.0 - test_tilt * test_tilt), 0) * 9.8
	if g.length() > 3.0: down = Vector3(clampf(g.x / g.length(), -0.4, 0.4), -1, 0).normalized()
	# (the hand's own tremble is not a tilt)
	_g = _g.lerp(down, STEP * 5.0)
	down = _g
	var wind := Vector3(sin(_t * 0.9) * 0.012 + sin(_t * 2.35 + 1.0) * 0.009 * (1.0 + sin(_t * 0.31)), 0, sin(_t * 1.7 + 2.0) * 0.018)
	var acc := (down + wind) * G * STEP * STEP
	var last := links + 1
	for i in range(1, last + 1):
		var v := (_p[i] - _q[i]) * 0.9935   # (two or three swings and it hangs still again)
		_q[i] = _p[i]
		_p[i] += v + acc
	for it in 14:
		for i in last:
			var ln := LINK if i < links else height * 0.6
			var d := _p[i + 1] - _p[i]
			var off := d * (1.0 - ln / maxf(d.length(), 0.001))
			# (the hook holds; the lantern is far heavier than its chain)
			var wa := 0.0 if i == 0 else 1.0
			var wb := 0.04 if i == links else 1.0
			_p[i] += off * wa / (wa + wb)
			_p[i + 1] -= off * wb / (wa + wb)
	var edge := wall if wall != -INF else RIM - hook.x if behind else -INF
	if edge != -INF:
		for i in range(1, links + 1): _p[i].x = maxf(_p[i].x, edge + 1.5)
		# its tank, the widest and the lowest of it, may touch the brass, no more; a soft knock back
		var least := _p[links].x + (edge + height * 0.25 - _p[links].x) * 0.6
		if _p[last].x < least:
			var v := _p[last].x - _q[last].x
			_p[last].x = least
			_q[last].x = least + v * 0.22
	_spin_v += (0.05 + sin(_t * 0.43) * 0.5 - _spin) * 2.0 * STEP
	_spin_v *= 0.996
	_spin += _spin_v * STEP

func _pose() -> void:
	for i in links: KitMetal.lay(_chain.multimesh, i, _p[i], _p[i + 1])
	var y := (_p[links] - _p[links + 1]).normalized()
	var z := Vector3.RIGHT.cross(y).normalized()
	_body.transform = Transform3D(Basis(y.cross(z), y, z), _p[links] + y * height * 0.03)
	(_body.get_node("b") as Node3D).rotation.y = _spin
	var f := _flame()
	_flame_m.set_shader_parameter("level", f)
	_flame_m.set_shader_parameter("lean", clampf((_q[links + 1].x - _p[links + 1].x) * 0.5, -0.5, 0.5))
	_glass_m.set_shader_parameter("level", f)
	for m: ShaderMaterial in [_gold, _chain.material_override]:
		m.set_shader_parameter("flame_at", _body.transform * Vector3(0, height * FLAME, 0))
		m.set_shader_parameter("flame_k", f)

## how bright the flame is now, ~0.7..1: slow breathing, a quicker waver and now and then a short dip
func _flame() -> float:
	var f := 0.86 + 0.07 * sin(_t * 2.3) + 0.05 * sin(_t * 7.1 + 1.3) + 0.03 * sin(_t * 13.7)
	var dip := maxf(0.0, sin(_t * 0.9 + 2.0)) ** 24
	return f - 0.18 * dip

## a finger on it sets it swinging (the touch goes on to whatever is under it)
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or modulate.a < 0.5: return
	var push := Vector2.ZERO
	var press := (e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and (e as InputEventMouseButton).pressed)
	var drag := e is InputEventScreenDrag or (e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask != 0)
	if not (press or drag): return
	var at: Vector2 = get_global_transform_with_canvas().affine_inverse() * (e.get("position") as Vector2)
	var c := Vector2(_p[links + 1].x, -_p[links + 1].y)
	if absf(at.x - c.x) > height * 0.34 or absf(at.y - c.y) > height * 0.55: return
	if press:
		push = Vector2(-55.0 if at.x > c.x else 55.0, 0)
		_spin_v += 5.0 * signf(push.x)
		Sfx.buzz(8)
	else:
		push = Vector2(clampf((e.get("relative") as Vector2).x, -8, 8) * 5.0, 0)
	# (never past ~30 degrees, however hard it is teased: it keeps to its picture)
	var v := (_p[links + 1] - _q[links + 1]) / STEP + Vector3(push.x, 0, absf(push.x) * 0.2)
	_q[links + 1] = _p[links + 1] - v.limit_length(72.0) * STEP

func _draw() -> void:
	var f := _flame()
	var y := (_p[links] - _p[links + 1]).normalized()
	var g3 := _p[links] + y * height * FLAME
	var glass := Vector2(g3.x, -g3.y)
	# the pool of light on the slate, the halo; the lantern; the flame's own light over its glass
	draw_texture_rect(_glow, Rect2(glass - Vector2(150, 150), Vector2(300, 300)), false, Color(1.0, 0.7, 0.32, 0.2 * f))
	draw_texture_rect(_glow, Rect2(glass - Vector2(height, height) * 0.7, Vector2(height, height) * 1.4), false, Color(1.0, 0.72, 0.34, 0.42 * f))
	var tx := _st.get_texture()
	if not behind:
		draw_texture_rect(tx, _r, false)
	else:
		# in a window it hangs from behind the rim: the rim's shade lies on the chain's first links
		var ys: Array[float] = [_r.position.y, RIM - hook.y, RIM - hook.y + 7.0, _r.end.y]
		var dim: Array[float] = [0.3, 0.3, 1.0, 1.0]
		for i in 3:
			var a := Color(dim[i], dim[i], dim[i])
			var b := Color(dim[i + 1], dim[i + 1], dim[i + 1])
			var u := (ys[i] - _r.position.y) / _r.size.y
			var v := (ys[i + 1] - _r.position.y) / _r.size.y
			draw_polygon(PackedVector2Array([Vector2(_r.position.x, ys[i]), Vector2(_r.end.x, ys[i]), Vector2(_r.end.x, ys[i + 1]), Vector2(_r.position.x, ys[i + 1])]),
				PackedColorArray([a, a, b, b]), PackedVector2Array([Vector2(0, u), Vector2(1, u), Vector2(1, v), Vector2(0, v)]), tx)
	draw_texture_rect(_glow, Rect2(glass - Vector2(height, height) * 0.3, Vector2(height, height) * 0.6), false, Color(1.0, 0.8, 0.45, 0.34 * f))
