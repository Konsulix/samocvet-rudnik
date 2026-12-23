class_name KitLantern
extends Control
## The old miner's lantern hanging inside a window's top-left corner. A real one (23.12): turned brass, a glass globe, a
## flame that lights the metal round it (KitMetal), on a chain of real links that hangs, swings in the draughts, leans
## with the phone and swings off when touched. Its origin is the hook.

const LINKS := 4
const LINK := 5.4          # one chain link, points
const G := 420.0           # how hard it hangs: a swing of about two seconds
const STEP := 1.0 / 120.0
var height := 60.0
var links := LINKS         # a longer chain: `reach_top`
var _t := randf() * 10.0
var _glow: Texture2D
## the window it hangs in (Kit.lantern): it opens with it - fades in and grows from its middle as the card does, so
## the lantern never shows before its window
var follow: Control
var hook := Vector2.ZERO

var _st: KitMetal.Stage
var _body: Node3D
var _chain: MultiMeshInstance3D
var _gold: ShaderMaterial
var _flame_m: ShaderMaterial
var _glass_m: ShaderMaterial
var _p := PackedVector3Array()     # the chain's joints and, last, the lantern's weight
var _q := PackedVector3Array()     # where they were a step ago
var _left := 0.0
var _spin := 0.4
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

## the lantern, one unit high, its ring's top at the origin
func _build() -> void:
	_gold = KitMetal.gold()
	_gold.set_shader_parameter("flame_r", height * 0.5)
	_body = Node3D.new()
	_st.root.add_child(_body)
	var b := Node3D.new()
	b.scale = Vector3.ONE * height
	b.name = "b"
	_body.add_child(b)
	var ring := PackedVector3Array()
	for k in 24: ring.append(Vector3(cos(TAU * k / 24) * 0.05, sin(TAU * k / 24) * 0.05 - 0.052, 0))
	KitMetal.piece(KitMetal.wire(ring, 0.012, true), b, _gold)
	# the chimney's cap, the glass's collar
	KitMetal.piece(KitMetal.lathe([[0.0, -0.1], [0.028, -0.102], [0.034, -0.118], [0.07, -0.128], [0.115, -0.15], [0.148, -0.18], [0.152, -0.194], [0.112, -0.2],
		[0.112, -0.236], [0.168, -0.25], [0.176, -0.262], [0.17, -0.272], [0.128, -0.278], [0.128, -0.326], [0.166, -0.336], [0.172, -0.348], [0.166, -0.358], [0.1, -0.362]]), b, _gold)
	# the burner
	KitMetal.piece(KitMetal.lathe([[0.0, -0.61], [0.03, -0.61], [0.034, -0.64], [0.06, -0.65], [0.064, -0.68], [0.1, -0.69], [0.1, -0.71]]), b, _gold)
	# the tank
	KitMetal.piece(KitMetal.lathe([[0.1, -0.694], [0.16, -0.7], [0.17, -0.712], [0.16, -0.726], [0.124, -0.732], [0.124, -0.772], [0.17, -0.786], [0.2, -0.808], [0.212, -0.834],
		[0.212, -0.914], [0.2, -0.932], [0.206, -0.944], [0.226, -0.952], [0.23, -0.966], [0.226, -0.98], [0.0, -0.985]]), b, _gold)
	# the two side pipes and the wires round the globe
	for s: float in [-1.0, 1.0]:
		var pipe := PackedVector3Array()
		for p: Array in [[0.15, -0.8], [0.2, -0.775], [0.232, -0.75], [0.244, -0.71], [0.246, -0.6], [0.246, -0.4], [0.244, -0.32], [0.232, -0.28], [0.2, -0.26], [0.14, -0.256]]:
			pipe.append(Vector3(p[0] * s, p[1], 0))
		KitMetal.piece(KitMetal.wire(pipe, 0.016), b, _gold)
	for y: float in [-0.455, -0.6]:
		var hoop := PackedVector3Array()
		for k in 40: hoop.append(Vector3(cos(TAU * k / 40) * 0.236, y, sin(TAU * k / 40) * 0.2))
		KitMetal.piece(KitMetal.wire(hoop, 0.0085, true, Vector3.UP, 8), b, _gold)
	# the flame, the globe over it
	_flame_m = ShaderMaterial.new()
	_flame_m.shader = preload("res://shaders/lantern_flame.gdshader")
	_flame_m.render_priority = 0
	var q := QuadMesh.new()
	q.size = Vector2(0.17, 0.2)
	var fl := KitMetal.piece(q, _body, _flame_m)
	fl.name = "flame"
	fl.scale = Vector3.ONE * height
	fl.position = Vector3(0, -0.52, 0) * height
	_glass_m = ShaderMaterial.new()
	_glass_m.shader = preload("res://shaders/lantern_glass.gdshader")
	_glass_m.render_priority = 1
	KitMetal.piece(KitMetal.lathe([[0.108, -0.36], [0.124, -0.39], [0.146, -0.44], [0.16, -0.5], [0.163, -0.55], [0.155, -0.61], [0.136, -0.66], [0.112, -0.695]]), b, _glass_m)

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
	if g.length() > 3.0: down = Vector3(clampf(g.x / g.length(), -0.4, 0.4), -1, 0).normalized()
	var wind := Vector3(sin(_t * 0.9) * 0.02 + sin(_t * 2.35 + 1.0) * 0.016 * (1.0 + sin(_t * 0.31)), 0, sin(_t * 1.7 + 2.0) * 0.03)
	var acc := (down + wind) * G * STEP * STEP
	var last := links + 1
	for i in range(1, last + 1):
		var v := (_p[i] - _q[i]) * 0.9985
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
	_spin_v += (0.4 + sin(_t * 0.43) * 0.35 - _spin) * 2.0 * STEP
	_spin_v *= 0.996
	_spin += _spin_v * STEP

func _pose() -> void:
	for i in links: KitMetal.lay(_chain.multimesh, i, _p[i], _p[i + 1])
	var y := (_p[links] - _p[links + 1]).normalized()
	var z := Vector3.RIGHT.cross(y).normalized()
	_body.transform = Transform3D(Basis(y.cross(z), y, z), _p[links] + y * height * 0.02)
	(_body.get_node("b") as Node3D).rotation.y = _spin
	var f := _flame()
	_flame_m.set_shader_parameter("level", f)
	_flame_m.set_shader_parameter("lean", clampf((_q[links + 1].x - _p[links + 1].x) * 0.5, -0.5, 0.5))
	_glass_m.set_shader_parameter("level", f)
	for m: ShaderMaterial in [_gold, _chain.material_override]:
		m.set_shader_parameter("flame_at", _body.transform * Vector3(0, -height * 0.52, 0))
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
	var g3 := _p[links] - y * height * 0.5
	var glass := Vector2(g3.x, -g3.y)
	# the pool of light on the slate, the halo; the lantern; the flame's own light over its glass
	draw_texture_rect(_glow, Rect2(glass - Vector2(150, 150), Vector2(300, 300)), false, Color(1.0, 0.7, 0.32, 0.2 * f))
	draw_texture_rect(_glow, Rect2(glass - Vector2(height, height) * 0.7, Vector2(height, height) * 1.4), false, Color(1.0, 0.72, 0.34, 0.42 * f))
	draw_texture_rect(_st.get_texture(), _r, false)
	draw_texture_rect(_glow, Rect2(glass - Vector2(height, height) * 0.3, Vector2(height, height) * 0.6), false, Color(1.0, 0.8, 0.45, 0.34 * f))
