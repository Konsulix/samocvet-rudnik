class_name KitMetal
## Small real things in the interface's gold (23.12, the user: the lantern and the chains alive, not pictures): shapes
## turned on a lathe and bent out of wire, one metal for all, in the frames' own light. Units: points, y up.
## A `Stage` is a picture of its own world, seen straight on (no perspective): put things in `root`, draw `tex()`.

const DENS := 3.0
const SCAN := preload("res://assets/textures/rock_pitted_mossy/rock_pitted_mossy_diff_1k.jpg")     # its dirt
static var _links := {}

## the gold (shaders/kit_metal: the frames' own tones, no lights needed); `unit`: the size its wear is measured by
static func gold(unit := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/kit_metal.gdshader")
	m.set_shader_parameter("unit", unit)
	m.set_shader_parameter("scan", SCAN)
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

## A shape being put together: turned bodies, bent wires and balls in one mesh. COLOR.r: how open the place is (0 in a
## corner between two parts), COLOR.g: how worn (1 on an edge that hands and sleeves rub), COLOR.b: 1 where it was turned
## on a lathe (its scratches run round), 0 on wire.
class Shape:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var uv := PackedVector2Array()
	## what it is made of (UV.x): 0 brass, 1 enamelled tin, 2 iron, 3 wood
	var stuff := 0.0

	## `coat`: [top, bottom] of the parts of a brass body that are enamelled
	## a body turned on a lathe: [radius, height] from the top down; its outer edges are rolled over with radius `r`
	## `bands`: [top, bottom, what] — 0.6: air slots cut through, 0.3: knurled for the fingers (COLOR.a)
	func turn(line: Array, r := 0.006, seg := 48, at := Transform3D.IDENTITY, bands := [], coat := []) -> void:
		var pts := PackedVector2Array()
		for q: Array in line: pts.append(Vector2(q[0], q[1]))
		# the outline: rounded outer edges, short steps near every corner so the shade gathers there
		var o := PackedVector2Array()
		var open := PackedFloat32Array()
		var worn := PackedFloat32Array()
		var last := pts.size() - 1
		for i in pts.size():
			var out := 0.0
			var a := Vector2.ZERO
			var b := Vector2.ZERO
			if i > 0 and i < last:
				a = (pts[i] - pts[i - 1]).normalized()
				b = (pts[i + 1] - pts[i]).normalized()
				out = b.cross(a)      # + an outer edge, - an inner corner (down the outside, the axis on the left)
			if out > 0.35:
				var cut := minf(r, minf(pts[i].distance_to(pts[i - 1]), pts[i].distance_to(pts[i + 1])) * 0.45)
				for k in 5:
					var u := k / 4.0
					o.append((pts[i] - a * cut).lerp(pts[i], u).lerp(pts[i].lerp(pts[i] + b * cut, u), u))
					open.append(1.0)
					worn.append(1.0 - absf(u - 0.5) * 0.8)
			else:
				o.append(pts[i])
				open.append(0.18 if out < -0.35 else 1.0)
				worn.append(0.0)
			if i < last:
				var d := pts[i].distance_to(pts[i + 1])
				for step: float in [0.012, 0.035, d - 0.035, d - 0.012]:
					if step > r * 1.3 and step < d - r * 1.3 and (o.size() == 0 or o[-1].distance_to(pts[i]) < step or i == 0):
						o.append(pts[i].lerp(pts[i + 1], step / d))
						open.append(1.0)
						worn.append(0.0)
		var base := v.size()
		var m := o.size()
		for i in m:
			var a := o[maxi(i - 1, 0)]
			var b := o[mini(i + 1, m - 1)]
			var d := (b - a).normalized()
			if d == Vector2.ZERO: d = Vector2(1, 0)
			var nn := Vector2(-d.y, d.x)
			var work := 1.0
			for z: Array in bands:
				if o[i].y <= float(z[0]) + 0.0005 and o[i].y >= float(z[1]) - 0.0005: work = z[2]
			var of := stuff
			for z: Array in coat:
				if o[i].y <= float(z[0]) + 0.0005 and o[i].y >= float(z[1]) - 0.0005: of = 1.0
			for k in seg + 1:
				uv.append(Vector2(of, 0))
				var t := TAU * k / seg
				v.append(at * Vector3(cos(t) * o[i].x, o[i].y, sin(t) * o[i].x))
				n.append((at.basis * Vector3(cos(t) * nn.x, nn.y, sin(t) * nn.x)).normalized())
				c.append(Color(open[i], worn[i], 1.0, work))
		for i in m - 1:
			for k in seg:
				var q := base + i * (seg + 1) + k
				ix.append_array([q, q + seg + 1, q + 1, q + 1, q + seg + 1, q + seg + 2])

	## wire of radius r along points lying in one plane (`up` across it); `ends`: how open its two ends are
	func wire(p: PackedVector3Array, r: float, closed := false, up := Vector3.BACK, seg := 12, ends := 1.0) -> void:
		var base := v.size()
		var m := p.size()
		for i in m:
			var a := p[posmod(i - 1, m)] if closed else p[maxi(i - 1, 0)]
			var b := p[posmod(i + 1, m)] if closed else p[mini(i + 1, m - 1)]
			var side := (b - a).normalized().cross(up).normalized()
			var e := 1.0 if closed else lerpf(ends, 1.0, clampf(minf(i, m - 1 - i) / 2.0, 0.0, 1.0))
			for k in seg:
				var t := TAU * k / seg
				var nn := side * cos(t) + up * sin(t)
				v.append(p[i] + nn * r)
				uv.append(Vector2(stuff, 0))
				n.append(nn)
				c.append(Color(e, 0.15, 0.0))
		for i in (m if closed else m - 1):
			for k in seg:
				var q := base + i * seg + k
				var q1 := base + i * seg + (k + 1) % seg
				var w := base + ((i + 1) % m) * seg + k
				var w1 := base + ((i + 1) % m) * seg + (k + 1) % seg
				ix.append_array([q, q1, w, q1, w1, w])

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return out

## a smooth line through points (for bent pipes)
static func curve(p: Array, per := 6) -> PackedVector3Array:
	var o := PackedVector3Array()
	var g := func(i: int) -> Vector3: return Vector3(p[clampi(i, 0, p.size() - 1)][0], p[clampi(i, 0, p.size() - 1)][1], 0)
	for i in p.size() - 1:
		for k in per: o.append((g.call(i) as Vector3).cubic_interpolate(g.call(i + 1), g.call(i - 1), g.call(i + 2), float(k) / per))
	o.append(g.call(p.size() - 1))
	return o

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
		var s := Shape.new()
		s.wire(pts, r, true)
		_links[pitch] = s.mesh()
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
	(m.material_override as ShaderMaterial).set_shader_parameter("lift", 0.13)     # (thin wire mirrors mostly the dark)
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
			# (its links are counted once: the sway draws the chain a point longer and shorter, and a link came and went with it —
			# 24.12, the user. They sit a hair closer or wider instead)
			if _mm[i]:
				var was: int = (_mm[i] as MultiMeshInstance3D).multimesh.instance_count
				if absf(a.distance_to(b) / PITCH - was) < 1.2: n = was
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
