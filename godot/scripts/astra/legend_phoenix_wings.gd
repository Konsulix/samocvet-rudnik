# A second, transparent 3D stage lets the hand and primary tips pass
# beyond the clipped studio. Both arms share one indexed mesh, never
# the skull's picture. Their shoulders track the actual projected scan.
extends RefCounted

const Stage := preload("res://scripts/astra/legend_stage.gd")
const Skull := preload("res://scripts/astra/legend_phoenix_skull.gd")
const DEPTH := 834.
var _flight: ArrayMesh
var _cinders: ArrayMesh
var _ash: Array[ShaderMaterial] = []
var _arms: Array[MeshInstance3D] = []
var _silk: Array[ShaderMaterial] = []
var _bloom := ShaderMaterial.new()
var _vp: SubViewport
var _canvas: Node2D
var _camera: Camera3D
var _centre := Vector2.ZERO
var _size := Vector2.ZERO


func read() -> void:
	_flight = Keep.res(Skull.FOLDER+"flight.res")
	_cinders = Keep.res(Skull.FOLDER+"cascade.res")


func build(field: Texture3D) -> void:
	_bloom.shader = preload("res://shaders/astra_pyre_corona.gdshader")
	_bloom.set_shader_parameter("coals",field)
	for hand: float in [-1.,1.]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/astra_pyre_flight.gdshader")
		m.set_shader_parameter("hand",hand)
		m.set_shader_parameter("coals",field)
		_silk.append(m)
		var sparks := ShaderMaterial.new()
		sparks.shader = preload("res://shaders/astra_pyre_cascade.gdshader")
		sparks.set_shader_parameter("hand",hand)
		_ash.append(sparks)


func studio(stage: Stage) -> void:
	_vp = SubViewport.new()
	_vp.name = "Wingbeat"
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	var density := clampf(stage.get_viewport().get_final_transform().get_scale().x,1.35,2.25)
	# Allow the raised primaries to cross the top of the case, even
	# on a magnified spoonbill. Size once, in logical screen points.
	_size = (stage.get_viewport_rect().size+Vector2(56.,48.)).clamp(Vector2(446.,892.),Vector2(560.,1064.))
	_bloom.set_shader_parameter("size",_size)
	_vp.size = Vector2i(_size*density)
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage.add_child(_vp)
	_camera = Camera3D.new()
	_camera.fov = rad_to_deg(2.*atan(_size.y/(2.*DEPTH)))
	_camera.near = 20.
	_camera.far = 1620.
	_camera.position.z = DEPTH
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.
	env.glow_enabled = true
	env.glow_hdr_threshold = .75
	env.glow_intensity = .83
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	_camera.environment = env
	_vp.add_child(_camera)
	_camera.current = true


func rig(stage: Stage) -> void:
	for i in 2:
		var arm := MeshInstance3D.new()
		arm.mesh = _flight
		arm.material_override = _silk[i]
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arm.custom_aabb = AABB(-Vector3.ONE*410.,Vector3.ONE*820.)
		_vp.add_child(arm)
		_arms.append(arm)
		var plume := MeshInstance3D.new()
		plume.mesh = _cinders
		plume.material_override = _ash[i]
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.custom_aabb = arm.custom_aabb
		arm.add_child(plume)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_canvas = Node2D.new()
	_canvas.name = "Flight"
	_canvas.visible = false
	_canvas.material = _bloom
	_canvas.draw.connect(_draw)
	stage.card.add_child(_canvas)
	stage.card.move_child(_canvas,2)


func _draw() -> void:
	_canvas.draw_texture_rect(_vp.get_texture(),Rect2(_centre-_size*.5,_size),false)


func advance(stage: Stage, skull: Skull, t: float, rhythm: Vector4, heat: Vector4) -> void:
	var present := t>=0. and t<3.25 and stage.is_visible_in_tree()
	_canvas.visible = present
	if not present:
		return
	var mid := stage.to_local(stage.get_viewport_rect().get_center())
	if _centre!=mid:
		_centre = mid
		_bloom.set_shader_parameter("y0",mid.y-.5*_size.y)
		_canvas.queue_redraw()
	var anchor := skull.neck.lerp(skull.centre,.56)
	var s := clampf(.73+.311*skull.scale_pt/183.,.854,1.67)
	var sway := skull.heading
	var bank := clampf((anchor.x-mid.x)/stage.width,-.28,.28)
	var pitch := clampf(-sway.y*.42,-.33,.33)
	var yaw := .36*sway.x
	var roll := .14*sway.y*sway.x
	_bloom.set_shader_parameter("stroke",t)
	_bloom.set_shader_parameter("rim",stage.rim)
	for i in 2:
		var side := 2.*i-1.
		var size := Vector3((1.-1.21*bank*side)*s,s,s)
		var b := Basis(Vector3.BACK,roll)*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
		_arms[i].basis = b.scaled(size)
		_arms[i].position = Vector3(anchor.x-mid.x,mid.y-anchor.y-8.,0.)
		for m in [_silk[i],_ash[i]]:
			m.set_shader_parameter("roll",-.08*side*sway.x)
			m.set_shader_parameter("stroke",t)
		_silk[i].set_shader_parameter("rhythm",rhythm)
		_silk[i].set_shader_parameter("heat",heat)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func hide() -> void:
	if is_instance_valid(_canvas):
		_canvas.visible = false


func restore() -> void:
	if is_instance_valid(_canvas):
		_canvas.queue_free()
