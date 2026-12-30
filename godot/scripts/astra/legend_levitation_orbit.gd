# One small live 3D atlas, not two screen-sized transparent worlds.
# The same spinning mesh remains in its cell when it rounds the brass.
extends Node2D

const PlaneView := preload("res://scripts/astra/legend_levitation_plane.gd")
const CELL := 112
const COLUMNS := 4
const ROWS := 3
const DIAMETERS := [44, 24, 49, 27, 35, 23, 41, 31, 51, 26]
const SMALL := [12, 21, 14, 17, 10, 13, 22, 12, 15, 18]

var _plane: PlaneView
var _studio: SpecStudio
var _far := Node2D.new()
var _near := Node2D.new()
var _bodies: Array[Chip] = []
var _angle := 0.19
var _order: Array[Chip] = []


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


func fly(dt: float, t: float, width: float, rim: float, burst: float) -> void:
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
		var edge := minf(26.0, c.diameter * 0.82)
		var radius := width * 0.5 + 2.0 + edge * 0.52
		var x := side * (radius * (1.0 + 0.15 * front * front) + burst * (6.0 + 48.0 * front * front))
		var slope := 0.235 * side - 0.032 * sin(2.0 * a)
		var sweep := 0.51 + slope + (0.28 + 0.06 * sin(c.phase * 4.0)) * front
		if c.small: sweep = 0.48 + 0.045 * side - (0.16 + 0.055 * cos(c.phase * 3.0)) * front
		var y := rim * sweep + 9.0 * sway + 11.0 * sin(c.phase * 7.0)
		y += ((y - rim * 0.55) * 0.27 - 12.0) * burst
		y = clampf(y, 86.0, rim - 33.0)
		c.at = _plane.project_point(Vector2(width * 0.5 + x, y))
		c.depth = front * (0.76 if c.small else 1.0)
		c.span = lerpf(edge, c.diameter * 1.12, smoothstep(0.0, 0.85, front))
		c.span *= 1.0 + minf(front, 0.0) * 0.32 + 0.10 * burst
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
	layer.draw_set_transform(Vector2.ZERO)


func _exit_tree() -> void:
	if is_instance_valid(_near): _near.queue_free()
