# No mesh or texture readback. The cutters leave optical centres and
# dimensions on their materials. Use the same point for the flare in the
# glass, the first point of the flight and the tap test, even at 3x.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const FOLDER := "res://assets/astra/starry/"
const CUTS := ["","amethyst2","quartz","garnet","fluorite","smoky","calcite",
	"aquamarine","pyrite_metal","gold","malachite"]
const COLORS := [
	Vector3(.13,.41,.81), Vector3(.56,.086,1.), Vector3(.47,.82,1.),
	Vector3(1.,.049,.135), Vector3(.074,.86,.61), Vector3(.95,.388,.152),
	Vector3(.22,.91,.77), Vector3(.082,.52,1.), Vector3(.69,.47,.21),
	Vector3(1.,.54,.18), Vector3(.089,.66,.42)]
const DISTANT := [
	Vector3(.22,.4,1.), Vector3(.065,.532,1.), Vector3(.32,.33,.98),
	Vector3(.81,.133,.336), Vector3(.44,.214,1.), Vector3(.361,.352,1.),
	Vector3(.175,.433,1.), Vector3(.11,.91,.81), Vector3(.11,.41,.81),
	Vector3(.087,.38,.77), Vector3(.14,.41,.89)]
var hue: Vector3
var _far: Vector3
var _skin := ShaderMaterial.new()
var _rock := ShaderMaterial.new()
var _small := ShaderMaterial.new()
var _gas: Texture2D
var _way: Texture2D
var _origin: Vector2
var _bearing := Vector2.INF
var _saved: Dictionary = {}
var _focus := AABB()
var _seeds := PackedVector4Array()
var _kind := 0
var _span := 2.4
var anchor := Vector3.ZERO


func read(stage: Stage, mineral: String, seed_v: int) -> void:
	_gas = Keep.res(FOLDER+"lagoon.png")
	_way = Keep.res(FOLDER+"galactic.png")
	_kind = maxi(0,CUTS.find("pyrite_metal" if mineral=="pyrite" else mineral))
	var tone: Color = stage.stone.get_meta("glow",Color(.17,.17,.27))
	var tint := Vector3(tone.r,tone.g,tone.b)/maxf(.001,tone.v)
	tint *= tint
	hue = COLORS[_kind].lerp(tint,.13 if _kind!=0 else .81)
	_far = DISTANT[_kind]
	_origin = Vector2(posmod(seed_v*71,383)/383.,posmod(seed_v*197,877)/877.)


func build() -> void:
	for m in [_skin,_small,_rock]:
		m.shader = preload("res://shaders/astra_night_prism.gdshader")
		m.render_priority = 81
		m.set_shader_parameter("galactic",_way)
		m.set_shader_parameter("mineral",hue)
		m.set_shader_parameter("horizon",_far)
		m.set_shader_parameter("lagoon",_gas)
	_skin.set_shader_parameter("kind",_kind if _kind>0 else 11)
	_small.set_shader_parameter("kind",11)
	_small.set_shader_parameter("gain",.41)


func _cores(mat: ShaderMaterial, xf: Transform3D) -> void:
	if not mat or _kind==0 or _kind>=9:
		return
	var param: String = {1:"anchors",5:"roots",8:"solids"}.get(_kind,"cores")
	var sites = mat.get_shader_parameter(param)
	if sites==null:
		return
	var rod := _kind in [1,2,5,7]
	var turns
	var heights
	if rod:
		turns = mat.get_shader_parameter({1:"frames",5:"rotations"}.get(_kind,"spins"))
		heights = mat.get_shader_parameter({1:"shapes",2:"traits",5:"lengths",7:"habits"}[_kind])
	for i in sites.size():
		var entry: Vector4 = sites[i]
		var r := entry.w
		if r<=.001:
			continue
		var axis := Vector3.ZERO
		var p := Vector3(entry.x,entry.y,entry.z)
		if rod and turns!=null and heights!=null and i<turns.size() and i<heights.size():
			var rot: Vector4 = turns[i]
			if rot.length_squared()<.001:
				continue
			var spin := Quaternion(rot.x,rot.y,rot.z,rot.w).normalized()
			if _kind!=5:
				spin = spin.inverse()
			var height := float(heights[i]) if _kind==5 else absf(heights[i].x)
			axis = spin*Vector3.UP*(height*r)
		var radius := r*xf.basis.x.length()
		_add(xf*(p+axis*.55),radius)
		if axis.length_squared()>r*r*5.:
			_add(xf*(p+axis*.27),radius*.84)
			_add(xf*(p+axis*.76),radius*.89)


func _add(p: Vector3, r: float) -> void:
	if _focus.grow(.08).has_point(p):
		_seeds.append(Vector4(p.x,p.y,p.z,r))


func setup(stage: Stage) -> void:
	var local := stage.stone.global_transform.affine_inverse()
	var biggest := .0
	for part: MeshInstance3D in stage.stone.find_children("*","MeshInstance3D",true,false):
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or part.has_meta("gene"):
			continue
		var base := part.has_meta("base")
		if not base and not part.has_meta("crystal"):
			continue
		var xf := local*part.global_transform
		var b := xf*part.get_aabb()
		var old := part.get_active_material(0) as ShaderMaterial
		var path := old.shader.resource_path.get_file().get_basename() if old and old.shader else ""
		_saved[part] = part.material_overlay
		if base:
			part.material_overlay = _rock
		elif _kind!=0 and path!=CUTS[_kind]:
			part.material_overlay = _small
		else:
			part.material_overlay = _skin
			if b.size.length_squared()>biggest:
				_focus = b
				biggest = b.size.length_squared()
				_seeds.clear()
				_cores(old,xf)
	if not _focus.has_surface():
		_focus = stage.bounds
	_span = maxf(1.,_focus.size[_focus.size.max_axis_index()])
	if _seeds.is_empty():
		_add(_focus.get_center()+Vector3.UP*_focus.size.y*.102,_span*.37)
	anchor = Vector3(_seeds[0].x,_seeds[0].y,_seeds[0].z)


func _pixels(stage: Stage) -> float:
	var p := _focus.get_center()
	var across := stage.stone.global_basis.inverse()*stage.cam.global_basis.x
	return stage.project(p).distance_to(stage.project(p+across))


func select(stage: Stage, press := Vector2.INF) -> bool:
	var tap := press.is_finite()
	var pixel := _pixels(stage)
	var score := -INF
	var found := false
	var centre := stage.point(stage.view)
	for item in _seeds:
		var p := Vector3(item.x,item.y,item.z)
		var pt := stage.project(p)
		var radius := item.w*pixel
		if pt.x<9. or pt.x>stage.width-9. or pt.y<47. or pt.y>stage.rim-12.:
			continue
		var offset := pt.distance_to(press if tap else centre)
		var rank := radius-.059*offset
		if tap:
			var margin := 1.41*radius+13.
			if offset>margin:
				continue
			rank = radius*.22-offset
		if rank>score:
			anchor = p
			score = rank
			found = true
	if not found and not tap:
		# At high magnification the axis may leave the frame while
		# part of its prism still shows. Use the nearest visible part.
		var at := stage.project(anchor)
		var safe := at.clamp(Vector2(51.,78.),Vector2(stage.width-51.,stage.rim-33.))
		anchor += stage.stone.global_basis.inverse()*stage.cam.global_basis*Vector3(safe.x-at.x,at.y-safe.y,.0)/maxf(1.,pixel)
	return found or not tap


func advance(stage: Stage, sun: Vector4, flare: float) -> void:
	var specimen := stage.stone
	var cam := stage.cam
	var c := specimen.to_global(_focus.get_center())
	var origin := specimen.to_global(anchor)
	var v := specimen.to_local(cam.global_position)-_focus.get_center()
	var yaw := atan2(v.x,v.z)/TAU
	var pitch := asin(clampf(v.y/maxf(.001,v.length()),-1.,1.))/TAU
	var sweep := Vector2.ZERO
	if _bearing.is_finite():
		sweep = Vector2(wrapf(yaw-_bearing.x,-.5,.5),pitch-_bearing.y)
	_bearing = Vector2(yaw,pitch)
	var lamp := Vector4.ZERO
	if sun.w>.0001:
		var uv := (Vector2(sun.x,sun.y)-stage.point(stage.view,Vector2.ZERO))/stage.view.size
		var depth := -cam.to_local(c).z
		var point := cam.project_position(uv*cam.get_viewport().get_visible_rect().size,
			maxf(1.,depth-(_span*.35+.46*sun.z/maxf(1.,_pixels(stage)))))
		lamp = Vector4(point.x,point.y,point.z,sun.w)
	for m in [_skin,_small,_rock]:
		m.set_shader_parameter("centre",Vector4(c.x,c.y,c.z,_span))
		m.set_shader_parameter("lamp",lamp)
		m.set_shader_parameter("phase",stage.seconds)
		if m!=_rock:
			m.set_shader_parameter("orbit",Vector4(yaw,pitch,_origin.x,_origin.y))
			m.set_shader_parameter("sweep",sweep)
			m.set_shader_parameter("birth",Vector4(origin.x,origin.y,origin.z,flare if m==_skin else .0))


func restore() -> void:
	for part: MeshInstance3D in _saved:
		if is_instance_valid(part):
			part.material_overlay = _saved[part]
	_saved.clear()
