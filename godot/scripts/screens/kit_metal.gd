class_name KitMetal
## Small real things in the interface's gold (23.12, the user: the lantern and the chains alive, not pictures): shapes
## turned on a lathe and bent out of wire, one metal for all, in the frames' own light. Units: points, y up.
## A `Stage` is a picture of its own world, seen straight on (no perspective): put things in `root`, draw `tex()`.

const DENS := 3.0
static var _links := {}

## the gold (shaders/kit_metal: the frames' own tones, no lights needed); `unit`: the size its wear is measured by
static func gold(unit := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kit_metal.gdshader")
	m.set_shader_parameter("unit", unit)
	return m

class Stage extends SubViewport:
	var root := Node3D.new()
	var cam := Camera3D.new()
	func _init(pitch := 0.0) -> void:
		own_world_3d = true
		transparent_bg = true
		msaa_3d = Viewport.MSAA_4X
		gui_disable_input = true
		add_child(root)
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
		cam.environment = env
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.near = 1.0
		cam.far = 600.0
		cam.rotation.x = -pitch
		add_child(cam)
	## the part of the world it shows: `r` in the drawing's own points (y down)
	func frame(r: Rect2) -> void:
		var px := Vector2i((r.size * DENS).ceil())
		if size != px: size = px
		cam.size = px.y / DENS
		var c := r.get_center()
		cam.position = Vector3(c.x, -c.y, 0) + cam.basis.z * 300.0

## a body turned on a lathe: [radius, height] from the top down; where the outline bends sharply the edge stays sharp
static func lathe(line: Array, seg := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := []
	for i in line.size() - 1:
		var a := Vector2(line[i][0], line[i][1])
		var d := (Vector2(line[i + 1][0], line[i + 1][1]) - a).normalized()
		n.append(Vector2(-d.y, d.x))
	for i in n.size():
		var na: Vector2 = n[i]
		var nb: Vector2 = n[i]
		if i > 0 and (n[i - 1] as Vector2).dot(n[i]) > 0.8: na = (n[i - 1] + n[i]).normalized()
		if i < n.size() - 1 and (n[i + 1] as Vector2).dot(n[i]) > 0.8: nb = (n[i + 1] + n[i]).normalized()
		for k in seg:
			for v: Array in [[i, k, na], [i + 1, k, nb], [i, k + 1, na], [i, k + 1, na], [i + 1, k, nb], [i + 1, k + 1, nb]]:
				var t := TAU * float(v[1]) / seg
				var nn: Vector2 = v[2]
				st.set_normal(Vector3(cos(t) * nn.x, nn.y, sin(t) * nn.x))
				st.add_vertex(Vector3(cos(t) * float(line[v[0]][0]), line[v[0]][1], sin(t) * float(line[v[0]][0])))
	return st.commit()

## wire of radius r along points lying in one plane (`up` across it)
static func wire(pts: PackedVector3Array, r: float, closed := false, up := Vector3.BACK, seg := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var at := func(i: int, k: int) -> Array:
		var a := pts[posmod(i - 1, n)] if closed else pts[maxi(i - 1, 0)]
		var b := pts[posmod(i + 1, n)] if closed else pts[mini(i + 1, n - 1)]
		var side := (b - a).normalized().cross(up).normalized()
		var t := TAU * k / seg
		var nn := side * cos(t) + up * sin(t)
		return [pts[posmod(i, n)] + nn * r, nn]
	for i in (n if closed else n - 1):
		for k in seg:
			for v: Array in [[i, k], [i, k + 1], [i + 1, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var q: Array = at.call(v[0], v[1])
				st.set_normal(q[1])
				st.add_vertex(q[0])
	return st.commit()

## one link of a chain whose links stand `pitch` apart, along y
static func link(pitch: float) -> ArrayMesh:
	if not _links.has(pitch):
		var r := pitch * 0.135
		var half := pitch * 0.3
		var run := pitch * 0.5 + r - half
		var pts := PackedVector3Array()
		for e in 2:
			for k in 9:
				var t := PI * k / 8.0 + PI * e
				pts.append(Vector3(cos(t) * half, sin(t) * half + (run if e == 0 else -run), 0))
		_links[pitch] = wire(pts, r, true)
	return _links[pitch]

static func piece(mesh: Mesh, to: Node3D, mat: Material = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat if mat else gold()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m

static func links(n: int, pitch: float, to: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link(pitch)
	mm.instance_count = n
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = gold(pitch * 2.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m

## link i lies from a to b; every other one turned across
static func lay(mm: MultiMesh, i: int, a: Vector3, b: Vector3, turn := 0.0) -> void:
	var y := (a - b).normalized()
	var z := Vector3.RIGHT.cross(y).normalized().rotated(y, turn + (PI / 2 if i % 2 else 0.0) + 0.3)
	mm.set_instance_transform(i, Transform3D(Basis(y.cross(z), y, z), (a + b) / 2))

## chains drawn taut between points of the screen (the mine's name plate hangs on two)
class Taut extends Control:
	const PITCH := 5.4
	var _st := Stage.new()
	var _mm := []
	var _r := Rect2()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_st)
		_st.render_target_update_mode = SubViewport.UPDATE_DISABLED
	func pull(ends: Array) -> void:
		var r := Rect2(ends[0][0], Vector2.ZERO)
		for e: Array in ends: r = r.expand(e[0]).expand(e[1])
		r = r.grow(6)
		r = Rect2(r.position.floor(), r.size.ceil())
		# (the box is kept while the chains fit it: a picture resized every frame of the sway is made anew every time)
		if not _r.encloses(r.grow(-3)) or _r.get_area() > r.get_area() * 1.6: _r = r.grow(2)
		for i in ends.size():
			var a: Vector2 = ends[i][0]
			var b: Vector2 = ends[i][1]
			var n := maxi(1, roundi(a.distance_to(b) / PITCH))
			while _mm.size() <= i: _mm.append(null)
			if _mm[i] == null or (_mm[i] as MultiMeshInstance3D).multimesh.instance_count != n:
				if _mm[i]: (_mm[i] as Node).queue_free()
				_mm[i] = KitMetal.links(n, PITCH, _st.root)
			for k in n:
				var p := a.lerp(b, float(k) / n)
				var q := a.lerp(b, float(k + 1) / n)
				KitMetal.lay((_mm[i] as MultiMeshInstance3D).multimesh, k, Vector3(p.x, -p.y, 0), Vector3(q.x, -q.y, 0))
		_st.frame(_r)
		_st.render_target_update_mode = SubViewport.UPDATE_ONCE
		queue_redraw()
	func _draw() -> void:
		if _r.has_area(): draw_texture_rect(_st.get_texture(), _r, false)
