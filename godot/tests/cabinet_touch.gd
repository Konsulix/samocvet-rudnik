extends "res://tests/cabinet_walk.gd"
## Every thing of the room under a real finger: does it move, does it come to rest where it was. Pictures of the fire,
## a lantern and the book: `res://tests/cabinet_touch.tscn -- save=x quiet fill=14 screen=museum winsize=1170x2532 out=...`

func _ready() -> void:

	await super._ready()


func _proofs() -> void:
	await _settled()
	for i in 20: await RenderingServer.frame_post_draw
	var out := String(args.get("out", "user://cabtouch"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var missed: Array[String] = []
	var moved := 0
	for path: String in ([] if args.has("looks") else room.life.props.keys()):
		var n := room.house.get_node(path) as Node3D
		var c := n.global_transform * (room.life._boxes[path] as AABB).get_center()
		_at(atan2(c.x, -c.z), clampf(atan2(c.y - 1.6, 5.0), Cabinet3D.LOW, Cabinet3D.HIGH))
		var cam := room._camera
		var spot := cam.unproject_position(c)
		var got := room.life.hit(cam.project_ray_origin(spot), cam.project_ray_normal(spot))
		if String(got.get("id", "")) != path:
			missed.append("%s (%s in front)" % [path.get_file(), String(got.get("id", "-")).get_file()])
			continue
		var before := n.transform
		room.life.touch(path, got.point, cam.global_basis.x)
		for i in 5: await RenderingServer.frame_post_draw
		if n.transform.is_equal_approx(before) and not path.ends_with("geode"): push_error("Does not move: " + path)
		else: moved += 1
		(room.life._springs.get(path, {}) as Dictionary).a = 0.0
		(room.life._springs.get(path, {}) as Dictionary).v = 0.0
		for i in 2: await RenderingServer.frame_post_draw
		if not n.transform.is_equal_approx(before): push_error("Not back at rest: " + path)
	print("TOUCH moved ", moved, " of ", room.life.props.size(), "; hidden: ", ", ".join(missed))
	_at(PI * .5, -.05)
	await RenderingServer.frame_post_draw
	await _finger_tap(room._camera.unproject_position(Vector3(3.6, .5, 0)))
	assert(room.life._heat == 0.0, "The fire itself answers")
	await _finger_tap(room._camera.unproject_position(Vector3(3.2, .42, -1.28)))
	assert(room.life._logs.size() == 1, "No log")
	var billet := room.life._logs[0].mesh.surface_get_arrays(0)
	var outward := 0.0
	for i in (billet[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		outward += signf((billet[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i].dot((billet[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]))
	print("TOUCH billet faces out: ", outward / (billet[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	for i in 8:
		_save(out, "log_%d" % i)
		for j in 3: await RenderingServer.frame_post_draw
	for i in 6:
		for j in [8, 12, 12, 14, 45, 150][i]: await RenderingServer.frame_post_draw
		_save(out, "fire_%d" % i)
	assert(room.life._stir > .4, "The log does not burn")
	_at(-PI * .75, .0)
	await RenderingServer.frame_post_draw
	_save(out, "lamp_0")
	await _finger_tap(room._camera.unproject_position(room.life._lamp_at[2]))
	for j in 9: await RenderingServer.frame_post_draw
	_save(out, "lamp_1")
	assert(absf(room.life._sway[2].w) > .02 or absf(room.life._sway[1].w) > .02, "The lantern hangs still")
	_at(PI * .25, -.1)
	await RenderingServer.frame_post_draw
	_save(out, "desk")
	for id: String in Cabinet3D.Life.LAMPS:
		var n := room.house.get_node(id) as Node3D
		var c := n.global_transform * (room.life._boxes[id] as AABB).get_center()
		_at(atan2(c.x, -c.z), -.1)
		await RenderingServer.frame_post_draw
		await _finger_tap(room._camera.unproject_position(c))
		for i in 20: await RenderingServer.frame_post_draw
		_save(out, "off_" + id.get_file())
		assert(Cabinet3D.Life._out.has(id), "The lamp stays lit: " + id)
		await _finger_tap(room._camera.unproject_position(c))
		for i in 30: await RenderingServer.frame_post_draw
		assert(not Cabinet3D.Life._out.has(id))
	_at(PI * .25, -.1)
	await RenderingServer.frame_post_draw
	await _finger_tap(room._camera.unproject_position(room.book.to_global(Vector3(.2, .06, -.2))))
	assert(room._reading, "The book did not open")
	for j in 60: await RenderingServer.frame_post_draw
	_save(out, "book_0")
	await _finger_tap(room._camera.unproject_position(room.book.to_global(Vector3(.2, .06, -.2))))
	for j in 10: await RenderingServer.frame_post_draw
	_save(out, "book_1")
	for j in 60: await RenderingServer.frame_post_draw
	_save(out, "book_2")
	assert(room.book.spread == 1, "The leaf did not turn")
	await _finger_tap(Vector2(room.size.x * .5, room.size.y * .12 + 60))
	for j in 50: await RenderingServer.frame_post_draw
	assert(not room._reading and room._over == 0.0, "Still over the book")
	_at(-PI * .25, -.05)
	await RenderingServer.frame_post_draw
	await _finger_tap(room._camera.unproject_position(room.wheel.to_global(Vector3(0, .1, .3))))
	assert(room._reading and room._watching, "The machine does not call the eye")
	for j in 60: await RenderingServer.frame_post_draw
	_save(out, "bench_0")
	await _finger_tap(room._camera.unproject_position(room.wheel.hand.global_position))
	assert(room.wheel.hand._touch >= 0.0 and room._reading, "The hand close by does not answer")
	for j in 40: await RenderingServer.frame_post_draw
	_save(out, "bench_1")
	await _finger_tap(Vector2(room.size.x * .85, room.size.y * .3))
	for j in 50: await RenderingServer.frame_post_draw
	assert(not room._reading and room._over == 0.0, "Still over the bench")
	print("TOUCH fire, lantern, book, bench: ok")


func _save(out: String, id: String) -> void:
	get_viewport().get_texture().get_image().save_png(out.path_join(id + ".png"))
