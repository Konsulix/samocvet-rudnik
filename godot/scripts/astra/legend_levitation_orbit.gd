# One small live 3D atlas, not two screen-sized transparent worlds.
# The same spinning mesh remains in its cell when it rounds the brass.
extends Node2D

const PlaneView := preload("res://scripts/astra/legend_levitation_plane.gd")
const CELL := 112
const COLUMNS := 4
const ROWS := 3
const DIAMETERS := [44, 24, 49, 27, 35, 23, 41, 31, 51, 26]
const SMALL := [18, 29, 20, 24, 16, 19, 30, 18, 21, 26]
# Crumbs hang by the matrix all the time. A little over half are rock (body 5), the rest the mineral.
const CRUMBS := 28
const ROCK := 5

var _plane: PlaneView
var _studio: SpecStudio
var _far := Node2D.new()
var _near := Node2D.new()
var _bodies: Array[Chip] = []
var _angle := 0.19
var _order: Array[Chip] = []
var _crumbs: Array[Vector4] = []   # side -1..1, height, size, body
var _base := Vector2.ZERO
var _reach := 80.0
var _crumb_k := 0.0
var _gust := 0.0
var _time := 0.0


class Chip:
	var mesh: MeshInstance3D
	var source: Rect2
	var pivot: Vector3
	var initial: Basis
	var axis: Vector3
	var phase: float
	var diameter: float
	var at: Vector2
	var span: float
	var depth: float
	var spin := 0.0
	var small := false

	func make(geometry: ArrayMesh, i: int, rng: RandomNumberGenerator) -> void:
		mesh = MeshInstance3D.new()
		mesh.mesh = geometry
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := geometry.get_aabb()
		pivot = b.get_center()
		initial = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
		initial *= 0.96 / maxf(0.001, b.size.length())
		axis = Vector3(0.4, rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		phase = TAU * i / DIAMETERS.size() + rng.randf_range(-0.035, 0.035)
		diameter = DIAMETERS[i]
		source = Rect2(Vector2(i % COLUMNS, floorf(float(i) / COLUMNS)) * CELL, Vector2.ONE * CELL)
		turn(0.0)

	func turn(dt: float) -> void:
		spin += dt * (0.42 + 27.0 / diameter)
		var rot := Basis(axis, spin) * Basis(Vector3.UP, spin * 0.47) * initial
		var xy := source.get_center() / CELL - Vector2(COLUMNS, ROWS) * 0.5
		mesh.transform = Transform3D(rot, Vector3(xy.x, -xy.y, 0.0) - rot * pivot)


func setup(plane: PlaneView, pieces: Array[ArrayMesh], seed_value: int) -> void:
	_plane = plane
	var holder := plane.get_parent()
	holder.add_child(self)
	holder.move_child(self, plane.get_index())
	add_child(_far)
	holder.add_child(_near)
	_far.draw.connect(_draw_pass.bind(_far, false))
	_near.draw.connect(_draw_pass.bind(_near, true))
	_studio = SpecStudio.make(CELL * ROWS, Viewport.MSAA_2X, true).lite()
	_studio.vp.size = Vector2i(COLUMNS, ROWS) * CELL
	_studio.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_studio.cam.size = ROWS
	_studio.cam.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 5))
	_studio._lights[0].shadow_enabled = false
	_studio.env.tonemap_exposure = 1.53
	_studio.env.ambient_light_energy = 0.9
	_studio._lights[3].light_energy = 0.64
	add_child(_studio.vp)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 413
	for i in pieces.size():
		var body := Chip.new()
		body.make(pieces[i], i, rng)
		_bodies.append(body)
		_order.append(body)
		_studio.stage.add_child(body.mesh)
		# A smaller companion uses the same live cell half a turn later.
		var chip := Chip.new()
		chip.source = body.source
		chip.phase = body.phase + PI + 0.31
		chip.diameter = SMALL[i]
		chip.small = true
		_order.append(chip)
	for i in CRUMBS:
		# Most drift beside the matrix, a few below it: loose, never a string of beads.
		var side := 1.0 if i % 2 else -1.0
		var x := side * (rng.randf_range(0.72, 1.5) if i % 7 < 5 else rng.randf_range(0.05, 0.7))
		var rock := i % 9 < 5
		var body := ROCK if rock else [0, 2, 4, 7, 8][i % 5] as int
		var size := rng.randf_range(4.0, 8.5) if i % 4 else rng.randf_range(9.0, 14.0)
		_crumbs.append(Vector4(x, rng.randf(), size, body))


# base: the lowest point of the floating stone; reach: its half width; both in card points.
func crumbs(base: Vector2, reach: float, k: float) -> void:
	_base = base
	_reach = reach
	_crumb_k = k


func fly(dt: float, t: float, width: float, height: float, rim: float, burst: float) -> void:
	_time = t
	_gust = burst
	# Common angular velocity keeps the order even when tapped repeatedly.
	_angle = fposmod(_angle + dt * (0.32 + 0.69 * burst), TAU)
	for body in _bodies:
		body.turn(dt * (1.0 + burst * 2.1))
	modulate.a = smoothstep(0.0, 0.19, t)
	_near.modulate.a = modulate.a
	for c in _order:
		var a := c.phase + _angle
		var side := cos(a)
		var front := sin(a)
		var sway := sin(0.77 * t + c.phase * 5.0)
		# A broad turn gives the returning pieces time outside the brass.
		# At the layer change each silhouette clears the rim by half its span.
		var edge := minf(38.0, c.diameter * 1.08)
		var radius := width * 0.5 + 2.0 + edge * 0.52
		var x := side * (radius * (1.0 + 0.15 * front * front) + burst * (6.0 + 48.0 * front * front))
		# One steep ring over the whole card, as in the first levitation: high on the left, low on the right,
		# so the pieces come across the brass at its upper left and lower right.
		var sweep := 0.45 + 0.27 * side - 0.016 * sin(2.0 * a) + (0.05 + 0.025 * sin(c.phase * 4.0)) * front
		if c.small: sweep = 0.43 + 0.25 * side - (0.075 + 0.03 * cos(c.phase * 3.0)) * front
		var y := height * sweep + 9.0 * sway + (11.0 + 19.0 * absf(side)) * sin(c.phase * 7.0 + (1.9 if c.small else 0.0))
		y += ((y - rim * 0.55) * 0.27 - 12.0) * burst
		# In front of the panel's words only its corner is crossed; beside the card the ring runs free.
		var free := smoothstep(0.52, 0.86, absf(side)) if front > 0.0 else 1.0
		y = clampf(y, lerpf(86.0, 40.0, free), lerpf(rim - 33.0, height - 60.0, free))
		c.at = _plane.project_point(Vector2(width * 0.5 + x, y))
		c.depth = front * (0.76 if c.small else 1.0)
		c.span = lerpf(edge, c.diameter * 1.12, smoothstep(0.0, 0.85, front))
		c.span *= 1.0 + minf(front, 0.0) * 0.22 + 0.10 * burst
	_order.sort_custom(_by_depth)
	_far.queue_redraw()
	_near.queue_redraw()


static func _by_depth(a: Chip, b: Chip) -> bool:
	return a.depth < b.depth


func _draw_pass(layer: Node2D, front: bool) -> void:
	var atlas := _studio.vp.get_texture()
	for c in _order:
		if (c.depth > 0) != front: continue
		var d := Vector2.ONE * c.span
		layer.draw_set_transform(c.at)
		if front:
			var shade := Vector2(3.0, 8.0) * c.depth
			layer.draw_texture_rect_region(atlas, Rect2(shade - 0.5 * d, d), c.source, Color(0.04, 0.02, 0.01, 0.22))
		layer.draw_texture_rect_region(atlas, Rect2(-0.5 * d, d), c.source)
	if front and _crumb_k > 0.01: _draw_crumbs(layer, atlas)
	layer.draw_set_transform(Vector2.ZERO)


func _draw_crumbs(layer: Node2D, atlas: Texture2D) -> void:
	for i in _crumbs.size():
		var g := _crumbs[i]
		var phase := i * 7.61
		var out := absf(g.x)
		# Under the matrix they keep below its edge; past its sides they may hang higher.
		var x := g.x * (_reach + 6.0) + signf(g.x) * 26.0 * _gust * (0.4 + out)
		var y := lerpf(8.0 + 26.0 * g.y, 22.0 - 118.0 * g.y, smoothstep(0.62, 1.05, out))
		x += 5.0 * sin(phase + _time * 0.61)
		y += 5.5 * sin(phase * 1.7 + _time * 0.93) + (g.y - 0.65) * 34.0 * _gust
		var d := Vector2.ONE * g.z * 1.8
		layer.draw_set_transform(_plane.project_point(_base + Vector2(x, y)), phase + 0.23 * _time * (1.0 if i % 2 else -1.0))
		layer.draw_texture_rect_region(atlas, Rect2(-0.5 * d, d), _bodies[int(g.w)].source, Color(1, 1, 1, _crumb_k))


func _exit_tree() -> void:
	if is_instance_valid(_near): _near.queue_free()
