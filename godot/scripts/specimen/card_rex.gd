class_name CardRex
extends Control
## (2.12) The tyrannosaur's lava awakening (a beast skull's legend «lavaborn», SpecBeastFx.Rex) and its card: it has
## not died, it has cooled — and now and then it wakes.
## - its steps before it roars: three, heavier each — the card shaken, a ring of heat running out over the panel's
##   slate from under the stone, the words hopping as it passes them;
## - its roar: the figures and the badges are thrown back from the stone and glow; ash flies out over the card and
##   settles on it, and lies there till a finger brushes it off; the brass of the frame runs with veins of heat
##   (CardLava's, with no drops);
## - and it bites the card (a first one only roared, and cracked the slate: «boring» — the beast itself did nothing):
##   its head of heat comes off the bone, grows to the size of the window, its jaws wide, comes down on the panel's
##   top edge and shuts them (a layer of its own over the card: the skull's shell again, big — Rex.shell); it tugs,
##   and lets go. A piece is bitten out of the panel, its edge scalloped by the teeth and molten: what was written
##   there is gone, cracks run out from the bite; then lava wells up in it, crusts over, and the panel is whole;
## - the cracks cool: orange, red, dark, crust over and close in a quarter of a minute; a tap on a crack while it is
##   still there blows it hot again;
## - a tap on the stone wakes it at once; by itself it wakes every so often (the callouts open from the badges, as the
##   other beasts': Reveal).
## Keys: `rex_tap=S` a tap on the stone every S seconds, `rex_every=S` the first waking after S seconds.

const FIRST := 5.0
const EVERY := Vector2(17.0, 24.0)
const SPEED := 560.0          # the cracks' front and the roar's, pt/s
const RING := 380.0
const BRUSH := 24.0
const ASH_MAX := 150
const COOL := 0.26            # a crack's heat: exp(-age * COOL)

var card: Control
var view: SpecView
var info: Control
var rex: SpecBeastFx.Rex
var _in: Control              # the cracks' dark crust, in the panel: over its slate, under its words
var _brand: Control           # the cracks' heat and the rings, in the panel too: added light
var _glow: Control            # sparks, the frame's flash: added, over the card
var _top: Control             # the ash: over the card and its words
var _pit: Control             # the piece bitten out of the panel: over its words, under the glow
var _vein: ColorRect          # veins of heat in the brass (card_lava_glow)
var _segs := []               # {a, b, d0, d1, w, t0}: a crack's piece, `d` along it from where it began
var _crack_t := -100.0
var _origin := Vector2.ZERO   # in the panel: where the cracks began
var _rings := []              # {age, k}
var _jolts := []              # [Control, age (below 0: not yet), k]
var _lean := []               # [Control, how far from the origin, side, k, its own colour]
var _ash := []                # {p, v, rot, spin, sz, col, st (0 flying, 1 lying, 2 brushed off), age, fly}
var _sparks := []             # {p, v, age, life}
var _t := 0.0
var _next := FIRST
var _trem := 0.0
var _trem_v := 0.0
var _shake := 0.0
var _warm := 0.0
var _spew := 0.0
var _ember := 0.0
var _roaring := false
var _tap_every := 0.0
var _tap_in := 0.0
var _roar_t := -100.0
const VM := 44.0              # the big head's layer: this much wider than the card each side
var _vp: SubViewport
var _vrect: TextureRect
var _hcam: Camera3D
var _head: MeshInstance3D
var _hmat: ShaderMaterial
var _lunging := false
var _p0 := Vector2.ZERO       # the skull's mouth on the card as it leaves the bone, and its size there (pt a unit)
var _k0 := 1.0
var _hb := Basis.IDENTITY     # how the skull is turned to the eye
var _target := Vector2.ZERO   # where it bites: on the panel's top edge
var _bite_t := -100.0
var _hole := PackedVector2Array()   # the piece bitten out (the card's points), and its toothed edge
var _arc := PackedVector2Array()
var _crk: Array[ColorRect] = []   # the cracks (card_rex_cracks: the split, and its light), in the panel
var _lava_r: ColorRect        # the lava in the bite (card_rex_lava.gdshader), over the pit
const HW := 82.0              # the bite: half its width, and how deep
const DEEP := 62.0
var rng := RandomNumberGenerator.new()

static func attach(card_: Control, view_: SpecView, info_: Control, fx: String, p: Node3D) -> void:
	if fx != "lavaborn" or card_.has_meta("rex_card"): return
	var found := p.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SpecBeastFx.Rex)
	if found.is_empty(): return
	card_.set_meta("rex_card", true)
	p.set_meta("rex_tap", true)
	var cr := CardRex.new()
	cr.card = card_
	cr.view = view_
	cr.info = info_
	cr.rex = found[0]
	card_.add_child(cr)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 5
	rng.randomize()
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("rex_tap="): _tap_every = float(ar.get_slice("=", 1))
		if ar.begins_with("rex_every="): _next = float(ar.get_slice("=", 1))
	_tap_in = _tap_every
	_in = Control.new()
	_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_in.clip_contents = true
	info.add_child(_in)
	info.move_child(_in, mini(1, info.get_child_count() - 1))
	_in.draw.connect(_draw_crust)
	_brand = Control.new()
	_brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brand.clip_contents = true
	_brand.material = FxLayer.add_material()
	info.add_child(_brand)
	info.move_child(_brand, mini(2, info.get_child_count() - 1))
	# (12.12: the panel is a container — when it lays its children out it puts these inside its margins, a strip of
	# its slate left at each side until the next frame; they go back over the whole panel right after it)
	if info is Container: (info as Container).sort_children.connect(func() -> void:
		for n: Control in [_in, _brand]:
			if is_instance_valid(n) and is_instance_valid(info):
				n.position = Vector2.ZERO
				n.size = info.size)
	_brand.draw.connect(_draw_heat)
	# the cracks: a shader's (lines drawn by code were «poor beside the rest»)
	for k in 2:
		var cr := ColorRect.new()
		cr.color = Color.WHITE
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cm := ShaderMaterial.new()
		cm.shader = preload("res://shaders/card_rex_cracks.gdshader") if k == 0 else preload("res://shaders/card_rex_cracks_glow.gdshader")
		cr.material = cm
		cr.visible = false
		(_in if k == 0 else _brand).add_child(cr)
		_crk.append(cr)
	_vein = ColorRect.new()
	_vein.color = Color.WHITE
	_vein.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/card_lava_glow.gdshader")
	vm.set_shader_parameter("glow", 1)
	vm.set_shader_parameter("part", 0)
	var none: Array[Vector4] = []
	var ones: Array[Vector4] = []
	for i in 8:
		none.append(Vector4(0, 0, -9.0, 0))
		ones.append(Vector4(0, 1, 0, 0))
	vm.set_shader_parameter("da", none)
	vm.set_shader_parameter("db", none)
	vm.set_shader_parameter("dc", ones)
	_vein.material = vm
	add_child(_vein)
	_pit = Control.new()
	_pit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pit.draw.connect(_draw_pit)
	add_child(_pit)
	_lava_r = ColorRect.new()
	_lava_r.color = Color.WHITE
	_lava_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lm := ShaderMaterial.new()
	lm.shader = preload("res://shaders/card_rex_lava.gdshader")
	_lava_r.material = lm
	_lava_r.visible = false
	_pit.add_child(_lava_r)
	_glow = Control.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = FxLayer.add_material()
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_ash)
	add_child(_top)
	rex.stepped.connect(_step)
	rex.roared.connect(_roar)
	rex.bit.connect(_bite)
	view.tapped.connect(_call)
	tree_exiting.connect(_rest)

func _rest() -> void:
	if is_instance_valid(_in): _in.queue_free()
	if is_instance_valid(_brand): _brand.queue_free()
	if is_instance_valid(card): card.rotation = 0.0
	for l: Array in _lean:
		if is_instance_valid(l[0]):
			(l[0] as Control).rotation = 0.0
			(l[0] as Control).self_modulate = l[4]
	for j: Array in _jolts:
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0

## a tap on the stone: it wakes
func _call() -> void:
	if is_instance_valid(rex) and rex.wake(): _next = rng.randf_range(EVERY.x, EVERY.y)

## where the skull's mouth is over the panel (a point of the info panel's top edge)
func _mouth_x() -> float:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	var g := view.get_global_transform() * (cam.unproject_position(rex.global_transform * rex.mouth) * k)
	return clampf((info.get_global_transform().affine_inverse() * g).x, info.size.x * 0.2, info.size.x * 0.8)

func _words() -> Array:
	var out := []
	for n in info.find_children("*", "Label", true, false):
		var l := n as Label
		if l.is_visible_in_tree() and l.size.x >= 4.0: out.append(l)
	return out

## a step: the card shaken, a ring of heat out over the slate, the words hopping as it reaches them
func _step(k: int) -> void:
	if not view.is_visible_in_tree(): return
	var f := [0.5, 0.75, 1.0][clampi(k, 0, 2)] as float
	Sfx.play("rex_step_%d" % clampi(k, 0, 2))
	# (it growls as it comes, before the last step)
	if k == 1: Sfx.play("rex_growl")
	Sfx.buzz(int(25 + 40 * f))
	_trem_v += (1.0 if k % 2 == 0 else -1.0) * 0.42 * f
	_origin = Vector2(_mouth_x(), 0.0)
	_rings.append({age = 0.0, k = f})
	if _roaring: return
	for l: Label in _words():
		var c := info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
		_jolts.append([l, -c.distance_to(_origin) / RING, (1.0 if c.x > _origin.x else -1.0) * f])

## a crack: a walk from `at` the way `ang`, `len` long, thinning; it forks as it goes
func _crack(at: Vector2, ang: float, d: float, left: float, w: float, depth: int) -> void:
	var here := at
	while left > 0.0:
		# (straight runs and sharp turns, as stone breaks: an even wander read as roots)
		var st := rng.randf_range(7.0, 30.0)
		ang += rng.randf_range(0.2, 0.7) * (1.0 if rng.randf() < 0.5 else -1.0)
		# (down and out: never back up toward the stone)
		ang = clampf(ang, 0.12, PI - 0.12)
		var to := here + Vector2.from_angle(ang) * st
		if to.x < 4.0 or to.x > info.size.x - 4.0 or to.y > info.size.y - 4.0 or _segs.size() >= 48: return
		_segs.append({a = here, b = to, d0 = d, d1 = d + st, w = w, t0 = -100.0})
		d += st
		left -= st
		w = maxf(0.8, w * 0.93)
		here = to
		if depth < 2 and rng.randf() < 0.24:
			_crack(here, ang + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.5, 1.1), d, left * rng.randf_range(0.35, 0.7), w * 0.7, depth + 1)

## its roar: the slate cracks from under the stone, the words thrown back and glowing, ash and sparks out over the card
func _roar() -> void:
	if not view.is_visible_in_tree(): return
	Sfx.play("rex_roar")
	Sfx.buzz(600)
	_roaring = true
	_warm = 1.0
	_origin = Vector2(_mouth_x(), 0.0)
	_roar_t = _t
	for l: Array in _lean:
		if is_instance_valid(l[0]):
			(l[0] as Control).rotation = 0.0
			(l[0] as Control).self_modulate = l[4]
	_lean.clear()
	for j: Array in _jolts:
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0
	_jolts.clear()
	for l: Label in _words():
		var c := info.get_global_transform().affine_inverse() * l.get_global_rect().get_center()
		_lean.append([l, c.distance_to(_origin), 1.0 if c.x > _origin.x else -1.0, rng.randf_range(0.7, 1.3), l.self_modulate])
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	for i in 46:
		var d := Vector2.from_angle(rng.randf_range(0.1, PI - 0.1))
		_sparks.append({p = off + _origin + d * 6.0, v = d * rng.randf_range(160.0, 520.0), age = 0.0, life = rng.randf_range(0.5, 1.3)})

## a point of the stone's scene on the card
func _proj(w: Vector3) -> Vector2:
	var cam := view.studio.cam
	var k := view.size / Vector2(maxi(1, view.studio.vp.size.x), maxi(1, view.studio.vp.size.y))
	return get_global_transform().affine_inverse() * (view.get_global_transform() * (cam.unproject_position(w) * k))

## the big head's layer: a world of its own, a point of the card a unit of it, seen square on; black, added to the card
func _head_layer() -> void:
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	_vp.add_child(env)
	_hcam = Camera3D.new()
	_hcam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_hcam.near = 1.0
	_hcam.far = 4000.0
	_vp.add_child(_hcam)
	_hcam.current = true
	_head = MeshInstance3D.new()
	_head.mesh = rex.shell
	_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hmat = ShaderMaterial.new()
	_hmat.shader = SpecBeastFx.GHOST
	# (dim: the shell is thousands of facets one over another, added — a first one burnt out white)
	_hmat.set_shader_parameter("col", Vector3(0.26, 0.05, 0.008))
	_hmat.set_shader_parameter("seed", 3.0)
	_hmat.set_shader_parameter("fill", 0.0)
	_hmat.set_shader_parameter("smoke", 1.0)
	_hmat.set_shader_parameter("jaw_hinge", SpecBeastFx.REX_HINGE)
	_head.material_override = _hmat
	_vp.add_child(_head)
	_vrect = TextureRect.new()
	_vrect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vrect.texture = _vp.get_texture()
	_vrect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vrect.stretch_mode = TextureRect.STRETCH_SCALE
	var am := ShaderMaterial.new()
	am.shader = preload("res://shaders/add_rgb.gdshader")
	_vrect.material = am
	add_child(_vrect)
	# (under the sparks and the ash)
	move_child(_vrect, _glow.get_index())

## its head over the card: off the bone where the skull is, drawn back a moment, then down on the panel's edge growing,
## its jaws wide; they shut (Rex.bit); it tugs at what it has hold of, lets go, and is gone
func _drive_head() -> void:
	var on := rex.at >= SpecBeastFx.Rex.T_LUNGE and rex.at < SpecBeastFx.Rex.T_SNAP + 0.8 and rex.shell != null and view.is_visible_in_tree()
	if not on:
		if _vrect and _vrect.visible:
			_vrect.visible = false
			_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_lunging = false
		return
	if _vp == null: _head_layer()
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	if not _lunging:
		_lunging = true
		var cam := view.studio.cam
		var w0 := rex.global_transform * SpecBeastFx.REX_GAPE
		_p0 = _proj(w0)
		_k0 = _proj(w0 + cam.global_basis.x.normalized()).distance_to(_p0) * rex.global_basis.x.length()
		_hb = (cam.global_basis.orthonormalized().inverse() * rex.global_basis).orthonormalized()
		_target = Vector2(clampf(_p0.x, size.x * 0.32, size.x * 0.68), off.y + 8.0)
	var lw := size + Vector2(VM, VM) * 2.0
	var want := Vector2i(lw * 2.0)
	if _vp.size != want: _vp.size = want
	_vrect.position = -Vector2(VM, VM)
	_vrect.size = lw
	_vrect.visible = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_hcam.size = lw.y
	_hcam.position = Vector3(lw.x * 0.5, -lw.y * 0.5, 2000.0)
	var u := clampf((rex.at - SpecBeastFx.Rex.T_LUNGE) / (SpecBeastFx.Rex.T_SNAP - SpecBeastFx.Rex.T_LUNGE), 0.0, 1.0)
	var after := rex.at - SpecBeastFx.Rex.T_SNAP
	# (drawn back first, then down fast)
	var e := pow(u, 2.4) - 0.22 * sin(u * PI) * (1.0 - u)
	var k1 := maxf(_k0 * 1.9, size.x * 0.95 / 1.45)
	var k := lerpf(_k0, k1, clampf(e, -0.1, 1.0))
	var at := _p0.lerp(_target, e)
	var jaw := 0.34 * smoothstep(0.0, 0.5, u)
	var shown := smoothstep(0.0, 0.3, u)
	if after >= 0.0:
		jaw = lerpf(0.34, -0.44, smoothstep(0.0, 0.06, after))
		at += Vector2(sin(after * 38.0) * 5.0 * exp(-after * 4.0), -22.0 * smoothstep(0.08, 0.4, after) - 130.0 * smoothstep(0.45, 1.15, after))
		k *= 1.0 - 0.22 * smoothstep(0.45, 1.15, after)
		shown = 1.0 - smoothstep(0.22, 0.75, after)
	_hmat.set_shader_parameter("jaw_a", jaw)
	_hmat.set_shader_parameter("show", shown)
	# (however the stone is turned, it comes round to the panel as it lunges: turned away, it bit sideways, or with
	# the back of its head) its nose down and at the eye, the top of its head seen
	var nz := Vector3(-0.3, -0.72, 0.62).normalized()
	var ny := (Vector3(0.0, 0.6, 0.75) - nz * Vector3(0.0, 0.6, 0.75).dot(nz)).normalized()
	var face := Basis(ny.cross(nz), ny, nz)
	var bas := Basis(Quaternion(_hb).slerp(Quaternion(face), smoothstep(0.0, 0.55, u))).scaled(Vector3.ONE * k)
	var lp := at + Vector2(VM, VM)
	_head.transform = Transform3D(bas, Vector3(lp.x, -lp.y, 0.0) - bas * SpecBeastFx.REX_GAPE)

## its jaws shut on the panel: a piece bitten out of it, cracks out from the bite, chips of slate and sparks
func _bite() -> void:
	if not view.is_visible_in_tree() or not _lunging: return
	Sfx.play("rex_bite")
	Sfx.buzz(140)
	_trem_v += 1.1
	_warm = 1.0
	_bite_t = _t
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	var c := Vector2(_target.x, off.y)
	# (the bite takes the brass band over the panel with it — left, it lay across the hole; the lava in it stands
	# no higher than the panel's own edge: it stood over the band, a patch above the panel)
	# (its toothed edge runs on up through the band to the band's top, flaring a little: it stopped at the panel's
	# edge, a straight step above it with no edge at all)
	var up_r := Vector2(c.x + HW * 0.9, off.y - 8.0)
	var up_l := Vector2(c.x - HW * 0.9, off.y - 8.0)
	_hole = PackedVector2Array([up_l, up_r])
	_arc = PackedVector2Array([up_r, Vector2(c.x + HW * 0.875, off.y - 3.5)])
	_hole.append(_arc[1])
	for i in 61:
		var a := PI * i / 60.0
		# (each tooth leaves its scoop: cusps of slate between them)
		var r := 0.84 + 0.18 * absf(sin(a * 5.0)) + 0.03 * sin(a * 23.0 + 1.3)
		var p := c + Vector2(cos(a) * HW * r, sin(a) * DEEP * r)
		_hole.append(p)
		_arc.append(p)
	_arc.append(Vector2(c.x - HW * 0.875, off.y - 3.5))
	_hole.append(_arc[_arc.size() - 1])
	_arc.append(up_l)
	_ash = _ash.filter(func(q: Dictionary) -> bool: return not (int(q.st) == 1 and Geometry2D.is_point_in_polygon(q.p, _hole)))
	# cracks out from the bite
	_segs.clear()
	_crack_t = _t
	_origin = c - off
	for i in 5:
		var a := lerpf(0.3, PI - 0.3, (i + rng.randf_range(0.15, 0.85)) / 5.0)
		_crack(_arc[2 + clampi(int(a / PI * 60.0), 0, 60)] - off, a, 0.0, rng.randf_range(50.0, 150.0), rng.randf_range(2.0, 2.8), 0)
	# chips of slate thrown up, and sparks
	for i in 16:
		var d := Vector2.from_angle(-rng.randf_range(0.2, PI - 0.2))
		var g := rng.randf_range(0.09, 0.2)
		_ash.append({p = c + Vector2(rng.randf_range(-HW, HW) * 0.8, rng.randf_range(0.0, 20.0)), v = d * rng.randf_range(120.0, 420.0) + Vector2(0, 260.0),
			rot = rng.randf() * TAU, spin = rng.randf_range(-12.0, 12.0), sz = Vector2(rng.randf_range(5.0, 11.0), rng.randf_range(4.0, 8.0)),
			col = Color(g, g, g * 1.08), st = 0, age = 0.0, fly = rng.randf_range(0.5, 1.1)})
	for i in 40:
		var d := Vector2.from_angle(rng.randf() * TAU)
		_sparks.append({p = c + Vector2(rng.randf_range(-HW, HW) * 0.8, rng.randf_range(-4.0, 30.0)), v = d * rng.randf_range(80.0, 420.0), age = 0.0, life = rng.randf_range(0.4, 1.2)})

func _flake(off: Vector2) -> void:
	var d := Vector2.from_angle(rng.randf_range(0.05, PI - 0.05))
	var g := rng.randf_range(0.3, 0.72)
	_ash.append({p = off + _origin + Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-14.0, 4.0)), v = d * rng.randf_range(130.0, 620.0),
		rot = rng.randf() * TAU, spin = rng.randf_range(-7.0, 7.0), sz = Vector2(rng.randf_range(3.0, 7.5), rng.randf_range(2.0, 4.2)),
		col = Color(g, g * 0.97, g * 0.94), st = 0, age = 0.0, fly = rng.randf_range(0.7, 1.9)})

## a tap on a crack blows it hot again; a finger over the ash brushes it off
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(info): return
	var rel := Vector2.ZERO
	var pos := Vector2.ZERO
	var press := false
	if e is InputEventScreenDrag:
		rel = (e as InputEventScreenDrag).relative
		pos = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		rel = (e as InputEventMouseMotion).relative
		pos = (e as InputEventMouseMotion).position
	elif e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		pos = (e as InputEventScreenTouch).position
		press = true
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		pos = (e as InputEventMouseButton).position
		press = true
	else: return
	var at := get_global_transform().affine_inverse() * pos
	if press:
		var ip := info.get_global_transform().affine_inverse() * pos
		var hit := false
		for sg: Dictionary in _segs:
			if _t - _crack_t < float(sg.d1) / SPEED: continue
			if Geometry2D.get_closest_point_to_segment(ip, sg.a, sg.b).distance_to(ip) < 44.0:
				sg.t0 = _t
				hit = true
		if hit:
			Sfx.play("sh_flame")
			Sfx.buzz(18)
			for i in 9:
				var d := Vector2.from_angle(rng.randf() * TAU)
				_sparks.append({p = at, v = d * rng.randf_range(40.0, 160.0) + Vector2(0, -40.0), age = 0.0, life = rng.randf_range(0.3, 0.8)})
		return
	for q: Dictionary in _ash:
		if int(q.st) == 1 and (q.p as Vector2).distance_to(at) < BRUSH:
			q.st = 2
			q.age = 0.0
			q.v = rel * rng.randf_range(9.0, 18.0) + Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-50.0, 10.0))
			q.spin = rng.randf_range(-9.0, 9.0)

## when a crack's piece was last heated: when the front reached it, or a tap since
func _hot_since(sg: Dictionary) -> float:
	return _t - maxf(_crack_t + float(sg.d0) / SPEED, float(sg.t0))

func _process(dt: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(info) or not is_instance_valid(rex) or not is_instance_valid(card):
		queue_free()
		return
	_t += dt
	position = Vector2.ZERO
	size = card.size
	_in.position = Vector2.ZERO
	_in.size = info.size
	_brand.position = Vector2.ZERO
	_brand.size = info.size
	_glow.size = size
	_top.size = size
	_pit.size = size
	var shown := view.is_visible_in_tree()
	if _tap_every > 0.0:
		_tap_in -= dt
		if _tap_in <= 0.0:
			_tap_in = _tap_every
			_call()
	if shown and rex.at < 0.0 and card.scale.is_equal_approx(Vector2.ONE):
		_next -= dt
		if _next <= 0.0: _call()
	var off := get_global_transform().affine_inverse() * info.get_global_rect().position
	_drive_head()
	if not _hole.is_empty() and _t - _bite_t > 11.6:
		_hole = PackedVector2Array()
		_arc = PackedVector2Array()
	# the lava in the bite
	_lava_r.visible = not _hole.is_empty()
	if _lava_r.visible:
		var b := _t - _bite_t
		_lava_r.position = Vector2.ZERO
		_lava_r.size = size
		var lm := _lava_r.material as ShaderMaterial
		lm.set_shader_parameter("card", size)
		lm.set_shader_parameter("c", Vector2(_target.x, off.y))
		lm.set_shader_parameter("hw", HW)
		lm.set_shader_parameter("deep", DEEP)
		lm.set_shader_parameter("top", off.y - 1.0)
		lm.set_shader_parameter("level", _lava_k(b))
		lm.set_shader_parameter("cool", smoothstep(4.2, 9.0, b))
		lm.set_shader_parameter("gone", 1.0 - smoothstep(9.4, 11.4, b))
		lm.set_shader_parameter("now", _t)
	# the veins of heat in the brass: a smoulder, more as it heats, a blaze as it roars
	var ig: Rect2 = card.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
	_vein.global_position = card.global_position
	_vein.size = card.size
	var vm := _vein.material as ShaderMaterial
	vm.set_shader_parameter("card", card.size)
	vm.set_shader_parameter("frame_in", Reveal.CARD_PAD)
	vm.set_shader_parameter("now", _t)
	vm.set_shader_parameter("rim_top", ig.position.y - 20.0 / 3.6)
	vm.set_shader_parameter("rim_bot", ig.position.y)
	vm.set_shader_parameter("rim_l", ig.position.x + Reveal.INFO_R + 6.0)
	vm.set_shader_parameter("rim_r", ig.end.x - Reveal.INFO_R - 6.0)
	vm.set_shader_parameter("heat", 0.05 + 0.2 * rex.heat + 0.5 * _warm)
	_warm = move_toward(_warm, 0.0, dt * 0.45)
	# while it roars: the card shaken, ash thrown out
	if rex.roar > 0.05 and shown:
		_shake -= dt
		if _shake <= 0.0:
			_shake = 0.045
			_trem_v += rng.randf_range(-1.0, 1.0) * 0.36 * rex.roar
		_spew += dt * 30.0 * rex.roar
		while _spew >= 1.0:
			_spew -= 1.0
			_flake(off)
	elif _roaring and rex.roar <= 0.05 and rex.at > SpecBeastFx.Rex.T_ROAR + 0.5 or rex.at < 0.0: _roaring = false
	# a few embers going up from the foot of the window, more while it is hot
	if shown:
		_ember += dt * (0.8 + 3.0 * rex.heat)
		while _ember >= 1.0:
			_ember -= 1.0
			_sparks.append({p = off + Vector2(rng.randf_range(10.0, info.size.x - 10.0), rng.randf_range(-4.0, 6.0)), v = Vector2(rng.randf_range(-12.0, 12.0), -rng.randf_range(20.0, 55.0)), age = 0.0, life = rng.randf_range(1.2, 2.6), up = true})
	for rg: Dictionary in _rings: rg.age = float(rg.age) + dt
	_rings = _rings.filter(func(rg: Dictionary) -> bool: return float(rg.age) < 1.3)
	for s: Dictionary in _sparks:
		s.age = float(s.age) + dt
		s.v = (s.v as Vector2) * (1.0 - 1.8 * dt) + Vector2(sin(_t * 3.0 + (s.p as Vector2).x) * 14.0, -20.0 if s.has("up") else 90.0) * dt
		s.p = (s.p as Vector2) + (s.v as Vector2) * dt
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s.age) < float(s.life))
	# the ash: thrown out, slowing, settling where it stops; brushed off, it flies and is gone
	var lying := 0
	for q: Dictionary in _ash:
		q.age = float(q.age) + dt
		match int(q.st):
			0:
				q.v = (q.v as Vector2) * (1.0 - 2.4 * dt) + Vector2(sin(_t * 2.0 + float(q.rot)) * 20.0, 26.0) * dt
				q.p = (q.p as Vector2) + (q.v as Vector2) * dt
				q.rot = float(q.rot) + float(q.spin) * dt
				var p: Vector2 = q.p
				if float(q.age) > float(q.fly) or p.y > size.y - 10.0:
					q.st = 1
					q.p = Vector2(clampf(p.x, 8.0, size.x - 8.0), clampf(p.y, off.y - 4.0, size.y - 9.0))
			1: lying += 1
			2:
				q.v = (q.v as Vector2) * (1.0 - 2.0 * dt) + Vector2(0, 160.0) * dt
				q.p = (q.p as Vector2) + (q.v as Vector2) * dt
				q.rot = float(q.rot) + float(q.spin) * dt
	_ash = _ash.filter(func(q: Dictionary) -> bool: return not (int(q.st) == 2 and float(q.age) > 0.7))
	# (no more than lies comfortably: the oldest goes)
	while lying > ASH_MAX:
		for i in _ash.size():
			if int(_ash[i].st) == 1:
				_ash.remove_at(i)
				break
		lying -= 1
	# the words: hopping as a step's ring reaches them; thrown back by the roar, glowing, swinging back
	for j: Array in _jolts:
		j[1] = float(j[1]) + dt
		if is_instance_valid(j[0]) and float(j[1]) >= 0.0:
			var c: Control = j[0]
			c.pivot_offset = c.size * 0.5
			c.rotation = sin(float(j[1]) * 30.0) * exp(-float(j[1]) * 8.0) * 0.11 * float(j[2])
	_jolts = _jolts.filter(func(j: Array) -> bool:
		if float(j[1]) < 0.7: return true
		if is_instance_valid(j[0]): (j[0] as Control).rotation = 0.0
		return false)
	if not _lean.is_empty():
		var since0 := _t - _roar_t
		for l: Array in _lean:
			if not is_instance_valid(l[0]): continue
			var c: Control = l[0]
			var since := since0 - float(l[1]) / SPEED
			var lean := 0.0
			var hot := 0.0
			if since > 0.0:
				lean = (0.3 * exp(-since * 1.5) + 0.1 * sin(since * 10.0) * exp(-since * 2.6)) * float(l[3]) * (1.0 - smoothstep(2.4, 3.6, since))
				hot = exp(-since * 0.9)
			c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
			c.rotation = lean * float(l[2])
			c.self_modulate = (l[4] as Color).lerp(Color(1.0, 0.5, 0.15, (l[4] as Color).a), hot * 0.85)
		if since0 > 5.0:
			for l: Array in _lean:
				if is_instance_valid(l[0]):
					(l[0] as Control).rotation = 0.0
					(l[0] as Control).self_modulate = l[4]
			_lean.clear()
	# the cracks close when the last of them has gone cold and crusted over
	if not _segs.is_empty():
		var live := false
		for sg: Dictionary in _segs:
			if _hot_since(sg) < 18.0:
				live = true
				break
		if not live: _segs.clear()
	var steps := maxi(1, int(ceil(dt / 0.008)))
	for i in steps:
		var h := dt / steps
		_trem_v += (-_trem * 520.0 - _trem_v * 15.0) * h
		_trem += _trem_v * h
	if absf(_trem) < 0.0001 and absf(_trem_v) < 0.001:
		_trem = 0.0
		_trem_v = 0.0
	if card.scale.is_equal_approx(Vector2.ONE):
		card.pivot_offset = Vector2(card.size.x * 0.5, card.size.y)
		card.rotation = _trem
	# the cracks, to their shader
	var sa: Array[Vector4] = []
	var sb: Array[Vector4] = []
	var front := (_t - _crack_t) * SPEED
	for sg: Dictionary in _segs:
		sa.append(Vector4((sg.a as Vector2).x, (sg.a as Vector2).y, (sg.b as Vector2).x, (sg.b as Vector2).y))
		sb.append(Vector4(clampf((front - float(sg.d0)) / (float(sg.d1) - float(sg.d0)), 0.0, 1.0), float(sg.w) * 1.9, _hot_since(sg), 0.0))
	while sa.size() < 48:
		sa.append(Vector4.ZERO)
		sb.append(Vector4.ZERO)
	for cr in _crk:
		cr.visible = not _segs.is_empty()
		cr.position = Vector2.ZERO
		cr.size = info.size
		var cm := cr.material as ShaderMaterial
		cm.set_shader_parameter("area", info.size)
		cm.set_shader_parameter("n", _segs.size())
		cm.set_shader_parameter("sa", sa)
		cm.set_shader_parameter("sb", sb)
		cm.set_shader_parameter("now", _t)
		cm.set_shader_parameter("cool_k", COOL)
	_in.queue_redraw()
	_brand.queue_redraw()
	_glow.queue_redraw()
	_top.queue_redraw()
	_pit.queue_redraw()

## how much of a crack's piece the front has reached: its far end, or INF if none of it yet
func _reached(sg: Dictionary) -> Vector2:
	var front := (_t - _crack_t) * SPEED
	if front <= float(sg.d0): return Vector2.INF
	return (sg.a as Vector2).lerp(sg.b, clampf((front - float(sg.d0)) / (float(sg.d1) - float(sg.d0)), 0.0, 1.0))

func _draw_crust() -> void:
	pass

## the cracks' heat — white-yellow, orange, a dull red, out — and a step's ring of heat running out over the slate
func _draw_heat() -> void:
	for rg: Dictionary in _rings:
		var u := float(rg.age) / 1.3
		var r := float(rg.age) * RING
		var a := (1.0 - u) * (1.0 - u) * 0.55 * float(rg.k)
		_brand.draw_arc(_origin, r, 0.0, PI, 40, Color(1.0, 0.3, 0.05, a * 0.45), 16.0, true)
		_brand.draw_arc(_origin, r, 0.0, PI, 40, Color(1.0, 0.55, 0.18, a), 3.0, true)
	# where it broke out: a glow under the stone while it is hot
	if not _segs.is_empty():
		var h0 := exp(-(_t - _crack_t) * 0.5)
		if h0 > 0.02:
			var r0 := 60.0
			_brand.draw_texture_rect(FxLayer.puff(), Rect2(_origin - Vector2(r0, r0 * 0.6), Vector2(r0 * 2.0, r0 * 1.2)), false, Color(1.0, 0.5, 0.15, 0.7 * h0))

func _draw_glow() -> void:
	# the bite: its edge molten, cooling; lava welling up in it, and going dark
	if not _hole.is_empty():
		var b := _t - _bite_t
		# its light on what is round it, while it is molten
		var well := smoothstep(1.3, 2.6, b) * (1.0 - smoothstep(4.4, 8.0, b))
		if well > 0.01:
			var mid := (_arc[32] + _arc[2] + _arc[62]) / 3.0
			_glow.draw_texture_rect(FxLayer.puff(), Rect2(mid - Vector2(105.0, 66.0), Vector2(210.0, 132.0)), false, Color(1.0, 0.42, 0.1, 0.3 * well * (0.85 + 0.15 * sin(_t * 2.6))))
		var hot := maxf(exp(-b * 0.55), well * 0.8) * (1.0 - smoothstep(8.0, 10.5, b))
		if hot > 0.02:
			var col := Color(0.8, 0.1, 0.02).lerp(Color(1.0, 0.4, 0.08), smoothstep(0.1, 0.5, hot)).lerp(Color(1.0, 0.9, 0.6), smoothstep(0.7, 1.0, hot))
			# (thinning and going out toward its two ends: a broad orange stripe broke off short at the band, whether it
			# ran through the brass or stopped under it — «not neat» both ways)
			_edge(_glow, Color(1.0, 0.25, 0.04, 0.3 * hot), 11.0)
			_edge(_glow, Color(col.r, col.g, col.b, hot), 2.6)
	for s: Dictionary in _sparks:
		var u := float(s.age) / float(s.life)
		var a := smoothstep(0.0, 0.1, u) * (1.0 - u)
		_glow.draw_circle(s.p, 2.6 * a + 0.5, Color(1.0, 0.4, 0.08, 0.45 * a))
		_glow.draw_circle(s.p, 1.0, Color(1.0, 0.85, 0.5, 0.9 * a))
	# the ash still glowing at its edges as it flies
	for q: Dictionary in _ash:
		if int(q.st) == 0 and float(q.age) < 0.6:
			_glow.draw_circle(q.p, 2.2, Color(1.0, 0.45, 0.1, 0.5 * (1.0 - float(q.age) / 0.6)))

## the ash: flakes, grey, lying where they fell
## how far the lava has risen in the bite (0 its bottom .. 1 full), `b` seconds after it: slow, slower as it fills
func _lava_k(b: float) -> float:
	var u := clampf((b - 1.3) / 3.1, 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 2.2)

## the bite's edge as a line, `w` wide: going out to nothing over its last points at either end
func _edge(ci: Control, col: Color, w: float) -> void:
	const TAPER := 22.0
	var n := _arc.size()
	if n < 2: return
	var along := PackedFloat32Array()
	along.resize(n)
	along[0] = 0.0
	for i in range(1, n): along[i] = along[i - 1] + _arc[i].distance_to(_arc[i - 1])
	var total := along[n - 1]
	# (one line, its colour going out along it: pieces of their own widths with a round at each joint were a string
	# of beads — the rounds doubled the light)
	var cols := PackedColorArray()
	cols.resize(n)
	for i in n:
		var f := smoothstep(0.0, TAPER, minf(along[i], total - along[i]))
		cols[i] = Color(col.r, col.g, col.b, col.a * f * f)
	ci.draw_polyline_colors(_arc, cols, w, true)

## the piece bitten out: dark behind the panel; lava wells up in it (its light: _draw_glow), crusts over, and the
## slate is whole again
func _draw_pit() -> void:
	if _hole.is_empty(): return
	var b := _t - _bite_t
	var gone := 1.0 - smoothstep(9.4, 11.4, b)
	# (a hole, not a dark patch: the stone's own picture goes on behind the panel — it is drawn again in the bite, so
	# what is behind the panel there is seen; a flat dark backing stood out against the stone when it was zoomed in)
	var to_view := view.get_global_transform().affine_inverse() * get_global_transform()
	var uvs := PackedVector2Array()
	for q in _hole: uvs.append((to_view * q) / view.size)
	_pit.draw_colored_polygon(_hole, Color(1, 1, 1, gone), uvs, view._img.texture)
	# (in the depth of it a little shade, under the panel's thickness)
	_edge(_pit, Color(0.0, 0.0, 0.0, 0.35 * gone), 14.0)
	# (the cut edge of the slate: a dark lip inside it)
	_edge(_pit, Color(0.0, 0.0, 0.0, 0.7 * gone), 5.0)

func _draw_ash() -> void:
	for q: Dictionary in _ash:
		var a := 0.9
		if int(q.st) == 2: a *= 1.0 - float(q.age) / 0.7
		var sz: Vector2 = q.sz
		var c: Color = q.col
		_top.draw_set_transform(q.p, float(q.rot), Vector2.ONE)
		_top.draw_rect(Rect2(-sz * 0.5 + Vector2(0.6, 0.8), sz), Color(0, 0, 0, 0.25 * a))
		_top.draw_colored_polygon(PackedVector2Array([Vector2(-sz.x * 0.5, -sz.y * 0.2), Vector2(-sz.x * 0.1, -sz.y * 0.5), Vector2(sz.x * 0.5, -sz.y * 0.1), Vector2(sz.x * 0.3, sz.y * 0.5), Vector2(-sz.x * 0.3, sz.y * 0.4)]), Color(c.r, c.g, c.b, a))
	_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
