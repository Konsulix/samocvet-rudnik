# A melt patch on the glass. Small menisci feed one another. The release
# time is set by the mass of each drop. Its track stays wet after impact.
extends Node2D

const COUNT := 8
const TERMINAL := 226.0
const SITES := [
	Vector2(-5.3,-10.0),Vector2(1.7,-2.8),Vector2(-3.9,9.3),Vector2(10.2,14.4),
	Vector2(0.7,27.0),Vector2(17.2,-4.7),Vector2(-15.3,-1.7),Vector2(8.9,-17.1)
]
const RADII := [3.71,4.27,3.54,2.50,2.66,1.67,1.91,2.55]
var _water := ShaderMaterial.new()
var _drops := PackedVector4Array()
var _sites := PackedVector2Array()
var _dry := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _route := Vector4.ZERO
var _scale := 1.0
var _clock := 10.0
var _landed := false
var _hit_time := 0.0
var _hold := false
var area: Rect2
var merges := 0
var pin := Vector2.ZERO


func setup(shader: Shader) -> void:
	_water.shader = shader
	material = _water
	for a in [_drops,_sites,_dry,_vx,_vy]:
		a.resize(COUNT)
	visible = false


func condense(at: Vector2, factor: float, sign_x: float, natural: bool) -> void:
	_clock = 0.0
	_scale = factor
	_landed = false
	_hit_time = 9.0
	_hold = natural
	pin = Vector2.ZERO
	# Centre of the drainage channel, upper end, lower end and phase.
	_route = Vector4(at.x,at.y-6.0,at.y-6.0,at.x*0.39+at.y*0.24)
	_drops.fill(Vector4.ZERO)
	_dry.fill(0.0)
	_vx.fill(0.0)
	_vy.fill(0.0)
	for i in COUNT:
		_sites[i] = at + SITES[i] * Vector2(sign_x,1.0) * factor


func freeze() -> void:
	pin = Vector2.ZERO
	_clock = 10.0
	area = Rect2()
	visible = false


func _move(i: int, dt: float, ledge: float) -> void:
	if _dry[i] > 0.0: return
	var t := _clock - 0.045 - i * 0.031
	if t <= 0.0: return
	var b := _drops[i]
	if b.z < 0.001:
		b.x = _sites[i].x
		b.y = _sites[i].y
	var r: float = RADII[i] * _scale
	if b.y < ledge and t < 0.70: b.z = maxf(b.z,r*smoothstep(0.0,0.36+0.03*i,t))
	if _hold and i == COUNT-1:
		# A pinned impurity stalls the contact line. It remains at the
		# end of the thaw and becomes the nucleus of the next cycle.
		var drag := smoothstep(0.21,2.96,t)
		b.y = minf(ledge-14.0,_sites[i].y + 59.0*drag)
		var dy := b.y-_route.y
		var drain := _route.x + 1.75*sin(dy*0.052+_route.w) + 0.64*sin(dy*0.143)
		b.x = lerpf(_sites[i].x,drain,smoothstep(0.0,0.69,drag))
		b.w = 0.15*drag + 0.21*sin(PI*drag)
		b.z = lerpf(b.z,3.15+1.23*_scale,minf(1.0,dt*1.41*drag))
		pin = Vector2(b.x,b.y)
	elif b.y >= ledge:
		b.y += 7.0*dt
		b.z = maxf(0.0,b.z-17.5*dt)
		if b.z < 0.25:
			_dry[i] = 1.0
			b.z = 0.0
	else:
		var tug := smoothstep(0.04,0.49,t)
		var dy := b.y-_route.y
		var drain := _route.x + 1.75*sin(dy*0.052+_route.w) + 0.64*sin(dy*0.143)
		var tension := (drain-b.x) * (3.4+5.9*b.w) * tug
		_vx[i] = lerpf(_vx[i],tension,minf(dt*14.0,1.0))
		# Gravity beats pinning first for the larger drops, in sudden
		# starts as the front crosses fine scratches on the glass.
		var loose := smoothstep(0.20,0.55,t+(b.z-4.2)*0.132)
		var drag := 0.44 + 0.56*smoothstep(-0.96,0.24,sin(dy*0.107+_route.w))
		var pull := (104.0+10.2*b.z*b.z)*loose*drag
		_vy[i] = minf(TERMINAL,_vy[i]+pull*dt)
		b.x += _vx[i]*dt
		b.y = minf(ledge,b.y+_vy[i]*dt)
		b.w = _vy[i]/TERMINAL
	_drops[i] = b


func _join(i: int) -> void:
	var a := _drops[i]
	if a.z < 0.36: return
	for j in range(i+1,COUNT-1 if _hold else COUNT):
		var b := _drops[j]
		if b.z < 0.36: continue
		var d := Vector2(a.x-b.x,(a.y-b.y)*0.82)
		if d.length_squared() > pow((a.z+b.z)*0.93,2.0): continue
		var total := a.z*a.z+b.z*b.z
		var ratio := b.z*b.z/total
		a = a.lerp(b,ratio)
		a.z = sqrt(total)
		_vx[i] = lerpf(_vx[i],_vx[j],ratio)
		_vy[i] = lerpf(_vy[i],_vy[j],ratio)
		_dry[j] = 1.0
		_drops[j] = Vector4.ZERO
		merges += 1
	_drops[i] = a


# One impact at most per thaw. Copy only what's needed for refraction.
func step(dt: float, ledge: float) -> bool:
	if not visible and _clock > 3.65: return false
	_clock += dt
	area = Rect2()
	var hit := false
	var fade := 1.0 - smoothstep(2.41,3.14,_clock)
	for i in COUNT:
		_move(i,dt,ledge)
	for i in COUNT:
		_join(i)
		var b := _drops[i]
		if b.z < 0.16: continue
		if b.y >= ledge and b.z > 2.7 and not _landed:
			_hit_time = _clock
			_landed = true
			hit = true
		if b.z > 3.1 and b.w > 0.12 and (not _hold or i != COUNT-1):
			_route.z = maxf(_route.z,minf(ledge,b.y))
		var w := 2.6 + b.z * (2.43 if b.y >= ledge-b.z else 1.17)
		var h := 2.6 + b.z * maxf(1.6,b.w*5.7)
		var rect := Rect2(b.x-w,b.y-h,2*w,h+1.6*b.z+2.6)
		area = rect if area.size.x <= 0.0 else area.merge(rect)
	if _route.z-_route.y > 8.0 and fade > 0.004:
		var track := Rect2(_route.x-7,_route.y-4,14,_route.z-_route.y+7)
		area = track if not area.has_area() else area.merge(track)
	if area.size.x > 0.0:
		area.size.y = minf(area.size.y,ledge+5.0-area.position.y)
	visible = area.has_area()
	if visible:
		_water.set_shader_parameter("beads",_drops)
		_water.set_shader_parameter("route",_route)
		_water.set_shader_parameter("film",Vector3(_clock,fade,maxf(0.0,_clock-_hit_time)))
		_water.set_shader_parameter("ledge",ledge)
		queue_redraw()
	return hit


func _draw() -> void:
	draw_rect(area, Color.WHITE)
