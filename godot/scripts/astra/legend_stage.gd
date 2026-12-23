# Shared, non-interactive canvas. Controls continue to handle their own input.
@abstract
extends Node2D

const Meter := preload("res://scripts/astra/card_legend_meter.gd")
var card: Control
var view: Control
var stone: Node3D
var cam: Camera3D
var info: Control
var box: VBoxContainer
var title_label: Control     # (ours, 24.12: the strip the name slides in, TitleStrip - moving the label itself, the two shifts added up)
var price: Label
var buttons: Array[Control] = []
var inner: Node3D
var bounds: AABB
var source: Vector3
var heart: Vector3
var tips: Array[Vector3] = []
var reach: float
var width: float
var rim: float
var seconds := 0.0
var _meter: Node
var _setup_step := 0
var _setup := Setup.new()
var _poses: Dictionary = {}
var _debounce := 0.0
var _pending_tap := false


# A texture upload may itself need the next render frame. Never join a
# running worker from _exit_tree. A static coroutine keeps only the resource
# builder and the completion flag alive if the player closes the card.
class Setup:
	var ready := false
	var builder: RefCounted


# A separate script lets the worker load the mesh code as well as running
# it. The arguments contain copies of specimen-space data, never scene nodes.
class Geometry:
	var result: RefCounted

	func generate(path: String, parameters: Array) -> void:
		result = load(path).new()
		result.callv(&"build", parameters)


static func _start_setup(tree: SceneTree, state: Setup, build: Callable) -> void:
	state.builder = build.get_object() as RefCounted
	var task := WorkerThreadPool.add_task(build, false, "Astra legendary material")
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	state.builder = null
	state.ready = true


# Save the live state, including layout changes made by a container between frames.
class Pose:
	var rest: Vector2
	var placed: Vector2
	var dimensions: Vector2
	var pivot: Vector2
	var size_scale: Vector2
	var angle: float
	var tint: Color
	var layer: int

	func _init(item: Control) -> void:
		rest = item.position
		placed = rest
		dimensions = item.size
		pivot = item.pivot_offset
		size_scale = item.scale
		angle = item.rotation
		tint = item.modulate
		layer = item.z_index

	func refresh(item: Control) -> void:
		if not placed.is_equal_approx(item.position):
			rest = item.position
			dimensions = item.size

	func restore(item: Control) -> void:
		refresh(item)
		item.pivot_offset = pivot
		item.scale = size_scale
		item.rotation = angle
		item.modulate = tint
		item.position = rest
		# Setting Control.position also recomputes the far anchors. Correct
		# sub-pixel rounding before it can accumulate over repeated cycles.
		if item.size != dimensions:
			item.size = dimensions
		item.z_index = layer


func install(ctx: Dictionary, label: String) -> void:
	card = ctx.card
	view = ctx.view
	stone = ctx.stone
	cam = ctx.cam
	info = ctx.info
	box = ctx.box
	price = ctx.price
	title_label = ctx.name
	_meter = Meter.begin(ctx, label)
	_locate()
	_start_setup(card.get_tree(), _setup, setup_job())
	z_index = 4
	card.add_child(self)
	if view.has_signal("tapped"):
		view.connect("tapped", _on_tap)


func _on_tap(_at: Variant = null) -> void:
	# Don't lose a quick tap while the worker is preparing the materials.
	if _setup_step <= 3:
		_pending_tap = true
	elif _debounce <= 0.0:
		_debounce = 0.24
		touch()


func _process(delta: float) -> void:
	if not is_instance_valid(stone) or not is_instance_valid(cam) or not is_instance_valid(view):
		queue_free()
		return
	var started := Time.get_ticks_usec() if _meter else 0
	if _setup_step == 0:
		for item in info.find_children("*", "Button", true, false):
			buttons.append(item as Control)
		inner = Node3D.new()
		inner.name = "Legend"
		# Register surfaces before their first visible draw.
		inner.visible = false
		stone.add_child(inner)
		_setup_step += 1
	elif _setup_step <= 3 and _setup.ready:
		prepare(_setup_step)
		_setup_step += 1
		if _setup_step == 4:
			inner.visible = true
	elif _setup_step > 3:
		width = card.size.x
		rim = point(info, Vector2.ZERO).y
		if _pending_tap:
			_pending_tap = false
			_on_tap()
		var dt := minf(0.05, delta)
		seconds += dt
		_debounce -= dt
		advance(dt)
		queue_redraw()
	if _meter:
		_meter.account(started)


func _draw() -> void:
	if _setup_step > 3 and seconds > 0.0:
		var started := Time.get_ticks_usec() if _meter else 0
		paint()
		if _meter:
			_meter.account(started)


# Only node transforms and cached bounds. No mesh/texture readback.
func _locate() -> void:
	var local := stone.global_transform.affine_inverse()
	var boxes: Array[AABB] = []
	for item in stone.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		if mesh.mesh == null or not mesh.visible:
			continue
		var b := (local * mesh.global_transform) * mesh.get_aabb()
		if not b.has_surface():
			continue
		bounds = b if boxes.is_empty() else bounds.merge(b)
		boxes.append(b)
	if boxes.is_empty():
		bounds = AABB(-Vector3.ONE, Vector3.ONE * 2.0)
	reach = bounds.size[bounds.size.max_axis_index()]
	heart = bounds.get_center() - Vector3.UP * bounds.size.y * 0.17
	source = heart + Vector3.UP * bounds.size.y * 0.45
	var best := -INF
	for b in boxes:
		if b.size.y < bounds.size.y * 0.18 or b.end.y < bounds.get_center().y:
			continue
		var p := b.get_center() + Vector3.UP * b.size.y * 0.26
		var score := b.end.y + 0.15 * b.size.y
		tips.append(p)
		if score > best:
			source = p
			best = score
	# Large merged druses: the upper growths help locate an off-axis crown.
	var grown: Dictionary = stone.get_meta("grown", {})
	for entries in grown.values():
		for entry in entries:
			if not entry is Array or entry.is_empty() or not entry[0] is Vector3:
				continue
			var p: Vector3 = entry[0]
			if p.y > heart.y and bounds.grow(0.06 * reach).has_point(p):
				tips.append(p)
				if p.y > source.y and absf(p.x - source.x) < 0.28 * reach:
					source = p.lerp(heart, 0.18)


func project(p: Vector3) -> Vector2:
	var pixels := cam.unproject_position(stone.to_global(p))
	var view_size := cam.get_viewport().get_visible_rect().size
	return point(view, pixels / view_size)


func point(item: Control, uv := Vector2(0.5, 0.5)) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * (item.get_global_transform_with_canvas() * (uv * item.size))


func pose(item: Control, offset: Vector2, factor := Vector2.ONE, turn := 0.0, tint := Color.WHITE, lift := false) -> void:
	if not is_instance_valid(item):
		return
	if not _poses.has(item):
		_poses[item] = Pose.new(item)
	var saved: Pose = _poses[item]
	saved.refresh(item)
	item.pivot_offset = item.size * 0.5
	item.position = saved.rest + offset
	saved.placed = item.position
	item.scale = saved.size_scale * factor
	item.rotation = saved.angle + turn
	item.modulate = saved.tint * tint
	if lift:
		item.z_index = saved.layer + 6


func release(item: Control) -> void:
	if _poses.has(item):
		if is_instance_valid(item):
			_poses[item].restore(item)
		_poses.erase(item)


func release_all() -> void:
	for item in _poses:
		if is_instance_valid(item):
			_poses[item].restore(item)
	_poses.clear()


func _exit_tree() -> void:
	release_all()
	if is_instance_valid(_meter) and _meter.is_inside_tree():
		_meter.queue_free()
	if is_instance_valid(inner) and not inner.is_queued_for_deletion():
		inner.queue_free()


static func pulse(t: float, start: float, rise: float, fall: float, end: float) -> float:
	return smoothstep(start, rise, t) * (1.0 - smoothstep(fall, end, t))


@abstract func setup_job() -> Callable
@abstract func prepare(step: int) -> void
@abstract func advance(dt: float) -> void
@abstract func paint() -> void
@abstract func touch() -> void
