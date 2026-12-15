class_name SpecBeastFx
extends RefCounted
## The legends of an animal's skull (SpecSkull, docs/skulls.md "черепа зверей"), each for its kind of beast:
## horned — blossoming horns (they flower, shed their petals and flower again), starlit horns (dark glass with a sky
## inside), thunder horns (lightning leaps between their tips); hunters — kitsune fire (blue wisps circling, diving into
## the eyes), the wolf's moon (a moon over it going through its phases, the eyes flashing at the full), the beast's
## breath (steam from its nose, an ember glowing in its throat); birds — phoenix feathers (embers running along its
## feathers, sparks off its crown), the raven's eye (a living eye in its socket, blinking); the old reptiles —
## lava awakening (basalt bone, lava in its cracks, the jaw opening on heat and ash), the amber drop (the skull in a drop
## of amber, old insects drifting in it). Everything in the skull's own space (face toward +Z), before it is posed.

const FLAME := preload("res://shaders/skull_flame.gdshader")
const GLOW := preload("res://shaders/skull_glow.gdshader")
const MOON := preload("res://shaders/beast_moon.gdshader")
const STEAM := preload("res://shaders/beast_steam.gdshader")
const DARK_GHOST := preload("res://shaders/beast_ghost_dark.gdshader")
const PETALS := preload("res://shaders/beast_petals.gdshader")
const GHOST := preload("res://shaders/beast_ghost.gdshader")
const FOX_TAIL := preload("res://shaders/fox_tail.gdshader")
const FIRE := preload("res://shaders/beast_fire.gdshader")
const GHOST_THROUGH := preload("res://shaders/beast_ghost_through.gdshader")
const STAR_HORN := preload("res://shaders/horn_star.gdshader")
const GHOST_DIR := "res://assets/specimen/ghosts/"
const U := preload("res://scripts/specimen/spec_util.gd")

## which legends each beast can have (SpecGenome's pool for an animal's skull)
const HORNED := ["deer", "mouflon", "ram", "longhorn", "musk_ox"]
const POOL := {
	# (2.12) the blossoming horns are the deer's alone, and all it has (they rolled on the mouflon, the ram, the bull
	# and the musk ox too; the deer had starlit and thunder horns besides)
	# (9.12) the starlit horns are no legend of their own any more: the starry sky (CardStarry), which on a horned skull
	# fills its horns with stars too (_starhorn) — alone they were poor, and the starry sky over again
	deer = ["blossom"], mouflon = ["starry", "thunder", "thunder"],
	ram = ["thunder", "thunder", "starry"], longhorn = ["thunder", "starry"],
	musk_ox = ["thunder", "starry"],
	# (2.12) a legend named for a beast is that beast's alone: the wolf's moon the wolf's, the kitsune fire the fox's
	# (they rolled on the lion, the bear and the horse too, and on each other). The lion and the bear: their own, later
	wolf = ["wolfmoon"], fox = ["foxfire"],
	# (12.12) and now their own: the lion's roar (Roarer, CardRoar), the cave bear's den (Denner, CardDen)
	lion = ["roar"], bear = ["den"],
	horse = ["breath"],
	# (11.12) the raven's eye is the watching eyes now (SpecSkullFx: a bird's eye in a bird's skull)
	raven = ["watching", "watching", "phoenix"], spoonbill = ["phoenix", "watching"], hornbill = ["phoenix", "phoenix", "watching"],
	# (14.12) the alligator: its own, the lurker — the panel a swamp, its eyes and nostrils above the water (CardLurker);
	# the lava awakening is the tyrannosaur's alone
	alligator = ["lurker"],
	# (2.12) the tyrannosaur: the lava awakening alone, and its own — it wakes and roars (Rex, CardRex); the amber drop
	# is the others'
	# (2.12) the triceratops: the amber drop alone, and its own — the amber thaws and it is alive in it (Thaw, CardAmber)
	trex = ["lavaborn"], triceratops = ["amberdrop"]}
## the beasts whose ghost is part of a legend of their own (26.11; the wolf first: its ghost under the full moon)
## (2.12: and the fox — a kitsune is the fox's spirit: its fires gather into its head)
## (2.12: and the deer — its head of light stands over the skull while its horns are in full flower)
## (2.12: and the bull and the musk ox — their head is seen in the lightning between their horns, a flash at a time)
const GHOST_IN := {wolf = "wolfmoon", fox = "foxfire", deer = "blossom", longhorn = "thunder", musk_ox = "thunder", horse = "breath", trex = "lavaborn", triceratops = "amberdrop",
	lion = "roar", bear = "den", alligator = "lurker"}
const ALL := ["blossom", "starhorn", "thunder", "foxfire", "wolfmoon", "breath", "phoenix", "lavaborn", "amberdrop", "roar", "den", "lurker", "ghost"]

## a beast's legends: its kind's, and its ghost if there is a head for it (assets/specimen/ghosts)
static func pool(beast: String) -> Array:
	var out: Array = (POOL.get(beast, []) as Array).duplicate()
	if ResourceLoader.exists(GHOST_DIR + beast + ".json"):
		# (a beast whose ghost is the face of its own legend has no ghost apart: those rolls go to that legend)
		var home := String(GHOST_IN.get(beast, "ghost"))
		out.append_array([home, home])
	return out

static func dress(b: RefCounted, sk: Dictionary, bones: Array, nrs: Array, bone_m: Material, surf: SpecSurf) -> void:
	var root: Node3D = b.root
	var r := Rng32.new(int(sk.skin_seed) + 911)
	var cr: Geo = bones[0]
	# (10.12: and a pair's second, SpecLegend.PAIRS — the storm under the stars: thunder, and the stars in the horns)
	for lfx: String in [String(sk.fx), String(sk.get("fx2", ""))]:
		_dress_one(lfx, b, root, sk, r, cr, bones, nrs, bone_m, surf)

static func _dress_one(lfx: String, _b: RefCounted, root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, bones: Array, _nrs: Array, bone_m: Material, surf: SpecSurf) -> void:
	match lfx:
		"foxfire": _foxfire(root, sk, r, cr, surf, bones)
		"wolfmoon": _wolfmoon(root, sk, r, cr, surf, bones)
		"breath": _breath(root, sk, r, cr, bones, surf)
		"blossom": _blossom(root, sk, r, bones, surf)
		"starhorn", "starry": _starhorn(sk)
		"thunder": _thunder(root, sk, r, bones, surf)
		"phoenix": _phoenix(root, sk, r, cr, bone_m)
		"lavaborn": _lavaborn(root, sk, r, cr, bone_m, bones, surf)
		"amberdrop": _amberdrop(root, sk, r, bones, surf)
		"roar": _roar(root, sk, cr, bones, surf)
		"den": _den(root, sk, cr, bones, surf)
		"lurker": _lurker(root, sk, cr, bones, surf)
		"ghost": _ghost(root, sk, r, bones, surf)

## the head's middle and size
static func _box(cr: Geo) -> AABB:
	return cr.aabb()

## the tip of the snout (the points furthest forward, +Z), and the nose a little back and up from it
static func _snout(cr: Geo) -> Vector3:
	var bb := cr.aabb()
	var acc := Vector3.ZERO
	var n := 0
	var zmax := bb.end.z
	for p in cr.v:
		if p.z > zmax - bb.size.z * 0.05:
			acc += p
			n += 1
	return acc / maxf(1.0, n)

static func _glow_mat(col: Color, power: float, seed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FLAME
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("col2", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("mode", 1)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("seed", seed)
	return m

static func _quad(parent: Node3D, size: float, m: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * size
	q.mesh = qm
	q.material_override = m
	q.position = at
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	return q

# ---------------------------------------------------------------- hunters

## kitsune fire: 3 to 9 blue wisps (as many as a fox's tails) circle the head on their own tilted rings, each a soft
## ball of cold fire with a tail of fading sparks; now and then one dives into an eye and out again
## (2.12) The fox's own, and its ghost with it (the kitsune is the fox's spirit): every so often the fires leave their
## rings and draw in behind the skull, and the fox's living head forms over the bone out of their light — the fires
## standing in a fan behind it, its tails; it holds, looking, then the head goes out and the fires scatter back
static func _foxfire(root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, surf: SpecSurf, bones: Array = []) -> void:
	root.set_meta("dark", true)
	var bb := _box(cr)
	var w := Wisps.new()
	w.c = bb.get_center() + Vector3(0, bb.size.y * 0.1, 0)
	w.rad = maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * 0.62
	w.r = Rng32.new(int(r.next() * 100000))
	for sx: float in [-1.0, 1.0]:
		var e := SpecSkullFx.eye(surf, sx, sk)
		if not e.is_empty(): w.eyes.append(e.deep)
	var n := 3 + int(r.next() * 7.0)
	sk.foxfire_n = n
	var cols := [Color(0.08, 0.35, 1.0), Color(0.1, 0.55, 1.0), Color(0.35, 0.15, 1.0)]
	var base: Color = cols[int(r.next() * 3.0)]
	for k in n:
		var node := Node3D.new()
		w.add_child(node)
		var col := base.lerp(Color(0.9, 0.95, 1.0), r.next() * 0.2)
		# a ball of cold fire: a licking tongue over a soft glow, a white heart
		var fm := ShaderMaterial.new()
		fm.shader = FLAME
		fm.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
		fm.set_shader_parameter("col2", Vector3(col.r, col.g, col.b))
		fm.set_shader_parameter("mode", 0)
		fm.set_shader_parameter("power", 0.75)
		fm.set_shader_parameter("seed", r.next() * 20.0)
		fm.set_shader_parameter("speed", 1.6)
		var tongue := _quad(node, w.rad * 0.34, fm, Vector3(0, w.rad * 0.08, 0))
		(tongue.mesh as QuadMesh).size = Vector2(w.rad * 0.2, w.rad * 0.36)
		_quad(node, w.rad * 0.55, _glow_mat(col, 0.55, r.next() * 20.0))
		_quad(node, w.rad * 0.06, _glow_mat(Color(0.7, 0.85, 1.0), 1.2, r.next() * 20.0))
		var trail := []
		for j in 7:
			var t := _quad(w, w.rad * (0.13 - j * 0.014), _glow_mat(col, 0.7 - j * 0.09, r.next() * 20.0))
			trail.append(t)
		w.items.append({node = node, trail = trail, hist = [], ph = r.next() * TAU, sp = (0.45 + r.next() * 0.35) * (1.0 if r.next() < 0.7 else -1.0),
			tilt = Basis(Vector3(r.next() - 0.5, 0, r.next() - 0.5).normalized(), 0.3 + r.next() * 0.7), rr = 0.75 + r.next() * 0.4, bob = r.next() * TAU})
	var l := OmniLight3D.new()
	l.light_color = base
	l.light_energy = 1.4
	l.omni_range = w.rad * 3.0
	w.light = l
	w.add_child(l)
	root.add_child(w)
	# the fox's head of light, in the fires' colour: shown by the fires (its own stream of numbers: theirs stay)
	if not bones.is_empty() and GHOST_IN.get(String(sk.get("beast", "")), "") == "foxfire":
		w.ghost = _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, base.lerp(Color(0.6, 0.85, 1.0), 0.35))
		# and a tail of flame for every fire (2.12: «fires with beads on them» — tails of flame wanted): a ribbon
		# rebuilt each frame while the fox is here, facing whoever looks (fox_tail.gdshader)
		var tr := Rng32.new(int(sk.skin_seed) + 983)
		for it: Dictionary in w.items:
			var tm := MeshInstance3D.new()
			tm.mesh = ImmediateMesh.new()
			tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tm.visible = false
			var tmat := ShaderMaterial.new()
			tmat.shader = FOX_TAIL
			tmat.set_shader_parameter("col", Vector3(base.r, base.g, base.b).lerp(Vector3(0.5, 0.75, 1.0), 0.25))
			tmat.set_shader_parameter("seed", tr.next() * 40.0)
			tmat.render_priority = 4
			tm.material_override = tmat
			w.add_child(tm)
			it.tail = tm
		w.fan_c = Vector3(bb.get_center().x, bb.get_center().y + bb.size.y * 0.05, bb.position.z + bb.size.z * 0.12)
	(sk.marks as Array).append(["fx", w.c + Vector3(0, w.rad * 0.6, w.rad * 0.4), Vector3.BACK])

class Wisps extends Node3D:
	var c := Vector3.ZERO
	var rad := 0.5
	var r: Rng32
	var items := []
	var eyes := []
	var light: OmniLight3D
	var t := 0.0
	var dive := -1
	var dive_t := 0.0
	var next_dive := 4.0
	var ghost: Ghost            # the fox's head of light (the fox only)
	var fan_c := Vector3.ZERO   # where the fires stand in a fan behind it
	var gather := 0.0           # 0 on their rings .. 1 in the fan
	var g_t := 8.5              # the round's clock: the first gathering soon after the card opens
	const ROUND := 19.0         # rings (to 10 s), drawing in, the head held (to 18 — 2.12: twice as long, they
	                            # were gone too soon), scattering
	## a tail's line from its root to its tip: an S — it leaves the head bent one way and curls back the other
	func _tail_at(a: Vector3, b: Vector3, bend: Vector3, u: float) -> Vector3:
		var c1 := a.lerp(b, 0.33) + bend
		var c2 := a.lerp(b, 0.72) - bend * 0.9
		var v := 1.0 - u
		return a * v * v * v + c1 * 3.0 * v * v * u + c2 * 3.0 * v * u * u + b * u * u * u
	## (CardFox, a tap: it comes now)
	func call_fox() -> void:
		if gather < 0.05: g_t = 10.0
	## (CardFox, a tap while it is here: startled, it goes at once)
	func shoo() -> void:
		if g_t >= 10.0 and g_t < 18.0: g_t = 18.0
	func _process(dt: float) -> void:
		t += dt
		next_dive -= dt
		if ghost:
			g_t = fmod(g_t + dt, ROUND)
			var want := 1.0 if g_t >= 10.0 and g_t < 18.0 else 0.0
			gather = move_toward(gather, want, dt / (1.3 if want > gather else 0.8))
			ghost.level = 1.0 if gather > 0.55 and want > 0.0 else 0.0
		var gk := smoothstep(0.0, 1.0, gather)
		if dive < 0 and next_dive <= 0.0 and eyes.size() and gather <= 0.0:
			dive = int(r.next() * items.size())
			dive_t = 0.0
		var avg := Vector3.ZERO
		for k in items.size():
			var it: Dictionary = items[k]
			var a := float(it.ph) + t * float(it.sp)
			var p := c + (it.tilt as Basis) * Vector3(cos(a), sin(t * 0.7 + float(it.bob)) * 0.25, sin(a)) * rad * float(it.rr)
			if k == dive:
				# into the eye and out again: 2.4 s
				dive_t += dt
				var e: Vector3 = eyes[k % eyes.size()]
				var f := sin(clampf(dive_t / 2.4, 0.0, 1.0) * PI)
				p = p.lerp(e, smoothstep(0.0, 1.0, f) * 0.95)
				if dive_t >= 2.4:
					dive = -1
					next_dive = 5.0 + r.next() * 6.0
			var tail_from := Vector3.ZERO
			var tail_bend := Vector3.ZERO
			if gk > 0.0:
				# its tails: they grow out of the back of the head, up and back, spread in a fan and set a little
				# before and behind one another — the fox's own, turning with its skull (2.12: laid out to face
				# whoever looked, they stood still while the skull turned under them: a sticker)
				var fa := lerpf(-1.05, 1.05, float(k) / maxf(1.0, items.size() - 1.0)) + sin(t * 1.3 + k * 1.7) * 0.06
				var up_back := Vector3(0.0, 0.8, -0.6)
				var across := Vector3.RIGHT
				var depth := up_back.cross(across).normalized()
				var out := (across * sin(fa) + up_back * cos(fa) + depth * (0.3 if k % 2 == 0 else -0.3)).normalized()
				var root_at := c + Vector3(0.0, rad * 0.02, -rad * 0.42)
				var fr := rad * (1.45 + 0.08 * sin(t * 1.9 + k * 2.3))
				p = p.lerp(root_at + out * fr, gk)
				tail_from = root_at + out * rad * 0.12
				# (a tail curls: an S, the bend swaying)
				tail_bend = (across * cos(fa) - up_back * sin(fa)).normalized() * rad * (0.62 + 0.14 * sin(t * 1.6 + k * 2.0)) * (1.0 if float(k) >= (items.size() - 1) * 0.5 else -1.0)
			var n: Node3D = it.node
			n.position = p
			var hist: Array = it.hist
			hist.push_front(p)
			if hist.size() > 24: hist.pop_back()
			var trail: Array = it.trail
			for j in trail.size():
				var tp: Vector3 = hist[mini(hist.size() - 1, (j + 1) * 2)]
				if gk > 0.0:
					# the fire's sparks draw out into the tail itself, from the head's back to its tip
					var u := 1.0 - float(j + 1) / float(trail.size() + 1)
					tp = tp.lerp(_tail_at(tail_from, p, tail_bend, u), gk)
				(trail[j] as Node3D).position = tp
				# (sparks inside the tail's flame: smaller there)
				(trail[j] as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.3, gk)
			# the tail itself: a ribbon of flame along the same curve, a fox's brush — thin where it leaves the
			# head, full past its middle, drawn to a point at the fire
			if it.has("tail"):
				var tm: MeshInstance3D = it.tail
				tm.visible = gk > 0.01
				if tm.visible:
					(tm.material_override as ShaderMaterial).set_shader_parameter("k", gk)
					var im := tm.mesh as ImmediateMesh
					im.clear_surfaces()
					var cam2 := get_viewport().get_camera_3d()
					var eye := to_local(cam2.global_position) if cam2 else Vector3(0, 0, 9)
					const SEG := 22
					# (2.12, «a tail's shape jumps once as it forms») the ribbon's side is the tail's direction crossed
					# with the line to the eye: where a tail swings through pointing at the eye that flips over, and the
					# flame's two edges change places at a stroke. The side keeps its hand now: along the tail from the
					# one before, and at the root from the frame before
					var prev_side: Vector3 = it.get("side0", Vector3.ZERO)
					im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
					for q in SEG + 1:
						var u2 := float(q) / SEG
						var at := _tail_at(tail_from, p, tail_bend, u2)
						var tan := (_tail_at(tail_from, p, tail_bend, u2 + 0.02) - _tail_at(tail_from, p, tail_bend, u2 - 0.02)).normalized()
						var side := tan.cross(eye - at).normalized()
						if prev_side != Vector3.ZERO and side.dot(prev_side) < 0.0: side = -side
						prev_side = side
						if q == 0: it.side0 = side
						# a fox's brush: narrow where it leaves the head, full past its middle (the shader draws it to a
						# point at the tip and cuts the tongues out of its edge)
						var wd := rad * (0.06 + 0.2 * pow(sin(PI * pow(clampf(u2, 0.0, 1.0), 0.8) * 0.78), 1.2))
						im.surface_set_uv(Vector2(0.0, u2))
						im.surface_add_vertex(at - side * wd)
						im.surface_set_uv(Vector2(1.0, u2))
						im.surface_add_vertex(at + side * wd)
					im.surface_end()
			avg += p
		if light and items.size():
			light.position = avg / items.size()
			light.light_energy = 1.4 + 0.9 * gk

## the wolf's moon: a small moon hangs over the head in its own halo, going round its phases (half a minute a month);
## its cold light on the bone; at the full the eyes flash
static func _wolfmoon(root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, surf: SpecSurf, bones: Array = []) -> void:
	root.set_meta("dark", true)
	var bb := _box(cr)
	var s := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	var mo := MoonNode.new()
	var at := Vector3(bb.get_center().x, bb.end.y + s * 0.34, bb.get_center().z - s * 0.2)
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = s * 0.13
	sm.height = s * 0.26
	ball.mesh = sm
	var mm := ShaderMaterial.new()
	mm.shader = MOON
	mm.set_shader_parameter("seed", r.next() * 50.0)
	ball.material_override = mm
	ball.position = at
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mo.add_child(ball)
	mo.moon = mm
	mo.halo = _glow_mat(Color(0.55, 0.7, 1.0), 0.8, 1.0)
	_quad(mo, s * 0.9, mo.halo, at - Vector3(0, 0, 0.02))
	var l := OmniLight3D.new()
	l.light_color = Color(0.65, 0.78, 1.0)
	l.omni_range = s * 4.0
	l.position = at
	mo.add_child(l)
	mo.light = l
	for sx: float in [-1.0, 1.0]:
		var e := SpecSkullFx.eye(surf, sx, sk)
		if e.is_empty(): continue
		var em := _glow_mat(Color(0.75, 0.9, 1.0), 0.0, r.next() * 9.0)
		_quad(root, float(e.r) * 2.6, em, (e.deep as Vector3).lerp(e.front, 0.6))
		mo.eyes.append(em)
	mo.t = r.next() * 30.0
	mo.at = at
	mo.sway = s * 0.15
	mo.ball = ball
	root.add_child(mo)
	# (26.11) the beast's ghost is this legend's face: the living head forms over the skull under the full moon, and
	# when it howls (CardMoon). Its own stream of numbers: the moon's rolls stay as they were
	if not bones.is_empty(): mo.ghost = _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(0.5, 0.7, 1.0))
	# dust in its light, rising slowly
	SpecSkullFx._fireflies(root, r, bb.get_center() + Vector3(0, s * 0.1, 0), s * 0.7, 18, 0.03, false, Color(0.5, 0.65, 1.0), s * 0.5)
	(sk.marks as Array).append(["fx", at, Vector3.BACK])

class MoonNode extends Node3D:
	var moon: ShaderMaterial
	var halo: ShaderMaterial
	var light: OmniLight3D
	var eyes := []
	var t := 0.0
	var at := Vector3.ZERO
	var sway := 0.3
	var ball: MeshInstance3D
	const MONTH := 30.0
	var ghost: Ghost       # the beast's head of light: at the full, and in a howl
	var _howl := 0.0       # a howl going on (CardMoon: a tap on the stone): seconds left of _howl_t
	var _howl_t := 1.0
	func phase() -> float:
		return fmod(t / MONTH, 1.0)
	func full() -> float:
		return 0.5 - 0.5 * cos(phase() * TAU)
	func howl(secs: float) -> void:
		_howl = secs
		_howl_t = secs
	func _process(dt: float) -> void:
		t += dt
		_howl = maxf(0.0, _howl - dt)
		# (the howl swells fast and trails off: the eyes burn with it, the halo swells)
		var hk := 0.0
		if _howl > 0.0:
			var x := 1.0 - _howl / _howl_t
			hk = smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.55, 1.0, x))
		var ph := fmod(t / MONTH, 1.0)              # 0 new, 0.5 full
		# it crosses the sky over the head as the month goes: rising at one side, highest at the full, setting
		var arc := (ph - 0.5) * 2.0
		var p := at + Vector3(arc * sway * 2.0, -arc * arc * sway * 0.9, 0.0)
		for ch in get_children():
			if ch is MeshInstance3D or ch is OmniLight3D: (ch as Node3D).position = p - (Vector3(0, 0, 0.02) if ch != ball and ch is MeshInstance3D else Vector3.ZERO)
		var full := 0.5 - 0.5 * cos(ph * TAU)
		moon.set_shader_parameter("phase", ph)
		halo.set_shader_parameter("power", 0.15 + full * 0.9 + hk * 0.7)
		light.light_energy = 0.25 + full * 1.6 + hk * 0.8
		var flash := pow(maxf(0.0, 1.0 - absf(ph - 0.5) / 0.06), 2.0)
		for em: ShaderMaterial in eyes: em.set_shader_parameter("power", maxf(flash * 2.5, hk * 2.2))
		if ghost: ghost.level = maxf(smoothstep(0.86, 0.98, full), smoothstep(0.0, 0.5, hk))

## the beast's breath: it breathes — slow puffs of steam from its nose every four seconds, and in the dark of its
## throat an ember that glows up as it draws breath and dims as it lets it out
static func _breath(root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, bones: Array = [], surf: SpecSurf = null) -> void:
	root.set_meta("dim", true)
	var bb := _box(cr)
	var s := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	var tip := _snout(cr)
	var nose := tip + Vector3(0, s * 0.03, -s * 0.06)
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var cl := PackedColorArray()
	var idx := PackedInt32Array()
	for k in 44:
		var c := Color(r.next(), r.next(), r.next(), float(k % 2))
		var i0 := v.size()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(nose + Vector3((float(k % 2) - 0.5) * s * 0.06, 0, 0))
			uv2.append(corner)
			cl.append(c)
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.custom_aabb = AABB(nose - Vector3.ONE * s, Vector3.ONE * s * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = STEAM
	m.set_shader_parameter("dir", Vector3(0, 0.25, 1).normalized())
	m.set_shader_parameter("reach", s * 0.34)
	m.set_shader_parameter("size", s * 0.035)
	m.render_priority = 3
	mi.material_override = m
	root.add_child(mi)
	# the ember in the throat: behind the snout, low
	var throat := Vector3(bb.get_center().x, bb.position.y + bb.size.y * 0.3, lerpf(bb.get_center().z, tip.z, 0.35))
	var em := _glow_mat(Color(1.0, 0.45, 0.12), 1.0, 3.0)
	var throat_q := _quad(root, s * 0.45, em, throat)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.omni_range = s * 0.9
	l.position = throat
	root.add_child(l)
	var bn := Breather.new()
	bn.ember = em
	bn.light = l
	root.add_child(bn)
	(sk.marks as Array).append(["fx", nose + Vector3(0, 0, s * 0.1), Vector3.BACK])
	# (2.12) the horse: the steed of the tales — «flame from its nostrils, smoke from its ears» — and it comes when
	# called (CardSteed): its head gathers out of its own steam, rears, neighs, blows fire, and is steam again
	if not bones.is_empty() and GHOST_IN.get(String(sk.get("beast", "")), "") == "breath":
		# (a second go: the first was pale steam and a polite head — «weak; I thought there would be more smoke,
		# something demonic»: black smoke now, from its nostrils and its sockets, coals in the sockets, a head of fire)
		var gh := _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(1.0, 0.3, 0.06), 1.12, 0.0)
		if gh:
			# (the ember in its throat is a big glow inside the skull: on the horse it shone out through the cheek under
			# the socket, and read as an eye in the wrong place — smaller here; its eyes are the coals below)
			throat_q.scale = Vector3.ONE * 0.4
			gh.mat.set_shader_parameter("smoke", 1.0)
			gh.light.light_color = Color(1.0, 0.4, 0.12)
			# its breath is black smoke, thick, and reaches further
			# (black on the dark studio it was not seen: a dark grey, with the fire's light in it)
			m.set_shader_parameter("tint", Vector3(0.2, 0.15, 0.13))
			m.set_shader_parameter("dens", 0.85)
			m.set_shader_parameter("reach", s * 0.7)
			m.set_shader_parameter("size", s * 0.085)
			# (in breaths, as the other beasts': pouring without a pause it was a chimney, not a breath; the sockets
			# smoulder on between)
			# coals in its sockets, and smoke going up out of them without a pause
			var coals := []
			for sx: float in [-1.0, 1.0]:
				var e := SpecSkullFx.eye(surf, sx, sk)
				if e.is_empty(): continue
				# (near the socket's mouth: deep in it the bone hid the coal from the side)
				var at: Vector3 = (e.deep as Vector3).lerp(e.front, 0.8)
				var cm := _glow_mat(Color(1.0, 0.28, 0.04), 1.6, r.next() * 9.0)
				# (a horse's eyes look out sideways: the glow faces out of the socket, not down the nose — seen from
				# the side it stood edge-on, and was not seen at all)
				_quad(root, float(e.r) * 3.6, cm, at)
				coals.append(cm)
				var sv := PackedVector3Array()
				var su := PackedVector2Array()
				var sc := PackedColorArray()
				var si := PackedInt32Array()
				for k in 18:
					var c := Color(r.next(), r.next(), r.next(), 1.0)
					var i0 := sv.size()
					for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
						sv.append(at)
						su.append(corner)
						sc.append(c)
					si.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
				var sa := []
				sa.resize(Mesh.ARRAY_MAX)
				sa[Mesh.ARRAY_VERTEX] = sv
				sa[Mesh.ARRAY_TEX_UV2] = su
				sa[Mesh.ARRAY_COLOR] = sc
				sa[Mesh.ARRAY_INDEX] = si
				var sm := ArrayMesh.new()
				sm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sa)
				sm.custom_aabb = AABB(at - Vector3.ONE * s, Vector3.ONE * s * 2.0)
				var smi := MeshInstance3D.new()
				smi.mesh = sm
				smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var smat := ShaderMaterial.new()
				smat.shader = STEAM
				smat.set_shader_parameter("dir", Vector3(sx * 0.25, 1.0, -0.25).normalized())
				smat.set_shader_parameter("reach", s * 0.5)
				smat.set_shader_parameter("size", s * 0.05)
				smat.set_shader_parameter("tint", Vector3(0.2, 0.15, 0.13))
				smat.set_shader_parameter("dens", 0.7)
				smat.set_shader_parameter("always", 1.0)
				smat.render_priority = 3
				smi.material_override = smat
				root.add_child(smi)
			var fm := ShaderMaterial.new()
			fm.shader = FIRE
			# (down and out: the skull's nose is at the window's edge — blown straight ahead the flame left the picture;
			# it goes down across the window to its foot, and the card's gust takes it on over the panel)
			fm.set_shader_parameter("dir", Vector3(0, -0.6, 1).normalized())
			fm.set_shader_parameter("reach", s * 1.25)
			fm.set_shader_parameter("size", s * 0.1)
			fm.render_priority = 6
			var fi := MeshInstance3D.new()
			fi.mesh = mesh
			fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fi.material_override = fm
			root.add_child(fi)
			var st := Steed.new()
			st.ghost = gh
			st.fire = fm
			st.breather = bn
			st.nose = nose
			st.coals = coals
			root.add_child(st)
			bn.steed = st

# ---------------------------------------------------------------- the lion and the bear (12.12)

## the lion's roar: its head of golden light over the bone, its mane stirring; a roar at a tap (CardRoar: the wave
## through the card), a swipe of its paw at a second; left alone it lies down, its light smouldering
static func _roar(root: Node3D, sk: Dictionary, cr: Geo, bones: Array, surf: SpecSurf) -> void:
	(sk.marks as Array).append(["fx", _snout(cr), Vector3.BACK])
	if bones.is_empty(): return
	var gh := _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(1.0, 0.68, 0.22), 1.12, 0.35)
	if not gh: return
	gh.light.light_color = Color(1.0, 0.72, 0.3)
	# (12.12: its mane is round the card's window now; its head a darkness caught gold at the edges, as the bear's)
	gh.mat.shader = DARK_GHOST
	var ro := Roarer.new()
	ro.ghost = gh
	root.add_child(ro)

## the cave bear's den: its head comes out of the dark at a tap or by itself, growls, and its paw rakes the card
## (CardDen: the panel a cave wall by torchlight, its paintings, the claw marks, the hand stencils)
static func _den(root: Node3D, sk: Dictionary, cr: Geo, bones: Array, surf: SpecSurf) -> void:
	(sk.marks as Array).append(["fx", _snout(cr), Vector3.BACK])
	if bones.is_empty(): return
	var gh := _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(1.0, 0.52, 0.2), 1.12, 0.25)
	if not gh: return
	gh.light.light_color = Color(1.0, 0.55, 0.25)
	# (12.12, «a cardboard mask»: its head is darkness now, caught by the torches at its edges — beast_ghost_dark)
	gh.mat.shader = DARK_GHOST
	var dn := Denner.new()
	dn.ghost = gh
	# (12.12) its breath in the cold cave: puffs of white steam from its nostrils, on its own clock (Denner)
	dn.steam = _den_steam(gh)
	root.add_child(dn)

## (14.12) the alligator's lurker: its head of light (a
## Google Poly caiman's, `ghosts/alligator.json`) lies over it in the water, only its eyes and the top of its head
## above it. Now and then it sinks and comes up again; its card (CardLurker) makes the panel the same water, and on a
## tap its head lunges out of the window over it (the open crocodile's head, `ghosts/alligator_open.json`)
static func _lurker(root: Node3D, sk: Dictionary, cr: Geo, bones: Array, surf: SpecSurf) -> void:
	(sk.marks as Array).append(["fx", _snout(cr), Vector3.BACK])
	if bones.is_empty(): return
	# (brighter all over, a little bigger round the skull: it was hard to see)
	var gh := _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 983), bones, surf, true, LURK_COL, 1.12, 0.45)
	if not gh: return
	gh.light.light_color = LURK_COL
	var lk := Lurker.new()
	lk.ghost = gh
	root.add_child(lk)
	root.set_meta("lurker_node", lk)

## its light: a marsh-green
const LURK_COL := Color(0.55, 0.9, 0.35)

## a ghost's head as it is in its file (ghost_prep.py: +Z its nose, y up), for a layer of its own (the lurker's card):
## a mesh whose UV.x runs neck to nose. `jaw`: the lower jaw of an open mouth marked in UV.y (below the gap between
## the jaws, in the front 60% of it) and its hinge — {mesh, aabb, hinge}
static func ghost_mesh(name: String, jaw := false) -> Dictionary:
	var path := GHOST_DIR + name + ".json"
	if not ResourceLoader.exists(path): return {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var fv: Array = d.v
	var ff: Array = d.f
	var fu: Array = d.get("u", [])
	var g := Geo.new()
	g.v.resize(fv.size() / 3)
	for i in g.v.size(): g.v[i] = Vector3(float(fv[i * 3]), float(fv[i * 3 + 1]), float(fv[i * 3 + 2]))
	for x in ff: g.idx.append(int(x))
	var bb := g.aabb()
	var uv := PackedVector2Array()
	uv.resize(g.v.size())
	var hinge := Vector3.ZERO
	var gap_y := 0.0
	if jaw:
		# the gap between the jaws: the emptiest band of height among the front half's points
		var bins := PackedInt32Array()
		bins.resize(24)
		for p in g.v:
			if p.z > bb.position.z + bb.size.z * 0.55:
				var bi := clampi(int((p.y - bb.position.y) / bb.size.y * 24.0), 0, 23)
				bins[bi] += 1
		var best := 12
		for bi in range(5, 19):
			if bins[bi] < bins[best]: best = bi
		gap_y = bb.position.y + (float(best) + 0.5) / 24.0 * bb.size.y
		hinge = Vector3(0.0, gap_y, bb.position.z + bb.size.z * 0.4)
	for i in g.v.size():
		var p := g.v[i]
		var low := 0.0
		if jaw and p.z > hinge.z - bb.size.z * 0.05 and p.y < gap_y: low = 1.0
		uv[i] = Vector2(float(fu[i]) if i < fu.size() else 1.0, low)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	arr[Mesh.ARRAY_NORMAL] = g.normals()
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = g.idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return {mesh = mesh, aabb = bb, hinge = hinge}

## the lurker's clock in the stone: its head of light over the skull, breathing; while its head is out on the card
## (in the swamp there, or lunging) the one in the window fades (`away`)
class Lurker extends Node:
	var ghost: Ghost
	var t := 0.0
	var away := 0.0
	## (14.12, the user: it showed only once the word had gone under, and small — «not logical, not on the tap») on its
	## card it is shown by the tap: `show` 1 as it lunges, its jaws opening wide and snapping shut with the one in the
	## water (`bite` 0..1 open), fading after; off its card (a thumbnail) it stays lit as before
	var card := false
	var show := 0.0
	var bite := 0.0
	var jaw0 := -1.0
	func _process(dt: float) -> void:
		t += dt
		if not is_instance_valid(ghost): return
		ghost.level = show if card else 0.85 * (1.0 - away)
		if jaw0 < 0.0: jaw0 = float(ghost.mat.get_shader_parameter("jaw_a")) if ghost.mat.get_shader_parameter("jaw_a") != null else 0.0
		ghost.mat.set_shader_parameter("jaw_a", jaw0 * (1.0 - bite) + (jaw0 + 0.45) * bite)

static func _den_steam(gh: Ghost) -> ShaderMaterial:
	var s := gh.length
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var cl := PackedColorArray()
	var idx := PackedInt32Array()
	var side := gh.axis.cross(Vector3.UP).normalized()
	var r := Rng32.new(4471)
	for k in 40:
		var c := Color(r.next(), r.next(), r.next(), 1.0)
		var i0 := v.size()
		var at := gh.nose + side * (float(k % 2) - 0.5) * s * 0.09 - Vector3.UP * s * 0.03
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(at)
			uv2.append(corner)
			cl.append(c)
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.custom_aabb = AABB(gh.nose - Vector3.ONE * s, Vector3.ONE * s * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = STEAM
	m.set_shader_parameter("dir", (gh.axis - Vector3.UP * 0.25).normalized())
	m.set_shader_parameter("reach", s * 0.55)
	m.set_shader_parameter("size", s * 0.032)
	m.set_shader_parameter("tint", Vector3(0.84, 0.86, 0.9))
	m.set_shader_parameter("dens", 0.14)
	m.set_shader_parameter("period", 1.8)
	m.set_shader_parameter("clock", 0.0)
	m.set_shader_parameter("gain", 0.0)
	m.render_priority = 6
	mi.material_override = m
	# (it rides with the head: rearing, roaring, lunging)
	gh.mi.add_child(mi)
	return m

## the lion: `roar()` (false if it is roaring already), `swipe()`; `rest` 0 awake .. 1 lying down (the card says)
class Roarer extends Node3D:
	signal roared
	signal swiped
	const T_UP := 0.35         # its head rises, gathers
	const T_ROAR := 0.6        # the roar itself
	const T_END := 2.6
	var ghost: Ghost
	var at := -1.0
	var sw := -1.0
	var rest := 0.0
	# (12.12) its mood, from its card's pelt: petted (0..1, and the side the hand is on, -1..1) — its head leans to the
	# hand, its eyes close; vexed (0..1) — its head drops, its eyes burn, it trembles
	var pet := 0.0
	var pet_side := 0.0
	var vex := 0.0
	var _t := 0.0
	func roar() -> bool:
		if at >= 0.0 and at < T_ROAR + 0.5: return false
		at = 0.0
		return true
	func roaring() -> bool:
		return at >= T_ROAR and at < T_END - 0.6
	func swipe() -> void:
		sw = 0.0
		swiped.emit()
	func _process(dt: float) -> void:
		_t += dt
		# at rest the mane glows on, stirring; lying down it smoulders
		# (12.12, «the ghost seen at any moment looks bad»: dark now, it shows only while it roars or strikes)
		var lv := 0.0
		var f := 0.0
		if at >= 0.0:
			var was := at
			at += dt
			lv = maxf(lv, smoothstep(0.0, T_UP, at) * (1.0 - smoothstep(T_END - 0.8, T_END, at)))
			f = smoothstep(T_UP - 0.15, T_ROAR, at) * (1.0 - smoothstep(T_ROAR + 0.9, T_END, at))
			if was < T_ROAR and at >= T_ROAR: roared.emit()
			if at >= T_END: at = -1.0
		var s := 0.0
		if sw >= 0.0:
			sw += dt
			lv = maxf(lv, 1.0 - smoothstep(0.3, 1.2, sw))
			s = sin(clampf(sw / 0.45, 0.0, 1.0) * PI)
			if sw >= 1.2: sw = -1.0
		ghost.level = lv
		# its eyes: half shut while petted, burning when vexed
		ghost.eye_k = -1.0
		if pet > 0.05 or vex > 0.05: ghost.eye_k = lerpf(lerpf(1.0, 0.15, pet), 2.6, vex)
		if ghost.mi:
			var side := ghost.axis.cross(Vector3.UP).normalized()
			# thrown forward with the roar, shaking with it; a sweep aside with the paw
			var shake := f * 0.018 * sin(_t * 55.0)
			var pos := ghost.axis * ghost.length * (0.14 * f) + side * ghost.length * (shake + 0.16 * s) + Vector3.UP * ghost.length * 0.05 * f
			# petted: its head tipped to the hand and rubbing slowly against it; vexed: dropped low, drawn back, trembling
			var roll := pet * pet_side * 0.32 + pet * sin(_t * 1.8) * 0.06
			var pitch := -0.12 * pet + 0.22 * vex + vex * sin(_t * 31.0) * 0.015
			var b := Basis(ghost.axis, roll) * Basis(side, pitch)
			var c := ghost.nose - ghost.axis * ghost.length * 0.5
			pos += side * ghost.length * 0.06 * pet * pet_side - ghost.axis * ghost.length * 0.06 * vex
			ghost.mi.transform = Transform3D(b, c - b * c + pos)

## the bear: `come()`; where it is in its coming is `at` (< 0 away)
class Denner extends Node3D:
	signal growled
	signal clawed
	signal rumbled
	const T_GROWL := 1.0
	const T_CLAW := 1.9
	const T_GO := 3.2
	const T_END := 4.4
	# (12.12, «the same 4.4 s every time»: four ways it comes) 0 the strike — out, roars, rakes the wall; 1 it only
	# looks — out, a low rumble, its head turning, sniffing, back into the dark; 2 both paws — roars, rakes twice;
	# 3 the ambush — creeps out slow and silent, then all at once roars and strikes
	const KINDS := [
		{rise = 1.0, growl = 1.0, rumble = -1.0, claws = [1.9], go = 3.2, end = 4.4},
		{rise = 1.4, growl = -1.0, rumble = 1.2, claws = [], go = 3.6, end = 4.9},
		{rise = 1.0, growl = 1.0, rumble = -1.0, claws = [1.9, 2.55], go = 3.7, end = 4.9},
		{rise = 2.1, growl = 2.2, rumble = -1.0, claws = [2.55], go = 3.8, end = 5.0},
	]
	const ODDS := [0.35, 0.25, 0.2, 0.2]
	var ghost: Ghost
	var at := -1.0
	var lurk := 0.0           # watching from the dark (a finger on the wall): its eyes lit, its head a shadow
	var steam: ShaderMaterial
	var kind := 0
	var plan: Dictionary = KINDS[0]
	var claw_i := 0           # which of its strikes this is (the card puts the second beside the first)
	var force := -1           # the next coming's kind (a test key)
	# for the card's shadow on the wall: how far it has risen, rears, swipes, goes (0..1)
	var k_rise := 0.0
	var k_rear := 0.0
	var k_swipe := 0.0
	var k_go := 0.0
	var _rng := RandomNumberGenerator.new()
	func _ready() -> void:
		_rng.randomize()
	func come() -> bool:
		if at >= 0.0: return false
		at = 0.0
		kind = force
		if kind < 0:
			var x := _rng.randf()
			kind = 0
			for i in ODDS.size():
				x -= float(ODDS[i])
				if x < 0.0:
					kind = i
					break
		plan = KINDS[kind]
		claw_i = 0
		return true
	## goaded: it strikes now (if it is out and has not yet) — and one that came only to look strikes too
	func pounce() -> void:
		if at < 0.0: return
		var claws: Array = plan.claws
		if claws.is_empty() or at < float(claws[0]) - 0.25:
			var p := plan.duplicate(true)
			if claws.is_empty():
				p.growl = maxf(at + 0.05, 0.0) if float(p.growl) < 0.0 else p.growl
				p.go = maxf(float(p.go), at + 1.6)
				p.end = float(p.go) + 1.2
			p.claws = [maxf(at + 0.3, float(p.growl) + 0.35)] if float(p.growl) >= at else [at + 0.25]
			plan = p
	func _process(dt: float) -> void:
		if at < 0.0:
			ghost.level = 0.3 * lurk
			ghost.eye_k = 1.2 * lurk
			k_rise = 0.0
			k_rear = 0.0
			k_swipe = 0.0
			k_go = 0.0
			return
		var was := at
		at += dt
		# (its eyes the brightest of it: two embers in the dark)
		ghost.eye_k = 1.8 * smoothstep(0.0, 0.6, at) * (1.0 - smoothstep(float(plan.go), float(plan.end), at))
		var tg := float(plan.growl)
		var tr := float(plan.rumble)
		var t_go := float(plan.go)
		var t_end := float(plan.end)
		var rise_t := float(plan.rise)
		ghost.level = smoothstep(0.0, 0.9 * rise_t, at) * (1.0 - smoothstep(t_go, t_end, at))
		if tg >= 0.0 and was < tg and at >= tg: growled.emit()
		if tr >= 0.0 and was < tr and at >= tr: rumbled.emit()
		var lunge := 0.0
		var swipe := 0.0
		var ci := 0
		for c: float in plan.claws:
			if was < c and at >= c:
				claw_i = ci
				clawed.emit()
			lunge = maxf(lunge, smoothstep(c - 0.35, c, at) * (1.0 - smoothstep(c + 0.1, c + 0.8, at)))
			swipe = maxf(swipe, smoothstep(c - 0.15, c + 0.05, at) * (1.0 - smoothstep(c + 0.45, c + 0.9, at)))
			ci += 1
		var rear := 0.0
		var thrust := 0.0
		var shake := 0.0
		if tg >= 0.0:
			rear = smoothstep(tg - 0.45, tg - 0.05, at) * (1.0 - smoothstep(tg - 0.05, tg + 0.12, at))
			thrust = smoothstep(tg - 0.05, tg + 0.12, at) * (1.0 - smoothstep(tg + 0.5, tg + 0.6 + 0.3, at))
			shake = thrust * exp(-maxf(0.0, at - tg) * 2.2) * sin(at * 46.0) * 0.06
		# the one that only looks: its head turns this way and that, and its nose twitches, scenting
		var look := 0.0
		var sniff := 0.0
		if tr >= 0.0:
			var lk := smoothstep(tr - 0.4, tr + 0.2, at) * (1.0 - smoothstep(t_go - 0.6, t_go, at))
			look = lk * 0.42 * sin((at - tr) * 2.1)
			sniff = lk * pow(maxf(0.0, sin(at * 17.0)), 6.0) * 0.035
		var out := smoothstep(0.0, 1.2 * rise_t, at) * (1.0 - smoothstep(t_go, t_end, at))
		k_rise = smoothstep(0.0, rise_t, at)
		k_rear = smoothstep(tg, tg + 0.5, at) * (1.0 - swipe) if tg >= 0.0 else 0.0
		k_swipe = swipe
		k_go = smoothstep(t_go, t_end, at)
		if ghost.mi:
			# (12.12, «does the head move as a roar wants?» — it did not: now it draws breath, its head thrown back and
			# up; on the growl it thrusts forward and down, shaking, the shaking dying with the sound; it lunges with each
			# strike, the second the other way)
			var pitch := -0.32 * rear + 0.2 * thrust + 0.25 * lunge + shake - sniff
			var yaw := shake * 0.7 + look + (0.18 * lunge if claw_i == 1 else 0.0)
			var ax := ghost.axis.cross(Vector3.UP).normalized()
			var b := Basis(ax, pitch) * Basis(Vector3.UP, yaw)
			# (turned about the head's own middle, not the skull's)
			var c := ghost.nose - ghost.axis * ghost.length * 0.5
			var off := ghost.axis * ghost.length * (0.08 * out + 0.12 * lunge + 0.1 * thrust - 0.06 * rear) \
				- Vector3.UP * ghost.length * (0.1 * lunge - 0.05 * rear)
			ghost.mi.transform = Transform3D(b, c - b * c + off)
		# its breath: quick and heavy while it is out; a blast on the growl (a breath out lands on it), softer if it
		# only looks
		if steam:
			var beat := tg if tg >= 0.0 else tr
			steam.set_shader_parameter("clock", at - beat + 0.25 + 18.0)
			var blast := 0.0
			if tg >= 0.0: blast = smoothstep(tg - 0.1, tg + 0.05, at) * (1.0 - smoothstep(tg + 0.6, tg + 1.2, at))
			var g := ghost.level * ((0.7 if tg >= 0.0 else 0.55) + 1.6 * blast)
			steam.set_shader_parameter("gain", g)
		if at >= t_end:
			at = -1.0
			if steam: steam.set_shader_parameter("gain", 0.0)
			if ghost.mi: ghost.mi.transform = Transform3D()

## the steed (the horse's breath): it comes when it is called — `come()`; where it is in its coming is `at` (seconds,
## < 0 away) and `gallop` (how near its hooves are, 0..1); it says when it neighs and when it blows
class Steed extends Node3D:
	signal neighed
	signal blew
	const T_HEAD := 1.3        # the head gathers out of the steam
	const T_REAR := 1.9        # it throws its head up
	const T_BLOW := 3.3        # it blows fire
	const T_GO := 5.6          # it is steam again
	const T_END := 7.4
	var ghost: Ghost
	var fire: ShaderMaterial
	var breather: Breather
	var nose := Vector3.ZERO
	var coals := []
	var at := -1.0
	var gallop := 0.0
	var blast := -1.0
	func come() -> bool:
		if at >= 0.0: return false
		at = 0.0
		return true
	func here() -> bool:
		return at >= T_HEAD and at < T_GO
	func _process(dt: float) -> void:
		# the coals in its sockets: smouldering, flaring as it comes, blazing while it is here
		var burn := 4.2 + 0.8 * sin(Time.get_ticks_msec() * 0.004) + 0.2 * sin(Time.get_ticks_msec() * 0.011)
		if at >= 0.0: burn += 4.0 * maxf(gallop, 1.0 if here() else 0.0)
		for cm: ShaderMaterial in coals: cm.set_shader_parameter("power", burn)
		if at < 0.0:
			gallop = 0.0
			return
		var was := at
		at += dt
		# its hooves: nearer and nearer, there, and away
		gallop = smoothstep(0.0, T_HEAD, at) * (1.0 - smoothstep(T_HEAD, T_REAR + 0.2, at)) + smoothstep(T_GO, T_GO + 0.3, at) * (1.0 - smoothstep(T_GO + 0.3, T_END, at)) * 0.7
		ghost.level = 1.0 if here() else 0.0
		if was < T_REAR + 0.15 and at >= T_REAR + 0.15: neighed.emit()
		if was < T_BLOW and at >= T_BLOW:
			blast = 0.0
			blew.emit()
		# it throws its head up, holds it, and brings it down to blow
		var up := smoothstep(T_REAR, T_REAR + 0.35, at) * (1.0 - smoothstep(T_BLOW - 0.55, T_BLOW - 0.1, at))
		if ghost.mi:
			var side := ghost.axis.cross(Vector3.UP).normalized()
			var pivot := ghost.nose - ghost.axis * ghost.length * 0.95
			var bas := Basis(side, 0.24 * up + 0.03 * sin(at * 2.4))
			ghost.mi.transform = Transform3D(bas, pivot - bas * pivot)
		if blast >= 0.0:
			blast += dt / 1.1
			if blast >= 1.0: blast = -1.0
		fire.set_shader_parameter("t", blast)
		if at >= T_END: at = -1.0

class Breather extends Node:
	var ember: ShaderMaterial
	var light: OmniLight3D
	var steed: Steed
	func _process(_dt: float) -> void:
		# the same four-second breath as the steam (beast_steam.gdshader): out in the first third, in after
		var ph := fmod(Time.get_ticks_msec() / 1000.0 / 4.0, 1.0)
		var inhale := smoothstep(0.35, 0.85, ph) * (1.0 - smoothstep(0.92, 1.0, ph))
		var k := 0.25 + 0.75 * inhale
		# (the steed blowing fire: the throat blazes)
		if steed and steed.blast >= 0.0: k = maxf(k, 2.6 * (1.0 - steed.blast))
		ember.set_shader_parameter("power", 0.6 + k * 1.4)
		light.light_energy = 0.3 + k * 1.6

# ---------------------------------------------------------------- horns

## points on the horns (rp.x along them, 0 at the skull .. 1 at the tip) facing outward, from u0 to u1
static func _horn_pts(sk: Dictionary, n: int, u0: float, u1: float, r: Rng32) -> Array:
	if not sk.has("horn_geo"): return []
	var hg: Geo = sk.horn_geo
	var nr := hg.normals()
	var c := hg.aabb().get_center()
	var out := []
	for t in n * 40:
		if out.size() >= n: break
		var i := int(r.next() * hg.v.size())
		var u := hg.rp[i].x
		if u < u0 or u > u1: continue
		if nr[i].dot((hg.v[i] - c).normalized()) < 0.0 and nr[i].y < 0.2: continue
		var ok := true
		for q: Array in out:
			if (q[0] as Vector3).distance_to(hg.v[i]) < 0.06: ok = false
		if ok: out.append([hg.v[i], nr[i], u])
	return out

## the horns' two tips (the furthest along each, by side)
static func _horn_tips(sk: Dictionary) -> Array:
	if not sk.has("horn_geo"): return []
	var hg: Geo = sk.horn_geo
	var best := {}
	for i in hg.v.size():
		var sd := 1 if hg.v[i].x > 0.0 else -1
		if not best.has(sd) or hg.rp[i].x > hg.rp[int(best[sd])].x: best[sd] = i
	var out := []
	for sd: int in best: out.append(hg.v[int(best[sd])])
	return out

## blossoming horns: blossom along the horns — they open, petals stream off them on the air, they fall and close, and
## flower again (a quarter of a minute round)
static func _blossom(root: Node3D, sk: Dictionary, r: Rng32, bones: Array = [], surf: SpecSurf = null) -> void:
	var pts := _horn_pts(sk, 24, 0.15, 0.97, r)
	if pts.is_empty(): return
	var pals := [[Color(1.0, 0.82, 0.88), Color(0.95, 0.45, 0.62)], [Color(1.0, 1.0, 0.97), Color(1.0, 0.75, 0.82)],
		[Color(0.98, 0.72, 0.4), Color(0.85, 0.3, 0.2)], [Color(0.75, 0.6, 1.0), Color(1.0, 0.95, 0.6)]]
	var pal: Array = pals[int(r.next() * pals.size())]
	var bl := Blossom.new()
	bl.pal = pal
	root.add_child(bl)
	# (2.12) the deer's own head, of light the blossom's colour, while the horns are in full flower
	if not bones.is_empty() and GHOST_IN.get(String(sk.get("beast", "")), "") == "blossom":
		bl.ghost = _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, (pal[0] as Color).lerp(pal[1], 0.6), 1.25, 1.0)
	for q: Array in pts:
		var node := Node3D.new()
		node.position = q[0]
		bl.add_child(node)
		var bt := SpecBloom.batch()
		var face := ((q[1] as Vector3) + Vector3(0, 0.3, 0.3)).normalized()
		SpecBloom.head(bt, r, "cosmos" if r.next() < 0.7 else "bud", Vector3.ZERO, face, 0.22 + r.next() * 0.12, pal[0], pal[1])
		SpecBloom.flush(bt, node)
		node.scale = Vector3.ONE * 0.01
		bl.flowers.append([node, r.next() * 1.5])
	# the petals on the wind: one mesh of quads, each from a flower, drifting down and away
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var cl := PackedColorArray()
	var idx := PackedInt32Array()
	for k in 90:
		var q: Array = pts[k % pts.size()]
		var c := Color(r.next(), r.next(), r.next(), 1)
		var i0 := v.size()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(q[0])
			uv2.append(corner)
			cl.append(c)
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var hb := (sk.horn_geo as Geo).aabb()
	mesh.custom_aabb = hb.grow(1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = PETALS
	m.set_shader_parameter("col", Vector3((pal[0] as Color).r, (pal[0] as Color).g, (pal[0] as Color).b))
	m.set_shader_parameter("col2", Vector3((pal[1] as Color).r, (pal[1] as Color).g, (pal[1] as Color).b))
	m.set_shader_parameter("fall", hb.size.y * 1.1 + 0.4)
	mi.material_override = m
	root.add_child(mi)
	bl.petals = m
	(sk.marks as Array).append(["fx", pts[0][0], pts[0][1]])

class Blossom extends Node3D:
	## (2.12: the year a third longer — the deer's head stands through the summer; the card keeps the same year,
	## CardDeer) spring to SPRING, summer to FALL, the blossom drops to BARE, winter to ROUND
	const SPRING := 3.0
	const FALL := 11.5
	const BARE := 15.5
	const ROUND := 20.0
	var flowers := []
	var petals: ShaderMaterial
	var pal: Array = [Color(1.0, 0.82, 0.88), Color(0.95, 0.45, 0.62)]
	var ghost: Ghost
	var t := 0.0
	func phase() -> float:
		return fmod(t, ROUND)
	## (CardDeer, a tap: a gust — the blossom goes now, and the deer with it)
	func gust() -> void:
		var ph := phase()
		if ph > 1.0 and ph < FALL: t += FALL - ph
	func _process(dt: float) -> void:
		t += dt
		var ph := phase()
		var open := 0.0
		for f: Array in flowers:
			var d := float(f[1])
			var k := smoothstep(d, d + 2.5, ph) * (1.0 - smoothstep(FALL + d, FALL + 3.0 + d * 0.5, ph))
			(f[0] as Node3D).scale = Vector3.ONE * maxf(0.01, k)
			open += k
		open /= maxf(1.0, flowers.size())
		if ghost: ghost.level = 1.0 if ph > SPRING + 0.3 and ph < FALL - 0.6 else 0.0
		# (petals only off open flowers: a few on the air while they bloom, a shower as they drop, none once bare)
		var shower := smoothstep(FALL - 2.5, FALL, ph) * (1.0 - smoothstep(BARE - 2.0, BARE - 0.5, ph))
		if petals: petals.set_shader_parameter("shed", clampf(minf(1.0, open * 1.6) * (0.2 + 0.8 * shower), 0.0, 1.0))

## starlit horns: the horns turned to dark glass with a night sky deep in them (horn.gdshader mode 5)
static func _starhorn(sk: Dictionary) -> void:
	if not sk.has("horn_mi"): return
	var m := ShaderMaterial.new()
	m.shader = STAR_HORN
	m.set_shader_parameter("seed", float(int(sk.skin_seed) % 97) * 0.7)
	(sk.horn_mi as MeshInstance3D).material_override = m
	if sk.has("horn_geo"):
		var tips := _horn_tips(sk)
		if tips.size(): (sk.marks as Array).append(["fx", tips[0], Vector3.UP])

## thunder horns: every few seconds lightning leaps from one horn's tip to the other's, the tips glowing hot before
static func _thunder(root: Node3D, sk: Dictionary, r: Rng32, bones: Array = [], surf: SpecSurf = null) -> void:
	var tips := _horn_tips(sk)
	if tips.size() < 2: return
	root.set_meta("dim", true)
	var a: Vector3 = tips[0]
	var z: Vector3 = tips[1]
	var bb := AABB(a, Vector3.ZERO).expand(z)
	bb = bb.grow(a.distance_to(z) * 0.15)
	var arc := HornArc.new()
	arc.pa = a
	arc.pz = z
	root.add_child(arc)
	arc.setup(bb, int(r.next() * 100000), Color(0.55, 0.65, 3.4))
	# (10.12) the spark is outside the bone: the skull hides it when turned away (in a crystal it shows through)
	var dsh := ShaderFiles.get_shader("bolt_depth", SpecBolt.DEPTH_SHADER)
	arc._mat.shader = dsh
	arc._arc_mat.shader = dsh
	# the tips: a glow that builds before each leap
	for p: Vector3 in [a, z]:
		var g := _glow_mat(Color(0.6, 0.75, 1.0), 0.0, r.next() * 9.0)
		_quad(arc, a.distance_to(z) * 0.18, g, p)
		arc.tip_glow.append(g)
	(sk.marks as Array).append(["fx", a.lerp(z, 0.5), Vector3.BACK])
	# (2.12) the bull's and the musk ox's own head, seen by the lightning: its eyes kindle as the horns charge, the
	# whole head flashes up with a strike and is gone in a second, an afterimage; it stands a couple of seconds when
	# the strike leaps out to the card (CardBull)
	if not bones.is_empty() and GHOST_IN.get(String(sk.get("beast", "")), "") == "thunder":
		arc.ghost = _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(0.45, 0.62, 1.0), 1.15, 0.8)
		if arc.ghost:
			arc.ghost.snap = true
			# (2.12) horns whose tips stand either side of the face (the musk ox's hang down beside it): the spark
			# between them bowed up and back and ran behind the skull. It leaps across the face now, clear of the bone
			var lm: Dictionary = SpecSkull.body(String(sk.beast)).get("lm", {})
			var cr0: Geo = bones[0]
			var cbox := cr0.aabb()
			var m0 := a.lerp(z, 0.5)
			if lm.has("eye_front") and cbox.grow(cbox.size.length() * 0.05).has_point(m0):
				var ey := SpecSkull.lm_v(lm, "eye_front")
				ey.x = 0.0
				var cb := cbox.get_center()
				cb.x = 0.0
				var ax := arc.ghost.axis
				var front := ((ey - cb) - ax * (ey - cb).dot(ax)).normalized()
				var reach := 0.0
				var span := (z - a).normalized()
				for q in cr0.v:
					# (the bone under the spark's way: near the line between the tips)
					var off := (q - m0) - span * (q - m0).dot(span)
					if absf(off.dot(ax)) < cbox.size.length() * 0.18: reach = maxf(reach, off.dot(front))
				arc.bow_dir = front
				arc.bow = reach + a.distance_to(z) * 0.1
			# (the musk ox is the heavy one: a long drawing back, a harder butt — CardBull; the bull is quick)
			arc.heavy = String(sk.beast) == "musk_ox"
			# its breath: sparks blown from its nose when it is teased
			arc.snort = arc._spark_emitter(22, 0.55, 0.5, true)
			arc.snort.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			arc.snort.emission_sphere_radius = arc.ghost.length * 0.04
			arc.snort.position = arc.ghost.nose
			arc.snort.direction = arc.ghost.axis
			arc.snort.spread = 28.0
			arc.snort.gravity = Vector3(0, 0.25, 0)

class HornArc extends SpecBolt:
	## a strike that leaps out to the card: the bull butts it (CardBull)
	signal butted
	var pa := Vector3.ZERO
	var pz := Vector3.ZERO
	var tip_glow := []
	var ghost: Ghost
	var head := 0.0           # how much of the head is seen now
	var head_hold := 0.0
	var snort: CPUParticles3D
	var eye_hold := 0.0
	var tease_t := 0.0
	var bow_dir := Vector3.ZERO   # the spark between the horns bows this way, this far (across the face: _thunder)
	var bow := 0.0
	var heavy := false
	var pull := 0.0           # drawn back before it butts (0..1)
	var lunge := 0.0          # thrown forward by the butt, dying away
	## (CardBull, a tap: teased, by degrees) the first time its eyes flare and it blows; the second its head comes
	## half out of the dark, drawn back and down, its horns crackling; the third it butts (the card's leap)
	func tease(n := 1) -> void:
		eye_hold = 1.3
		if snort: snort.restart()
		if n >= 2: tease_t = 1.5
	func _strike() -> void:
		_t = 0.0
		head = 1.0
		head_hold = 2.0 if _force_out else 0.12
		if _force_out:
			lunge = 1.0
			butted.emit()
		_next = 1.6 + rng.randf() * 2.4
		var segs := []
		var halo := []
		var d := pa.distance_to(pz)
		# (bowed up between the horns, as a spark leaps)
		var mid := pa.lerp(pz, 0.5) + Vector3(0, d * rng.randf_range(0.05, 0.25), d * rng.randf_range(-0.1, 0.15))
		if bow > 0.0: mid = pa.lerp(pz, 0.5) + bow_dir * bow * rng.randf_range(1.0, 1.35) + Vector3(0, d * rng.randf_range(-0.08, 0.08), 0)
		var big := AABB(bounds.position - bounds.size, bounds.size * 3.0)
		_bolt(pa, mid, d * 0.12, 6, segs, halo, 1.0, 0.012 + d * 0.012, big.position, big.end, rng.randf())
		_bolt(mid, pz, d * 0.12, 6, segs, halo, 1.0, 0.012 + d * 0.012, big.position, big.end, rng.randf())
		# for the card (CardBolt): a strike that must leap out goes on from one horn's tip, away from the other horn —
		# the card carries it on from there to its frame
		leap = []
		if _force_out:
			var from := pa if rng.randf() < 0.5 else pz
			var other := pz if from == pa else pa
			var out := ((from - other).normalized() + Vector3(0, 0.35, 0.2)).normalized()
			var to := from + out * d * rng.randf_range(0.4, 0.6)
			var far := AABB(bounds.position - bounds.size * 2.0, bounds.size * 5.0)
			_bolt(from, to, d * 0.1, 5, segs, halo, 0.9, 0.01 + d * 0.01, far.position, far.end, rng.randf())
			leap = [from, to]
		mesh = _build(segs, halo)
		if sparks: sparks.restart()
	func _process(dt: float) -> void:
		super._process(dt)
		var k := _t / maxf(0.001, _next)
		var build := smoothstep(0.55, 1.0, k) * 1.6 + (1.0 - smoothstep(0.0, 0.25, _t)) * 2.0
		for g: ShaderMaterial in tip_glow: g.set_shader_parameter("power", build)
		if ghost:
			if tease_t > 0.0:
				tease_t -= dt
				rush = maxf(rush, 0.65) if tease_t > 0.0 else 0.0
			if eye_hold > 0.0: eye_hold -= dt
			# charged (for the card's leap, or teased): the head comes out of the dark and draws back
			if rush > 0.0:
				head = maxf(head, rush * 0.8)
				head_hold = maxf(head_hold, 0.1)
			pull = move_toward(pull, rush, dt * (2.5 if rush > pull else 4.0))
			lunge = move_toward(lunge, 0.0, dt * 2.6)
			if ghost.mi:
				var back := pull * pull * (3.0 - 2.0 * pull)
				ghost.mi.position = ghost.axis * ghost.length * ((0.36 if heavy else 0.24) * lunge * lunge - (0.26 if heavy else 0.15) * back) + Vector3.DOWN * ghost.length * (0.09 if heavy else 0.05) * back
			if head_hold > 0.0: head_hold -= dt
			else: head = move_toward(head, 0.0, dt * 1.3)
			# (it flickers with the lightning's own light while it is there)
			ghost.level = head * (0.8 + 0.2 * clampf(flash, 0.0, 1.0))
			ghost.eye_k = maxf(maxf(head, 1.0 if eye_hold > 0.0 else 0.0), maxf(smoothstep(0.55, 1.0, k), rush) * 0.9)

# ---------------------------------------------------------------- birds

## phoenix feathers: the feathers smoulder — embers run in waves along their edges and shafts (bone.gdshader skin 9,
## ember), sparks fly up off the crown, and once a round the whole cloak flares and cools
static func _phoenix(root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, bone_m: Material) -> void:
	root.set_meta("dark", true)
	var bb := _box(cr)
	var s := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	if bone_m is ShaderMaterial: (bone_m as ShaderMaterial).set_shader_parameter("ember", 1.0)
	SpecSkullFx._fireflies(root, r, Vector3(bb.get_center().x, bb.end.y - s * 0.1, bb.get_center().z - s * 0.1), s * 0.3, 26, 0.02, false, Color(1.0, 0.55, 0.15), s * 0.9)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.omni_range = s * 2.0
	l.position = bb.get_center() + Vector3(0, s * 0.4, s * 0.3)
	root.add_child(l)
	var fl := Flare.new()
	fl.light = l
	fl.mat = bone_m as ShaderMaterial
	fl.head = bb.get_center()
	fl.size = s
	root.add_child(fl)
	(sk.marks as Array).append(["fx", Vector3(bb.get_center().x, bb.end.y, bb.get_center().z), Vector3.UP])

class Flare extends Node:
	var light: OmniLight3D
	var mat: ShaderMaterial
	var head := Vector3.ZERO       # the skull's middle, in the find's space (its card's wings open from it)
	var size := 1.0
	var held := false              # (its card burns it: CardPhoenix drives its burn — burn_drive — and its flare)
	var burn_drive := 2.0
	var t := 0.0
	## (11.12, with its card: stretched from 12 s, the card burning and rising with it) smoulder 0–14 s, the fire
	## runs from the beak back over the head 14–16.5, charred and glowing 16.5–20, the feathers grow again 20–25,
	## whole 25–28
	const PERIOD := 28.0
	const BLAZE := 14.0
	func ph() -> float:
		return fmod(t, PERIOD)
	## catch fire now (a tap on it, smouldering, from its card)
	func ignite() -> void:
		var p := ph()
		if p < BLAZE - 0.6: t += BLAZE - 0.4 - p
	func _process(dt: float) -> void:
		t += dt
		var p := ph()
		var burn := 2.0
		var regrow := -1.0
		if held:
			if mat:
				mat.set_shader_parameter("burn_front", burn_drive)
				mat.set_shader_parameter("regrow_front", -1.0)
			light.light_energy = 0.5 + 0.25 * sin(t * 7.0) * sin(t * 3.1)
			return
		if p >= BLAZE and p < 25.0:
			burn = lerpf(1.15, -0.2, smoothstep(BLAZE, 16.5, p))
			if p >= 20.0: regrow = lerpf(-0.2, 1.2, smoothstep(20.0, 25.0, p))
		var blaze := smoothstep(BLAZE - 0.4, BLAZE + 0.4, p) * (1.0 - smoothstep(16.2, 17.2, p))
		if mat:
			mat.set_shader_parameter("burn_front", burn)
			mat.set_shader_parameter("regrow_front", regrow)
			mat.set_shader_parameter("ember_flare", blaze * 0.6)
		light.light_energy = 0.5 + 0.25 * sin(t * 7.0) * sin(t * 3.1) + blaze * 3.0

# ---------------------------------------------------------------- the old reptiles

## lava awakening: the bone gone to dark basalt, lava glowing in its cracks and breathing (bone.gdshader lava); every
## few seconds the jaw drops a little and heat and ash pour out of the mouth
static func _lavaborn(root: Node3D, sk: Dictionary, r: Rng32, cr: Geo, bone_m: Material, bones: Array = [], surf: SpecSurf = null) -> void:
	root.set_meta("dark", true)
	var bb := _box(cr)
	var s := maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
	if bone_m is ShaderMaterial: (bone_m as ShaderMaterial).set_shader_parameter("lava", 1.0)
	var tip := _snout(cr)
	var mouth := Vector3(tip.x, bb.position.y + bb.size.y * 0.25, lerpf(bb.get_center().z, tip.z, 0.6))
	SpecSkullFx._fireflies(root, r, mouth, s * 0.12, 30, 0.02, false, Color(1.0, 0.4, 0.1), s * 0.8)
	var g := _glow_mat(Color(1.0, 0.35, 0.08), 1.2, 2.0)
	_quad(root, s * 0.5, g, mouth)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.42, 0.12)
	l.omni_range = s * 1.6
	l.position = mouth + Vector3(0, s * 0.05, s * 0.1)
	root.add_child(l)
	(sk.marks as Array).append(["fx", bb.get_center() + Vector3(0, bb.size.y * 0.3, bb.size.z * 0.2), Vector3.UP])
	# (2.12) the tyrannosaur: it has not died, it has cooled — a crust over what is still liquid; and now and then it
	# wakes (Rex; CardRex calls it and shows its steps and its roar on the card)
	if not bones.is_empty() and GHOST_IN.get(String(sk.get("beast", "")), "") == "lavaborn":
		var rex := Rex.new()
		rex.bone = bone_m as ShaderMaterial
		rex.light = l
		rex.glow = g
		rex.mouth = mouth
		# its head of heat: a shell of the bone itself, a little out from it, in the ghosts' shader as smoke (the
		# ghost's own low-poly head sat badly on this skull — flat plates stood out of it round the jaw)
		rex.ghost = _shell(root, bones, Color(1.0, 0.22, 0.03), s * 0.035, REX_MOUTH)
		rex.ghost.mat.set_shader_parameter("jaw_hinge", REX_HINGE)
		rex.shell = rex.ghost.mi.mesh
		# coals in its sockets
		for sx: float in [-1.0, 1.0]:
			var e := SpecSkullFx.eye(surf, sx, sk)
			if e.is_empty(): continue
			var cm := _glow_mat(Color(1.0, 0.3, 0.04), 0.5, r.next() * 9.0)
			_quad(root, float(e.r) * 3.2, cm, (e.deep as Vector3).lerp(e.front, 0.75))
			rex.coals.append(cm)
		# what it roars out: fire and ash, out of the mouth and down across the window (the steed's mesh of puffs)
		var fv := PackedVector3Array()
		var fu := PackedVector2Array()
		var fc := PackedColorArray()
		var fi := PackedInt32Array()
		for k in 56:
			var c := Color(r.next(), r.next(), r.next(), 1.0)
			var i0 := fv.size()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				fv.append(mouth)
				fu.append(corner)
				fc.append(c)
			fi.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
		var fa := []
		fa.resize(Mesh.ARRAY_MAX)
		fa[Mesh.ARRAY_VERTEX] = fv
		fa[Mesh.ARRAY_TEX_UV2] = fu
		fa[Mesh.ARRAY_COLOR] = fc
		fa[Mesh.ARRAY_INDEX] = fi
		var fmesh := ArrayMesh.new()
		fmesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fa)
		fmesh.custom_aabb = AABB(mouth - Vector3.ONE * s * 2.0, Vector3.ONE * s * 4.0)
		var fm := ShaderMaterial.new()
		fm.shader = FIRE
		fm.set_shader_parameter("dir", Vector3(0, -0.45, 1).normalized())
		fm.set_shader_parameter("reach", s * 1.0)
		fm.set_shader_parameter("size", s * 0.065)
		fm.render_priority = 6
		var fmi := MeshInstance3D.new()
		fmi.mesh = fmesh
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.material_override = fm
		root.add_child(fmi)
		rex.fire = fm
		root.add_child(rex)
		return
	var jw := JawHeat.new()
	jw.light = l
	jw.glow = g
	if sk.has("jaw_mi"):
		jw.jaw = sk.jaw_mi
		# the hinge: the back of the jaw, at its top
		var jb := ((sk.jaw_mi as MeshInstance3D).mesh as ArrayMesh).get_aabb()
		jw.hinge = Vector3(jb.get_center().x, jb.end.y, jb.position.z + jb.size.z * 0.08)
	root.add_child(jw)

## a head of light that is the bone's own shape: its cranium pushed out along its normals by `out`, in the ghosts'
## shader as smoke; led (Ghost.level), as a ghost that is the face of a legend
## `mouth`: the line between its jaws, seen from the side — [z, y] along the head; the points under it (and ahead of
## the hinge) are the lower jaw, marked in UV.y for the shader to turn (the tyrannosaur's scan is one mesh, jaw and all)
const REX_MOUTH := [[-0.15, -0.03], [-0.05, -0.06], [0.0, -0.08], [0.05, -0.125], [0.1, -0.18], [0.15, -0.195], [0.2, -0.23], [0.25, -0.255], [0.3, -0.265], [0.4, -0.295], [0.5, -0.31], [0.75, -0.34]]
const REX_HINGE := Vector3(0.0, -0.03, -0.15)
const REX_GAPE := Vector3(0.0, -0.27, 0.42)     # the middle of its open mouth, between the front teeth

static func _shell(root: Node3D, bones: Array, tint: Color, out: float, mouth: Array = []) -> Ghost:
	var cr: Geo = bones[0]
	var nr := cr.normals()
	var v := PackedVector3Array()
	v.resize(cr.v.size())
	var uv := PackedVector2Array()
	uv.resize(cr.v.size())
	for i in cr.v.size():
		v[i] = cr.v[i] + nr[i] * out
		var jaw := 0.0
		if not mouth.is_empty():
			var p := cr.v[i]
			var my := float(mouth[0][1])
			for k in range(1, mouth.size()):
				if p.z <= float(mouth[k][0]) or k == mouth.size() - 1:
					my = lerpf(float(mouth[k - 1][1]), float(mouth[k][1]), clampf((p.z - float(mouth[k - 1][0])) / (float(mouth[k][0]) - float(mouth[k - 1][0])), 0.0, 1.0))
					break
			jaw = smoothstep(0.0, 0.03, my - p.y) * smoothstep(float(mouth[0][0]) - 0.03, float(mouth[0][0]) + 0.08, p.z)
		uv[i] = Vector2(1.0, jaw)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = cr.idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = GHOST
	m.set_shader_parameter("col", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("seed", 7.0)
	m.set_shader_parameter("fill", 0.0)
	m.set_shader_parameter("smoke", 1.0)
	m.render_priority = 5
	mi.material_override = m
	root.add_child(mi)
	var bb := cr.aabb()
	var gh := Ghost.new()
	gh.mat = m
	gh.mi = mi
	gh.axis = Vector3.BACK
	gh.nose = _snout(cr)
	gh.length = bb.size.z
	gh.led = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.4, 0.1)
	l.omni_range = bb.size.length() * 1.5
	l.position = bb.get_center() + Vector3(0, bb.size.y * 0.3, bb.size.z * 0.3)
	root.add_child(l)
	gh.light = l
	root.add_child(gh)
	return gh

## the tyrant (the tyrannosaur's lava awakening). Between its roars the lava in its cracks barely smoulders under the
## crust (`heat`, bone.gdshader lava_heat). It wakes — `wake()`: three steps, heavier each (`stepped`), the cracks
## blaze up, the coals in its sockets kindle, its head stands over the bone in heat and smoke, drawn back; it roars
## (`roared`; `roar` 0..1 while it does): the head thrown forward, shaking, fire and ash out of its mouth; then it
## is bone again, and cools for a quarter of a minute
class Rex extends Node3D:
	signal stepped(k: int)
	signal roared
	signal bit
	const STEPS := [0.0, 0.95, 1.75]
	const T_WAKE := 1.75
	const T_ROAR := 2.85
	const T_LUNGE := 4.75      # (2.12, «boring»: it bites the card) its head leaves the bone and comes at the panel
	const T_SNAP := 5.5        # its jaws shut on the panel's edge
	const T_HUSH := 6.1        # (its roar as long as its recording: three seconds and a tail)
	const T_END := 7.6
	const REST := 0.22
	var bone: ShaderMaterial
	var ghost: Ghost
	var fire: ShaderMaterial
	var light: OmniLight3D
	var glow: ShaderMaterial
	var coals := []
	var mouth := Vector3.ZERO
	var shell: Mesh            # its head of heat's mesh (CardRex draws it again, big, over the card)
	var at := -1.0
	var heat := REST
	var roar := 0.0
	var blast := -1.0
	func wake() -> bool:
		if at >= 0.0: return false
		at = 0.0
		stepped.emit(0)
		return true
	func here() -> bool:
		return at >= T_WAKE and at < T_HUSH
	func _process(dt: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var want := REST + 0.05 * sin(t * 0.9)
		roar = 0.0
		if at >= 0.0:
			var was := at
			at += dt
			for k in range(1, STEPS.size()):
				if was < float(STEPS[k]) and at >= float(STEPS[k]): stepped.emit(k)
			if at < T_HUSH: want = lerpf(REST, 1.25, smoothstep(0.4, T_ROAR, at))
			roar = smoothstep(T_ROAR, T_ROAR + 0.12, at) * (1.0 - smoothstep(T_HUSH - 1.0, T_HUSH, at))
			if was < T_ROAR and at >= T_ROAR:
				blast = 0.0
				roared.emit()
			if was < T_SNAP and at >= T_SNAP: bit.emit()
			if ghost:
				# (over the bone till it lunges: then the card's own takes it up)
				ghost.level = 1.0 if (at >= T_WAKE - 0.6 and at < T_LUNGE + 0.1) else 0.0
				ghost.mat.set_shader_parameter("jaw_a", 0.2 * roar + 0.02 * roar * sin(at * 31.0))
				# drawn back and up as it fills its chest; thrown forward and shaking as it roars
				var back := smoothstep(T_WAKE - 0.4, T_ROAR - 0.1, at) * (1.0 - smoothstep(T_ROAR - 0.05, T_ROAR + 0.1, at))
				if ghost.mi:
					var side := ghost.axis.cross(Vector3.UP).normalized()
					var pivot := ghost.nose - ghost.axis * ghost.length * 0.95
					var bas := Basis(side, 0.07 * back - 0.04 * roar + 0.02 * roar * sin(at * 47.0)) * Basis(Vector3.UP, 0.025 * roar * sin(at * 39.0))
					var grow := 1.0 + 0.05 * back + 0.1 * roar
					bas = bas.scaled(Vector3.ONE * grow)
					ghost.mi.transform = Transform3D(bas, pivot - bas * pivot + ghost.axis * ghost.length * (0.05 * roar - 0.03 * back))
			if at >= T_END: at = -1.0
		elif ghost: ghost.level = 0.0
		# (the heat comes quickly and goes slowly: a quarter of a minute to cool)
		heat = move_toward(heat, want, dt * (2.0 if want > heat else 0.11))
		if bone: bone.set_shader_parameter("lava_heat", heat)
		for cm: ShaderMaterial in coals: cm.set_shader_parameter("power", 0.4 + heat * 2.2 + roar * 3.0 + 0.2 * sin(t * 5.0))
		if light: light.light_energy = 0.25 + heat * 0.7 + roar * 1.6 + 0.1 * sin(t * 6.0) * sin(t * 2.3)
		if glow: glow.set_shader_parameter("power", 0.15 + heat * 0.5 + roar * 2.0)
		# its roar: blast after blast while it lasts
		if blast >= 0.0:
			blast += dt / 0.95
			if blast >= 1.0: blast = 0.0 if roar > 0.6 else -1.0
		if fire: fire.set_shader_parameter("t", blast)

class JawHeat extends Node:
	var jaw: MeshInstance3D
	var hinge := Vector3.ZERO
	var light: OmniLight3D
	var glow: ShaderMaterial
	func _process(_dt: float) -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var ph := fmod(t / 6.0, 1.0)
		var open := smoothstep(0.55, 0.7, ph) * (1.0 - smoothstep(0.82, 0.95, ph))
		if is_instance_valid(jaw):
			var bs := Basis(Vector3.RIGHT, open * 0.22)
			jaw.transform = Transform3D(bs, hinge - bs * hinge)
		var k := 0.4 + open * 1.6 + 0.15 * sin(t * 6.0) * sin(t * 2.3)
		light.light_energy = k
		glow.set_shader_parameter("power", 0.3 + open * 1.8)

## the amber drop: the whole skull sealed in a drop of amber (SpecFlower's resin), and in it old insects drifting slowly
## round the head, as if the amber had not set
## (the melting drop's sphere, its corners welded to their points: [corners, points, each corner's point] — made once)
static var _skin := []

static func _amberdrop(root: Node3D, sk: Dictionary, r: Rng32, bones: Array, surf: SpecSurf = null) -> void:
	# everything on the skull so far (the bone, its crystals, its horns) goes inside
	var bb := (bones[0] as Geo).aabb()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("geo"): bb = bb.merge(U.rel_xform(n as Node3D, root) * (n.get_meta("geo") as Geo).aabb())
	var c := bb.get_center()
	var hs := bb.size * 0.5
	var f := {host = "amber", tone = ["honey", "lemon", "cognac"][int(r.next() * 3.0)], crust = 0.0, window = false, seed = int(r.next() * 10000), cloud = 0.03, spangle = r.next() < 0.5}
	# (7.12, «больше похоже на мёд»: the triceratops's drop melts and runs — deep cognac amber, not a yellow one)
	var melts: bool = surf != null and GHOST_IN.get(String(sk.get("beast", "")), "") == "amberdrop"
	if melts: f.tone = "cognac"
	# a drop as resin runs: round and heavy below, drawn up to a blunt point where it hung, its skin gently uneven
	var ext := Vector3(hs.x * 1.42 + 0.06, hs.y * 1.3 + 0.06, hs.z * 1.42 + 0.06)
	# (a drop that melts is a fine skin — twenty thousand triangles: it is drawn down onto the skull, and out in drips)
	# (8.12, «долгая постройка»: the skin's twenty thousand triangles share their points six ways — the work is done
	# once a point: `wi` is each corner's point in `wu`. The sphere is the same every time: made once a run)
	var g := Geo.new()
	var wu := PackedVector3Array()
	var wi := PackedInt32Array()
	if melts:
		if _skin.is_empty():
			var sg := Geo.icosa(1.0, 31).to_soup()
			var at_pt := {}
			var su := PackedVector3Array()
			var si := PackedInt32Array()
			si.resize(sg.v.size())
			for i in sg.v.size():
				var key := sg.v[i].snapped(Vector3.ONE * 0.00001)
				var was: Variant = at_pt.get(key)
				if was == null:
					was = su.size()
					at_pt[key] = was
					su.append(sg.v[i])
				si[i] = int(was)
			_skin = [sg.v, su, si]
		g.v = (_skin[0] as PackedVector3Array).duplicate()
		wu = (_skin[1] as PackedVector3Array).duplicate()
		wi = _skin[2]
	else:
		g = Geo.icosa(1.0, 5).to_soup()
	var nz := FastNoiseLite.new()
	nz.seed = int(f.seed)
	nz.frequency = 0.7
	var shaped := wu if melts else g.v
	for i in shaped.size():
		var d := shaped[i].normalized()
		var up := smoothstep(0.1, 1.0, d.y)
		var p := Vector3(d.x * (1.0 - 0.42 * up), d.y * (1.0 + 0.5 * up * up) - 0.1, d.z * (1.0 - 0.42 * up))
		p *= 1.0 + nz.get_noise_3dv(d * 1.5) * 0.06
		shaped[i] = c + p * ext
	if melts:
		for i in wi.size(): g.v[i] = shaped[wi[i]]
		wu = shaped
	else: g.v = shaped
	g.col.resize(g.v.size())
	g.orient_out()
	if melts: _smooth_shared(g, wu, wi)
	else: SpecFlower._smooth(g, -1.0)
	var drips := []
	var spray_at := []
	if melts:
		var wr := _wrap_on(g, root, bones, c, wu, wi)
		drips = wr.drips
		spray_at = wr.spray
		_refine(g, c, drips)
	var amber_m := SpecFlower.amber_mat(f, g)
	# (between honey and cognac: honey ran yellow, cognac thick ran red as syrup)
	if melts:
		amber_m.set_shader_parameter("sigma", Vector3(0.06, 0.4, 2.6))
		# (after the skull's crystals: they are glass, and the screen it looks through has no glass in it — drawn
		# before it they show through its thin coat (its ALPHA), and stand before it once it has sunk under their faces)
		amber_m.render_priority = 30
	# (what is on the skull, and the skull: the bare head moves as one — Thaw)
	var parts := root.get_children().filter(func(n: Node) -> bool: return n is Node3D)
	var drop := U.mesh(g, amber_m, root)
	drop.set_meta("col", true)
	# the insects
	var sw := Drifters.new()
	sw.c = c
	sw.ext = ext * 0.85
	root.add_child(sw)
	for k in 3 + int(r.next() * 3.0):
		var holder := Node3D.new()
		sw.add_child(holder)
		var inner := Node3D.new()
		holder.add_child(inner)
		# (the scans held in amber finds: an insect mostly, now and then a leaf or a sprig in flower)
		var kind: String = Stones.pick_w(SpecFlower.INSECTS, r)
		var sd := int(r.next() * 1000)
		var bug := ""
		if r.next() < 0.25:
			var pl: Array = SpecFlower.SPRIGS.flower + SpecFlower.SPRIGS.fern
			SpecFlower._insect(inner, r, {bug = (pl[mini(int(r.next() * pl.size()), pl.size() - 1)] as Array)[0]})
		else:
			bug = SpecFlower.find_bug(sd, kind)
			# (a test key, `amber_bugs=moth_luna,wasp_carpenter,beetle_stag`: these models in the drop, in turn)
			for ar in OS.get_cmdline_user_args():
				if ar.begins_with("amber_bugs="):
					var want := ar.get_slice("=", 1).split(",")
					bug = want[k % want.size()]
			SpecFlower._insect(inner, r, {bug = bug})
		# (7.12) one with wings that beat flies when the amber lets it go: its own material, to flap by
		var wing: ShaderMaterial = null
		if melts and WINGS.has(bug):
			var bm := inner.get_child(inner.get_child_count() - 1) as MeshInstance3D
			wing = U.mat_copy(bm.material_override as ShaderMaterial)
			wing.set_shader_parameter("flap_hinge", WINGS[bug][0])
			wing.set_shader_parameter("flap_tail", WINGS[bug][1])
			bm.material_override = wing
		inner.scale = Vector3.ONE * (0.2 + r.next() * 0.08) * maxf(ext.x, ext.y)
		inner.rotation = Vector3(r.next() * TAU, r.next() * TAU, r.next() * TAU)
		sw.items.append({node = holder, inner = inner, ph = r.next() * TAU, sp = (0.06 + r.next() * 0.06) * (1.0 if r.next() < 0.5 else -1.0),
			e = Vector3(0.75 + r.next() * 0.2, (r.next() - 0.5) * 0.9, 0.75 + r.next() * 0.2), spin = Vector3(r.next() - 0.5, r.next() - 0.5, r.next() - 0.5) * 0.25,
			bug = bug, wing = wing, st = 0, q = 0.0, p = Vector3.ZERO, v = Vector3.ZERO, tgt = Vector3.ZERO, hop = 0.0, life = 0.0, fph = r.next() * TAU, sc = inner.scale})
	(sk.marks as Array).append(["fx", c + Vector3(ext.x * 0.6, ext.y * 0.5, ext.z * 0.7), Vector3(0.5, 0.5, 0.7).normalized()])
	# (2.12) the triceratops: time stopped in the drop — and now and then it runs again (Thaw; CardAmber calls it)
	# (7.12, «полная хрень — надо, чтобы янтарь прямо расплавлялся и обнажал череп»: the drop only lightened, a pale
	# head of light stood in it) it melts off the skull: the bone comes up out of the resin that clings to it
	if melts:
		var th := Thaw.new()
		th.amber = amber_m
		th.drop = drop
		th.drift = sw
		sw.thaw = th
		th.c = c
		th.size = maxf(ext.x, ext.z)
		th.half = ext.y * 1.25
		th.sd = float(amber_m.get_shader_parameter("seed"))
		for n in parts: th.parts.append([n, (n as Node3D).transform])
		amber_m.set_shader_parameter("mt_on", 1.0)
		amber_m.set_shader_parameter("mt_c", c)
		amber_m.set_shader_parameter("mt_size", th.size)
		amber_m.set_shader_parameter("mt_half", th.half)
		# the drips: the first under the middle, big, early, and a second after it; the others later, smaller, each in
		# its own time (when it starts, when it parts, its size, how far it hangs before it parts, a second one's time)
		var dr := RandomNumberGenerator.new()
		dr.seed = int(f.seed) + 77
		var da: Array[Vector4] = []
		var db: Array[Vector4] = []
		var dc: Array[Vector4] = []
		for k in drips.size():
			var d: Array = drips[k]
			var plan := [0.9, 2.0, 1.0, 0.75, 0.7]
			if k > 0:
				var t0 := 1.3 + 0.22 * (k - 1) + dr.randf() * 0.1
				plan = [t0, minf(t0 + 0.9 + dr.randf() * 0.2, Thaw.T_SHAKE - 0.2), 0.58 + dr.randf() * 0.2, 0.4 + dr.randf() * 0.2, 0.0]
			d.append_array(plan)
			var dir: Vector3 = d[0]
			da.append(Vector4(dir.x, dir.y, dir.z, float(d[1])))
			db.append(Vector4(float(d[2]), float(d[3]), float(d[5]), float(d[6])))
			dc.append(Vector4(float(d[7]), float(d[8]), float(d[9]), float(d[4])))
		th.drips = drips
		while da.size() < 5:
			da.append(Vector4(0, -1, 0, 0.01))
			db.append(Vector4(1, 1, 99, 100))
			dc.append(Vector4(0, 0, 0, 0))
		amber_m.set_shader_parameter("mt_drips", drips.size())
		amber_m.set_shader_parameter("mt_da", da)
		amber_m.set_shader_parameter("mt_db", db)
		amber_m.set_shader_parameter("mt_dc", dc)
		# the spray of the shake: small beads of resin thrown off the skull — each where the clock puts it, so that run
		# back they fly home (amber_spray.gdshader: an instance is where it starts; its speed and when it leaves; its size)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = spray_at.size()
		for i in spray_at.size():
			var sp: Array = spray_at[i]
			var dir: Vector3 = sp[1]
			# (two throws, as the head goes one way and back: off sideways with it, out, and up a little)
			var second := i % 3 == 0
			var side := Vector3.UP.cross(dir).normalized() * (-1.0 if second else 1.0)
			var vel := (dir * dr.randf_range(2.2, 5.5) + side * dr.randf_range(0.8, 3.2) + Vector3.UP * dr.randf_range(0.3, 2.2)) * th.size
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, sp[0]))
			mm.set_instance_custom_data(i, Color(vel.x, vel.y, vel.z, (0.32 if second else 0.0) + dr.randf() * 0.12))
			# (fine drops mostly, a few heavy ones)
			var big := dr.randf()
			mm.set_instance_color(i, Color(th.size * (0.005 + 0.011 * big * big + (0.012 if i % 9 == 0 else 0.0)), dr.randf(), 0.0, 1.0))
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/amber_spray.gdshader")
		sm.set_shader_parameter("grav", th.size * 4.0)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = sm
		mmi.extra_cull_margin = th.size * 8.0
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mmi)
		th.spray = sm
		# (the bone left wet with resin: a material of its own to be wetted — bone.gdshader `resin_k`)
		for n in parts:
			var bm := n as MeshInstance3D
			if bm and bm.material_override is ShaderMaterial and (bm.material_override as ShaderMaterial).shader == SpecSkull.BONE:
				var own := U.mat_copy(bm.material_override as ShaderMaterial)
				bm.material_override = own
				th.bone_mats.append(own)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.62, 0.22)
		lamp.light_energy = 0.0
		lamp.omni_range = bb.size.length() * 1.4
		lamp.position = c + Vector3(0, hs.y * 0.3, hs.z * 1.2)
		root.add_child(lamp)
		th.lamp = lamp
		# (8.12, «чего-то не хватает»: the beast never came alive) with the resin shaken off, its head stands over the bone
		# in light and calls
		th.ghost = _light_head(root, sk, bones, surf, th)
		th.base_k = float(amber_m.get_shader_parameter("base_k")) if amber_m.get_shader_parameter("base_k") != null else 0.3
		th.flow_k = float(amber_m.get_shader_parameter("flow_k")) if amber_m.get_shader_parameter("flow_k") != null else 0.6
		root.add_child(th)

## (8.12) the triceratops's head of light (Thaw.ghost), as the other beasts' («голову просто из света, как у остальных»;
## one of resin, gathered out of the spray, was tried and let go): the ghost's head in honey light, its eyes coals in
## the sockets. It and its eyes go with the skull (Thaw.parts); Thaw shows it (Ghost.level) as time runs
static func _light_head(root: Node3D, sk: Dictionary, bones: Array, surf: SpecSurf, th: Thaw) -> Ghost:
	var gh := _ghost(root, sk, Rng32.new(int(sk.skin_seed) + 977), bones, surf, true, Color(1.0, 0.62, 0.2), 1.12, 0.6)
	if gh == null: return null
	gh.snap = true
	# (10.12: the card was dark all the time — the dark studio every ghost asks for; the amber wants its lamps)
	# dark only while the head of light is up, as much as it is
	root.remove_meta("dark")
	root.set_meta("dark_ghost", gh)
	th.parts.append([gh.mi, gh.mi.transform])
	th.parts.append([gh.light, gh.light.transform])
	# its eyes (the triceratops has no eye mark: its socket is under the brow horn's root — read off
	# tests/eye_check.gd's grid, 8.12; the big hole before it is the nostril)
	for sx: float in [-1.0, 1.0]:
		var em := _glow_mat(Color(1.0, 0.85, 0.5), 0.0, th.sd + sx)
		var q := _quad(root, th.size * 0.12, em, Vector3(sx * (TRI_EYE.x + th.size * 0.03), TRI_EYE.y, TRI_EYE.z))
		th.parts.append([q, q.transform])
		gh.eyes.append(em)
	return gh

const TRI_EYE := Vector3(0.33, -0.01, 0.0)

## (7.12) where the drop's skin comes to lie when it melts: on the skull and all that is on it, as seen from the drop's
## middle — the farthest surface along every ray (a map of rays: longitude by latitude). Each vertex of the drop is
## given how far in along its own ray that is, the normal of the wrapped skin there (Geo.rp → UV, UV2.x: read by
## amber.gdshader), and how much of a pool it is — a ray that met nothing far and wide: an eye socket, the open
## underside (its colour's red). Returns `drips` — where they hang: for each [its ray from the middle, its cap's half
## angle, the drop's own skin along that ray, the bone's, how much of a pool], the first straight down under the
## middle (the bag's lowest point), the others at the skull's own low points on the side that is looked at — and
## `spray`: places on the skull the shake throws drops off [where, which way out]
static func _wrap_on(g: Geo, root: Node3D, bones: Array, c: Vector3, wu := PackedVector3Array(), wi := PackedInt32Array()) -> Dictionary:
	const W := 128
	const H := 64
	var rad := PackedFloat32Array()
	rad.resize(W * H)
	rad.fill(-1.0)
	var feeds := []
	for b: Geo in bones: feeds.append([b.v, Transform3D.IDENTITY])
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("geo"): feeds.append([(n.get_meta("geo") as Geo).v, U.rel_xform(n as Node3D, root)])
	for fd: Array in feeds:
		var pts: PackedVector3Array = fd[0]
		var xf: Transform3D = fd[1]
		var plain := xf == Transform3D.IDENTITY
		# (a part of very many points — moss: a share of them says as much)
		var hop := maxi(1, pts.size() / 40000)
		for qi in range(0, pts.size(), hop):
			var q := pts[qi]
			var pt := q if plain else xf * q
			var d := pt - c
			var r := d.length()
			if r < 0.0001: continue
			var ix := int((atan2(d.z, d.x) + PI) / TAU * W) % W
			var iy := clampi(int((asin(clampf(d.y / r, -1.0, 1.0)) + PI * 0.5) / PI * H), 0, H - 1)
			if r > rad[iy * W + ix]: rad[iy * W + ix] = r
	var met := rad.duplicate()
	# rays that met nothing take what their neighbours met (the later, the deeper in a hole: a pool); then a soft
	# widening (never lower than what was found)
	var deep := PackedFloat32Array()
	deep.resize(W * H)
	deep.fill(0.0)
	# (8.12: a wave out from what was met — each pass looks only at the holes beside the cells filled the pass before:
	# a hole with no filled neighbour then has none now. The same numbers as walking every hole every pass)
	var front := PackedInt32Array()
	var edge := {}
	for i in W * H:
		if rad[i] >= 0.0: continue
		var iy := i / W
		var ix := i % W
		for y2 in range(maxi(iy - 1, 0), mini(iy + 2, H)):
			for dx in range(-1, 2):
				if rad[y2 * W + posmod(ix + dx, W)] >= 0.0: edge[i] = true
	for i: int in edge: front.append(i)
	for pass_k in 24:
		if front.is_empty(): break
		var vals := PackedFloat32Array()
		vals.resize(front.size())
		for fi in front.size():
			var i := front[fi]
			var iy := i / W
			var ix := i % W
			var sum := 0.0
			var cnt := 0
			for y2 in range(maxi(iy - 1, 0), mini(iy + 2, H)):
				var row := y2 * W
				for dx in range(-1, 2):
					var v2 := rad[row + posmod(ix + dx, W)]
					if v2 >= 0.0:
						sum += v2
						cnt += 1
			vals[fi] = sum / cnt
		var nxt_front := {}
		for fi in front.size():
			var i := front[fi]
			rad[i] = vals[fi]
			deep[i] = smoothstep(0.5, 2.5, float(pass_k))
		for i in front:
			var iy := i / W
			var ix := i % W
			for y2 in range(maxi(iy - 1, 0), mini(iy + 2, H)):
				for dx in range(-1, 2):
					var j := y2 * W + posmod(ix + dx, W)
					if rad[j] < 0.0: nxt_front[j] = true
		front = PackedInt32Array(nxt_front.keys())
	# the resin lies on it as a liquid does: smooth — over what is small, across the hollows. What stands out is
	# spread a little (a cell takes the highest of its neighbours), then all of it is evened, four times over
	# (as the points fell it was a crumpled thing: every cell its own height)
	# (8.12: a row's and then a column's — the same 3×3, in a third of the time)
	for pass_k in 5:
		var row := rad.duplicate()
		for iy in H:
			var o := iy * W
			for ix in W:
				var l := rad[o + (ix + W - 1) % W]
				var m := rad[o + ix]
				var r := rad[o + (ix + 1) % W]
				row[o + ix] = maxf(maxf(maxf(l, m), r), 0.0) if pass_k == 0 else l + m + r
		var nxt := rad.duplicate()
		for iy in H:
			var y0 := maxi(iy - 1, 0)
			var y1 := mini(iy + 1, H - 1)
			for ix in W:
				if pass_k == 0:
					nxt[iy * W + ix] = maxf(maxf(row[y0 * W + ix], row[iy * W + ix]), row[y1 * W + ix])
				else:
					var sum := row[iy * W + ix]
					var cnt := 3
					if iy > 0:
						sum += row[y0 * W + ix]
						cnt += 3
					if iy < H - 1:
						sum += row[y1 * W + ix]
						cnt += 3
					nxt[iy * W + ix] = sum / cnt
		rad = nxt
	# the wrapped skin's normal at every ray
	var pts3 := PackedVector3Array()
	pts3.resize(W * H)
	for iy in H:
		var lat := (iy + 0.5) / H * PI - PI * 0.5
		for ix in W:
			var lon := (ix + 0.5) / W * TAU - PI
			pts3[iy * W + ix] = Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon)) * maxf(rad[iy * W + ix], 0.001)
	var nrm := PackedVector3Array()
	nrm.resize(W * H)
	for iy in H:
		for ix in W:
			var pc := pts3[iy * W + ix]
			var n := (pts3[iy * W + posmod(ix + 1, W)] - pts3[iy * W + posmod(ix - 1, W)]).cross(pts3[mini(iy + 1, H - 1) * W + ix] - pts3[maxi(iy - 1, 0) * W + ix])
			if n.length() < 1e-9: n = pc
			n = n.normalized()
			if n.dot(pc) < 0.0: n = -n
			# (the wrap is seen from outside: a normal turned far from its ray is a cliff's side — eased back to the ray)
			nrm[iy * W + ix] = (n + pc.normalized() * 0.6).normalized()
	# what lies along a ray: [how far the bone is, the wrapped skin's normal there, how much of a pool]
	var at := func(d: Vector3) -> Array:
		var r0 := maxf(d.length(), 0.0001)
		var fx := (atan2(d.z, d.x) + PI) / TAU * W - 0.5
		var fy := clampf((asin(clampf(d.y / r0, -1.0, 1.0)) + PI * 0.5) / PI * H - 0.5, 0.0, H - 1.0)
		var x0 := floori(fx)
		var tx := fx - x0
		var xa := posmod(x0, W)
		var xb := posmod(x0 + 1, W)
		var y0 := int(fy)
		var y1 := mini(y0 + 1, H - 1)
		var ty := fy - y0
		return [lerpf(lerpf(rad[y0 * W + xa], rad[y0 * W + xb], tx), lerpf(rad[y1 * W + xa], rad[y1 * W + xb], tx), ty),
			(nrm[y0 * W + xa].lerp(nrm[y0 * W + xb], tx)).lerp(nrm[y1 * W + xa].lerp(nrm[y1 * W + xb], tx), ty).normalized(),
			lerpf(lerpf(deep[y0 * W + xa], deep[y0 * W + xb], tx), lerpf(deep[y1 * W + xa], deep[y1 * W + xb], tx), ty)]
	g.rp.resize(g.v.size())
	g.col.resize(g.v.size())
	g.tag = 0.0
	# (a point of the skin is the corner of six triangles: worked out once — over `wu`, its points, when given)
	var pts_u := wu if not wu.is_empty() else g.v
	var u_rp := PackedVector3Array()
	var u_col := PackedColorArray()
	u_rp.resize(pts_u.size())
	u_col.resize(pts_u.size())
	var seen := {}
	for i in pts_u.size():
		if wu.is_empty():
			var was: Variant = seen.get(pts_u[i])
			if was != null:
				u_rp[i] = (was as Array)[0]
				u_col[i] = (was as Array)[1]
				continue
		var d := pts_u[i] - c
		var got: Array = at.call(d)
		var nn: Vector3 = got[1]
		# (octahedral: two numbers for a direction)
		var on := nn / (absf(nn.x) + absf(nn.y) + absf(nn.z))
		var ox := on.x
		var oy := on.y
		if on.z < 0.0:
			ox = (1.0 - absf(on.y)) * (1.0 if on.x >= 0.0 else -1.0)
			oy = (1.0 - absf(on.x)) * (1.0 if on.y >= 0.0 else -1.0)
		u_rp[i] = Vector3(clampf(float(got[0]) / maxf(d.length(), 0.0001), 0.03, 0.97), ox * 0.5 + 0.5, oy * 0.5 + 0.5)
		u_col[i] = Color(float(got[2]), 0.0, 0.0, 1.0)
		if wu.is_empty(): seen[pts_u[i]] = [u_rp[i], u_col[i]]
	if wu.is_empty():
		g.rp = u_rp
		g.col = u_col
	else:
		for i in g.v.size():
			g.rp[i] = u_rp[wi[i]]
			g.col[i] = u_col[wi[i]]
	# where the drips hang
	var picks := [[Vector3.DOWN, 0.27]]
	var cand := []
	for iy in H:
		for ix in W:
			if met[iy * W + ix] < 0.0: continue
			var dir := pts3[iy * W + ix].normalized()
			if dir.y > -0.15 or dir.dot(SpecimenBuilder.VIEW_DIR) < -0.25: continue
			cand.append([pts3[iy * W + ix].y, dir])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for cd: Array in cand:
		if picks.size() >= 4: break
		var ok := true
		for pk: Array in picks:
			if (pk[0] as Vector3).angle_to(cd[1]) < float(pk[1]) + 0.21 + 0.16: ok = false
		if ok: picks.append([cd[1], 0.21])
	var out := []
	for pk: Array in picks:
		var dir: Vector3 = pk[0]
		# (the drop's own skin along that ray: the vertex that lies nearest it)
		var best := -2.0
		var r0 := 1.0
		for qi in range(0, pts_u.size(), 1 if not wu.is_empty() else 3):
			var q := pts_u[qi]
			var dd := q - c
			var l := dd.length()
			if l < 0.0001: continue
			var k := dd.dot(dir) / l
			if k > best:
				best = k
				r0 = l
		var got: Array = at.call(dir)
		out.append([dir, float(pk[1]), r0, clampf(float(got[0]), r0 * 0.03, r0 * 0.97), float(got[2])])
	var seeds := []
	var srng := RandomNumberGenerator.new()
	srng.seed = 4242
	for attempt in 4000:
		if seeds.size() >= 72: break
		var i := srng.randi() % (W * H)
		if met[i] < 0.0: continue
		var dir := pts3[i].normalized()
		if dir.dot(SpecimenBuilder.VIEW_DIR) < -0.1: continue
		seeds.append([c + pts3[i], dir])
	return {drips = out, spray = seeds}

## (8.12) SpecFlower._smooth(g, -1.0) for a skin whose corners' points are known (`wu`, `wi`): the same normals, without
## a dictionary of every corner
static func _smooth_shared(g: Geo, wu: PackedVector3Array, wi: PackedInt32Array) -> void:
	var acc := PackedVector3Array()
	acc.resize(wu.size())
	var v := g.v
	for k in range(0, v.size(), 3):
		var a := v[k]
		var b := v[k + 1]
		var d := v[k + 2]
		var n := (b - a).cross(d - a).normalized()
		if n.dot((a + b + d) / 3.0) < 0.0: n = -n
		acc[wi[k]] += n
		acc[wi[k + 1]] += n
		acc[wi[k + 2]] += n
	var on := PackedVector3Array()
	on.resize(v.size())
	for i in v.size(): on[i] = acc[wi[i]].normalized()
	g.own_n = on

## (7.12) the drips are drawn out of small caps of the drop's skin: the skin is cut finer there (each triangle into
## sixteen; all a vertex carries is shared out along the cut — so what lies on a cut edge is just what the uncut side
## has there, and no crack opens between them)
static func _refine(g: Geo, c: Vector3, caps: Array) -> void:
	var ld := PackedVector3Array()
	var lc := PackedFloat32Array()
	for cp: Array in caps:
		ld.append(cp[0])
		lc.append(cos(float(cp[1]) + 0.05))
	# (a, ab, ca) (ab, b, bc) (ca, bc, c) (ab, bc, ca): a pair of the same number is the corner itself
	var P0 := PackedInt32Array([0, 0, 2, 0, 1, 1, 2, 1, 2, 0, 1, 2])
	var P1 := PackedInt32Array([0, 1, 0, 1, 1, 2, 0, 2, 2, 1, 2, 0])
	for level in 2:
		var v := g.v
		var on := g.own_n
		var orp := g.rp
		var oc := g.col
		var n := v.size()
		var nv := PackedVector3Array()
		var nn := PackedVector3Array()
		var nr := PackedVector3Array()
		var nc := PackedColorArray()
		nv.resize(n * 4)
		nn.resize(n * 4)
		nr.resize(n * 4)
		nc.resize(n * 4)
		var w := 0
		for k in range(0, n, 3):
			var mid := ((v[k] + v[k + 1] + v[k + 2]) / 3.0 - c).normalized()
			var fine := false
			for li in ld.size():
				if mid.dot(ld[li]) > lc[li]: fine = true
			if not fine:
				for q in 3:
					nv[w + q] = v[k + q]
					nn[w + q] = on[k + q]
					nr[w + q] = orp[k + q]
					nc[w + q] = oc[k + q]
				w += 3
				continue
			for pi in 12:
				var i0 := k + P0[pi]
				var i1 := k + P1[pi]
				nv[w] = (v[i0] + v[i1]) * 0.5
				nn[w] = (on[i0] + on[i1]).normalized()
				nr[w] = (orp[i0] + orp[i1]) * 0.5
				nc[w] = oc[i0].lerp(oc[i1], 0.5)
				w += 1
		nv.resize(w)
		nn.resize(w)
		nr.resize(w)
		nc.resize(w)
		g.v = nv
		g.own_n = nn
		g.rp = nr
		g.col = nc

## the models whose wings beat (fungi_model.gdshader `flap`): [the hinge line (x along the body, the wings' height, how far
## off the middle they start), what stays behind it (flap_tail; 99: nothing)]. Spread scans only: the others' wings
## lie folded along the body
const WINGS := {moth_tiger = [Vector3(0.0, 0.03, 0.05), Vector2(99.0, 0.0)], moth_sphinx = [Vector3(-0.1, 0.03, 0.05), Vector2(99.0, 0.0)],
	moth_morpho = [Vector3(0.0, 0.02, 0.05), Vector2(99.0, 0.0)], moth_luna = [Vector3(0.0, 0.01, 0.05), Vector2(99.0, 0.0)],
	moth_silk = [Vector3(0.0, 0.04, 0.05), Vector2(99.0, 0.0)], wasp_carpenter = [Vector3(0.0, 0.1, 0.06), Vector2(99.0, 0.0)],
	dragonfly_demoiselle = [Vector3(-0.165, 0.1, 0.035), Vector2(-0.06, 1.5)]}

## the amber melting off the skull (the triceratops's amber drop). It stands still: the resin set, the insects all but
## still. `wake()` starts its clock (`tau`, seconds); everything is a number of that clock, so that run back it all
## comes back — and it is run back: time, let go, is pulled in again.
##   it warms and runs (`heat`); its skin sinks onto the skull from the top down (`wrap`) and lies on the bone as a
##   thick coat that thins till the bone comes up through it — horns and frill first; what has not come down hangs
##   under the skull as a bag; drips are drawn out of it (`drips`: a thread, a bead at its end, that parts and falls —
##   `bead(k)` is where; all of it amber.gdshader's, the numbers given it here);
##   the skull, still coated below, lifts its head — and shakes the resin off like a wet beast (`shook` twice: what
##   is left of the coat goes, drops fly — the spray here, the drops on the card's glass in CardAmber); bare and wet,
##   it throws its head up and calls (`called`), looks about;
##   then time is pulled back (`rising`), REWIND times faster, and the drop is whole and set again (`set_again`).
## `knock()`: a rap on the amber — a flash in it
class Thaw extends Node3D:
	signal thawed
	signal shook(k: int)
	signal called
	signal rising
	signal set_again
	# (8.12, «ритм»: the slow start was longer than the climax — the melt is quicker now, the head stands longer)
	const T_WRAP := Vector2(0.35, 2.0)     # (amber.gdshader's MT_T0, MT_T: the same numbers)
	const T_LIFT := 2.6       # it lifts its head
	const T_SHAKE := 3.0
	const SHAKE := 1.0
	const T_CALL := 4.1
	const T_BACK := 8.0
	const REWIND := 3.3
	var amber: ShaderMaterial
	var drop: MeshInstance3D
	var drift: Drifters
	var lamp: OmniLight3D
	var spray: ShaderMaterial
	var ghost: Ghost            # its head of light (_light_head)
	var _ghost_at := -1         # (its place in parts)
	var bone_mats := []
	var parts := []         # [node, its transform at rest]: the skull and what is on it
	var c := Vector3.ZERO
	var size := 1.0
	var half := 1.0
	var sd := 0.0               # the resin's own seed (amber.gdshader `seed`)
	var drips := []             # [ray, cap's half angle, the drop's skin along it, the bone's, pool, starts, parts, size, hangs, a second one's time]
	var down := Vector3.DOWN    # the world's down, in the stone's space
	var dn := Vector3.DOWN      # … and in the drop's own (it goes with the skull)
	var base_k := 0.3
	var flow_k := 0.6
	var tau := 0.0
	var dir := 0                # 0 set, 1 time runs, -1 it is pulled back
	var hold := -1.0            # (a test key, `amber_hold=S`: the clock stands at S)
	var heat := 0.0
	var wrap := 0.0
	var film := 1.0
	var flash := 0.0
	func _ready() -> void:
		for ar in OS.get_cmdline_user_args():
			if ar.begins_with("amber_hold="): hold = float(ar.get_slice("=", 1))
	func wake() -> bool:
		if dir != 0: return false
		dir = 1
		tau = 0.0
		thawed.emit()
		return true
	func knock() -> void:
		flash = 1.0
	func liquid() -> bool:
		return dir != 0
	static func _seg(t: float, ab: Vector2) -> float:
		return clampf((t - ab.x) / (ab.y - ab.x), 0.0, 1.0)
	## where the skin is along a ray from the middle, in the drop's own space (amber.gdshader's melt_body: the same numbers)
	func body_at(dv: Vector3, r0: float, re: float, pool: float) -> Vector3:
		var up := -dn
		var du := dv.dot(up)
		var hn := clampf(du * r0 / half * 0.5 + 0.5, 0.0, 1.0)
		var hz := dv - up * du
		var ang := atan2(hz.z, hz.x)
		var polar := smoothstep(0.0, 0.35, hz.length())
		var lag := lerpf(0.5, 0.5 + 0.5 * sin(ang * 3.0 + sd) * sin(ang * 5.0 + hn * 4.0 + sd * 1.7), polar)
		var a := (1.0 - hn) * 0.6 + lag * 0.12
		var sig := smoothstep(a, a + 0.28, wrap)
		var age := tau - (T_WRAP.x + (a + 0.28) * (T_WRAP.y - T_WRAP.x))
		var run := lerpf(0.3, pow(0.5 + 0.5 * sin(ang * 9.0 + sd * 3.0 + sin(hn * 7.0 + sd) * 0.9), 2.0), polar)
		var left := clampf(1.0 - maxf(age, 0.0) / lerpf(1.4, 2.5, run), 0.0, 1.0) * film
		var coat := size * lerpf(-0.075, 0.05 + 0.02 * run, smoothstep(0.0, 0.5, left)) - re * 0.75 * pool * (1.0 - smoothstep(0.0, 0.35, left))
		var gap := (r0 - re) * (1.0 - sig) + coat * sig
		var sw := (0.25 * heat + 0.75 * wrap) * (1.0 - sig) * (1.0 - hn)
		return c + dv * (re + gap) + (hz * 0.06 + dn * 0.15) * size * sw
	## drip k's bead (amber.gdshader's melt_pos: the same numbers): [its middle (in the drop's own space), its radius,
	## 0 not begun · 1 hanging · 2 parted and falling · 3 gone]
	func bead(k: int) -> Array:
		var d: Array = drips[k]
		var t0 := float(d[5])
		var tp := float(d[6])
		var m := float(d[7])
		if float(d[9]) > 0.0 and tau > tp + 0.95:
			t0 = tp + 0.95
			tp = t0 + float(d[9])
			m *= 0.62
		var x := (tau - t0) / (tp - t0)
		var dtf := maxf(tau - tp, 0.0)
		var xc := clampf(x, 0.0, 1.0)
		var rb := m * size * 0.105 * (0.45 + 0.55 * smoothstep(0.0, 1.0, xc))
		var lm := float(d[8]) * size
		var snap := smoothstep(0.0, 0.2, dtf)
		var yb := lm * (0.12 * xc + 0.88 * xc * xc * xc) + lm * 2.76 / (tp - t0) * dtf + 8.0 * size * dtf * dtf
		var yf := size * 0.07 * m
		var hb := rb * lerpf(2.4, 2.05, snap)
		var yt := maxf(yf + yb - hb * 0.58, yf)
		var st := 0 if x <= 0.0 else (1 if dtf <= 0.0 else (2 if dtf < 0.5 else 3))
		if film < 0.4 and st < 2: st = 3
		return [body_at(d[0], float(d[2]), float(d[3]), float(d[4])) + dn * (yt + hb * 0.6), rb, st]
	## the drip whose bead parts soonest after `t` (the first, if none will)
	func drip_for(t: float) -> int:
		var best := 0
		var at := 1e9
		for k in drips.size():
			var tp := float((drips[k] as Array)[6])
			if tp > t and tp < at:
				at = tp
				best = k
		return best
	func _process(dt: float) -> void:
		var was := tau
		if hold >= 0.0:
			if dir != 0: tau = hold
		elif dir > 0:
			tau += dt
			if was < T_SHAKE + 0.1 and tau >= T_SHAKE + 0.1: shook.emit(0)
			if was < T_SHAKE + 0.42 and tau >= T_SHAKE + 0.42: shook.emit(1)
			if was < T_CALL and tau >= T_CALL: called.emit()
			if tau >= T_BACK:
				dir = -1
				rising.emit()
		elif dir < 0:
			tau = maxf(0.0, tau - dt * REWIND)
			if tau <= 0.0:
				dir = 0
				flash = 1.0
				set_again.emit()
		flash = move_toward(flash, 0.0, dt * 1.6)
		heat = smoothstep(0.0, 0.6, tau)
		wrap = _seg(tau, T_WRAP)
		# the coat: what the shake leaves of it
		film = 1.0 - smoothstep(T_SHAKE + 0.05, T_SHAKE + 0.5, tau)
		var top := get_parent() as Node3D
		if top: down = top.global_basis.orthonormalized().inverse() * Vector3.DOWN
		# the skull: it lifts its head (still coated), shakes the resin off, throws its head up to call, looks about
		var x := (tau - T_SHAKE) / SHAKE
		var env := (1.0 - x) * (1.0 - x) * smoothstep(0.0, 0.08, x) if x > 0.0 and x < 1.0 else 0.0
		var lift := smoothstep(T_LIFT, T_SHAKE, tau) * (1.0 - smoothstep(T_SHAKE, T_SHAKE + 0.3, tau))
		var up := smoothstep(T_CALL - 0.4, T_CALL, tau) * (1.0 - smoothstep(T_CALL + 0.8, T_CALL + 1.5, tau))
		# (and while its head stands, it looks about)
		var look := smoothstep(T_CALL + 0.9, T_CALL + 1.6, tau) * (1.0 - smoothstep(T_BACK - 1.1, T_BACK - 0.2, tau))
		var sh := (tau - T_SHAKE) * TAU * 6.5
		var bas := Basis(Vector3.UP, 0.5 * env * sin(sh) + 0.26 * look * sin((tau - T_CALL - 0.9) * 1.3)) * Basis(Vector3.BACK, 0.2 * env * sin(sh + 1.2)) \
			* Basis(Vector3.RIGHT, -0.12 * lift - 0.3 * up + 0.016 * up * sin(tau * 31.0))
		var xf := Transform3D(bas, c - bas * c)
		for pr: Array in parts:
			if is_instance_valid(pr[0]): (pr[0] as Node3D).transform = xf * (pr[1] as Transform3D)
		# (the coat lies on the skull: it goes with it)
		if is_instance_valid(drop): drop.transform = xf
		if ghost and _ghost_at < 0:
			for i in parts.size():
				if parts[i][0] == ghost.mi: _ghost_at = i
		dn = bas.inverse() * down
		if amber:
			amber.set_shader_parameter("base_k", base_k + 0.3 * heat * (1.0 - 0.8 * wrap) + 0.3 * flash)
			amber.set_shader_parameter("flow_k", flow_k * (1.0 + 1.5 * heat))
			amber.set_shader_parameter("mt_heat", heat)
			amber.set_shader_parameter("mt_tau", tau)
			amber.set_shader_parameter("mt_wrap", wrap)
			amber.set_shader_parameter("mt_film", film)
			amber.set_shader_parameter("mt_down", dn)
		if lamp: lamp.light_energy = 1.2 * heat * (1.0 - 0.7 * smoothstep(T_SHAKE - 1.3, T_SHAKE + 0.5, tau)) + 0.8 * flash
		# the bone under it: wet with resin as the coat leaves it, drying slowly
		var wet := smoothstep(T_WRAP.x + 0.2, T_WRAP.y - 0.4, tau) * (1.0 - 0.7 * smoothstep(T_SHAKE + 0.5, T_BACK, tau))
		for bm: ShaderMaterial in bone_mats: bm.set_shader_parameter("resin_k", wet)
		if spray:
			spray.set_shader_parameter("t", tau - T_SHAKE - 0.08)
			spray.set_shader_parameter("down", down)
		# its head of light: kindles as the resin leaves the bone, stands through the call — thrown forward with it — and
		# fades before the resin goes home (run back, the same backwards)
		if ghost:
			var show := smoothstep(T_SHAKE + 0.3, T_CALL - 0.2, tau) * (1.0 - smoothstep(T_BACK - 0.9, T_BACK - 0.05, tau))
			var roar := smoothstep(T_CALL - 0.15, T_CALL + 0.1, tau) * (1.0 - smoothstep(T_CALL + 0.45, T_CALL + 1.0, tau))
			ghost.level = show * (1.0 + 0.5 * roar)
			if is_instance_valid(ghost.mi):
				ghost.mi.transform = xf * Transform3D(Basis.IDENTITY, ghost.axis * size * 0.12 * roar) * (parts[_ghost_at][1] as Transform3D)
			if lamp: lamp.light_energy += 1.2 * show

class Drifters extends Node3D:
	var c := Vector3.ZERO
	var ext := Vector3.ONE
	var items := []
	var t := 0.0
	var speed := 1.0
	# (7.12, «там просто по кругу крутятся модельки насекомых?») a drop that melts (Thaw): each insect is let go as the
	# skin sinks past it. One with wings that beat (WINGS) flies — darts and hovers about the skull on the eye's side,
	# then off out of sight; the rest (and a leaf, a sprig) are carried down with the resin into a drip's bead, small
	# in it, and fall with it. Every frame of it is kept (`_rec`): when time is pulled back they fly it all backwards, and are
	# held again where they were
	var thaw: Thaw
	var eye := Vector3.BACK      # towards the camera, in the stone's space
	const FREE_K := 2.1          # a flier out of the amber, beside its size in it
	var rng := RandomNumberGenerator.new()
	var _rec := []               # [tau, [for every insect: where, its turn, its own turn, its size, seen]]
	func _ready() -> void:
		rng.randomize()
	## the models that went down with the resin (not leaves)
	func crawlers() -> Array:
		var out := []
		for it: Dictionary in items:
			var bug := String(it.get("bug", ""))
			if it.get("wing") == null and bug != "" and SpecFlower.group_of(bug) != "moth": out.append(bug)
		return out
	func _home(it: Dictionary) -> Vector3:
		var a := float(it.ph) + t * float(it.sp)
		var e: Vector3 = it.e
		return c + Vector3(cos(a) * ext.x * e.x, e.y * ext.y + sin(t * 0.13 + float(it.ph)) * ext.y * 0.1, sin(a) * ext.z * e.z)
	## how far the skin has sunk (Thaw.wrap) when this one comes loose: the higher in the drop, the sooner
	func _lets_go(it: Dictionary) -> float:
		return 0.22 + 0.45 * (1.0 - clampf((it.e as Vector3).y + 0.5, 0.0, 1.0))
	func _process(dt: float) -> void:
		if thaw == null or thaw.dir == 0:
			if not _rec.is_empty():
				# set again: every one as it was held
				_rec.clear()
				for it: Dictionary in items:
					it.st = 0
					(it.node as Node3D).visible = true
					(it.node as Node3D).basis = Basis.IDENTITY
					(it.inner as Node3D).scale = it.sc
					if it.wing: (it.wing as ShaderMaterial).set_shader_parameter("flap", 0.0)
			t += dt * speed
			for it: Dictionary in items:
				(it.node as Node3D).position = _home(it)
				(it.inner as Node3D).rotation += (it.spin as Vector3) * dt * speed
			return
		for it: Dictionary in items:
			if it.wing and int(it.st) != 0:
				it.fph = float(it.fph) + dt * TAU * (13.0 if String(it.bug).begins_with("moth") else 24.0)
				(it.wing as ShaderMaterial).set_shader_parameter("flap", 0.9)
				(it.wing as ShaderMaterial).set_shader_parameter("flap_ph", fmod(float(it.fph), TAU * 100.0))
		if thaw.dir < 0:
			# time pulled back: what they did, backwards
			while _rec.size() > 1 and float(_rec[_rec.size() - 1][0]) > thaw.tau: _rec.pop_back()
			if _rec.is_empty(): return
			var fr: Array = _rec[_rec.size() - 1][1]
			for i in items.size():
				var q: Array = fr[i]
				var node: Node3D = items[i].node
				node.position = q[0]
				node.basis = q[1]
				(items[i].inner as Node3D).quaternion = q[2]
				(items[i].inner as Node3D).scale = q[3]
				node.visible = q[4]
			return
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam: eye = (global_transform.affine_inverse() * cam.global_position - c).normalized()
		var shot := []
		for it: Dictionary in items:
			var node: Node3D = it.node
			var inner: Node3D = it.inner
			var st := int(it.st)
			match st:
				0:
					it.p = _home(it)
					if thaw.wrap > _lets_go(it):
						it.q = 0.0
						it.life = 0.0
						it.hop = 0.0
						it.v = Vector3.ZERO
						it.from = it.p
						it.big = 1.0
						it.st = 1 if it.wing else 4
						# (carried down: into the bead that parts soonest of those it can still reach)
						it.drip = thaw.drip_for(thaw.tau + 0.9)
				1, 2:
					# on the wing: darts and hovers (1), then away (2)
					it.life = float(it.life) + dt
					it.hop = float(it.hop) - dt
					var sp := 3.2
					if st == 1:
						if float(it.hop) <= 0.0:
							var d := (eye * 0.9 + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 1.0), rng.randf_range(-1.0, 1.0))).normalized()
							it.tgt = c + d * ext * rng.randf_range(1.1, 1.8)
							it.hop = rng.randf_range(0.35, 1.0)
						if float(it.life) > 2.6 + float(it.ph) * 0.4:
							it.tgt = c + Vector3(1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(0.5, 1.2), rng.randf_range(-0.2, 0.6)).normalized() * ext.length() * 4.5
							it.st = 2
					else:
						sp = 5.0
						if (it.p as Vector3).distance_to(it.tgt) < ext.length() * 0.5:
							node.visible = false
							it.st = 5
					var want: Vector3 = ((it.tgt as Vector3) - (it.p as Vector3)) * sp
					var top := ext.length() * (4.0 if st == 2 else 2.4)
					if want.length() > top: want = want.normalized() * top
					it.v = (it.v as Vector3).lerp(want, minf(1.0, dt * 5.0))
					it.p = (it.p as Vector3) + (it.v as Vector3) * dt + Vector3(0, sin(float(it.fph) * 0.5) * 0.004, 0) * ext.y
					var vv: Vector3 = it.v
					if vv.length() > 0.02 * ext.length():
						var fx := vv.normalized()
						var fz := fx.cross(Vector3.UP)
						if fz.length() > 0.05:
							fz = fz.normalized()
							node.basis = node.basis.slerp(Basis(fx, fz.cross(fx), fz).orthonormalized(), minf(1.0, dt * 8.0))
					inner.quaternion = inner.quaternion.slerp(Quaternion.IDENTITY, minf(1.0, dt * 6.0))
					it.big = move_toward(float(it.big), FREE_K, dt * 1.6)
					inner.scale = (it.sc as Vector3) * float(it.big)
				4:
					# carried down with the resin: into a drip's bead, small in it, and down with it
					it.q = minf(1.0, float(it.q) + dt / 1.2)
					var bd: Array = thaw.bead(int(it.get("drip", 0)))
					var e := smoothstep(0.0, 1.0, float(it.q))
					it.p = (it.from as Vector3).lerp(thaw.drop.transform * (bd[0] as Vector3), e)
					inner.rotation += (it.spin as Vector3) * dt * 5.0
					inner.scale = (it.sc as Vector3) * lerpf(1.0, clampf(float(bd[1]) * 1.5 / maxf((it.sc as Vector3).x, 0.0001), 0.2, 1.0), e)
					if int(bd[2]) == 3:
						node.visible = false
						it.st = 5
			node.position = it.p
			shot.append([node.position, node.basis, inner.quaternion, inner.scale, node.visible])
		_rec.append([thaw.tau, shot])

# ---------------------------------------------------------------- every beast

## a head that does not sit right fitted nose to nose: its size, and how far back along the skull (in skull lengths)
const GHOST_FIT := {musk_ox = [1.2, 0.14], lion = [1.0, 0.0], alligator = [0.95, 0.06]}
# (12.12) the lion's and the bear's heads (Google Poly) face the other way to Quaternius': turned round at load. Both
# skulls' noses are at +Z, like the rest (the fangs there, the crown and flowers on the back — the user, by their
# fangs; an earlier «fix» fitting them along -Z was wrong, for each in turn)
# (12.12, the user's frame of the den: the bear's head looked back — its ears over the muzzle. Its model faces +Z as
# it is; only the lion's needs turning (with it, its mane is behind its face))
# (12.12, «the lion still looks the wrong way»: plotted from the side, fitted on its skull, the turned lion's muzzle was
# at the back of the skull. Neither head needs turning — both face +Z, like the skulls)
const GHOST_TURN := []
## (14.12) skulls scanned with their jaws open (the alligator's): the ghost's head is laid along the upper jaw (its tip
## was in the gap between the jaws, its snout sticking out of the mouth) and its own lower jaw opened as wide —
## marked at the seam of its mouth (as ghost_mesh), turned by the shader's jaw_a about its hinge
const GHOST_GAPE := ["alligator"]
const GHOST_BACK := []

## the beast's ghost: every ten seconds the living head forms over the skull out of cold light — from the neck to the
## nose — its eyes kindling in the sockets, holds a breath, and dissolves away into sparks (a low-poly head cut by
## prototype/tools/skull/ghost_prep.py, fitted nose to nose, a little bigger than the bone)
## (26.11) `led`: the ghost is the face of another legend of this beast (the wolf's moon) - that legend shows and
## hides it (Ghost.level), in its colour `tint`; it brings no eyes, sparks or callout of its own. Returns the Ghost
static func _ghost(root: Node3D, sk: Dictionary, r: Rng32, bones: Array, surf: SpecSurf, led := false, tint := Color.BLACK, big := 1.0, fill := 0.0) -> Ghost:
	var fit := _ghost_fit(sk, bones, big)
	if fit.is_empty(): return null
	root.set_meta("dark", true)
	var g: Geo = fit.g
	var uv: PackedVector2Array = fit.uv
	var axis: Vector3 = fit.axis
	var tip: Vector3 = fit.tip
	var hi: float = fit.hi
	var lo: float = fit.lo
	var bb: AABB = fit.bb
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = g.v
	arr[Mesh.ARRAY_NORMAL] = g.normals()
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = g.idx
	var gh := _ghost_rest(root, sk, r, surf, led, tint, fill, arr, axis, tip, hi - lo, bb)
	# (14.12) a skull with its jaws open: the ghost's open as wide
	if gh and fit.has("gape"):
		gh.mat.set_shader_parameter("jaw_a", float(fit.gape))
		gh.mat.set_shader_parameter("jaw_hinge", fit.hinge)
	return gh

## the ghost's head (a low-poly head cut by ghost_prep.py) fitted to the skull: nose to nose, along its axis, the
## right way up, a little bigger than the bone (`big` more). {g, uv, axis, tip, lo, hi, bb}; empty if this beast has none
static func _ghost_fit(sk: Dictionary, bones: Array, big := 1.0) -> Dictionary:
	var path := GHOST_DIR + String(sk.beast) + ".json"
	if not ResourceLoader.exists(path): return {}
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var fv: Array = d.v
	var ff: Array = d.f
	var fu: Array = d.get("u", [])
	var g := Geo.new()
	g.v.resize(fv.size() / 3)
	for i in g.v.size(): g.v[i] = Vector3(float(fv[i * 3]), float(fv[i * 3 + 1]), float(fv[i * 3 + 2]))
	# (12.12, the user: the lion's and the bear's heads (Google Poly, poly.pizza) sat back to front — muzzle over the crown
	# of flowers, which grows on the back of the head; their models face the other way to Quaternius': turned round)
	if String(sk.beast) in GHOST_TURN:
		for i in g.v.size(): g.v[i] = Vector3(-g.v[i].x, g.v[i].y, -g.v[i].z)
	for x in ff: g.idx.append(int(x))
	var uv := PackedVector2Array()
	var gape := String(sk.beast) in GHOST_GAPE
	var mb := g.aabb()
	var gap_y := 0.0
	var hinge_m := Vector3.ZERO
	if gape:
		var bins := PackedInt32Array()
		bins.resize(24)
		for p in g.v:
			if p.z > mb.position.z + mb.size.z * 0.55: bins[clampi(int((p.y - mb.position.y) / mb.size.y * 24.0), 0, 23)] += 1
		var best := 12
		for bi in range(5, 19):
			if bins[bi] < bins[best]: best = bi
		gap_y = mb.position.y + (float(best) + 0.5) / 24.0 * mb.size.y
		hinge_m = Vector3(0.0, gap_y, mb.position.z + mb.size.z * 0.4)
	for i in g.v.size():
		var low := 1.0 if gape and g.v[i].z > hinge_m.z - mb.size.z * 0.05 and g.v[i].y < gap_y else 0.0
		uv.append(Vector2(float(fu[i]) if i < fu.size() else 1.0, low))
	# the skull's own axis, back of the head to the nose: forward, or down for one hung face-on on a wall
	var lm: Dictionary = SpecSkull.body(String(sk.beast)).get("lm", {})
	var axis := Vector3.FORWARD if String(sk.beast) in GHOST_BACK else Vector3.BACK
	var bb: AABB = (bones[0] as Geo).aabb()
	for b: Geo in bones: bb = bb.merge(b.aabb())
	if lm.get("mount", false) and lm.has("eye_front"):
		# (hung face-on: its nose is the point of its midline furthest below the eyes)
		var e := SpecSkull.lm_v(lm, "eye_front")
		e.x = 0.0
		var far := 0.0
		for p in (bones[0] as Geo).v:
			if absf(p.x) < bb.size.x * 0.08 and p.y < e.y and p.distance_to(e) > far:
				far = p.distance_to(e)
				axis = (p - e).normalized()
	var lo := INF
	var hi := -INF
	for b: Geo in bones:
		for p in b.v:
			lo = minf(lo, p.dot(axis))
			hi = maxf(hi, p.dot(axis))
	var tip := Vector3.ZERO
	var tn := 0
	for b: Geo in bones:
		for p in b.v:
			if p.dot(axis) > hi - (hi - lo) * 0.05:
				tip += p
				tn += 1
	tip /= maxf(1.0, tn)
	var gape_a := 0.0
	if gape:
		# the upper jaw's tip and the lower's: the front points above and below their middle
		var front := []
		for b: Geo in bones:
			for p in b.v:
				if p.dot(axis) > hi - (hi - lo) * 0.1: front.append(p)
		var ys := front.map(func(p: Vector3) -> float: return p.y)
		ys.sort()
		var mid := float(ys[ys.size() / 2]) if ys.size() else tip.y
		var up_t := Vector3.ZERO
		var lo_t := Vector3.ZERO
		var nu := 0
		var nl := 0
		for p: Vector3 in front:
			if p.y >= mid:
				up_t += p
				nu += 1
			else:
				lo_t += p
				nl += 1
		if nu > 0 and nl > 0:
			up_t /= nu
			lo_t /= nl
			# the back of the skull: its hindmost tenth
			var back := Vector3.ZERO
			var nb := 0
			for b: Geo in bones:
				for p in b.v:
					if p.dot(axis) < lo + (hi - lo) * 0.1:
						back += p
						nb += 1
			back /= maxf(1.0, nb)
			gape_a = absf((up_t - back).angle_to(lo_t - back))
			axis = (up_t - back).normalized()
			# its length and nose along that line: the farthest of the bone along it
			lo = INF
			hi = -INF
			for b: Geo in bones:
				for p in b.v:
					lo = minf(lo, p.dot(axis))
					hi = maxf(hi, p.dot(axis))
			tip = Vector3.ZERO
			tn = 0
			for b: Geo in bones:
				for p in b.v:
					if p.dot(axis) > hi - (hi - lo) * 0.04:
						tip += p
						tn += 1
			tip /= maxf(1.0, tn)
	# the ghost's nose and length (its axis is +Z), fitted nose to nose, a little bigger than the bone
	var hb := g.aabb()
	var gt := Vector3.ZERO
	var gn := 0
	for p in g.v:
		if p.z > hb.end.z - hb.size.z * 0.05:
			gt += p
			gn += 1
	gt /= maxf(1.0, gn)
	# (`big`: the deer's — its skull hangs face-on, and a head its own size was hidden in the bone but for the ears)
	var fit: Array = GHOST_FIT.get(String(sk.beast), [1.0, 0.0])
	var k := (hi - lo) * 1.1 * big * float(fit[0]) / maxf(0.001, hb.size.z)
	var R := Basis(SpecUtil.quat_to(Vector3.BACK, axis))
	# (2.12) and the right way up: the turn above only lays the head along the skull, any way round it — the musk ox's
	# came out upside down. The top of the head is the side the eyes are on
	if lm.has("eye_front"):
		var ey := SpecSkull.lm_v(lm, "eye_front")
		ey.x = 0.0
		var cb := (bones[0] as Geo).aabb().get_center()
		cb.x = 0.0
		var up_side := (ey - cb) - axis * (ey - cb).dot(axis)
		if up_side.length() > bb.size.length() * 0.02 and (R * Vector3.UP).dot(up_side) < 0.0:
			R = Basis(axis, PI) * R
			print("GHOST turned the right way up: ", sk.beast)
	# (14.12) the alligator's: its own head's brow slopes down to its nose — turned up a little more, onto the snout
	if gape:
		var side := axis.cross(Vector3.UP).normalized()
		if side.length() > 0.5: R = Basis(side, 0.3) * R
	# (and lifted onto the upper jaw: turned about its nose, its head sank into the open mouth)
	var lift := Vector3.UP * (hi - lo) * 0.15 if gape else Vector3.ZERO
	for i in g.v.size():
		g.v[i] = tip + lift + axis * (hi - lo) * (0.04 - float(fit[1])) + R * ((g.v[i] - gt) * k)
	# (a check: GHOST_DUMP=1 writes the skull's points and the fitted head's to user://ghostfit_<beast>.json)
	if OS.get_environment("GHOST_DUMP") != "":
		var sp := []
		for bn: Geo in bones:
			for p in bn.v: sp.append([p.x, p.y, p.z])
		var gp := []
		for p in g.v: gp.append([p.x, p.y, p.z])
		var lmd := {}
		for key: String in lm: lmd[key] = lm[key]
		var fa := FileAccess.open("user://ghostfit_%s.json" % String(sk.beast), FileAccess.WRITE)
		fa.store_string(JSON.stringify({skull = sp, ghost = gp, gf = Array(g.idx), lm = lmd, axis = [axis.x, axis.y, axis.z]}))
	var fit_r := {g = g, uv = uv, axis = axis, tip = tip, lo = lo, hi = hi, bb = bb}
	if gape:
		fit_r.gape = gape_a
		fit_r.hinge = tip + lift + axis * (hi - lo) * (0.04 - float(fit[1])) + R * ((hinge_m - gt) * k)
	return fit_r

static func _ghost_rest(root: Node3D, sk: Dictionary, r: Rng32, surf: SpecSurf, led: bool, tint: Color, fill: float, arr: Array, axis: Vector3, tip: Vector3, length: float, bb: AABB) -> Ghost:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = GHOST
	var cols := [Color(0.4, 0.9, 1.0), Color(0.45, 1.0, 0.6), Color(1.0, 0.78, 0.35), Color(0.7, 0.5, 1.0)]
	var col: Color = cols[int(r.next() * cols.size())]
	if led: col = tint
	m.set_shader_parameter("col", Vector3(col.r, col.g, col.b))
	m.set_shader_parameter("seed", r.next() * 50.0)
	m.set_shader_parameter("fill", fill)
	m.render_priority = 5
	mi.material_override = m
	# (not part of the find's box: the studio frames the skull, the ghost may reach past it)
	root.add_child(mi)
	var gh := Ghost.new()
	gh.mat = m
	gh.mi = mi
	gh.axis = axis
	gh.nose = tip
	gh.length = length
	gh.t = 0.0   # (it forms as the card opens)
	gh.led = led
	for sx: float in [-1.0, 1.0]:
		# (a led ghost has no eyes of its own — but the deer's, whose face is seen head-on: `fill`)
		if led and fill <= 0.0: break
		var e := SpecSkullFx.eye(surf, sx, sk)
		if e.is_empty(): continue
		var em := _glow_mat(col.lerp(Color.WHITE, 0.3), 0.0, r.next() * 9.0)
		_quad(root, float(e.r) * 3.0, em, (e.deep as Vector3).lerp(e.front, 0.7))
		gh.eyes.append(em)
		gh.eye_pts.append([(e.deep as Vector3).lerp(e.front, 0.7), e.front, e.deep, float(e.r)])
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = bb.size.length() * 1.5
	l.position = bb.get_center() + Vector3(0, bb.size.y * 0.3, bb.size.z * 0.3)
	root.add_child(l)
	gh.light = l
	root.add_child(gh)
	if led: return gh
	SpecSkullFx._fireflies(root, r, bb.get_center() + Vector3(0, bb.size.y * 0.2, 0), bb.size.length() * 0.3, 18, 0.03, false, col, bb.size.y * 1.2)
	(sk.marks as Array).append(["fx", bb.get_center() + Vector3(0, bb.size.y * 0.45, bb.size.z * 0.2), Vector3.BACK])
	return gh

class Ghost extends Node:
	var mat: ShaderMaterial
	var light: OmniLight3D
	var eyes := []
	var t := 0.0
	var led := false      # shown by another legend (level), not by its own clock
	var level := 0.0
	var mi: MeshInstance3D
	var axis := Vector3.BACK      # the skull's, back of the head to the nose
	var nose := Vector3.ZERO
	var length := 1.0
	var snap := false     # led, and at once: no easing in and out (the bull's, seen by flashes)
	var eye_k := -1.0     # led: its eyes on their own (>= 0), not with the head
	var eye_pts := []    # (12.12) its eyes' places on the skull: [point, socket's mouth, its depth, radius]
	var _shown := 0.0
	func _process(dt: float) -> void:
		t += dt
		var ph := fmod(t, 10.0)
		# forms (0–1.8 s), holds, breathing (to 5.5), dissolves (5.5–7.3), gone (to 10)
		var s := smoothstep(0.0, 1.8, ph) * (1.0 - smoothstep(5.5, 7.3, ph))
		if led:
			# (it forms quicker than it goes)
			_shown = move_toward(_shown, level, dt * (1.1 if level > _shown else 0.55))
			if snap: _shown = level
			s = _shown
		var breath := 1.0 + 0.08 * sin(t * 2.2) * s
		mat.set_shader_parameter("show", s * breath)
		light.light_energy = s * 1.4
		# (15.12, lighter) at 0 its shell draws nothing (no facet past the threshold) and its light adds nothing: hidden
		# then, not drawn for nothing — the lurker's head of light is out only on a tap. (Not a shell that carries
		# something of its own: the den's steam rides on it.)
		var on := s > 0.0
		if light and light.visible != on: light.visible = on
		if mi and mi.get_child_count() == 0 and mi.visible != on: mi.visible = on
		for em: ShaderMaterial in eyes: em.set_shader_parameter("power", ((eye_k if eye_k >= 0.0 else smoothstep(0.6, 1.0, _shown)) if led else smoothstep(1.2, 2.2, ph) * (1.0 - smoothstep(5.0, 6.0, ph))) * 2.4)
