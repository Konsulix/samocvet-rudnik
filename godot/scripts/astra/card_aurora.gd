# One exposure of the folded curtains, seen in the sky, the lake and the facets.
extends "res://scripts/astra/legend_display.gd"

var _sky: SubViewport
var _night: ColorRect
var _panel: Node2D
var _lean := Vector2.ZERO
var _lamps: Array[DirectionalLight3D] = []
var _powers: Array[float] = []
var _tints: Array[Color] = []
var _bones: Array[MeshInstance3D] = []
var _room: Environment
var _ambient: Vector3
var _low: Color
var _high: Color
var _wind_at := -100.0


class Solar extends Materials:
	var veil := ShaderMaterial.new()
	var night := ShaderMaterial.new()
	var sky := ShaderMaterial.new()
	var bone := ShaderMaterial.new()
	var cloth := PlaneMesh.new()
	var takes: Array[String] = []

	func read() -> void:
		super.read()
		veil.shader = load("res://shaders/astra_aurora_veil.gdshader")
		night.shader = load("res://shaders/astra_aurora_night.gdshader")
		sky.shader = load("res://shaders/astra_aurora_sky.gdshader")
		bone.shader = load("res://shaders/astra_aurora_bone.gdshader")
		bone.render_priority = 76
		for path in takes:
			sounds.append(load(path))
		cloth.orientation = PlaneMesh.FACE_Z
		cloth.subdivide_width = 382
		cloth.subdivide_depth = 8

	func set_all(key: StringName, value: Variant) -> void:
		super.set_all(key, value)
		veil.set_shader_parameter(key, value)
		night.set_shader_parameter(key, value)
		sky.set_shader_parameter(key, value)
		bone.set_shader_parameter(key, value)


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	var solar := Solar.new()
	# The low wash and one breath. Local players stop with this card.
	solar.takes = [Sfx._sample_path(Sfx.SAMPLES.br_pour.f[0]), Sfx._sample_path(Sfx.SAMPLES.eye_murmur.f[0])]
	fx.layers = solar
	fx.start(ctx, "aurora", [])


func prepare(step: int) -> void:
	super.prepare(step)
	match step:
		1:
			_low = Color("64f9bf").lerp(Color("abff94"), 0.5 + 0.5*cos(17.0*tune))
			_high = Color("d38cff").lerp(Color("b188ff"), tune)
			if tune < 0.07:
				_high = Color("ff544c")
			elif tune < 0.28:
				_high = Color("f56abf")
			layers.set_all("green", _low.srgb_to_linear())
			layers.set_all("crown_tint", _high.srgb_to_linear())
			_make_sky()
		2:
			# Scanned bone has baked illumination in an unshaded material.
			# Lay in its shadows directly on the scan, including the teeth.
			if stone.has_meta("skull_genes"):
				for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
					if part.material_overlay or not part.mesh or not part.mesh.get_surface_count(): continue
					var mat := part.get_active_material(0) as ShaderMaterial
					if mat and mat.shader and mat.shader.resource_path == "res://shaders/astra/skull.gdshader":
						_bones.append(part)
						part.material_overlay = (layers as Solar).bone
			_room = cam.environment
			_ambient = Vector3(_room.ambient_light_energy, _room.background_energy_multiplier, _room.tonemap_exposure)
			for lamp in (view as SpecView).studio._lights:
				_lamps.append(lamp)
				_powers.append(lamp.light_energy)
				_tints.append(lamp.light_color)
		3:
			_panel = Node2D.new()
			info.add_child(_panel)
			info.move_child(_panel, mini(1, info.get_child_count()-1))
			_night = ColorRect.new()
			_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_night.material = (layers as Solar).night
			_panel.add_child(_night)


# A child of the studio viewport renders before both consumers. The observer
# stays put when the specimen camera zooms. No readback or duplicate sky pass.
func _make_sky() -> void:
	var solar := layers as Solar
	_sky = SubViewport.new()
	_sky.own_world_3d = true
	_sky.size = Vector2i(528, 640)
	_sky.render_target_update_mode = SubViewport.UPDATE_DISABLED
	cam.add_child(_sky)
	var eye := Camera3D.new()
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.fov = rad_to_deg(2.0*atan(0.5/2.4))
	eye.position.z = 2.4
	_sky.add_child(eye)
	var far_sky := MeshInstance3D.new()
	var screen := QuadMesh.new()
	screen.size = Vector2(4,4)
	far_sky.mesh = screen
	far_sky.material_override = solar.sky
	far_sky.position.z = -2.0
	far_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sky.add_child(far_sky)
	var veil := MeshInstance3D.new()
	veil.mesh = solar.cloth
	veil.material_override = solar.veil
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	veil.custom_aabb = AABB(-Vector3.ONE*1.6, Vector3.ONE*3.2)
	_sky.add_child(veil)
	for mat: ShaderMaterial in [solar.air, solar.surface, solar.night, solar.bone]:
		mat.set_shader_parameter("sky_map", _sky.get_texture())


func _light(index: int, gain: float, tint: Color, fade: float) -> void:
	if index >= _lamps.size() or not is_instance_valid(_lamps[index]): return
	_lamps[index].light_energy = lerpf(_powers[index], gain, fade)
	_lamps[index].light_color = _tints[index].lerp(tint, fade)


func _expose(fade: float, focus: float, power: float, hue: float) -> void:
	if not _room: return
	_room.ambient_light_energy = lerpf(_ambient.x, 0.11, fade)
	_room.background_energy_multiplier = lerpf(_ambient.y, 0.24, fade)
	_room.tonemap_exposure = lerpf(_ambient.z, 0.56, fade)
	var tint := _low.lerp(Color("52e1fe"), hue)
	var left := 1.0-smoothstep(0.12, 0.88, focus)
	_light(0, 0.25 + 0.16*power, Color("c6d6ff").lerp(tint, 0.22), fade)
	_light(1, 0.43 + 1.78*power*left, _high.lerp(tint, 0.38 + 0.55*left), fade)
	_light(2, 0.43 + 1.78*power*(1.0-left), tint.lerp(_high, 0.12 + 0.54*left), fade)
	_light(3, 0.036, Color("839aca"), fade)


func advance(dt: float) -> void:
	var t := seconds-cue_at
	var force := pulse(t, 0.0, 0.34, 0.58, 2.38)
	update_display(1.0, force) # Only elapsed time (clock.x) drives the sky.
	var g := Input.get_gravity()
	var target := Vector2(sin(seconds*0.49), cos(seconds*0.67))*0.73
	if g.length_squared() > 0.25:
		var normal := g.normalized()
		target = Vector2(normal.x, normal.z)*1.3
	_lean = _lean.lerp(target, 1.0-exp(-5.4*dt))
	var phase := 4.0*tune + seconds*0.18
	var focus := 0.5 + 0.37*sin(phase + 0.49*sin(seconds*0.247)) - 0.035*_lean.x
	var hue := 0.5 + 0.5*cos(phase*1.39)
	var power := 0.79 + 0.19*sin(phase*2.35) + 0.13*sin(0.79*seconds) + 0.44*force
	layers.set_all("lean", _lean)
	layers.set_all("activity", Vector3(focus, power, hue))
	_night.size = info.size
	(layers as Solar).night.set_shader_parameter("pool", info.size)
	layers.air.set_shader_parameter("horizon", (rim-Reveal.CARD_PAD)/view.size.y)
	var active := is_visible_in_tree() and view.is_visible_in_tree()
	backdrop.visible = active
	_panel.visible = active
	inner.visible = active
	_expose(smoothstep(0.0, 0.76, seconds) if active else 0.0, focus, power, hue)
	if active and cam.get_viewport().render_target_update_mode == SubViewport.UPDATE_ONCE:
		_sky.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _audible():
		if not voices[0].playing:
			_wind_at = seconds
			sound(0, -70.0, 0.71 + 0.12*tune)
		var duration := voices[0].stream.get_length()/voices[0].pitch_scale
		var level := pulse(seconds-_wind_at, 0.0, 1.7, duration-2.8, duration)
		voices[0].volume_db = linear_to_db(maxf(0.0003, level*(0.058 + power*0.053 + force*0.075)))


func touch() -> void:
	var previous := Vector3(contact.x, contact.y, cue_at)
	if press(0.26):
		layers.set_all("previous", previous)
		sound(1, -22.0, 0.49 + 0.10*contact.x/width)


func paint() -> void:
	bezel(28.0)


func _exit_tree() -> void:
	_expose(0.0, 0.0, 0.0, 0.0)
	for part in _bones:
		if is_instance_valid(part) and part.material_overlay == (layers as Solar).bone:
			part.material_overlay = null
	for player in voices:
		if is_instance_valid(player): player.stop()
	for item in [_sky, _panel]:
		if is_instance_valid(item) and not item.is_queued_for_deletion(): item.queue_free()
	super._exit_tree()
