# A captive discharge turns the brass frame and the price into a spark gap.
extends "res://scripts/astra/legend_stage.gd"

const Builder := preload("res://scripts/astra/legend_lightning_mesh.gd")
const IMPACT := 1.0
const LEAP := 1.86
const CATCH := 2.0
const LAND := 3.73
const LIVE_END := LAND + 1.6
const PRICE_SWING := 0.2
const INSET := 3.5
const OPAQUE := ["skull", "hematite", "pyrite", "gold", "nativecu", "galena", "malachite",
	"chrysocolla", "azurite", "wood", "trilobite", "ammonite", "fern", "fulgurite"]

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
var _paths := Builder.new()
var _rng := RandomNumberGenerator.new()
var _record: Dictionary
var _new_v := 0
var _result := ""
var _roll_at := 0.0
var _flying: Label
var _flush := Color.WHITE
var _bows: Array[ArrayMesh] = []
var _metal: Node2D
var _loop := 0.0
var _hits := Vector2.ZERO
var _speeds := Vector2.ZERO
var _strength := 1.0
var _delay := 0.0
var _primary := 0
var _shock := Vector2.ZERO
var _electrode := Vector2.ZERO
var _shock_age := 10.0
var _plasma: ShaderMaterial
var _flash: ShaderMaterial
var _channels: Array[ArrayMesh] = []
var _arcs: Array[ArrayMesh] = []
var _bounce: ShaderMaterial
var _facets: Node3D
var _thunder: AudioStreamPlayer
var _crackle: AudioStreamPlayer
var _seed := 0
var _time := IMPACT - 3.0
var _pattern := 0
var _stress := 0.0
var _strike := 0.0
var _return := 0.0
var _grab := 0.0
var _jump := 0.0
var _catch := 0.0
var _entry := Vector2.ZERO
var _sink := Vector2.ZERO
var _roots := PackedVector2Array()
var _upper := 0.0
var _lower := 0.0
var _upper_x := 0.0
var _lower_x := 0.0
var _caption: Label
var _gap := 29.0


# A burst keeps its own path and contact until both pulses have faded.
class Burst:
	var at: float
	var origin: int
	var contact: Vector2
	var path: int
	var strength: float
	var rate: float
	var spread: float


var _bursts: Array[Burst] = []


static func attach(ctx: Dictionary) -> void:
	var effect := new()
	effect._tone = TONES[tone_of(ctx.data)]
	effect._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	effect._record = ctx.data
	effect._rng.randomize()
	effect.install(ctx, "lightning")


# the stone's own colour, for good: the one it was given (`bolt`), else by its seed
static func tone_of(s: Dictionary) -> String:
	var own := String(s.get("bolt", ""))
	return own if TONES.has(own) else String(TONES.keys()[posmod(hash("bolt%d" % int(s.get("astra_seed", s.get("seed", 0)))), TONES.size())])


func setup_job() -> Callable:
	# Only immutable resources and transforms go to the worker.
	var skin := String(_record.get("astra", "")) in OPAQUE or stone.has_meta("skull_genes")
	var shape: ArrayMesh
	var xf := Transform3D.IDENTITY
	var local := stone.global_transform.affine_inverse()
	var best := -INF
	for item: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not item.visible or not item.mesh is ArrayMesh:
			continue
		var m := item.mesh as ArrayMesh
		var transform_local := local * item.global_transform
		var b := transform_local * item.get_aabb()
		if skin:
			if not item.has_meta("gene") and b.size.length() > 0.1 * reach:
				_paths.add_surface(m, transform_local, item.name, item.has_meta("base"))
			continue
		if b.end.y < bounds.end.y - reach * 0.09 or b.size.y < bounds.size.y * 0.22:
			continue
		var score := b.end.y + 0.18 * b.size.y
		if score <= best or m.get_surface_count() != 1 or m.surface_get_primitive_type(0) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		if maxi(m.surface_get_array_len(0), m.surface_get_array_index_len(0)) > 90000:
			continue
		shape = m
		xf = transform_local
		best = score
	return _paths.build.bind(heart, source, bounds, shape, xf, _seed)


func prepare(step: int) -> void:
	if step == 1:
		_plasma = _paths.plasma
		for k in ["deep", "mid", "core", "glow"]:
			_plasma.set_shader_parameter("tone_" + k, _tone[k])
		if _paths.surfaces.is_empty():
			var filaments := MeshInstance3D.new()
			filaments.mesh = _paths.core
			filaments.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			filaments.extra_cull_margin = 0.11 * reach
			inner.add_child(filaments)
		else:
			for part in _paths.surfaces:
				var shell := MeshInstance3D.new()
				shell.mesh = part.mesh
				shell.transform = part.xf
				shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				shell.material_override = _plasma
				shell.set_instance_shader_parameter("relief", part.relief)
				inner.add_child(shell)
	elif step == 2:
		_flash = _paths.flash
		for k in ["ion_a", "ion_b", "edge", "wire"]:
			_flash.set_shader_parameter("tone_" + k, _tone[k])
		_channels = _paths.channels
		_arcs = _paths.arcs
		material = _flash
		_reflectors()
		_bows = _paths.bows
		heart = _paths.roots[0]
		source = _paths.roots[2]
		_metal = Node2D.new()
		var additive := CanvasItemMaterial.new()
		additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_metal.material = additive
		_metal.show_behind_parent = true
		_metal.draw.connect(_brass)
		add_child(_metal)
		_plan()
	else:
		_thunder = AudioStreamPlayer.new()
		_crackle = AudioStreamPlayer.new()
		add_child(_thunder)
		add_child(_crackle)
		# Use a free label in card space. Changing digits must not reflow
		# the stats container or reset its children's transforms mid-flight.
		_flying = price.duplicate() as Label
		_flying.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flying.hide()
		add_child(_flying)
		var centre := point(price)
		for node in info.find_children("*", "Label", true, false):
			var rel := centre - point(node)
			if absf(rel.x) < 14.0 and rel.y > 4.0 and rel.y < 34.0:
				_caption = node as Label
				break


# Reuse large stone surfaces, with a small triangle budget for the extra
# pass. Everything belongs to this card and disappears with LegendStage.
func _reflectors() -> void:
	_bounce = _paths.bounce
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


func _illuminate() -> void:
	_facets.visible = maxf(_upper, _lower) > 0.035
	if not _facets.visible:
		return
	var span := reach * stone.global_basis.x.length()
	var top := cam.to_local(stone.to_global(source))
	var base := cam.to_local(stone.to_global(heart))
	top += Vector3(signf(_upper_x - _roots[2].x), 0.28, 0.62) * span * 0.17
	base += Vector3(signf(_lower_x - _roots[0].x), -0.08, 0.68) * span * 0.17
	_bounce.set_shader_parameter("light_view", top)
	_bounce.set_shader_parameter("lower_view", base)
	_bounce.set_shader_parameter("span", span)
	# The opaque pass already scatters light around the hot surface.
	var reflection := 1.0 if _paths.surfaces.is_empty() else 0.62
	_bounce.set_shader_parameter("energy", reflection * 0.68 * _upper)
	_bounce.set_shader_parameter("lower_energy", reflection * 0.73 * _lower)


func _plan() -> void:
	# Pick a different exit and a different part of the frame each time.
	var previous := _entry
	_primary = _rng.randi_range(1, 2) if _pattern == 0 else (_primary + _rng.randi_range(1, 2)) % 3
	_pattern += _rng.randi_range(1, _channels.size() - 1)
	_strength = _rng.randf_range(0.91, 1.32)
	_delay = _rng.randf_range(0.07, 0.215)
	_speeds = Vector2(_rng.randf_range(630, 855), _rng.randf_range(520, 820))
	var x := INSET if _rng.randf() < 0.5 else card.size.x - INSET
	var height := point(info, Vector2.ZERO).y
	# A steep bolt from the crown can run back down over the whole spine.
	var level := 0.76 - _primary * 0.22
	_entry = Vector2(x, height * clampf(level + _rng.randf_range(-0.15, 0.15), 0.21, 0.89))
	if not previous.is_zero_approx() and _entry.distance_to(previous) < 88.0:
		_entry.x = card.size.x - x
	var band := _rng.randf_range(0.61, 0.88) if _entry.y < height * 0.52 else _rng.randf_range(0.22, 0.43)
	_sink = Vector2(card.size.x - _entry.x, height * band)
	_storm(height)


func _burst(time: float, slot: int, power: float, height: float) -> void:
	var b := Burst.new()
	b.at = time
	b.origin = slot % 3
	b.path = (_pattern + _bursts.size() + 1) % _channels.size()
	b.strength = power
	b.rate = _rng.randf_range(0.94, 1.53)
	b.spread = _rng.randf_range(0.59, 0.94)
	var y := 0.82 - 0.275 * b.origin + _rng.randf_range(-0.085, 0.102)
	if slot < 3 and absf(time - IMPACT) < 0.05:
		# Separate simultaneous contacts, even at the extremes of the roll.
		var main_y := _entry.y / maxf(height, 1.0)
		y = minf(y, main_y - 0.16) if b.origin > _primary else maxf(y, main_y + 0.16)
	b.contact = Vector2(_entry.x if slot < 3 else _sink.x, height * y)
	_bursts.append(b)


func _storm(height: float) -> void:
	_bursts.clear()
	# All six exits take part in the flash. Leave the primary corridor
	# to the thick channel. Stagger the other leaders, then relight them.
	var slots := [0, 1, 2, 3, 4, 5]
	slots.erase(_primary)
	for i in range(slots.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap: int = slots[i]
		slots[i] = slots[j]
		slots[j] = swap
	for i in slots.size():
		_burst(IMPACT - 0.008 * i, slots[i], _rng.randf_range(0.46, 0.68), height)
	for i in slots.size():
		_burst(0.18 + i * 0.153 + _rng.randf_range(-0.07, 0.07), slots[i], 0.22 + 0.074 * i, height)
	# Smaller clusters jump across the window while the price is aloft.
	var t := IMPACT + 0.19
	while t < LAND - 0.15:
		var first := _rng.randi_range(0, 5)
		for i in _rng.randi_range(2, 4):
			var slot := (first + 3 * i + (i >> 1)) % 6
			var k := _rng.randf_range(0.53, 0.81) * (1.0 - 0.32 * smoothstep(1.7, LAND, t))
			_burst(t, slot, k, height)
			t += _rng.randf_range(0.045, 0.135)
		t += _rng.randf_range(0.065, 0.24)
	if _time < -3.0:
		_burst(_rng.randf_range(_time + 0.6, -1.1), _rng.randi_range(0, 5), 0.29, height)


func touch() -> void:
	if _time < 0.0:
		_time = 0.0


func _input(event: InputEvent) -> void:
	if _time < IMPACT or _time > LIVE_END or not is_visible_in_tree():
		return
	if not is_instance_valid(view) or not view.is_visible_in_tree():
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var screen: Vector2
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		screen = event.position
	elif event is InputEventScreenTouch and event.pressed:
		screen = event.position
	else:
		return
	var p := get_global_transform_with_canvas().affine_inverse() * screen
	if not Rect2(Vector2.ZERO, card.size).has_point(p):
		return
	var half := card.size * 0.5
	var delta := p - half
	var room := half - delta.abs()
	_shock = p
	if room.x < Reveal.CARD_R and room.y < Reveal.CARD_R:
		_electrode = _rounded(p)
	elif room.x < room.y:
		_electrode = Vector2(INSET if delta.x < 0 else card.size.x - INSET, p.y)
	else:
		_electrode = Vector2(p.x, INSET if delta.y < 0 else card.size.y - INSET)
	_shock_age = 0.0
	Sfx.play("card_arc")
	Sfx.buzz(28)
	# Intentionally leave the event to the card, buttons and stone.


func _audible() -> bool:
	return is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion() and not Save.d.get("mute", false)


# Keep the seven-second thunder roll on the card. Closing it cuts the
# tail, and a new strike cannot pile a second roll on top of the first.
func _sound(cue: String) -> void:
	if not _audible():
		return
	var sample: Dictionary = Sfx.SAMPLES[cue]
	var takes: Array = sample.f
	var voice := _thunder if cue == "bolt_crack" else _crackle
	voice.stream = Sfx._sample(takes[randi() % takes.size()])
	voice.volume_db = float(sample.db)
	voice.pitch_scale = float(sample.get("pitch", 1.0)) * randf_range(0.96, 1.04)
	voice.play()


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
	_shock_age += dt
	if _time >= LIVE_END:
		# Subtract the whole interval so the flash-to-flash gap includes
		# the price flight, charged tail and next warning.
		_time -= _rng.randf_range(9.0, 12.0)
		_plan()
	var t := _time
	if previous <= 0.0 and t > 0.0:
		_sound("bolt_build")
	if previous < IMPACT and t >= IMPACT:
		_sound("bolt_crack")
		Sfx.buzz(30)
	if previous < IMPACT + _delay and t >= IMPACT + _delay:
		_sound("card_arc")
		Sfx.buzz(14)
	if previous < 1.34 and t >= 1.34:
		_sound("bolt_rim")
	if previous < LEAP and t >= LEAP:
		Sfx.buzz(12)
	if previous < CATCH and t >= CATCH:
		_sound("bolt_price")
		Sfx.buzz(22)
		_pick_price()
	if previous < LAND and t >= LAND:
		_settle()
	_stress = pulse(t, 0.0, IMPACT, IMPACT, 1.33)
	_strike = _strength * _stroke(t - IMPACT)
	_return = _stroke((t - IMPACT - _delay) * 1.36) * 0.59
	_grab = pulse(t, 1.86, 2.43, 3.07, LAND)
	_catch = _stroke(t - CATCH) + 0.64 * _stroke((t - 2.82) * 1.22) + 0.33 * _grab
	_catch += 0.28 * _stroke((t - 2.4) * 1.6) + 0.32 * _stroke((t - 3.21) * 1.6)
	if t >= CATCH and t < LAND and _crackle.playing:
		_crackle.volume_db = float(Sfx.SAMPLES.bolt_price.db) + linear_to_db(0.24 + 0.76 * minf(1.0, _catch))
	_jump = _stroke((t - LEAP) * 0.91)
	if not _paths.surfaces.is_empty():
		# Pick the exposed contacts just before the warning. Keep those
		# vertices fixed on the specimen as the player turns it.
		if previous <= 0.0 or t < 0.0:
			var eye := stone.global_basis.inverse() * cam.global_basis.z
			if _paths.face(eye) or t > 0.0:
				heart = _paths.roots[0]
				source = _paths.roots[2]
				var outlet := _paths.roots[_outlet_index(_primary, _entry)]
				_plasma.set_shader_parameter("outlet", (outlet - bounds.get_center()) / reach)
		_plasma.set_shader_parameter("to_stone", stone.global_transform.affine_inverse())
		_plasma.set_shader_parameter("ignition", 0.44 * _stress + _strike)
	_roots.clear()
	for root in _paths.roots:
		_roots.append(project(root))
	_loop = 2.0 * (card.size.x + card.size.y)
	_hits.x = _entry.y if _entry.x < width * 0.5 else _loop - width - _entry.y
	_hits.y = _sink.y if _sink.x < width * 0.5 else _loop - width - _sink.y
	if t >= IMPACT and previous <= IMPACT + 2.31:
		_metal.queue_redraw()
	_conduct(t)
	_upper = (0.53 if _primary == 0 else 1.0) * _strike + _stress * 0.22
	_lower = (1.0 if _primary == 0 else 0.73) * _strike + 0.45 * _catch
	_upper_x = _entry.x
	_lower_x = point(price).x if _catch > 0.0 else _sink.x
	var wave := fposmod(seconds * 0.63, 1.78) - 0.38
	if t >= 0.0 and t < IMPACT:
		wave = fposmod(t * (1.05 + 2.14 * t), 1.18)
		if _primary == 0:
			wave = 1.0 - wave
	elif t >= IMPACT and t < CATCH:
		wave = 1.0 - (t - IMPACT) * 1.28
	var power := 0.16 + 0.12 * sin(4.4 * seconds) + 0.67 * _stress
	power += 1.06 * _strike + 0.4 * _return + 0.27 * _catch
	_plasma.set_shader_parameter("front", wave)
	_plasma.set_shader_parameter("clock_s", seconds)
	_plasma.set_shader_parameter("charge", power)
	_flash.set_shader_parameter("clock_s", seconds)
	var lo := global_transform * (Vector2.ONE * INSET)
	var hi := global_transform * (card.size - Vector2.ONE * INSET)
	_flash.set_shader_parameter("card_bounds", Vector4(lo.x, lo.y, hi.x, hi.y))
	_illuminate()


func _pick_price() -> void:
	_result = price.text
	_roll_at = CATCH
	if not _record.has("value"):
		return
	var was := int(_record.value)
	var base := int(_record.get("value0", was)) if int(_record.get("bolt_v", -1)) == was else was
	_new_v = maxi(1, roundi(base * _rng.randf_range(1.0 - PRICE_SWING, 1.0 + PRICE_SWING)))
	_result = UI.fmt(_new_v)


func _settle() -> void:
	if _new_v <= 0:
		return
	var was := int(_record.value)
	if not _record.has("value0") or int(_record.get("bolt_v", -1)) != was:
		_record.value0 = was
	var nv := _new_v
	_new_v = 0
	_record.value = nv
	_record.bolt_v = nv
	if is_instance_valid(price):
		price.text = UI.fmt(nv)
	if is_instance_valid(card):
		Reveal.sell_text(card, roundi(float(nv) * Save.coin_mul()))
	for entry in Save.d.coll:
		if is_same(entry, _record):
			Save.persist()
			break
	var up := nv >= was
	_flush = Color(0.55, 1.5, 0.6) if up else Color(1.6, 0.5, 0.45)
	Sfx.play("price_up" if up else "price_down")


func _exit_tree() -> void:
	_settle()
	super()


func _price_pose(t: float) -> void:
	var flux := pulse(t, 1.67, 2.07, 3.44, LAND)
	if t >= 1.67 and t < LAND:
		var digits := price.text
		if t >= CATCH:
			digits = _flying.text
			if t >= _roll_at:
				var k := smoothstep(CATCH, LAND - 0.2, t)
				_roll_at = t + lerpf(0.044, 0.135, k * k)
				digits = ""
				for ch in _result:
					digits += str(_rng.randi_range(0, 9)) if ch.is_valid_int() and _rng.randf() > k * k else ch
		if _flying.text != digits or not _flying.visible:
			_flying.text = digits
			_flying.reset_size()
			_flying.pivot_offset = _flying.size * 0.5
		_flying.show()
		pose(price, Vector2.ZERO, Vector2.ONE, 0.0, Color(1, 1, 1, 0))
		var scale_k := 1.0 + 0.26 * _grab + 0.045 * flux
		_gap = _flying.size.x * scale_k * 0.5 + 6.0
		var pull := Vector2(-11.0 + sin(9.0 * t) * 5.0, -86.0 + 4.0 * cos(9.0 * t)) * _grab
		var target := point(price) + pull
		target.x = minf(target.x, width - _gap - 15.0)
		_flying.position = target - _flying.pivot_offset
		_flying.scale = Vector2.ONE * scale_k
		_flying.rotation = -0.072 * _grab
		_flying.modulate = Color.WHITE.lerp(_tone.price_t as Color, flux)
	else:
		_flying.hide()
		if t >= LAND and t < LAND + 1.35:
			var recoil := 3.7 * sin(27.5 * (t - LAND)) * (1.0 - smoothstep(LAND, LAND + 0.38, t))
			var snap := 1.0 + 0.21 * (1.0 - smoothstep(LAND, LAND + 0.29, t))
			pose(price, Vector2(0, recoil), Vector2.ONE * snap, 0.0, _flush.lerp(Color.WHITE, clampf((t - LAND - 0.25) / 1.1, 0, 1)))
		else:
			release(price)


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
	_price_pose(t)
	if _caption:
		var vanish := pulse(t, 1.7, 1.95, 3.67, 3.99)
		if vanish > 0.0:
			pose(_caption, Vector2(0, -6.0 * vanish), Vector2.ONE, 0.0, Color(1.0, 1.0, 1.0, 1.0 - vanish))
		else:
			release(_caption)
	for i in mini(2, buttons.size()):
		var leap := pulse(t - i * 0.105, LEAP - 0.22, LEAP, LEAP + 0.18, LEAP + 0.89)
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
		var v := Vector2.from_angle(2.4 * i + _pattern) * (129.0 + 74.0 * sin(i * 3.6))
		v.x = lerpf(v.x, absf(v.x) * inward, absf(inward) * 0.84)
		var pos := p + v * t + Vector2.DOWN * 164.0 * t * t
		var streak := (v + Vector2.DOWN * 328.0 * t) * 0.022
		_light(pos, streak, streak.orthogonal().normalized() * 1.25, 1.0 - smoothstep(0.13, 1.0, t / life), 0.19, true, 0.57 if i % 4 == 0 else 0.0)


func _hit(start: Vector2, at: Vector2, age: float, power: float, id: int, main: bool) -> void:
	if power < 0.008:
		return
	var radius := 17.0 * _strength if main else 8.6
	if main and age >= 0.0:
		power = maxf(power, _strength * 0.82 * (1.0 - smoothstep(0.025, 0.26, age)))
	_trace(start, at, _channels[id], power, radius, 0.72 if main else 0.84, smoothstep(-0.135, 0.0, age))
	_spark(start, 36.0, power * 0.69)
	if age < 0.0:
		return
	_spark(at, 81.0, power)
	_light(at, Vector2(23, 0), Vector2(0, 106), power, 0.09)
	_light(start, Vector2(49, -2), Vector2(0.12, 1.45), 0.84 * power, 0.09, true)
	_spray(at, age, 1.0 if at.x < width * 0.5 else -1.0)
	_spray(start, age, 0.0)


func _rounded(p: Vector2) -> Vector2:
	var radius := Reveal.CARD_R
	var c := p.clamp(Vector2.ONE * radius, card.size - Vector2.ONE * radius)
	return c + (p - c).normalized() * (radius - INSET)


# Distance around the brass starting down the left edge, then across
# the bottom. Both fronts wrap around the same rounded perimeter.
func _rail(d: float) -> Vector2:
	var h := card.size.y
	d = fposmod(d, _loop)
	if d < h:
		return _rounded(Vector2(INSET, d))
	if d < h + width:
		return _rounded(Vector2(d - h, h - INSET))
	if d < h * 2.0 + width:
		return _rounded(Vector2(width - INSET, h * 2.0 + width - d))
	return _rounded(Vector2(_loop - d, INSET))


func _arrival(d: float) -> float:
	var dist := Vector2(absf(d - _hits.x), absf(d - _hits.y))
	var times := dist.min(Vector2.ONE * _loop - dist) / _speeds
	return minf(times.x, _delay + times.y)


func _brass() -> void:
	var age := _time - IMPACT
	if age < 0 or age > 2.31:
		return
	var started := Time.get_ticks_usec() if _meter else 0
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var count := ceili(_loop / 6.0)
	var ion: Vector3 = _tone.ion_a
	var fade := 1.0 - smoothstep(1.37, 2.31, age)
	for i in count + 1:
		var d := _loop * i / count
		var lag := age - _arrival(d)
		var heat := 0.26 * _strike + smoothstep(-0.04, 0.01, lag) * (0.32 + 0.81 * exp(-4.6 * maxf(lag, 0)))
		heat *= 0.86 + 0.14 * sin(33.0 * age + 0.036 * d)
		points.append(_rail(d))
		colors.append(Color(ion.x, ion.y, ion.z, heat * fade * 0.23))
	_metal.draw_polyline_colors(points, colors, 16.0, true)
	_metal.draw_polyline_colors(points, colors, 6.0, true)
	for i in colors.size():
		colors[i] = Color(0.64 + 0.36 * ion.x, 0.64 + 0.36 * ion.y, 0.64 + 0.36 * ion.z, colors[i].a * 3.32)
	_metal.draw_polyline_colors(points, colors, 1.65, true)
	if _meter:
		_meter.account(started)


func _rim_arcs(age: float) -> void:
	if age < 0.0 or age > 2.1:
		return
	# Each contact stays put while it burns. Short overlapping arcs
	# leap ahead of the hot brass, then flicker again in its wake.
	for i in 92:
		var salt := i * 2.39 + _pattern * 7.69
		var d := _loop * (i + 0.48 * sin(salt)) / 92.0
		var lag := age - _arrival(d)
		var echo := (i + _pattern) % 3 == 0
		if echo:
			lag -= 0.34 + 0.22 * cos(salt)
		var power := pulse(lag, -0.024, 0.034, 0.087, 0.32 + 0.09 * sin(salt)) * (0.54 if echo else 0.92)
		if power < 0.02:
			continue
		var a := _rail(d)
		var b := _rail(d + 48.0 + 26.0 * sin(salt * 1.42))
		if (b - a).orthogonal().dot(card.size * 0.5 - a) < 0.0:
			var tmp := a
			a = b
			b = tmp
		_trace(a, b, _bows[(i + _pattern) % _bows.size()], power, 5.2, 0.94 + 0.31 * sin(salt))
		_spark(a, 21.0, 0.8 * power)
		_spark(b, 23.0, 0.63 * power)
	for i in 2:
		var travel := _speeds[i] * (age - (0.0 if i == 0 else _delay))
		if travel < 0.0:
			continue
		for heading in [-1, 1]:
			var d := fposmod(_hits[i] + heading * travel, _loop)
			var power := 1.0 - smoothstep(0.0, 0.14, age - _arrival(d))
			_spark(_rail(d), 56.0, power)


func _price_arc(core: Vector2, right: Vector2) -> void:
	if _catch < 0.01:
		return
	var target := _flying.position + _flying.pivot_offset if _flying.visible else point(price)
	var pad := Vector2(_gap, 0.0).rotated(_flying.rotation)
	var i := (_pattern + (4 if _time < 2.64 else 5)) % _channels.size()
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
		_trace(rail, contact, _arcs[i], _jump, 7.0)
		_spark(contact, 39.0, _jump)
	_spray(ground, age - 0.41, 0.0)


func _cascade() -> void:
	for b in _bursts:
		var age := (_time - b.at) * b.rate
		if age < -0.135 or age > 0.56:
			continue
		var power := b.strength * _stroke(age)
		if b.at <= IMPACT and b.at > IMPACT - 0.05 and _time >= IMPACT:
			power = maxf(power, b.strength * (1.0 - smoothstep(IMPACT, IMPACT + 0.16, _time)))
		if power < 0.022:
			continue
		var start := _roots[_outlet_index(b.origin, b.contact)]
		_trace(start, b.contact, _channels[b.path], power, 6.1 + 3.2 * b.strength, b.spread, smoothstep(-0.135, 0.0, age))
		_spark(start, 23.0, 0.52 * power)
		if age >= 0.0:
			_spark(b.contact, 47.0, power)
			_light(b.contact, Vector2(10, 0), Vector2(0, 58), 0.83 * power, 0.08)


func _outlet_index(level: int, contact: Vector2) -> int:
	if _paths.surfaces.is_empty():
		return level
	return level + (3 if contact.x < width * 0.5 else 6)


func paint() -> void:
	var age := _time - IMPACT
	var launch := _roots[_outlet_index(_primary, _entry)]
	_cascade()
	if _stress > 0.0 and age < 0.0:
		_spark(launch, 27.0 + 24.0 * _stress, _stress * (0.42 + 0.21 * sin(seconds * 49)))
		_spark(_entry, 34.0, _stress * 0.56)
		# A corona curls around the charged exit before the leader escapes.
		var curls := 3 if _paths.surfaces.is_empty() else 0
		for i in curls:
			var k := pulse(age + i * 0.16, -0.5, -0.31, -0.26, -0.10)
			var other := launch.lerp(_roots[0 if _primary > 0 else 2], 0.23 + i * 0.075)
			var bow := _bows[(_pattern + i) % _bows.size()]
			if i == 1:
				_trace(other, launch, bow, k * 0.69, 5.2, 1.37)
			else:
				_trace(launch, other, bow, k * 0.77, 5.6, 1.42)
		_spray(launch, age + 0.46, 0.0)
	_hit(launch, _entry, age, _strike, _pattern % _channels.size(), true)
	var secondary := _roots[_outlet_index(0 if _primary > 0 else 2, _sink)]
	_hit(secondary, _sink, (age - _delay) * 1.36, _return, (_pattern + 3) % _channels.size(), false)
	_rim_arcs(age)
	_buttons(_time - LEAP)
	_price_arc(_roots[0], Vector2(width - INSET, rim + 1.0))
	_spray(point(price), _time - LAND, 0.0)
	if _shock_age < 0.39:
		var power := _stroke(_shock_age * 1.96)
		_trace(_electrode, _shock, _channels[(_pattern + 6) % _channels.size()], power, 10.1, 0.78)
		_spark(_electrode, 52.0, power)
		_spark(_shock, 65.0, power)
		_spray(_shock, _shock_age, 0.0)
