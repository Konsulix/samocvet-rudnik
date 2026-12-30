# These are quads for overlapping, individually curled contour feathers.
# Their corners carry the root, angle, width, length and a permanent seed.
# Clipping the panel belongs to Reveal.lining, not to the flame.
extends RefCounted

var _xy := PackedVector2Array()
var _uv := PackedVector2Array()
var _ids := PackedColorArray()
var _faces := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var panel: ArrayMesh
var brass: ArrayMesh


func _feather(root: Vector2, angle: float, length_pt: float, half: float, region: int) -> void:
	var j := _xy.size()
	var ink := Color(_rng.randf(),wrapf(angle/TAU+.5,0.,1.),length_pt/52.,half/13.)
	for uv in [Vector2(-1.43,-.04),Vector2(1.43,-.04),Vector2(1.43,1.18),Vector2(-1.43,1.18)]:
		_xy.append(root+uv)
		_uv.append(uv+Vector2(0.,region*3.))
		_ids.append(ink)
	_faces.append_array([j,j+1,j+2,j,j+2,j+3])


func _batch() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _xy
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_COLOR] = _ids
	a[Mesh.ARRAY_INDEX] = _faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_xy = PackedVector2Array()
	_uv = PackedVector2Array()
	_ids = PackedColorArray()
	_faces = PackedInt32Array()
	return mesh


func _lining() -> void:
	# Laid from the tail back towards the chest. Long outer feathers fan
	# around a tighter chevron under the words, cross the one below
	# and cast their own small shadow into the seams.
	for j in range(25,-3,-1):
		for i in range(-2,29):
			var x := 13.1*i+6.6*(j%2)+_rng.randf_range(-2.3,2.3)
			var side := (x-175.)/175.
			var y := 12.6*j+4.4*cos(.039*x)+14.*side*side+_rng.randf_range(-2.4,2.4)
			var fall := .54*side+.124*sin(y*.031+x*.049)+_rng.randf_range(-.15,.15)
			var s := _rng.randf_range(.85,1.15)
			var length_pt := (32.+5.6*absf(side))*s
			var half := _rng.randf_range(8.7,10.7)*s
			_feather(Vector2(x,y),PI*.5-fall,length_pt,half,0)


func _edge(a: Vector2,b: Vector2,inside: Vector2,region: int) -> void:
	var span := a.distance_to(b)
	var along := a.direction_to(b)
	var count := roundi(span/9.3)
	for j in range(count,-1,-1):
		var f := j/float(count)
		var root := a.lerp(b,f)+inside*_rng.randf_range(-.4,1.45)
		var length_pt := minf(1.,.51+span*(1.-f)*.017)*_rng.randf_range(20.,27.)
		var slant := _rng.randf_range(.061,.24)
		var tilt := (along+inside*slant).angle()
		_feather(root,tilt,length_pt,_rng.randf_range(3.65,5.75),region)
		if _rng.randf()<.44:
			_feather(root+inside*2.7,(along+inside*.43).angle(),
				length_pt*.63,_rng.randf_range(2.1,3.8),region)


func _frame() -> void:
	for hand: int in [-1,1]:
		var x := 175.+hand*172.
		var inward := Vector2(-hand,0.)
		_edge(Vector2(175,3),Vector2(x-18*hand,3),Vector2.DOWN,1)
		_edge(Vector2(x,20),Vector2(x,578),inward,1)
		_edge(Vector2(175,597),Vector2(x-19*hand,597),Vector2.UP,1)
		_edge(Vector2(175,-3.3),Vector2(x-22*hand,-3.3),Vector2.UP,2)
		for y: float in [0.,600.]:
			var down := Vector2.DOWN if y==0. else Vector2.UP
			var centre := Vector2(x,y)+inward*19.+down*22.
			for i in range(8,-1,-1):
				var u := i/8.
				var a := u*PI*.5
				var normal := -inward*sin(a)-down*cos(a)
				var axis := -inward*cos(a)+down*sin(a)
				var root := centre+normal*19.
				_feather(root,(axis-normal*(.64+.23*u)).angle(),_rng.randf_range(16.,23.),4.6,1)
		for i in range(5,-1,-1):
			var f := i/5.
			var root := Vector2(x,18.)+inward*(6.+23.*f)
			var dir := (inward*(.48-f)-Vector2.UP).angle()
			_feather(root,dir,_rng.randf_range(13.,20.),5.3,2)


func build(number: int) -> void:
	_rng.seed = number^0x742f
	_lining()
	panel = _batch()
	_frame()
	brass = _batch()
