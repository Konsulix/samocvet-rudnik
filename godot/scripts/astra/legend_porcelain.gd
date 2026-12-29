# A Voronoi fracture of a rounded tile. One static mesh for every piece,
# including its real side walls. Coordinates are in the undecorated plate
# before the card is laid out. No snapshot or texture readback.
extends RefCounted

const SIZE := Vector2(350.0,586.0)
const RADIUS := 19.5
var _v := PackedVector2Array()
var _pivots := PackedVector2Array()
var _surface := PackedColorArray()
var _center := Vector2.ZERO


func build(number: int) -> ArrayMesh:
	var outer := PackedVector2Array()
	for i in 4:
		var quadrant := Vector2.from_angle(PI*(0.25+0.5*i)).sign()
		var base := SIZE*0.5+quadrant*(SIZE*0.5-Vector2.ONE*RADIUS)
		for j in 9:
			outer.append(base+RADIUS*Vector2.from_angle(PI*0.5*(i+j/8.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var sites := PackedVector2Array()
	for j in 7:
		var cols := 3+(j%2)
		for i in cols:
			var spot := Vector2((i+rng.randf_range(0.13,0.87))/cols,(j+rng.randf_range(0.14,0.86))/7.0)
			sites.append(spot*SIZE)
	for seed_point in sites:
		var cell := outer
		for other in sites:
			if seed_point == other: continue
			cell = _clip(cell,(seed_point+other)*0.5,(other-seed_point).normalized())
		_center = seed_point
		for i in cell.size():
			_edge(cell[i-1],cell[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_TEX_UV] = _pivots
	arrays[Mesh.ARRAY_COLOR] = _surface
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh


func _clip(poly: PackedVector2Array, boundary: Vector2, axis: Vector2) -> PackedVector2Array:
	var kept := PackedVector2Array()
	for i in poly.size():
		var a := poly[i-1]
		var b := poly[i]
		var da := (a-boundary).dot(axis)
		var db := (b-boundary).dot(axis)
		if (da <= 0.0) != (db <= 0.0):
			kept.append(a.lerp(b,da/(da-db)))
		if db<=0.0: kept.append(b)
	return kept


# Both neighbours evaluate each kink in the same canonical direction.
func _edge(a: Vector2, b: Vector2) -> void:
	var span := a.distance_to(b)
	if span < 0.01: return
	var backwards := a.x-b.x > 0.01 or (absf(a.x-b.x)<=0.01 and a.y>b.y)
	var origin := b if backwards else a
	var end := a if backwards else b
	var axis := (end-origin).orthogonal().normalized()
	var mid := (origin+end)*0.5
	var border := _on_edge(mid)
	var jag := 1 if border else clampi(ceili(span/9.3),2,17)
	var previous := origin
	for j in range(1,jag+1):
		var k := float(j)/jag
		var point := origin.lerp(end,k)
		if j < jag:
			var noise := sin(mid.x*0.105+mid.y*0.056+j*2.7)+sin(mid.y*0.263+j*0.91)
			point += axis*minf(2.4,span*0.036)*sin(k*PI)*noise
		if backwards: _triangle(point,previous,border)
		else: _triangle(previous,point,border)
		previous = point


func _on_edge(point: Vector2) -> bool:
	var edge := (point-SIZE*0.5).abs()-SIZE*0.5+Vector2.ONE*RADIUS
	return edge.max(Vector2.ZERO).length()>RADIUS-0.18


func _vert(p: Vector2, data: Color) -> void:
	_v.append(p)
	_pivots.append(_center/SIZE)
	_surface.append(data)


func _triangle(a: Vector2, b: Vector2, border: bool) -> void:
	var normal := (b-a).orthogonal().normalized()
	var height := absf((_center-a).dot(normal))
	# Green is the perpendicular distance to the joint at this vertex.
	var open := 0.44 if border else 0.0
	_vert(_center,Color(0.0,maxf(open,height/164.0),0.0,1.0))
	_vert(a,Color(0.0,open,0.0,1.0))
	_vert(b,Color(0.0,open,0.0,1.0))
	var wall := Color(1.0,0.0,normal.angle()/TAU+0.5,1.0)
	var base := Color(1.0,0.0,wall.b,0.1)
	_vert(a,wall)
	_vert(b,wall)
	_vert(a,base)
	_vert(a,base)
	_vert(b,wall)
	_vert(b,base)
