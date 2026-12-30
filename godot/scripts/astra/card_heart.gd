extends "res://scripts/astra/legend_stage.gd"

const Builder := preload("res://scripts/astra/legend_heart_mesh.gd")
const OPAQUE := ["skull", "hematite", "pyrite", "gold", "nativecu", "galena", "malachite",
	"chrysocolla", "azurite", "wood", "trilobite", "ammonite", "fern", "fulgurite", "obsidian"]
# The two Sfx.SAMPLES takes, kept on the card so their tails can be cut.
const TAKES := [preload("res://assets/audio/sfx/impactPunch_heavy_000.ogg"),
	preload("res://assets/audio/sfx/impactPunch_heavy_001.ogg")]
const HISTORY := 64
const SAMPLE := 1.0 / 60.0

var _art := Builder.new()
var _seed: int
var _colour: Color
var _opaque: bool
var _parts: Array[Dictionary] = []
var _frame := Transform3D.IDENTITY
var _air: MeshInstance3D
var _slate: MeshInstance2D
var _layout := Vector3.ZERO
var _voices: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _rush := 0.0
var _fast := false
var _next := 0.32
var _dub := INF
var _force := 0.0
var _start := -2.0
var _echo := false
var _power := 0.0
var _history := PackedFloat32Array()
var _head := 0
var _frac := 0.0
var _items: Array[Response] = []
var _scale := Vector2.ONE


# Only own the scale and pivot, never position, modulation or button state.
class Response:
	var item: Control
	var pivot: Vector2
	var base: Vector2
	var last: Vector2
	var amount: float

	func _init(c: Control, strength: float) -> void:
		item = c
		amount = strength
		pivot = c.pivot_offset
		base = c.scale
		last = base

	func apply(weight: float) -> void:
		if not item.scale.is_equal_approx(last) and not item.scale.is_equal_approx(base):
			return
		var factor := base * (1.0 + weight * amount)
		if factor == last: return
		item.pivot_offset = item.size * 0.5 if weight > 0.0 else pivot
		item.scale = factor
		last = factor


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	fx._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	var sid := String(ctx.data.get("sid", ""))
	var dye := Data.sp_color(sid) if Data.SP.has(sid) else Color.WHITE
	fx._colour = SpecLegend.heart_color(dye.srgb_to_linear())
	fx._opaque = String(ctx.data.get("astra", "")) in OPAQUE or ctx.stone.has_meta("skull_genes")
	fx.install(ctx, "heart")


func setup_job() -> Callable:
	_rng.randomize()
	_history.resize(HISTORY)
	var local := stone.global_transform.affine_inverse()
	var best := -INF
	var main: MeshInstance3D
	for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or part.has_meta("gene"):
			continue
		var xf := local * part.global_transform
		var b := xf * part.get_aabb()
		if b.size.length() < reach * 0.08: continue
		if _opaque:
			var kind := -1.0 if part.has_meta("base") else 0.0
			match part.name:
				&"cranium", &"mandible", &"teeth_up", &"teeth_low": kind = 1.0
				&"Specularite": kind = 2.0
				&"NativeGold": kind = 3.0
			_parts.append({mesh = part.mesh, xf = xf, kind = kind})
		elif not part.has_meta("base"):
			var score := b.end.y + 0.32 * b.size.y + (reach if part.has_meta("crystal") else 0.0)
			if score > best:
				best = score
				main = part
	heart = bounds.get_center()
	_frame = Transform3D(Basis.IDENTITY * reach, heart)
	if main:
		var xf := local * main.global_transform
		_frame = _chamber(main, xf)
		heart = _frame.origin
		_parts.append({mesh = main.mesh, xf = xf, kind = 4.0})
	return _art.build.bind(_colour, _seed)


# Use the builder's leading prism in a merged druse. The inverse spin in
# its optical material maps a facet back into that prism's coordinates.
func _chamber(part: MeshInstance3D, xf: Transform3D) -> Transform3D:
	var mat := part.get_active_material(0) as ShaderMaterial
	var violet := part.name == &"VioletQuartz"
	if mat and (violet or part.name == &"Points"):
		var anchors = mat.get_shader_parameter("anchors" if violet else "cores")
		if anchors is PackedVector4Array and not anchors.is_empty():
			var foot: Vector4 = anchors[0]
			var q: Vector4 = mat.get_shader_parameter("frames" if violet else "spins")[0]
			var shape: Vector4 = mat.get_shader_parameter("shapes" if violet else "traits")[0]
			var axes := Basis(Quaternion(q.x, q.y, q.z, q.w).inverse())
			var centre := Vector3(foot.x, foot.y, foot.z) + axes.y * (absf(shape.x) * foot.w * 0.53)
			return xf * Transform3D(axes * foot.w, centre)
	var b := part.get_aabb()
	var r := clampf(SpecLegend.heart_span(xf * b) * 0.48, 0.075 * reach, 0.21 * reach)
	return Transform3D(Basis.IDENTITY * r, xf * b.get_center())


func prepare(step: int) -> void:
	match step:
		1:
			_art.skin.set_shader_parameter("extent", reach)
			for part in _parts:
				var shell := MeshInstance3D.new()
				shell.mesh = part.mesh
				shell.transform = part.xf
				shell.material_override = _art.skin
				shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				inner.add_child(shell)
				shell.set_instance_shader_parameter("relief", part.kind)
			_parts.clear()
		2:
			_air = MeshInstance3D.new()
			var screen := QuadMesh.new()
			screen.size = Vector2(70.0, 70.0)
			_air.mesh = screen
			_air.position.z = -35.0
			_air.layers = SpecStudio.BACKDROP
			_air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_air.material_override = _art.air
			_air.hide()
			cam.add_child(_air)
			material = _art.bezel
			_slate = MeshInstance2D.new()
			_slate.mesh = _art.veins
			_slate.material = _art.lining
			info.add_child(_slate)
			info.move_child(_slate, 1)
		3:
			for take in TAKES:
				var voice := AudioStreamPlayer.new()
				voice.stream = take
				add_child(voice)
				_voices.append(voice)
			_items.append(Response.new(title_label, 0.026))
			for c in info.find_children("*", "Control", true, false):
				if c is Label and not c.get_parent() is BaseButton:
					_items.append(Response.new(c, 0.058 if c == price else 0.045))
			for c in buttons:
				_items.append(Response.new(c, 0.034))
			for c in view.get_children():
				if c is Button: _items.append(Response.new(c, 0.033))


func touch() -> void:
	_rush = 1.0
	# Keep a dub already promised. Shorten only the long diastole.
	_next = minf(_next, maxf(seconds + 0.035, _start + (0.23 if _echo else 0.47)))


func _strike(echo: bool, rush: float) -> void:
	_echo = echo
	_start = seconds
	if not echo:
		_force = lerpf(0.46, 1.0, rush) * _rng.randf_range(0.90, 1.07)
		_next = seconds + lerpf(1.58, 0.53, rush) * _rng.randf_range(0.91, 1.09)
		_dub = seconds + lerpf(0.30, 0.196, rush) * _rng.randf_range(0.93, 1.07)
	else:
		_dub = INF
		_force *= _rng.randf_range(0.52, 0.73)
	var sample: Dictionary = Sfx.SAMPLES.heart_dub if echo else Sfx.SAMPLES.heart_lub
	if not Save.d.get("mute", false):
		var voice := _voices[int(echo)]
		voice.pitch_scale = float(sample.pitch) * _rng.randf_range(0.94, 1.05) * (1.0 + 0.08 * rush)
		voice.volume_db = float(sample.db) + lerpf(-3.0, 5.0, rush) + _rng.randf_range(-0.9, 0.9)
		voice.play()
	Sfx.buzz(roundi(lerpf(4, 10, rush) if echo else lerpf(7, 19, rush)))


func advance(dt: float) -> void:
	var shown := is_visible_in_tree() and view.is_visible_in_tree() and not card.is_queued_for_deletion()
	if not shown or Save.d.get("mute", false):
		_silence()
	if not shown:
		_air.hide()
		_restore()
		return
	var viewer := view as SpecView
	var shaken := viewer._shake > 0.22 and Spec.heart_rush > 0.95
	var fast := absf(viewer.spin_v) > 4.0 or shaken
	if fast and not _fast: touch()
	_fast = fast
	_rush = move_toward(_rush, 0.0, dt * 0.1)
	var rush := smoothstep(0.0, 1.0, _rush)
	if seconds >= _dub:
		_strike(true, rush)
	elif seconds >= _next:
		_strike(false, rush)
	var t := seconds - _start
	var previous := _power
	var squeeze := pulse(t, 0.0, 0.046, 0.052, 0.125)
	var release_k := pulse(t, 0.05, 0.106, 0.12, 0.225)
	_power = _force * pulse(t, 0.0, 0.064, 0.078, 0.207 if not _echo else 0.26)
	_air.visible = _power > 0.0
	inner.visible = not _opaque or _power > 0.0
	_art.skin.set_shader_parameter("to_heart", (stone.global_transform * _frame).affine_inverse())
	_art.skin.set_shader_parameter("muscle", Vector3(_power, squeeze * _force, release_k * _force))
	_art.bezel.set_shader_parameter("beat", _power)
	_art.lining.set_shader_parameter("beat", _power)
	var focus := project(heart)
	var uv := (focus - point(view, Vector2.ZERO)) / view.size
	_art.air.set_shader_parameter("pool", Vector3(uv.x, uv.y, _power))
	var layout := Vector3(width, card.size.y, rim)
	if not _layout.is_equal_approx(layout):
		_layout = layout
		_slate.scale = info.size / Vector2(340, 190)
		_art.bezel.set_shader_parameter("frame", Vector4(width, card.size.y, rim - Reveal.CARD_PAD, Reveal.CARD_R))
	_respond(dt, previous, focus)


# Only the mechanical response travels. Interpolate through dropped frames,
# and read back the actual strokes even if the tempo has just changed.
func _respond(dt: float, previous: float, focus: Vector2) -> void:
	_frac += dt
	while _frac >= SAMPLE:
		_frac -= SAMPLE
		_head = (_head + 1) % HISTORY
		_history[_head] = lerpf(_power, previous, _frac / dt)
	if seconds > 0.3 and (card.scale.is_equal_approx(_scale) or card.scale.is_equal_approx(Vector2.ONE)):
		_scale = Vector2.ONE * (1.0 + 0.0075 * maxf(0.0, _power - 0.11))
		card.scale = _scale
	var inverse := get_global_transform().affine_inverse()
	for response in _items:
		var c := response.item
		if not is_instance_valid(c) or not c.is_visible_in_tree(): continue
		var centre := inverse * (c.get_global_transform() * (c.size * 0.5))
		var delay := clampf((focus.distance_to(centre) / 760.0 - _frac) / SAMPLE, 0, HISTORY - 2)
		var i := (_head + HISTORY - int(delay)) % HISTORY
		response.apply(lerpf(_history[i], _history[(i+HISTORY-1) % HISTORY], delay - int(delay)))


func paint() -> void:
	var w := card.size.x
	var h := card.size.y
	const D := 17.0
	for y in [0.0, h - D]:
		draw_rect(Rect2(0, y, w, D), Color.WHITE)
	for x in [0.0, w - D]:
		draw_rect(Rect2(x, D, D, h - 2.0 * D), Color.WHITE)
	draw_rect(Rect2(D, rim - D, w - 2.0 * D, D * 2.0), Color.WHITE)


func _silence() -> void:
	for voice in _voices:
		if is_instance_valid(voice) and voice.playing: voice.stop()


func _restore() -> void:
	if is_instance_valid(card) and card.scale.is_equal_approx(_scale):
		card.scale = Vector2.ONE
	for response in _items:
		if is_instance_valid(response.item): response.apply(0.0)


func _exit_tree() -> void:
	_silence()
	_restore()
	if is_instance_valid(_slate): _slate.queue_free()
	if is_instance_valid(_air): _air.queue_free()
	super._exit_tree()
