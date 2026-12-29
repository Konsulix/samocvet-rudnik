# Curved, cambered vanes. Each strip carries its own local coordinates,
# colour family and rank, so the wrist can lead the tips through a stroke.
extends RefCounted

var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _rank := PackedVector2Array()
var _i := PackedInt32Array()


func build() -> ArrayMesh:
	for side in [-1,1]:
		_train(side)
		_wing(side)
	_mantle()
	_profile()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _rank
	arrays[Mesh.ARRAY_INDEX] = _i
	var bird := ArrayMesh.new()
	bird.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return bird


func _feather(a: Vector2, b: Vector2, c: Vector2, d: Vector2, width: float, row: int, rank: float, side := 1) -> void:
	var count := 19 if a.distance_to(d)>52.0 else 11
	for step in count+1:
		var t := float(step)/count
		var p := a.bezier_interpolate(b,c,d,t)
		var tangent := a.bezier_derivative(b,c,d,t).normalized()
		var broad := maxf(0.01,sin(PI*t))
		var envelope := pow(broad,0.52)*(1.27-0.62*t)
		if row >= 5: envelope = pow(broad,0.62)
		for j in 5:
			var u := 0.5*float(j)-1.0
			var q: Vector2 = p + tangent.orthogonal()*u*width*envelope
			var ridge := width*0.36*envelope*(1.0-absf(u))
			_v.append(Vector3(q.x*side,211.0-q.y,ridge+rank*0.09))
			_uv.append(Vector2(u,t))
			_rank.append(Vector2(float(row),rank))
			if step > 0 and j > 0:
				var k := _v.size()-1
				_i.append_array([k-6,k-5,k,k-6,k,k-1])


func _train(side: int) -> void:
	for i in 6:
		var f := float(i)/5.0
		_feather(Vector2(0,148),Vector2(111-67*f,160+30*f),Vector2(132-178*f,306-36*f),
			Vector2(56-49*f,320+48*f),13.8-5.3*f,0,f,side)


func _wing(side: int) -> void:
	# Hand, secondaries, then two layers of overlapping coverts.
	for i in 13:
		var f := float(i)/12.0
		var end := Vector2(151.0+22.0*sin(f*PI)-52.0*f*f,60.0+199.0*f-28.0*f*f)
		_feather(Vector2(28-13*f,142+15*f),Vector2(46,45+161*f),
			Vector2(122-16*f,123+118*f),end,11.0+1.6*f,1,f,side)
	for i in 11:
		var f := float(i)/10.0
		_feather(Vector2(17,145+13*f),Vector2(42,59+92*f),Vector2(76,110+85*f),
			Vector2(127-39*f,87+127*f),11.2,2,f,side)
	for i in 9:
		var f := float(i)/8.0
		_feather(Vector2(8,137+24*f),Vector2(34,90+52*f),Vector2(55,93+95*f),
			Vector2(92-35*f,95+101*f),9.2,3,f,side)
	for i in 6:
		var f := float(i)/5.0
		_feather(Vector2(4,136+25*f),Vector2(31,119+19*f),Vector2(32,106+70*f),
			Vector2(62-24*f,105+89*f),6.2,4,f,side)


func _mantle() -> void:
	_feather(Vector2(18,90),Vector2(-19,104),Vector2(-15,177),Vector2(0,207),22.0,5,0.3)
	for side in [-1,1]:
		for i in 8:
			var f := float(i)/7.0
			_feather(Vector2(3,104+38*f),Vector2(6,119+36*f),Vector2(27,119+49*f),
				Vector2(26-17*f,145+47*f),7.8,4,f,side)


func _profile() -> void:
	# Crest, neck, hooked beak, brow, eye and catchlight.
	for i in 6:
		var f := float(i)/5.0
		_feather(Vector2(15,91),Vector2(-9,92+8*f),Vector2(-23,78+37*f),
			Vector2(-45+21*f,60+71*f),4.3+1.6*f,3,f)
	_feather(Vector2(-6,143),Vector2(-6,97),Vector2(1,84),Vector2(24,87),13.6,5,0.5)
	_feather(Vector2(-8,97),Vector2(0,84),Vector2(21,83),Vector2(32,94),9.2,6,0.4)
	_feather(Vector2(18,89),Vector2(29,91),Vector2(40,90),Vector2(38,102),3.7,7,0.8)
	_feather(Vector2(13,93),Vector2(21,99),Vector2(30,99),Vector2(34,95),2.1,6,0.83)
	_feather(Vector2(-2,84),Vector2(12,86),Vector2(12,91),Vector2(21,92),3.4,8,0.67)
	_feather(Vector2(9,88),Vector2(14,86),Vector2(17,89),Vector2(20,90),1.27,9,0.74)
