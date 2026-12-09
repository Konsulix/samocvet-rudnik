class_name CardYaga
extends Control
## (9.12) Yaga's fire (a skull's legend «yaga», SpecSkullFx._yaga) and its card — the skull Vasilisa carried home on
## a stick through the dark wood, whose eyes burnt her stepmother and her sisters to ash.
## - the lantern: the card is night, always; the only light on it is out of the skull's eye sockets, of the fire's
##   own colour, flickering with it; every word on the panel throws a shadow away from the skull, and the shadows
##   swing round as the stone is turned;
## - its gaze burns: a tap on the panel and the skull looks there — its eyes flare, a beam of their light falls on the
##   spot, and what is written there chars, its ember edge eats it away, and the ash goes up in smoke; held, the burnt
##   patch spreads and the finger is «burnt» (a buzz). Let go, it smoulders, then the ash gathers back into the words
##   (nothing on the card really changes: not the price, not the buttons);
## - the fence round her hut: every so often (and at a tap on the stone) stakes with skulls on them rise out of the
##   card's brass rim round it, their eyes kindle one after another round the card, look at this skull and pour their
##   light into it; it blazes up and sweeps its gaze over the panel, setting something alight; the fence goes dark
##   and sinks back. The fence's skulls are this very skull, 3D, in a layer of their own over the card.
## Keys: `yaga_fence=S` the first fence after S s, `yaga_every=S` then every S s; `yaga_burn=S` a burn under a word
## every S s (held a second).

const FIRST := 6.0
const EVERY := Vector2(15.0, 20.0)
const DARK := 0.74
const REACH := 0.36            # the eyes' light: so much of the card's height
const S_SIDE := 52.0           # the fence's skulls, points across
const S_TOP := 44.0
const VM := 110.0              # its layer: this much past the card each side
const R_MIN := 26.0            # a tap's burn, its least
const R_MAX := 78.0
const T_IGNITE := 1.3          # the fence: when its first eyes kindle, and the step between
const T_STEP := 0.17

var card: Control
var view: SpecView
var info: Control
var host: Node3D               # the find's node with the eyes on it
var eyes: Array = []           # {front, r, light}
var ca := Color.GREEN
var cb := Color.ORANGE
var bone_mesh: Mesh
var _flames: Array = []        # the skull's own flame materials, and their power
var _flickers: Array = []
var _dark: ColorRect
var _light: ColorRect
var _scorch: Control           # burnt patches: over the panel's slate, under its words
var _fx: Control               # beams, embers, sparks: added light
var _smoke: Control            # smoke and ash over everything
var _t := 0.0
var _next := FIRST
var _every := Vector2.ZERO
var _burn_every := 0.0
var _burn_in := 0.0
var _flare := 0.0
var _spots: Array = []         # {p (panel), r, want, state (0 held, 1 let go, 2 smoulder, 3 mend), t, seed, hot}
var _burnt := {}               # label id -> [Label, its own material, our material]
var _shadows := {}             # label id -> [Label, had color, had x, had y, had size]
var _press := false
var _press_spot: Dictionary = {}
var _buzz := 0.0
var _hiss := 0.0
var _ash: Array = []           # {p, v, age, life, sz, hot}
var _puffs: Array = []         # {p, v, age, life, sz}
var _sparks: Array = []        # {p, v, age, life}
var _beams: Array = []         # {a, b, age, life, w}: a line of the eyes' light
## the fence
var _f_t := -1.0               # since it began (below 0: none)
var _vp: SubViewport
var _vrect: TextureRect
var _cam: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _stakes: Array = []        # {base, up (card dir), len, s, pivot, mi, stake, flames: [MeshInstance3D], rank, yaw, pitch}
var _bone_c := Vector3.ZERO
var _bone_k := 1.0
var _sweep_done := false
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "yaga" or card_.has_meta("yaga_card"): return
	var h: Node3D = p if p.has_meta("yaga") else null
	if h == null:
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_meta("yaga"):
				h = n
				break
	if h == null or (h.get_meta("yaga") as Array).is_empty(): return
	card_.set_meta("yaga_card", true)
	p.set_meta("yaga_tap", true)
	var cy := CardYaga.new()
	cy.card = card_
	cy.view = view_
	cy.info = info_
	cy.host = h
	cy.eyes = h.get_meta("yaga")
	var cols: Array = h.get_meta("yaga_cols", [Color.GREEN, Color.ORANGE])
	cy.ca = cols[0]
	cy.cb = cols[1]
	var geo: Variant = h.get_meta("yaga_bone", null)
	for n in p.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if geo != null and mi.has_meta("geo") and mi.get_meta("geo") == geo and mi.mesh: cy.bone_mesh = mi.mesh
		if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == SpecSkullFx.FLAME:
			cy._flames.append([mi.material_override, float((mi.material_override as ShaderMaterial).get_shader_parameter("power"))])
	if cy.bone_mesh == null and geo is Geo: cy.bone_mesh = (geo as Geo).to_mesh()
	for n in h.find_children("*", "Node", true, false):
		if n is SpecSkullFx.Flicker: cy._flickers.append([n, (n as SpecSkullFx.Flicker).base])
	card_.add_child(cy)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	_every = EVERY
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("yaga_fence="): _next = float(ar.get_slice("=", 1))
		if ar.begins_with("yaga_every="):
			var e := float(ar.get_slice("=", 1))
			_every = Vector2(e, e)
		if ar.begins_with("yaga_burn="): _burn_every = float(ar.get_slice("=", 1))
	_burn_in = _burn_every
	_scorch = Control.new()
	_scorch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(_scorch)
	info.move_child(_scorch, mini(1, info.get_child_count() - 1))
	_scorch.draw.connect(_draw_scorch)
	_dark = _rect(preload("res://shaders/card_yaga_dark.gdshader"))
	_light = _rect(preload("res://shaders/card_yaga_light.gdshader"))
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.material = FxLayer.add_material()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_smoke = Control.new()
	_smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke.draw.connect(_draw_smoke)
	add_child(_smoke)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)

func _rect(sh: Shader) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.WHITE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = sh
	r.material = m
	add_child(r)
	return r

func _rest() -> void:
	if is_instance_valid(_scorch): _scorch.queue_free()
	for k: int in _burnt.keys(): _unburn(k)
	for k: int in _shadows.keys():
		var e: Array = _shadows[k]
		if not is_instance_valid(e[0]): continue
		var l: Label = e[0]
		if not e[1]: l.remove_theme_color_override("font_shadow_color")
		if not e[2]: l.remove_theme_constant_override("shadow_offset_x")
		if not e[3]: l.remove_theme_constant_override("shadow_offset_y")
		if not e[4]: l.remove_theme_constant_override("shadow_outline_size")
	_shadows.clear()
	for f: Array in _flickers:
		if is_instance_valid(f[0]): (f[0] as SpecSkullFx.Flicker).base = float(f[1])
	for f: Array in _flames: (f[0] as ShaderMaterial).set_shader_parameter("power", float(f[1]))

## a tap on the stone: the fence, now
func _call() -> void:
	if _f_t < 0.0: _fence()

# ------------------------------------------------------------------ where things are

## a point of the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## the skull's two eyes on the card (the second the first, if it has one)
func _eye_pts() -> Array:
	var out := []
	for e: Dictionary in eyes:
		out.append(_proj(host.global_transform * (e.front as Vector3)))
	if out.size() == 1: out.append(out[0])
	return out

func _flick() -> float:
	var f := 0.0
	var n := 0
	for e: Dictionary in eyes:
		if is_instance_valid(e.light):
			f += (e.light as OmniLight3D).light_energy / maxf(0.01, float((_flickers[0][1]) if _flickers.size() else 1.0))
			n += 1
	return f / maxi(1, n) if n else 1.0

func _to_info(card_pt: Vector2) -> Vector2:
	return info.get_global_transform().affine_inverse() * (get_global_transform() * card_pt)

func _to_card(info_pt: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * (info.get_global_transform() * info_pt)

func _words() -> Array:
	var out := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.size.x >= 4.0 and l.text.strip_edges() != "": out.append(l)
	return out

func _on_button(g: Vector2) -> bool:
	for n in info.find_children("*", "BaseButton", true, false):
		var b := n as Control
		if b.is_visible_in_tree() and b.get_global_rect().has_point(g): return true
	return false

# ------------------------------------------------------------------ the gaze

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info) or not view.is_visible_in_tree(): return
	var down := false
	var up := false
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		down = (e as InputEventScreenTouch).pressed
		up = not down
		pos = (e as InputEventScreenTouch).position
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		down = (e as InputEventMouseButton).pressed
		up = not down
		pos = (e as InputEventMouseButton).position
	else: return
	if up:
		_let_go()
		return
	if not info.get_global_rect().has_point(pos) or _on_button(pos): return
	_burn_at(info.get_global_transform().affine_inverse() * pos, true)

## the gaze falls on `ip` (a point of the panel): a burn starts there; `held` — it grows while the finger stays
func _burn_at(ip: Vector2, held: bool) -> void:
	if _spots.size() >= 4: _spots.pop_front()
	var sp := {p = ip, r = 2.0, want = R_MIN, state = 0 if held else 1, t = 0.0, seed = rng.randf() * 100.0, hot = 1.0}
	_spots.append(sp)
	if held:
		_press = true
		_press_spot = sp
	_flare = maxf(_flare, 0.6)
	var ep := _eye_pts()
	var to := _to_card(ip)
	for q: Vector2 in ep: _beams.append({a = q, b = to, age = 0.0, life = 0.9 if held else 0.7, w = 15.0, held = held})
	Sfx.play("yaga_ignite")
	Sfx.buzz(30)

func _let_go() -> void:
	if not _press: return
	_press = false
	if not _press_spot.is_empty() and int(_press_spot.state) == 0:
		_press_spot.state = 1
		_press_spot.t = 0.0
	_press_spot = {}
	for b: Dictionary in _beams: b.held = false

func _label_burn(l: Label) -> ShaderMaterial:
	var id := l.get_instance_id()
	if _burnt.has(id): return _burnt[id][2]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/card_yaga_burn.gdshader")
	m.set_shader_parameter("ember", Vector3(1.0, 0.45, 0.1).lerp(Vector3(ca.r, ca.g, ca.b), 0.35))
	_burnt[id] = [l, l.material, m]
	l.material = m
	return m

func _unburn(id: int) -> void:
	var e: Array = _burnt[id]
	if is_instance_valid(e[0]): (e[0] as Label).material = e[1]
	_burnt.erase(id)

# ------------------------------------------------------------------ the fence

func _fence() -> void:
	if bone_mesh == null or not view.is_visible_in_tree(): return
	if _vp == null: _fence_layer()
	_f_t = 0.0
	_sweep_done = false
	_next = rng.randf_range(_every.x, _every.y)
	Sfx.play("yaga_rise")
	Sfx.buzz(60)
	var w := size.x
	var h := size.y
	var pad := Reveal.CARD_PAD * 0.5
	# (clockwise from the lower left: their eyes kindle in that order)
	var places := [[Vector2(pad, h * 0.8), S_SIDE, 46.0], [Vector2(pad, h * 0.55), S_SIDE, 52.0], [Vector2(pad, h * 0.3), S_SIDE, 46.0],
		[Vector2(w * 0.2, pad), S_TOP, 30.0], [Vector2(w * 0.5, pad), S_TOP, 38.0], [Vector2(w * 0.8, pad), S_TOP, 30.0],
		[Vector2(w - pad, h * 0.3), S_SIDE, 46.0], [Vector2(w - pad, h * 0.55), S_SIDE, 52.0], [Vector2(w - pad, h * 0.8), S_SIDE, 46.0]]
	for i in places.size():
		var st: Dictionary = _stakes[i]
		st.base = places[i][0]
		st.s = float(places[i][1]) * rng.randf_range(0.9, 1.1)
		st.len = float(places[i][2]) * rng.randf_range(0.85, 1.15)
		st.rank = i
		st.tilt = rng.randf_range(-0.12, 0.12)
		st.yaw = 0.0
		st.pitch = 0.0
		st.lit = false

func _fence_layer() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.22, 0.22, 0.27)
	_env.ambient_light_energy = 0.45
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = _env
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 1.0
	_cam.far = 4000.0
	_vp.add_child(_cam)
	_cam.current = true
	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(-0.5, 0.25, 0.0)
	_sun.light_energy = 0.0
	_sun.light_color = Color(1.0, 0.9, 0.78)
	_vp.add_child(_sun)
	_vrect = TextureRect.new()
	_vrect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vrect.texture = _vp.get_texture()
	_vrect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vrect.stretch_mode = TextureRect.STRETCH_SCALE
	_vrect.visible = false
	add_child(_vrect)
	move_child(_vrect, _fx.get_index())
	var ab := bone_mesh.get_aabb()
	_bone_c = ab.get_center()
	_bone_k = 1.0 / maxf(0.001, maxf(ab.size.x, ab.size.y))
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.5, 0.46, 0.38)
	bm.roughness = 0.85
	bm.rim_enabled = true
	bm.rim = 0.4
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.13, 0.09, 0.06)
	wm.roughness = 0.95
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.7
	cyl.height = 1.0
	cyl.radial_segments = 8
	cyl.rings = 1
	for i in 9:
		var pivot := Node3D.new()
		_vp.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = bone_mesh
		mi.material_override = bm
		mi.position = -_bone_c
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mi)
		var fl := []
		for e: Dictionary in eyes:
			var rr: float = e.r
			var g := MeshInstance3D.new()
			var gq := QuadMesh.new()
			gq.size = Vector2.ONE * rr * 5.5
			g.mesh = gq
			g.material_override = SpecSkullFx._flame_mat(ca, cb, 1, 1.5, rng.randf() * 20.0, -1.0)
			g.position = (e.deep as Vector3).lerp(e.front, 0.5) - _bone_c
			pivot.add_child(g)
			fl.append(g)
			for j in 3:
				var q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				var hgt := rr * (3.0 + rng.randf() * 1.2)
				qm.size = Vector2(hgt * 0.55, hgt)
				q.mesh = qm
				q.material_override = SpecSkullFx._flame_mat(ca, cb, 0, 0.9, rng.randf() * 20.0, rng.randf() * 10.0)
				q.position = (e.deep as Vector3).lerp(e.front, 0.35 + j * 0.12) + Vector3((rng.randf() - 0.5) * rr * 0.8, -rr * 0.5 + hgt * 0.5, 0) - _bone_c
				pivot.add_child(q)
				fl.append(q)
		for f: MeshInstance3D in fl: f.visible = false
		# (its own eyes light it: the fire's colour on the bone round the sockets)
		var lamp := OmniLight3D.new()
		lamp.light_color = ca
		lamp.light_energy = 0.0
		lamp.omni_range = 60.0
		lamp.omni_attenuation = 1.4
		_vp.add_child(lamp)
		var stake := MeshInstance3D.new()
		stake.mesh = cyl
		stake.material_override = wm
		_vp.add_child(stake)
		_stakes.append({base = Vector2.ZERO, s = S_SIDE, len = 40.0, pivot = pivot, mi = mi, stake = stake, lamp = lamp, flames = fl, rank = i, tilt = 0.0, yaw = 0.0, pitch = 0.0, lit = false})

## the fence's timing: rise, kindle one by one, pour into the skull, the gaze, out, down
func _t_pour() -> float: return T_IGNITE + T_STEP * 9.0 + 0.25
func _t_out() -> float: return _t_pour() + 2.9
func _t_end() -> float: return _t_out() + 1.2

func _rise_of(st: Dictionary) -> float:
	var r0 := float(st.rank) * 0.09
	var u := 0.0
	if _f_t < _t_out() + 0.35:
		u = clampf((_f_t - r0) / 0.75, 0.0, 1.0)
		# (out with a little overshoot: pushed up out of the brass)
		u = 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0) if u > 0.0 else 0.0
	else:
		u = 1.0 - clampf((_f_t - _t_out() - 0.35 - (8 - float(st.rank)) * 0.05) / 0.55, 0.0, 1.0)
		u = u * u
	return u

func _lit_of(st: Dictionary) -> float:
	var on := T_IGNITE + T_STEP * float(st.rank)
	var off := _t_out() - 0.25 + (8 - float(st.rank)) * 0.04
	return smoothstep(on, on + 0.15, _f_t) * (1.0 - smoothstep(off, off + 0.2, _f_t))

## a fence skull's eyes on the card
func _stake_eyes(st: Dictionary) -> Array:
	var out := []
	var pv: Node3D = st.pivot
	for e: Dictionary in eyes:
		var w := pv.transform * ((e.front as Vector3) - _bone_c)
		out.append(Vector2(w.x, -w.y) - Vector2(VM, VM))
	return out

func _drive_fence(dt: float, ep: Array) -> void:
	if _f_t < 0.0:
		if _vrect and _vrect.visible:
			_vrect.visible = false
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var lw := size + Vector2(VM, VM) * 2.0
	var want := Vector2i(lw * 2.0)
	if _vp.size != want: _vp.size = want
	_vrect.position = -Vector2(VM, VM)
	_vrect.size = lw
	_vrect.visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam.size = lw.y
	_cam.position = Vector3(lw.x * 0.5, -lw.y * 0.5, 2000.0)
	var mid: Vector2 = (ep[0] + ep[1]) * 0.5
	var lit_n := 0.0
	for st: Dictionary in _stakes:
		var ru := _rise_of(st)
		var lu := _lit_of(st)
		lit_n += lu
		var base: Vector2 = st.base
		var s: float = st.s
		var top := base + Vector2(0, -float(st.len) * ru)
		var at := top + Vector2(0, -s * 0.4)
		# (looking at the skull on the card once their eyes are lit)
		var d := mid - at
		var to_yaw := clampf(d.x / 260.0, -0.75, 0.75) * smoothstep(0.0, 1.0, lu + 0.2 * ru)
		var to_pitch := clampf(d.y / 420.0, -0.5, 0.5) * smoothstep(0.0, 1.0, lu + 0.2 * ru)
		st.yaw = lerpf(float(st.yaw), to_yaw, minf(1.0, dt * 5.0))
		st.pitch = lerpf(float(st.pitch), to_pitch, minf(1.0, dt * 5.0))
		var k := s * _bone_k * (0.3 + 0.7 * ru)
		var bas := (Basis(Vector3.UP, float(st.yaw)) * Basis(Vector3.RIGHT, float(st.pitch)) * Basis(Vector3.BACK, float(st.tilt))).scaled(Vector3.ONE * k)
		var lp := at + Vector2(VM, VM)
		var pv: Node3D = st.pivot
		pv.transform = Transform3D(bas, Vector3(lp.x, -lp.y, 0.0))
		pv.visible = ru > 0.02
		var shake := (1.0 - smoothstep(0.0, 0.25, _f_t - T_IGNITE - T_STEP * float(st.rank))) * lu
		pv.position += Vector3(sin(_t * 60.0 + float(st.rank)) * 1.2 * shake, 0, 0)
		var sk: MeshInstance3D = st.stake
		var ln := maxf(0.5, float(st.len) * ru + s * 0.1)
		var bp := base + Vector2(VM, VM)
		sk.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(2.6 + s * 0.04, ln, 2.6 + s * 0.04)) * Basis(Vector3.BACK, float(st.tilt) * 0.5), Vector3(bp.x, -bp.y + ln * 0.5, -40.0))
		sk.visible = ru > 0.02
		var lamp: OmniLight3D = st.lamp
		var eye := pv.transform * (((eyes[0].front as Vector3) + (eyes[eyes.size() - 1].front as Vector3)) * 0.5 - _bone_c)
		lamp.position = eye + Vector3(0, 0, s * 0.6)
		lamp.light_energy = 3.0 * lu * (0.8 + 0.2 * sin(_t * 23.0 + float(st.rank)))
		lamp.light_color = ca.lerp(cb, 0.5 + 0.5 * sin(_t * 0.45))
		for f: MeshInstance3D in st.flames:
			f.visible = lu > 0.01
			f.scale = Vector3.ONE * (0.25 + 0.75 * lu)
		# kindled: a burst of sparks out of its eyes
		if lu > 0.0 and not st.lit:
			st.lit = true
			if int(st.rank) % 2 == 0: Sfx.play("yaga_kindle")
			Sfx.buzz(10)
			for q: Vector2 in _stake_eyes(st):
				for i in 6:
					var dv := Vector2.from_angle(rng.randf() * TAU)
					_sparks.append({p = q, v = dv * rng.randf_range(40.0, 160.0), age = 0.0, life = rng.randf_range(0.3, 0.8)})
	_sun.light_energy = 0.25 + 0.25 * lit_n / 9.0
	# they pour their light into the skull: beams from every pair of eyes to it, and it blazes up
	var tp := _t_pour()
	if _f_t >= tp and _f_t - dt < tp:
		for st: Dictionary in _stakes:
			for q: Vector2 in _stake_eyes(st):
				_beams.append({a = q, b = mid, age = 0.0, life = 0.75, w = 4.0, held = false, grow = true})
	if _f_t >= tp + 0.35 and _f_t - dt < tp + 0.35:
		_flare = 1.6
		Sfx.play("yaga_blaze")
		Sfx.buzz(160)
		for i in 40:
			var dv := Vector2.from_angle(rng.randf() * TAU)
			_sparks.append({p = mid, v = dv * rng.randf_range(80.0, 380.0), age = 0.0, life = rng.randf_range(0.4, 1.1)})
	# then its gaze sweeps over the panel, and sets something alight
	var s0 := tp + 0.75
	var s1 := s0 + 1.6
	if _f_t >= s0 and _f_t <= s1:
		var u := (_f_t - s0) / (s1 - s0)
		var e := u * u * (3.0 - 2.0 * u)
		var y := info.size.y * 0.42
		var ip := Vector2(lerpf(16.0, info.size.x - 16.0, e), y + sin(e * PI * 2.0) * 14.0)
		var cp := _to_card(ip)
		var gaze := []
		for q: Vector2 in ep: gaze.append({a = q, b = cp, age = 0.0, life = dt * 1.5, w = 22.0, held = false, live = true})
		_beams.append_array(gaze)
		if not _sweep_done and u > 0.55:
			_sweep_done = true
			var ws := _words().filter(func(l: Label) -> bool: return not _on_button(l.get_global_rect().get_center()))
			if not ws.is_empty():
				var l: Label = ws[rng.randi() % ws.size()]
				var ctr := info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
				_burn_at(ctr, false)
				var last: Dictionary = _spots[_spots.size() - 1]
				last.want = maxf(R_MIN, l.size.x * 0.4)
	if _f_t > _t_end():
		_f_t = -1.0

# ------------------------------------------------------------------ the frame

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(card) or not is_instance_valid(host):
		queue_free()
		return
	dt = minf(dt, 0.05)
	_t += dt
	position = Vector2.ZERO
	size = card.size
	_dark.position = Vector2.ZERO
	_dark.size = size
	_light.position = Vector2.ZERO
	_light.size = size
	_fx.size = size
	_smoke.size = size
	_scorch.position = Vector2.ZERO
	_scorch.size = info.size
	var shown := view.is_visible_in_tree()
	if shown and _f_t < 0.0:
		_next -= dt
		if _next <= 0.0: _fence()
	if shown and _burn_every > 0.0:
		_burn_in -= dt
		if _burn_in <= 0.0:
			_burn_in = _burn_every
			var ws := _words().filter(func(l: Label) -> bool: return not _on_button(l.get_global_rect().get_center()))
			if not ws.is_empty():
				var l: Label = ws[rng.randi() % ws.size()]
				_burn_at(info.get_global_transform().affine_inverse() * l.get_global_rect().get_center(), true)
				get_tree().create_timer(1.0).timeout.connect(_let_go)
	if _f_t >= 0.0: _f_t += dt
	var ep := _eye_pts()
	_drive_fence(dt, ep)
	_flare = move_toward(_flare, 0.0, dt * 1.1)
	var fl := _flick()
	# the skull's own fire, flaring
	for f: Array in _flickers:
		if is_instance_valid(f[0]): (f[0] as SpecSkullFx.Flicker).base = float(f[1]) * (1.0 + 2.2 * _flare)
	for f: Array in _flames: (f[0] as ShaderMaterial).set_shader_parameter("power", float(f[1]) * (1.0 + 1.1 * _flare))
	# the burns: grow while held, smoulder, mend
	var spots: Array[Vector4] = []
	for sp: Dictionary in _spots:
		sp.t = float(sp.t) + dt
		match int(sp.state):
			0:
				sp.want = minf(R_MAX, float(sp.want) + dt * 20.0)
				sp.hot = 1.0
				_buzz -= dt
				if _buzz <= 0.0:
					_buzz = 0.22
					Sfx.buzz(14)
			1:
				if float(sp.r) >= float(sp.want) - 1.0:
					sp.state = 2
					sp.t = 0.0
			2:
				sp.hot = maxf(0.25, 1.0 - float(sp.t) * 0.35)
				if float(sp.t) > 2.6:
					sp.state = 3
					sp.t = 0.0
					Sfx.play("yaga_mend")
			3:
				sp.want = 0.0
				sp.hot = 0.6
		var grow := 85.0 if int(sp.state) < 3 else 48.0
		var r0: float = sp.r
		sp.r = move_toward(float(sp.r), float(sp.want), dt * grow)
		var cp := _to_card(sp.p)
		# burning: ash and smoke go up from its edge
		if float(sp.r) > r0 + 0.01:
			_hiss -= dt
			if _hiss <= 0.0:
				_hiss = 0.7
				Sfx.play("yaga_sizzle")
			for i in int(ceil(dt * 40.0)):
				var a := rng.randf() * TAU
				var q: Vector2 = cp + Vector2.from_angle(a) * float(sp.r) * rng.randf_range(0.6, 1.0)
				_ash.append({p = q, v = Vector2(rng.randf_range(-14.0, 14.0), -rng.randf_range(30.0, 80.0)), age = 0.0, life = rng.randf_range(0.9, 1.8), sz = rng.randf_range(1.5, 3.5), hot = rng.randf() < 0.5})
			if rng.randf() < dt * 9.0:
				_puffs.append({p = cp + Vector2(rng.randf_range(-0.5, 0.5) * float(sp.r), 0), v = Vector2(rng.randf_range(-8.0, 8.0), -rng.randf_range(22.0, 40.0)), age = 0.0, life = rng.randf_range(1.4, 2.4), sz = rng.randf_range(16.0, 30.0) + float(sp.r) * 0.3})
		spots.append(Vector4(cp.x, cp.y, float(sp.r) * 1.6 + 10.0, 0.28 * float(sp.hot) * smoothstep(0.0, 8.0, float(sp.r))))
	_spots = _spots.filter(func(sp: Dictionary) -> bool: return not (int(sp.state) == 3 and float(sp.r) <= 0.01))
	# the words: each burnt by the burn over it (its edge in its own points)
	var keep := {}
	for l: Label in _words():
		var lr := Rect2(info.get_global_transform().affine_inverse() * l.global_position, l.size)
		for sp: Dictionary in _spots:
			var c: Vector2 = sp.p
			var r: float = sp.r
			var near := Vector2(clampf(c.x, lr.position.x, lr.end.x), clampf(c.y, lr.position.y, lr.end.y))
			if near.distance_to(c) < r + 30.0 and r > 0.3:
				var m := _label_burn(l)
				m.set_shader_parameter("at", l.get_global_transform().affine_inverse() * (info.get_global_transform() * c))
				m.set_shader_parameter("rad", r)
				m.set_shader_parameter("now", _t)
				keep[l.get_instance_id()] = true
				break
	for id: int in _burnt.keys():
		if not keep.has(id): _unburn(id)
	# the words' shadows, away from the skull's eyes
	var mid: Vector2 = (ep[0] + ep[1]) * 0.5
	for l: Label in _words():
		var id := l.get_instance_id()
		if not _shadows.has(id):
			_shadows[id] = [l, l.has_theme_color_override("font_shadow_color"), l.has_theme_constant_override("shadow_offset_x"),
				l.has_theme_constant_override("shadow_offset_y"), l.has_theme_constant_override("shadow_outline_size")]
		var c := _to_card(info.get_global_transform().affine_inverse() * l.get_global_rect().get_center())
		var d := c - mid
		var off := d.normalized() * clampf(d.length() * 0.03, 2.0, 11.0) * (1.0 + 0.5 * _flare)
		l.add_theme_constant_override("shadow_offset_x", int(round(off.x)))
		l.add_theme_constant_override("shadow_offset_y", int(round(off.y)))
		l.add_theme_constant_override("shadow_outline_size", 3)
		l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, clampf(0.55 + 0.25 * fl, 0.0, 0.85)))
	# the night and the light
	var win: Rect2 = get_global_transform().affine_inverse() * view.get_global_rect()
	for b: Dictionary in _beams:
		if float(b.age) < float(b.life) * 0.7:
			var bb: Vector2 = b.b
			spots.append(Vector4(bb.x, bb.y, float(b.w) * 2.2, 0.35))
	while spots.size() > 8: spots.pop_front()
	var n := spots.size()
	while spots.size() < 8: spots.append(Vector4.ZERO)
	for r: ColorRect in [_dark, _light]:
		var m := r.material as ShaderMaterial
		m.set_shader_parameter("card", size)
		m.set_shader_parameter("e1", ep[0])
		m.set_shader_parameter("e2", ep[1])
		m.set_shader_parameter("reach", size.y * REACH)
		m.set_shader_parameter("flick", fl)
		m.set_shader_parameter("flare", _flare)
		m.set_shader_parameter("win", Vector4(win.position.x, win.position.y, win.size.x, win.size.y))
		m.set_shader_parameter("card_r", Reveal.CARD_R)
		m.set_shader_parameter("spots", spots)
		m.set_shader_parameter("nspots", n)
		m.set_shader_parameter("col", Vector3(ca.r, ca.g, ca.b).lerp(Vector3(cb.r, cb.g, cb.b), 0.5 + 0.5 * sin(_t * 0.45)))
	(_dark.material as ShaderMaterial).set_shader_parameter("dark", DARK * (1.0 - 0.35 * minf(1.0, _flare)))
	# beams, sparks, ash, smoke
	for b: Dictionary in _beams:
		if not b.get("held", false): b.age = float(b.age) + dt
		elif not _press: b.held = false
	_beams = _beams.filter(func(b: Dictionary) -> bool: return float(b.age) < float(b.life))
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) * (1.0 - 2.2 * dt) + Vector2(0, -30.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	for q: Dictionary in _ash:
		q.age = float(q.age) + dt
		q.v = (q.v as Vector2) * (1.0 - 0.6 * dt) + Vector2(sin(_t * 3.0 + (q.p as Vector2).y * 0.05) * 30.0, -10.0) * dt
		q.p = (q.p as Vector2) + (q.v as Vector2) * dt
	_ash = _ash.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	if _ash.size() > 260: _ash = _ash.slice(_ash.size() - 260)
	for q: Dictionary in _puffs:
		q.age = float(q.age) + dt
		q.p = (q.p as Vector2) + (q.v as Vector2) * dt
	_puffs = _puffs.filter(func(q: Dictionary) -> bool: return float(q.age) < float(q.life))
	_scorch.queue_redraw()
	_fx.queue_redraw()
	_smoke.queue_redraw()

## a burnt patch's outline, its edge ragged (its own wobble)
func _blob(c: Vector2, r: float, sd: float, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 36:
		var a := TAU * i / 36.0
		var w := 1.0 + 0.13 * sin(a * 3.0 + sd) + 0.08 * sin(a * 7.0 + sd * 1.7) + 0.05 * sin(a * 13.0 + sd * 2.3)
		out.append(c + Vector2.from_angle(a) * r * k * w)
	return out

func _draw_scorch() -> void:
	for sp: Dictionary in _spots:
		var r: float = sp.r
		if r < 1.0: continue
		var c: Vector2 = sp.p
		var sd: float = sp.seed
		_scorch.draw_colored_polygon(_blob(c, r, sd, 1.3), Color(0.1, 0.06, 0.03, 0.35))
		_scorch.draw_colored_polygon(_blob(c, r, sd, 1.0), Color(0.05, 0.03, 0.02, 0.7))
		_scorch.draw_colored_polygon(_blob(c, r, sd + 3.0, 0.62), Color(0.015, 0.01, 0.008, 0.85))

func _draw_fx() -> void:
	# the gaze: a cone of the eyes' light from each socket to where it falls
	var col := ca.lerp(cb, 0.5 + 0.5 * sin(_t * 0.45))
	for b: Dictionary in _beams:
		var a: Vector2 = b.a
		var to: Vector2 = b.b
		var u := float(b.age) / float(b.life)
		var k := (1.0 - u) * (1.0 - u) if not b.get("live", false) else 1.0
		if b.get("grow", false): to = a.lerp(to, smoothstep(0.0, 0.4, u))
		var d := to - a
		if d.length() < 1.0: continue
		var n := d.normalized().orthogonal()
		var w: float = b.w
		var pts := PackedVector2Array([a + n * 1.5, to + n * w, to - n * w, a - n * 1.5])
		var cs := PackedColorArray([Color(col, 0.55 * k), Color(col, 0.0), Color(col, 0.0), Color(col, 0.55 * k)])
		_fx.draw_polygon(pts, cs)
		var pts2 := PackedVector2Array([a + n * 0.8, to + n * w * 0.35, to - n * w * 0.35, a - n * 0.8])
		var cw := Color(1.0, 0.95, 0.8)
		_fx.draw_polygon(pts2, PackedColorArray([Color(cw, 0.5 * k), Color(col, 0.15 * k), Color(col, 0.15 * k), Color(cw, 0.5 * k)]))
		_fx.draw_texture_rect(FxLayer.puff(), Rect2(to - Vector2(w, w) * 1.4, Vector2(w, w) * 2.8), false, Color(col, 0.5 * k))
	# the burns' ember edge
	for sp: Dictionary in _spots:
		var r: float = sp.r
		if r < 1.0: continue
		var c := _to_card(sp.p)
		var hot: float = sp.hot
		var pts := _blob(c, r, float(sp.seed), 1.0)
		pts.append(pts[0])
		var e := Color(1.0, 0.42, 0.08, 0.85 * hot * (0.8 + 0.2 * sin(_t * 14.0 + float(sp.seed))))
		_fx.draw_polyline(pts, Color(e.r, e.g * 0.6, e.b, e.a * 0.35), 7.0, true)
		_fx.draw_polyline(pts, e, 1.8, true)
	for s: Dictionary in _sparks:
		var u := float(s.age) / float(s.life)
		var a := 1.0 - u
		_fx.draw_circle(s.p, 2.4 * a + 0.5, Color(col, 0.45 * a))
		_fx.draw_circle(s.p, 1.0, Color(1.0, 0.95, 0.75, 0.9 * a))
	for q: Dictionary in _ash:
		if q.hot:
			var u := float(q.age) / float(q.life)
			_fx.draw_circle(q.p, float(q.sz) * 0.6, Color(1.0, 0.45, 0.1, 0.7 * (1.0 - u) * (1.0 - u)))

func _draw_smoke() -> void:
	for q: Dictionary in _puffs:
		var u := float(q.age) / float(q.life)
		var s: float = float(q.sz) * (0.6 + 0.9 * u)
		_smoke.draw_texture_rect(FxLayer.puff(), Rect2((q.p as Vector2) - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(0.32, 0.3, 0.3, 0.32 * smoothstep(0.0, 0.15, u) * (1.0 - u)))
	for q: Dictionary in _ash:
		var u := float(q.age) / float(q.life)
		var sz: float = q.sz
		_smoke.draw_rect(Rect2((q.p as Vector2) - Vector2(sz, sz * 0.6) * 0.5, Vector2(sz, sz * 0.6)), Color(0.12, 0.11, 0.1, 0.85 * (1.0 - u)))
