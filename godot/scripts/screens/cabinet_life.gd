extends Node
## The room answers a finger: lanterns swing on their hooks, the fire irons sway, books and jars rock, the telescope
## swings round, drawers slide, the two table lamps click out and on. A tap on the basket throws a log on the fire. Every
## moving thing is a damped spring on its own node; the lanterns, one mesh with their posts, are turned in the shader round
## their hooks (cabinet_sway in cabinet.gdshaderinc). Cloth and ivy stay still: turned stiffly they looked wooden.

## path under the anchor: [how, amplitude (rad), beats a second, sound]. hang - round its top; rock - on its foot, along
## the wall; tip - on its foot, out of the wall and back; hinge - round its own upright axis; slide - out and back (m)
const PROPS := {
	"place_door/peg_rail/felt_hat": ["rock", .16, 2.4, "cloth"], "place_door/peg_rail/storm_lantern": ["rock", .10, 2.6, "lamp"],
	"place_door/door_leaf": ["hinge", .020, 8.0, "door"], "place_door/satchel": ["rock", .08, 2.6, "wood"],
	"place_door/boot_1": ["rock", .12, 2.8, "wood"], "place_door/boot_2": ["rock", .12, 2.8, "wood"],
	"place_door/snowshoe_1": ["rock", .06, 1.8, "wood"], "place_door/snowshoe_2": ["rock", .06, 1.7, "wood"],
	"place_door/pickaxe": ["rock", .05, 2.0, "iron"],
	"place_fire/fire_stand/poker": ["hang", .20, 1.3, "iron"], "place_fire/fire_stand/shovel": ["hang", .20, 1.2, "iron"],
	"place_fire/fire_stand/tongs": ["hang", .20, 1.4, "iron"], 
	"place_fire/library/chronicle_01": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_02": ["tip", .16, 1.6, "wood"],
	"place_fire/library/chronicle_03": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_04": ["tip", .16, 1.6, "wood"],
	"place_fire/library/chronicle_05": ["tip", .16, 1.6, "wood"], "place_fire/library/chronicle_06": ["tip", .16, 1.6, "wood"],
	"place_garden/telescope/azimuth": ["hinge", .55, .32, "iron"], "place_garden/lantern": ["rock", .07, 2.6, "lamp"],
	"place_garden/planter/saxifrage": ["rock", .13, 1.1, "leaf"],
	"place_garden/planter/fern_0": ["rock", .10, 1.0, "leaf"], "place_garden/planter/fern_1": ["rock", .10, .9, "leaf"],
	"place_garden/planter/fern_2": ["rock", .10, 1.1, "leaf"], "place_garden/planter/fern_3": ["rock", .10, 1.2, "leaf"],
	"place_garden/window_seat/herbarium_03": ["slide", .05, 1.4, "wood"],
	"place_jewels/jewel_case/cedar_box": ["rock", .05, 2.8, "wood"], "place_jewels/jewel_case/brush_cup": ["rock", .10, 2.8, "wood"],
	"place_jewels/jewel_case/flacon": ["rock", .13, 3.0, "glass"], "place_jewels/jewel_case/vial": ["rock", .16, 3.2, "glass"],
	"place_bench/stool": ["rock", .06, 2.4, "wood"], 
	"place_bench/tools/graver_pot": ["rock", .10, 3.0, "wood"], "place_bench/tools/magnifier": ["rock", .09, 2.6, "glass"],
	
	"place_desk/chair": ["rock", .045, 2.2, "wood"], 
	"place_desk/writing_desk/inkstand": ["rock", .09, 3.2, "glass"], "place_desk/writing_desk/letter_3": ["hinge", .20, .8, "leaf"],
	"place_desk/writing_desk/desk_drawer_1": ["slide", .13, .55, "drawer"], "place_desk/writing_desk/desk_drawer_2": ["slide", .13, .55, "drawer"],
	"place_desk/writing_desk/desk_drawer_3": ["slide", .13, .55, "drawer"],
	"place_tapestry/basalt/geode": ["rock", .0, 1.0, "geode"],
	"place_stones/mineral_case/catalogue_01": ["tip", .15, 1.6, "wood"],
	"place_jewels/jewel_case/jewel_drawer_left": ["slide", .11, .55, "drawer"], "place_jewels/jewel_case/jewel_drawer_right": ["slide", .11, .55, "drawer"],
	"place_stones/mineral_case/catalogue_02": ["tip", .15, 1.6, "wood"], "place_stones/mineral_case/catalogue_03": ["tip", .15, 1.6, "wood"],
	"place_stones/mineral_case/catalogue_04": ["tip", .15, 1.6, "wood"], "place_stones/mineral_case/catalogue_05": ["tip", .15, 1.6, "wood"],
}
## a tap puts them out and lights them again: [the node with the flame, how far its light falls (m)]
const LAMPS := {"place_desk/writing_desk/banker": ["reading_lamp", 1.05], "place_bench/tools/task_light": ["task_lamp", .95]}
const BASKET := "place_fire/firewood"
const LOGS := 3            # burning at once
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
var props := {}
var shone: Array[ShaderMaterial] = []    # surfaces a desk lamp can shine on
var _heat := 0.0                         # what the logs on the fire are worth, `_stir` follows it
var _logs: Array[MeshInstance3D] = []
static var _out := {}                    # the lamps left dark, till the game is closed


func setup(h: Node3D) -> void:
	house = h
	set_process(false)
	props = PROPS.duplicate()
	for i in range(1, 21): props["place_stones/mineral_case/sample_drawer_%02d" % i] = ["slide", .13, .55, "drawer"]
	for path: String in props.keys() + LAMPS.keys() + [BASKET]:
		_boxes[path] = _box(house.get_node(path) as Node3D)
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
	for id: String in LAMPS: _dim(id, 1.0 if _out.has(id) else 0.0)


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
	for path: String in _boxes:
		var n := house.get_node(path) as Node3D
		_try(best, path, n.global_transform, (_boxes[path] as AABB).grow(.05 if LAMPS.has(path) else .012), from, dir)
	for i in LANTERNS.size():
		var r := .2 if i == 4 else .13
		_try(best, LANTERNS[i], Transform3D(Basis.IDENTITY, _lamp_at[i]), AABB(Vector3(-r, -r * 1.8, -r), Vector3(r * 2, r * 4.0, r * 2)), from, dir)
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
	if id == BASKET:
		_throw()
		return
	if LAMPS.has(id):
		_switch(id)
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
	var p: Array = props[id]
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
	if _heat > 0.0 or _stir > 0.0:
		# a log burns up slowly and dies down slower still
		_heat = maxf(0.0, _heat - dt * .085)
		_stir = lerpf(_stir, minf(_heat, 1.35), 1.0 - exp(-dt * (2.3 if _heat > _stir else .8)))
		if _heat == 0.0 and _stir < .012: _stir = 0.0
		for m in lit: m.set_shader_parameter("stir", _stir)
		for i in flames.size():
			var f := flames[i]
			if not f.has_meta("foot"): f.set_meta("foot", f.position.y)
			f.scale = Vector3(1.0 + .13 * _stir, 1.0 + .30 * _stir, 1.0)
			f.position.y = float(f.get_meta("foot")) * f.scale.y
	if _springs.is_empty() and _flares.is_empty() and _heat == 0.0 and _stir == 0.0: set_process(false)


## A billet from the basket flies onto the fire: the flame sinks under it, then takes it.
func _throw() -> void:
	if _logs.size() >= LOGS: return
	Sfx.play("cab_wood")
	var basket := house.get_node(BASKET) as MeshInstance3D
	var log_ := MeshInstance3D.new()
	log_.mesh = _billet(basket, randi())
	var m := basket.material_override.duplicate() as ShaderMaterial
	log_.material_override = m
	log_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house.add_child(log_)
	_logs.append(log_)
	var a := basket.to_global(Vector3((_boxes[BASKET] as AABB).get_center().x, .56, (_boxes[BASKET] as AABB).get_center().z))
	var slot := _logs.size() - 1
	# The rear edge of the ironwork is at x=3.556. Keep both ends inside
	# the firebox as the billet settles into the coals.
	var b := Vector3(3.78, .46 + .05 * slot, randf_range(-.07, .07))
	var from := Basis.from_euler(Vector3(.5, 1.2, .3))
	var yaw := randf_range(.78, 1.10) * (1.0 if slot % 2 == 0 else -1.0)
	var to := Basis.from_euler(Vector3(randf_range(-.22, .22), yaw, 0))
	var spin := randf_range(3.2, 4.6)
	var tw := log_.create_tween()
	tw.tween_method(func(t: float) -> void:
		var p := a.lerp(b, t)
		# out from under the mantel first, then in through the mouth of the fire
		p.x -= .62 * sin(PI * minf(1.0, t * 1.04)) * (1.0 - .35 * t)
		p.x = lerpf(p.x, b.x, smoothstep(.78, .91, t))
		p.y += .50 * 4.0 * t * (1.0 - t)
		log_.transform = Transform3D(from.slerp(to, smoothstep(0.0, 1.0, t)) * Basis(Vector3.RIGHT, spin * (1.0 - t)), p), 0.0, 1.0, .78)
	tw.tween_callback(func() -> void:
		Sfx.play("cab_log")
		Sfx.play("cab_fire")
		Sfx.buzz(14)
		_heat = minf(_heat + .95, 1.7)
		_stir = maxf(0.0, _stir - .15)
		_sparks.restart()
		_sparks.emitting = true
		set_process(true))
	tw.tween_property(log_, "position:y", b.y - .022, .10)
	tw.tween_property(log_, "position:y", b.y - .014, .10)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("char_", k), 0.0, 1.0, 7.0)
	tw.tween_property(log_, "position:y", b.y - .20, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_logs.erase(log_)
		log_.queue_free())


## A split billet: bark on the round, pale wood on the two riven faces. Lit as the basket is.
static func _billet(basket: MeshInstance3D, salt: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var src := basket.mesh.surface_get_arrays(0)
	var glow := (src[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)
	var sv := (src[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var top := 0
	for i in sv.size():
		if sv[i].y > sv[top].y: top = i
	var lit_uv := glow[top]
	const LONG := .40
	const RINGS := 7
	var arc: Array[Vector2] = []       # the cross-section: a third of a trunk
	for i in 8:
		var a := lerpf(-1.05, 1.05, i / 7.0)
		arc.append(Vector2(sin(a), cos(a)) * .088 * rng.randf_range(.93, 1.05) - Vector2(0, .045))
	arc.append(Vector2(0, -.047))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Color(.205, .145, .10, 8.0 / 255.0)       # (alpha: the oak finish, the middle of a board)
	var wood := Color(.52, .36, .22, 8.0 / 255.0)
	var sway := rng.randf_range(-.012, .012)
	var n := arc.size()
	var at := func(r: int, k: int) -> Vector3:
		var t := r / float(RINGS - 1)
		var p := arc[k % n] * (1.0 - .10 * absf(t * 2.0 - 1.0))
		return Vector3((t - .5) * LONG, p.y + sway * sin(t * PI), p.x)
	for r in RINGS - 1:
		for k in n:
			var c := bark if k < 7 else wood
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				st.set_color(c)
				st.set_uv(Vector2((k + q.y) * .06, (r + q.x) * .12) + Vector2(salt % 7, 0) * .13)
				st.set_uv2(lit_uv)
				st.add_vertex(at.call(r + q.x, k + q.y) as Vector3)
	for end in [0, RINGS - 1]:
		for k in range(1, n - 1):
			var tri := PackedInt32Array([0, k, k + 1] if end == 0 else [0, k + 1, k])
			for i in tri:
				st.set_color(wood)
				st.set_uv(arc[i] * 1.2)
				st.set_uv2(lit_uv)
				st.add_vertex(at.call(end, i) as Vector3)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## The lamp clicks out or on: its glow, and the light it throws on the table (baked with the room) with it.
func _switch(id: String) -> void:
	Sfx.play("cab_switch")
	var dark := not _out.has(id)
	if dark: _out[id] = true
	else: _out.erase(id)
	var tw := create_tween()
	if dark: tw.tween_method(func(k: float) -> void: _dim(id, k), 0.0, 1.0, .10)
	else:
		# the filament catches, blinks once and holds
		tw.tween_method(func(k: float) -> void: _dim(id, k), 1.0, .25, .05)
		tw.tween_method(func(k: float) -> void: _dim(id, k), .25, .7, .06)
		tw.tween_method(func(k: float) -> void: _dim(id, k), .7, 0.0, .16)


func _dim(id: String, k: float) -> void:
	var i := LAMPS.keys().find(id)
	var lamp := String(LAMPS[id][0])
	var at := (house.find_child(lamp, true, false) as Node3D).global_position
	for m in shone:
		m.set_shader_parameter("dark%d" % i, Vector4(at.x, at.y, at.z, k))
		m.set_shader_parameter("dark%d_r" % i, float(LAMPS[id][1]))
	if halos.has(lamp):
		var h := halos[lamp] as ShaderMaterial
		h.set_shader_parameter("strength", float(h.get_meta("strength")) * (1.0 - k))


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


func _make_sparks() -> void:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * .030
	var m := ShaderMaterial.new()
	m.shader = SPARK
	quad.material = m
	p.mesh = quad
	p.amount = 90
	p.lifetime = 2.3
	p.one_shot = true
	p.explosiveness = .72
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
