extends "res://scripts/astra/legend_stage.gd"

const PlaneView := preload("res://scripts/astra/legend_levitation_plane.gd")
const Orbit := preload("res://scripts/astra/legend_levitation_orbit.gd")
const Builder := preload("res://scripts/astra/legend_levitation_mesh.gd")
# Sfx.SAMPLES: rumble, light, geo_ring, heart_lub, knock. Card-owned tails.
const TAKES := [
	preload("res://assets/audio/sfx/bfh1_rock_falling_04.ogg"),
	preload("res://assets/audio/sfx/bowl_ping.ogg"),
	preload("res://assets/audio/sfx/impactGlass_light_001.ogg"),
	preload("res://assets/audio/sfx/impactPunch_heavy_000.ogg"),
	preload("res://assets/audio/sfx/impactMining_000.ogg")
]

var _plane: PlaneView
var _mounting := false
var _orbit: Orbit
var _art := Builder.new()
var _seed: int
var _dye: Color
var _air := ShaderMaterial.new()
var _dust := ShaderMaterial.new()
var _sky: MeshInstance3D
var _bounce: OmniLight3D
var _voices: Array[AudioStreamPlayer] = []
var _items: Array[Control] = []
var _time := 0.0
var _land := 7.65
var _rise := 2.85
var _speed := 0.71
var _tap := -100.0
var _side := 1.0
var _rest := 0.0
var _placed := INF
var _floor := 0.0
var _span := 80.0
var _grit := 0.0
var _kick := 0.0
var _zoom_fade := 1.0


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	fx._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	var glow: Color = ctx.stone.get_meta("glow", Color("605050"))
	var sid := String(ctx.data.get("sid", ""))
	var dye := Data.sp_color(sid) if Data.SP.has(sid) else glow
	if ctx.stone.has_meta("skull_genes"): dye = Color("c29f78")
	fx._dye = glow.lerp(dye, 0.54)
	fx.install(ctx, "levitation")


func setup_job() -> Callable:
	var parts := []
	var local := stone.global_transform.affine_inverse()
	for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or part.has_meta("gene"): continue
		var xf := local * part.global_transform
		var b := xf * part.get_aabb()
		if b.size.length() < reach * 0.075: continue
		var rank := b.size.length()
		match part.name:
			&"cranium": rank += 100.0
			&"NativeGold", &"Specularite": rank += 50.0
			&"Points", &"VioletQuartz": rank += 25.0
		parts.append({mesh = part.mesh, xf = xf, rank = rank, name = part.name,
				mat = part.get_active_material(0), base = part.has_meta("base")})
	return _art.build.bind(parts, _seed, _dye)


func prepare(step: int) -> void:
	match step:
		1:
			# Wait for the badges to finish laying out. Allocating the picture at
			# the provisional height would throw away a full render target.
			_mounting = true
			_plane = PlaneView.new()
			_plane.mount(card, view)
			_mounting = false
			_dust.shader = preload("res://shaders/astra_levitation_dust.gdshader")
			_dust.set_shader_parameter("sand", _dye.lerp(Color("ffe3bc"), 0.57))
			material = _dust
			_air.shader = preload("res://shaders/astra_levitation_air.gdshader")
			_air.render_priority = -119
			var hue := _dye.srgb_to_linear()
			_air.set_shader_parameter("tint", Vector3(hue.r, hue.g, hue.b) / maxf(hue.v, 0.01))
			_sky = MeshInstance3D.new()
			var screen := QuadMesh.new()
			screen.size = Vector2(70.0, 70.0)
			_sky.mesh = screen
			_sky.position.z = -35.0
			_sky.layers = SpecStudio.BACKDROP
			_sky.material_override = _air
			_sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cam.add_child(_sky)
			_bounce = OmniLight3D.new()
			_bounce.light_color = _dye.lerp(Color("ffddad"), 0.51)
			_bounce.light_energy = 0.0
			_bounce.omni_range = reach * 0.94
			cam.add_child(_bounce)
		2:
			_orbit = Orbit.new()
			_orbit.setup(_plane, _art.pieces, _seed)
		3:
			for sample in TAKES:
				var player := AudioStreamPlayer.new()
				player.stream = sample
				add_child(player)
				_voices.append(player)
			# Move the strip with its underline. Never touch the name's own scrolling label.
			_items.append(title_label.get_parent())
			for c in info.find_children("*", "Control", true, false):
				if (c is Button or c is Label) and not _inside_button(c): _items.append(c)


func _inside_button(c: Control) -> bool:
	var parent := c.get_parent()
	while parent != info:
		if parent is Button: return true
		parent = parent.get_parent()
	return false


func _play(i: int, db: float, pitch: float) -> void:
	if Save.d.get("mute", false) or not is_visible_in_tree(): return
	var v := _voices[i]
	v.volume_db = db
	v.pitch_scale = pitch
	v.play()


func touch() -> void:
	var press := (view as SpecView)._press
	_side = 1.0 if press.x >= view.size.x * 0.5 else -1.0
	_tap = seconds
	Sfx.buzz(30)
	_play(2, -13.0, 0.91)
	_play(1, -13.0, 1.26 + 0.18 * press.x / view.size.x)


static func _jump(age: float, peak: float) -> float:
	if age <= 0.0 or age > 10.0 * peak: return 0.0
	return (age / peak) * exp(1.0 - age / peak)


func advance(dt: float) -> void:
	if not is_visible_in_tree() or Save.d.get("mute", false):
		for player in _voices:
			if player.playing: player.stop()
	_time += dt
	if _time >= _land + 1.62:
		_time -= _land + 1.62
		_land = 7.6 + 0.86 * sin(seconds * 0.53)
		_rise = 2.93 + 0.44 * cos(seconds * 0.83)
		_speed = 0.73 + 0.14 * sin(seconds * 0.87)
	var t := _time
	var age := seconds - _tap
	var down := t - _land
	if t >= 0.29 and t - dt < 0.29: _play(0, -25.0, 0.80)
	if t >= 0.91 and t - dt < 0.91: _play(1, -16.0, 0.69 + 0.04 * sin(seconds))
	if down >= 0 and down < dt:
		_play(3, -11.0, 0.56)
		_play(4, -15.0, 0.82)
	if down >= 0.17 and down - dt < 0.17: _play(0, -22.0, 1.23)
	_kick = _jump(age, 0.16)
	var recoil := sin(10.2 * age) * exp(-2.74 * age)
	var settle := _jump(down, 0.12)
	var floaters := pulse(t, 0.11, 1.88, _land - 1.12, _land + 0.68)
	_grit = minf(1.0, floaters + 0.78 * _kick + 0.25 * settle)
	var flight := pulse(t, 0.43, _rise - 0.65, _land - 1.45, _land + 0.12)
	var travel := pulse(t, _rise - 0.65, _rise + 0.13, _land - 2.18, _land - 1.45)
	var levity := pulse(t, 0.94, _rise + 0.54, _land - 1.64, _land + 0.19)
	var h := levity * (15.8 + 3.2 * sin(seconds * 1.51 + 1.2)) + 15.0 * _jump(age - 0.056, 0.19)
	h += 2.5 * _jump(down - 0.19, 0.13)
	var rock := Vector2(_side * 0.115, -0.082) * recoil
	_plane.float_case(dt, seconds, levity, h, rock)
	var lift := smoothstep(0.61, _rise, t)
	# Falling accelerates right up to contact, with one small after-bounce.
	var fall := clampf(1.0 + down / 1.98, 0.0, 1.0)
	lift *= (1.0 - fall * fall) * (0.96 + 0.07 * sin(seconds * 2.21))
	_position_stone(lift, settle)
	_orbit.fly(dt, seconds, width, rim, _floor, flight, _grit, travel, _kick, _speed)
	_drift(floaters, age, down)


func _position_stone(lift: float, settle: float) -> void:
	# SpecView writes the live pivot each frame. Translate after it, in
	# screen points, leaving the player's yaw, tilt and zoom fully in charge.
	if stone.position.y != _placed: _rest = stone.position.y
	stone.position.y = _rest
	var zoom := (view as SpecView)._zoom
	_zoom_fade = 1.0 - smoothstep(1.0, 1.5, zoom)
	var xf := cam.get_camera_transform().affine_inverse() * stone.global_transform
	var focal := minf(view.size.x, view.size.y) * 0.5 / tan(deg_to_rad(cam.fov) * 0.5)
	var top := INF
	var bottom := -INF
	var extent := 0.0
	for p in xf * _art.contour:
		var ratio := focal / maxf(0.1, -p.z)
		var y := 0.5 * view.size.y - p.y * ratio
		top = minf(top, y)
		bottom = maxf(bottom, y)
		extent = maxf(extent, absf(p.x * ratio))
	if not is_finite(top): return
	var origin := point(view, Vector2.ZERO)
	var sill := rim - origin.y - 21.0
	var rest := clampf(sill - bottom, -15.0, 13.0) * _zoom_fade * smoothstep(0.0, 0.36, seconds)
	var free := maxf(0.0, top + rest - 54.0)
	var up := minf(47.0, free * 0.75) * lift + 4.3 * settle
	up = minf(free, up + 23.0 * _kick) * _zoom_fade
	var distance := -xf.origin.z / focal
	stone.position.y = _rest + (up - rest) * distance
	_placed = stone.position.y
	_floor = origin.y + minf(bottom + rest, sill)
	_span = clampf(extent * 0.86, 46.0, 112.0)
	var foot := Vector2(view.size.x * 0.5, _floor - origin.y)
	_air.set_shader_parameter("foot", foot)
	_air.set_shader_parameter("window_size", view.size)
	_air.set_shader_parameter("span", _span)
	_air.set_shader_parameter("time", seconds)
	_air.set_shader_parameter("density", smoothstep(0.0, 0.52, seconds))
	_air.set_shader_parameter("lift", minf(1.0, lift + 0.49 * _kick))
	_bounce.position = Vector3(0, -(foot.y - view.size.y * 0.5 + 8.0) * distance, xf.origin.z + 0.37)
	_bounce.light_energy = 0.83 * (lift + 0.46 * _kick) * _zoom_fade


func _drift(amount: float, age: float, down: float) -> void:
	var centre := Vector2(width * 0.5, rim * 0.54)
	for i in _items.size():
		var c := _items[i]
		if not is_instance_valid(c) or not c.is_visible_in_tree(): continue
		var phase := i * 1.87
		var delay := point(c).distance_to(centre) / 490.0
		var hop := _jump(age - delay, 0.114)
		var dy := (sin(seconds * 1.21 + phase) * 1.88 - 1.14) * amount
		dy -= 7.0 * hop + 2.7 * _jump(down - delay * 0.5, 0.115)
		var dx := cos(seconds * 0.77 + phase) * amount * 0.96
		var turn := 0.013 * sin(phase + seconds) * (amount + hop)
		# The badges are still fading in when first moved: follow their live tint, never a remembered one.
		if _poses.has(c): _poses[c].tint = c.modulate
		pose(c, Vector2(dx, dy), Vector2.ONE, turn)


func paint() -> void:
	var power := _grit * _zoom_fade
	if power < 0.01: return
	_dust.set_shader_parameter("motion", Vector4(seconds, power, _kick, _span))
	_dust.set_shader_parameter("foot", Vector2(width * 0.5, _floor))
	draw_mesh(_art.powder, null)


func _exit_tree() -> void:
	if _mounting: return
	for player in _voices: player.stop()
	if is_instance_valid(stone) and stone.position.y == _placed: stone.position.y = _rest
	for n in [_sky, _bounce, _orbit]:
		if is_instance_valid(n): n.queue_free()
	super._exit_tree()
