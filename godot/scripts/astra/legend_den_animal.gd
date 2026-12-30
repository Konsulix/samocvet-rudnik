# The visitor belongs to the camera, well beyond the specimen's farthest
# vertex. Its coat and its mouth share a depth buffer with the real bone.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Visit := preload("res://scripts/astra/legend_den_visit.gd")
const EYES := Vector3(0.0,0.319,0.674)
const NOSE := Vector3(0.0,0.053,1.77)
const DISTANCE := 19.0
const STONE := "res://assets/textures/rock_face_03/rock_face_03_"

var _den := ShaderMaterial.new()
var _hide := ShaderMaterial.new()
var _steam := ShaderMaterial.new()
var _shade := ShaderMaterial.new()
var _head: MeshInstance3D
var _air: MeshInstance3D
var _floor: MeshInstance3D
var _light: OmniLight3D
var _veil: ColorRect
var _scale := Vector3.ONE
var _placed := Vector3.INF
var _rest := Vector3.ZERO
var _origin := Vector2.ZERO
var _age := -1.0
var _depth := 0.0
var _wind := 0.0


func build() -> void:
	_den.shader = preload("res://shaders/astra_cave_stone.gdshader")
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
			_den.set_shader_parameter("rock",Keep.res(STONE+"diff_1k.jpg"))
			_den.set_shader_parameter("relief",Keep.res(STONE+"nor_gl_1k.jpg"))
			var wall := QuadMesh.new()
			wall.size = Vector2(59.,59.)
			_floor = _body(cam,_den,wall)
			_floor.position.z = -35.0
			_floor.visible = true
			_light = OmniLight3D.new()
			_light.light_color = Color(1.0,0.573,0.293)
			_light.omni_range = 5.18
			_light.light_energy = 0.0
			_light.shadow_enabled = false
			_light.position = Vector3(-1.6,-1.23,-4.88)
			cam.add_child(_light)
		2:
			_head = _body(cam,_hide,Keep.res("res://assets/astra/den/spelaeus.res"))
			_head.name = "Ursus"
			var puff := QuadMesh.new()
			puff.size = Vector2(1.0,0.66)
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


func advance(stage: Stage, visit: Visit, lamps: Vector2) -> void:
	var cam := stage.cam
	var vp := cam.get_viewport().get_visible_rect().size
	var time := stage.seconds
	var dark := visit.hush
	var side := visit.side
	_seat(stage,vp,visit.lean,side,visit.rush)
	_den.set_shader_parameter("lamp",Vector3(lamps.x,lamps.y,dark))
	_light.position.x = -1.72+0.094*sin(time*6.6)
	_light.light_energy = (0.21+1.66*lamps.x)*(1.0-0.936*dark)
	_shade.set_shader_parameter("shade",visit.lean)
	_shade.set_shader_parameter("foot",1.24-lamps.x)
	_head.visible = visit.eyes>0.001 or visit.face>0.001
	if _head.visible:
		var heave := sin(time*2.7)*0.011
		var tension := visit.rush
		var move := 0.032*visit.sniff+0.17*visit.rear+0.11*tension
		var nod := 0.091 + 0.042*sin(visit.at*1.73)-move+heave
		var yaw := visit.turn+0.023*sin(time*1.76)
		var bank := side*(heave*1.7+0.037+0.041*visit.rear-0.127*visit.rumple)
		_head.rotation = Vector3(nod,yaw,bank)
		var apparent := 0.262+0.042*minf(1.0,visit.face)+0.029*tension+0.036*visit.rumple
		var size := _span(cam,vp,DISTANCE)*apparent
		_head.scale = Vector3.ONE*size
		var aim := Vector2(0.5-side*(0.097+0.024*cos(visit.at*1.31)+0.028*tension),
				0.322+heave-0.036*visit.rear+0.017*visit.rumple-0.008*tension+0.014*visit.sniff)
		_head.global_position = cam.project_position(aim*vp,DISTANCE)-_head.global_basis*EYES
		var light := Vector4(0.934+0.126*sin(time*9.67),0.72+0.088*sin(time*5.53),visit.blink,-yaw)
		_hide.set_shader_parameter("animal",Vector4(visit.face,visit.jaw,visit.curl,visit.eyes))
		_hide.set_shader_parameter("lamps",light)
		_hide.set_shader_parameter("live",Vector3(time,visit.sniff,visit.rush))
	_exhale(stage,visit,vp)


func _exhale(stage: Stage, visit: Visit, vp: Vector2) -> void:
	var t := visit.breath
	_air.visible = t>=0.0 and t<1.73
	if not _air.visible:
		return
	var cam := stage.cam
	if _age<0.0 or t<_age:
		_wind = visit.side
		_depth = 13.28
		_origin = cam.unproject_position(_head.to_global(NOSE))/vp if _head.visible else Vector2(0.50-0.061*_wind,0.396)
	_age = t
	var drift := Vector2(_wind*t*0.098,0.023+t*(0.081-0.082*t))
	var extent := _span(cam,vp,_depth)*(.145+.32*t)
	_air.scale = Vector3.ONE*extent
	_air.global_position = cam.project_position((_origin+drift)*vp,_depth)
	_steam.set_shader_parameter("wind",_wind)
	_steam.set_shader_parameter("age",t)
	_steam.set_shader_parameter("gain",0.51+0.42*visit.rush)


func restore(stone: Node3D) -> void:
	if is_instance_valid(stone) and _placed!=Vector3.INF:
		for axis in 3:
			if stone.position[axis]==_placed[axis]:
				stone.position[axis] = _rest[axis]
		stone.scale = _scale
	for item in [_head,_air,_light,_floor,_veil]:
		if is_instance_valid(item) and not item.is_queued_for_deletion():
			item.queue_free()
