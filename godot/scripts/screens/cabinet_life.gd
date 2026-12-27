extends Node
## The room answers a finger: lanterns swing on their hooks, the coat and the fire irons sway, books and jars rock, the
## telescope swings round, the fire flares and throws sparks. Every thing is a damped spring on its own node; the
## lanterns, one mesh with their posts, are turned in the shader round their hooks (cabinet_sway in cabinet.gdshaderinc).

## path under the anchor: [how, amplitude (rad), beats a second, sound]. hang - round its top; rock - on its foot, along
## the wall; tip - on its foot, out of the wall and back; hinge - round its own upright axis; slide - out and back (m)
const PROPS := {
	"place_door/peg_rail/coat": ["hang", .10, .75, "cloth"], "place_door/peg_rail/scarf": ["hang", .16, .9, "cloth"],
	"place_door/peg_rail/felt_hat": ["rock", .16, 2.4, "cloth"], "place_door/peg_rail/storm_lantern": ["rock", .10, 2.6, "lamp"],
	"place_door/door_leaf": ["hinge", .020, 8.0, "door"], "place_door/satchel": ["rock", .08, 2.6, "wood"],
	"place_door/boot_1": ["rock", .12, 2.8, "wood"], "place_door/boot_2": ["rock", .12, 2.8, "wood"],
	"place_door/snowshoe_1": ["rock", .06, 1.8, "wood"], "place_door/snowshoe_2": ["rock", .06, 1.7, "wood"],
	"place_door/pickaxe": ["rock", .05, 2.0, "iron"],
	"place_fire/fire_stand/poker": ["hang", .20, 1.3, "iron"], "place_fire/fire_stand/shovel": ["hang", .20, 1.2, "iron"],
	"place_fire/fire_stand/tongs": ["hang", .20, 1.4, "iron"], "place_fire/firewood": ["rock", .045, 2.6, "wood"],
	"place_fire/library/chronicle_01": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_02": ["tip", .16, 1.6, "wood"],
	"place_fire/library/chronicle_03": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_04": ["tip", .16, 1.6, "wood"],
	"place_fire/library/chronicle_05": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_06": ["tip", .16, 1.6, "wood"],
	"place_garden/telescope/azimuth": ["hinge", .55, .32, "iron"], "place_garden/lantern": ["rock", .07, 2.6, "lamp"],
	"place_garden/climbing_ivy": ["hang", .05, .8, "leaf"], "place_garden/planter/saxifrage": ["rock", .13, 1.1, "leaf"],
	"place_garden/planter/fern_0": ["rock", .10, 1.0, "leaf"], "place_garden/planter/fern_1": ["rock", .10, .9, "leaf"],
	"place_garden/planter/fern_2": ["rock", .10, 1.1, "leaf"], "place_garden/planter/fern_3": ["rock", .10, 1.2, "leaf"],
	"place_garden/window_seat/herbarium_03": ["slide", .05, 1.4, "wood"],
	"place_jewels/jewel_case/cedar_box": ["rock", .05, 2.8, "wood"], "place_jewels/jewel_case/brush_cup": ["rock", .10, 2.8, "wood"],
	"place_jewels/jewel_case/flacon": ["rock", .13, 3.0, "glass"], "place_jewels/jewel_case/vial": ["rock", .16, 3.2, "glass"],
	"place_bench/stool": ["rock", .06, 2.4, "wood"], "place_bench/tools/cloth": ["hang", .10, 1.0, "cloth"],
	"place_bench/tools/graver_pot": ["rock", .10, 3.0, "wood"], "place_bench/tools/magnifier": ["rock", .09, 2.6, "glass"],
	"place_bench/tools/task_light": ["rock", .05, 2.6, "lamp"],
	"place_desk/chair": ["rock", .045, 2.2, "wood"], "place_desk/writing_desk/banker": ["rock", .04, 3.0, "lamp"],
	"place_desk/writing_desk/inkstand": ["rock", .09, 3.2, "glass"], "place_desk/writing_desk/letter_3": ["hinge", .20, .8, "leaf"],
	"place_desk/writing_desk/desk_drawer_1": ["slide", .13, .55, "drawer"], "place_desk/writing_desk/desk_drawer_2": ["slide", .13, .55, "drawer"],
	"place_desk/writing_desk/desk_drawer_3": ["slide", .13, .55, "drawer"],
	"place_tapestry/tapestry": ["tip_top", .035, .45, "cloth"], "place_tapestry/basalt/geode": ["rock", .0, 1.0, "geode"],
	"place_stones/mineral_case/ivy": ["hang", .05, .8, "leaf"], "place_stones/mineral_case/catalogue_01": ["tip", .15, 1.6, "wood"],
	"place_stones/mineral_case/catalogue_02": ["tip", .15, 1.6, "wood"], "place_stones/mineral_case/catalogue_03": ["tip", .15, 1.6, "wood"],
	"place_stones/mineral_case/catalogue_04": ["tip", .15, 1.6, "wood"], "place_stones/mineral_case/catalogue_05": ["tip", .15, 1.6, "wood"],
}
const LANTERNS: Array[String] = ["garden_lamp_0", "garden_lamp_1", "west_lamp_0", "west_lamp_1", "crown_lamp"]
const SPARK := preload("res://shaders/cabinet_spark.gdshader")

var house: Node3D
var lit: Array[ShaderMaterial] = []      # every surface the fire shines on
var hung: Array[ShaderMaterial] = []     # those the lanterns are made of
var halos := {}                          # lamp node's name: its glow's material
var flames: Array[MeshInstance3D] = []
var _boxes := {}
var _springs := {}
var _flares := {}
var _stir := 0.0
var _sparks: CPUParticles3D
var _hooks: Array[Vector3] = []
var _lamp_at: Array[Vector3] = []
var _sway: Array[Vector4] = []


func setup(h: Node3D) -> void:
	house = h
	set_process(false)
	for path: String in PROPS:
		var n := house.get_node(path) as Node3D
		_boxes[path] = _box(n)
	var hang := PackedVector4Array()
	for id in LANTERNS:
		var at := (house.get_node(id) as Node3D).position
		var hook := Vector3(0, 5.15, 0) if id == "crown_lamp" else at + Vector3.UP * .28
		_lamp_at.append(at)
		_hooks.append(hook)
		_sway.append(Vector4(1, 0, 0, 0))
		hang.append(Vector4(hook.x, hook.y, hook.z, .21 if id == "crown_lamp" else .125))
	for m in hung:
		m.set_shader_parameter("hooks", LANTERNS.size())
		m.set_shader_parameter("hang", hang)
	_make_sparks()


static func _box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for x: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		var mesh := x as MeshInstance3D
		if mesh == null: continue
		var t := Transform3D.IDENTITY
		var up := mesh as Node3D
		while up != n:
			t = up.transform * t
			up = up.get_parent() as Node3D
		var b := t * mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## The nearest thing under the ray: {id, point, dist}.
func hit(from: Vector3, dir: Vector3) -> Dictionary:
	var best := {dist = INF}
	for path: String in PROPS:
		var n := house.get_node(path) as Node3D
		_try(best, path, n.global_transform, (_boxes[path] as AABB).grow(.012), from, dir)
	for i in LANTERNS.size():
		var r := .2 if i == 4 else .13
		_try(best, LANTERNS[i], Transform3D(Basis.IDENTITY, _lamp_at[i]), AABB(Vector3(-r, -r * 1.8, -r), Vector3(r * 2, r * 4.0, r * 2)), from, dir)
	_try(best, "fire", (house.get_node("place_fire") as Node3D).global_transform, AABB(Vector3(-.62, .1, -.02), Vector3(1.24, .95, .6)), from, dir)
	return best if best.has("id") else {}


static func _try(best: Dictionary, id: String, t: Transform3D, box: AABB, from: Vector3, dir: Vector3) -> void:
	var inv := t.affine_inverse()
	var found: Variant = box.intersects_ray(inv * from, inv.basis * dir)
	if found == null: return
	var point := t * (found as Vector3)
	if from.distance_to(point) < float(best.dist):
		best.dist = from.distance_to(point)
		best.point = point
		best.id = id


## A finger on it: `right` is the viewer's right, the thing goes away from the finger's side.
func touch(id: String, point: Vector3, right: Vector3) -> void:
	Sfx.buzz(6)
	set_process(true)
	if id == "fire":
		_stir = minf(_stir + .95, 1.7)
		_sparks.restart()
		_sparks.emitting = true
		Sfx.play("cab_fire")
		return
	if id in LANTERNS:
		var i := LANTERNS.find(id)
		var push := signf((_lamp_at[i] - point).dot(right))
		if push == 0.0: push = 1.0
		var away := right.cross(Vector3.UP).normalized()     # swings across the view
		_push("lamp%d" % i, {lamp = i, axis = away}, -push * (.13 if i == 4 else .34), .42 if i == 4 else 1.05)
		_flare(id, .7)
		Sfx.play("cab_lamp")
		return
	var p: Array = PROPS[id]
	var n := house.get_node(id) as Node3D
	var how := String(p[0])
	var anchor := house.get_node(id.get_slice("/", 0)) as Node3D
	var out := anchor.global_basis.z.normalized()      # from the room into the wall
	var par := (n.get_parent() as Node3D).global_basis.inverse()
	var box := _boxes[id] as AABB
	var s := {node = n, axis = par * out, pivot = Vector3.ZERO}
	var amp := float(p[1])
	if not _springs.has(id):
		s.base = n.transform
	match how:
		"hang": s.local = Vector3(0, box.end.y, 0) + Vector3(box.get_center().x, 0, box.get_center().z)
		"rock": s.local = Vector3(box.get_center().x, box.position.y, box.get_center().z)
		"tip", "tip_top":
			s.local = Vector3(box.get_center().x, box.position.y if how == "tip" else box.end.y, box.get_center().z)
			s.axis = par * out.cross(Vector3.UP).normalized() * (1.0 if how == "tip" else -1.0)
			s.one = true
		"hinge":
			s.local = Vector3.ZERO
			s.axis = par * Vector3.UP
		"slide":
			s.slide = par * -out
			s.one = true
	var from_left := signf((n.global_transform * box.get_center() - point).dot(right))
	_push(id, s, amp * (1.0 if from_left >= 0.0 or s.has("one") else -1.0), float(p[2]))
	if String(p[3]) == "geode":
		_flare("beryl_lamp", 2.6)
		Sfx.play("cab_geode")
	else:
		Sfx.play("cab_" + String(p[3]))
	match id.get_file():
		"storm_lantern": _flare("storm_lamp", .8)
		"lantern": _flare("candle_lamp", 1.0)
		"banker": _flare("reading_lamp", .6)
		"task_light": _flare("task_lamp", .6)


func _push(id: String, s: Dictionary, amp: float, beats: float) -> void:
	if _springs.has(id):
		# already moving: another shove
		var old := _springs[id] as Dictionary
		old.v = float(old.v) + amp * float(old.w)
		return
	s.a = 0.0
	s.w = beats * TAU
	s.v = amp * float(s.w)
	s.top = absf(amp) * 1.6
	_springs[id] = s


func _flare(id: String, k: float) -> void:
	if halos.has(id): _flares[id] = minf(float(_flares.get(id, 0.0)) + k, k * 1.6)


func _process(dt: float) -> void:
	dt = minf(dt, .04)
	for id: String in _springs.keys():
		var s := _springs[id] as Dictionary
		var w := float(s.w)
		var damp := .16 if s.has("one") or w > 12.0 else .075
		for k in 2:
			s.v = float(s.v) + (-w * w * float(s.a) - 2.0 * damp * w * float(s.v)) * dt * .5
			s.a = clampf(float(s.a) + float(s.v) * dt * .5, -float(s.top), float(s.top))
		var rest := absf(float(s.a)) < .0006 and absf(float(s.v)) < .006
		if rest:
			s.a = 0.0
			_springs.erase(id)
		_place(s)
	for id: String in _flares.keys():
		var k := float(_flares[id]) * exp(-dt * 1.7)
		if k < .01:
			k = 0.0
			_flares.erase(id)
		else: _flares[id] = k
		var m := halos[id] as ShaderMaterial
		m.set_shader_parameter("strength", float(m.get_meta("strength")) * (1.0 + k * (1.0 + .25 * sin(Time.get_ticks_msec() * .021))))
	if _stir > 0.0:
		_stir *= exp(-dt * 1.25)
		if _stir < .012: _stir = 0.0
		for m in lit: m.set_shader_parameter("stir", _stir)
		for i in flames.size():
			var f := flames[i]
			if not f.has_meta("foot"): f.set_meta("foot", f.position.y)
			f.scale = Vector3(1.0 + .10 * _stir, 1.0 + .36 * _stir, 1.0)
			f.position.y = float(f.get_meta("foot")) * f.scale.y
	if _springs.is_empty() and _flares.is_empty() and _stir == 0.0: set_process(false)


func _place(s: Dictionary) -> void:
	var a := float(s.a)
	if s.has("lamp"):
		var i := int(s.lamp)
		var x := s.axis as Vector3
		_sway[i] = Vector4(x.x, x.y, x.z, a)
		var pack := PackedVector4Array(_sway)
		for m in hung: m.set_shader_parameter("sway", pack)
		(house.get_node(LANTERNS[i]) as Node3D).position = _hooks[i] + (_lamp_at[i] - _hooks[i]).rotated(x, a)
		return
	var n := s.node as Node3D
	var base := s.base as Transform3D
	if s.has("one"): a = absf(a)
	if s.has("slide"):
		n.transform = base.translated((s.slide as Vector3) * a)
		return
	var pivot := base * (s.local as Vector3)
	var r := Basis((s.axis as Vector3).normalized(), a)
	n.transform = Transform3D(r * base.basis, pivot + r * (base.origin - pivot))


## A drawer of the case slides out under the finger, on the way to the stones.
func drawer(point: Vector3) -> void:
	var near: Node3D
	var best := .32
	for i in range(1, 21):
		var d := house.get_node("place_stones/mineral_case/sample_drawer_%02d" % i) as Node3D
		var gap := d.global_position.distance_to(point)
		if gap < best:
			best = gap
			near = d
	if near == null: return
	var to := near.position + (near.get_parent() as Node3D).global_basis.inverse() * Vector3(0, 0, .17)
	near.create_tween().tween_property(near, "position", to, .28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sfx.play("cab_drawer")


func _make_sparks() -> void:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * .030
	var m := ShaderMaterial.new()
	m.shader = SPARK
	quad.material = m
	p.mesh = quad
	p.amount = 64
	p.lifetime = 1.9
	p.one_shot = true
	p.explosiveness = .82
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(.10, .05, .26)
	p.direction = Vector3(-.62, 1.0, 0)
	p.spread = 34.0
	p.initial_velocity_min = .5
	p.initial_velocity_max = 2.1
	p.gravity = Vector3(0, -.55, 0)
	p.damping_min = .35
	p.damping_max = .8
	p.scale_amount_min = .45
	p.scale_amount_max = 1.25
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(3.45, .52, 0)
	house.add_child(p)
	_sparks = p
