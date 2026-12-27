extends RefCounted
## The case looks straight at the player. From the entire visible arc of
## a turn the eye moves only about 11 degrees either side of a specimen.
## Shoot just that arc, with the original builders, lighting and MSAA.
## Only the tiny legacy cuts keep their actual geometry, without a studio.

const PHOTO := preload("res://shaders/cabinet_find.gdshader")
const CUT := preload("res://shaders/cabinet_cut.gdshader")
const PX := 448
const HALF := 7
const STEP := .028
const VIEWS := HALF * 2 + 1
const SLOTS := [1, 0, 2] # first pick in the middle, on the taller cushion

var complete := false
var shown := 0
var _start := 0


static func _before(a: Dictionary, b: Dictionary) -> bool:
	var heart := bool(a.get("fav",false))
	if heart != bool(b.get("fav",false)): return heart
	if int(a.value) != int(b.value): return int(a.value) > int(b.value)
	return int(a.id) < int(b.id)


static func select(collection: Array) -> Array[Dictionary]:
	# Same two keys as Museum's Favourites. Keep only the best three.
	var best: Array[Dictionary] = []
	for st: Dictionary in collection:
		var j := 0
		while j < best.size() and not _before(st,best[j]): j += 1
		if j < 3:
			best.insert(j,st)
			if best.size() > 3: best.pop_back()
	return best


func display(room: Control, seats: Array[Node3D], collection: Array, moving: Callable) -> void:
	_start = Time.get_ticks_usec()
	var best := select(collection)
	if best.is_empty():
		complete = true
		return
	var tree := room.get_tree()
	var front := room.get_viewport().get_camera_3d().global_position
	# Allocate the render buffers in a separate frame, before the worker
	# has delivered the first (and potentially very complex) specimen.
	var studio := SpecStudio.make(PX,Viewport.MSAA_4X,true)
	studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	studio.vp.name = "Photographs"
	room.add_child(studio.vp)
	# Don't start even the first geometry build until the room is visible.
	await RenderingServer.frame_post_draw
	await tree.process_frame
	if not _here(room): return
	for i in best.size():
		var seat := seats[SLOTS[i]]
		var st := best[i]
		var o := Spec.of_stone(st)
		var pivot := await _prepare(studio,o,room,moving)
		if not _here(room): return
		if pivot == null: continue
		var exposure := _small_cut(pivot,o)
		if exposure.is_empty():
			_pose(pivot,o)
			# Let the card position its bubbles, shoots and little animals.
			# Only THEN hold still while the lens moves.
			for j in 2:
				await tree.process_frame
				if not _here(room): return
			pivot.process_mode = Node.PROCESS_MODE_DISABLED
			# A front-on view should hit one plate exactly, even for
			# the two plinths turned slightly towards the middle.
			var eye := seat.to_local(front)
			var offset := wrapf(atan2(eye.x,eye.z),-STEP*.5,STEP*.5)
			var pictures := await _expose(studio,room,offset)
			if not _here(room): return
			var glow: Color = pivot.get_meta("glow",Color(.2,.27,.33))
			studio.clear()
			if pictures.is_empty(): continue
			exposure = await _develop(pictures,tree)
			if not _here(room): return
			if exposure.is_empty(): continue
			exposure.offset = offset
			exposure.glow = glow
		else:
			studio.clear()
		_mount(seat,st,exposure,i == 0)
		shown += 1
		Diag.note("Cabinet3D slot %d, %s #%d at %.0f ms" % [
			SLOTS[i],st.sid,int(st.id),(Time.get_ticks_usec()-_start)*.001])
		await tree.process_frame
		if not _here(room): return
	studio.vp.queue_free()
	complete = true


static func _here(candidate: Variant) -> bool:
	# A freed Control is no longer a valid typed Control argument.
	if not is_instance_valid(candidate): return false
	var room := candidate as Control
	return room.is_inside_tree() and not room.is_queued_for_deletion()


static func _prepare(studio: SpecStudio, o: Dictionary, room: Control, moving: Callable) -> Node3D:
	# A *static* owner for the job. The player can leave while the mesh
	# is being built: even if the room and this display are gone, someone
	# must receive and dispose of the unattached nodes from the worker.
	var tree := room.get_tree()
	var p := await SpecStudio.build_async(o)
	if p == null: return null
	# Avoid inserting a new scene into the renderer under a moving finger.
	while _here(room) and moving.call():
		await tree.process_frame
	if not _here(room):
		p.free()
		return null
	studio.stage.add_child(p)
	studio.set_glow(p.get_meta("glow"))
	return p


static func _small_cut(pivot: Node3D, o: Dictionary) -> Dictionary:
	# Only the small solids of revolution from RockKit.gem. Brilliants
	# cut on the wheel, with their own facets, use their full card shader.
	var shape := String(o.get("cut",""))
	if o.has("facets") or shape not in ["master","facet","cab"]: return {}
	var root := pivot.get_child(0) as Node3D
	if not root or root.has_meta("gem_mat"): return {}
	var cuts := root.find_children("*","MeshInstance3D",true,false)
	if cuts.size() != 1: return {}
	var source := cuts[0] as MeshInstance3D
	var mat := source.material_override as ShaderMaterial
	if mat == null or not mat.get_shader_parameter("albedo") is Vector3: return {}
	var sides := 0 if shape == "cab" else (16 if shape == "master" else 8)
	return {mesh=source.mesh, sides=sides, color=mat.get_shader_parameter("albedo"),
		film=mat.get_shader_parameter("ir_k")}


static func _pose(pivot: Node3D, o: Dictionary) -> void:
	# Start at the still card's angle. Stand fossil slabs up on their
	# edge, as a collector would, to show their best face.
	pivot.rotation = Vector3(.12,float(pivot.get_meta("face_at",.6)),0.)
	if not Museum.cut_ok(o) and o.sid == "ammonite":
		for n: Node in pivot.find_children("*","MeshInstance3D",true,false):
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			if m == null or m.shader != SpecFossil.SHADER: continue
			var axis := SpecUtil.rel_xform(n as Node3D,pivot).basis.z.normalized()
			var tilt := clampf(asin(clampf(axis.y,-1.,1.))-.14, .02,1.15)
			pivot.basis = Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,-atan2(axis.x,axis.z)+.1)
			return


static func _expose(s: SpecStudio, room: Control, offset: float) -> Array[Image]:
	var photos: Array[Image] = []
	photos.resize(VIEWS)
	var tree := room.get_tree()
	# Request a readback every frame, without waiting on the GPU in
	# between. The studio renders once per angle, never three at once.
	for i in range(-1,VIEWS):
		var angle := (maxi(i,0)-HALF)*STEP+offset
		s.cam.look_at_from_position(Vector3(6.6*sin(angle),.3,6.6*cos(angle)),Vector3.ZERO)
		s.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not _here(room): return []
		if i >= 0:
			GpuRead.image_async(s.vp.get_texture(),func(im: Image) -> void: photos[i] = im)
	var deadline := Time.get_ticks_msec()+2000
	while photos.has(null):
		await tree.process_frame
		if not _here(room): return []
		if Time.get_ticks_msec() > deadline:
			Diag.note("Cabinet3D failed to read studio")
			return []
	return photos


static func _quad(parent: Node3D, title: String, size: Vector2, position: Vector3,
		m: ShaderMaterial) -> MeshInstance3D:
	var geom := QuadMesh.new()
	geom.size = size
	var mesh := MeshInstance3D.new()
	mesh.name = title
	mesh.mesh = geom
	mesh.position = position
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override = m
	parent.add_child(mesh)
	return mesh


static func _develop(photos: Array[Image], tree: SceneTree) -> Dictionary:
	# Boundary search and copying all fifteen plates used to spend up
	# to a frame on the main thread. The worker sees only private Images,
	# never a Viewport, Texture, room or save. Reap it even on early exit.
	var result: Array[Dictionary] = [{}]
	var id := WorkerThreadPool.add_task(func() -> void: result[0] = _pack(photos))
	while not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(id)
	return result[0]


static func _pack(photos: Array[Image]) -> Dictionary:
	var box := photos[HALF].get_used_rect()
	for im in photos: box = box.merge(im.get_used_rect())
	if box.size.x < 2 or box.size.y < 2: return {}
	var crop := box.grow(3).intersection(Rect2i(0,0,PX,PX))
	var atlas := Image.create_empty(crop.size.x*5,crop.size.y*3,false,Image.FORMAT_RGBA8)
	for i in photos.size():
		atlas.blit_rect(photos[i],crop,Vector2i(i%5,i/5)*crop.size)
	return {box=box,crop=crop,atlas=atlas}


static func _mount(seat: Node3D, stone: Dictionary, exposure: Dictionary, middle: bool) -> void:
	var find := Node3D.new()
	find.name = "find"
	find.set_meta(&"id",int(stone.id))
	find.set_meta(&"sid",String(stone.sid))
	seat.add_child(find)
	var width := .756 if middle else .703
	var riser := 0.
	if Museum.cut_ok(stone):
		var cradle := seat.get_parent().get_node("cradle_" + String(seat.name).get_slice("_",1)) as Node3D
		cradle.visible = true
		width *= .83
		riser = .15
	var m := ShaderMaterial.new()
	if exposure.has("mesh"):
		m.shader = CUT
		m.set_shader_parameter("stone",exposure.color)
		m.set_shader_parameter("film",exposure.film)
		m.set_shader_parameter("sides",exposure.sides)
		var mineral := MeshInstance3D.new()
		mineral.name = "mineral"
		mineral.mesh = exposure.mesh
		mineral.material_override = m
		mineral.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Leave room between the wooden back and the glass front.
		width = .459
		mineral.position = Vector3(0.,riser+.005,-.032)
		var tilt := .096 if int(exposure.sides) == 0 else .18
		var scale_ := width/mineral.mesh.get_aabb().size.x
		mineral.basis = (Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,.563)).scaled(Vector3.ONE*scale_)
		find.add_child(mineral)
	else:
		var box: Rect2i = exposure.box
		var crop: Rect2i = exposure.crop
		var unit := minf(width/box.size.x, .92/box.size.y)
		var size := Vector2(crop.size)*unit
		width = size.x
		var foot := (box.end.y-crop.position.y)*unit
		m.shader = PHOTO
		m.set_shader_parameter("plates",ImageTexture.create_from_image(exposure.atlas))
		m.set_shader_parameter("angle_step",STEP)
		m.set_shader_parameter("offset",exposure.offset)
		m.set_shader_parameter("glint",exposure.glow)
		_quad(find,"mineral",size,Vector3.UP*(foot-size.y*.5-.013+riser),m)
	m.render_priority = 2
	var contact := ShaderMaterial.new()
	contact.shader = PHOTO
	contact.set_shader_parameter("shadow",true)
	contact.render_priority = 1
	var shadow := _quad(find,"contact",Vector2(width*.95,.395),Vector3.UP*.002,contact)
	shadow.rotation.x = -PI*.5
	# The boarding is 233 mm behind the centre of the base. The soft
	# falloff stays parallel to it even on the two slightly turned seats.
	var back := ShaderMaterial.new()
	back.shader = PHOTO
	back.set_shader_parameter("shadow",true)
	back.set_shader_parameter("back",true)
	back.render_priority = 1
	var cover := _quad(find,"shade",Vector2(minf(.786,width*1.48),.98),Vector3.ZERO,back)
	cover.basis = seat.basis.transposed()
	cover.position = cover.basis*Vector3(0.,.367,-.225)
	var fade := find.create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_method(func(t: float) -> void:
		m.set_shader_parameter("presence",t)
		back.set_shader_parameter("presence",t)
		contact.set_shader_parameter("presence",t), 0., 1., .34)
