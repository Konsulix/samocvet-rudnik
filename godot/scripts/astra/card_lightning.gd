# A captive discharge turns the brass frame and the price into a spark gap.
extends "res://scripts/astra/legend_stage.gd"

const PERIOD := 7.4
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
var _ridges: Array[PackedVector2Array] = []
var _strips: Array[ArrayMesh] = []
var _time := 0.0
var _lap := 0
var _touch := 0.0
var _stress := 0.0
var _strike := 0.0
var _return := 0.0
var _grab := 0.0
var _jump := 0.0
var _entry := Vector2.ZERO
var _sink := Vector2.ZERO
var _hot := Vector2.ZERO
var _caption: Label
var _gap := 29.0


static func attach(ctx: Dictionary) -> void:
	var effect = load("res://scripts/astra/card_lightning.gd").new()
	effect._tone = TONES[tone_of(ctx.data)]
	effect.install(ctx, "lightning")


# the stone's own colour, for good: the one it was given (`bolt`), else by its seed
static func tone_of(s: Dictionary) -> String:
	var own := String(s.get("bolt", ""))
	return own if TONES.has(own) else String(TONES.keys()[posmod(hash("bolt%d" % int(s.get("astra_seed", s.get("seed", 0)))), TONES.size())])


func setup_job() -> Callable:
	return _paths.generate.bind("res://scripts/astra/legend_lightning_mesh.gd",
		[heart, source, bounds, tips.duplicate()])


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
		_strips = _paths.result.strips
		_ridges = _paths.result.ridges
		material = _flash
	else:
		# The caption can be localised and the number can have more digits.
		var centre := point(price)
		for node in info.find_children("*", "Label", true, false):
			var rel := centre - point(node)
			if absf(rel.x) < 14.0 and rel.y > 4.0 and rel.y < 34.0:
				_caption = node as Label
				break
		var font := price.get_theme_font("font")
		_gap = clampf(10.0 + font.get_string_size(price.text, HORIZONTAL_ALIGNMENT_LEFT, -1, price.get_theme_font_size("font_size")).x * 0.71, 23.0, 49.0)


func touch() -> void:
	_touch = 1.0
	if _time >= 4.9 or _time < 0.72:
		_time = 0.72
		_lap += 1


func advance(dt: float) -> void:
	_time += dt
	if _time >= PERIOD:
		_time -= PERIOD
		_lap += 1
	_touch = maxf(0.0, _touch - dt * 1.65)
	var t := _time
	_stress = pulse(t, 0.08, 1.04, 1.32, 2.45)
	_strike = pulse(t, 0.76, 1.03, 1.77, 2.72)
	_return = pulse(t, 1.08, 1.42, 2.35, 3.19)
	_grab = pulse(t, 1.86, 2.43, 3.07, 3.73)
	_jump = pulse(t, 3.33, 3.68, 4.14, 4.90)
	_hot = project(source)
	_entry = Vector2(4.0, rim * (0.28 + 0.04 * sin(_lap * 2.35)))
	_sink = Vector2(width - 4.0, rim * (0.57 - 0.08 * cos(_lap * 2.1)))
	var power := 0.17 + 0.055 * sin(4.4 * seconds) + 0.62 * _stress + 0.26 * _return + 0.63 * _touch
	_plasma.set_shader_parameter("clock_s", seconds)
	_plasma.set_shader_parameter("charge", power)
	_flash.set_shader_parameter("clock_s", seconds)
	_conduct(t)


func _conduct(t: float) -> void:
	var title := pulse(t, 0.98, 1.15, 1.49, 2.25)
	if title > 0.0:
		pose(title_label, Vector2(1.7 * cos(46.0 * t), -3.1) * title, Vector2.ONE * (1.0 + 0.034 * title), 0.017 * sin(33.0 * t) * title, Color.WHITE.lerp(_tone.name_t as Color, title))
	else:
		release(title_label)
	var kick := pulse(t, 1.56, 1.67, 1.71, 2.23)
	if kick > 0.0:
		pose(box, Vector2(0, 3.2 * cos(32.0 * (t - 1.65)) * kick))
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


func _bolt(a: Vector2, b: Vector2, id: int, power: float, radius := 10.0, violet := 0.28, flat := 1.0) -> void:
	var axis := b - a
	var distance := axis.length()
	if power <= 0.008 or distance < 3.0:
		return
	var xf := Transform2D(axis, axis.orthogonal() * flat, a)
	draw_mesh(_strips[id], null, xf, Color(clampf(radius / (distance * 0.3 * flat), 0.0, 1.0), violet, id / 7.0, power))


func _fork(a: Vector2, b: Vector2, id: int, power: float, radius := 11.0) -> void:
	if power < 0.01:
		return
	_bolt(a, b, id, power, radius, 0.27)
	var v := b - a
	var ridge := _ridges[id]
	var xf := Transform2D(v, v.orthogonal(), a)
	for i in 6:
		var j := (i * 7 + 4) % (ridge.size() - 3)
		var root := xf * ridge[j]
		var side := 1.0 if (i + id) % 2 == 0 else -1.0
		var twig := root + v.rotated(side * (0.55 + i * 0.11)) * (0.16 + 0.09 * cos(i * 5.61 + id))
		_bolt(root, twig, 4 + i % 3, power * (0.5 + 0.22 * sin(21.0 * seconds + i)), radius * 0.46, 0.46)
		if i % 2 == 0:
			_bolt(twig, twig + v.rotated(0.25 * side) * 0.093, 3, power * 0.43, radius * 0.25, 0.65)


func _light(p: Vector2, x: Vector2, y: Vector2, power: float, violet := 0.23, spike := false, gold := 0.0) -> void:
	if power <= 0.005:
		return
	var u := 4.0 if spike else 2.0
	draw_primitive(PackedVector2Array([p-x-y, p+x-y, p+x+y, p-x+y]),
		PackedColorArray([Color(gold, violet, 0, power)]),
		PackedVector2Array([Vector2(u, 0), Vector2(u+1, 0), Vector2(u+1, 1), Vector2(u, 1)]))


func _spark(p: Vector2, r: float, power: float, turn := 0.0) -> void:
	if power < 0.009:
		return
	var axis := Vector2.from_angle(turn)
	var norm := axis.orthogonal()
	_light(p, axis * r, norm * r, power)
	_light(p, axis * r * 0.96, norm * r * 0.069, power, 0.16, true)
	_light(p, norm * r * 0.62, axis * r * 0.064, power, 0.07, true)


func _spray(p: Vector2, t: float, count: int, scale_v: float) -> void:
	if t < 0.0 or t > 1.0:
		return
	for i in count:
		var u := t * (0.96 + 0.17 * cos(4.0 * i))
		var v := Vector2.from_angle(2.4 * i) * (0.6 + 0.4 * cos(i * 2.71))
		var q := p + (v * (1.0 - pow(1.0 - u, 3.0)) + Vector2.DOWN * u * u * 0.56) * scale_v
		var axis := (v + Vector2.DOWN * u * u).normalized()
		_light(q, axis * (10.0 - 6.0 * u), axis.orthogonal() * 2.1, 1.0 - smoothstep(0.27, 0.98, u), 0.24, true, 1.0 if i%3 else 0.0)


func paint() -> void:
	var t := _time
	var flicker := 0.84 + 0.12 * sin(seconds * 19.2) + 0.07 * sin(seconds * 41.3)
	var centre := 0.32 + 0.67 * _stress + 0.28 * _return + 0.46 * _touch
	var core := project(heart)
	_light(core, Vector2(102, 0), Vector2(0, 100), 0.23 + 0.28 * _stress, 0.85)
	_spark(_hot, 29 + 30 * _stress, centre * flicker, -0.07)
	for i in 3:
		var f := fposmod(seconds * 0.92 + i * 0.33333, 1.0)
		var q := _hot + Vector2.from_angle(1.32 * seconds + i * 2.094) * (16.0 + f * (17.0 + 26.0 * _stress))
		_bolt(_hot, q, i, (0.36 + _stress * 0.43) * sin(PI * f), 5.6, 0.41)
		_spark(q, 9.0, centre * sin(PI * f))
	if _touch > 0:
		_spray(_hot, 1.0 - _touch, 22, 126.0)
		_fork(_hot, Vector2(width - 13, 1), 0, _touch, 13.0)
		_spark(Vector2(width - 13, 1), 71.0, _touch)
	if _strike + _return > 0.01:
		var a := _strike * flicker
		var b := _return * flicker
		var end_a := _hot.lerp(_entry, smoothstep(0.76, 1.01, t))
		var end_b := _hot.lerp(_sink, smoothstep(1.08, 1.39, t))
		_fork(_hot, end_a, _lap % 2, a, 14.0)
		_fork(_hot, end_b, 2 + _lap % 2, b, 14.0)
		_spark(end_a, 63.0, a, 0.18)
		_spark(end_b, 72.0, b, -0.19)
		if t > 1.008:
			_light(_entry, Vector2(29,0), Vector2(0,175), a)
			_bolt(_entry, Vector2(15, 3), 5, a * 0.92, 7.0, 0.17, 0.61)
			_bolt(_entry, Vector2(-14, _entry.y + 75), 3, a * 0.68, 6.0)
			_spark(Vector2(15,3), 35, a)
			_bolt(Vector2(15,3), Vector2(width*0.52, -6.0), 4, a * 0.66, 6.0, 0.3, 0.72)
			_light(point(title_label), Vector2(128,0), Vector2(0,27), a * 0.42)
		if t > 1.38:
			_light(_sink, Vector2(32,0), Vector2(0,183), b)
			_bolt(_sink, Vector2(width + 10, _sink.y - 78), 0, b * 0.61, 6.0)
	_spray(_entry, (t - 1.01) * 1.36, 25, 77.0)
	_spray(_sink, (t - 1.39) * 1.44, 22, 87.0)
	var ribbon := pulse(t, 1.49, 1.71, 2.07, 3.6)
	var left := Vector2(3.0, rim + 7.0)
	var right := Vector2(width - 3.0, rim + 7.0)
	var target := point(price)
	var flux := pulse(t, 1.75, 2.09, 3.42, 3.78)
	var travel_l := pulse(t, 1.12, 1.43, 2.09, 3.09)
	var travel_r := pulse(t, 1.4, 1.64, 2.13, 3.37)
	if travel_l > 0.0:
		var head := _entry.lerp(left, smoothstep(1.12, 1.62, t))
		_bolt(_entry, head, 6, travel_l, 10.0, 0.35, 0.71)
		_spark(head, 58.0, travel_l)
	if travel_r > 0.0:
		var head := _sink.lerp(right, smoothstep(1.4, 1.67, t))
		_bolt(_sink, head, 4, travel_r, 9.0, 0.17, 0.7)
		_spark(head, 68.0, travel_r)
	if ribbon > 0.01:
		_light(Vector2(width/2, rim+2), Vector2(width*0.68,0), Vector2(0,37), ribbon, 0.51)
		var mid := Vector2(width * 0.48, rim-3)
		_bolt(left, mid, 5, ribbon, 9.0, 0.32, 0.42)
		_bolt(mid, right.lerp(target - Vector2(_gap,0), flux), 6, ribbon, 10.0, 0.27, 0.55)
	if flux > 0.01:
		var pad := _gap
		_light(target, Vector2(79,0), Vector2(0,53), flux * 0.82, 0.64)
		_fork(_hot, target - Vector2(pad, 0), 0, flux * flicker, 11.3)
		_bolt(target + Vector2(pad, 0), right, 3, flux, 9.0)
		_spark(target - Vector2(pad,0), 31.0, flux)
		_spark(target + Vector2(pad,0), 32.0, flux)
		for i in 10:
			var q := Vector2.from_angle(4.5 * t + i * TAU / 10.0)
			var at := target + q * Vector2(pad + 9.0, 21.0)
			_light(at, q.orthogonal() * 5, q * 1.6, _grab * (0.66 + 0.3 * sin(i * 5.2)), 0.14, true)
	_spray(point(price), (t - 3.68) * 1.4, 17, 53)
	if _jump > 0.005 and buttons.size() >= 2:
		var head := point(buttons[0], Vector2(0.94, 0.52))
		var tail := point(buttons[1], Vector2(0.06, 0.52))
		var point_a := point(buttons[0], Vector2(0.04, 0.5))
		var point_b := point(buttons[1], Vector2(0.96, 0.5))
		var rail_l := Vector2(4, point_a.y)
		var rail_r := Vector2(width-4, point_b.y)
		_bolt(target + Vector2(_gap,0), right, 3, _jump, 8.6)
		_bolt(right, rail_r, 4, _jump, 8.6, 0.34, 0.75)
		_bolt(rail_r, point_b, 6, _jump)
		_bolt(left, rail_l, 6, _jump, 9.0, 0.27, 0.7)
		_bolt(rail_l, point_a, 5, _jump)
		_spark(left, 41.0, _jump)
		_spark(right, 44.0, _jump)
		_bolt(head, tail, 1, _jump, 9.0)
		_spark(head, 40.0, _jump)
		_spark(tail, 40.0, _jump)
		_spark(point_a, 50.0, _jump)
		_spark(point_b, 50.0, _jump)
		var ground := Vector2(width * 0.55, card.size.y + 15.0)
		var foot_l := Vector2(10.0, card.size.y)
		var foot_r := Vector2(width - 10.0, card.size.y)
		_bolt(rail_l, foot_l, 1, _jump, 8.0)
		_bolt(rail_r, foot_r, 3, _jump, 8.0)
		_bolt(foot_l, ground, 1, _jump * flicker, 10.5, 0.34, 0.57)
		_bolt(ground, foot_r, 6, _jump * flicker, 11.5, 0.35, 0.63)
		_spray(ground, (t - 3.66) * 1.24, 19, 62.0)
		_spark(ground, 37, _jump)
