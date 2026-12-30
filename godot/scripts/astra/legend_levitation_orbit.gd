# One small live 3D atlas, not two screen-sized transparent worlds.
# The same spinning mesh remains in its cell when it rounds the brass.
extends Node2D

const PlaneView := preload("res://scripts/astra/legend_levitation_plane.gd")
const CELL := 112
const SIDE := 4
const DIAMETERS := [57, 28, 39, 30, 51, 35, 58, 31, 47, 51, 25, 45]

var _plane: PlaneView
var _studio: SpecStudio
var _far := Node2D.new()
var _near := Node2D.new()
var _bodies: Array[Chip] = []
var _angle := 0.13
var _time := 0.0
var _grains: Array[Vector3] = []
var _order: Array[Chip] = []
var _floor := 0.0
var _width := 0.0
var _small := 0.0
var _gust := 0.0


class Chip:
	var mesh := MeshInstance3D.new()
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

	func make(geometry: ArrayMesh, i: int, rng: RandomNumberGenerator) -> void:
		mesh.mesh = geometry
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b := geometry.get_aabb()
		pivot = b.get_center()
		initial = Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
		initial *= 0.96 / maxf(0.001, b.size.length())
		axis = Vector3(0.4, rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		phase = TAU * i / DIAMETERS.size() + rng.randf_range(-0.035, 0.035)
		diameter = DIAMETERS[i] if i < DIAMETERS.size() else 9.0
		source = Rect2(Vector2(i % SIDE, floorf(float(i) / SIDE)) * CELL, Vector2.ONE * CELL)
		turn(0.0)

	func turn(dt: float) -> void:
		spin += dt * (0.52 + 39.0 / diameter)
		var rot := Basis(axis, spin) * Basis(Vector3.UP, spin * 0.47) * initial
		var xy := source.get_center() / CELL - Vector2.ONE * (SIDE * 0.5)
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
	_studio = SpecStudio.make(CELL * SIDE, Viewport.MSAA_2X, true).lite()
	_studio.cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_studio.cam.size = SIDE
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
		if i < DIAMETERS.size(): _order.append(body)
		_studio.stage.add_child(body.mesh)
	# Faster, lighter splinters peel off the two shoulders first.
	_grains = [Vector3(-0.74, 1.15, 16), Vector3(0.92, 1.45, 28),
			Vector3(-0.62, 1.71, 23), Vector3(0.71, 1.22, 14)]
	for i in 24:
		var x := (i + rng.randf_range(0.1, 0.9)) / 12.0 - 1.0
		_grains.append(Vector3(x, rng.randf_range(0.24, 1), rng.randf_range(4.0, 14.5)))


func fly(dt: float, t: float, width: float, rim: float, ground: float, rise: float,
		fines: float, travel: float, burst: float, speed: float) -> void:
	_time = t
	_floor = ground
	_width = width
	_small = fines
	_gust = burst
	# Common angular velocity keeps the order even when tapped repeatedly.
	# Travel starts only when the ellipse already clears the entire case.
	_angle += dt * travel * (speed + 0.66 * burst)
	for i in _bodies.size():
		var c := _bodies[i]
		c.turn(dt * (rise + burst * 2.1 + (0.43 * fines if i >= DIAMETERS.size() else 0.0)))
		if i >= DIAMETERS.size(): continue
		var a := c.phase + _angle
		var side := cos(a)
		var front := sin(a)
		var light := 1.0 - c.diameter / 62.0
		var u := clampf(rise + 0.35 * light * rise * (1.0 - rise) + 0.57 * burst, 0.0, 1.0)
		var radius := width * 0.5 + 4.0 + c.diameter * 0.56
		var x := side * lerpf(124.0, radius, u)
		var sweep := 0.53 + 0.265 * side + (0.18 + 0.145 * sin(4.5 * i)) * front - 0.055 * sin(a * 2.0)
		var y := rim * sweep + 23.0 * sin(t * 0.91 + 7.3 * i) + 15.0 * cos(i * 5.2)
		y = lerpf(ground + 4.0 * sin(i * 7.3), clampf(y, 88.0, rim - 36.0), u)
		x += side * (19.0 + 29.0 * light) * burst
		y += maxf(78.0 - y, (y - rim * 0.56) * 0.22 - 27.0) * burst
		c.at = _plane.project_point(Vector2(width * 0.5 + x, y))
		c.depth = front
		c.span = c.diameter * (0.24 + 0.76 * u) * (1.0 + 0.13 * front + 0.09 * burst)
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
	if not front: return
	for i in _grains.size():
		var g := _grains[i]
		var side := signf(g.x)
		var phase := i * 7.61
		var u := _small * (1.0 + (1.0 - _small) * (0.53 * g.y - g.z * 0.025))
		var dx := 85.0 * g.x + side * (30.0 + 32.0 * g.y + 32.0 * _gust) * u
		dx += sin(phase + _time * 1.52) * (12.0 * u + _gust * 20.0)
		var dy := -g.y * (80.0 + 105.0 * absf(g.x) + 30.0 * _gust) * u
		var tremor := 4.0 * _small * (1.0 - _small)
		dy += tremor * sin(phase + _time * 26.0)
		dx += tremor * cos(phase + _time * 19.0)
		dy += sin(phase - 1.9 * _time) * (9.0 * u) + 6.0 * cos(phase)
		var p := _plane.project_point(Vector2(_width * 0.5 + dx, maxf(83.0, _floor + dy)))
		var d := Vector2.ONE * g.z * (0.51 + 0.55 * u)
		layer.draw_set_transform(p, phase + 0.62 * u * sin(phase + _time))
		layer.draw_texture_rect_region(atlas, Rect2(-d * 0.5, d), _bodies[12 + i % 4].source)
	layer.draw_set_transform(Vector2.ZERO)


func _exit_tree() -> void:
	if is_instance_valid(_near): _near.queue_free()
