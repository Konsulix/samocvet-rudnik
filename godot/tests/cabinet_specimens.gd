extends RefCounted
## Compare the cost of the same three finds drawn continuously in their
## card studios with that of the room alone. Only used by cabinet_walk.

static func heavy() -> Array[Dictionary]:
	# Three real, uncut ribbed shells. Each has hundreds of thousands of
	# triangles, many more than the batching in the current skull builder.
	var trio: Array[Dictionary] = []
	for id in range(5002, 5300):
		var st := Stones.roll(id, 2, 1.2, 2)
		if st.sid == "ammonite":
			trio.append(st)
			if trio.size() == 3: break
	assert(trio.size() == 3)
	return trio


static func old_cuts(stones: Array) -> Array[Dictionary]:
	# All three small profiles, with the original colours, IDs and meshes.
	# Only for the in-memory fill=14 test collection.
	var trio: Array[Dictionary] = []
	for stone: Dictionary in stones:
		if stone.sid != "petrified_wood" and stone.sid != "nativecu": continue
		var sample := stone.duplicate(true)
		sample.cut = ["facet","master","cab"][trio.size()]
		trio.append(sample)
		if trio.size()==3: break
	assert(trio.size()==3)
	return trio


static func gallery(name_: String, collection: Array) -> Array:
	# All changes stay in the test collection. The same renderer, order
	# and seat constraints as when the player stars an unusual find.
	if name_ == "fill": return collection
	if name_ == "heavy": return heavy()
	if name_ == "cuts": return old_cuts(collection)
	var trio: Array[Dictionary] = []
	if name_ == "contrast":
		var skull: Dictionary = Admin.beast_stones()[0]
		skull.astra = "skull"
		trio.append(skull)
		trio.append(_sample("morion", "druse", 7521))
		trio.append(_sample("quartz", "crystal", 1003))
	elif name_ == "skulls":
		var animals := Admin.beast_stones()
		for i: int in [7,2,11]:
			var beast: Dictionary = animals[i]
			beast.astra = "skull"
			trio.append(beast)
	elif name_ == "slabs":
		for sd in range(310,650):
			var fossil := SpecFossil.genes(sd,"ammonite",[])
			if fossil.get("pair",false):
				trio.append(_sample("ammonite","fossil",sd))
				break
		trio.append(_sample("fern","fossil",8008))
		var cut := _sample("amethyst","crystal",7121)
		cut.cut = "master"
		trio.append(cut)
	assert(trio.size() == 3, name_)
	for i in trio.size(): trio[i].value = 3-i
	return trio


static func _sample(sid: String, kind: String, sd: int) -> Dictionary:
	return {id=sd,sid=sid,kind=kind,gi=3,traits=[],legend=false,value=1}


static func measure(host: Node, stones: Array) -> void:
	var studios: Array[SpecStudio] = []
	var pivots: Array[Node3D] = []
	var list: Array = stones.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.value) > int(b.value))
	var before := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	for stone: Dictionary in list:
		print("FIND ", stone.id, " ", stone.sid, " ", stone.get("kind"), " ", stone.get("cut", ""),
			" ", stone.get("astra",""), " ", stone.value, " ", stone.get("fav",false))
	for i in mini(list.size(),3):
		var s := SpecStudio.make(Cabinet3D.Finds.PX, Viewport.MSAA_4X, true)
		host.add_child(s.vp)
		studios.append(s)
		RenderingServer.viewport_set_measure_render_time(s.vp.get_viewport_rid(),true)
		var t0 := Time.get_ticks_usec()
		var p := await s.show_async(Spec.of_stone(list[i]))
		assert(p != null)
		p.rotation = Vector3(.12, float(p.get_meta("face_at",.6)),0.)
		pivots.append(p)
		print("BUILT ",list[i].id, " in ",(Time.get_ticks_usec()-t0)*.001," ms")
	for i in 45: await RenderingServer.frame_post_draw
	var added := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)-before
	print("LIVE texture delta %.2f MiB" % (added/1048576.))
	var gpu: Array[float] = []
	var times: Array[float] = []
	var last := Time.get_ticks_usec()
	var slow := 0
	for i in 180:
		for p in pivots: p.rotation.y = float(p.get_meta("face_at",.6))+.162*sin(i*TAU/180.)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var dt := (now-last)*.001
		last = now
		times.append(dt)
		if dt > 20.: slow += 1
		var ms := 0.
		for s in studios: ms += RenderingServer.viewport_get_measured_render_time_gpu(s.vp.get_viewport_rid())
		gpu.append(ms)
	for s in studios:
		print("LIVE visible ",s.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" / ",s.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			" shadows ",s.vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" / ",s.vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
		s.vp.queue_free()
	print("LIVE total calls / primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" / ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," slow ",slow)
	host._stats("STUDIO GPU (sum)",gpu)
	host._stats("WALL",times)
	for i in 15: await RenderingServer.frame_post_draw
