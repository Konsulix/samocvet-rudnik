extends "res://tests/cabinet_walk.gd"
## With --fixed-fps 60, then -- save=cab3d quiet fill=14 winsize=1170x2532
## screen=stones nights=rain,moon,storm check out=...   (real room taps)
## screen=museum weather=rain film out=...             (900 frames)
## screen=stones nights=moon,storm out=...             (single frames)
## screen=stones weather=rain profile                  (without --fixed-fps)

const FPS := 60
const TOUCH_FRAME := 540
var _heard := 0


func _proofs() -> void:
	if not Spec.warm_done: await Spec.warmed
	await _settled()
	await _drain_previews()
	for i in 45: await RenderingServer.frame_post_draw
	_at(-PI * .25, -.06)
	var out := String(args.get("out", "user://water"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	if args.has("check"):
		await _check()
	elif args.has("climb"):
		await _climbing(out)
	elif args.has("profile"):
		await _profile()
	else:
		await _record(out)


func _check() -> void:
	var wheel := room.wheel
	var cam := room._camera
	var hand := wheel.hand
	# bench.py / cabinet_drive.gdshaderinc: no vertex sharing or
	# re-indexing between parts. Check both ends of the moving shaft.
	var machine := wheel.get_parent() as MeshInstance3D
	var arrays := machine.mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(ids.size() == pos.size() and pos.size() == 64392)
	for i in ids.size(): assert(i == ids[i])
	var crank := AABB(pos[7260*3],Vector3.ZERO)
	for i in range(7260*3,8016*3): crank = crank.expand(pos[i])
	assert(absf(crank.position.x / wheel.UNIT + 2.251) < .001)
	assert(absf(crank.end.x / wheel.UNIT + 1.811) < .001)
	assert(absf(pos[6636*3].x / wheel.UNIT + 1.705) < .001)
	for i in 7:
		_at(i * PI / 4., -.06)
		assert(not hand.touch(cam, room.size * .5), "Hand across a different wall")
	_at(-PI*.25, -.06)
	var spot := cam.unproject_position(hand.global_position)
	assert(room.places.hit(spot) == "")
	await _swipe(spot, spot+Vector2(117,1))
	await RenderingServer.frame_post_draw
	assert(hand._touch < 0.0 and absf(room._angle.x + PI*.25) > .15)
	_at(-PI*.25, -.06)
	spot = cam.unproject_position(hand.global_position)
	room._press(0, true, spot)
	room._drag(0, spot+Vector2(28,0))
	room._drag(0, spot)
	room._press(0, false, spot)
	assert(hand._touch < 0.0)
	_at(-PI*.25, -.06)
	await RenderingServer.frame_post_draw
	_heard = 0
	hand.dripped.connect(_drip)
	await _finger_tap(cam.unproject_position(hand.global_position))
	assert(hand._touch >= 0.0 and room._going.is_empty())
	var start := wheel.angle
	var first := wheel.speed
	for i in 75: await RenderingServer.frame_post_draw
	assert(wheel.angle > start+.4 and wheel.speed < .55*first)
	assert(hand.released() and not hand._grip.visible and hand._drops.visible_instance_count > 20)
	# Even on the coast the gear teeth keep their phases.
	for part: String in ["wheel", "pulley", "output_gear"]:
		var ratio: float = {"wheel":1., "pulley":357./62., "output_gear":399./62.}[part]
		var cs := wheel.metal.get_shader_parameter(part) as Vector2
		assert(cs.is_equal_approx(Vector2.from_angle(wheel.angle * ratio)))
	var travel: float = wheel.metal.get_shader_parameter("belt_travel")
	assert(is_equal_approx(travel, fposmod(.714 * 16. * wheel.angle / 5.64118472, 1.)))
	assert(_heard == 0)
	await _finger_tap(cam.unproject_position(hand.global_position))
	for i in 65: await RenderingServer.frame_post_draw
	assert(_heard == 1 and wheel.speed < .17)
	for i in 60: await RenderingServer.frame_post_draw
	assert(not hand.released() and hand._grip.visible and hand._touch < 0.0 and _heard == 1)
	assert(wheel.speed > .79 and hand.position.distance_to(wheel.grip()) < .0001)
	assert(room._going.is_empty() and not Ov.is_open())
	print("WATER ",room.weather," drag, tap, coast, single drip and return OK")


func _drip() -> void:
	_heard += 1


func _profile() -> void:
	# Same bench, Chrome and smoothing with the two calls removed/included.
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	var wheel := room.wheel
	print("WATER display ", vp.get_texture().get_image().get_size(), " ", RenderingServer.get_video_adapter_name())
	for mode: String in ["hidden", "turn", "release"]:
		wheel.hand.visible = mode != "hidden"
		for i in 35: await RenderingServer.frame_post_draw
		var calls := Vector2i(99999,0)
		var tris := Vector2i(9999999,0)
		var gpu: Array[float] = []
		var times: Array[float] = []
		var pipelines := _pipeline_counts()
		var last := Time.get_ticks_usec()
		var slow := 0
		if mode == "release":
			var hit := wheel.hand.touch(room._camera, room._camera.unproject_position(wheel.hand.global_position))
			assert(hit)
		for i in 300:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			var dt := (now-last)*.001
			last = now
			times.append(dt)
			if dt > 20.: slow += 1
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			var c := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			var n := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
			calls = Vector2i(mini(calls.x,c),maxi(calls.y,c))
			tris = Vector2i(mini(tris.x,n),maxi(tris.y,n))
		var tex := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.
		print("WATER ",mode," 3D ",calls," tris ",tris," tex %.2f MiB, slow "%tex,slow,"/300, pipelines stable ",pipelines==_pipeline_counts())
		_stats("GPU",gpu)
		_stats("WALL",times)


## The rain over the wrist, close by: 11 s, a finger at 6. `climb` with --fixed-fps 60, frames at 30 a second.
func _climbing(out: String) -> void:
	var hand := room.wheel.hand
	var most := 0
	for i in 660:
		_camera_at(11.5)
		if i == 360: assert(hand.touch(room._camera, room._camera.unproject_position(hand.global_position)))
		await RenderingServer.frame_post_draw
		most = maxi(most, hand._rain.size())
		if i % 2 == 0:
			var im := get_viewport().get_texture().get_image()
			im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_BILINEAR)
			im.save_jpg(out.path_join("c%03d.jpg" % (i / 2)), .95)
		if i % 120 == 0: print("WATER climbing ", hand._rain.size(), " ", hand._rain.map(func(d: Dictionary) -> String: return "%.2f/%.3f" % [float(d.t), (d.at as Vector3).y]))
	assert(most >= 4)


func _camera_at(t: float) -> void:
	# The game has no zoom at the bench. Only this test carries the eye
	# forward. Keep both the real game camera and the plates it projects.
	var approach := smoothstep(2.15, 6.35, t)
	var yaw := -PI*.25 - .031 - .122*smoothstep(.15,3.8,t)
	_at(yaw, -.064-.028*smoothstep(.3,3.3,t))
	var cam := room._camera
	var wheel := room.wheel
	var dolly := smoothstep(6.35, 15., t)
	var point := wheel.to_global(Vector3(-4.18-.23*dolly,1.39+.14*dolly,1.68-.24*dolly))
	var target := wheel.to_global(Vector3(-2.117,.735,-1.05))
	var near := Transform3D(Basis.IDENTITY,point).looking_at(target)
	cam.global_transform = cam.global_transform.interpolate_with(near, 1.72*approach/(1.+.72*approach))
	cam.fov = lerpf(75.,49.5,approach)
	room.places.follow()


func _record(out: String) -> void:
	var wheel := room.wheel
	var cam := room._camera
	wheel.set_process(false)
	wheel.angle = .38
	wheel.speed = wheel.RATE
	wheel.hand._time = 0.0
	wheel.hand._lag = wheel.grip()
	for j in FPS: wheel._process(1.0/FPS)
	var film := args.has("film")
	var finger := Vector2.ZERO
	_heard = 0
	wheel.hand.dripped.connect(_drip)
	for i in 15*FPS:
		wheel._process(1.0/FPS)
		_camera_at(float(i)/FPS)
		if i == TOUCH_FRAME-3 or i == TOUCH_FRAME:
			var e := InputEventScreenTouch.new()
			e.pressed = i < TOUCH_FRAME
			if e.pressed: finger = cam.unproject_position(wheel.hand.global_position)
			e.position = finger * Vector2(get_window().size) / get_viewport().get_visible_rect().size
			Input.parse_input_event(e)
		if not film:
			if i != (418 if room.weather == "moon" else 505): continue
			await RenderingServer.frame_post_draw
			var still := out.path_join("hand1_" + room.weather + ".png")
			var error := get_viewport().get_texture().get_image().save_png(still)
			assert(error == OK)
			print("WATER ", still)
			return
		await RenderingServer.frame_post_draw
		if i == TOUCH_FRAME+3:
			assert(wheel.hand._touch >= 0.0)
			print("WATER tap ",finger," at frame ",TOUCH_FRAME)
		if i % FPS == 0: print("WATER ",i," / ",15*FPS)
		var path := out.path_join("touch%03d.jpg" % i)
		var result := get_viewport().get_texture().get_image().save_jpg(path,.981)
		assert(result == OK, "Could not save " + path)
	assert(_heard == 1 and wheel.hand._touch < 0.0)
	print("WATER finished ", room.weather,", one touch, one sound, drive resumed")
