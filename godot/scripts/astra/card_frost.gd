# The mineral, the pane and the water share a clock. Zero is the snap
# of the crown. After the first thaw, the drops lead it by up to 1.22 s.
extends "res://scripts/astra/legend_stage.gd"

const Water := preload("res://scripts/astra/rime_water.gd")
const PERIOD := 14.7
const LEAD := 1.32
const TRIANGLES := 112000 # The obsidian and its matrix can exceed 82k together.
const MAX_SURFACES := 12
enum { GROW, SNAP, THAW, DRIP, TICK_A, TICK_B }
var _field := Field.new()
var _seed := 0
var _parts: Array[MeshInstance3D] = []
var _triangles := 0
var _voices: Array[AudioStreamPlayer] = []
var _water: Water
var _labels: SpecCallouts
var _captioned := false
var _buffer: BackBufferCopy
var _touch_id := 0
var _last_tap := -10.0
var _last_drop := -10.0
var _marks: Array[Vector3] = [Vector3(0,0,-10),Vector3(0,0,-10)]
var _returns: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var _blooms: Array[Bloom] = []
var _roots := PackedVector4Array()
var _layout := Vector3.ZERO
var _cycle := -1
var _phase := 0.0
var _focus := Vector2.ZERO
var _rim_line := 0.0
var _ticks := 0


class Bloom:
	var p: Vector2
	var axis: Vector2
	var start: float
	var contact: bool


class Field:
	var ice := ShaderMaterial.new()
	var silver := ShaderMaterial.new()
	var water: Shader
	var sounds: Array[AudioStream] = []

	func read() -> void:
		var chip: Texture2D = load("res://assets/astra/rime_crystals.png")
		var corona: Texture2D = load("res://assets/astra/rime_corona.png")
		ice.shader = load("res://shaders/astra_rime_surface.gdshader")
		ice.set_shader_parameter("corona",corona)
		ice.render_priority = 80
		ice.set_shader_parameter("crystal_map", chip)
		silver.shader = load("res://shaders/astra_rime_case.gdshader")
		silver.set_shader_parameter("crystal_map", chip)
		silver.set_shader_parameter("corona",corona)
		silver.set_shader_parameter("plume_map", load("res://assets/astra/rime_window.png"))
		silver.set_shader_parameter("metal", Reveal.CARD_PAD)
		water = load("res://shaders/astra_rime_water.gdshader")
		for path in ["astra/rime_freeze.wav", "amb/ice/crack_0.ogg", "astra/rime_thaw.wav",
				"astra/rime_bead.wav", "sfx/bfh1_glass_hit_01.ogg", "sfx/bfh1_glass_hit_02.ogg"]:
			sounds.append(load("res://assets/audio/" + path))


static func attach(ctx: Dictionary) -> void:
	var effect := new()
	effect._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	effect.install(ctx, "frost")


func setup_job() -> Callable:
	return _field.read


func prepare(step: int) -> void:
	match step:
		1:
			_field.ice.set_shader_parameter("origin", source)
			_field.ice.set_shader_parameter("middle", bounds.get_center())
			_field.ice.set_shader_parameter("span", maxf(0.001, reach))
			_field.ice.set_shader_parameter("tilt", float(posmod(_seed,71)) / 71.0)
			var local := stone.global_transform.affine_inverse()
			_field.ice.set_shader_parameter("from_world",local)
			for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
				if not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
				if part.has_meta("gene") or (local*part.global_transform*part.get_aabb()).size.length() < 0.075 * reach: continue
				_parts.append(part)
			_parts.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
				if a.has_meta("base") != b.has_meta("base"): return b.has_meta("base")
				return a.get_aabb().size.length_squared() > b.get_aabb().size.length_squared())
			_coat(0, 2)
		2:
			_coat(2, 6)
			material = _field.silver
			_buffer = BackBufferCopy.new()
			_buffer.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
			add_child(_buffer)
			_water = Water.new()
			add_child(_water)
			_water.setup(_field.water,_seed)
			_water.seized.connect(_freeze)
			_water.released.connect(_drip)
		3:
			_coat(6, MAX_SURFACES)
			_parts.clear()
			for child in view.get_children():
				if child is SpecCallouts: _labels = child
			for clip in _field.sounds:
				var player := AudioStreamPlayer.new()
				player.stream = clip
				player.max_polyphony = 4
				_voices.append(player)
				add_child(player)
			if _meter:
				print("[astra.legend] frost shells=", inner.get_child_count(), " triangles<=", _triangles)


# Reuse existing buffers. Reading the faces back would stall the first frame.
func _coat(first: int, last: int) -> void:
	var local := stone.global_transform.affine_inverse()
	for i in range(first, mini(last, _parts.size())):
		var part := _parts[i]
		var geometry := part.mesh as ArrayMesh
		var cost := 0
		for surface in geometry.get_surface_count():
			cost += ceili(maxi(geometry.surface_get_array_len(surface), geometry.surface_get_array_index_len(surface)) / 3.0)
		if _triangles + cost > TRIANGLES: continue
		_triangles += cost
		var layer := MeshInstance3D.new()
		layer.mesh = geometry
		layer.material_override = _field.ice
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.transform = local * part.global_transform
		inner.add_child(layer)
		layer.set_instance_shader_parameter("bed", 1.0 if part.has_meta("base") else 0.0)


func _active() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion()


func _sound(index: int, level: float, ratio: float) -> void:
	if not _active() or Save.d.get("mute",false): return
	var voice := _voices[index]
	voice.volume_db = level
	voice.pitch_scale = ratio
	voice.play()


func _haptic(ms: int) -> void:
	if _active(): Sfx.buzz(ms)


func _silence() -> void:
	for voice in _voices:
		if voice.playing: voice.stop()


func _exit_tree() -> void:
	_silence()
	super._exit_tree()


func _drip() -> void:
	if seconds-_last_drop < 0.34: return
	_last_drop = seconds
	_sound(DRIP,-14.5,0.93+0.12*cos(seconds*4.5))


func _freeze(p: Vector2, radius: float, contact: int) -> void:
	var local := contact >= 0
	var flower := Bloom.new()
	flower.p = p
	flower.start = seconds
	flower.contact = local
	flower.axis = Vector2.from_angle(0.27*p.x+0.12*p.y)*(14.0+radius*(5.7 if local else 3.45))
	_blooms.append(flower)
	_sound(TICK_A if _ticks%2 == 0 else TICK_B, -24.0+0.36*radius, 2.26-0.037*radius)
	_ticks += 1
	if local:
		var slot := contact % 2
		if contact >= _touch_id-2 and _returns[slot].z < _marks[slot].z:
			_returns[slot] = Vector3(p.x,p.y,seconds)
			_haptic(12)
	elif radius >= 5.0 and _roots.size() < 8:
		if _roots.is_empty(): _haptic(12)
		# Nucleation occurs at the actual stopped bead. These roots can
		# beat the stone to the nearest brass, even before the next snap.
		_roots.append(Vector4(p.x,p.y,_phase+0.27,0.0))
		_send_roots()


func _send_roots() -> void:
	var sites := _roots.duplicate()
	_field.silver.set_shader_parameter("count",sites.size())
	sites.resize(8)
	_field.silver.set_shader_parameter("sites",sites)


func touch() -> void:
	if seconds-_last_tap < 0.55 or not view is SpecView: return
	var at := (view as SpecView)._press
	if at == Vector2.ZERO: at = view.size*0.5
	var p := point(view,at/view.size)
	if p.y < 48.0 or p.y > rim-5.0: return
	_last_tap = seconds
	var slot := _touch_id % 2
	# Hold the projection at press time so that the clean patch turns
	# with the facets. The water is free to slide on the stationary pane.
	var mask := cam.get_camera_projection()*Projection(cam.get_camera_transform().affine_inverse()*stone.global_transform)
	_field.ice.set_shader_parameter("shot_a" if slot == 0 else "shot_b",mask)
	_marks[slot] = Vector3(p.x,p.y,seconds)
	_returns[slot] = Vector3(p.x,p.y,-10.0)
	_water.finger(p,Vector2(width,rim),_touch_id)
	_touch_id += 1
	_sound(THAW,-12.0,1.08 if slot == 0 else 0.91)
	_haptic(12)


func _warmth(i: int, top: Vector2) -> void:
	var mark := _marks[i]
	var age := seconds-mark.z
	var rad := 82.0*smoothstep(0.0,0.42,age)*(1.0-smoothstep(2.94,3.54,age))
	var heat := Vector4(mark.x,mark.y,rad*0.49,rad)
	var key := "heat_a" if i == 0 else "heat_b"
	_field.silver.set_shader_parameter(key,heat)
	_field.ice.set_shader_parameter(key,Vector4(mark.x-top.x,mark.y-top.y,heat.z,heat.w))
	var seed_point := _returns[i]
	var elapsed := seconds-seed_point.z if seed_point.z >= mark.z else -1.0
	var follow := Vector4(seed_point.x,seed_point.y,elapsed,age)
	key = "return_a" if i == 0 else "return_b"
	_field.silver.set_shader_parameter(key,follow)
	_field.ice.set_shader_parameter(key,Vector4(follow.x-top.x,follow.y-top.y,elapsed,age))


func _edge() -> void:
	_layout = Vector3(width,card.size.y,_rim_line)
	_focus = project(source).clamp(Vector2(width*0.17,69),Vector2(width*0.83,_rim_line*0.8))
	var mat := _field.silver
	mat.set_shader_parameter("focus",_focus)
	mat.set_shader_parameter("frame",Vector4(width,card.size.y,Reveal.CARD_R,_rim_line))
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed+_cycle*37
	var west := posmod(_seed+_cycle,3)
	var east := posmod(west+1+(_cycle%2),3)
	mat.set_shader_parameter("banks",Vector4(west,east,rng.randf_range(0.85,1.06),rng.randf_range(0.89,1.06)))
	mat.set_shader_parameter("wind",Vector2.from_angle(rng.randf_range(-0.49,0.44)))
	mat.set_shader_parameter("reverse",float(_cycle%2))


# The optional specimen labels appear over the pane. Their layout is
# stationary for the lifetime of a callout, including its closing animation.
func _captions() -> void:
	var active := is_instance_valid(_labels) and _labels.is_processing()
	if active == _captioned: return
	_captioned = active
	var boxes := PackedVector4Array()
	if active:
		for item in _labels.items:
			var label := item.label as Label
			var center := point(label)
			boxes.append(Vector4(center.x,center.y,0.5*label.size.x+3.0,0.5*label.size.y+4.0))
			if boxes.size() == 8: break
	var n := boxes.size()
	boxes.resize(8)
	for mat: ShaderMaterial in [_field.silver,_water.material]:
		mat.set_shader_parameter("label_count",n)
		mat.set_shader_parameter("labels",boxes)


func advance(dt: float) -> void:
	var previous := _phase
	_phase = fposmod(seconds+LEAD,PERIOD)-LEAD
	var lap := floori((seconds+LEAD)/PERIOD)
	_rim_line = rim-Reveal.CARD_PAD
	if lap != _cycle:
		_cycle = lap
		previous = -LEAD
		_roots.clear()
		_send_roots()
		_edge()
	elif not _layout.is_equal_approx(Vector3(width,card.size.y,_rim_line)):
		_edge()
	if not _active() or Save.d.get("mute",false): _silence()
	if previous < 0.29 and _phase >= 0.29:
		_sound(SNAP,-6.5,1.24+0.06*sin(lap*1.35))
		_haptic(18)
	if previous < 0.48 and _phase >= 0.48:
		_sound(GROW,-11.5,0.97+0.061*sin(lap*1.56))
	if previous < 8.04 and _phase >= 8.04:
		_water.thaw(Vector2(width,_rim_line),project(source),seconds+PERIOD-_phase)
		_sound(THAW,-14.5,0.88)
	inner.visible = (_phase >= 0.0 and _phase < 11.83) or seconds-_last_tap < 3.6
	_field.ice.set_shader_parameter("from_world",stone.global_transform.affine_inverse())
	_field.ice.set_shader_parameter("window",view.size)
	_field.ice.set_shader_parameter("phase",_phase)
	_field.silver.set_shader_parameter("phase",_phase)
	_captions()
	_field.silver.set_shader_parameter("turn",stone.global_basis.z)
	var top := point(view,Vector2.ZERO)
	for i in 2: _warmth(i,top)
	_water.step(seconds,dt,_rim_line+1.6,card.size.y)
	if _water.visible:
		_buffer.rect = _water.area.grow(28.0)
		_buffer.copy_mode = BackBufferCopy.COPY_MODE_RECT
	else:
		_buffer.copy_mode = BackBufferCopy.COPY_MODE_DISABLED
	while not _blooms.is_empty() and seconds-_blooms[0].start > 4.1:
		_blooms.pop_front()


func _quad(p: Vector2, r: Vector2, mode: float, alpha := 1.0) -> void:
	var lo := p-r
	var hi := p+r
	draw_primitive(PackedVector2Array([lo, Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]),
		PackedColorArray([Color(1.0,1.0,1.0,alpha)]),
		PackedVector2Array([Vector2(mode,0), Vector2(mode+1,0), Vector2(mode+1,1), Vector2(mode,1)]))


func paint() -> void:
	if (_phase > -1.17 and _phase < 12.35) or seconds-_last_tap < 3.6:
		_quad(card.size*0.5,card.size*0.5,0.0)
	for bloom in _blooms:
		var age := seconds-bloom.start
		var strength := pulse(age,0.16,0.46,0.96,2.1) if bloom.contact else pulse(age,0.21,0.67,1.44,3.75)
		if strength < 0.001: continue
		var a := bloom.axis
		var b := a.orthogonal()
		var p := bloom.p
		draw_primitive(PackedVector2Array([p-a+b,p+a+b,p+a-b,p-a-b]),
			PackedColorArray([Color(minf(1.0,age/1.5),float(bloom.contact),0.0,strength)]),
			PackedVector2Array([Vector2(2,0),Vector2(3,0),Vector2(3,1),Vector2(2,1)]))
	var cold := pulse(_phase,0.06,0.36,0.51,1.04)
	if cold > 0.01:
		_quad(project(source),Vector2.ONE*30.0,4.0,cold)
