extends RefCounted
## The case looks straight at the player. From the entire visible arc of
## a turn the eye moves only about 11 degrees either side of a specimen.
## Shoot just that arc, with the original builders and MSAA.
## Only the tiny legacy cuts keep their actual geometry, without a studio.

const PHOTO := preload("res://shaders/cabinet_find.gdshader")
const CUT := preload("res://shaders/cabinet_cut.gdshader")
const Weather := preload("res://scripts/screens/cabinet_weather.gd")
const PX := 512
const HALF := 7
const STEP := .028
const VIEWS := HALF * 2 + 1
const SIZE := .75           # a specimen fills its bay by three quarters, not to the glass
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


func display(room: Control, seats: Array[Node3D], collection: Array, moving: Callable, night: int) -> void:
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
	_light_case(studio,night)
	studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	studio.vp.name = "Photographs"
	room.add_child(studio.vp)
	# Don't start even the first geometry build until the room is visible.
	await RenderingServer.frame_post_draw
	await tree.process_frame
	if not _here(room): return
	# Keep these resources just for this batch. Two specimens of the
	# same mineral can reuse shaders after the first model is gone.
	var batch := {}
	var primed := false
	for i in best.size():
		var seat := seats[SLOTS[i]]
		var st := best[i]
		var o := Spec.of_stone(st)
		if o.has("astra") and not primed:
			await _prime_life(room,moving,batch)
			if not _here(room): return
			primed = true
		var pivot := await _prepare(studio,o,room,moving)
		if not _here(room): return
		if pivot == null: continue
		var exposure := _small_cut(pivot,o)
		if exposure.is_empty():
			_pose(pivot,o)
			await _stage(studio,pivot,room,moving,batch)
			if not _here(room): return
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
		_mount(seat,st,exposure,i == 0,night)
		shown += 1
		Diag.note("Cabinet3D slot %d, %s #%d at %.0f ms" % [
			SLOTS[i],st.sid,int(st.id),(Time.get_ticks_usec()-_start)*.001])
		await tree.process_frame
		if not _here(room): return
	studio.vp.queue_free()
	complete = true


static func _light_case(s: SpecStudio, night: int) -> void:
	# Only this temporary viewport. The sky shared with the cards is
	# read-only. Move the key above the find, just inside the glass.
	s.env.ambient_light_energy = .264
	s.env.background_energy_multiplier = .54
	s.env.tonemap_exposure = .81
	s.env.glow_intensity = .22
	var key := s._lights[0]
	key.look_at_from_position(Vector3(-.69,3.54,1.56),Vector3.ZERO)
	key.light_color = Color("#ffebcf")
	key.light_energy = 1.52
	s._lights[1].light_color = Color("#a4d5e7")
	s._lights[1].light_energy = 1.04
	s._lights[2].light_color = Color("#ffc18c")
	s._lights[2].light_energy = .75
	s._lights[3].light_energy = .145
	if night == Weather.MOON:
		key.light_energy = 1.18
		s._lights[1].look_at_from_position(Vector3(-1.6,2.6,3.8),Vector3.ZERO)
		s._lights[1].light_color = Color("#99c8ff")
		s._lights[1].light_energy = .99
		s._lights[2].light_energy = .36
	elif night == Weather.STORM:
		s._lights[1].light_energy = .31
		s._lights[2].look_at_from_position(Vector3(3.1,-.7,2.8),Vector3.ZERO)
		s._lights[2].light_color = Color("#ff9149")
		s._lights[2].light_energy = 1.35


# The first Astra build asks for the two ground packs and the common
# butterfly models all at once (LifePlants.prepare, LifeFlight.prepare).
# Let the renderer take one scene at a time, before the worker requests
# that very same set. The normal builder still owns the roll and pose.
static func _prime_life(room: Control, moving: Callable, batch: Dictionary) -> void:
	var paths: Array[String] = []
	for kind: String in ["moss","fern"]:
		var pack: String = SpecPlants.KINDS[kind][0]
		paths.append("res://assets/plants/%s/%s.gltf" % [pack,pack])
	for kind: String in Nature.FLIES[0]+Nature.FLIES[1]:
		paths.append(SpecButterfly.DIR+String(SpecButterfly.MODELS[kind].file))
	var tree := room.get_tree()
	for path in paths:
		if ResourceLoader.has_cached(path): continue
		while _here(room) and moving.call(): await tree.process_frame
		if not _here(room): return
		if ResourceLoader.load_threaded_request(path) != OK: continue
		# Balance each request even if the player leaves during the upload.
		await tree.process_frame
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		batch[path] = ResourceLoader.load_threaded_get(path)
		if not _here(room): return


static func _stage(s: SpecStudio, p: Node3D, room: Control, moving: Callable, batch: Dictionary) -> void:
	# The first draw can still compile pipelines specific to these meshes
	# after the game's warm-up. Introduce one shader per frame, spending
	# at most six extra frames on a specimen. Never edit shared materials.
	var groups := {}
	for item: Node in p.find_children("*","MeshInstance3D",true,false):
		var mesh := item as MeshInstance3D
		if not mesh.is_visible_in_tree() or not mesh.layers or not mesh.mesh: continue
		if not mesh.mesh.get_surface_count(): continue
		# Some builders attach the shader to the surface, others to the instance.
		var material := mesh.get_active_material(0) as ShaderMaterial
		var key := material.shader.get_rid() if material and material.shader else RID()
		if key.is_valid(): batch[key] = material.shader
		if not groups.has(key): groups[key] = {}
		groups[key][mesh] = mesh.layers
		mesh.layers = 0
	var i := 0
	var tree := room.get_tree()
	for group: Dictionary in groups.values():
		for node: Variant in group:
			if is_instance_valid(node): (node as MeshInstance3D).layers = group[node]
		i += 1
		if i >= mini(groups.size(),7): continue
		s.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await tree.process_frame
		while _here(room) and moving.call():
			await tree.process_frame
		if not _here(room): return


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
	var p := await SpecStudio.build_async(o,true)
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
	if Museum.cut_ok(o):
		pivot.rotation = Vector3(-.093,.218,0.)
		return
	if o.sid == "ammonite":
		var details: Dictionary = pivot.get_meta("grown",{})
		if details.has("pair"):
			# Mirrored halves are already standing. Looking along the
			# normal of one half would lift the edge of its twin.
			pivot.rotation = Vector3(.063,0.,0.)
			return
		for n: Node in pivot.find_children("*","MeshInstance3D",true,false):
			var m := (n as MeshInstance3D).material_override as ShaderMaterial
			if m == null or m.shader != SpecFossil.SHADER: continue
			var z := SpecUtil.rel_xform(n as Node3D,pivot).basis.z
			if z.length_squared() < .000001: continue
			var axis := z.normalized()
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


static func _bottom(im: Image, box: Rect2i) -> int:
	# Bubbles and sparks can sit a few pixels below the rock. Look for
	# a solid edge on EACH plate so the foot doesn't bob during a turn.
	var data := im.get_data()
	var need := maxi(2,box.size.x/90)
	for y in range(box.end.y-1,box.position.y-1,-1):
		var count := 0
		var start := (y*PX+box.position.x)*4+3
		for a in range(start,start+box.size.x*4,4):
			if data[a] > 105:
				count += 1
				if count >= need: return y+1
	return box.end.y


static func _pack(photos: Array[Image]) -> Dictionary:
	var bounds: Array[Rect2i] = []
	var footprint := PackedInt32Array()
	var box := Rect2i()
	for im in photos:
		var b := im.get_used_rect()
		if b.size.x < 2 or b.size.y < 2: return {}
		bounds.append(b)
		var bottom := _bottom(im,b)
		footprint.append(bottom)
		b.position.y -= bottom
		box = box.merge(b) if box.has_area() else b
	var crop := box.grow(3)
	var atlas := Image.create_empty(crop.size.x*5,crop.size.y*3,false,Image.FORMAT_RGBA8)
	for i in photos.size():
		var at := Vector2i(i%5,i/5)*crop.size+bounds[i].position-crop.position
		at.y -= footprint[i]
		atlas.blit_rect(photos[i],bounds[i],at)
	# A tiny soft silhouette for the boards, and a height profile for
	# the contact on velvet. A split ammonite leaves two separate marks.
	const N := 64
	var tile := atlas.get_region(Rect2i(Vector2i(2,1)*crop.size,crop.size))
	tile.resize(N,N,Image.INTERPOLATE_BILINEAR)
	var mask := Image.create_empty(N,N,false,Image.FORMAT_RG8)
	var foot := -float(crop.position.y)/crop.size.y
	var sum := 0.
	var weight := 0.
	for x in N:
		var contact := 0.
		for y in N:
			var c := tile.get_pixel(x,y)
			var near := smoothstep(foot-.21,foot-.01,(y+.5)/N)
			contact = maxf(contact,near*c.a)
			sum += c.get_luminance()*c.a
			weight += c.a
		for y in N:
			mask.set_pixel(x,y,Color(tile.get_pixel(x,y).a,contact,0.))
	mask.generate_mipmaps()
	return {box=box,crop=crop,atlas=atlas,mask=mask,mean=sum/maxf(weight,1.)}


static func _mount(seat: Node3D, stone: Dictionary, exposure: Dictionary, middle: bool, night: int) -> void:
	var find := Node3D.new()
	find.name = "find"
	find.set_meta(&"id",int(stone.id))
	find.scale = Vector3.ONE*SIZE
	find.set_meta(&"sid",String(stone.sid))
	seat.add_child(find)
	var raised := Museum.cut_ok(stone)
	var riser := 0.
	if raised:
		var cradle := seat.get_parent().get_node("cradle_" + String(seat.name).get_slice("_",1)) as Node3D
		cradle.visible = true
		cradle.scale = Vector3.ONE*SIZE
		riser = .158
	var m := ShaderMaterial.new()
	var size: Vector2
	var centre: float
	var mask: ImageTexture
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
		# Tilt the crown towards the eye and rest the pavilion on the
		# front lip of the cup. Keep the girdle INSIDE the closed door.
		var cab := int(exposure.sides) == 0
		var width := .66 if middle else .64
		var tilt := 1.02 if cab else .923
		var scale_ := width/mineral.mesh.get_aabb().size.x
		mineral.position = Vector3(0.,.333,-.035) if cab else Vector3(0.,.236,-.205)
		mineral.basis = (Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,.36)).scaled(Vector3.ONE*scale_)
		find.add_child(mineral)
		size = Vector2(width,width*sin(tilt))
		centre = .34 if cab else .404
	else:
		var box: Rect2i = exposure.box
		var crop: Rect2i = exposure.crop
		var width := .794 if middle else .765
		var height := (1.053 if middle else 1.155)-riser
		var unit := minf(width/box.size.x,height/maxi(1,-box.position.y))
		size = Vector2(crop.size)*unit
		centre = -crop.position.y*unit-size.y*.5-.013+riser
		mask = ImageTexture.create_from_image(exposure.mask)
		m.shader = PHOTO
		m.set_shader_parameter("plates",ImageTexture.create_from_image(exposure.atlas))
		m.set_shader_parameter("angle_step",STEP)
		m.set_shader_parameter("offset",exposure.offset)
		m.set_shader_parameter("glint",exposure.glow)
		m.set_shader_parameter("mean",exposure.mean)
		var place := Vector3(0.,centre,.077 if raised else .0)
		_quad(find,"mineral",size,place,m)
	m.set_shader_parameter("night",night)
	m.render_priority = 2
	var contact := _shade(mask,raised,false)
	contact.set_shader_parameter("span",Vector2(.734/size.x,1.))
	var shadow := _quad(find,"contact",Vector2(.734,.382),Vector3.UP*.002,contact)
	shadow.basis = seat.basis.transposed()*Basis(Vector3.RIGHT,-PI*.5)
	# The boarding is 233 mm behind the centre of the base. The soft
	# falloff stays parallel to it even on the two slightly turned seats.
	var back := _shade(mask,raised,true)
	var tail := Vector2(.797,minf(1.18,centre+size.y*.5+.154))
	back.set_shader_parameter("span",tail/size)
	back.set_shader_parameter("lift",(centre-tail.y*.5+.084)/size.y)
	var cover := _quad(find,"shade",tail,Vector3.ZERO,back)
	cover.basis = seat.basis.transposed()
	cover.position = cover.basis*Vector3(0.,tail.y*.5-.084,-.225/SIZE)
	var fade := find.create_tween().set_trans(Tween.TRANS_SINE)
	fade.tween_method(func(t: float) -> void:
		m.set_shader_parameter("presence",t)
		back.set_shader_parameter("presence",t)
		contact.set_shader_parameter("presence",t), 0., 1., .34)


static func _shade(mask: ImageTexture, raised: bool, back: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PHOTO
	mat.set_shader_parameter("shadow",true)
	mat.set_shader_parameter("raised",raised)
	mat.set_shader_parameter("back",back)
	if mask: mat.set_shader_parameter("silhouette",mask)
	mat.render_priority = 1
	return mat
