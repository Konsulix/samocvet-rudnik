class_name CardTrilobite
extends Control
## (11.12) The awakened trilobite's card — the deep sea (decided with the user, second go: one crawler walking over
## the card read as a sticker). The info panel's slate is the floor of a deep sea (shaders/card_tri_silt.gdshader:
## silt over a sand scan, ripple marks, burrows, shell grit, light from above, marine snow), and under the words three
## or four small trilobites of the stone's own kind crawl over it, each ploughing a furrow — two lobes of leg
## scratches, a Cruziana — pale and stirred, then hardening, at last settling back into the silt. A tap on one rolls
## it into a ball; now and then the shadow of a hunter glides over the floor and every one under it rolls up. Their
## bodies are 3D models of SpecTrilobite in one layer of their own, under the words (in the panel, over the floor).

const PX := 2.5                 # the layer's pixels a point
const PITCH := 0.55             # how far the camera leans from straight down
const COUNT := [3, 4]
const SPEED := 11.0             # pt/s
const TURN := 1.6               # rad/s
const STEP := 3.0               # a furrow point every so many points walked
const PER := 32                 # furrow points each

var card: Control
var view: SpecView
var info: Control
var find: Node3D
var data: Dictionary            # {f, rock} from the stone

var SIZE := 34.0                # their length on the card (pt)
var _vp: SubViewport
var _hold: Control
var _floor_r: ColorRect
var _rect: TextureRect
var _sm: ShaderMaterial
var _cm: ShaderMaterial          # the cover pass: the silt again, over them, as one burrows or rises
var _hollows: Array = []        # [pos, heading, born]
var _rim: ColorRect
var _frame_tex: Texture2D
var _cover: ColorRect
var _rm: ShaderMaterial
var _bugs: Array = []           # each: a Dictionary (see _new_bug)
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _hunt := {}                 # {p, d, t, len, sp}
var _hunt_next := 0.0
var _tap := Vector4(-999, -999, -99, 0)
var _hunt_span := 1.1           # the silhouette picture's side, in its body lengths
## (14.12) the moon pearl folded into the awakened one: its oysters' pearls (their materials) flash with the plankton
## — a tap's ring, the hunter's shadow passing, one rising out of the silt
var _pearls: Array = []
var _plamp: OmniLight3D           # the open oyster's pearl's lamp: it lights the slab as they flare
var _pflash := 0.0
var test_tap := -1.0
var test_hunt := -1.0
var test_dig := -1.0

static func attach(card_: Control, view_: SpecView, info_: Control, p: Node3D) -> void:
	var h: Node3D = p if p.has_meta("awaken") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("awaken"):
				h = n as Node3D
				break
	if h == null: return
	var ct := CardTrilobite.new()
	ct.card = card_
	ct.view = view_
	ct.info = info_
	ct.find = p
	ct.data = h.get_meta("awaken")
	ct._pearls = p.get_meta("awaken_pearls", h.get_meta("awaken_pearls", []))
	ct._plamp = p.get_meta("awaken_lamp") if p.has_meta("awaken_lamp") else null   # (a null default counts as none: an error each card without pearls)
	card_.add_child(ct)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_hunt_next = _rng.randf_range(7.0, 12.0)
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("tri_tap="): test_tap = float(ar.get_slice("=", 1))
		if ar.begins_with("tri_hunt="): test_hunt = float(ar.get_slice("=", 1))
		if ar.begins_with("tri_dig="): test_dig = float(ar.get_slice("=", 1))
	# the floor and the crawlers: in the panel, over its slate, under its words
	_hold = Control.new()
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_hold)
	info.move_child(_hold, mini(1, info.get_child_count() - 1))
	tree_exiting.connect(func() -> void: if is_instance_valid(_hold): _hold.queue_free())
	_floor_r = ColorRect.new()
	_floor_r.color = Color.WHITE
	_floor_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sm = ShaderMaterial.new()
	_sm.shader = preload("res://shaders/card_tri_silt.gdshader")
	_sm.set_shader_parameter("sand_h", Keep.res("res://assets/textures/dense_sand/dense_sand_disp_1k.jpg"))
	_sm.set_shader_parameter("sand_c", Keep.res("res://assets/textures/dense_sand/dense_sand_diff_1k.jpg"))
	_sm.set_shader_parameter("silt", 1.0)
	_floor_r.material = _sm
	_hold.add_child(_floor_r)
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, cos(PITCH), sin(PITCH)) * 400.0
	cam.near = 1.0
	cam.far = 1000.0
	_vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	# a sky for their shells to shine with (not drawn: the background is clear) — cold, from deep water
	var sky := Sky.new()
	var sk := ProceduralSkyMaterial.new()
	sk.sky_top_color = Color(0.45, 0.6, 0.65)
	sk.sky_horizon_color = Color(0.3, 0.38, 0.4)
	sk.ground_bottom_color = Color(0.08, 0.1, 0.1)
	sk.ground_horizon_color = Color(0.2, 0.24, 0.24)
	sky.sky_material = sk
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	_vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-1.0, 0.7, 0)
	key.light_color = Color(0.92, 0.97, 1.0)
	key.light_energy = 1.7
	_vp.add_child(key)
	_rect = TextureRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.texture = _vp.get_texture()
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	# (seen through the water: a little dimmer and colder than in the stone)
	_rect.modulate = Color(0.82, 0.9, 0.94)
	_hold.add_child(_rect)
	var cov := ColorRect.new()
	cov.color = Color.WHITE
	cov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cm = _sm.duplicate() as ShaderMaterial
	_cm.set_shader_parameter("cover_pass", true)
	cov.material = _cm
	_hold.add_child(cov)
	_cover = cov
	# the hunter's shadow: its own silhouette (the stone's anomalocaris, the same seed), drawn once from above
	var sil_tex := _hunter_silhouette()
	_sm.set_shader_parameter("hunt_tex", sil_tex)
	_cm.set_shader_parameter("hunt_tex", sil_tex)   # (the shadow itself is laid by the cover pass)
	_frame_tex = sil_tex
	# the deep-sea glow on the frame: photophores down its brass, waves of cold light running round
	_rim = ColorRect.new()
	_rim.color = Color.WHITE
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rm = ShaderMaterial.new()
	# (11.12: the photophores on the frame read as a string of lights — the glow lives in the silt now)
	# (14.12, «the frame needs an effect of its own»: the brass at the bottom of the Cambrian sea — patina, silt, the
	# sun's caustics crawling over it, little fossils in its corner plates, the hunter's shadow sweeping over it too)
	_rm.shader = preload("res://shaders/card_tri_frame.gdshader")
	_rm.set_shader_parameter("r", Reveal.CARD_R)
	_rim.material = _rm
	add_child(_rim)
	var n := _rng.randi_range(int(COUNT[0]), int(COUNT[1]))
	_build_bugs(n)

## (13.12) the little trilobites built on a worker thread (~80 ms each on the main one: the card stalled a third of
## a second as it opened); they come out on the silt as soon as they are made
func _build_bugs(n: int) -> void:
	var f0: Dictionary = (data.f as Dictionary).duplicate(true)
	var rock := String(data.get("rock", "slate"))
	var out: Array = []
	if not await BgTask.run(func() -> void:
		for k in n: out.append(_bug_parts(f0, rock, k)), self, out): return
	if not is_instance_valid(_vp):
		for parts: Dictionary in out: (parts.node as Node).free()
		return
	for parts: Dictionary in out:
		_vp.add_child(parts.node)
		var b := _new_bug(parts)
		if test_dig > 0.0: b.dig_in = test_dig
		_bugs.append(b)

## the anomalocaris of the stone seen from straight above, white on clear, head up — its shadow's shape
func _hunter_silhouette() -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var mi := MeshInstance3D.new()
	var f: Dictionary = data.f
	mi.mesh = SpecTrilobite.hunter_geo(Rng32.new(int(f.seed) + 77)).to_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.WHITE
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	vp.add_child(mi)
	var bb := mi.mesh.get_aabb()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	# looking straight down, its head (+Z) up the picture
	cam.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2.0), bb.get_center() + Vector3(0, 50, 0))
	cam.size = maxf(bb.size.x, bb.size.z) * 1.1
	cam.near = 0.1
	cam.far = 200.0
	vp.add_child(cam)
	cam.current = true
	_hunt_span = maxf(bb.size.x, bb.size.z) * 1.1 / maxf(bb.size.z, 0.001)
	return vp.get_texture()

## one crawler: the fossil's own genus and keeping, legs and antennae, its own wander
## one little trilobite, off the tree (a worker thread may make it): its node, legs, materials
static func _bug_parts(f0: Dictionary, rock: String, k: int) -> Dictionary:
	var f: Dictionary = f0.duplicate(true)
	f.show = "matrix"
	f.fx = ""
	f.seed = int(f.seed) + k * 17
	f.keep = maxf(float(f.get("keep", 1.0)), 0.9)
	f.bite = false
	var sm := SpecTrilobite.mat(f, 0, rock)
	var em := SpecTrilobite.mat(f, 1, rock)
	for m: ShaderMaterial in [sm, em]:
		m.set_shader_parameter("dirt_k", 0.08)
	var node := Node3D.new()
	var body := Node3D.new()
	node.add_child(body)
	SpecTrilobite.animal(f, body, sm, em, 0.0)
	var legs := SpecTrilobite.legs(f, body, sm)
	return {node = node, legs = legs, sm = sm, em = em}

func _new_bug(parts: Dictionary) -> Dictionary:
	var node: Node3D = parts.node
	var legs: Array = parts.legs
	var sm: ShaderMaterial = parts.sm
	var em: ShaderMaterial = parts.em
	return {node = node, legs = legs, mats = [sm, em], k = 0.85 + 0.3 * _rng.randf(),
		pos = Vector2(-1, -1), hd = Vector2.from_angle(_rng.randf() * TAU), spd = 0.0, gait = _rng.randf() * 10.0,
		pause = _rng.randf_range(0.0, 1.5), spin = 0.0, nz = 0.0, ph = _rng.randf() * TAU, stop_in = _rng.randf_range(2.0, 6.0),
		roll = 0.0, roll_to = 0.0, flee = 0.0, from = Vector2.ZERO, gap_in = _rng.randf_range(40.0, 120.0),
		last = Vector2.INF, walked = 0.0, pts = [], hold = 0.0,
		dig = "", dig_k = 0.0, dig_t = 0.0, puff = -99.0, dig_in = _rng.randf_range(6.0, 20.0)}

## how low they may walk: down to the buttons' tops
func _floor() -> float:
	var lo := info.size.y
	for b in info.find_children("*", "BaseButton", true, false):
		var bc := b as Control
		if not bc.is_visible_in_tree(): continue
		lo = minf(lo, (info.get_global_transform().affine_inverse() * bc.global_position).y)
	return lo

func _w(p: Vector2, ps: Vector2) -> Vector3:
	return Vector3(p.x - ps.x * 0.5, 0.0, (p.y - ps.y * 0.5) / cos(PITCH))

func _process(dt: float) -> void:
	if not is_instance_valid(info): return
	_t += dt
	size = card.size
	# (the card is a container: it lays this layer inside its margins — the glow back over the whole card)
	_rim.position = -position
	_rim.size = card.size
	_rm.set_shader_parameter("size", card.size)
	_rm.set_shader_parameter("now", _t)
	_rm.set_shader_parameter("panel_y", (card.get_global_transform().affine_inverse() * info.get_global_transform() * Vector2.ZERO).y)
	var ps := info.size
	SIZE = clampf(ps.x * 0.11, 28.0, 42.0)
	# (the panel's container lays its children inside its margins: the floor and the layer back over the whole panel)
	_floor_r.position = _hold.get_global_transform().affine_inverse() * info.global_position
	_floor_r.size = ps
	_rect.position = _floor_r.position
	_rect.size = ps
	_cover.position = _floor_r.position
	_cover.size = ps
	var px := Vector2i(maxi(8, int(ps.x * PX)), maxi(8, int(ps.y * PX)))
	if _vp.size != px: _vp.size = px
	_vp.get_camera_3d().size = ps.y
	if test_tap > 0.0 and _t >= test_tap:
		test_tap = -1.0
		if _bugs.size():
			var b0: Dictionary = _bugs[0]
			_poke(b0.pos as Vector2)
	if test_hunt > 0.0 and _t >= test_hunt:
		test_hunt = -1.0
		_hunt_next = 0.0
	var lo := maxf(SIZE, _floor() - SIZE * 0.45)
	for b: Dictionary in _bugs:
		if (b.pos as Vector2).x < 0.0:
			b.pos = Vector2(_rng.randf_range(SIZE, ps.x - SIZE), _rng.randf_range(SIZE * 0.7, lo))
		_think(b, dt, ps)
		_place(b, ps)
	_hunter(dt, ps)
	_jellies(ps)
	_send(ps)
	_glow_pearls(dt)

## the pearls in the stone's oysters: a slow breath at rest, flaring as the silt's plankton wakes
func _glow_pearls(dt: float) -> void:
	if _pearls.is_empty(): return
	var hk := 0.0
	if not _hunt.is_empty():
		var ht := float(_hunt.t)
		hk = smoothstep(0.0, 0.6, ht) * smoothstep(4.2, 3.5, ht)
	_pflash = maxf(_pflash - dt * 0.9, hk * 0.8)
	for i in _pearls.size():
		var m := _pearls[i] as ShaderMaterial
		if not is_instance_valid(m): continue
		# each its own breath; a flash reaches the farther ones a moment later
		var br := 0.85 + 0.15 * sin(_t * 1.3 + float(i) * 2.1)
		var fl := clampf(_pflash - float(i) * 0.12, 0.0, 1.0)
		m.set_shader_parameter("moon_k", SpecTrilobite.PEARL_GLOW * br + 2.2 * fl * fl)
	if is_instance_valid(_plamp):
		_plamp.light_energy = 0.3 * (0.85 + 0.15 * sin(_t * 1.3)) + 2.2 * _pflash * _pflash

func _flash_pearls(k: float) -> void:
	_pflash = maxf(_pflash, k)

func _think(b: Dictionary, dt: float, ps: Vector2) -> void:
	if float(b.puff) > -90.0: b.puff = float(b.puff) + dt
	if _digging(b, dt): return
	b.roll = move_toward(float(b.roll), float(b.roll_to), dt * (3.2 if float(b.roll_to) > float(b.roll) else 1.6))
	if float(b.hold) > 0.0:
		b.hold = float(b.hold) - dt
		if float(b.hold) <= 0.0:
			b.roll_to = 0.0
			b.flee = 2.2
			b.pause = 0.6
	if float(b.roll_to) > 0.0 or float(b.roll) > 0.02:
		b.spd = 0.0
		_legs(b, dt)
		return
	var hd: Vector2 = b.hd
	var pos: Vector2 = b.pos
	var spd := float(b.spd)
	if float(b.pause) > 0.0:
		b.pause = float(b.pause) - dt
		spd = move_toward(spd, 0.0, dt * 40.0)
		if float(b.spin) != 0.0:
			hd = hd.rotated(float(b.spin) * dt)
			spd = maxf(spd, 2.5)
	else:
		b.spin = 0.0
		var tr := TURN
		var turn := 0.0
		if float(b.flee) > 0.0:
			b.flee = float(b.flee) - dt
			turn = hd.angle_to(pos - (b.from as Vector2)) * 3.0
			tr *= 2.0
		else:
			b.nz = float(b.nz) + dt
			var nz := float(b.nz)
			var ph := float(b.ph)
			turn = sin(nz * 0.8 + ph) * 0.6 + sin(nz * 0.33 + ph * 2.0) * 0.8
			b.stop_in = float(b.stop_in) - dt
			if float(b.stop_in) <= 0.0:
				b.stop_in = _rng.randf_range(3.0, 8.0)
				b.pause = _rng.randf_range(0.8, 2.4)
				if _rng.randf() < 0.4: b.spin = (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(1.0, 2.0)
		# bend away from the edges, the buttons, and each other
		var lo := maxf(SIZE, _floor() - SIZE * 0.45)
		var inset := SIZE * 0.9
		var push := Vector2.ZERO
		push.x += maxf(0.0, inset - pos.x) - maxf(0.0, pos.x - (ps.x - inset))
		push.y += maxf(0.0, inset * 0.7 - pos.y) - maxf(0.0, pos.y - lo)
		for o: Dictionary in _bugs:
			if o == b: continue
			var d := pos - (o.pos as Vector2)
			if d.length() < SIZE * 1.4 and d.length() > 0.01: push += d.normalized() * (SIZE * 1.4 - d.length())
		if push.length() > 0.5:
			turn += hd.angle_to(push) * clampf(push.length() / (SIZE * 0.4), 0.0, 1.0) * 3.0
		hd = hd.rotated(clampf(turn, -tr, tr) * dt)
		var v := SPEED * float(b.k) * (2.4 if float(b.flee) > 0.0 else 1.0) * (0.7 + 0.3 * sin(float(b.nz) * 1.7 + float(b.ph)))
		spd = move_toward(spd, v, dt * 40.0)
	pos += hd * spd * dt
	var ex := absf(hd.x) * SIZE * 0.5 + absf(hd.y) * SIZE * 0.32
	var ey := absf(hd.y) * SIZE * 0.5 + absf(hd.x) * SIZE * 0.32
	pos.x = clampf(pos.x, ex, ps.x - ex)
	pos.y = clampf(pos.y, ey, maxf(ey, _floor() - ey))
	b.hd = hd
	b.pos = pos
	b.spd = spd
	_furrow(b)
	_legs(b, dt)

## (11.12, the user) now and then one burrows into the silt: it stops, shimmies, the silt closes over it in a puff;
## a while under (a little mound), then it rises in another puff and walks off, leaving its resting hollow
func _digging(b: Dictionary, dt: float) -> bool:
	match String(b.dig):
		"":
			if float(b.roll) > 0.0 or float(b.flee) > 0.0: return false
			b.dig_in = float(b.dig_in) - dt
			if float(b.dig_in) > 0.0: return false
			b.dig = "down"
			b.dig_t = 0.0
			b.puff = -0.25
			return true
		"down":
			b.dig_t = float(b.dig_t) + dt
			b.spd = 0.0
			b.dig_k = smoothstep(0.5, 3.2, float(b.dig_t))
			# the shimmy: legs fast, the body rocking
			b.gait = float(b.gait) + dt * 9.0
			_legs(b, 0.0)
			if float(b.dig_k) >= 1.0:
				b.dig = "under"
				b.dig_t = _rng.randf_range(4.0, 9.0)
			return true
		"under":
			b.dig_t = float(b.dig_t) - dt
			if float(b.dig_t) <= 0.0: _rise(b)
			return true
		"up":
			b.dig_t = float(b.dig_t) + dt
			b.dig_k = 1.0 - smoothstep(0.2, 2.2, float(b.dig_t))
			b.gait = float(b.gait) + dt * 5.0
			_legs(b, 0.0)
			if float(b.dig_k) <= 0.0:
				b.dig = ""
				b.dig_in = _rng.randf_range(14.0, 28.0)
				b.pause = 0.5
				_hollows.append([b.pos, b.hd, _t])
				if _hollows.size() > 4: _hollows.remove_at(0)
			return true
	return false

func _rise(b: Dictionary) -> void:
	if String(b.dig) != "under": return
	b.dig = "up"
	b.dig_t = 0.0
	b.puff = 0.0
	_flash_pearls(0.6)
	b.hd = (b.hd as Vector2).rotated(_rng.randf_range(-1.2, 1.2))

## the furrow: a point every STEP walked; now and then a short gap (it lifted a little); the oldest go
func _furrow(b: Dictionary) -> void:
	var pos: Vector2 = b.pos
	var pts: Array = b.pts
	var last: Vector2 = b.last
	if last == Vector2.INF:
		pts.append(Vector4(pos.x, pos.y, -_t - 1.0, float(b.walked)))
		b.last = pos
	elif pos.distance_to(last) >= STEP:
		var dd := pos.distance_to(last)
		b.walked = float(b.walked) + dd
		b.gap_in = float(b.gap_in) - dd
		var born := _t
		if float(b.gap_in) <= 0.0:
			b.gap_in = _rng.randf_range(50.0, 140.0)
			born = -_t - 1.0
		pts.append(Vector4(pos.x, pos.y, born, float(b.walked)))
		b.last = pos
	while pts.size() > PER:
		pts.remove_at(0)
		# (the path's new first point starts it)
		var q: Vector4 = pts[0]
		if q.z >= 0.0: pts[0] = Vector4(q.x, q.y, -q.z - 1.0, q.w)

## its legs: each swings on its pivot, a wave down the body, as fast as it walks; the antennae feel about; rolled
## up, they are tucked away
func _legs(b: Dictionary, dt: float) -> void:
	var spd := float(b.spd)
	b.gait = float(b.gait) + dt * (1.0 + spd * 0.45)
	var gait := float(b.gait)
	var tuck := float(b.roll) > 0.05
	for p: Array in b.legs:
		var nd: Node3D = p[0]
		nd.visible = not tuck
		var i: float = p[1]
		var s: float = p[2]
		if p[3]:
			var k := 1.0 if spd < 3.0 else 0.5
			nd.basis = Basis(Vector3.UP, s * 0.28 * k * sin(_t * 2.1 + s + float(b.ph))) * Basis(Vector3.RIGHT, 0.1 * sin(_t * 2.9 + s * 2.0))
		else:
			var amp := clampf(spd / SPEED, 0.15, 1.2)
			var ph := gait * 3.2 - i * 0.55 + (0.0 if s > 0.0 else PI)
			nd.basis = Basis(Vector3.UP, s * 0.34 * amp * sin(ph)) * Basis(Vector3.BACK, s * 0.2 * amp * maxf(0.0, cos(ph)))

func _place(b: Dictionary, ps: Vector2) -> void:
	var hd: Vector2 = b.hd
	var dir := Vector3(hd.x, 0.0, hd.y).normalized()
	var node: Node3D = b.node
	var dk := float(b.dig_k)
	var rock := sin(_t * 30.0) * 0.12 * (1.0 if String(b.dig) in ["down", "up"] else 0.0)
	node.visible = String(b.dig) != "under"
	node.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP).rotated(dir, rock).scaled(Vector3.ONE * SIZE * float(b.k)), _w(b.pos as Vector2, ps) + Vector3(0, SIZE * (0.03 - 0.18 * dk), 0))
	var r := smoothstep(0.0, 1.0, float(b.roll))
	for m: ShaderMaterial in b.mats:
		m.set_shader_parameter("roll", r)

## a tap on one: it rolls up, lies a while, unrolls and runs from the finger; near ones scurry off
func _poke(at: Vector2) -> void:
	_tap = Vector4(at.x, at.y, _t, 0)
	_flash_pearls(1.0)
	for b: Dictionary in _bugs:
		var d := at.distance_to(b.pos as Vector2)
		if String(b.dig) != "":
			if d < SIZE * 0.9: _rise(b)
			continue
		if d < SIZE * 0.9:
			_roll_up(b, at, _rng.randf_range(1.8, 2.8))
			Sfx.play("glass_tap")
		elif d < SIZE * 2.2 and float(b.roll_to) <= 0.0:
			b.from = at
			b.flee = 1.2
			b.pause = 0.0

func _roll_up(b: Dictionary, from: Vector2, hold: float) -> void:
	if float(b.roll_to) > 0.0: return
	b.roll_to = 1.0
	b.from = from
	b.hold = hold

## the hunter's shadow: now and then it glides across the floor; each crawler freezes as it nears, and rolls up if it
## passes over
func _hunter(dt: float, ps: Vector2) -> void:
	if _hunt.is_empty():
		if _t < _hunt_next: return
		var s := -1.0 if _rng.randf() < 0.5 else 1.0
		var y := _rng.randf_range(ps.y * 0.2, _floor() * 0.8)
		var from := Vector2(ps.x * 0.5 - s * (ps.x * 0.5 + 120.0), y + _rng.randf_range(-40, 40))
		var to := Vector2(ps.x * 0.5 + s * (ps.x * 0.5 + 120.0), y + _rng.randf_range(-40, 40))
		_hunt = {p = from, d = (to - from).normalized(), t = 0.0, len = 140.0 + _rng.randf_range(-15, 25), sp = (ps.x + 240.0) / 4.0}
		_hunt_next = _t + _rng.randf_range(16.0, 26.0)
		return
	_hunt.t = float(_hunt.t) + dt
	_hunt.p = (_hunt.p as Vector2) + (_hunt.d as Vector2) * float(_hunt.sp) * dt
	var hp: Vector2 = _hunt.p
	for b: Dictionary in _bugs:
		if String(b.dig) != "": continue
		var near := hp.distance_to(b.pos as Vector2)
		if near < 100.0 and float(b.roll_to) <= 0.0:
			b.pause = maxf(float(b.pause), 0.8)
			b.spin = 0.0
		if near < 50.0: _roll_up(b, hp, _rng.randf_range(2.2, 3.2))
	if float(_hunt.t) > 4.2: _hunt = {}

## (15.12) a Cambrian night (SpecLegend.PAIRS "cambrian"): the jellies of the same find drift out over the card
## (CardJelly, card meta "jelly_pts": x, y, size, how far out); over the silt their glow wakes its plankton, and a
## crawler one passes over freezes and rolls up, as under the hunter's shadow
var _jel: Array[Vector4] = []
func _jellies(ps: Vector2) -> void:
	_jel.clear()
	if not card.has_meta("jelly_pts"): return
	var to_p := info.get_global_transform().affine_inverse() * card.get_global_transform()
	for q: Vector4 in card.get_meta("jelly_pts"):
		var pp: Vector2 = to_p * Vector2(q.x, q.y)
		var r := maxf(18.0, q.z * 0.6)
		if pp.x < -r * 2.0 or pp.x > ps.x + r * 2.0 or pp.y < -r * 2.0 or pp.y > ps.y + r * 2.0: continue
		var k := clampf(q.w, 0.0, 1.0)
		_jel.append(Vector4(pp.x, pp.y, r, k))
		for b: Dictionary in _bugs:
			if String(b.dig) != "" or k < 0.5: continue
			var near := pp.distance_to(b.pos as Vector2)
			if near < r * 2.6 and float(b.roll_to) <= 0.0:
				b.pause = maxf(float(b.pause), 0.6)
				b.spin = 0.0
			if near < r * 1.1 and _t - float(b.get("jel_t", -99.0)) > 6.0:
				b.jel_t = _t
				_roll_up(b, pp, _rng.randf_range(1.8, 2.8))

func _send(ps: Vector2) -> void:
	var jl := PackedVector4Array()
	for i in 4: jl.append(_jel[i] if i < _jel.size() else Vector4.ZERO)
	_sm.set_shader_parameter("jel", jl)
	_send_to(_sm, ps)
	_send_to(_cm, ps)
	var dg := PackedVector4Array()
	dg.resize(4)
	var dk := Vector4.ZERO
	var pf := Vector4(-99, -99, -99, -99)
	for i in 4:
		dg[i] = Vector4(-999, -999, 0, 1)
		if i >= _bugs.size(): continue
		var b: Dictionary = _bugs[i]
		pf[i] = float(b.puff)
		if String(b.dig) == "": continue
		var p: Vector2 = b.pos
		var h: Vector2 = b.hd
		dg[i] = Vector4(p.x, p.y, h.x, h.y)
		dk[i] = float(b.dig_k)
	_cm.set_shader_parameter("digs", dg)
	_cm.set_shader_parameter("dig_k", dk)
	_cm.set_shader_parameter("puff", pf)
	_sm.set_shader_parameter("puff", pf)
	var pa := PackedVector4Array()
	pa.resize(4)
	for i in 4:
		pa[i] = Vector4(-999, -999, 0, 0)
		if i < _bugs.size():
			var bp: Vector2 = (_bugs[i] as Dictionary).pos
			pa[i] = Vector4(bp.x, bp.y, 0, 0)
	_sm.set_shader_parameter("puff_at", pa)
	_sm.set_shader_parameter("tap", _tap)
	var ho := PackedVector4Array()
	ho.resize(4)
	var hk := Vector4.ZERO
	for i in 4:
		ho[i] = Vector4(-999, -999, 0, 1)
		if i >= _hollows.size(): continue
		var h: Array = _hollows[i]
		var hp: Vector2 = h[0]
		var hh: Vector2 = h[1]
		ho[i] = Vector4(hp.x, hp.y, hh.x, hh.y)
		hk[i] = 1.0 - smoothstep(10.0, 28.0, _t - float(h[2]))
	_sm.set_shader_parameter("hollows", ho)
	_sm.set_shader_parameter("hollow_k", hk)

func _send_to(m: ShaderMaterial, ps: Vector2) -> void:
	m.set_shader_parameter("size", ps)
	m.set_shader_parameter("now", _t)
	# all their furrows, one after another (each path's first point marks its start)
	var all: Array = []
	for b: Dictionary in _bugs: all.append_array(b.pts)
	var arr := PackedVector4Array()
	arr.resize(128)
	for i in mini(all.size(), 128): arr[i] = all[i]
	m.set_shader_parameter("pts", arr)
	m.set_shader_parameter("n", mini(all.size(), 128))
	var tw := SIZE * 0.32
	m.set_shader_parameter("tw", tw)
	var boxes := PackedVector4Array()
	boxes.resize(16)
	for c in 16:
		var lo := Vector2(1e9, 1e9)
		var hi := Vector2(-1e9, -1e9)
		for k in 9:
			var i := c * 8 + k
			if i >= all.size(): break
			var q: Vector4 = all[i]
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
		boxes[c] = Vector4(lo.x - tw * 2.1, lo.y - tw * 2.1, hi.x + tw * 2.1, hi.y + tw * 2.1)
	m.set_shader_parameter("cbox", boxes)
	var bs := PackedVector4Array()
	bs.resize(4)
	var ups := Vector4.ZERO
	for i in 4:
		if i < _bugs.size():
			var b: Dictionary = _bugs[i]
			var p: Vector2 = b.pos
			var h: Vector2 = b.hd
			bs[i] = Vector4(p.x, p.y, h.x, h.y) if float(b.dig_k) < 0.5 else Vector4(-999, -999, 0, 1)
			ups[i] = smoothstep(0.0, 1.0, float(b.roll))
		else:
			bs[i] = Vector4(-999, -999, 0, 1)
	m.set_shader_parameter("bugs", bs)
	m.set_shader_parameter("bug_up", ups)
	m.set_shader_parameter("bug_r", SIZE * 0.5)
	if _hunt.is_empty():
		m.set_shader_parameter("hunt_k", 0.0)
	else:
		var hp: Vector2 = _hunt.p
		var hd: Vector2 = _hunt.d
		var ht := float(_hunt.t)
		m.set_shader_parameter("hunt", Vector4(hp.x, hp.y, hd.x, hd.y))
		m.set_shader_parameter("hunt_len", float(_hunt.len))
		m.set_shader_parameter("hunt_k", smoothstep(0.0, 0.6, ht) * smoothstep(4.2, 3.5, ht))
	# (14.12) its shadow over the frame: the same place in the card's points, bigger and softer
	if _hunt.is_empty():
		_rm.set_shader_parameter("hunt_k", 0.0)
	else:
		var to_card := card.get_global_transform().affine_inverse() * info.get_global_transform()
		var cp: Vector2 = to_card * (_hunt.p as Vector2)
		var cd: Vector2 = to_card.basis_xform(_hunt.d as Vector2).normalized()
		var ht2 := float(_hunt.t)
		_rm.set_shader_parameter("hunt", Vector4(cp.x, cp.y, cd.x, cd.y))
		_rm.set_shader_parameter("hunt_len", float(_hunt.len) * 1.5)
		_rm.set_shader_parameter("hunt_k", smoothstep(0.0, 0.6, ht2) * smoothstep(4.2, 3.5, ht2))
		if _frame_tex: _rm.set_shader_parameter("hunt_tex", _frame_tex)

func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var pos := Vector2(-1, -1)
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		pos = (ev as InputEventScreenTouch).position
	elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (ev as InputEventMouseButton).position
	if pos.x < 0.0: return
	var g := get_viewport().get_canvas_transform().affine_inverse() * pos
	if info.get_global_rect().has_point(g):
		_poke(info.get_global_transform().affine_inverse() * g)
