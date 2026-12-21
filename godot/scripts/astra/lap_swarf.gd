extends Node3D
## Centred on the lap, independent of its rotation. The steel moves under
## the particles. Only settled grit and wet impact marks turn with it.

enum Kind { SPARK, DROP, SHARD, GRIT, SPOT }

class Bit:
	var kind: int
	var p: Vector3
	var v: Vector3
	var age := 0.0
	var life: float
	var radius: float
	var axis: Vector3
	var spin: float
	var tint: Color
	var mesh: MeshInstance3D
	var rebounds := 0
	var stuck := false
	var flash := 0.0
	var trail := 0.0

var _bits: Array[Bit] = []
var _rng := RandomNumberGenerator.new()
var _rays := ImmediateMesh.new()
var _light := ShaderMaterial.new()
var _drop := SphereMesh.new()
var _water: ShaderMaterial
var _crystal := ShaderMaterial.new()
var _flakes: Array[ArrayMesh] = []
var _radius: float
var _ink: Color

func setup(r: float, gem: Color, water: ShaderMaterial) -> void:
	_radius = r
	_ink = gem
	_water = water
	_drop.radius = 1.0
	_drop.height = 2.0
	_drop.radial_segments = 12
	_drop.rings = 7
	_light.shader = preload("res://shaders/lap_sparks.gdshader")
	_light.render_priority = 3
	_crystal.shader = preload("res://shaders/lap_water.gdshader")
	_crystal.set_shader_parameter("mode",6)
	_crystal.set_shader_parameter("powder",gem)
	_rng.seed = 4829
	for i in 5: _flakes.append(_flake())
	_attach(_rays,_light)

func _attach(geometry: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = geometry
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Each fragment has a jagged belt, a long point and a shallow broken back.
func _flake() -> ArrayMesh:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := PackedVector3Array()
	for i in 5:
		var a := i*TAU/5.0
		rim.append(Vector3(cos(a),0.0,sin(a)*0.63)*_rng.randf_range(0.55,1.14))
	for tip: Vector3 in [Vector3(-0.3,1.38,0.12),Vector3(0.46,-0.51,0.0)]:
		for i in 5:
			var a := rim[i]
			var b := rim[(i+1)%5]
			if tip.y < 0:
				a = rim[(i+1)%5]
				b = rim[i]
			var normal := (b-tip).cross(a-tip).normalized()
			mesh.set_normal(normal)
			mesh.set_uv(Vector2(0.5,1.0))
			mesh.add_vertex(tip)
			mesh.set_uv(Vector2.ZERO)
			mesh.add_vertex(a)
			mesh.set_uv(Vector2.RIGHT)
			mesh.add_vertex(b)
	return mesh.commit()

func _emit(kind: int, p: Vector3, v: Vector3, radius: float, life: float, tint: Color) -> void:
	var bit := Bit.new()
	bit.kind = kind
	bit.p = p
	bit.v = v
	bit.life = life
	bit.radius = radius
	bit.tint = tint
	bit.axis = Vector3(_rng.randf_range(-1,1),_rng.randf(),_rng.randf_range(-1,1)).normalized()
	bit.spin = _rng.randf_range(12.0,33.0)
	if kind == Kind.DROP:
		bit.mesh = _attach(_drop,_water)
	elif kind == Kind.SHARD or kind == Kind.GRIT:
		bit.mesh = _attach(_flakes[_rng.randi_range(0,_flakes.size()-1)],_crystal)
	_bits.append(bit)

func burst(at: Vector3, speed: float, score: float, wave: int, serial: int) -> void:
	_rng.seed = 17207 + serial*101 + wave
	var p := to_local(at)
	var tangent := Vector3.DOWN.cross(p)
	var dir := tangent.normalized()
	var chip := score < 0.5
	var hot := Color("#ffc44d") if score >= 1.0 else Color("#81e2ff")
	if chip: hot = Color("#ff5020")
	var count := 12 if score >= 1.0 else 8
	for i in count:
		var side := 1.0 if i%4 != 0 else -1.0
		var fan := dir.rotated(Vector3.UP,_rng.randf_range(-0.84,0.61))*side
		var v := fan*_rng.randf_range(0.34,1.08) + tangent*speed*0.16
		v.y = _rng.randf_range(0.115,0.51)
		_emit(Kind.SPARK,p,v,_rng.randf_range(0.00029,0.00078),_rng.randf_range(0.17,0.34),hot)
	for i in 10:
		var v := dir.rotated(Vector3.UP,_rng.randf_range(-1.3,1.7))*_rng.randf_range(0.13,0.72)
		v += tangent*speed*0.15
		v.y = _rng.randf_range(0.16,0.54)
		var water := i%3 != 0
		_emit(Kind.DROP if water else Kind.GRIT,p,v,_rng.randf_range(0.0008,0.0026),0.56,_ink)
	if chip and wave == 0:
		for i in 11:
			var v := Vector3.FORWARD.rotated(Vector3.UP,TAU*i/11.0)*_rng.randf_range(0.33,0.78)
			v.y = _rng.randf_range(0.49,0.96)
			_emit(Kind.SHARD,p+Vector3.UP*0.006,v,_rng.randf_range(0.0028,0.0088),0.76,_ink)

func splash(at: Vector3, speed: float) -> void:
	var p := to_local(at)
	p.y = 0.002
	for i in 15:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/15.0+_rng.randf()*0.16)
		var v := dir*_rng.randf_range(0.14,0.42) + Vector3.DOWN.cross(p)*speed*0.14
		v.y = _rng.randf_range(0.18,0.55)
		_emit(Kind.DROP,p,v,_rng.randf_range(0.0009,0.0026),0.5,Color.WHITE)

func _integrate(b: Bit, dt: float, speed: float) -> void:
	b.age += dt
	b.flash = maxf(0.0,b.flash-dt*18.0)
	if b.stuck:
		b.p = b.p.rotated(Vector3.DOWN,dt*speed)
		return
	b.trail += dt
	var prev := b.p
	b.v.y -= 4.7*dt
	b.p += b.v*dt
	var floor_y := b.radius*0.65
	if b.v.y >= 0.0 or b.p.y > floor_y or prev.y < 0.0: return
	var dist := Vector2(b.p.x,b.p.z).length()
	if dist > _radius or dist < _radius*0.144: return
	b.p.y = floor_y
	b.rebounds += 1
	b.flash = 1.0
	b.trail = 0.0
	var steel := Vector3.DOWN.cross(b.p)*speed
	if b.kind == Kind.DROP:
		b.mesh.queue_free()
		b.mesh = null
		b.kind = Kind.SPOT
		b.age = 0.0
		b.life = 0.28
		b.stuck = true
		b.p.y = 0.0021
	elif b.rebounds > 1 or b.v.y > -0.19:
		b.stuck = true
		b.life = minf(b.life,b.age+(0.055 if b.kind == Kind.SPARK else 0.29))
	else:
		b.v = b.v*Vector3(0.54,-0.39,0.54)+steel*0.23
		b.spin *= 0.63

func step(dt: float, speed: float, eye: Vector3) -> void:
	_rays.clear_surfaces()
	if _bits.is_empty(): return
	var segments := clampi(ceili(dt*150.0),1,24)
	var drawing := false
	for i in range(_bits.size()-1,-1,-1):
		var b := _bits[i]
		for part in segments: _integrate(b,dt/segments,speed)
		if b.age >= b.life or b.p.y < -0.26:
			if b.mesh: b.mesh.queue_free()
			_bits.remove_at(i)
			continue
		var left := 1.0-b.age/b.life
		if b.mesh:
			var size := b.radius * smoothstep(0.0,0.26,left)
			var pose := Basis(b.axis,b.age*b.spin) if not b.stuck else Basis(Vector3.UP,b.spin)
			if b.kind == Kind.DROP:
				pose = Basis(Quaternion(Vector3.UP,b.v.normalized())).scaled_local(Vector3(0.83,1.0+0.69*b.v.length(),0.83))
			if b.kind == Kind.SHARD:
				pose = pose.scaled_local(Vector3(0.65+0.35*b.axis.y,0.52+absf(b.axis.x)*1.18,0.67))
			if b.stuck: pose = pose.scaled(Vector3(1.0,0.52,1.0))
			b.mesh.transform = Transform3D(pose.scaled(Vector3.ONE*size),b.p)
			continue
		if not drawing:
			_rays.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			drawing = true
		var across := Vector3.DOWN.cross(b.p).normalized()
		if b.kind == Kind.SPOT:
			var rad := b.radius*(1.4+3.1*(1.0-left))
			_quad(b.p,across*rad*1.6,across.cross(Vector3.UP)*rad,Color(0.54,0.76,1,left),2)
		else:
			var trail := b.v * minf(b.trail,0.033*left)
			trail.y = minf(trail.y,b.p.y)
			var axis := trail.normalized() if trail.length_squared() > 0.000001 else across
			var width := axis.cross(eye-global_position-b.p).normalized()
			var half := axis*maxf(b.radius*1.6,trail.length()*0.5)
			_quad(b.p-half,half,width*b.radius*2.4,Color(b.tint,left),0)
			# The glint on the steel follows the projection of the hot grain.
			if b.p.y < 0.029 and Vector2(b.p.x,b.p.z).length() < _radius:
				var p := Vector3(b.p.x,0.0022,b.p.z)
				var shine := left*(0.29+b.flash*0.71)*(1.0-smoothstep(0.0,0.029,b.p.y))
				_quad(p,across*b.radius*10.0,across.cross(Vector3.UP)*b.radius*4.0,Color(b.tint,shine),1)
	if drawing: _rays.surface_end()

func _quad(p: Vector3, u: Vector3, v: Vector3, color: Color, kind: int) -> void:
	_rays.surface_set_color(color)
	_rays.surface_set_uv2(Vector2(kind,0))
	for coord: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
		_rays.surface_set_uv(coord)
		_rays.surface_add_vertex(p+u*(2*coord.x-1)+v*(2*coord.y-1))
