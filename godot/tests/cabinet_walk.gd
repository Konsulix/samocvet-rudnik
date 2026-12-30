extends "res://scripts/main.gd"
## Render the real screen with Chrome. See art/astra/cabinet/REPORT3.md.
## -- save=cab3d quiet screen=museum winsize=1170x2532 out=... walls=1,2,3,4,5,6,7,8
## -- save=cab3d quiet screen=stones winsize=1170x2532 bench

var room: Cabinet3D
const Specimens := preload("res://tests/cabinet_specimens.gd")
const Weather := Cabinet3D.Weather
const MAPS := {
	"light.png": ["rain"], "inlay.png": ["rain"], "runnels.png": ["rain"],
	"valley.png": ["rain","moon"], "pines.png": ["rain","moon","storm"],
	"lroc_color_poles_1k.jpg": ["moon"], "ldem_3_8bit.jpg": ["moon"],
	"light_moon.png": ["moon"], "inlay_moon.png": ["moon"], "sidereal.png": ["moon"],
	"light_storm.png": ["storm"], "inlay_storm.png": ["storm"],
}

func _ready() -> void:
	super._ready()
	if args.has("live"):
		if not Spec.warm_done: await Spec.warmed
		await Specimens.measure(self, Specimens.heavy() if args.has("heavy") else Save.d.coll)
	elif args.has("nights"):
		await _nights()
	elif args.has("series"):
		await _gallery()
	elif args.has("bench"):
		await _measure_turn()
	elif args.has("phases"):
		await _phases()
	elif args.has("festivals"):
		await _festivals()
	elif args.has("verify"):
		await _test_entry()
	else:
		if screen is Museum:
			if not Spec.warm_done: await Spec.warmed
			go("museum")
		room = screen as Cabinet3D
		_smooth()
		if args.has("live_case"): await _live_case()
		else: await _proofs()
	await _drain_previews()
	# The test quits while the tab click, album reveals and music are
	# still playing. Give the mixer time to release their Ogg streams.
	for player: Node in Sfx.get_children():
		if player is AudioStreamPlayer: (player as AudioStreamPlayer).stop()
	for i in 4: await RenderingServer.frame_post_draw
	get_tree().quit()


## aa=0|2|4 replaces the room's own smoothing, to compare the look and the cost.
func _smooth() -> void:
	if not args.has("aa"): return
	var modes := {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}
	get_viewport().msaa_3d = modes[int(args.aa)]
	get_viewport().use_debanding = int(args.aa) > 0


func _assert_maps(expected: String) -> void:
	for name_: String in MAPS:
		var loaded := ResourceLoader.has_cached(Cabinet3D.DIR+name_)
		assert(loaded == (expected in MAPS[name_]), "Wrong map on " + expected + ": " + name_)


func _nights() -> void:
	assert(screen is Museum)
	if not Spec.warm_done: await Spec.warmed
	await _drain_previews()
	var original := JSON.stringify(Save.d.get("cabinet_weather"))
	var out := String(args.out)
	for preview: String in String(args.nights).split(","):
		assert(preview in Weather.NAMES)
		Admin.open()
		for i in 12: await RenderingServer.frame_post_draw
		var pick: Button
		for button: Button in Ov.holder().find_children("*","Button",true,false):
			if button.text == preview.capitalize(): pick = button
		assert(pick != null and pick.is_visible_in_tree())
		pick.pressed.emit()
		room = screen as Cabinet3D
		assert(room and not Ov.is_open() and room.weather == preview)
		args.out = out.path_join(preview)
		await _proofs()
		assert(room.weather == preview)
		assert(JSON.stringify(Save.d.get("cabinet_weather")) == original)
		_assert_maps(preview)
		go("stones")
		await _drain_previews()
		_assert_maps("")
		print("TEST weather ",preview," through Admin, unchanged save, maps released")


func _gallery() -> void:
	# One launch and one warm-up, one studio at a time. Return to the
	# normal inventory before loading the next set of real specimens.
	assert(screen is Museum)
	if not Spec.warm_done: await Spec.warmed
	await _drain_previews()
	var original: Array = Save.d.coll
	var directory := String(args.out)
	for group: String in String(args.series).split(","):
		Save.d.coll = Specimens.gallery(group,original)
		args.out = directory.path_join(group)
		go("museum")
		room = screen as Cabinet3D
		await _proofs()
		Save.d.coll = original
		go("stones")
		await _drain_previews()


func _drain_previews() -> void:
	# Don't close Atlas or the application in the middle of generating
	# a thumbnail for the ordinary Inventory. In particular with fill=14.
	for j in 3: await RenderingServer.frame_post_draw
	while Atlas._busy or Spec._busy or SpecStudio._building:
		await RenderingServer.frame_post_draw

func _at(yaw: float, pitch := Cabinet3D.PITCH) -> void:
	room._angle = Vector2(yaw,pitch)
	room._target = room._angle
	room._speed = Vector2.ZERO
	room._pose()

func _live_slot() -> Dictionary:
	for slot: Dictionary in room.finds._slots:
		if slot.view: return slot
	return {}

func _live_case() -> void:
	room._away = false  # Hidden test window
	if not Spec.warm_done: await Spec.warmed
	await _settled()
	_at(0.)
	for i in 45: await RenderingServer.frame_post_draw
	_assert_display()
	var view: SpecView = _live_slot().view
	var start := view.live.rotation
	get_viewport().get_texture().get_image().save_png("res://build/live-case.png")
	for i in 105: await RenderingServer.frame_post_draw
	var rain := false
	for node: Node in room.get_children():
		if node is AudioStreamPlayer and node.stream.resource_path.ends_with("/cab_rain.ogg"):
			rain = node.playing
	assert(rain == (room._night == Weather.RAIN))
	assert(absf(room._hum.volume_db - (Lapidary.HUM_DB - 7.)) < 1.)
	if not Sfx.music_off(): assert(is_equal_approx(Sfx._music[Sfx._cur].volume_db, Sfx.MUSIC_DB - 8.))
	assert(start.distance_to(view.live.rotation) > .01)
	get_viewport().get_texture().get_image().save_png("res://build/live-case-after.png")
	var mesh: MeshInstance3D = _live_slot().mesh
	await _finger_tap(room._camera.unproject_position(mesh.global_position))
	for i in 36: await RenderingServer.frame_post_draw
	assert(Ov.is_open() and room._panel is Museum)
	assert(not view.can_process())
	get_viewport().get_texture().get_image().save_png("res://build/live-card.png")
	await _finger_tap(Ov._card.get_global_rect().get_center())
	assert(Ov.is_open())
	await _finger_tap(Vector2(5.,40.))
	for i in 15: await RenderingServer.frame_post_draw
	room = screen as Cabinet3D
	room._away = false
	await _settled()
	for i in 5: await RenderingServer.frame_post_draw
	view = _live_slot().view
	assert(not Ov.is_open() and room._panel == null and view.can_process())
	_at(-PI*.25,-.06)
	room._read(true,true)
	for i in 95: await RenderingServer.frame_post_draw
	assert(not view.can_process())
	assert(absf(room._hum.volume_db - Lapidary.HUM_DB) < 1.)
	var hand := room.wheel.hand
	var frames := 0
	var last := Vector3.ZERO
	var sampled := false
	var detached := false
	for i in 620:
		await RenderingServer.frame_post_draw
		if hand._stage == "draw" and hand._stage_t > .86 and frames < 12 and i%3 == 0:
			get_viewport().get_texture().get_image().save_png("res://build/wrist-%02d.png" % frames)
			frames += 1
		if not hand._crown.is_empty():
			last = hand._crown.at
			sampled = true
		elif sampled:
			var bead: Dictionary = hand._rain.filter(func(d: Dictionary) -> bool: return d.life == 7.9 and d.t < .05).front()
			assert(last.distance_to(bead.at) < .035)
			detached = true
			print("TEST detachment step ", last.distance_to(bead.at))
			for j in 3:
				for k in 6: await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://build/wrist-%02d.png" % (frames+j))
			break
	assert(detached)
	go("map")
	for i in 80: await RenderingServer.frame_post_draw
	if not Sfx.music_off(): assert(is_equal_approx(Sfx._music[Sfx._cur].volume_db, Sfx.MUSIC_DB))
	print("TEST shelf, tap outside, bench sound, music return and wrist OK")


func _proofs() -> void:
	# Don't capture the loading work or a transient achievement toast.
	if not Spec.warm_done: await Spec.warmed
	await _settled()
	for i in 28: await RenderingServer.frame_post_draw
	_assert_display()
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
	if args.has("heavy"): Save.d.coll = Specimens.heavy()
	if args.has("cuts"): Save.d.coll = Specimens.old_cuts(Save.d.coll)
	go("museum")
	room = screen as Cabinet3D
	_smooth()
	var built := (Time.get_ticks_usec()-t0)*.001
	await RenderingServer.frame_post_draw
	print("OPEN build %.2f ms, first draw %.2f ms" % [built,(Time.get_ticks_usec()-t0)*.001])
	print("CONFIG weather ",room.weather,", collection ",(Save.d.coll as Array).size())
	if args.has("heavy") or args.has("during") or args.has("pan"):
		await _turn_while_building()
	else:
		await _settled()
	for i in 60: await RenderingServer.frame_post_draw
	_assert_display()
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
	var over_33 := 0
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
		if dt > 33.333: over_33 += 1
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		var c := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var vc := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var vt := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		calls = Vector2i(mini(calls.x,c),maxi(calls.y,c))
		tris = Vector2i(mini(tris.x,t),maxi(tris.y,t))
		calls_3d = Vector2i(mini(calls_3d.x,vc),maxi(calls_3d.y,vc))
		tris_3d = Vector2i(mini(tris_3d.x,vt),maxi(tris_3d.y,vt))
		if i % maxi(1,count/8) == 0:
			print("SAMPLE ", i, " total ", c,"/",t," 3D ",vc,"/",vt)
	RenderingServer.viewport_set_measure_render_time(rid,false)
	print("TOTAL calls ",calls,", primitives ",tris,", VISIBLE 3D calls ",calls_3d,", primitives ",tris_3d)
	print("TURN frames ", count, ", over 20ms ",slow,", over 33.33ms ",over_33)
	print("TURN pipelines before ",pipelines," after ",_pipeline_counts())
	_stats("GPU",gpu)
	_stats("WALL",times)
	go("stones")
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
	var without := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for i in count:
		assert(screen is Museum)
		go("museum")
		room = screen as Cabinet3D
		var instance: WeakRef = weakref(room)
		var geo: WeakRef = weakref(room.house)
		var display: WeakRef = weakref(room.finds)
		for j in 9+i*15: await RenderingServer.frame_post_draw
		var size := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		_at(PI*.5)
		for j in 4: await RenderingServer.frame_post_draw
		go("stones")
		await _drain_previews()
		for j in 35: await RenderingServer.frame_post_draw
		assert(not instance.get_ref() and not geo.get_ref() and not display.get_ref())
		_assert_maps("")
		for asset: String in ["lodge.glb","oak.png","nap.png","prints.png","slate.png","draught.png","lime.png"]:
			assert(not ResourceLoader.has_cached(Cabinet3D.DIR+asset), "Still cached: " + asset)
		var left := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
		var detached := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		print("TEST orphan nodes before / after ",without, " / ",detached)
		assert(detached <= without)
		print("TEST return %d: %.2f -> %.2f MiB, released house and maps" % [
			i+1,size/1048576.,left/1048576.])
	if args.has("profile"):
		for asset: String in ["lodge.glb","light.png","oak.png","inlay.png","valley.png",
				"pines.png","slate.png","lime.png","sidereal.png","draught.png","prints.png","nap.png"]:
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
	assert(screen is Museum)
	_assert_selection()
	_assert_forecast()
	if not Spec.warm_done: await Spec.warmed
	if args.has("heavy"): Save.d.coll = Specimens.heavy()
	go("atlas")
	await _drain_previews()
	var open_room := screen.find_child("tab_museum",true,false) as Button
	assert(open_room != null and open_room.is_visible_in_tree())
	open_room.pressed.emit()
	for i in 5: await RenderingServer.frame_post_draw
	room = screen as Cabinet3D
	assert(room != null and not Ov.is_open() and Diag.where == "Cabinet3D")
	var initial_weather := room.weather
	assert(initial_weather in Weather.NAMES)
	assert(is_equal_approx(room._angle.x,0.0))
	print("TEST Cabinet tab -> Cabinet3D ",get_window().size)
	# The same screen again, as when another weather is picked in Admin.
	go("museum")
	room = screen as Cabinet3D
	for i in 5: await RenderingServer.frame_post_draw
	assert(get_viewport().msaa_3d == Viewport.MSAA_4X and get_viewport().use_debanding)
	print("TEST smoothing survives opening the room again")
	for item: Node in room.find_children("*","CanvasItem",true,false):
		assert((item as CanvasItem).material != null, "Bare canvas item " + str(item))
	var names := ["stones","desk","fire","door","garden","jewels","tapestry","bench",
		"niche_0","niche_1","niche_2","carpet"]
	var heights := [0.,0.,0.,0.,.14,0.,.35,0.,1.5,1.5,1.5,0.]
	for i in names.size():
		var anchor := room.house.get_node("place_"+String(names[i])) as Node3D
		assert(anchor and anchor.get_child_count() > 0)
		assert(is_equal_approx(anchor.position.y,float(heights[i])))
		var v := Vector3(anchor.position.x,0.,anchor.position.z)
		if v.length_squared() > .001:
			assert(anchor.basis.z.dot(v)/v.length() > .999)
	for path: String in ["fire/cup","fire/crystal_medal","fire/mining_medal",
			"tapestry/tapestry","tapestry/basalt/geode","carpet/carpet","bench/machine","door/door_leaf",
			"tapestry/hidden_leaf","tapestry/door_jambs","jewels/jewel_case/cedar_box/pearl_strand",
			"desk/writing_desk/field_guide","garden/telescope/azimuth/barrel",
			"jewels/jewel_case/bust_0/emerald_necklace","jewels/jewel_case/bust_1/sapphire_necklace",
			"jewels/jewel_case/pad_0/amethyst_brooch","jewels/jewel_case/pad_1/ruby_ring",
			"jewels/jewel_case/pad_2/beryl_ring","jewels/jewel_case/pad_3/fern_brooch"]:
		assert(room.house.get_node("place_"+path) is MeshInstance3D, path)
	for i in 3:
		assert(room.house.get_node("place_niche_%d/niche_pad_%d" % [i,i]) is MeshInstance3D)
		assert(room.house.get_node("place_stones/mineral_case/glass_door_%d/cabinet_pull_%d" % [i,i]) is MeshInstance3D)
	for side: String in ["l","r"]:
		assert(room.house.get_node("place_jewels/jewel_case/glass_jewels_%s/jewel_pull_%s" % [side,side]) is MeshInstance3D)
	assert(not room.house.find_child("Hand",true,false))
	for prop: Node in room.house.find_children("*","MeshInstance3D",true,false):
		var mesh := prop as MeshInstance3D
		assert(mesh.material_override is ShaderMaterial, String(prop.name))
	print("TEST all 12 anchors, independent props, canvas materials and initial bearing")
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
	room._press(0,true,Vector2(90,380))
	room._drag(0,Vector2(210,380))
	assert(room._panning())
	for i in 26: await RenderingServer.frame_post_draw
	assert(not room._panning())
	room._press(0,false,Vector2(210,380))
	print("TEST a finger held still does not block the camera studio")
	await _settled()
	for i in 26: await RenderingServer.frame_post_draw
	_assert_display()
	assert(room.weather == initial_weather)
	if room._frames > 0: room._report(room._previous_us)
	Diag.show_card()
	assert(Diag.full_text().contains("Cabinet3D first draw"))
	assert(Diag.full_text().contains("Cabinet3D draws/tris 3D"))
	assert(Diag.full_text().contains(", "+initial_weather+","))
	Ov.close()
	var nav := room.find_child("tab_atlas",true,false) as Button
	assert(nav and nav.is_visible_in_tree())
	nav.pressed.emit()
	for i in 5: await RenderingServer.frame_post_draw
	assert(screen is Atlas)
	await _drain_previews()
	# On a fresh save the album flips new cards on staggered timers.
	# Let the current page finish before closing it. Cards on later
	# pages stay face down until a swipe brings them into view.
	var view := get_viewport().get_visible_rect()
	for node: Node in screen.find_children("*","Control",true,false):
		var card := node as AlbumCard
		if not card or not card.got or not view.has_point(card.get_global_rect().get_center()): continue
		while not card.face or card._flash > 0.0:
			await RenderingServer.frame_post_draw
	var inventory := screen.find_child("tab_museum",true,false) as Button
	assert(inventory != null)
	inventory.pressed.emit()
	for i in 10: await RenderingServer.frame_post_draw
	assert(screen is Cabinet3D)
	await _open_things()
	go("stones")
	await _drain_previews()
	assert(get_viewport().msaa_3d == Viewport.MSAA_DISABLED and not get_viewport().use_debanding)
	print("TEST Diag -> Atlas -> Cabinet, back to the old smoothing OK")


func _settled() -> void:
	while not room.finds.complete: await RenderingServer.frame_post_draw


func _turn_while_building() -> void:
	var start := Time.get_ticks_usec()
	var last := start
	var frame_ms: Array[float] = []
	var moving_ms: Array[float] = []
	var pan := int(args.get("pan","0"))
	var panning_slow := 0
	var panning_long := 0
	var slow := 0
	var peak := 0.
	var debug_build := args.has("trace_build")
	var pipelines := _pipeline_counts() if debug_build else {}
	while not room.finds.complete:
		var i := frame_ms.size()
		if not pan:
			_at(i*TAU/240.)
		elif i < pan:
			# Use the production drag, inertia, frame easing and upload
			# gate. Repeat one stroke every 30 frames, then let it coast.
			var j := i%30
			var p := room.size*Vector2(.94-.88*j/29.,.5)
			if not j: room._press(0,true,p)
			else: room._drag(0,p)
			if j == 29 or i == pan-1: room._press(0,false,p)
		var moving := room._panning()
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := (now-last)*.001
		if moving:
			moving_ms.append(dt)
			if dt>20.: panning_slow += 1
			if dt>33.333: panning_long += 1
		if debug_build:
			var vp := get_viewport()
			var new_pipelines := _pipeline_counts()
			if new_pipelines != pipelines:
				print("PIPE ",i," ",new_pipelines)
				pipelines = new_pipelines
			print("TRACE %d %.3f cpu %.3f gpu %.3f calls %d prim %d mem %.1f shown %d" % [
				frame_ms.size(),dt,Performance.get_monitor(Performance.TIME_PROCESS)*1000.,
				RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,room.finds.shown])
		if dt>20.:
			if slow < 8: print("SETTING HITCH ",frame_ms.size()," ",dt," ms")
			slow += 1
		frame_ms.append(dt)
		last = now
		peak = maxf(peak,Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	if frame_ms.size() > 0:
		_stats("SETTING",frame_ms)
		print("SETTING first draw to last slot %.1f ms, %d/%d slow, peak %.1f MiB" % [
			(last-start)*.001,slow,frame_ms.size(),peak/1048576.])
	if not moving_ms.is_empty():
		_stats("PAN",moving_ms)
		print("PAN strokes and coast, ",moving_ms.size()," frames, over 20ms ",panning_slow,
			", over 33.33ms ",panning_long)
	_at(0.)


func _assert_selection() -> void:
	var stones := [{id=1,value=100.},{id=2,value=700.},{id=5,value=2.,fav=true},
			{id=3,value=1.,fav=true},{id=4,value=2.,fav=true}]
	for i in range(6):
		var chosen := Cabinet3D.Finds.select(stones.slice(0,i))
		assert(chosen.size()==mini(3,i))
		for j in chosen.size():
			assert(chosen[j].id==[[],[1],[2,1],[5,2,1],[5,3,2],[4,5,3]][i][j])
	print("TEST empty through five: favourites first, then price, stable id")


func _assert_forecast() -> void:
	var now := 2000000000
	for bad: Dictionary in [{},{sky=42,until=now+5},{sky="hail",until=now+5},
			{sky="moon",until="yesterday"},{sky="storm",until=now+Weather.PERIOD+1}]:
		assert(not Weather.active(bad,now))
	var totals := {rain=0,moon=0,storm=0}
	for last: String in Weather.NAMES:
		var until := now+Weather.PERIOD
		var record := {sky=last,until=float(until)}
		assert(Weather.active(record,now) and Weather.active(record,until-1))
		assert(not Weather.active(record,until) and not Weather.active(record,until+1))
		for i in 1001:
			var chosen := Weather.choose(last,i*.001)
			assert(chosen != last and chosen in Weather.NAMES)
			totals[chosen] += 1
	assert(totals.rain > totals.moon and totals.rain > totals.storm)
	print("TEST weather remembers four hours, no repetition, rain first ",totals)


func _assert_display() -> void:
	assert(room.finds.complete and not room.get_node_or_null("Photographs"))
	_assert_maps(room.weather)
	if args.get("weather","") in Weather.NAMES and not args.has("nights"): assert(room.weather == args.weather)
	var best := Cabinet3D.Finds.select(Save.d.coll)
	assert(room.finds.shown == best.size())
	for i in 3:
		var j: int = Cabinet3D.Finds.SLOTS[i]
		var p := room.house.get_node("place_stones/mineral_case/plinth_%d" % j) as Node3D
		var c := p.get_node("cradle_%d" % j) as Node3D
		var find := p.get_node_or_null("seat_%d/find" % j) as Node3D
		if i >= best.size():
			assert(not find and not c.visible)
			continue
		assert(find and int(find.get_meta("id")) == int(best[i].id))
		assert(c.visible == Museum.cut_ok(best[i]))
		var mineral := find.get_node("mineral") as MeshInstance3D
		var m := mineral.material_override as ShaderMaterial
		if m.shader == Cabinet3D.Finds.CUT:
			assert(c.visible and mineral.mesh is ArrayMesh)
			var seat := p.get_node("seat_%d" % j) as Node3D
			var vertices: PackedVector3Array = mineral.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				var local := p.to_local(mineral.to_global(point))-seat.position
				assert(local.z > -.233 and local.z < .242, "Cut touches the back or the door")
				assert(absf(local.x) < .397 and local.y > 0.)
			print("TEST a live cut, ",m.get_shader_parameter("sides")," sides, ",m.get_shader_parameter("stone"))
		else:
			assert(m and m.get_shader_parameter("specimen") is ViewportTexture)
			var dimensions := (mineral.mesh as QuadMesh).size
			assert(dimensions.x < .85 and mineral.global_position.y+.5*dimensions.y < 2.296)
			var contact := (find.get_node("contact") as MeshInstance3D).material_override as ShaderMaterial
			assert(contact.get_shader_parameter("silhouette") is ImageTexture)
		assert(is_equal_approx(float(m.get_shader_parameter("presence")),1.))
	print("TEST ",best.size()," finds in correct places, live studios and contacts")


## Real touches: every thing opens its screen, the way back faces its wall, a drag and a bare wall open nothing.
func _open_things() -> void:
	var places := {stones=["Museum","spc"],awards=["Awards",""],jewels=["Museum","jw"],workshop=["Museum","jw"]}
	for id: String in places:
		go("museum")
		room = screen as Cabinet3D
		await _drain_previews()
		var wall := (room.places.anchors[id] as Node3D).global_position
		var yaw := atan2(wall.x,-wall.z)
		_at(yaw)
		await RenderingServer.frame_post_draw
		var plate := room.places.plates[id] as Control
		assert(plate.visible and plate.modulate.a > .9, id+" has no plate")
		assert(get_viewport().get_visible_rect().encloses(plate.get_global_rect()), id+" plate is off the screen")
		await _finger_tap(plate.get_global_rect().get_center())
		if id == "awards":
			assert(screen == room and room._panel is Awards and not room.places.visible)
			await _finger_tap(Vector2(130, UI.safe_top() + 78))
			await RenderingServer.frame_post_draw
			assert(room._panel == null, "Awards back button did not close the list")
			var cup := room.house.get_node("place_fire/cup") as MeshInstance3D
			await _finger_tap(room._camera.unproject_position(cup.to_global(cup.get_aabb().get_center())))
			assert(room._panel is Awards)
			(room._panel as Awards).go.emit("museum")
			assert(screen == room and room.places.visible and room._panel == null)
			assert(is_equal_approx(room._angle.x, yaw))
			print("TEST tap Awards and cup -> live cabinet, back in place")
			continue
		assert(screen == room and room._panel is Museum and room._shade.visible)
		assert((room._panel as Museum).tab == places[id][1])
		assert(not room._panel.has_node("Bg"))
		await _drain_previews()
		await _finger_tap(Vector2(130, UI.safe_top() + 78))
		await RenderingServer.frame_post_draw
		assert(screen == room and room._panel == null and not room._shade.visible)
		assert(absf(wrapf(room._angle.x-yaw,-PI,PI)) < .001, "Does not face "+id)
		print("TEST tap ",id," -> ",places[id][0],", back to its wall")
	# The furniture itself: the drawers, a stone in the case, the niche, and a bare door.
	go("museum")
	room = screen as Cabinet3D
	await _settled()
	_at(0.)
	await RenderingServer.frame_post_draw
	var middle := room.house.get_node("place_stones/mineral_case/plinth_1/seat_1") as Node3D
	var best := Cabinet3D.Finds.select(Save.d.coll)
	await _finger_tap(room._camera.unproject_position(middle.global_position+Vector3.UP*.3))
	for i in 6: await RenderingServer.frame_post_draw
	assert(screen == room and room._panel is Museum and Ov.is_open() and (room._panel as Museum).case_stone.id == best[0].id, "The stone's card did not open")
	print("TEST tap a stone in the case -> its card, id ",best[0].id)
	Ov.close()
	for i in 30: await RenderingServer.frame_post_draw
	assert(screen == room and room._panel == null and room.places.visible, "The card's end does not lead back to the case")
	await _drain_previews()
	room = screen as Cabinet3D
	# The furniture opens nothing: the drawer only slides.
	_at(0.)
	await RenderingServer.frame_post_draw
	await _finger_tap(room._camera.unproject_position(Vector3(.3,.49,-3.36)))
	for i in 25: await RenderingServer.frame_post_draw
	assert(screen == room and room._panel == null, "A drawer opened the stones")
	_at(-PI*.25)
	await RenderingServer.frame_post_draw
	await _finger_tap((room.places.plates.artifacts as Control).get_global_rect().get_center())
	assert(screen == room and Ov.is_open())
	Ov.close()
	for i in 20: await RenderingServer.frame_post_draw
	_at(PI*.75)
	await RenderingServer.frame_post_draw
	await _finger_tap(room.size*.5)
	assert(room._panel == null and not Ov.is_open(), "The door opened something")
	print("TEST the niche explains itself, the door opens nothing")


func _finger_tap(at: Vector2) -> void:
	var scale := Vector2(get_window().size)/get_viewport().get_visible_rect().size
	for down: bool in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position = at*scale
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3: await RenderingServer.frame_post_draw


# -- save=codex_festivals quiet screen=stones festivals
func _festivals() -> void:
	if not Save.path.begins_with("user://codex_fest"):
		push_error("Use a dedicated save=codex_festivals for this test")
		return
	if not Spec.warm_done: await Spec.warmed
	Save.d = Save.blank()
	Save.open_mine(1)
	Save.open_mine(0)
	Save.open_mine(1)
	assert(Save.d.cabinet_events == ["mine"])
	Save.d = Save.blank()
	Awards.backfill()
	Save.d.aw_ev.pairs = 10
	var fresh := Awards.check()
	assert(not fresh.is_empty() and Save.d.cabinet_events == ["lanterns"])
	Save.d.cabinet_events.clear()
	Awards.check()
	assert(Save.d.cabinet_events.is_empty())
	var rock := Stones.roll(5001,0,1.0,0)
	var pool: Dictionary = Data.AREAS[0].pool
	for sid: String in pool:
		if sid != rock.sid: Save.d.atlas[sid] = {n=1,max_g=1,max_v=1,legend=false}
	Save.note_find(rock,0,0,true)
	assert(Save.d.cabinet_events == ["lanterns"])
	Awards.check()
	assert(Save.d.cabinet_events == ["lanterns"])
	print("TEST first mine, new award and completed atlas, no duplicate lanterns")
	Save.d = Save.blank()
	Save.d.cabinet_events = ["boss","lanterns","mine"]
	Save.persist()
	for sky: String in ["rain","storm","moon","moon","moon","moon"]:
		open_cabinet(sky)
		room = screen as Cabinet3D
		await _settled()
		for i in 8: await RenderingServer.frame_post_draw
		room.set_process(false)
		_at(PI*.25)
		if sky != "moon":
			assert(room._valley == null and Save.d.cabinet_events.size() == 3)
			continue
		assert(room._valley != null)
		var queue: Array = Save.d.cabinet_events
		var left := queue.size()
		room._celebrate(2.35)
		_at(PI)
		room._celebrate(3.0)
		_at(PI*.25)
		room._celebrate(2.35)
		assert(queue.size() == left)
		room._celebrate(.2)
		if left == 0:
			assert(not room._celebrated)
			print("TEST empty queue, no repeat")
			break
		assert(room._celebrated and queue.size() == left-1)
		var kind := int(room._valley.get_shader_parameter("celebration"))
		assert(kind == [0,2,1,3][left])
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.path))
		assert(saved.cabinet_events == queue)
		for moment: float in [0.49, 1.15, 1.18, 1.55, 2.44, 2.60, 3.65, 3.74, 5.15, 5.31, 5.57, 5.92, 5.97, 6.36, 7.3, 10.0]:
			room._celebrate(moment-room._show_time)
			if moment == 1.15 and kind != 1: assert(room._fireworks.echoes == 0)
			if moment == 1.18 and kind != 1: assert(room._fireworks.echoes == 1)
			if moment == 6.36 and kind == 3: assert(room._fireworks.echoes == 6)
			for i in 3: await RenderingServer.frame_post_draw
			if args.has("out"):
				get_viewport().get_texture().get_image().save_png(str(args.out)+"/%d-%d.png" % [kind,roundi(moment*100.)])
		room._celebrate(30.0)
		room._celebrate(4.0)
		assert(int(room._valley.get_shader_parameter("celebration")) == 0 and queue.size() == left-1)
		assert(room._fireworks == null)
		print("TEST festival ",kind," saved and consumed once, left ",queue)


func _phases() -> void:
	await _drain_previews()
	open_cabinet("moon")
	room = screen as Cabinet3D
	await _settled()
	room.set_process(false)
	_at(PI,.34)
	var pane: ShaderMaterial
	for node in room.house.get_children():
		if node is MeshInstance3D and node.name == "Pane_5":
			pane = node.get_active_material(0)
	assert(pane != null)
	assert(pane.get_shader_parameter("lunar_sun").is_equal_approx(Cabinet3D.lunar_sun(Time.get_date_string_from_system())))
	var dates := ["01-07","01-11","01-14","01-18","01-21","01-25","01-29","02-02"]
	for i in dates.size():
		var sun := Cabinet3D.lunar_sun("2000-"+dates[i])
		assert(sun.dot(Vector2.UP.rotated(TAU*i/8.)) > .97)
		pane.set_shader_parameter("lunar_sun",sun)
		for frame in 3: await RenderingServer.frame_post_draw
		if args.has("out"):
			get_viewport().get_texture().get_image().save_png(str(args.out)+"/phase%d.png" % i)
	if args.has("out"):
		for i in 4:
			await get_tree().create_timer(.44).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(args.out)+"/stars%d.png" % i)
	print("TEST lunar phases OK")
