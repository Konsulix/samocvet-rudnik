# A fixed pool and a triangle list on either side of the lettering. No emitter node or timer per impact.
extends RefCounted

const LIMIT := 144
enum { SPARK = 0, BEAD = 2, STEAM = 4, CHIP = 6 }

class Fleck:
	var kind := 0
	var p: Vector2
	var speed: Vector2
	var gravity: float
	var radius: float
	var life: float
	var energy: float
	var phase: float
	var age: float
	var below := false


var _rng := RandomNumberGenerator.new()
var _pool: Array[Fleck] = []
var _used := 0
var fallen := 0
var _drift := 0.0
var _spray := 0.0
var _indices := PackedInt32Array()
var _xy := PackedVector2Array()
var _uv := PackedVector2Array()
var _rgba := PackedColorArray()
var _n := 0


func setup(number: int) -> void:
	_rng.seed = number ^ 735263
	for i in LIMIT:
		_pool.append(Fleck.new())


func _emit(kind: int, p: Vector2, speed: Vector2, g: float, r: float, life: float, power: float) -> void:
	if _used >= LIMIT:
		return
	var f := _pool[_used]
	_used += 1
	f.kind = kind
	f.p = p
	f.speed = speed
	f.gravity = g
	f.radius = r
	f.life = life
	f.energy = power
	f.phase = _rng.randf()
	f.age = 0.0
	f.below = false


func splash(p: Vector2, weight: float, tap := false) -> void:
	var scale := sqrt(weight)
	for i in roundi(5.0+weight*13.0):
		var v := Vector2(_rng.randf_range(-126,126),-_rng.randf_range(42,211)) * scale
		var thick := i%5 == 0
		var r := _rng.randf_range(1.33,2.77) * (1.61 if thick else 1.0)
		var time := _rng.randf_range(0.35,0.83)*scale
		var g := _rng.randf_range(280.0,533.0)
		_emit(BEAD if thick else SPARK,p+Vector2(_rng.randf_range(-5,5),0),v,
			g,r*minf(1.14,scale),time if tap else minf(time,-2.16*v.y/g),1.0)
	if not tap:
		for i in ceili(2.4*weight):
			var speed := Vector2(_rng.randf_range(-19,19),-_rng.randf_range(36,59))
			_emit(STEAM,p+Vector2(_rng.randf_range(-6,6),-1),speed,-16.0,
				_rng.randf_range(16,25)*scale,_rng.randf_range(0.95,1.56),0.72)


func shed(p: Vector2, strength := 1.0) -> void:
	var speed := Vector2(_rng.randf_range(-42,42),_rng.randf_range(-68,21))
	_emit(CHIP,p,speed,411.0,_rng.randf_range(3.7,8.6)*strength,
		_rng.randf_range(0.59,1.06),_rng.randf_range(0.37,0.91))
	if _rng.randf()<0.63:
		_emit(SPARK,p,-speed*0.8,223.0,2.69,0.53,0.92)


func airborne() -> bool:
	return _used>fallen


func step(dt: float, base: Vector2, spread: float, heat: float, rim: float) -> void:
	fallen = 0
	var i := 0
	while i < _used:
		var f := _pool[i]
		f.age += dt
		if f.age >= f.life:
			_used -= 1
			_pool[i] = _pool[_used]
			_pool[_used] = f
			continue
		f.p += (f.speed + Vector2(0,0.5*dt*f.gravity))*dt
		f.speed.y += f.gravity*dt
		if f.kind==CHIP and f.p.y>rim+16.0:
			f.below = true
			fallen += 1
		i += 1
	_drift += dt * (2.1 + heat*12.6)
	while _drift >= 1.0:
		_drift -= 1.0
		var p := base+Vector2(_rng.randf_range(-spread,spread),_rng.randf_range(-13,10))
		var v := Vector2(_rng.randf_range(-13,13),_rng.randf_range(-29,-6))
		_emit(SPARK,p,v,-_rng.randf_range(19,63),_rng.randf_range(1.47,3.33),
			_rng.randf_range(0.71,2.23),_rng.randf_range(0.72,1.0))


func spray(dt: float, p: Vector2, power: float) -> void:
	_spray += dt*power*34.0
	while _spray>=1.0:
		_spray -= 1.0
		var v := Vector2(_rng.randf_range(-110,110),_rng.randf_range(-128,-49))
		var origin := p + Vector2(_rng.randf_range(-19.0,19.0),0)
		if _rng.randf()<0.12:
			_emit(STEAM,origin,v*0.47,-20.0,_rng.randf_range(19,35),1.47,0.52)
		else:
			_emit(BEAD if _rng.randf()<0.24 else SPARK,origin,v,252.0,
				_rng.randf_range(1.75,3.98),minf(0.86,-v.y*0.0077),0.99)


func _quad(p: Vector2, a: Vector2, b: Vector2, kind: int, data: Color) -> void:
	var j := _n*4
	_xy[j] = p-a-b
	_xy[j+1] = p+a-b
	_xy[j+2] = p+a+b
	_xy[j+3] = p-a+b
	_uv[j] = Vector2(kind,0)
	_uv[j+1] = Vector2(kind+1,0)
	_uv[j+2] = Vector2(kind+1,1)
	_uv[j+3] = Vector2(kind,1)
	for i in 4:
		_rgba[j+i] = data
	_n += 1


func draw(layer: Node2D, below := false) -> void:
	var count := fallen if below else _used-fallen
	if count == 0:
		return
	_n = 0
	_xy.resize(4*count)
	_uv.resize(4*count)
	_rgba.resize(4*count)
	for i in _used:
		var f := _pool[i]
		if f.below != below:
			continue
		var u := f.age/f.life
		var p := f.p
		var dir := f.speed / maxf(0.001,f.speed.length())
		var r := f.radius
		var len := 1.0
		var opacity := smoothstep(0.0,0.082,u)*(1.0-smoothstep(0.42,1.0,u))
		if f.kind == STEAM:
			p.x += sin(u*7.0+f.phase*TAU) * (2.0+6.0*u)
			r *= 0.24+u*1.74
			len = 1.36
			opacity *= f.energy * (1.0-u)
		elif f.kind == CHIP:
			dir = Vector2.from_angle(8.7*u+f.phase*10.6)
			var flat := 0.19+0.81*absf(sin(u*6.2+f.phase*PI))
			r *= flat
			len = 1.46/flat
		elif f.gravity < 0.0:
			p.x += 8.0*sin(f.phase*TAU+6.0*u)
			opacity *= 0.64+0.35*f.phase
			len = 1.22+u
		else:
			len = 1.1 + minf(1.69,f.speed.length()*0.008)
		_quad(p,Vector2(dir.y,-dir.x)*r,dir*r*len,f.kind,Color(u,f.phase,f.energy,opacity))
	var first := _indices.size()/6
	_indices.resize(6*_n)
	for i in range(first,_n):
		var index := 6*i
		_indices[index] = i*4
		_indices[index+1] = i*4+1
		_indices[index+2] = i*4+2
		_indices[index+3] = i*4
		_indices[index+4] = i*4+2
		_indices[index+5] = i*4+3
	RenderingServer.canvas_item_add_triangle_array(layer.get_canvas_item(),_indices,_xy,_rgba,_uv)
