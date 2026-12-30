# A single mesh for the entire card. Build away from the scene tree, using
# the final layout in points. Each pair of neighbours shares one torn edge.
extends RefCounted

const RADIUS := 23.0
const LIMIT := 64
var mesh := ArrayMesh.new()
var pieces := PackedVector4Array()
var _rng := RandomNumberGenerator.new()
var _v := PackedVector2Array()
var _uv := PackedVector2Array()
var _data := PackedColorArray()
var _nodes := PackedVector2Array()
var _links: Array[Dictionary] = []
var _dist := PackedFloat32Array()
var _size: Vector2
var _origin: Vector2
var _sites := PackedVector2Array()
var _number := 0


func build(number: int, size: Vector2, panel: float, row: float, origin: Vector2) -> void:
	_rng.seed = number
	_size = size
	_origin = origin
	# Three equidistant sites put a real junction exactly at the blow.
	var spin := _rng.randf() * TAU
	var radius := minf(38.0, minf(origin.x, size.x-origin.x) * 0.8)
	for i in 3:
		_sites.append(origin + Vector2.from_angle(spin + i*TAU/3.0) * radius)
	# Avoid rows of regular panes. Leave larger, quiet facets around the
	# crown, then break into finer pieces where the text is printed.
	_row(42.0,5,26.0,radius+19.0)
	for i in 180:
		if _sites.size()>=19: break
		var candidate := Vector2(_rng.randf_range(14,size.x-14),_rng.randf_range(79,panel-12))
		var apart := true
		for p in _sites:
			if p.distance_to(candidate)<74.0:
				apart = false
				break
		if apart: _sites.append(candidate)
	var rows := clampi(roundi((row-panel)/54.0), 2, 4)
	for j in rows:
		_row(panel+(j+0.46)*(row-panel)/rows, 5 if j%2 == 0 else 4, 12.0, radius+8.0)
	_row((row+size.y)*0.5, 4, 8.0, radius+8.0)
	var outer := PackedVector2Array()
	for i in 4:
		var quadrant := Vector2.from_angle(PI*(0.25+0.5*i)).sign()
		var base := size*0.5+quadrant*(size*0.5-Vector2.ONE*RADIUS)
		for j in 9:
			outer.append(base+RADIUS*Vector2.from_angle(PI*0.5*(i+j/8.0)))
	var cells: Array[PackedInt32Array] = []
	var edges := {}
	var owners := {}
	for site in _sites:
		var cell := outer
		for other in _sites:
			if site != other:
				cell = _clip(cell,(site+other)*0.5,other-site)
		var loop := PackedInt32Array()
		for p in cell:
			var id := _node(p)
			if not loop.size() or loop[-1] != id: loop.append(id)
		cells.append(loop)
		for i in loop.size():
			var a := loop[i-1]
			var b := loop[i]
			if a == b: continue
			var key := Vector2i(mini(a,b),maxi(a,b))
			if not edges.has(key):
				edges[key] = _tear(key.x,key.y)
				owners[key] = site
			else:
				edges[key] = _limit_bend(edges[key],site,owners[key])
	_route()
	pieces.resize(LIMIT)
	var order := range(cells.size())
	for i in range(1,order.size()):
		var j := _rng.randi_range(0,i)
		var swap: int = order[i]
		order[i] = order[j]
		order[j] = swap
	# Draw the last arrivals last so they land on top of seated pieces.
	for rank in order.size():
		_number = order[rank]
		var loop := cells[_number]
		var lowest := 0.0
		for id in loop: lowest = maxf(lowest,_nodes[id].y)
		var pivot := _sites[_number]
		var turned := lowest >= row-4.0 or (pivot.y > panel and _number%2 == 0)
		var seed := _rng.randf_range(0.05,0.98)
		pieces[_number] = Vector4(pivot.x,pivot.y,float(rank)/(order.size()-1),-seed if turned else seed)
		for i in loop.size():
			var a := loop[i-1]
			var b := loop[i]
			if a == b: continue
			var pts: PackedVector2Array = edges[Vector2i(mini(a,b),maxi(a,b))]
			if b < a:
				pts = pts.duplicate()
				pts.reverse()
			var border := not _links[a].has(b)
			var cost := float(_links[a].get(b,0.0))
			var prev := _dist[a]
			for j in range(1,pts.size()):
				var k := float(j)/(pts.size()-1)
				var arrival := minf(_dist[a]+cost*k,_dist[b]+cost*(1.0-k))
				_triangle(pts[j-1],pts[j],prev,arrival,border)
				prev = arrival
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _data
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)


func _row(y: float, count: int, wobble: float, gap: float) -> void:
	for i in count:
		var p := Vector2((i+_rng.randf_range(0.19,0.81))*_size.x/count, y+_rng.randf_range(-wobble,wobble))
		if p.distance_to(_origin) > gap: _sites.append(p)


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


# A short or acute wedge cannot take the same bend as a wide one.
# Keep the edge visible from both pivots so the triangle fans never fold.
func _limit_bend(pts: PackedVector2Array, a: Vector2, b: Vector2) -> PackedVector2Array:
	var original := pts[0].direction_to(pts[-1])
	var limit := 1.0
	for i in range(1,pts.size()):
		var step := pts[i]-pts[i-1]
		for pivot: Vector2 in [a,b]:
			var height := original.cross(pivot-pts[0])
			var wanted := height*original.dot(step)
			var actual := step.cross(pivot-pts[i-1])
			if absf(wanted)>0.0001 and actual/wanted<0.44:
				limit = minf(limit,0.56/(1.0-actual/wanted))
	if limit<1.0:
		for i in range(1,pts.size()-1):
			var straight := pts[0].lerp(pts[-1],float(i)/(pts.size()-1))
			pts[i] = straight.lerp(pts[i],limit)
	return pts


func _node(p: Vector2) -> int:
	for i in _nodes.size():
		if _nodes[i].distance_squared_to(p)<0.0025: return i
	_nodes.append(p)
	_links.append({})
	return _nodes.size()-1


func _tear(a: int, b: int) -> PackedVector2Array:
	var p := _nodes[a]
	var q := _nodes[b]
	var edge := ((p+q-_size)*0.5).abs()-_size*0.5+Vector2.ONE*RADIUS
	if edge.max(Vector2.ZERO).length()>RADIUS-0.18: return PackedVector2Array([p,q])
	var span := p.distance_to(q)
	var cost := span*_rng.randf_range(0.84,1.18)
	_links[a][b] = cost
	_links[b][a] = cost
	var n := (q-p).orthogonal()/span
	var steps := clampi(ceili(span/5.6),2,28)
	var phase := _rng.randf()*TAU
	var pts := PackedVector2Array([p])
	for i in range(1,steps):
		var k := float(i)/steps
		var bend := sin(k*8.6+phase)+_rng.randf_range(-0.88,0.88)
		pts.append(p.lerp(q,k)+n*minf(2.7,span*0.04)*sin(PI*k)*bend)
	pts.append(q)
	return pts


# Shortest paths over the joints. Two advancing fronts can meet halfway
# along an edge. Neither the crack nor the pour has to jump across a tile.
func _route() -> void:
	var start := 0
	_dist.resize(_nodes.size())
	_dist.fill(10000.0)
	for i in _nodes.size():
		if _nodes[i].distance_to(_origin)<_nodes[start].distance_to(_origin): start = i
	_dist[start] = 0.0
	var pending := [start]
	while not pending.is_empty():
		var a: int = pending.pop_back()
		for b: int in _links[a]:
			var d := _dist[a]+float(_links[a][b])
			if d < _dist[b]:
				_dist[b] = d
				pending.append(b)


func _vert(p: Vector2, height: float, route: float, angle: float, kind: float, depth: float) -> void:
	_v.append(p)
	_uv.append(Vector2(height,route))
	_data.append(Color(_number/255.0,angle,kind,depth))


func _triangle(a: Vector2, b: Vector2, da: float, db: float, border: bool) -> void:
	var pivot := _sites[_number]
	var normal := (b-a).orthogonal().normalized()
	var angle := normal.angle()/TAU+0.5
	var height := absf((pivot-a).dot(normal))
	var edge := 90.0 if border else 0.0
	var mid := (da+db)*0.5
	_vert(pivot,maxf(edge,height),mid,angle,0,1)
	_vert(a,edge,da,angle,0,1)
	_vert(b,edge,db,angle,0,1)
	_vert(a,0,da,angle,1,1)
	_vert(b,0,db,angle,1,1)
	_vert(a,0,da,angle,1,0)
	_vert(a,0,da,angle,1,0)
	_vert(b,0,db,angle,1,1)
	_vert(b,0,db,angle,1,0)
