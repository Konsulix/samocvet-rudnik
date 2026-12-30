# The visitor belongs to the camera, well beyond the specimen's farthest
# vertex. Its coat and its mouth share a depth buffer with the real bone.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const EYES := Vector3(0.0,0.319,0.687)
const NOSE := Vector3(0.0,0.053,1.77)
const DISTANCE := 19.0
const BREATH_DEPTH := 13.28
const STONE := "res://assets/textures/rock_face_03/rock_face_03_"

var backdrop := ShaderMaterial.new()
var _hide := ShaderMaterial.new()
var _steam := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
var _head: MeshInstance3D
var _air: MeshInstance3D
var _floor: MeshInstance3D
var _veil: ColorRect
var _scale := Vector3.ONE
var _placed := Vector3.INF
var _rest := Vector3.ZERO
var _origin := Vector2.ZERO
var _age := -1.0
var _wind := 0.0


func build() -> void:
	backdrop.shader = preload("res://shaders/astra_cave_stone.gdshader")
	_hide.shader = preload("res://shaders/astra_cave_bear.gdshader")
	_steam.shader = preload("res://shaders/astra_cave_breath.gdshader")
	_steam.render_priority = -46
	_shade.shader = preload("res://shaders/astra_cave_falloff.gdshader")


func _body(cam: Camera3D, skin: ShaderMaterial, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.visible = false
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.layers = SpecStudio.BACKDROP
	part.mesh = mesh
	part.material_override = skin
	cam.add_child(part)
	return part


func prepare(stage: Stage, step: int) -> void:
	var cam := stage.cam
	match step:
		1:
			_scale = stage.stone.scale
			_rest = stage.stone.position
			backdrop.set_shader_parameter("rock",Keep.res(STONE+"diff_1k.jpg"))
			backdrop.set_shader_parameter("relief",Keep.res(STONE+"nor_gl_1k.jpg"))
			var wall := QuadMesh.new()
			wall.size = Vector2(59.,59.)
			_floor = _body(cam,backdrop,wall)
			# Behind the distant shoulders, in front of SpecStudio's haze.
			_floor.position.z = -39.0
			_floor.visible = true
		2:
			_head = _body(cam,_hide,Keep.res("res://assets/astra/den/spelaeus.res"))
			_head.name = "Ursus"
			var puff := QuadMesh.new()
			puff.size = Vector2(1.0,0.731)
			_air = _body(cam,_steam,puff)
		3:
			_veil = ColorRect.new()
			_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
			_veil.material = _shade
			stage.view.add_child(_veil)
			stage.view.move_child(_veil,2)


func _span(cam: Camera3D, vp: Vector2, d: float) -> float:
	return cam.project_position(Vector2(vp.x,0),d).distance_to(cam.project_position(Vector2.ZERO,d))


# Let the find settle in front of the visitor, without hijacking rotation,
# pinch or drag. Read the bob written by SpecView before applying the offset.
func _seat(stage: Stage, vp: Vector2, amount: float, side: float, lunge: float) -> void:
	var stone := stage.stone
	for axis in 3:
		if stone.position[axis]!=_placed[axis]:
			_rest[axis] = stone.position[axis]
	if amount>0.0:
		var cam := stage.cam
		var distance := -cam.to_local(stone.global_position).z
		var span := _span(cam,vp,distance)
		stone.scale = _scale*(1.0-0.219*amount-0.042*lunge)
		var dy := minf(0.224*stage.view.size.y/stage.view.size.x,0.212)
		stone.position = _rest + span*amount*Vector3((0.116+0.036*lunge)*side,-dy,0.0)
		_placed = stone.position
	elif _placed!=Vector3.INF:
		stone.scale = _scale
		stone.position = _rest
		_placed = Vector3.INF


func advance(stage: Stage, visit: Visit, lamps: Vector2, turn: float) -> void:
	var cam := stage.cam
	var vp := cam.get_viewport().get_visible_rect().size
	var time := stage.seconds
	var dark := visit.hush
	var side := visit.side
	_seat(stage,vp,visit.lean,side,visit.rush)
	backdrop.set_shader_parameter("lamp",Vector3(lamps.x,lamps.y,dark))
	_shade.set_shader_parameter("shade",visit.lean)
	_shade.set_shader_parameter("foot",1.24-lamps.x)
	_head.visible = visit.eyes>0.001 or visit.face>0.001
	if _head.visible:
		_pose(cam,vp,visit,time,turn)
	_exhale(stage,visit,vp)


func _pose(cam: Camera3D, vp: Vector2, visit: Visit, time: float, turn: float) -> void:
	var a := visit.approach
	var side := visit.side
	var aim := a.aim
	var angles := a.angles
	var apparent := .304
	if a.weight<1.:
		# The original rear, roar, swipe and retreat take over in full
		# at the first note of the roar, including a player-called attack.
		var heave := sin(time*2.7)*0.011
		var tension := visit.rush
		var move := 0.032*visit.sniff+0.17*visit.rear+0.11*tension
		var nod := 0.091 + 0.042*sin(visit.at*1.73)-move+heave
		var yaw := turn+0.023*sin(time*1.76)
		var bank := side*(heave*1.7+0.037+0.041*visit.rear-0.127*visit.rumple)
		angles = Vector3(nod,yaw,bank).lerp(angles,a.weight)
		var extent := 0.262+0.042*minf(1.0,visit.face)+0.029*tension+0.036*visit.rumple
		apparent = lerpf(extent,apparent,a.weight)
		var attack := Vector2(0.5-side*(0.097+0.024*cos(visit.at*1.31)+0.028*tension),
				0.322+heave-0.036*visit.rear+0.017*visit.rumple-0.008*tension+0.014*visit.sniff)
		aim = attack.lerp(aim,a.weight)
	var range_z := DISTANCE+a.distance*a.weight
	_head.rotation = angles
	_head.scale = Vector3.ONE*(_span(cam,vp,DISTANCE)*apparent)
	_head.global_position = cam.project_position(aim*vp,range_z)-_head.global_basis*EYES
	# Both corneas aim at the same point on the player's side of the
	# screen. Work in bind coordinates, even as the head turns under it.
	var target := cam.to_global(Vector3(a.focus.x,a.focus.y,0.)*range_z)
	var light := Vector4(.934+.126*sin(time*9.67),.72+.088*sin(time*5.53),visit.blink,angles.y)
	var scent := lerpf(visit.sniff,a.sniff,a.weight)
	var fire := lerpf(visit.face,maxf(visit.face,.93),a.weight)
	_hide.set_shader_parameter("animal",Vector4(fire,visit.jaw,visit.curl,visit.eyes))
	_hide.set_shader_parameter("lamps",light)
	_hide.set_shader_parameter("live",Vector3(time,scent,visit.rush))
	_hide.set_shader_parameter("focus",_head.to_local(target))
	_hide.set_shader_parameter("neck",a.neck)
	_hide.set_shader_parameter("ears",a.ears)
	_hide.set_shader_parameter("approach",Vector3(a.weight,a.exposure,a.squint))


func _exhale(stage: Stage, visit: Visit, vp: Vector2) -> void:
	var t := visit.breath
	_air.visible = t>=0.0 and t<1.73
	if not _air.visible:
		return
	var cam := stage.cam
	if _age<0.0 or t<_age:
		_wind = visit.side
		_origin = cam.unproject_position(_head.to_global(NOSE))/vp if _head.visible else Vector2(0.50-0.061*_wind,0.396)
	_age = t
	var drift := Vector2(_wind*t*0.072,0.021+t*(0.139-0.124*t))
	var extent := _span(cam,vp,BREATH_DEPTH)*(.163+.36*t)
	_air.scale = Vector3.ONE*extent
	_air.global_position = cam.project_position((_origin+drift)*vp,BREATH_DEPTH)
	_steam.set_shader_parameter("wind",_wind)
	_steam.set_shader_parameter("age",t)
	_steam.set_shader_parameter("gain",0.456+0.186*visit.rush)


func restore(stone: Node3D) -> void:
	if is_instance_valid(stone) and _placed!=Vector3.INF:
		for axis in 3:
			if stone.position[axis]==_placed[axis]:
				stone.position[axis] = _rest[axis]
		stone.scale = _scale
	for item in [_head,_air,_floor,_veil]:
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			item.queue_free()
