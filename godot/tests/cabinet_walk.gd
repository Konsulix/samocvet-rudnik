extends "res://scripts/main.gd"
## Render the real screen with Chrome. See art/astra/cabinet/REPORT1.md.
## -- save=cab3d quiet screen=cabinet3d winsize=1170x2532 out=... walls=1,2,3,4,5,6,7,8
## -- save=cab3d quiet screen=museum winsize=1170x2532 bench

var room: Cabinet3D

func _ready() -> void:
	super._ready()
	if args.has("aa"):
		get_viewport().msaa_3d = Viewport.MSAA_2X if int(args.aa) == 2 else Viewport.MSAA_4X
	if args.has("bench"):
		await _measure_turn()
	elif args.has("verify"):
		await _test_entry()
	else:
		room = screen as Cabinet3D
		await _proofs()
	get_tree().quit()

func _at(yaw: float, pitch := Cabinet3D.PITCH) -> void:
	room._angle = Vector2(yaw,pitch)
	room._target = room._angle
	room._speed = Vector2.ZERO
	room._pose()

func _proofs() -> void:
	# Don't capture the loading work or a transient achievement toast.
	if not Spec.warm_done: await Spec.warmed
	for i in 12: await RenderingServer.frame_post_draw
	var out: String = args.get("out", "user://cab3d")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if args.has("turn"):
		var count := int(args.turn)
		for i in count:
			_at(TAU*i/count)
			await RenderingServer.frame_post_draw
			var file := out.path_join("turn_%04d.jpg" % i)
			if get_viewport().get_texture().get_image().save_jpg(file,.976) != OK:
				push_error("Could not save " + file)
				return
			if i % 120 == 0: print("TURN ", i, "/", count)
	else:
		for key: String in String(args.get("walls","1,2,3,4,5,6,7,8")).split(","):
			var degrees := (float(key)-1.0)*45.0
			var pitch := deg_to_rad(float(args.tilt)) if args.has("tilt") else Cabinet3D.PITCH
			_at(deg_to_rad(degrees),pitch)
			for i in 3: await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var file := out.path_join("wall_" + key + ".png")
			print("CABINET ", file, " ", img.get_size(), " ", img.save_png(file))

func _measure_turn() -> void:
	# Match the admin path: shader warm-up is over before entering the room.
	if not Spec.warm_done: await Spec.warmed
	for i in 12: await RenderingServer.frame_post_draw
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	var before := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	print("DISPLAY window ",get_window().size," rendered ",vp.get_texture().get_image().get_size()," ", RenderingServer.get_video_adapter_name())
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var t0 := Time.get_ticks_usec()
	go("cabinet3d")
	room = screen as Cabinet3D
	var built := (Time.get_ticks_usec()-t0)*.001
	await RenderingServer.frame_post_draw
	print("OPEN build %.2f ms, first draw %.2f ms" % [built,(Time.get_ticks_usec()-t0)*.001])
	for i in 60: await RenderingServer.frame_post_draw
	var after := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	print("TEXTURES before %.2f MiB, now %.2f MiB, delta %.2f MiB" % [before/1048576.,after/1048576.,(after-before)/1048576.])
	var count := int(args.get("n","480"))
	var pipelines := _pipeline_counts()
	var gpu: Array[float] = []
	var times: Array[float] = []
	var calls := Vector2i(99999,0)
	var tris := Vector2i(9999999,0)
	var calls_3d := Vector2i(99999,0)
	var tris_3d := Vector2i(9999999,0)
	var slow := 0
	var last := Time.get_ticks_usec()
	for i in count:
		_at(TAU*i/count)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := (now-last)*.001
		last = now
		times.append(dt)
		if dt > 20.:
			if slow < 8: print("HITCH ",i," ",dt," ms")
			slow += 1
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		var c := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var vc := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var vt := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		calls = Vector2i(mini(calls.x,c),maxi(calls.y,c))
		tris = Vector2i(mini(tris.x,t),maxi(tris.y,t))
		calls_3d = Vector2i(mini(calls_3d.x,vc),maxi(calls_3d.y,vc))
		tris_3d = Vector2i(mini(tris_3d.x,vt),maxi(tris_3d.y,vt))
		if i % (count / 8) == 0:
			print("SAMPLE ", i, " total ", c,"/",t," 3D ",vc,"/",vt)
	RenderingServer.viewport_set_measure_render_time(rid,false)
	print("TOTAL calls ",calls,", primitives ",tris,", VISIBLE 3D calls ",calls_3d,", primitives ",tris_3d)
	print("TURN frames ", count, ", over 20ms ",slow)
	print("TURN pipelines before ",pipelines," after ",_pipeline_counts())
	_stats("GPU",gpu)
	_stats("WALL",times)
	go("museum")
	for i in 65: await RenderingServer.frame_post_draw
	print("TEXTURES on return %.2f MiB" % (Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0))
	if args.has("repeat"):
		await _round_trips(int(args.repeat))


func _pipeline_counts() -> Dictionary:
	var counts := {}
	var prefix := "RENDERING_INFO_PIPELINE_COMPILATIONS_"
	for name_: String in ClassDB.class_get_enum_constants("RenderingServer","RenderingInfo"):
		if name_.begins_with(prefix):
			var key := ClassDB.class_get_integer_constant("RenderingServer",name_)
			counts[name_.trim_prefix(prefix)] = RenderingServer.get_rendering_info(key)
	return counts


func _round_trips(count: int) -> void:
	for i in count:
		assert(screen is Cabinet)
		go("cabinet3d")
		room = screen as Cabinet3D
		var instance: WeakRef = weakref(room)
		var geo: WeakRef = weakref(room.house)
		for j in 35: await RenderingServer.frame_post_draw
		var size := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		_at(PI*.5)
		for j in 4: await RenderingServer.frame_post_draw
		go("museum")
		for j in 35: await RenderingServer.frame_post_draw
		assert(not instance.get_ref() and not geo.get_ref())
		for asset: String in ["lodge.glb","light.png","oak.png","charts.png","valley.png","pines.png"]:
			assert(not ResourceLoader.has_cached(Cabinet3D.DIR+asset), "Still cached: " + asset)
		var left := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		print("TEST return %d: %.2f -> %.2f MiB, released house and maps" % [
			i+1,size/1048576.,left/1048576.])
	if args.has("profile"):
		for asset: String in ["lodge.glb","light.png","oak.png","charts.png","valley.png",
				"pines.png","slate.png","lime.png","sidereal.png","draught.png"]:
			var start := Time.get_ticks_usec()
			var resource := load(Cabinet3D.DIR+asset)
			print("TEST ",asset,": %.2f ms" % ((Time.get_ticks_usec()-start)*.001))
			assert(resource != null)

func _stats(label: String, data: Array[float]) -> void:
	var total := 0.
	for n in data: total += n
	data.sort()
	var count := data.size()
	print("%s mean %.3f ms, p50 %.3f, p95 %.3f, p99 %.3f, worst %.3f" % [
		label,total/count,data[count/2],data[int(count*.95)],data[int(count*.99)],data.back()])


func _swipe(a: Vector2, b: Vector2) -> void:
	# Input.parse_input_event takes window pixels, not the 390 x 844 canvas.
	var scale := Vector2(get_window().size) / get_viewport().get_visible_rect().size
	a *= scale
	b *= scale
	await _finger_drag("%f,%f>%f,%f" % [a.x,a.y,b.x,b.y])
	print("TEST drag ",room._angle, " to ",room._target," velocity ",room._speed)


func _test_entry() -> void:
	# Exercises the same button, go signal and canvas material hook as iOS.
	assert(screen is Cabinet)
	if not Spec.warm_done: await Spec.warmed
	Admin.open()
	for i in 12: await RenderingServer.frame_post_draw
	var open_room: Button
	for button: Button in Ov.holder().find_children("*","Button",true,false):
		if button.text == "Cabinet 3D": open_room = button
	assert(open_room != null and open_room.is_visible_in_tree())
	open_room.pressed.emit()
	for i in 5: await RenderingServer.frame_post_draw
	room = screen as Cabinet3D
	assert(room != null and not Ov.is_open() and Diag.where == "Cabinet3D")
	assert(is_equal_approx(room._angle.x,0.0))
	print("TEST Admin -> Cabinet3D ",get_window().size)
	for item: Node in room.find_children("*","CanvasItem",true,false):
		assert((item as CanvasItem).material != null, "Bare canvas item " + str(item))
	var names := ["stones","desk","fire","door","garden","jewels","tapestry","bench",
		"niche_0","niche_1","niche_2","carpet"]
	var heights := [0.,0.,0.,0.,.14,0.,.35,0.,1.5,1.5,1.5,0.]
	for i in names.size():
		var anchor := room.house.get_node("place_"+String(names[i])) as Node3D
		assert(anchor and anchor.get_child_count() == 0)
		assert(is_equal_approx(anchor.position.y,float(heights[i])))
		var v := Vector3(anchor.position.x,0.,anchor.position.z)
		if v.length_squared() > .001:
			assert(anchor.basis.z.dot(v)/v.length() > .999)
	print("TEST all 12 anchors, canvas materials and initial bearing")
	await _swipe(Vector2(336,380),Vector2(45,543))
	assert(room._angle.x > .4 and room._angle.y > Cabinet3D.PITCH)
	var release := room._angle.x
	for i in 22: await RenderingServer.frame_post_draw
	assert(room._angle.x > release+.01, "Inertia did not carry")
	print("TEST touch and throw ",release," -> ",room._angle.x)
	for i in 5: await _swipe(Vector2(360,246),Vector2(38,602))
	assert(is_equal_approx(room._target.y,Cabinet3D.HIGH))
	assert(room._angle.y <= Cabinet3D.HIGH+.00001 and absf(room._angle.x) <= PI)
	await _swipe(Vector2(32,664),Vector2(340,147))
	assert(is_equal_approx(room._target.y,Cabinet3D.LOW))
	assert(room._angle.y < 0.0 and room._angle.y >= Cabinet3D.LOW-.00001)
	print("TEST wrapped yaw, both tilt limits")
	Diag.show_card()
	assert(Diag.full_text().contains("Cabinet3D first draw"))
	Ov.close()
	var nav := room.find_child("tab_atlas",true,false) as Button
	assert(nav and nav.is_visible_in_tree())
	nav.pressed.emit()
	for i in 5: await RenderingServer.frame_post_draw
	assert(screen is Atlas)
	var inventory := screen.find_child("tab_museum",true,false) as Button
	assert(inventory != null)
	inventory.pressed.emit()
	for i in 10: await RenderingServer.frame_post_draw
	assert(screen is Cabinet)
	print("TEST Diag -> Atlas -> Inventory -> original Cabinet OK")
