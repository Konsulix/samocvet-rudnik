class_name Cabinet3D
extends Control
## The empty house. The geometry, lamp locations, light atlas and twelve
## attachment points are made together in art/astra/cabinet/joinery.py.
## Camera3D uses the main viewport, with Chrome in the canvas above it.

signal go(screen: String)

const DIR := "res://assets/cabinet3d/"
const SURFACE := preload("res://shaders/cabinet_surface.gdshader")
const GLASS := preload("res://shaders/cabinet_night.gdshader")
const BULB := preload("res://shaders/cabinet_lamp.gdshader")
const HALO := preload("res://shaders/cabinet_glare.gdshader")
const FLAME := preload("res://shaders/cabinet_fire.gdshader")
# Map, material kind, grain contrast, relief, reflection, highlight focus.
const FINISH := {
	"Oak":    ["oak", 0, 1.70, .52, .126, 28.0],
	"Floor":  ["oak", 1, 1.47, .52, .343, 57.0],
	"Blue":   ["oak", 2, 1.39, .38, .050, 21.0],
	"Lime":   ["lime", 3, 1.11, .38, .012, 12.0],
	"Slate":  ["slate", 4, 1.51, .77, .067, 22.0],
	"Iron":   ["slate", 5, 1.17, .27, .33, 39.0],
	"Brass":  ["slate", 6, .77, .12, .74, 62.0],
	"Coal":   ["oak", 7, 1.6, .47, .05, 17.0],
	"Damask": ["lime", 8, .92, .21, .046, 13.0],
}

const EYE := 1.60
const BACK := 1.75
const PITCH := 0.048
const LOW := -0.19
const HIGH := 0.33
const BRAKE := Vector2(3.63, 7.8)
const IDLE := -2
const MOUSE := -1

var house: Node3D
var _camera: Camera3D
var _back_flame: MeshInstance3D
var _angle := Vector2(0, PITCH)
var _target := Vector2(0, PITCH)
var _speed := Vector2.ZERO
var _pointer := IDLE
var _last := Vector2.ZERO
var _last_motion := 0
var _open_us := Time.get_ticks_usec()
var _tex_at_open := 0.0
var _previous_us := 0
var _frames := 0
var _over_20 := 0
var _over_33 := 0
var _worst_us := 0
var _report_us := 0


func _ready() -> void:
	Diag.begin("Cabinet3D open")
	_tex_at_open = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Load only when requested. Nothing is streamed on the turn.
	house = (load(DIR + "lodge.glb") as PackedScene).instantiate() as Node3D
	_fit_materials()
	_lights()
	add_child(house)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	_camera.near = .06
	_camera.far = 18.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#070d1d")
	_camera.environment = env
	add_child(_camera)
	_camera.make_current()
	_pose()
	_bars()
	RenderingServer.frame_post_draw.connect(_measure)


func _bars() -> void:
	var pad := MarginContainer.new()
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_top", 10 + int(UI.safe_top()))
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.add_child(Chrome.top_bar())
	add_child(pad)
	pad.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE)
	var nav := Chrome.nav_bar("museum", func(id: String) -> void: go.emit(id))
	add_child(nav)
	nav.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE)


static func _tex(file: String) -> Texture2D:
	return load(DIR + file + ".png") as Texture2D


func _fit_materials() -> void:
	var light := _tex("light")
	var materials := {}
	for node: Node in house.get_children():
		var mesh := node as MeshInstance3D
		if mesh == null: continue
		var part := String(mesh.name)
		var key := part if part.begins_with("Pane_") else part.get_slice("_", 0)
		if not materials.has(key):
			var m := ShaderMaterial.new()
			if key.begins_with("Pane_"):
				m.shader = GLASS
				m.set_shader_parameter("sky_map", _tex("sidereal"))
				m.set_shader_parameter("vapour", _tex("draught"))
				m.set_shader_parameter("horizon", _tex("pines" if key == "Pane_5" else "valley"))
				m.set_shader_parameter("garden", key == "Pane_5")
			elif key == "Lamp":
				m.shader = BULB
			else:
				var desc: Array = FINISH[key]
				m.shader = SURFACE
				m.set_shader_parameter("surface", _tex(desc[0]))
				m.set_shader_parameter("light_atlas", light)
				m.set_shader_parameter("kind", desc[1])
				m.set_shader_parameter("grain", desc[2])
				m.set_shader_parameter("relief", desc[3])
				m.set_shader_parameter("gloss", desc[4])
				m.set_shader_parameter("sharp", desc[5])
				if key == "Blue": m.set_shader_parameter("charts", _tex("charts"))
			materials[key] = m
		mesh.material_override = materials[key]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _sheet(parent: Node3D, extent: Vector2, m: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = extent
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.material_override = m
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)
	return panel


func _lights() -> void:
	for node: Node in house.get_children():
		var key := String(node.name)
		if not key.contains("_lamp"): continue
		var extent := Vector2(.56,.56)
		var intensity := .42
		var offset := .062
		var strip := false
		match key.get_slice("_", 0):
			"hearth":
				extent = Vector2.ONE * 1.76
				intensity = 1.2
				offset = .29
			"garden", "west":
				extent = Vector2.ONE * 1.15
				intensity = .84
				offset = .155
			"crown":
				extent = Vector2.ONE * 1.72
				intensity = .89
				offset = .237
			"stones", "jewels":
				# The bake uses three emitters across one reflector.
				if not key.ends_with("_1"): continue
				extent = Vector2(1.40 if key.begins_with("stones") else .92, .57)
				intensity = .32
				strip = true
		var m := ShaderMaterial.new()
		m.shader = HALO
		m.set_shader_parameter("strength", intensity)
		m.set_shader_parameter("forward", offset)
		m.set_shader_parameter("hot", key == "hearth_lamp")
		m.set_shader_parameter("strip", strip)
		_sheet(node as Node3D, extent, m).extra_cull_margin = extent.x*.5
	var fire := house.get_node("firebox") as Node3D
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = FLAME
		m.set_shader_parameter("draught", _tex("draught"))
		m.set_shader_parameter("layer", float(i))
		var extent: Vector2 = [Vector2(1.0, .76), Vector2(.76,.68), Vector2(.81,.29)][i]
		var flame := _sheet(fire, extent, m)
		flame.position = Vector3(0,extent.y*.5,.16-.124*i)
		flame.rotation.y = (-.15 if i == 0 else .09)
		if i == 0:
			# Queue the fire's main-viewport pipeline during opening. This
			# single quad is still clipped, and costs nothing on the turn.
			_back_flame = flame
			flame.extra_cull_margin = 7.0


# The angle increases clockwise through the wall numbers. Keep the eye on
# the opposite side of the centre, even when looking up at the ceiling.
func _pose() -> void:
	var d := Vector3(sin(_angle.x), 0.0, -cos(_angle.x))
	_camera.position = Vector3.UP*EYE - d*BACK
	_camera.rotation = Vector3(_angle.y, -_angle.x, 0.0)


func _press(id: int, down: bool, at: Vector2) -> void:
	if down and _pointer == IDLE:
		_pointer = id
		_last = at
		_speed = Vector2.ZERO
		_last_motion = Time.get_ticks_usec()
	elif not down and id == _pointer:
		_pointer = IDLE
		if Time.get_ticks_usec() - _last_motion > 90000:
			_speed = Vector2.ZERO


func _drag(id: int, at: Vector2) -> void:
	if id != _pointer: return
	var delta := at - _last
	if delta.is_zero_approx(): return
	_last = at
	var turn := Vector2(-delta.x, delta.y*.54) * (1.01 / maxf(1.0, size.x))
	_target += turn
	_target.y = clampf(_target.y, LOW, HIGH)
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_motion) * 0.000001, .004, .09)
	_speed = _speed.lerp(turn / dt, 1.0-exp(-dt*29.0)).limit_length(5.1)
	_last_motion = now


func _gui_input(e: InputEvent) -> void:
	# A touch can also arrive as its emulated mouse. Only the pointer
	# that took hold of the room can move or release it.
	if e is InputEventScreenTouch:
		if e.canceled and e.index == _pointer: _speed = Vector2.ZERO
		_press(e.index, e.pressed, e.position)
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_press(MOUSE, e.pressed, e.position)
	elif e is InputEventMouseMotion:
		_drag(MOUSE, e.position)
	else:
		return
	accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_pointer = IDLE
		_speed = Vector2.ZERO
	if what == NOTIFICATION_APPLICATION_RESUMED and _previous_us > 0:
		if _frames > 0: _report(_previous_us)
		_previous_us = Time.get_ticks_usec()
		_report_us = _previous_us


func _process(dt: float) -> void:
	if _angle.is_equal_approx(_target) and _speed == Vector2.ZERO: return
	dt = minf(dt,.05)
	if _pointer == IDLE and not _speed.is_zero_approx():
		# Integral of the exponential. Same throw on 60 and 120 Hz phones.
		var damping := Vector2(exp(-dt*BRAKE.x),exp(-dt*BRAKE.y))
		_target += _speed * (Vector2.ONE - damping) / BRAKE
		_speed *= damping
		if _speed.length_squared() < .000001:
			_speed = Vector2.ZERO
		_target.y = clampf(_target.y, LOW, HIGH)
	# Ease between input samples without a jump at north.
	_angle = _angle.lerp(_target, 1.0-exp(-dt*38.0))
	if absf(_angle.x) > PI:
		var whole := signf(_angle.x)*TAU
		_angle.x -= whole
		_target.x -= whole
	_pose()


func _memory() -> String:
	var tex := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
	if tex == 0.0: return "texture counter pending, VRAM %.1f MiB" % (vram/1048576.0)
	var delta := " (change %+.1f)" % ((tex-_tex_at_open)/1048576.0) if _tex_at_open > 0.0 else ""
	return "textures %.1f MiB%s, VRAM %.1f MiB" % [tex/1048576.0, delta, vram/1048576.0]


func _measure() -> void:
	# Time between completed draws, including present and missed refreshes.
	# The first frame belongs to the opening, not to the subsequent samples.
	var now := Time.get_ticks_usec()
	if _previous_us == 0:
		_back_flame.extra_cull_margin = 0.0
		Diag.end("Cabinet3D open")
		Diag.note("Cabinet3D first draw %.1f ms, %s" % [(now-_open_us)*.001, _memory()])
		_previous_us = now
		_report_us = now
		return
	var us := now - _previous_us
	_previous_us = now
	_frames += 1
	_worst_us = maxi(us, _worst_us)
	if us > 20000: _over_20 += 1
	if us > 33333: _over_33 += 1
	if now - _report_us >= 4000000: _report(now)


func _report(now: int) -> void:
	Diag.note("Cabinet3D %.1f fps, slow >20ms %d/%d, >33ms %d, worst %.1f ms, %s" % [
		1.0e6*_frames/maxi(1,now-_report_us), _over_20, _frames, _over_33, _worst_us*.001,
		_memory()])
	_report_us = now
	_frames = 0
	_over_20 = 0
	_over_33 = 0
	_worst_us = 0


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_measure):
		RenderingServer.frame_post_draw.disconnect(_measure)
	if _frames > 0:
		_report(_previous_us)
	elif _previous_us == 0:
		Diag.end("Cabinet3D open", false)
