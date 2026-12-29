# A captive discharge turns the brass frame and the price into a spark gap.
extends "res://scripts/astra/legend_stage.gd"

const PERIOD := 7.4
const IMPACT := 1.0
const RETURN := 1.32
const CATCH := 2.0
const LEAP := 3.68
const ECHO := 5.26

# Additional discharges in the gaps between the main contacts. Each row
# records start time, point on the specimen, side and height on the brass
# (negative = entry side), and strength. Mirror the whole field each lap.
enum { CROWN, SHOULDER, BED }
const CASCADE := [
	Vector4(0.52, CROWN, 0.27, 0.43),
	Vector4(0.71, BED, -0.69, 0.39),
	Vector4(0.97, CROWN, 0.246, 0.85),
	Vector4(1.03, BED, 0.735, 0.80),
	Vector4(1.11, SHOULDER, -0.616, 0.74),
	Vector4(1.28, BED, -0.78, 0.94),
	Vector4(1.34, CROWN, -0.255, 0.83),
	Vector4(1.43, BED, 0.81, 0.87),
	Vector4(1.62, SHOULDER, -0.64, 0.63),
	Vector4(CATCH, BED, -0.883, 0.86),
	Vector4(2.28, SHOULDER, 0.56, 0.5),
	Vector4(2.76, CROWN, -0.35, 0.85),
	Vector4(2.84, BED, 0.62, 0.89),
	Vector4(2.93, BED, -0.84, 0.74),
	Vector4(3.62, BED, -0.91, 0.94),
	Vector4(LEAP, SHOULDER, 0.68, 0.80),
	Vector4(3.82, CROWN, -0.42, 0.73),
	Vector4(4.05, CROWN, 0.27, 0.61),
	Vector4(ECHO, CROWN, -0.33, 0.96),
	Vector4(5.33, BED, 0.73, 0.85),
	Vector4(5.46, SHOULDER, 0.26, 0.70),
	Vector4(5.55, BED, -0.66, 0.56),
	# At the loudest stroke, bridge both rails at once.
	Vector4(IMPACT + 0.026, BED, -0.86, 0.76),
	Vector4(IMPACT + 0.112, SHOULDER, 0.53, 0.79),
]

# (ours, 24.12, the user: several colours of lightning; blue is hers, to the number.) ion_a, ion_b: the corona, near and
# far; edge: its outer fringe; wire: the hot thread; deep, mid, glow: the spine in the crystal; name_t, price_t, btn_t: what
# the current does to the title, the price and the buttons
const TONES := {
	blue = {ion_a = Vector3(0.045, 0.75, 1.0), ion_b = Vector3(0.51, 0.085, 1.0), edge = Vector3(0.32, 0.013, 1.0), wire = Vector3(0.83, 0.99, 1.0),
		deep = Vector3(0.028, 0.002, 0.55), mid = Vector3(0.04, 0.50, 1.0), core = Vector3(0.85, 1.0, 1.0), glow = Vector3(0.46, 0.89, 1.0),
		name_t = Color(0.46, 1.13, 1.98), price_t = Color(0.79, 1.71, 3.9), btn_t = Color(0.89, 1.39, 2.14)},
	violet = {ion_a = Vector3(0.72, 0.22, 1.0), ion_b = Vector3(1.0, 0.10, 0.72), edge = Vector3(0.42, 0.0, 0.95), wire = Vector3(0.98, 0.90, 1.0),
		deep = Vector3(0.16, 0.0, 0.50), mid = Vector3(0.55, 0.08, 1.0), core = Vector3(1.0, 0.90, 1.0), glow = Vector3(0.82, 0.50, 1.0),
		name_t = Color(1.35, 0.62, 1.95), price_t = Color(1.5, 0.95, 3.9), btn_t = Color(1.6, 1.1, 2.1)},
	green = {ion_a = Vector3(0.08, 1.0, 0.42), ion_b = Vector3(0.02, 0.72, 0.85), edge = Vector3(0.0, 0.55, 0.25), wire = Vector3(0.90, 1.0, 0.92),
		deep = Vector3(0.0, 0.16, 0.07), mid = Vector3(0.03, 0.85, 0.25), core = Vector3(0.90, 1.0, 0.92), glow = Vector3(0.40, 1.0, 0.60),
		name_t = Color(0.5, 1.9, 0.85), price_t = Color(0.55, 2.2, 1.4), btn_t = Color(0.9, 2.1, 1.2)},
	red = {ion_a = Vector3(1.0, 0.16, 0.10), ion_b = Vector3(1.0, 0.04, 0.45), edge = Vector3(0.75, 0.0, 0.12), wire = Vector3(1.0, 0.92, 0.86),
		deep = Vector3(0.40, 0.0, 0.03), mid = Vector3(1.0, 0.05, 0.03), core = Vector3(1.0, 0.92, 0.86), glow = Vector3(1.0, 0.42, 0.34),
		name_t = Color(1.95, 0.55, 0.5), price_t = Color(2.2, 1.15, 1.6), btn_t = Color(2.2, 1.0, 0.95)},
	gold = {ion_a = Vector3(1.0, 0.66, 0.10), ion_b = Vector3(1.0, 0.26, 0.04), edge = Vector3(0.85, 0.25, 0.0), wire = Vector3(1.0, 0.98, 0.86),
		deep = Vector3(0.35, 0.07, 0.0), mid = Vector3(1.0, 0.42, 0.03), core = Vector3(1.0, 0.98, 0.86), glow = Vector3(1.0, 0.80, 0.40),
		name_t = Color(1.9, 1.3, 0.45), price_t = Color(1.9, 1.6, 0.7), btn_t = Color(2.1, 1.6, 0.9)},
}
var _tone: Dictionary = TONES.blue
var _paths := Geometry.new()
var _plasma: ShaderMaterial
var _flash: ShaderMaterial
var _channels: Array[ArrayMesh] = []
var _arcs: Array[ArrayMesh] = []
var _bounce: ShaderMaterial
var _facets: Node3D
var _thunder: AudioStreamPlayer
var _crackle: AudioStreamPlayer
var _seed := 0
var _tap_age := 10.0
var _last_sound := -10.0
var _time := 0.0
var _lap := 0
var _touch := 0.0
var _stress := 0.0
var _strike := 0.0
var _return := 0.0
var _grab := 0.0
var _jump := 0.0
var _catch := 0.0
var _entry := Vector2.ZERO
var _sink := Vector2.ZERO
var _hot := Vector2.ZERO
var _crown: Vector3
var _shoulder: Vector3
var _base_pos := Vector2.ZERO
var _crown_pos := Vector2.ZERO
var _branch_pos := Vector2.ZERO
var _bursts := PackedVector4Array()
var _upper := 0.0
var _lower := 0.0
var _upper_x := 0.0
var _lower_x := 0.0
var _caption: Label
var _gap := 29.0


static func attach(ctx: Dictionary) -> void:
	var effect = load("res://scripts/astra/card_lightning.gd").new()
	effect._tone = TONES[tone_of(ctx.data)]
	effect._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	effect.install(ctx, "lightning")


# the stone's own colour, for good: the one it was given (`bolt`), else by its seed
static func tone_of(s: Dictionary) -> String:
	var own := String(s.get("bolt", ""))
	return own if TONES.has(own) else String(TONES.keys()[posmod(hash("bolt%d" % int(s.get("astra_seed", s.get("seed", 0)))), TONES.size())])


func setup_job() -> Callable:
	return _paths.generate.bind("res://scripts/astra/legend_lightning_mesh.gd",
		[heart, source, bounds, tips.duplicate(), _seed])


func prepare(step: int) -> void:
	if step == 1:
		_plasma = _paths.result.plasma
		for k in ["deep", "mid", "core", "glow"]:
			_plasma.set_shader_parameter("tone_" + k, _tone[k])
		var filaments := MeshInstance3D.new()
		filaments.mesh = _paths.result.core
		filaments.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		filaments.extra_cull_margin = 0.11 * reach
		inner.add_child(filaments)
	elif step == 2:
		_flash = _paths.result.flash
		for k in ["ion_a", "ion_b", "edge", "wire"]:
			_flash.set_shader_parameter("tone_" + k, _tone[k])
		_channels = _paths.result.channels
		_arcs = _paths.result.arcs
		material = _flash
		_reflectors()
		_crown = source
		_shoulder = heart.lerp(source, 0.41)
		for p in tips:
			if p.y > _crown.y:
				_crown = p
			if p.y > heart.y and p.y < source.y and absf(p.x - heart.x) > absf(_shoulder.x - heart.x):
				_shoulder = p
		_crown = source.lerp(_crown, 0.64)
	else:
		_thunder = AudioStreamPlayer.new()
		_crackle = AudioStreamPlayer.new()
		add_child(_thunder)
		add_child(_crackle)
		# The caption can be localised and the number can have more digits.
		var centre := point(price)
		for node in info.find_children("*", "Label", true, false):
			var rel := centre - point(node)
			if absf(rel.x) < 14.0 and rel.y > 4.0 and rel.y < 34.0:
				_caption = node as Label
				break
		var font := price.get_theme_font("font")
		_gap = clampf(10.0 + font.get_string_size(price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, price.get_theme_font_size("font_size")).x * 0.71, 23.0, 49.0)


# Reuse large stone surfaces, with a small triangle budget for the extra
# pass. Everything belongs to this card and disappears with LegendStage.
func _reflectors() -> void:
	_bounce = _paths.result.bounce
	_bounce.set_shader_parameter("tint", _tone.mid)
	_facets = Node3D.new()
	_facets.visible = false
	inner.add_child(_facets)
	var local := stone.global_transform.affine_inverse()
	var budget := 40000
	for item: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not item.visible or inner.is_ancestor_of(item) or not item.mesh is ArrayMesh:
			continue
		var xf := local * item.global_transform
		var box := xf * item.get_aabb()
		if box.size.length() < 0.43 * reach or box.size.y < 0.18 * bounds.size.y:
			continue
		var shape := item.mesh as ArrayMesh
		var cost := 0
		for i in shape.get_surface_count():
			cost += ceili(maxi(shape.surface_get_array_index_len(i), shape.surface_get_array_len(i)) / 3.0)
		if cost > budget:
			continue
		budget -= cost
		var lit := MeshInstance3D.new()
		lit.mesh = shape
		lit.transform = xf
		lit.material_override = _bounce
		lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_facets.add_child(lit)
		if _facets.get_child_count() == 4:
			break


# The drawing and both reflected lights use the same timed contacts.
# The list holds only the few branches that can contribute this frame.
func _cascade(t: float) -> void:
	_bursts.clear()
	_upper = maxf(_touch, maxf(_strike, _return))
	_upper_x = _entry.x if _strike > _return else _sink.x
	_lower = _catch
	_lower_x = point(price).x if _catch > 0.0 else width * 0.5
	for i in CASCADE.size():
		var arc: Vector4 = CASCADE[i]
		var age := t - arc.x
		if age < -0.126 or age > 0.57:
			continue
		var strength := arc.w * _stroke(age * 1.18)
		if strength < 0.024:
			continue
		var x := _entry.x if arc.z < 0.0 else _sink.x
		var y := (absf(arc.z) + 0.043 * sin(_lap * (2.37 + i))) * rim
		_bursts.append(Vector4(i, age, strength, y))
		if int(arc.y) == CROWN:
			if strength > _upper:
				_upper = strength
				_upper_x = x
		elif strength > _lower:
			_lower = strength
			_lower_x = x


func _illuminate() -> void:
	_facets.visible = maxf(_upper, _lower) > 0.035
	if not _facets.visible:
		return
	var span := reach * stone.global_basis.x.length()
	var top := cam.to_local(stone.to_global(source))
	var base := cam.to_local(stone.to_global(heart))
	top += Vector3(signf(_upper_x - _hot.x), 0.28, 0.62) * span * 0.17
	base += Vector3(signf(_lower_x - _base_pos.x), -0.08, 0.68) * span * 0.17
	_bounce.set_shader_parameter("light_view", top)
	_bounce.set_shader_parameter("lower_view", base)
	_bounce.set_shader_parameter("span", span)
	_bounce.set_shader_parameter("energy", 0.96 * _upper)
	_bounce.set_shader_parameter("lower_energy", 0.89 * _lower)


func touch() -> void:
	if _tap_age < 0.45:
		return
	_tap_age = 0.0
	if _time >= 4.9 or _time < 0.68:
		_time = 0.68
		_lap += 1
	# A touch during the discharge should not stack crackles on its own cues.
	if seconds - _last_sound > 0.95 and (_time < 0.8 or _time > 4.6):
		_sound("card_arc")


func _audible() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion() and not Save.d.get("mute", false)


# Keep the seven-second thunder roll on the card. Closing it cuts the
# tail, and a new strike cannot pile a second roll on top of the first.
func _sound(cue: String, gain := 0.0) -> void:
	if not _audible():
		return
	var sample: Dictionary = Sfx.SAMPLES[cue]
	var takes: Array = sample.f
	var voice := _thunder if cue == "bolt_crack" else _crackle
	voice.stream = Sfx._sample(takes[randi() % takes.size()])
	voice.volume_db = float(sample.db) + gain
	voice.pitch_scale = float(sample.get("pitch", 1.0)) * randf_range(0.96, 1.04)
	voice.play()
	_last_sound = seconds


# A faint advancing leader, a short bright stroke, then one return stroke
# down the same channel. The diffuse light lasts longer than the white core.
static func _stroke(age: float) -> float:
	if age < 0.0:
		return 0.47 * smoothstep(-0.135, 0.0, age)
	if age > 0.8:
		return 0.0
	var energy := 0.74 * exp(-19.0 * age) + 0.34 * exp(-4.83 * age)
	if age >= 0.115:
		energy += 0.72 * exp(-10.2 * (age - 0.115))
	return energy


func advance(dt: float) -> void:
	if not _audible():
		if _thunder.playing:
			_thunder.stop()
		if _crackle.playing:
			_crackle.stop()
	var previous := _time
	_time += dt
	if _time >= PERIOD:
		_time -= PERIOD
		previous = 0.0
		_lap += 1
	var t := _time
	# Crossings on the effect clock, never timers or calls from paint().
	if previous < 0.36 and t >= 0.36:
		_sound("bolt_build")
	if previous < IMPACT and t >= IMPACT:
		_sound("bolt_crack")
	if previous < RETURN and t >= RETURN:
		_sound("frost_snap", -5.0)
	if previous < CATCH and t >= CATCH:
		_sound("bolt_price")
	if previous < LEAP and t >= LEAP:
		_sound("bolt_rim")
	if previous < ECHO and t >= ECHO:
		_sound("frost_snap", -6.5)
	_tap_age += dt
	_touch = _stroke(_tap_age * 1.6)
	_stress = pulse(t, 0.08, IMPACT, 1.06, 1.76)
	_strike = _stroke(t - IMPACT)
	_return = _stroke((t - RETURN) * 1.25)
	_grab = pulse(t, 1.86, 2.43, 3.07, 3.73)
	_catch = _stroke(t - CATCH) + 0.81 * _stroke((t - 2.82) * 1.22) + 0.28 * _grab
	_catch += 0.34 * _stroke((t - 2.4) * 1.6) + 0.38 * _stroke((t - 3.21) * 1.6)
	# The price's static swells with the current instead of buzzing at
	# full volume for as long as the number is off its plinth.
	if t >= CATCH and t < LEAP and _crackle.playing:
		_crackle.volume_db = float(Sfx.SAMPLES.bolt_price.db) + linear_to_db(0.24 + 0.76 * minf(1.0, _catch))
	_jump = _stroke((t - LEAP) * 0.91)
	_hot = project(source)
	var first_x := 3.5 if _lap % 2 == 0 else width - 3.5
	_entry = Vector2(first_x, rim * (0.34 + 0.08 * sin(_lap * 2.35)))
	_sink = Vector2(width - first_x, rim * (0.59 - 0.10 * cos(_lap * 2.1)))
	_base_pos = project(heart)
	_crown_pos = project(_crown)
	_branch_pos = project(_shoulder)
	_conduct(t)
	_cascade(t)
	var power := 0.15 + 0.083 * sin(4.4 * seconds) + 0.39 * _stress
	power += 0.79 * maxf(_upper, _lower) + 0.19 * minf(_upper, _lower)
	var wave := -1.0
	if t < IMPACT:
		wave = (t - 0.40) * 1.87
	elif t < 2.2:
		wave = 1.24 - (t - RETURN) * 2.0
	elif t < 4.7:
		wave = (t - 3.47) * 2.02
	else:
		wave = 1.0 - (t - ECHO) * 2.35
	_plasma.set_shader_parameter("front", wave)
	_plasma.set_shader_parameter("clock_s", seconds)
	_plasma.set_shader_parameter("charge", power)
	_flash.set_shader_parameter("clock_s", seconds)
	var title_bottom := point(title_label, Vector2(0.5, 1.0)).y
	var lo := global_transform * Vector2(3.0, title_bottom + 2.0)
	var hi := global_transform * Vector2(width - 3.0, rim)
	_flash.set_shader_parameter("field_bounds", Vector4(lo.x, lo.y, hi.x, hi.y))
	_illuminate()


func _conduct(t: float) -> void:
	var title := pulse(t, 0.98, 1.15, 1.49, 2.25)
	if title > 0.0:
		pose(title_label, Vector2(0.8 * cos(46.0 * t), -2.0) * title, Vector2.ONE * (1.0 + 0.024 * title), 0.009 * sin(33.0 * t) * title, Color.WHITE.lerp(_tone.name_t as Color, title))
	else:
		release(title_label)
	var kick := pulse(t, 1.56, 1.67, 1.71, 2.23)
	if kick > 0.0:
		pose(box, Vector2(0, 1.9 * cos(32.0 * (t - 1.65)) * kick))
	else:
		release(box)
	var flux := pulse(t, 1.67, 2.07, 3.44, 4.11)
	if _caption:
		var vanish := pulse(t, 1.7, 1.95, 3.67, 3.99)
		if vanish > 0.0:
			pose(_caption, Vector2(0, -6.0 * vanish), Vector2.ONE, 0.0, Color(1.0, 1.0, 1.0, 1.0 - vanish))
		else:
			release(_caption)
	if flux > 0.0:
		var recoil := 3.7 * sin(27.5 * (t - 3.73)) * pulse(t, 3.66, 3.76, 3.8, 4.11)
		var pull := Vector2((-11.0 + sin(9.0 * t) * 5.0) * _grab, (-86.0 + 4.0 * cos(9.0 * t)) * _grab + recoil)
		pose(price, pull, Vector2.ONE * (1.0 + 0.26 * _grab + 0.045 * flux), -0.072 * _grab, Color.WHITE.lerp(_tone.price_t as Color, flux), true)
	else:
		release(price)
	for i in mini(2, buttons.size()):
		var leap := pulse(t - i * 0.105, 3.41, 3.71, 3.94, 4.67)
		if leap > 0.0:
			var sign_x := 1.0 if i == 0 else -1.0
			pose(buttons[i], Vector2(sign_x * 2.0, -5.0 + 1.65 * cos(35.0 * t)) * leap, Vector2(1.0 - 0.032 * leap, 1.0 + 0.05 * leap), -sign_x * 0.035 * leap, Color.WHITE.lerp(_tone.btn_t as Color, leap))
		else:
			release(buttons[i])


# Color.r controls ribbon width, g clips the leader, b leaves each
# filament's ignition time intact and a scales the branch energy.
func _trace(a: Vector2, b: Vector2, mesh: ArrayMesh, power: float, radius: float, flat := 1.0, front := 1.0) -> void:
	var axis := b - a
	var distance := axis.length()
	if power <= 0.008 or distance < 3.0 or front <= 0.0:
		return
	var xf := Transform2D(axis, axis.orthogonal() * flat, a)
	draw_mesh(mesh, null, xf, Color(minf(radius / (distance * 0.3 * flat), 1.0), front, 1.0, minf(1.0, power)))


func _light(p: Vector2, x: Vector2, y: Vector2, power: float, violet := 0.23, spike := false, gold := 0.0) -> void:
	if power <= 0.005:
		return
	var u := 4.0 if spike else 2.0
	draw_primitive(PackedVector2Array([p-x-y, p+x-y, p+x+y, p-x+y]),
		PackedColorArray([Color(gold, violet, 0, power)]),
		PackedVector2Array([Vector2(u, 0), Vector2(u+1, 0), Vector2(u+1, 1), Vector2(u, 1)]))


func _spark(p: Vector2, r: float, power: float) -> void:
	if power < 0.009:
		return
	_light(p, Vector2(r, 0), Vector2(0, r), power, 0.34)
	_light(p, Vector2(r * 0.23, 0), Vector2(0, r * 0.21), power, 0.09, true)


# Draw short exposure streaks parallel to the instantaneous velocity.
func _spray(p: Vector2, age: float, inward: float) -> void:
	if age < 0.0 or age > 0.52:
		return
	for i in 14:
		var t := age - 0.009 * (i % 5)
		var life := 0.29 + 0.15 * sin(1.7 * i)
		if t <= 0.0 or t > life:
			continue
		var v := Vector2.from_angle(2.4 * i + _lap) * (129.0 + 74.0 * sin(i * 3.6))
		v.x = lerpf(v.x, absf(v.x) * inward, absf(inward) * 0.84)
		var pos := p + v * t + Vector2.DOWN * 164.0 * t * t
		var streak := (v + Vector2.DOWN * 328.0 * t) * 0.022
		_light(pos, streak, streak.orthogonal().normalized() * 1.25, 1.0 - smoothstep(0.13, 1.0, t / life), 0.19, true, 0.57 if i % 4 == 0 else 0.0)


func _hit(at: Vector2, age: float, power: float, id: int) -> void:
	if power < 0.008:
		return
	_trace(_hot, at, _channels[id], power, 11.6, 0.88, smoothstep(-0.135, 0.0, age))
	if age < 0.0:
		return
	_spark(at, 72.0, power)
	_light(at, Vector2(23, 0), Vector2(0, 106), power, 0.09)
	_trace(at, at - Vector2(0.0, 68.0), _arcs[id % 4], power * 0.68, 6.0, 0.43)
	_spray(at, age, 1.0 if at.x < width * 0.5 else -1.0)


func _forks() -> void:
	for burst in _bursts:
		var i := int(burst.x)
		var arc: Vector4 = CASCADE[i]
		var start := _base_pos
		if int(arc.y) == CROWN:
			start = _crown_pos
		elif int(arc.y) == SHOULDER:
			start = _branch_pos
		var at := Vector2(_entry.x if arc.z < 0.0 else _sink.x, burst.w)
		var power := burst.z
		var id := (i * 3 + _lap + 1) % _channels.size()
		var flat := 0.66 if int(arc.y) == CROWN else 0.89
		_trace(start, at, _channels[id], power, 8.3 + arc.w, flat, smoothstep(-0.115, 0.0, burst.y))
		if int(arc.y) != BED:
			var root := _hot if int(arc.y) == CROWN else _base_pos
			_trace(root, start, _arcs[id % 4], power * 0.89, 5.35, 0.54)
		_spark(start, 37.0, 0.71 * power)
		if burst.y >= 0.0:
			_spark(at, 52.0, power)
			_light(at, Vector2(11, 0), Vector2(0, 73), power * 0.92, 0.05)
			_light(at, Vector2(29, -1), Vector2(0.065, 1.1), power * 0.83, 0.14, true)


# Only the moving front and the part of the frame just behind it glow.
func _run(a: Vector2, b: Vector2, age: float, duration: float, id: int) -> void:
	if age < 0.0 or age > duration + 0.38:
		return
	var front := a.lerp(b, minf(1.0, age / duration))
	var back := a.lerp(b, clampf((age - 0.24) / duration, 0.0, 1.0))
	var wake := front - back
	var power := 0.69 * (1.0 - smoothstep(duration, duration + 0.38, age))
	if wake.length_squared() > 5.0:
		_light(back.lerp(front, 0.5), wake * 1.38, wake.orthogonal().normalized() * 23.0, power)
		_trace(back, front, _arcs[id], power, 6.0, 0.48)
	_spark(front, 38.0, power)


func _price_arc(core: Vector2, right: Vector2) -> void:
	if _catch < 0.01:
		return
	var target := point(price)
	var pad := Vector2(_gap, 0.0)
	var i := (_lap + (4 if _time < 2.64 else 5)) % _channels.size()
	_trace(core, target - pad, _channels[i], _catch, 9.5)
	_trace(target + pad, right, _arcs[2], _catch, 7.0)
	_light(target, Vector2(76, 0), Vector2(0, 43), 0.31 * _grab + 0.35 * _catch, 0.46)
	_spark(target - pad, 31.0, _catch)
	_spark(target + pad, 32.0, _catch)


func _buttons(age: float) -> void:
	if buttons.size() < 2 or age < -0.32 or age > 0.96:
		return
	var near_l := point(buttons[0], Vector2(0.97, 0.5))
	var near_r := point(buttons[1], Vector2(0.03, 0.5))
	_trace(near_l, near_r, _arcs[1], _jump, 6.5)
	_spark(near_l, 38.0, _jump)
	_spark(near_r, 36.0, _jump)
	var ground := Vector2(width * 0.55, card.size.y - 2.5)
	for i in 2:
		var x := 3.5 if i == 0 else width - 3.5
		var contact := point(buttons[i], Vector2(0.04 if i == 0 else 0.96, 0.5))
		var rail := Vector2(x, contact.y)
		var foot := Vector2(x, card.size.y - 12.0)
		_run(Vector2(x, rim), rail, age + 0.31 - 0.06 * i, 0.29, i)
		_trace(rail, contact, _arcs[i], _jump, 7.0)
		_spark(contact, 39.0, _jump)
		_run(rail, foot, age - i * 0.05, 0.19, i + 2)
		_run(foot, ground, age - 0.19 - i * 0.05, 0.21, i)
	_spray(ground, age - 0.41, 0.0)


func paint() -> void:
	var t := _time
	var core := _base_pos
	var energy := maxf(_upper, _lower)
	var spine := _hot - core
	if spine.length_squared() > 1.0:
		_light(core.lerp(_hot, 0.5), spine * 0.94, spine.orthogonal().normalized() * 64.0, 0.12 + 0.36 * _stress + 0.49 * energy, 0.54)
	_spark(_hot, 28.0 + 39.0 * _stress, 0.17 + 0.28 * _stress + _upper)
	_spark(core, 62.0, _lower)
	_light(_hot, Vector2(52.0, -2.0), Vector2(0.12, 1.45), 0.86 * _upper, 0.09, true)
	var surge := minf(_upper, _lower) * pulse(t, 0.92, 1.035, 1.39, 1.60)
	if surge > 0.02:
		_light(core.lerp(_hot, 0.58), Vector2(width * 0.58, 0), Vector2(0, rim * 0.51), 0.33 * surge, 0.59)
		_light(core, Vector2(72.0, -3.1), Vector2(0.13, 1.55), 0.95 * surge, 0.11, true)
	_forks()
	_spray(_hot, t - IMPACT, 0.0)
	_spray(core, t - RETURN, 0.0)
	if _touch > 0.01:
		var tap := Vector2(_sink.x, rim * 0.26)
		_trace(_hot, tap, _channels[(_lap + 3) % _channels.size()], _touch, 10.0)
		_spark(tap, 46.0, _touch)
		var other := Vector2(_entry.x, rim * 0.71)
		_trace(other, core, _channels[(_lap + 6) % _channels.size()], _touch * 0.93, 10.1)
		_spark(other, 56.0, _touch)
		_spray(_hot, _tap_age, 0.0)
	_hit(_entry, t - IMPACT, _strike, _lap % _channels.size())
	_hit(_sink, (t - RETURN) * 1.25, _return, (_lap + 2) % _channels.size())
	var first := Vector2(_entry.x, rim + 1.0)
	var second := Vector2(_sink.x, rim + 1.0)
	var join := Vector2(width * 0.73, rim + 1.0)
	_run(_entry, first, t - IMPACT - 0.08, 0.51, 0)
	_run(_sink, second, t - RETURN - 0.05, 0.33, 1)
	_run(first, join, t - 1.59, 0.36, 2)
	_run(second, join, t - 1.70, 0.25, 3)
	_price_arc(core, Vector2(width - 3.5, rim + 1.0))
	_buttons(t - LEAP)
	_spray(_crown_pos, t - ECHO, 0.0)
