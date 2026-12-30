# A pendant forms on the host rock. After the neck breaks it has its own
# momentum. Each splash cools independently, under the writing on the slate.
extends "res://scripts/astra/legend_stage.gd"

const MAX_TRIANGLES := 62000
const SLOTS := 5
const GRAVITY := 1050.0
const STAIN_LIFE := 6.7
const METAL_INSET := Reveal.CARD_PAD + 15.0
const SLATE := 4.0  # split just below the divider, in points from the drop's landing height
var _field := Field.new()
var _parts: Array[MeshInstance3D] = []
var _bed: AABB
var _triangles := 0
var _under: Node2D
var _light: Node2D
var _beads := PackedVector4Array()
var _last_bead := -1
var _rng := RandomNumberGenerator.new()
var _marks := PackedVector4Array()
var _slot := 0
var _side := 0.0
var _radius := 0.0
var _form := 0.0
var _age := -0.46
var _root := Vector2.ZERO
var _centre := Vector2.ZERO
var _speed := Vector2.ZERO
var _boost := 0.0
var _heat := 0.0
var _landed := -10.0
var _stoked := -10.0
var _sprout := Vector2.ZERO
var _last_crackle := -10.0
var _rumble: AudioStreamPlayer
var _hiss: AudioStreamPlayer
var _crackle: AudioStreamPlayer
var _knock: AudioStreamPlayer


class Field:
	var furnace := ShaderMaterial.new()
	var spill := ShaderMaterial.new()
	var fire: AudioStream

	# Private resources only. Both shaders participate in Spec's card warm-up.
	func read() -> void:
		var map: Texture2D = load("res://assets/astra/legend_basalt.png")
		furnace.shader = load("res://shaders/astra_legend_furnace.gdshader")
		furnace.set_shader_parameter("basalt", map)
		furnace.render_priority = 79
		spill.shader = load("res://shaders/astra_legend_spill.gdshader")
		spill.set_shader_parameter("basalt", map)
		fire = load("res://assets/audio/amb/copper/furnace.ogg")


static func attach(ctx: Dictionary) -> void:
	# The accepted effect is card_lava_forge.gd (30.12). `lava=old` shows the first one, to compare.
	if not OS.get_cmdline_user_args().has("lava=old"):
		var forge: GDScript = load("res://scripts/astra/card_lava_forge.gd")
		if forge.call("has_rock", ctx.stone):
			forge.new().start(ctx)
		return
	var effect = load("res://scripts/astra/card_lava.gd").new()
	effect._rng.seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	effect.install(ctx, "lava")


func setup_job() -> Callable:
	return _field.read


func prepare(step: int) -> void:
	match step:
		1:
			_field.furnace.set_shader_parameter("centre", bounds.get_center())
			_field.furnace.set_shader_parameter("span", bounds.size.max(Vector3.ONE * 0.001))
			_field.furnace.set_shader_parameter("from_world", stone.global_transform.affine_inverse())
			_choose_surfaces()
			_bind_surfaces(0, 1)
		2:
			_bind_surfaces(1, 4)
			material = _field.spill
			_field.spill.set_shader_parameter("divider_radius", Reveal.INFO_R + Reveal.CARD_PAD)
			_marks.resize(SLOTS)
			_beads.resize(3)
			_light = Node2D.new()
			_light.material = FxLayer.add_material()
			_light.draw.connect(_reflections)
			add_child(_light)
			# The slate is the first child. A Node2D does not take part in
			# PanelContainer layout or intercept taps on labels and buttons.
			_under = Node2D.new()
			_under.material = material
			_under.draw.connect(_paint_below)
			info.add_child(_under)
			info.move_child(_under, 1)
		3:
			_bind_surfaces(4, 9)
			_rumble = AudioStreamPlayer.new()
			_hiss = AudioStreamPlayer.new()
			_crackle = AudioStreamPlayer.new()
			_knock = AudioStreamPlayer.new()
			for voice in [_rumble, _hiss, _crackle, _knock]:
				add_child(voice)
			_rumble.stream = _field.fire
			_next_drop()
			if _meter:
				print("[astra.legend] lava shells=", inner.get_child_count(), " triangles<=", _triangles)


func _choose_surfaces() -> void:
	# Batches mark host rock separately. Without a host, use the lowest
	# substantial part of the specimen (e.g. the jaw of a skull).
	var local := stone.global_transform.affine_inverse()
	var best := -INF
	_bed = bounds
	for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not part.visible or not part.mesh is ArrayMesh or part.has_meta("gene"):
			continue
		var b := (local * part.global_transform) * part.get_aabb()
		if b.size.length() < 0.19 * reach:
			continue
		_parts.append(part)
		var score := (2.0 * reach if part.has_meta("base") else 0.0) - b.position.y + 0.09 * b.size.length()
		if score > best:
			best = score
			_bed = b
	_parts.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		if a.has_meta("base") != b.has_meta("base"):
			return a.has_meta("base")
		return a.get_aabb().get_volume() > b.get_aabb().get_volume())


func _bind_surfaces(first: int, last: int) -> void:
	var local := stone.global_transform.affine_inverse()
	for i in range(first, mini(_parts.size(), last)):
		var src := _parts[i]
		var count := 0
		var shape := src.mesh as ArrayMesh
		for surface in shape.get_surface_count():
			count += ceili(maxi(shape.surface_get_array_index_len(surface), shape.surface_get_array_len(surface)) / 3.0)
		if _triangles + count > MAX_TRIANGLES:
			continue
		_triangles += count
		var copy := MeshInstance3D.new()
		copy.mesh = shape
		copy.material_override = _field.furnace
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = local * src.global_transform
		inner.add_child(copy)
		copy.set_instance_shader_parameter("host", 1.0 if src.has_meta("base") else 0.0)


func _next_drop() -> void:
	var sign_x := -1.0 if _side > 0 else 1.0
	_side = sign_x * _rng.randf_range(0.13, 0.55)
	_radius = _rng.randf_range(7.5, 11.6)
	_form = 0.43 + _radius * 0.045
	_speed = Vector2.ZERO


func touch() -> void:
	_boost = 1.0
	if seconds - _stoked > 0.86:
		_stoked = seconds
		_sprout = project(_bed.get_center())
	# Stoke an existing drop; repeated taps cannot restart it or stack sounds.
	if _age < 0.0 and seconds - _landed >= 0.42:
		_age = minf(-0.001, _age + 0.65)


func _play(voice: AudioStreamPlayer, key: String, gain: float, pitch: float) -> void:
	var sample: Dictionary = Sfx.SAMPLES[key]
	voice.stream = Sfx._sample(sample.f[0])
	voice.volume_db = float(sample.db) + gain
	voice.pitch_scale = pitch
	voice.play()


func _audio(hit: bool, charge: bool) -> void:
	if not is_visible_in_tree() or not view.is_visible_in_tree() or card.is_queued_for_deletion() or Save.d.get("mute", false):
		for voice in [_rumble, _hiss, _crackle, _knock]:
			if voice.playing:
				voice.stop()
		return
	_rumble.volume_db = -22.5 + 11.5 * _heat
	if (charge or seconds - _stoked <= 0.055) and seconds - _last_crackle > 1.14:
		_last_crackle = seconds
		_play(_crackle, "yaga_sizzle", -3.2, 1.80 - _radius * 0.087 + 0.13 * _side)
		if not _rumble.playing:
			_rumble.play()
	if hit:
		var landed := _marks[posmod(_slot - 1, SLOTS)]
		var size_k := (landed.z - 7.5) / 4.1
		_play(_hiss, "steam_hiss", -9.0 + 4.0 * size_k, 0.89 - 0.28 * size_k + 0.32 * landed.w)
		_play(_knock, "heart_lub" if landed.w > 0.42 else "heart_dub", -1.0, 0.94 - 0.26 * size_k)


func advance(dt: float) -> void:
	rim -= Reveal.CARD_PAD * 0.65
	_boost = move_toward(_boost, 0.0, 1.12 * dt)
	var previous := _age
	_age += dt * (1.0 + (0.66 * _boost if _age < _form else 0.0))
	var charge := previous < 0.0 and _age >= 0.0
	var grow := clampf(_age / _form, 0.0, 1.0)
	var hit := false
	# The support point of an ellipsoid in screen-down direction follows
	# both drag axes, without reading any vertices back from the GPU.
	var local := stone.global_transform.affine_inverse()
	var radii := _bed.size * 0.5
	var down := (radii * (local.basis * -cam.global_basis.y)).normalized()
	var right := (radii * (local.basis * cam.global_basis.x)).slide(down).normalized()
	var vent := _bed.get_center() + radii * (down * sqrt(1.0 - _side * _side) * 0.91 + right * _side)
	# Smaller beads shed from other low points. Once free they too fall
	# in screen gravity, with no second hiss for the little splashes.
	var cycle := floori(seconds / 0.56)
	if cycle != _last_bead:
		_last_bead = cycle
		var side := 0.59 * sin(1.0 + cycle * 4.66)
		var lower := project(_bed.get_center() + radii * (down * sqrt(1.0 - side * side) * 0.89 + right * side))
		_beads[cycle % 3] = Vector4(clampf(lower.x, 33.0, width - 33.0), minf(lower.y - 3.0, rim - 23.0), seconds, 1.95 + 0.65 * sin(1.8 * cycle))
	var mouth := project(vent)
	mouth.x = clampf(mouth.x, 40.0, width - 40.0)
	mouth.y = minf(mouth.y - 7.0, rim - 33.0)
	var drift := (mouth.x - _root.x) / maxf(dt, 0.001)
	if previous < _form:
		_root = mouth
		var length := minf(2.35 * _radius, rim - _root.y - 1.8 * _radius)
		_centre = _root + Vector2(0, length * (0.54 * grow + 0.46 * grow * grow * grow))
		_speed = Vector2(clampf(drift, -35.0, 35.0), 1.92 * length / _form)
	if _age >= _form:
		# The drop is free. Do not bend the trajectory if the player spins the stone.
		var step := minf(_age - _form, dt)
		_centre += (_speed + Vector2.DOWN * GRAVITY * step * 0.5) * step
		_speed.y += GRAVITY * step
		if _centre.y + 1.33 * _radius >= rim:
			_marks[_slot] = Vector4(clampf(_centre.x, 36.0, width - 36.0), seconds, _radius, _rng.randf())
			_slot = (_slot + 1) % SLOTS
			hit = true
			_landed = seconds
			_age = -_rng.randf_range(0.75, 1.65)
			_next_drop()
	var feeding := pulse(_age, -0.45, _form * 0.71, _form - 0.09, _form + 0.14)
	_heat = minf(1.0, smoothstep(0.0, 0.73, seconds) * (0.56 + 0.073 * sin(seconds * 2.64)
		+ 0.26 * feeding + 0.49 * _boost))
	_audio(hit, charge)
	_field.furnace.set_shader_parameter("from_world", local)
	_field.furnace.set_shader_parameter("source", vent)
	_field.furnace.set_shader_parameter("heat", _heat)
	_field.furnace.set_shader_parameter("supply", maxf(feeding, 0.75 * _boost))
	_field.furnace.set_shader_parameter("phase", seconds)
	_field.spill.set_shader_parameter("phase", seconds)
	_field.spill.set_shader_parameter("ledge", rim)
	_field.spill.set_shader_parameter("frame", Vector4(width, card.size.y, Reveal.CARD_R, Reveal.CARD_PAD))
	_field.spill.set_shader_parameter("heat", _heat)
	_field.spill.set_shader_parameter("marks", _marks)
	if _age > 0.0:
		_field.spill.set_shader_parameter("root", _root)
		_field.spill.set_shader_parameter("drop", Vector4(_centre.x, _centre.y, _radius * smoothstep(0.0, 0.62, grow), _age - _form))
	_under.transform = info.get_global_transform().affine_inverse() * get_global_transform()
	_under.queue_redraw()
	_light.queue_redraw()
	var warmth := _heat + 0.21 * maxf(0.0, 1.0 - (seconds - _landed) * 1.6)
	pose(title_label, Vector2.ZERO, Vector2.ONE, 0.0, Color.WHITE.lerp(Color(1.38, 0.73, 0.42), warmth))


# One small quad per region. The integer part of U selects the material.
func _quad(layer: Node2D, kind: int, p: Vector2, half_size: Vector2, tint := Color.WHITE) -> void:
	var a := p - half_size
	var b := p + half_size
	layer.draw_primitive(PackedVector2Array([a, Vector2(b.x,a.y), b, Vector2(a.x,b.y)]),
		PackedColorArray([tint]), PackedVector2Array([Vector2(kind,0), Vector2(kind+1,0), Vector2(kind+1,1), Vector2(kind,1)]))


func _paint_below() -> void:
	# The spill and the lettering both sit on top of the reflected heat.
	_divider(_under, SLATE, METAL_INSET)
	if seconds - _landed >= STAIN_LIFE:
		return
	# Only visit the area the runnels could reach, including glow and soot.
	var x0 := width
	var x1 := 0.0
	var bottom := 17.0
	for mark in _marks:
		if mark.z > 0.0 and seconds - mark.y < STAIN_LIFE:
			var margin := 5.6 * mark.z + 17.0
			x0 = minf(x0, mark.x - margin)
			x1 = maxf(x1, mark.x + margin)
			bottom = maxf(bottom, mark.z * (3.15 + 2.68 * mark.w) + 18.0)
	if x1 > x0:
		_quad(_under, 0, Vector2((x0 + x1) * 0.5, rim + (SLATE + bottom) * 0.5), Vector2((x1 - x0) * 0.5, (bottom - SLATE) * 0.5))


func _embers(p: Vector2, t: float, radius: float, power: float, splash: bool) -> void:
	for i in (16 if splash else 24):
		var k := float(i)
		var u := t * (1.4 + 0.49 * sin(7.5 * k)) if splash else fposmod(t * (0.45 + 0.13 * cos(k * 3.8)) + k * 0.618, 1.0)
		if u >= 1.0:
			continue
		var pos: Vector2
		if splash:
			pos = p + Vector2(sin(k * 4.2) * (4.1 + 2.0 * sin(k * 1.9)) * u, -(11.0 + 6.0 * cos(k * 3.1)) * u * (1.0 - u)) * radius
		else:
			var drift := 9.0 * sin(2.45 * k + u * 5.1) + u * (1.0 - u) * 58.0 * cos(k * 2.4)
			pos = p + Vector2(cos(k * 1.73) * radius + drift, -(54.0 + 103.0 * (0.5 + 0.5 * sin(k * 2.38))) * u * u)
		var r := (3.4 if splash else 2.4) + 1.1 * cos(k * 8.53)
		_quad(self, 4, pos, Vector2(r, r * (1.16 + 0.47 * u)), Color(1.0 - u * 0.85, 0, 0, power * pulse(u, 0.0, 0.08, 0.42, 1.0)))


func _bounce(p: Vector2, radius: Vector2, strength: float) -> void:
	_light.draw_texture_rect(GemArt.glow_tex(), Rect2(p - radius, radius * 2.0), false, Color(1.0, 0.32, 0.046, strength))


func _reflections() -> void:
	if seconds <= 0.0:
		return
	_bounce(project(_bed.get_center()), Vector2(158, 111), 0.22 * _heat)
	if _age > 0.0:
		var k := smoothstep(0.0, _form * 0.51, _age)
		_bounce(_centre, Vector2(44, 37), 0.35 * k)
		_bounce(Vector2(_centre.x, rim), Vector2(44, 12), k * 0.37 * (1.0 - smoothstep(0.0, 65.0, rim - _centre.y)))
	for mark in _marks:
		var t := seconds - mark.y
		if mark.z > 0.0 and t < 2.7:
			var p := Vector2(mark.x, rim)
			_bounce(p, Vector2(97, 37), 0.34 * (1.0 - smoothstep(0.0, 1.54, t)))
			_bounce(p, Vector2(48, 14), 0.38 * (1.0 - smoothstep(0.05, 2.7, t)))


func _spray() -> void:
	for bead in _beads:
		if bead.w < 0.1:
			continue
		var age := seconds - bead.z
		var u := maxf(0.0, age - 0.18)
		var travel := sqrt(2.0 * maxf(0.1, rim - bead.y - bead.w) / GRAVITY)
		if age <= 0.0:
			continue
		if u < travel:
			var p := Vector2(bead.x, bead.y + 0.5 * GRAVITY * u * u)
			var r := bead.w * smoothstep(0.0, 0.22, age)
			_quad(self, 10, p, Vector2(r * 2.7, r * (3.3 + u * 4.1)))
		elif u < travel + 0.28:
			var k := (u-travel) / 0.28
			_quad(self, 10, Vector2(bead.x, rim), Vector2(9.0 + k * 9.0, 4), Color(1,1,1,1.0-k))


func _divider(layer: Node2D, y0: float, y1: float) -> void:
	_quad(layer, 8, Vector2(width * 0.5, rim + (y0 + y1) * 0.5), Vector2(width * 0.5 - METAL_INSET, (y1 - y0) * 0.5))


# Four disjoint strips cover the case and its warm reflections, including
# the corners. The divider meets the side strips without a second blend.
func _paint_metal() -> void:
	var lip := METAL_INSET
	var outer := 13.0
	var half := card.size * 0.5
	var middle := (lip - outer) * 0.5
	var band := (lip + outer) * 0.5
	for y in [middle, card.size.y - middle]:
		_quad(self, 8, Vector2(half.x, y), Vector2(half.x + outer, band))
	for x in [middle, width - middle]:
		_quad(self, 8, Vector2(x, half.y), Vector2(band, half.y - lip))
	_divider(self, -METAL_INSET, SLATE)


func paint() -> void:
	_paint_metal()
	var bed := project(_bed.get_center())
	_embers(bed, seconds, width * 0.23, minf(1.0, _heat * 1.4), false)
	_spray()
	if seconds - _stoked < 0.98:
		_embers(_sprout, seconds - _stoked, 13.0, 1.0, true)
	if _age > 0.0:
		_quad(self, 2, _centre - Vector2.DOWN * 12.0, Vector2(38, 51))
	if seconds - _landed < STAIN_LIFE:
		var top := 31.0 + 18.0 * (1.0 - smoothstep(0.0, 0.29, seconds - _landed))
		_quad(self, 0, Vector2(width * 0.5, rim + (SLATE - top) * 0.5), Vector2(width * 0.5, (top + SLATE) * 0.5))
	for mark in _marks:
		var t := seconds - mark.y
		if mark.z <= 0.0 or t > 1.71:
			continue
		var p := Vector2(mark.x, rim)
		if t < 0.94:
			_embers(p, t, mark.z, 1.0, true)
		_quad(self, 6, p - Vector2(0, 49), Vector2(47, 51), Color(t / 1.71, mark.w, mark.z / 12.0, 1.0))


func _exit_tree() -> void:
	if is_instance_valid(_under) and not _under.is_queued_for_deletion():
		_under.queue_free()
	super._exit_tree()
