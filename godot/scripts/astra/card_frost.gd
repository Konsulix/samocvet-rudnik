# Dendrites are frozen in specimen coordinates. The silver case catches
# the advancing cold front, then grows individual plumes into the window.
extends "res://scripts/astra/legend_stage.gd"

const Water := preload("res://scripts/astra/rime_water.gd")
const PERIOD := 13.2
const TRIANGLES := 68000 # Includes the host under a 51k-triangle native gold specimen.
const MAX_SURFACES := 12
const MARGIN := 34.0
const SILL := Reveal.CARD_PAD
enum { GROW, SNAP, THAW, DRIP }
var _field := Field.new()
var _seed := 0
var _parts: Array[MeshInstance3D] = []
var _triangles := 0
var _voices: Array[AudioStreamPlayer] = []
var _water: Array[Water] = []
var _buffer: BackBufferCopy
var _next := 0
var _last_tap := -10.0
var _last_drop := -10.0
var _marks := [Vector3(0,0,-10), Vector3(0,0,-10)]
var _plumes: Array[Plume] = []
var _layout := Vector3.ZERO
var _cycle := -1
var _phase := 0.0
var _focus := Vector2.ZERO
var _rim_line := 0.0
var _side_bloom := Vector2.ZERO


class Field:
	var ice := ShaderMaterial.new()
	var silver := ShaderMaterial.new()
	var water: Shader
	var sounds: Array[AudioStream] = []

	func read() -> void:
		var chip: Texture2D = load("res://assets/astra/rime_crystals.png")
		ice.shader = load("res://shaders/astra_rime_surface.gdshader")
		ice.render_priority = 80
		ice.set_shader_parameter("crystal_map", chip)
		silver.shader = load("res://shaders/astra_rime_case.gdshader")
		silver.set_shader_parameter("crystal_map", chip)
		silver.set_shader_parameter("plume_map", load("res://assets/astra/rime_plumes.png"))
		silver.set_shader_parameter("metal", Reveal.CARD_PAD)
		water = load("res://shaders/astra_rime_water.gdshader")
		for effect in ["freeze", "crackle", "thaw", "bead"]:
			sounds.append(load("res://assets/audio/astra/rime_%s.wav" % effect))


class Plume:
	var points: PackedVector2Array
	var tex: PackedVector2Array
	var data: PackedColorArray
	var root: Vector2
	var tip: Vector2
	var born: float
	var duration: float

	func _init(p: Vector2, axis: Vector2, side: float, index: int, start: float, strength: float) -> void:
		root = p
		tip = p + axis
		born = start
		duration = 0.43 + axis.length() * 0.009
		var cross := axis.orthogonal() * side * 0.5
		points = PackedVector2Array([tip-cross, tip+cross, p+cross, p-cross])
		var uv := Vector2(2.0 + 0.5 * (index % 2), 0.5 * (index >> 1))
		tex = PackedVector2Array([uv, uv+Vector2(0.5,0), uv+Vector2(0.5,0.5), uv+Vector2(0,0.5)])
		data = PackedColorArray([Color(born / 6.0, duration / 3.0, 0.0, strength)])


static func attach(ctx: Dictionary) -> void:
	var effect = load("res://scripts/astra/card_frost.gd").new()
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
			_field.ice.set_shader_parameter("from_world", stone.global_transform.affine_inverse())
			for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
				if not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
				if part.has_meta("gene") or part.get_aabb().size.length() < 0.075 * reach: continue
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
			for i in 2:
				var patch := Water.new()
				add_child(patch)
				patch.setup(_field.water)
				_water.append(patch)
		3:
			_coat(6, MAX_SURFACES)
			_parts.clear()
			for clip in _field.sounds:
				var player := AudioStreamPlayer.new()
				player.stream = clip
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


func _audible() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion() and not Save.d.get("mute", false)


func _sound(index: int, level: float, ratio: float) -> void:
	if not _audible(): return
	var voice := _voices[index]
	if voice.playing: return
	voice.volume_db = level
	voice.pitch_scale = ratio
	voice.play(0.13 if index == THAW and _next == 1 else 0.0)


func touch() -> void:
	if seconds - _last_tap < 0.56 or not view is SpecView: return
	# SpecView has already rejected drags, double taps and pinches. Retain
	# the camera at the time of this press, not the current mouse position.
	var at := (view as SpecView)._press
	if at == Vector2.ZERO: at = view.size * 0.5
	var p := point(view, at / view.size)
	if p.y < 48.0 or p.y > rim - 7.0: return
	_last_tap = seconds
	var mask := cam.get_camera_projection() * Projection(cam.get_camera_transform().affine_inverse() * stone.global_transform)
	_field.ice.set_shader_parameter("shot_a" if _next == 0 else "shot_b", mask)
	_marks[_next] = Vector3(p.x, p.y, seconds)
	var factor := 0.65 + 0.35 * pulse(_phase, 0.15, 2.4, 9.0, 11.6)
	_thaw(p, factor)


func _thaw(p: Vector2, factor: float, natural := false) -> void:
	p.x = clampf(p.x, 33.0, width - 33.0)
	p.y = clampf(p.y, 63.0, maxf(63.0, rim - 52.0))
	_water[_next].condense(p, factor, 1.0 if _next == 0 else -1.0)
	if not natural:
		_sound(THAW, -11.2 if _next == 0 else -13.1, 1.09 if _next == 0 else 0.84)
	_next = 1 - _next


func _warmth(i: int) -> void:
	var mark: Vector3 = _marks[i]
	var age := seconds - mark.z
	var rad := 77.0 * pulse(age, 0.0, 0.47, 1.11, 2.9)
	var heat := Vector4(mark.x,mark.y,rad*0.68,rad)
	var key := "heat_a" if i == 0 else "heat_b"
	_field.silver.set_shader_parameter(key, heat)
	var top := point(view, Vector2.ZERO)
	_field.ice.set_shader_parameter(key, Vector4(mark.x-top.x, mark.y-top.y, heat.z, heat.w))


func _liquid(dt: float) -> void:
	var clip := Rect2()
	for patch in _water:
		if patch.step(dt, _rim_line+1.6) and seconds - _last_drop >= 0.46:
			_last_drop = seconds
			_sound(DRIP, -13.0 - 3.2 * smoothstep(7.5, 10.1, _phase), 1.04 + 0.18 * sin(seconds*2.7))
		if patch.visible:
			clip = patch.area if not clip.has_area() else clip.merge(patch.area)
	if clip.has_area():
		_buffer.rect = clip.grow(18.0)
		_buffer.copy_mode = BackBufferCopy.COPY_MODE_RECT
	else:
		_buffer.copy_mode = BackBufferCopy.COPY_MODE_DISABLED

# Pin the propagation to the first point of contact. The frame stays still
# as the player turns the specimen. Regenerate only for a new cycle or layout.
func _branch(p: Vector2, axis: Vector2, side: float, intensity: float, jitter := 0.0) -> void:
	var start := 1.49 + ((p - _focus) * Vector2(1.0,1.05)).length() * 0.0059 + jitter
	var variant := posmod(_seed + 3 * _plumes.size() + _cycle, 4)
	_plumes.append(Plume.new(p, axis, side, variant, start, intensity))


func _edge() -> void:
	_plumes.clear()
	_layout = Vector3(width,card.size.y,_rim_line)
	_focus = project(source)
	_focus.x = clampf(_focus.x, width * 0.22, width * 0.78)
	_focus.y = clampf(_focus.y, 74.0, maxf(74.0,_rim_line * 0.72))
	_field.silver.set_shader_parameter("focus", _focus)
	_field.silver.set_shader_parameter("frame", Vector4(width,card.size.y,Reveal.CARD_R,_rim_line))
	var k := minf(1.0, _rim_line / 364.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + _cycle * 37
	var wind := 1.0 if rng.randf() > 0.5 else -1.0
	for s in [1.0, -1.0]:
		var sign_x := float(s)
		var x := 3.5 if s > 0 else width - 3.5
		var d := sign_x * 6.0
		var tall := rng.randf_range(0.96,1.08) if sign_x == wind else rng.randf_range(0.67,0.84)
		_branch(Vector2(x+d,12), Vector2(rng.randf_range(22,46)*sign_x,112*k/tall), sign_x*0.91, 0.89)
		_branch(Vector2(x,46), Vector2(19.0*sign_x,72*k), -sign_x, 0.74, 0.21)
		var curl := Vector2(rng.randf_range(68,99)*sign_x,-rng.randf_range(123,158)*k)*tall
		_branch(Vector2(x+d,_rim_line-rng.randf_range(4,17)), curl, -sign_x*0.98, 0.93)
		_branch(Vector2(x+d,_rim_line-24.0), Vector2(22*sign_x,-105*k)*tall, sign_x, 0.85)
		_branch(Vector2(x+d,card.size.y-11.0), Vector2(rng.randf_range(57,83)*sign_x,-rng.randf_range(19,45)), sign_x*0.9, 0.70)
		# Clusters shear in a common direction. Leave dark pockets between
		# them and vary both the silhouette and delays from stone to stone.
		for j in 7:
			var u := (float(j)+rng.randf_range(0.10,0.93))/7.0
			var y := 47.0 + u*(_rim_line-75.0)
			var slant := rng.randf_range(32,94) * (1.0 if u < 0.48 else -1.0)
			var inward := rng.randf_range(24,60) * (1.25 if j == 4 else 0.83)
			_branch(Vector2(x,y), Vector2(sign_x*inward, slant)*k, sign_x, rng.randf_range(0.68,0.95), rng.randf()*0.28)
			if j == 4 and sign_x > 0.0:
				_side_bloom = Vector2(x, y) + Vector2(inward, slant) * k * 0.64
		for j in 4:
			var y := lerpf(_rim_line+42,card.size.y-7,(float(j)+rng.randf())/4.0)
			_branch(Vector2(x,y), Vector2(rng.randf_range(8,19)*sign_x,-rng.randf_range(27,58)), sign_x, 0.54)
	for i in 7:
		var x := (i+rng.randf_range(0.17,0.84))*width/7.0
		_branch(Vector2(x,3.8), Vector2(wind*rng.randf_range(34,68),rng.randf_range(6,23)), -wind, 0.71)
		_branch(Vector2(width-x,card.size.y-3.0), Vector2(-wind*rng.randf_range(29,55),-rng.randf_range(6,20)), wind, 0.54)
		var toward := 1.0 if x < width*0.5 else -1.0
		var reach_x := rng.randf_range(36,84)
		var rise := rng.randf_range(13,42) * (0.73 if absf(x-width*0.5)<60 else 1.0)
		_branch(Vector2(x,_rim_line+1.5), Vector2(reach_x*toward,-rise), -toward*0.81, rng.randf_range(0.68,0.86))


func advance(dt: float) -> void:
	var previous := _phase
	_phase = fposmod(seconds, PERIOD)
	var lap := floori(seconds/PERIOD)
	var reset := lap != _cycle
	_cycle = lap
	_rim_line = rim - SILL
	if reset or _layout != Vector3(width,card.size.y,_rim_line):
		_edge()
	if reset: previous = 0.0
	if not _audible():
		for voice in _voices:
			if voice.playing: voice.stop()
	if previous < 0.35 and _phase >= 0.35:
		_sound(GROW, -7.3 - minf(3.0, float(lap)*2.0), 1.0 + 0.061 * sin(lap*1.56))
	if previous < 3.12 and _phase >= 3.12:
		_sound(SNAP, -10.7, 0.92 + 0.1 * cos(lap*3.0))
	if seconds - _last_tap > 1.5:
		if previous < 8.82 and _phase >= 8.82:
			_thaw(project(source) + Vector2(8,6), 0.82, true)
		if previous < 9.69 and _phase >= 9.69:
			_thaw(_side_bloom, 0.65, true)
	inner.visible = _phase < 11.83
	_field.ice.set_shader_parameter("from_world", stone.global_transform.affine_inverse())
	_field.ice.set_shader_parameter("window", view.size)
	_field.ice.set_shader_parameter("phase", _phase)
	_field.silver.set_shader_parameter("phase", _phase)
	for i in 2:
		_warmth(i)
	_liquid(dt)


func _quad(p: Vector2, r: Vector2, mode: float, alpha := 1.0) -> void:
	var lo := p-r
	var hi := p+r
	draw_primitive(PackedVector2Array([lo, Vector2(hi.x,lo.y),hi,Vector2(lo.x,hi.y)]),
		PackedColorArray([Color(1.0,1.0,1.0,alpha)]),
		PackedVector2Array([Vector2(mode,0), Vector2(mode+1,0), Vector2(mode+1,1), Vector2(mode,1)]))


func _metal() -> void:
	var half := card.size * 0.5
	var mid := 0.5 * (MARGIN-8.0)
	var strip := 0.5 * (MARGIN+8.0)
	for y in [mid, card.size.y-mid]:
		_quad(Vector2(half.x,y),Vector2(half.x+8,strip),0.0)
	for x in [mid, width-mid]:
		_quad(Vector2(x,half.y),Vector2(strip,half.y-MARGIN),0.0)
	_quad(Vector2(half.x,_rim_line + 2.5),Vector2(half.x-MARGIN,33.0),0.0)


func _shine(p: Vector2, extent: float, strength: float) -> void:
	if strength > 0.01 and p.y > 44.0 and p.y < _rim_line+6.0:
		_quad(p, Vector2.ONE*extent, 4.0, strength)


func paint() -> void:
	if _phase < 0.04 or _phase >= 12.35: return
	if _phase > 1.5:
		_metal()
		for frond in _plumes:
			if frond.born <= _phase:
				draw_primitive(frond.points,frond.data,frond.tex)
			var t := (_phase-frond.born)/frond.duration
			if t > 0.0 and t < 0.84:
				_shine(frond.root.lerp(frond.tip,t),17.0,0.72*pulse(t,0.0,0.22,0.54,0.84))
	var cold := pulse(_phase,0.08,0.42,0.59,1.71)
	if cold > 0.01:
		_shine(project(source), 36.0, cold * 0.85)
	# Chips detach from the cold front as it travels over the specimen.
	if _phase < 3.45:
		for i in 38:
			var k := float(i)
			var t := (_phase - 0.35 - 0.024*k) * (0.68 + 0.16*cos(1.71*k))
			if t <= 0.0 or t >= 1.0: continue
			var p := _focus + Vector2.from_angle(2.4*k) * (27.0 + t*(117.0+38.0*cos(k)))
			p.y += 99.0 * t*t
			if p.x < 8.0 or p.x > width-8.0: continue
			_shine(p, 3.1 + 1.8*cos(3.68*k), pulse(t,0.0,0.18,0.53,1.0))
