# A small lens of water left on the glass by a thaw. The visible mass is
# conserved when two droplets meet. Larger beads break free first.
extends Node2D

const COUNT := 8
const TERMINAL := 226.0
const SITES := [
	Vector2(-0.15, -0.31), Vector2(0.06, -0.08), Vector2(-0.29, 0.14),
	Vector2(0.31, 0.24), Vector2(0.0, 0.55), Vector2(0.53, -0.21),
	Vector2(-0.55, -0.06), Vector2(-0.05, 0.86)
]
const RADII := [4.85, 5.3, 3.8, 3.6, 3.45, 2.85, 2.45, 3.14]
var _water := ShaderMaterial.new()
var _drops := PackedVector4Array()
var _sites := PackedVector2Array()
var _dry := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _bias := 0.0
var _scale := 1.0
var _clock := 10.0
var _landed := false
var area: Rect2
var merges := 0


func setup(shader: Shader) -> void:
	_water.shader = shader
	material = _water
	for a in [_drops, _sites, _dry, _vx, _vy]:
		a.resize(COUNT)
	visible = false


func condense(at: Vector2, factor: float, sign_x: float) -> void:
	_clock = 0.0
	_scale = factor
	_bias = at.x
	_landed = false
	_drops.fill(Vector4.ZERO)
	_dry.fill(0.0)
	_vx.fill(0.0)
	_vy.fill(0.0)
	for i in COUNT:
		_sites[i] = at + SITES[i] * Vector2(45.0 * sign_x, 50.0) * factor


func _move(i: int, dt: float, ledge: float) -> void:
	if _dry[i] > 0.0: return
	var t := _clock - 0.07 - i * 0.025
	if t <= 0.0: return
	var b := _drops[i]
	if b.z < 0.001:
		b.x = _sites[i].x
		b.y = _sites[i].y
	var r: float = RADII[i] * _scale
	if b.y < ledge: b.z = maxf(b.z, r * smoothstep(0.0, 0.46, t))
	if b.y >= ledge:
		b.y += dt * 13.0
		if b.y > ledge + 1.0:
			b.z = maxf(0.0, b.z - dt * 25.0)
			if b.z < 0.25: _dry[i] = 1.0
	else:
		var tug := smoothstep(0.08, 0.64, t)
		_vx[i] = lerpf(_vx[i], (_bias - b.x) * 2.95 * tug, minf(dt * 9.0, 1.0))
		# Capillary pinning lets smaller beads hang and feed the larger one.
		var loose := smoothstep(0.19, 0.52, t + (b.z - 5.0) * 0.112)
		var gravity := (19.0 + 8.3 * b.z * b.z) * loose
		_vy[i] = minf(TERMINAL, _vy[i] + gravity * dt)
		b.x += _vx[i] * dt
		b.y = minf(ledge, b.y + _vy[i] * dt)
		b.w = _vy[i] / TERMINAL
	_drops[i] = b


func _join(i: int) -> void:
	var a := _drops[i]
	if a.z < 0.36: return
	for j in range(i+1, COUNT):
		var b := _drops[j]
		if b.z < 0.36: continue
		var d := Vector2(a.x-b.x, a.y-b.y)
		if d.length_squared() > pow((a.z+b.z)*0.84, 2.0): continue
		var total := a.z*a.z + b.z*b.z
		var ratio := b.z*b.z / total
		a = a.lerp(b, ratio)
		a.z = sqrt(total)
		_vx[i] = lerpf(_vx[i], _vx[j], ratio)
		_vy[i] = lerpf(_vy[i], _vy[j], ratio)
		_dry[j] = 1.0
		_drops[j] = Vector4.ZERO
		merges += 1
	_drops[i] = a


# Return one impact at most per thaw, regardless of the number of beads.
func step(dt: float, ledge: float) -> bool:
	if _clock > 3.0: return false
	_clock += dt
	area = Rect2()
	var hit := false
	if _clock < 3.0:
		for i in COUNT:
			_move(i, dt, ledge)
		for i in COUNT:
			_join(i)
			var b := _drops[i]
			if b.z < 0.2: continue
			if b.y >= ledge and b.z > 3.0 and not _landed:
				_landed = true
				hit = true
			var w := 2.3 + b.z * (2.43 if b.y >= ledge - b.z else 1.15)
			var h := 2.3 + b.z * maxf(1.6, b.w * 5.68)
			var rect := Rect2(b.x - w, b.y - h, 2.0*w, h + 1.6*b.z + 2.3)
			area = rect if area.size.x <= 0.0 else area.merge(rect)
	if area.size.x > 0.0:
		area.size.y = minf(area.size.y, ledge + 5.0 - area.position.y)
	visible = area.has_area()
	if visible:
		_water.set_shader_parameter("beads", _drops)
		_water.set_shader_parameter("strength", 1.0 - smoothstep(2.62, 3.0, _clock))
		_water.set_shader_parameter("ledge", ledge)
		queue_redraw()
	return hit


func _draw() -> void:
	draw_rect(area, Color.WHITE)
