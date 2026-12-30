class_name Cabinet3D
extends Control
## The study. The geometry, lamp locations, light atlas and twelve
## attachment points are made together in art/astra/cabinet/joinery.py.
## Camera3D uses the main viewport, with Chrome in the canvas above it.

signal go(screen: String)

const DIR := "res://assets/cabinet3d/"
const SURFACE := preload("res://shaders/cabinet_surface.gdshader")
const GLASS := preload("res://shaders/cabinet_night.gdshader")
const BULB := preload("res://shaders/cabinet_lamp.gdshader")
const HALO := preload("res://shaders/cabinet_glare.gdshader")
const FLAME := preload("res://shaders/cabinet_fire.gdshader")
const CRAFT := preload("res://shaders/cabinet_craft.gdshader")
const GLAZING := preload("res://shaders/cabinet_glass.gdshader")
const Finds := preload("res://scripts/screens/cabinet_finds.gd")
const Weather := preload("res://scripts/screens/cabinet_weather.gd")
const Life := preload("res://scripts/screens/cabinet_life.gd")
const Places := preload("res://scripts/screens/cabinet_places.gd")
const Wheel := preload("res://scripts/screens/cabinet_wheel.gd")
const TAP := 12.0          # a finger that moved less than this, for less than TAP_US, is a tap
const TAP_US := 400000
# Map, material kind, grain contrast, relief, reflection, highlight focus.
const FINISH := {
	"Oak":    ["oak", 0, 1.33, .38, .092, 28.0],
	"Floor":  ["oak", 1, 1.46, .51, .248, 57.0],
	"Blue":   ["oak", 2, 1.15, .31, .038, 21.0],
	"Lime":   ["lime", 3, 1.34, .47, .012, 12.0],
	"Slate":  ["slate", 4, 1.51, .77, .067, 22.0],
	"Iron":   ["slate", 5, 1.17, .27, .24, 39.0],
	"Brass":  ["slate", 6, .85, .17, .33, 62.0],
	"Coal":   ["oak", 7, 1.6, .47, .05, 17.0],
	"Damask": ["nap", 8, .94, .16, .036, 13.0],
}

const EYE := 1.60
const BACK := 1.75
const PITCH := -0.035
const LOW := -0.19
const HIGH := 0.33
const BRAKE := Vector2(3.63, 7.8)
const IDLE := -2
const MOUSE := -1

var house: Node3D
var finds := Finds.new()
var weather := ""
var guest := false        # the lapidary's background (LapStudy): the room alone, its lens driven from there
var _night := Weather.RAIN
var _camera: Camera3D
var _back_flame: MeshInstance3D
var _angle := Vector2(0, PITCH)
var _target := Vector2(0, PITCH)
var _speed := Vector2.ZERO
var _pointer := IDLE
var places := Places.new()
var life := Life.new()
var wheel := Wheel.new()
var book := CabinetBook.new()
var _over := 0.0          # 0 - in the middle of the room, 1 - bent over the book
var _reading := false
var _watching := false    # bent over the wheel instead
var _bend: Tween
var _down_at := Vector2.ZERO
var _down_us := 0
var _strayed := false
var _shade: ColorRect
var _panel: Control
var _bars_layer: Control
# the wall left through one of its things: the way back into the room faces it again
static var _return_angle := Vector2(0, PITCH)
# Rebuilding the case after a sale is still the same visit.
static var _return_celebrated := false
var _valley: ShaderMaterial
var _garden: ShaderMaterial
var _hum: AudioStreamPlayer
var _creak_in := randf_range(24., 53.)
var _owl_visit := 0.
var _owl_in := randf_range(37., 114.)
var _celebrated := false
var _look_time := 0.0
const Fireworks := preload("res://scripts/screens/valley_fireworks.gd")
var _fireworks: Fireworks
var _show_time := 0.0
var _show_duration := 0.0
var _away := false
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
var _vp: Viewport
var _gpu_ms: Array[float] = []
var _draw_ms: Array[float] = []
var _min_counts := Vector4i.ZERO
var _max_counts := Vector4i.ZERO
var _peak_tex := 0.
# Picking a weather in Admin opens the next room before this one is freed.
static var _open_rooms := 0
static var _msaa_before := Viewport.MSAA_DISABLED
static var _deband_before := false


func _ready() -> void:
	_vp = get_viewport()
	if not guest: _claim()
	weather = Weather.enter(weather)
	_night = Weather.NAMES.find(weather)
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
	if not guest:
		_celebrated = _return_celebrated
		_return_celebrated = false
		_angle = _return_angle
		_target = _angle
		_return_angle = Vector2(0, PITCH)
		add_child(places)
		places.setup(house, _camera)
	add_child(life)
	house.get_node("place_desk/writing_desk/field_guide").add_child(book)
	book.open(_night)
	life.shone.append_array(book.materials)
	_dress()
	wheel.mount(house.get_node("place_bench/machine") as MeshInstance3D, _night, _tex("draught"))
	wheel.hand.dripped.connect(func() -> void: Sfx.play("cab_drip"))
	for material: ShaderMaterial in [wheel.metal, wheel.hand.surface]:
		life.lit.append(material)
		life.shone.append(material)
	life.setup(house)
	if guest:
		book.fill()
		return
	Sfx.amb_bus()
	_loop("sfx/cab_hearth", 1.)
	if _night == Weather.RAIN: _loop("sfx/cab_rain", -2.)
	if _night == Weather.STORM: _loop("amb/ice/wind", -8.)
	_hum = _loop("sfx/lap_run", -60., &"Master")
	_pose()
	_bars()
	RenderingServer.frame_post_draw.connect(_measure)
	var seats: Array[Node3D] = []
	for i in 3:
		var path := "place_stones/mineral_case/plinth_%d/seat_%d" % [i,i]
		seats.append(house.get_node(path) as Node3D)
	_furnish(seats)
	Coach.note(self, "c_cabinet3d", "Your cabinet. Turn round with a finger. The drawers keep your stones, the best three stand in the case. A tap on a name plate opens it; touch the other things too.")


# The main viewport and the meters are this room's while it is open.
func _claim() -> void:
	Diag.begin("Cabinet3D open")
	RenderingServer.viewport_set_measure_render_time(_vp.get_viewport_rid(),true)
	# The room is drawn by the main viewport: smooth edges and no bands in
	# the dark only while it is open, other screens keep their settings.
	if _open_rooms == 0:
		_msaa_before = _vp.msaa_3d
		_deband_before = _vp.use_debanding
	_open_rooms += 1
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.use_debanding = true
	_tex_at_open = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)


func _panning() -> bool:
	# Don't bring a new studio scene onto the GPU under a moving finger.
	# Holding the screen still after a drag isn't motion. The previous
	# velocity is kept for a possible throw, until the finger is released.
	if _angle.distance_squared_to(_target) > .00001: return true
	if _pointer != IDLE: return Time.get_ticks_usec()-_last_motion < 90000
	return _speed.length_squared() > .001


func _bars() -> void:
	_bars_layer = Control.new()
	_bars_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bars_layer)
	_bars_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var pad := MarginContainer.new()
	pad.mouse_filter = MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_top", 10 + int(UI.safe_top()))
	pad.add_theme_constant_override("margin_bottom", 6)
	pad.add_child(Chrome.top_bar())
	_bars_layer.add_child(pad)
	pad.set_anchors_and_offsets_preset(PRESET_TOP_WIDE, PRESET_MODE_MINSIZE)
	var nav := Chrome.nav_bar("museum", func(id: String) -> void: go.emit(id))
	_bars_layer.add_child(nav)
	nav.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE, PRESET_MODE_MINSIZE)


static func _tex(file: String) -> Texture2D:
	return load(DIR + file + ".png") as Texture2D


func _material(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("night",_night)
	if shader in [SURFACE,CRAFT,FLAME,HALO]: life.lit.append(m)
	if shader in [SURFACE,CRAFT]: life.shone.append(m)
	return m


# Approximate synodic cycle from the new moon of 6 January 2000.
# Sample once per local date, so reopening the room keeps the same phase.
static func lunar_sun(date: String) -> Vector2:
	var days := (Time.get_unix_time_from_datetime_string(date)-947182440)/86400.0
	var phase := TAU*fposmod(days/29.53059,1.0)
	return Vector2(sin(phase),-cos(phase))


func _fit_materials() -> void:
	var suffix := "" if _night == Weather.RAIN else "_"+weather
	var light := _tex("light"+suffix)
	var materials := {}
	for node: Node in house.get_children():
		var mesh := node as MeshInstance3D
		if mesh == null: continue
		var part := String(mesh.name)
		var key := part if part.begins_with("Pane_") else part.get_slice("_", 0)
		if not materials.has(key):
			var m: ShaderMaterial
			if key.begins_with("Pane_"):
				m = _material(GLASS)
				if _night == Weather.RAIN:
					m.set_shader_parameter("runnels", _tex("runnels"))
				elif _night == Weather.MOON:
					m.set_shader_parameter("sky_map", _tex("sidereal"))
					if key == "Pane_5":
						m.set_shader_parameter("moon_albedo", load(DIR+"lroc_color_poles_1k.jpg"))
						m.set_shader_parameter("moon_height", load(DIR+"ldem_3_8bit.jpg"))
						m.set_shader_parameter("lunar_sun", lunar_sun(Time.get_date_string_from_system()))
				if _night != Weather.STORM or key == "Pane_5":
					m.set_shader_parameter("horizon", _tex("pines" if key == "Pane_5" else "valley"))
				m.set_shader_parameter("vapour", _tex("draught"))
				m.set_shader_parameter("garden", key == "Pane_5")
				if key == "Pane_5": _garden = m
				if not guest and _night == Weather.MOON and key != "Pane_5":
					_valley = m
			elif key == "Lamp":
				m = _material(BULB)
			else:
				var desc: Array = FINISH[key]
				m = _material(SURFACE)
				m.set_shader_parameter("surface", _tex(desc[0]))
				m.set_shader_parameter("light_atlas", light)
				m.set_shader_parameter("kind", desc[1])
				m.set_shader_parameter("grain", desc[2])
				m.set_shader_parameter("relief", desc[3])
				m.set_shader_parameter("gloss", desc[4])
				m.set_shader_parameter("sharp", desc[5])
			if key in ["Iron","Brass","Lamp"]: life.hung.append(m)
			materials[key] = m
		mesh.material_override = materials[key]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var craft := _material(CRAFT)
	craft.set_shader_parameter("oak", _tex("oak"))
	craft.set_shader_parameter("hide", _tex("nap"))
	craft.set_shader_parameter("slate", _tex("slate"))
	craft.set_shader_parameter("prints", _tex("prints"))
	craft.set_shader_parameter("light_atlas", _tex("inlay"+suffix))
	var glass := _material(GLAZING)
	glass.set_shader_parameter("ripples", _tex("lime"))
	glass.render_priority = 4
	var lens := glass.duplicate() as ShaderMaterial
	lens.set_shader_parameter("lens", true)
	for anchor: Node in house.get_children():
		if not String(anchor.name).begins_with("place_"): continue
		for node: Node in anchor.find_children("*","MeshInstance3D",true,false):
			var mesh := node as MeshInstance3D
			var key := String(mesh.name)
			mesh.material_override = glass if key.begins_with("glass_") else craft
			if key == "glass_lens": mesh.material_override = lens
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if key.begins_with("cradle_"): mesh.visible = false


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
	for node: Node in house.find_children("*_lamp*","Node3D",true,false):
		var key := String(node.name)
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
			"reading":
				extent = Vector2.ONE * .99
				offset = .17
				intensity = .91
			"task":
				extent = Vector2.ONE * .89
				offset = .147
				intensity = .81
			"candle":
				extent = Vector2.ONE * .633
				offset = .131
				intensity = 1.22
			"beryl":
				extent = Vector2.ONE * .543
				offset = .054
				intensity = .178
			"storm":
				extent = Vector2.ONE * 1.069
				offset = .149
				intensity = .85
			"stones", "jewels":
				# The bake uses three emitters across one reflector.
				if not key.ends_with("_1"): continue
				extent = Vector2(1.40 if key.begins_with("stones") else .92, .57)
				intensity = .18
				strip = true
		var m := _material(HALO)
		m.render_priority = 5
		if key == "hearth_lamp" and _night == Weather.STORM:
			extent *= 1.29
			intensity *= 1.62
		elif key != "hearth_lamp" and _night != Weather.RAIN:
			intensity *= .69
		m.set_shader_parameter("strength", intensity)
		m.set_meta("strength", intensity)
		life.halos[key] = m
		m.set_shader_parameter("forward", offset)
		m.set_shader_parameter("hot", key == "hearth_lamp")
		m.set_shader_parameter("strip", strip)
		_sheet(node as Node3D, extent, m).extra_cull_margin = extent.x*.5
	var fire := house.get_node("firebox") as Node3D
	for i in 3:
		var m := _material(FLAME)
		m.set_shader_parameter("draught", _tex("draught"))
		m.set_shader_parameter("layer", float(i))
		var extent: Vector2 = [Vector2(1.0, .76), Vector2(.76,.68), Vector2(.81,.29)][i]
		if _night == Weather.STORM:
			extent *= Vector2(1.08,1.209)
		elif _night == Weather.MOON:
			extent *= Vector2(.95,.91)
		var flame := _sheet(fire, extent, m)
		flame.position = Vector3(0,extent.y*.5,.16-.124*i)
		flame.rotation.y = (-.15 if i == 0 else .09)
		life.flames.append(flame)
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
	if _over > 0.0:
		# over the open leaves, their heads up the screen
		var near := _bench_view() if _watching else _book_view()
		_camera.global_transform = _camera.global_transform.interpolate_with(near,_over)
	_camera.fov = lerpf(75.0,58.0,_over) if _watching else 75.0
	places.visible = _panel == null and _over < .02
	places.follow()


func _book_view() -> Transform3D:
	var b := book.global_transform
	var up := b.basis.y.normalized()
	var at := b*Vector3(0.,.06,-.24)
	return Transform3D(Basis.IDENTITY,at+up*1.12).looking_at(at,-b.basis.z)


# The hand, its rain and the whole wheel, the lap at the edge.
func _bench_view() -> Transform3D:
	var at := wheel.to_global(Vector3(-1.98,.98,-.90))
	return Transform3D(Basis.IDENTITY,wheel.to_global(Vector3(-4.42,1.62,1.95))).looking_at(at)


# What the case shows but the game hasn't made yet is put away. The cups
# are cleaned: silver, not the colour of the masonry behind them.
func _dress() -> void:
	for path: String in ["bust_0/emerald_necklace","bust_1/sapphire_necklace","pad_0/amethyst_brooch",
			"pad_1/ruby_ring","pad_2/beryl_ring","pad_3/fern_brooch"]:
		(house.get_node("place_jewels/jewel_case/"+path) as Node3D).visible = false
	var cup := house.get_node("place_fire/cup") as MeshInstance3D
	var m := cup.material_override.duplicate() as ShaderMaterial
	m.set_shader_parameter("silver",1.0)
	life.lit.append(m)
	life.shone.append(m)
	for id: String in ["cup","crystal_medal","mining_medal"]:
		(house.get_node("place_fire/"+id) as MeshInstance3D).material_override = m


func _furnish(seats: Array[Node3D]) -> void:
	await finds.display(self,seats,Save.d.coll,_panning,_night)
	if is_instance_valid(book): book.fill()


func _read(on: bool, bench := false) -> void:
	_reading = on
	if on: _watching = bench
	_speed = Vector2.ZERO
	_target = _angle
	if _bend: _bend.kill()
	_bend = create_tween()
	_bend.tween_method(func(k: float) -> void:
		_over = k
		_pose(),_over,1.0 if on else 0.0,.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _press(id: int, down: bool, at: Vector2) -> void:
	if down and _pointer == IDLE:
		_pointer = id
		_down_at = at
		_down_us = Time.get_ticks_usec()
		_strayed = false
		_last = at
		_speed = Vector2.ZERO
		_last_motion = Time.get_ticks_usec()
	elif not down and id == _pointer:
		_pointer = IDLE
		if Time.get_ticks_usec() - _last_motion > 90000:
			_speed = Vector2.ZERO
		if not _strayed and at.distance_to(_down_at) < TAP and Time.get_ticks_usec()-_down_us < TAP_US:
			_tap(at)


func _tap(at: Vector2) -> void:
	var from := _camera.project_ray_origin(at)
	var dir := _camera.project_ray_normal(at)
	if _reading and _watching:
		if wheel.hand.touch(_camera, at): Sfx.buzz(6)
		elif not _on_machine(from,dir): _read(false)
		return
	if _reading:
		var side := book.side(from,dir)
		if side == 0: _read(false)
		else: book.turn(side > 0)
		return
	var id := places.hit(at)
	if id.is_empty():
		if wheel.hand.touch(_camera, at):
			Sfx.buzz(6)
			return
		if _on_machine(from,dir):
			Sfx.buzz(6)
			Sfx.play("cab_iron")
			_read(true,true)
			return
		var thing := life.hit(from,dir)
		var stone := _stone_at(at)
		if not stone.is_empty():
			Sfx.play("cab_glass")
			var card := Museum.new()
			card.case_stone = stone
			Ov.born_at = at
			_show_panel(card)
		elif _on_awards(from, dir):
			_awards()
		elif book.side(from,dir) != 0 and book.global_position.distance_to(from) < float(thing.get("dist",INF))+.9:
			Sfx.play("cab_page")
			_read(true)
		elif not thing.is_empty():
			life.touch(String(thing.id),thing.point as Vector3,_camera.global_basis.x)
		return
	places.press(id)
	if id == "artifacts":
		Sfx.buzz(8)
		_artifacts()
	elif id == "awards": _awards()
	else:
		var inventory := Museum.new()
		inventory.tab = "spc" if id == "stones" else "jw"
		Sfx.play("tab")
		_show_panel(inventory)


func _on_awards(from: Vector3, dir: Vector3) -> bool:
	for id: String in ["cup", "crystal_medal", "mining_medal"]:
		var trophy := house.get_node("place_fire/" + id) as MeshInstance3D
		var inv := trophy.global_transform.affine_inverse()
		if trophy.get_aabb().intersects_ray(inv * from, inv.basis * dir) != null: return true
	return false


func _awards() -> void:
	var awards := Awards.new()
	awards.over_cabinet = true
	Sfx.play("tab")
	_show_panel(awards)


func _case_layout() -> Array:
	var layout := [Save.d.coll.size()]
	for st: Dictionary in Finds.select(Save.d.coll):
		layout.append([st.id, st.get("cut", "")])
	return layout


func _show_panel(panel: Control) -> void:
	Sfx.buzz(8)
	_speed = Vector2.ZERO
	_target = _angle
	_panel = panel
	if panel is Museum: (panel as Museum).cabinet = self
	_blur()
	places.hide()
	_bars_layer.hide()
	panel.connect("go", _panel_go.bind(_case_layout(), Awards.waiting()))
	add_child(panel)


func _panel_go(id: String, displayed: Array, waiting: int) -> void:
	if id != "museum":
		go.emit(id)
		return
	_shade.hide()
	_panel.queue_free()
	_panel = null
	# A sale or a cut can change both the case and the field guide.
	if displayed != _case_layout():
		_return_celebrated = _celebrated
		_return_angle = _angle
		go.emit("museum")
		return
	if waiting != Awards.waiting():
		places.queue_free()
		places = Places.new()
		add_child(places)
		places.setup(house, _camera)
	# A sale, crafting or a reward may have changed the balances.
	_bars_layer.queue_free()
	_bars()
	_pose()


func _on_machine(from: Vector3, dir: Vector3) -> bool:
	var machine := wheel.get_parent() as MeshInstance3D
	var inv := machine.global_transform.affine_inverse()
	return machine.get_aabb().grow(.03).intersects_ray(inv*from,inv.basis*dir) != null


# One of the three specimens itself, not the air in its bay: its own card.
func _stone_at(at: Vector2) -> Dictionary:
	if absf(wrapf(_angle.x,-PI,PI)) > .7: return {}
	var best := Finds.select(Save.d.coll)
	for i in best.size():
		var j: int = Finds.SLOTS[i]
		var mineral := house.get_node_or_null("place_stones/mineral_case/plinth_%d/seat_%d/find/mineral" % [j,j]) as MeshInstance3D
		if mineral == null: continue
		var box := mineral.global_transform*mineral.get_aabb()
		var a := _camera.unproject_position(Vector3(box.position.x,box.end.y,box.end.z))
		var b := _camera.unproject_position(Vector3(box.end.x,box.position.y,box.end.z))
		if Rect2(a,b-a).abs().has_point(at): return best[i]
	return {}


func _cabinet_shade() -> ColorRect:
	var shade := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D room : hint_screen_texture, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec3 bg = textureLod(room, SCREEN_UV, 2.0).rgb;
	COLOR = vec4(mix(bg, vec3(0.01, 0.02, 0.04), 0.29), 1.0);
}
"""
	shade.material = mat
	return shade


func _blur() -> void:
	if not _shade:
		_shade = _cabinet_shade()
		add_child(_shade)
		_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	move_child(_shade, -1)
	_shade.show()


# A simple cut uses this room's own wheel. The interactive wheel has its own lens.
func simple_cut_view(near: bool) -> void:
	_watching = true
	_shade.hide()
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_over = k
		_pose(), _over, 1.0 if near else 0.0, .9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_shade.show()


func _artifacts() -> void:
	_blur()
	Ov.closed.connect(_shade.hide, CONNECT_ONE_SHOT)
	Sfx.play("open")
	var v := Ov.card(330)
	v.add_child(UI.title("Artifacts", 22))
	v.add_child(Ov.text("Three places for the finds you take below. A stone's genes will work on the board: golden veins, gas bubbles, a rainbow film. Coming soon.", 13))
	Ov.cross()


func _drag(id: int, at: Vector2) -> void:
	if id != _pointer: return
	var delta := at - _last
	if delta.is_zero_approx(): return
	if _reading:
		# a stroke across the leaves turns one, a stroke down leaves the book
		var stroke := at-_down_at
		if not _strayed and stroke.length() > 36.0:
			_strayed = true
			if _watching: _read(false)
			elif absf(stroke.x) > absf(stroke.y): book.turn(stroke.x < 0.0)
			else: _read(false)
		return
	_last = at
	if at.distance_to(_down_at) >= TAP: _strayed = true
	var turn := Vector2(-delta.x, delta.y*.54) * (1.01 / maxf(1.0, size.x))
	_target += turn
	_target.y = clampf(_target.y, LOW, HIGH)
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _last_motion) * 0.000001, .004, .09)
	_speed = _speed.lerp(turn / dt, 1.0-exp(-dt*29.0)).limit_length(5.1)
	_last_motion = now


func _gui_input(e: InputEvent) -> void:
	if _panel != null: return
	# A touch can also arrive as its emulated mouse. Only the pointer
	# that took hold of the room can move or release it.
	if e is InputEventScreenTouch:
		if e.canceled and e.index == _pointer:
			_speed = Vector2.ZERO
			_strayed = true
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
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_away = false
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_away = true
		_look_time = 0.0
		_pointer = IDLE
		_strayed = true
		_speed = Vector2.ZERO
	if what == NOTIFICATION_APPLICATION_RESUMED and _previous_us > 0:
		if _frames > 0: _report(_previous_us)
		_previous_us = Time.get_ticks_usec()
		_report_us = _previous_us


# Only the arch above the desk. A card, the book or a passing swipe
# interrupts the wait. Keep a running celebration paused while out of sight.
func _celebrate(dt: float) -> void:
	if _celebrated and _show_duration == 0.0: return
	if not _celebrated and Save.d.cabinet_events.is_empty(): return
	if _away or not is_visible_in_tree() or _panel != null or Ov.is_open() or _reading or _over > .01 \
			or absf(wrapf(_angle.x-PI*.25,-PI,PI)) > .16 or absf(_angle.y) > .28:
		_look_time = 0.0
		return
	if not _celebrated:
		_look_time += dt
		if _look_time < 2.5: return
		var event := String(Save.d.cabinet_events.pop_front())
		_celebrated = true
		if event == "lanterns":
			_show_duration = 27.0
		else:
			_fireworks = Fireworks.new()
			add_child(_fireworks)
			_show_duration = _fireworks.setup(event == "boss")
			_valley.set_shader_parameter("fireworks", _fireworks.get_texture())
		_valley.set_shader_parameter("celebration", 1 if event == "lanterns" else (3 if event == "boss" else 2))
		Save.persist()
	_show_time += dt
	if _fireworks: _fireworks.advance(_show_time)
	_valley.set_shader_parameter("elapsed", _show_time)
	if _show_time >= _show_duration:
		_valley.set_shader_parameter("celebration", 0)
		_show_duration = 0.0
		if _fireworks:
			_valley.set_shader_parameter("fireworks", null)
			_fireworks.queue_free()
			_fireworks = null


func _loop(path: String, db: float, bus: StringName = Sfx.AMB_BUS) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream := load("res://assets/audio/"+path+".ogg") as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	player.bus = bus
	player.volume_db = -60.
	add_child(player)
	player.play()
	if db > -60.: create_tween().tween_property(player,"volume_db",db,.6)
	return player


func _listen(dt: float) -> void:
	# The wheel coasts while the hand is away. Match the lapidary's level at the bench.
	var pace := clampf(wheel.speed / wheel.RATE,0.,1.3)
	# The lap runs on the same dry bus as at the cutting bench.
	var muted := bool(Save.d.get("mute",false))
	if muted != _hum.stream_paused: _hum.stream_paused = muted
	var db := Lapidary.HUM_DB - 7.*(1.-(_over if _watching else 0.))
	db += linear_to_db(maxf(.001,smoothstep(.03,.72,pace)))
	_hum.volume_db = lerpf(_hum.volume_db,db,1.-exp(-dt*9.))
	_hum.pitch_scale = lerpf(.55,1.,minf(1.,pace))
	if _away: return
	_creak_in -= dt
	if _creak_in <= 0.:
		Sfx.play("cab_creak")
		_creak_in = randf_range(32.,76.)
	if _garden and _night != Weather.STORM:
		_owl_in -= dt
		var period := 180. if _night == Weather.MOON else 240.
		if _owl_in <= 0. and _owl_in+dt > 0.: Sfx.play("cab_owl")
		if _owl_in < -4.5:
			_owl_in += period + randf_range(-24.,24.)
			_owl_visit += 1.
			_garden.set_shader_parameter("owl_visit", _owl_visit)
		_garden.set_shader_parameter("owl_age", -_owl_in-.65)


func _process(dt: float) -> void:
	if guest or not _hum: return
	_listen(dt)
	finds.advance(dt,_camera,not _away and _panel == null and _over < .5 and absf(_angle.x) < .85)
	if _valley: _celebrate(minf(dt,.1))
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
		Diag.note("Cabinet3D first draw %.1f ms, %s, %s" % [(now-_open_us)*.001,weather,_memory()])
		_previous_us = now
		_report_us = now
		return
	var us := now - _previous_us
	_previous_us = now
	_frames += 1
	_draw_ms.append(us*.001)
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_vp.get_viewport_rid())
	if gpu > 0.: _gpu_ms.append(gpu)
	var counts := Vector4i(
		_vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		_vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	_min_counts = counts if _frames == 1 else _min_counts.min(counts)
	_max_counts = counts if _frames == 1 else _max_counts.max(counts)
	_peak_tex = maxf(_peak_tex,Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	_worst_us = maxi(us, _worst_us)
	if us > 20000: _over_20 += 1
	if us > 33333: _over_33 += 1
	if now - _report_us >= 4000000: _report(now)


func _report(now: int) -> void:
	Diag.note("Cabinet3D %.1f fps, %s, slow >20ms %d/%d, >33ms %d, worst %.1f ms, %s, peak tex %.1f MiB" % [
		1.0e6*_frames/maxi(1,now-_report_us),weather,_over_20,_frames,_over_33,_worst_us*.001,
		_memory(),_peak_tex/1048576.])
	Diag.note("Cabinet3D draws/tris 3D %d–%d/%d–%d, total draws/prims %d–%d/%d–%d. GPU %s, frame %s (avg/p95/max ms)" % [
		_min_counts.x,_max_counts.x,_min_counts.y,_max_counts.y,
		_min_counts.z,_max_counts.z,_min_counts.w,_max_counts.w,_distribution(_gpu_ms),_distribution(_draw_ms)])
	_report_us = now
	_frames = 0
	_over_20 = 0
	_over_33 = 0
	_worst_us = 0
	_peak_tex = 0.
	_gpu_ms.clear()
	_draw_ms.clear()


static func _distribution(values: Array[float]) -> String:
	if values.is_empty(): return "n/a"
	var total := 0.
	for value in values: total += value
	values.sort()
	return "%.2f/%.2f/%.2f" % [total/values.size(),values[int(.95*values.size())],values.back()]


func _exit_tree() -> void:
	if guest:
		places.free()      # (never in the tree)
		return
	_open_rooms -= 1
	if _open_rooms == 0:
		_vp.msaa_3d = _msaa_before
		_vp.use_debanding = _deband_before
	RenderingServer.viewport_set_measure_render_time(_vp.get_viewport_rid(),false)
	if RenderingServer.frame_post_draw.is_connected(_measure):
		RenderingServer.frame_post_draw.disconnect(_measure)
	if _frames > 0:
		_report(_previous_us)
	elif _previous_us == 0:
		Diag.end("Cabinet3D open", false)
