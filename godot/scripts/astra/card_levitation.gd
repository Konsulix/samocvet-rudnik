extends "res://scripts/astra/legend_stage.gd"

const PlaneView := preload("res://scripts/astra/legend_levitation_plane.gd")
const Orbit := preload("res://scripts/astra/legend_levitation_orbit.gd")
const Builder := preload("res://scripts/astra/legend_levitation_mesh.gd")
# Only the two tap samples from Sfx.SAMPLES (light and geo_ring).
const TAKES := [
	preload("res://assets/audio/sfx/bowl_ping.ogg"),
	preload("res://assets/audio/sfx/impactGlass_light_001.ogg")
]

var _plane: PlaneView
var _mounting := false
var _thumbnail: TextureRect
var _orbit: Orbit
var _art := Builder.new()
var _seed: int
var _species: String
var _colour: Color
var _shadow := ShaderMaterial.new()
var _voices: Array[AudioStreamPlayer] = []
var _items: Array[Control] = []
var _tap := -100.0
var _side := 1.0
var _rest := 0.0
var _placed := INF
var _kick := 0.0
var _patch := Rect2()


static func attach(ctx: Dictionary) -> void:
	var fx := new()
	fx._seed = int(ctx.data.get("astra_seed", ctx.data.get("seed", 0)))
	fx._species = String(ctx.data.get("sid", ""))
	fx._colour = Data.sp_color(fx._species) if Data.SP.has(fx._species) else Color.WHITE
	fx.install(ctx, "levitation")


func setup_job() -> Callable:
	# SpecView is fading out its stand-in. The live stone is already visible
	# and will leave that stationary copy behind as soon as it starts to float.
	for child in view.get_children():
		if child is TextureRect and child.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED \
				and child.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS and child.visible:
			_thumbnail = child
			_thumbnail.hide()
			break
	var parts := []
	var glass := {}
	var local := stone.global_transform.affine_inverse()
	for part: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or not part.mesh is ArrayMesh or part.has_meta("gene"): continue
		var xf := local * part.global_transform
		var b := xf * part.get_aabb()
		if b.size.length() < reach * 0.075: continue
		var mat := part.get_active_material(0)
		var rank := b.size.length()
		match part.name:
			&"cranium": rank += 100.0
			&"NativeGold", &"Specularite": rank += 50.0
		# Copy only the common optical maps, never the trait uniforms.
		if mat is ShaderMaterial:
			if _species == "amethyst" and part.name == &"VioletQuartz":
				glass = {shader = mat.shader, fields = mat.get_shader_parameter("fields")}
			elif _species == "quartz" and part.name == &"Points":
				glass = {shader = mat.shader, veils = mat.get_shader_parameter("veils"),
						striae = mat.get_shader_parameter("striae")}
		parts.append({mesh = part.mesh, xf = xf, rank = rank, name = part.name,
				mat = mat, base = part.has_meta("base")})
	var habit := String(Data.HABIT.get(_species, "prism"))
	return _art.build.bind(parts, _seed, _species, habit, _colour, glass)


func prepare(step: int) -> void:
	match step:
		1:
			# Wait for the badges to finish laying out. Allocating the picture at
			# the provisional height would throw away a full render target.
			_mounting = true
			_plane = PlaneView.new()
			_plane.mount(card, view)
			_mounting = false
			_shadow.shader = preload("res://shaders/astra_levitation_air.gdshader")
			material = _shadow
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
	_play(1, -13.0, 0.91)
	_play(0, -13.0, 1.26 + 0.18 * press.x / view.size.x)


static func _jump(age: float, peak: float) -> float:
	if age <= 0.0 or age > 10.0 * peak: return 0.0
	return (age / peak) * exp(1.0 - age / peak)


func advance(dt: float) -> void:
	if not is_visible_in_tree() or Save.d.get("mute", false):
		for player in _voices:
			if player.playing: player.stop()
	var age := seconds - _tap
	_kick = _jump(age, 0.16)
	var recoil := sin(10.2 * age) * exp(-2.74 * age)
	var rock := Vector2(_side * 0.115, -0.082) * recoil
	var appear := smoothstep(0.0, 0.36, seconds)
	var h := 15.8 + 5.4 * sin(seconds * 1.24 + 0.7)
	_plane.float_case(dt, seconds, h * appear + 15.0 * _jump(age - 0.056, 0.19), rock)
	_position_stone(appear)
	_orbit.fly(dt, seconds, width, card.size.y, rim, _kick)
	_drift(appear, age)


func _position_stone(appear: float) -> void:
	# SpecView writes the live pivot each frame. Translate after it, in
	# screen points, leaving the player's yaw, tilt and zoom fully in charge.
	if stone.position.y != _placed: _rest = stone.position.y
	stone.position.y = _rest
	var zoom := (view as SpecView)._zoom
	var zoom_fade := 1.0 - smoothstep(1.0, 1.5, zoom)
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
	var sill := rim - origin.y - 28.0
	var rest := clampf(sill - bottom, -15.0, 13.0) * zoom_fade * appear
	var free := maxf(0.0, top + rest - 54.0)
	# Leave headroom for the impulse even on a tall crystal.
	var breath := 0.83 + 0.17 * sin(seconds * 1.78 - 0.5)
	var up := minf(47.0, free * 0.73) * breath * appear
	up = minf(free, up + 23.0 * _kick) * zoom_fade
	stone.position.y = _rest + (up - rest) * (-xf.origin.z / focal)
	_placed = stone.position.y
	var floor_y := origin.y + minf(bottom + rest, sill)
	if is_instance_valid(_orbit):
		_orbit.crumbs(Vector2(width * 0.5, origin.y + bottom + rest - up), clampf(extent, 50.0, 128.0), zoom_fade * appear)
	var altitude := up / 54.0
	var span := clampf(extent * 0.86, 46.0, 104.0)
	var radius := Vector2(span * (1.0 + 0.33 * altitude), 10.0 + 12.0 * altitude)
	var centre := Vector2(width * 0.5 + 6.0 * altitude, floor_y)
	_patch = Rect2(centre - radius, radius * 2.0)
	_shadow.set_shader_parameter("strength", smoothstep(4.0, 24.0, up) * (0.92 - 0.35 * altitude))


func _drift(amount: float, age: float) -> void:
	var centre := Vector2(width * 0.5, rim * 0.54)
	for i in _items.size():
		var c := _items[i]
		if not is_instance_valid(c) or not c.is_visible_in_tree(): continue
		var phase := i * 1.87
		var hop := 0.0
		if age < 2.5:
			var delay := point(c).distance_to(centre) / 490.0
			hop = _jump(age - delay, 0.114)
		var dy := (sin(seconds * 1.21 + phase) * 1.88 - 1.14) * amount
		dy -= 7.0 * hop
		var dx := cos(seconds * 0.77 + phase) * amount * 0.96
		var turn := 0.013 * sin(phase + seconds) * (amount + hop)
		# The badges are still fading in when first moved: follow their live tint, never a remembered one.
		if _poses.has(c): _poses[c].tint = c.modulate
		pose(c, Vector2(dx, dy), Vector2.ONE, turn)


func paint() -> void:
	if _patch.has_area(): draw_rect(_patch, Color.WHITE)


func _exit_tree() -> void:
	if _mounting: return
	if is_instance_valid(_thumbnail): _thumbnail.show()
	for player in _voices: player.stop()
	if is_instance_valid(stone) and stone.position.y == _placed: stone.position.y = _rest
	if is_instance_valid(_orbit): _orbit.queue_free()
	if seconds - _tap < 0.03: Input.vibrate_handheld(0)
	super._exit_tree()
