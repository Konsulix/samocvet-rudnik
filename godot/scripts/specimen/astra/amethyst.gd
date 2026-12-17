## Astra's amethyst (GPT-6.3 Astra, branch astra: scripts/astra/amethyst.gd), ported as it is — her broken agate lip,
## her habits (fan, twins, cathedral, sceptre), her prisms, their contact shading, her druse in patches — but not her
## companions (pyrite, snow roses, the spirit quartz) nor her garden: on her stone grows our genes' life instead.
## Everything in her units, under one transform to ours (`xf`). (17.12, after the crescent: a port by understanding
## lost what made hers good — the faceted meshes, her shaders, the shading by contact — so this one is line by line)
extends RefCounted

const Batch := preload("res://scripts/specimen/astra/batch.gd")
const Quartz := preload("res://scripts/specimen/astra/quartz.gd")
const Agate := preload("res://scripts/specimen/astra/agate.gd")

enum Habit { FAN, TWINS, CATHEDRAL, SCEPTRE, FLOATER }
enum Zone { VIOLET, AMETRINE, AURORA, PHANTOM, RUTILE }

var rng := RandomNumberGenerator.new()
var buds := RandomNumberGenerator.new()
var stone: Agate
var clear := Batch.new()
var glass := Batch.new()
var shards := Batch.new()
var habit := Habit.FAN
var zone := Zone.VIOLET
var grape := 0.5
var mirror := 1.0
var ends := PackedInt32Array()
var source := PackedVector3Array()
var spine := PackedVector3Array()
var radii := PackedFloat32Array()
## where her callouts would be (her units): id -> [point, normal]
var marks := {}
## the meshes made: stone, glass, shards (MeshInstance3D, under root)
var stone_mi: MeshInstance3D
var glass_mi: MeshInstance3D
var shards_mi: MeshInstance3D
## the leader prism (her units): foot, shaft, height, radius — where our genes inside it are called out
var lead_info := {}
## (17.12) more prisms than the first one let light through (a floater's second end)
var glass_first := 1
## (17.12, playtest: her big clear prisms read as a plastic bottle in our studio) only the leader of glass, the rest
## her solid prisms (shards) — deep violet with their growth bands, as her finds looked on the phone
var glass_more := false
## (a floater's two ends: one prism turned alike, no step at the waist)
var fixed_roll := -1.0

func _f(low: float, high: float) -> float:
	return rng.randf_range(low, high)

func _badge(key: String, p: Vector3, n: Vector3) -> void:
	marks[key] = [p, n]

func make(root: Node3D, seed_v: int, hab: int, zn: int, xf: Transform3D, opts := {}) -> void:
	rng.seed = seed_v ^ 0x45ca3d25
	buds.seed = seed_v ^ 0x7d1b5472
	# her own draws first, as she made them (so a seed of hers is her very find): then our genes' habit and zone
	var a := rng.randf()
	habit = Habit.TWINS if a < 0.16 else Habit.CATHEDRAL if a < 0.33 else Habit.SCEPTRE if a < 0.44 else Habit.FAN
	a = rng.randf()
	zone = Zone.AMETRINE if a < 0.14 else Zone.AURORA if a < 0.24 else Zone.PHANTOM if a < 0.38 else Zone.RUTILE if a < 0.42 else Zone.VIOLET
	# (hab, zn: >= 0 ours; -1 hers but for what our genes pay for — a twin, a sceptre, a zone; -2 all hers)
	if hab >= 0: habit = hab
	elif hab == -1 and habit in [Habit.TWINS, Habit.SCEPTRE, Habit.CATHEDRAL]: habit = Habit.FAN   # (cathedral: our atypical)
	if zn >= 0: zone = zn
	elif zn == -1: zone = Zone.VIOLET
	grape = _f(0.0, 0.95)
	mirror = 1.0 if rng.randf() > 0.5 else -1.0
	stone = Agate.new(rng, _f(1.11, 1.34))
	# (only a leader with something in its glass — inclusions, rutile — is of glass; else every prism solid)
	var clear_lead: bool = opts.get("glass", false)
	glass_first = 1 if clear_lead else 0
	if habit == Habit.FLOATER:
		glass_first = 2 if clear_lead else 0
		_floater()
		_contacts()
	else:
		_spires()
		_contacts()
		stone.make(root, rng)
		stone_mi = root.get_child(-1) as MeshInstance3D
		_druse()
	if opts.get("druzy", false): _druzy()
	var mask := PackedVector4Array()
	var axes := PackedVector4Array()
	for i in 12:
		if i < radii.size():
			var p := source[i]
			var d := spine[i]
			mask.push_back(Vector4(p.x, p.y, p.z, radii[i]))
			axes.push_back(Vector4(d.x, d.y, d.z, 1.0 / maxf(0.0001, d.length_squared())))
		else:
			mask.push_back(Vector4.ZERO)
			axes.push_back(Vector4.ZERO)
	var mat := _stone_material("astra_amethyst")
	mat.set_shader_parameter("bases", mask)
	mat.set_shader_parameter("axes", axes)
	mat.set_shader_parameter("count", mini(12, radii.size()))
	mat.set_shader_parameter("geode", false)
	mat.set_shader_parameter("rock_map", load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
	mat.set_shader_parameter("incline", stone.tilt)
	mat.set_shader_parameter("solid_k", 0.75)   # (our studio: solid, not a bottle — SpecimenBuilder playtest 17.12)
	mat.set_shader_parameter("band_k", 1.0)
	if not shards.positions.is_empty():
		shards.finish(root, "Druse", _stone_material("druse_shards"))
		shards_mi = root.get_child(-1) as MeshInstance3D
	if not glass.positions.is_empty():
		glass.finish(root, "Quartz", mat)
		glass_mi = root.get_child(-1) as MeshInstance3D
	else:
		glass_mi = shards_mi
	for mi: MeshInstance3D in [stone_mi, shards_mi, glass_mi]:
		if mi: mi.transform = xf

## (17.12, our "floater" on her body) a crystal that grew loose in clay: no stone, both ends terminated, a couple of
## small prisms clinging at its waist
func _floater() -> void:
	var height := _f(1.7, 2.3)
	var r := _f(0.3, 0.42)
	var axis := Vector3(-mirror * _f(0.25, 0.5), 1, _f(-0.12, 0.12)).normalized()
	var waist := Vector3.ZERO
	# one prism from the waist up, then the same mirrored through the waist: one stone, both ends terminated
	var from := clear.positions.size()
	# (her prism's foot narrows to a skirt under its ring: the ring is put at the waist, the skirt hidden inside the
	# mirrored half)
	var buried := minf(0.31, r * 0.67 + 0.027)
	var skirt := r * 0.68
	_spire(waist - axis * skirt + axis * buried, axis, height * 0.5 + skirt - buried, r, true)
	var to := clear.positions.size()
	for i in range(from, to, 3):
		for j in [0, 2, 1]:
			var k: int = i + j
			var p := clear.positions[k]
			var n := clear.normals[k]
			clear.positions.push_back(p - axis * 2.0 * (p - waist).dot(axis))
			clear.normals.push_back(n - axis * 2.0 * n.dot(axis))
			clear.tints.push_back(clear.tints[k])
			clear.coords.push_back(clear.coords[k])
			for c in 4:
				clear.optical.push_back(clear.optical[4 * k + c])
				clear.rotations.push_back(clear.rotations[4 * k + c])
	ends[ends.size() - 1] = clear.positions.size()
	_badge("floater", waist + Vector3.BACK.slide(axis).normalized() * r * 0.9, Vector3.BACK)
	for i in rng.randi_range(1, 3):
		var a := _f(0, TAU)
		var out := Quartz.basis(axis, a).x
		var at := waist + axis * _f(-0.4, 0.5) + out * r * 1.02
		_spire(at, (out + axis * _f(0.2, 0.9)).normalized(), _f(0.35, 0.6), _f(0.07, 0.12))

## (17.12, our "druzy" on her body) a sugar of tiny pale points over the clear prisms' faces
func _druzy() -> void:
	var P := clear.positions   # (every prism, glass or solid)
	var N := clear.normals
	var tris := P.size() / 3
	if tris == 0: return
	var n := 0
	var tries := 0
	while n < 280 and tries < 5000:
		tries += 1
		var i := rng.randi_range(0, tris - 1) * 3
		var nn := N[i]
		if nn.y < -0.15: continue
		var u := rng.randf()
		var v := rng.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var p := P[i] + (P[i + 1] - P[i]) * u + (P[i + 2] - P[i]) * v
		var r := _f(0.008, 0.022)
		var axis := (nn + Vector3(_f(-0.4, 0.4), _f(-0.2, 0.4), _f(-0.4, 0.4))).normalized()
		Quartz.grow(shards, rng, p - axis * r * 0.8, axis, r * _f(1.6, 2.6), r, _f(0, TAU), _tint(1, 0.92, _f(0.78, 0.98)), false)
		if n == 0: _badge("druzy", p, nn)
		n += 1

func _stone_material(key: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/" + key + ".gdshader")
	mat.set_shader_parameter("veils", load("res://assets/specimen/agate/veils.png"))
	mat.set_shader_parameter("grape", grape)
	mat.set_shader_parameter("zone", zone)
	if key == "druse_shards":
		mat.set_shader_parameter("exposure", 1.0)
	return mat

func _tint(kind := 0, depth := 0.93, light := 1.0) -> Color:
	return Color(rng.randf(), kind / 8.0, depth, light)

func _spire(site: Vector3, direction: Vector3, length: float, radius: float, leader := false) -> void:
	var shaft := direction.normalized()
	var buried := minf(0.31, radius * 0.67 + 0.027)
	var start := site - shaft * buried
	length += buried
	var roll := _f(0.0, TAU)
	if fixed_roll >= 0.0: roll = fixed_roll
	var foot := start
	var h := length
	var mantle := habit == Habit.SCEPTRE and (leader or radius > 0.24 and length > 1.3)
	if mantle:
		Quartz.grow(clear, rng, start, shaft, length * 0.81, radius * 0.59, roll, _tint(1, 0.89))
		h = minf(length * 0.68, radius * 3.65)
		foot = start + shaft * (length - h)
	var skin := _tint(2 if leader else 0, _f(0.84, 1.0))
	var tip := Quartz.grow(clear, rng, foot, shaft, h, radius, roll, skin, true, mantle)
	if mantle:
		_collar(foot, shaft, radius, roll)
	ends.push_back(clear.positions.size())
	source.push_back(start)
	spine.push_back(tip - shaft * radius * 0.82 - start)
	radii.push_back(radius)
	if leader:
		var front := Vector3.BACK.slide(shaft).normalized()
		lead_info = {foot = foot, shaft = shaft, h = h, r = radius, front = front}
		var mark := foot + shaft * (h * 0.58) + front * radius * 0.91
		match habit:
			Habit.TWINS: _badge("twin", tip, shaft)
			Habit.CATHEDRAL: _badge("atypical", tip, shaft)
			Habit.SCEPTRE: _badge("scepter", foot + shaft * radius * 0.7 + front * radius * 0.9, front)
		match zone:
			Zone.AMETRINE: _badge("zoned", mark - shaft * h * 0.18, front)
			Zone.AURORA: _badge("aurora", mark + shaft * h * 0.26, front)
			Zone.PHANTOM: _badge("phantom", mark, front)
			Zone.RUTILE: _badge("rutile", mark, front)

func _collar(foot: Vector3, shaft: Vector3, radius: float, roll: float) -> void:
	var frame := Quartz.basis(shaft, roll)
	var start := buds.randf_range(0, TAU)
	for i in buds.randi_range(3, 5):
		var a := start + 0.77 * i
		var ray := frame.x * cos(a) + frame.z * sin(a)
		var r := radius * buds.randf_range(0.18, 0.34)
		var site := foot + ray * 0.43 * radius - shaft * radius * buds.randf_range(0.32, 0.85)
		var axis := (shaft + ray * buds.randf_range(0.35, 0.62)).normalized()
		var tint := Color(buds.randf(), 0, buds.randf_range(0.41, 0.77), 0.84)
		Quartz.grow(clear, buds, site, axis, radius * buds.randf_range(1.34, 2.0), r, roll, tint)

# A crowd of slender neighbours fans out over a shallow arc. With more
# space the central prism grows wider, and the lateral shoots stay low.
func _fan(height: float, breadth: float) -> void:
	var density := _f(0.0, 1.0)
	var incline := _f(-0.49, 0.65)
	var opening := _f(0.48, 1.02)
	var rise := _f(0.84, 1.18) * lerpf(1.13, 0.75, density)
	var wide := lerpf(1.31, 0.55, density)
	var width := clampf(breadth * wide, 0.207, 0.58)
	var center := mirror * incline
	var x := -center * 0.53
	var root := stone.point(x, _f(-0.2, 0.04))
	var axis := Vector3(sin(center), cos(center), _f(-0.11, 0.17))
	_spire(root, axis, height * rise, width, true)
	var shoots := roundi(1.35 + 7.5 * density)
	var slope := 0.19 * sin(stone.phase * 4.7)
	var left := clampi(roundi(shoots * (0.5 + 0.38 * center)), 1, maxi(1, shoots - 1))
	for j in shoots:
		var sign_x := -1.0 if j < left else 1.0
		var k := j + 1 if j < left else j - left + 1
		var steps := left if j < left else shoots - left
		var u := (k + _f(-0.21, 0.13)) / steps
		var bearing := center + (sign_x * opening - 0.56 * center) * u
		var stem := x + (sign_x * 0.62 - x) * u
		var site := stone.point(stem, -0.188 + _f(-0.235, 0.22) + 0.074 * u)
		var dir := Vector3(sin(bearing), cos(bearing), _f(-0.38, 0.16))
		var share := lerpf(0.38, 1.04, smoothstep(0.0, 0.76, density))
		var h := height * rise * share * _f(0.58, 1.12) * (1.0 - (0.22 + sign_x * slope) * u)
		var r := minf(0.29 * h, width * _f(0.58, 0.97))
		_spire(site, dir, h, r)
	# A shorter, receding growth keeps the group interesting from behind.
	var back := stone.point(_f(-0.2, 0.19), -0.46)
	_spire(back, Vector3(_f(-0.45, 0.45), 1, -_f(0.44, 0.89)), height * _f(0.35, 0.67), width * 0.61)

func _spires() -> void:
	var height := _f(1.91, 2.58)
	var breadth := _f(0.33, 0.52)
	var main := stone.point(-mirror * _f(0.10, 0.27), _f(-0.25, 0.04))
	var axis := Vector3(-mirror * _f(0.04, 0.37), 1.0, _f(-0.13, 0.15)).normalized()
	match habit:
		Habit.TWINS:
			var turn := _f(0.53, 0.74)
			axis = Vector3(-mirror * sin(turn), cos(turn), _f(-0.17, 0.06))
			_spire(stone.point(-0.034 * mirror, -0.07), axis, height * 0.91, breadth, true)
			_spire(stone.point(0.038 * mirror, 0.015), Vector3(mirror * cos(turn), sin(turn), 0.09),
					height * _f(0.69, 0.95), breadth * _f(0.77, 1.08))
			_spire(stone.point(0.04, -0.43), Vector3(0.09, 1, -0.33), height * 0.53, breadth * 0.60)
		Habit.CATHEDRAL:
			height *= 1.12
			breadth = _f(0.45, 0.62)
			main = stone.point(0, -0.08)
			_spire(main, axis, height, breadth, true)
			for i in 7:
				var a := TAU * (i + _f(-0.15, 0.15)) / 7.0
				var away := Vector3(cos(a), 0, sin(a))
				var foot := main + away * breadth * _f(0.74, 1.03)
				foot = stone.point(foot.x, foot.z)
				var extent := _f(0.45, 0.85) - 0.22 * maxf(0, away.z)
				_spire(foot, axis + away * _f(0.015, 0.14), extent * height, breadth * _f(0.34, 0.63))
		# Rutile needs a clear view of one tall prism.
		Habit.FAN when zone != Zone.RUTILE:
			_fan(height, breadth)
		_:
			_spire(main, axis, height, breadth, true)
			_spire(stone.point(mirror * 0.29, -0.12), Vector3(mirror * _f(0.27, 0.82), 1, _f(-0.22, 0.26)),
					height * _f(0.56, 0.91), breadth * _f(0.66, 1.03))
			_spire(stone.point(-0.48 * mirror, 0.03), Vector3(-mirror * _f(0.69, 1.58), 1, 0.3),
					height * _f(0.36, 0.60), _f(0.18, 0.29))
			_spire(stone.point(mirror * 0.14, -0.46), Vector3(mirror * _f(-0.2, 0.3), 1, -0.5),
					height * _f(0.39, 0.72), breadth * 0.65)
	var count := rng.randi_range(5, 9)
	for i in count:
		var a := (i + _f(-0.31, 0.31)) * TAU / count
		var root := stone.rim(a, _f(0.31, 0.60))
		var d := Vector3(cos(a), _f(0.80, 1.69), sin(a))
		var size := _f(0.42, 0.98) * (1.0 - 0.23 * maxf(0, sin(a)))
		_spire(root, d, size, size * _f(0.16, 0.31))

func exposure(p: Vector3, n: Vector3, ignore: int = -1) -> float:
	var shade := 0.0
	for i in radii.size():
		if ignore == i:
			continue
		var v := p - source[i]
		var s := spine[i]
		var delta := s * clampf(s.dot(v) / s.length_squared(), 0.0, 1.0) - v
		var radius := radii[i]
		var width := 0.13 + radius * 0.75
		if delta.length_squared() > (radius + width) * (radius + width):
			continue
		var dist := delta.length()
		var falloff := 1.0 - smoothstep(radius * 0.72, radius + width, dist)
		var toward := maxf(0.0, n.dot(delta) / maxf(0.001, dist))
		shade += falloff * (0.84 + 1.75 * toward)
	return 0.22 + 0.78 / (1.0 + shade)

func _contacts() -> void:
	var owner := 0
	var colors := clear.tints
	for i in clear.positions.size():
		if i >= ends[owner]:
			owner += 1
		colors[i].a *= exposure(clear.positions[i], clear.normals[i], owner)
	clear.tints = colors
	# Only the largest cells transmit light. Keep the opaque carpet and
	# secondary prisms in the depth buffer, with one surface for clear quartz.
	var start := 0
	var translucent := 0
	for i in ends.size():
		var last := ends[i]
		var target := shards
		if i < glass_first or (glass_more and radii[i] > 0.206 and spine[i].length() > 0.91 and translucent < 5):
			target = glass
			translucent += 1
			for j in range(start, last):
				clear.coords[j].x += 2.0 * i
		target.positions.append_array(clear.positions.slice(start, last))
		target.normals.append_array(clear.normals.slice(start, last))
		target.tints.append_array(clear.tints.slice(start, last))
		target.coords.append_array(clear.coords.slice(start, last))
		target.optical.append_array(clear.optical.slice(4 * start, 4 * last))
		target.rotations.append_array(clear.rotations.slice(4 * start, 4 * last))
		start = last

## her druse in patches over the stone's top and a fine scatter between (her _druse, without the garden's and the
## companions' room: our genes' life grows round it afterwards)
func _druse() -> void:
	var patches := rng.randi_range(4, 7)
	for i in patches:
		var sector := (i + rng.randf()) * TAU / patches
		var scale := _f(0.68, 1.26)
		for j in rng.randi_range(17, 36):
			var a := sector + rng.randfn(0, 0.32)
			var root := stone.surface(a, _f(0.51, 0.91))
			var r := scale * _f(0.031, 0.105)
			var axis := Vector3(cos(a) * _f(0, 1.15), 1, sin(a) * _f(0, 1.15)).normalized()
			var length := _f(2.4, 4.9) * r
			Quartz.grow(shards, rng, root - axis * (r + 0.055), axis, length + 0.066, r, _f(0, TAU),
					_tint(0, _f(0.38, 1.0), _f(0.76, 0.98) * exposure(root + axis * length * 0.6, axis)), false)
	for i in 230:
		var a := _f(0, TAU)
		var r := _f(0.018, 0.055)
		var root := stone.surface(a, _f(0.60, 0.94))
		var axis := Vector3(0.57 * cos(a), 1, 0.57 * sin(a)).normalized()
		Quartz.grow(shards, rng, root - axis * 0.076, axis, 0.09 + 2.0 * r, r, _f(0, TAU),
				_tint(1, 0.92, _f(0.6, 0.97) * exposure(root, axis)), false)
