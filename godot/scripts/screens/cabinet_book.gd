class_name CabinetBook
extends Node3D
## The field guide on the desk, with the player's own finds in it: a stone on each leaf. A child of the model's
## field_guide node, in its axes (the spine along -Z, the leaves' curve as in art/astra/cabinet/desk.py, guide).

const PAGE := preload("res://shaders/cabinet_page.gdshader")
const PX := Vector2i(400, 462)
const MOST := 60          # leaves at most

var materials: Array[ShaderMaterial] = []
var stones: Array[Dictionary] = []
var spread := 0            # 0 - the title and the first find
var busy := false
var _leaves := {}          # page number: its SubViewport
var _left: ShaderMaterial
var _right: ShaderMaterial
var _flying: MeshInstance3D
var _ready_for_stones := false


func open(night: int) -> void:
	var seen := {}
	var all: Array = Save.d.coll.duplicate()
	# the dearest of each kind, as it came out of the rock rather than cut
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca := String(a.get("cut", "")) != ""
		if ca != (String(b.get("cut", "")) != ""): return not ca
		return int(a.value) > int(b.value))
	for st: Dictionary in all:
		var n := Stones.name_of(st)
		if st.get("gulp", false) or seen.has(n) or stones.size() >= MOST: continue
		seen[n] = true
		stones.append(st)
	stones.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("area", 0)) * 100 + int(a.get("dl", 0)) < int(b.get("area", 0)) * 100 + int(b.get("dl", 0)))
	var grid := _grid()
	_right = _leaf(grid, night, 0.0, .0016).material_override as ShaderMaterial
	_left = _leaf(grid, night, 1.0, .0016).material_override as ShaderMaterial
	_flying = _leaf(grid, night, 0.0, .004)
	_flying.visible = false
	_show()


## The pictures wait until the case has its stones: one queue builds both.
func fill() -> void:
	_ready_for_stones = true
	for i: int in _leaves: _picture(i)


func last() -> int:
	return ceili(stones.size() / 2.0) if stones.size() > 1 else 0


func turn(forward: bool) -> void:
	if busy: return
	var to := spread + (1 if forward else -1)
	if to < 0 or to > last(): return
	busy = true
	Sfx.play("cab_page")
	Sfx.buzz(6)
	var m := _flying.material_override as ShaderMaterial
	var low := mini(spread, to)
	# the leaf between the two spreads: its face lies on the right of the lower one, its back on the left of the upper
	m.set_shader_parameter("recto", _tex(low * 2 + 1))
	m.set_shader_parameter("verso", _tex(low * 2 + 2))
	m.set_shader_parameter("turn", 0.0 if forward else 1.0)
	_flying.visible = true
	if forward: _right.set_shader_parameter("recto", _tex(to * 2 + 1))
	else: _left.set_shader_parameter("verso", _tex(to * 2))
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("turn", k), 0.0 if forward else 1.0, 1.0 if forward else 0.0, .62)
	tw.tween_callback(func() -> void:
		spread = to
		_flying.visible = false
		busy = false
		_show()
		for i: int in _leaves.keys():
			if absi(i - spread * 2) > 5:
				(_leaves[i] as Node).queue_free()
				_leaves.erase(i))


func _show() -> void:
	_left.set_shader_parameter("verso", _tex(spread * 2))
	_right.set_shader_parameter("recto", _tex(spread * 2 + 1))


func _leaf(grid: Mesh, night: int, k: float, lift: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = PAGE
	materials.append(m)
	m.set_shader_parameter("night", night)
	m.set_shader_parameter("turn", k)
	m.set_shader_parameter("lift", lift)
	var leaf := MeshInstance3D.new()
	leaf.mesh = grid
	leaf.material_override = m
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaf.custom_aabb = AABB(Vector3(-.4, 0, -.5), Vector3(.8, .45, .5))
	add_child(leaf)
	return leaf


static func _grid() -> ArrayMesh:
	const N := 18
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in N + 1:
		for j in 2:
			v.append(Vector3(i, j, 0))
			uv.append(Vector2(float(i) / N, j))
		if i < N: ix.append_array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 1, i * 2 + 2, i * 2 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## Page 0 is the title, page n the find n-1; past the last - a blank one.
func _tex(i: int) -> Texture2D:
	if not _leaves.has(i):
		var vp := SubViewport.new()
		vp.size = PX
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		_leaves[i] = vp
		vp.add_child(_page(i))
		add_child(vp)
		if _ready_for_stones: _picture(i)
	return (_leaves[i] as SubViewport).get_texture()


func _page(i: int) -> Control:
	const INK := Color("#3a2a1c")
	var p := Control.new()
	p.size = PX
	p.draw.connect(func() -> void:
		p.draw_rect(Rect2(Vector2.ZERO, PX), Color("#d8c8a4"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 91 + i
		for k in 9:   # old paper: faint blots
			p.draw_circle(Vector2(rng.randf() * PX.x, rng.randf() * PX.y), rng.randf_range(20, 90), Color(.52, .36, .18, .035))
		p.draw_rect(Rect2(20, 20, PX.x - 40, PX.y - 40), Color(INK, .30), false, 1.5))
	if i > stones.size(): return p
	var box := VBoxContainer.new()
	box.position = Vector2(30, 34)
	box.size = Vector2(PX.x - 60, PX.y - 68)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	if i == 0:
		_line(box, "My finds", 46, INK)
		_line(box, "%d kinds so far" % stones.size() if stones.size() != 1 else "one kind so far", 24, Color(INK, .75))
		return p
	var st := stones[i - 1]
	var pic := TextureRect.new()
	pic.name = "pic"
	pic.custom_minimum_size = Vector2(270, 270)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(pic)
	_line(box, Stones.name_of(st), 34, INK)
	var a := clampi(int(st.get("area", 0)), 0, Data.AREAS.size() - 1)
	_line(box, "%s, %d m" % [Data.AREAS[a].n, Data.depth_m(a, int(st.get("dl", 0)))], 23, Color(INK, .75))
	return p


static func _line(box: Control, t: String, px: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", UI.display)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _picture(i: int) -> void:
	if i < 1 or i > stones.size(): return
	var vp := _leaves[i] as SubViewport
	var pic := vp.find_child("pic", true, false) as TextureRect
	if pic == null or pic.texture: return
	Atlas.cutout(Spec.of_stone(stones[i - 1]), func(t: Texture2D) -> void:
		if is_instance_valid(pic):
			pic.texture = t
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE, pic)


## In the book's own axes: is this point of the ray on the leaves, and on which side. 0 - past the book.
func side(from: Vector3, dir: Vector3) -> int:
	var inv := global_transform.affine_inverse()
	var a := inv * from
	var d := inv.basis * dir
	if absf(d.y) < .0001: return 0
	var p := a + d * ((.06 - a.y) / d.y)
	if absf(p.x) > .42 or p.z > .03 or p.z < -.50: return 0
	return 1 if p.x > 0.0 else -1
