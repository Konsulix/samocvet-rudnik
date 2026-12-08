extends SceneTree
## Where a beast's eye sockets are marked (SpecSkull's landmarks `eye_front` / `eye_deep`, which every «eye» thing of an
## animal's skull is put by: crystals in the sockets, Yaga's fire, the watching eyes, a ghost's eyes, the steed's
## coals): each skull bare, a green dot at each socket's mouth and a red one at its depth, seen from the side and in
## three-quarters. The horse's were off (2.12: under the socket and behind it) — found by this.
##   godot --path godot -s res://tests/eye_check.gd -- [beasts=wolf,fox] [grid=0.05]
## Saves user://eyes_<beast>.png (side | three-quarters). `grid`: a lattice of blue dots that step apart round the
## mark, on the skull's side, to read a new place off.

var at := Vector3.INF  # `at=x,y,z`: a place to try instead of the mark (zoomed)
var zoom := false  # `zoom`: close on the right socket, from the side and from above

func _init() -> void:
	var only: PackedStringArray = []
	var grid := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("beasts="): only = a.get_slice("=", 1).split(",")
		if a.begins_with("grid="): grid = float(a.get_slice("=", 1))
		if a == "zoom": zoom = true
		if a.begins_with("at="):
			var q := a.get_slice("=", 1).split_floats(",")
			at = Vector3(q[0], q[1], q[2])
			zoom = true
	var ids := ["alligator", "bear", "deer", "fox", "hornbill", "horse", "lion", "longhorn", "mouflon", "musk_ox", "ram", "raven", "spoonbill", "trex", "triceratops", "wolf"]
	if only.size(): ids = Array(only)
	_run.call_deferred(ids, grid)

func _lm(lm: Dictionary, key: String, sx: float) -> Vector3:
	if key == "eye_front" and at != Vector3.INF: return Vector3(at.x * sx, at.y, at.z)
	var a: Array = lm[key]
	return Vector3(float(a[0]) * sx, float(a[1]), float(a[2]))

func _dot(parent: Node3D, at: Vector3, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.no_depth_test = true
	m.render_priority = 10
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)

func _run(ids: Array, grid: float) -> void:
	var W := 900 if OS.get_cmdline_user_args().has("big") else 520
	root.size = Vector2i(W * 2, W)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.08, 0.09, 0.11)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.9, 0.0)
	root.add_child(sun)
	for id: String in ids:
		# (read straight from the json: a script run with -s has no autoloads, and SpecSkull wants them)
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/specimen/beasts/%s.json" % id))
		var lm: Dictionary = d.get("lm", {})
		# (a skull with no mark yet — the triceratops: `at=` puts one, to read its place off the grid)
		if at != Vector3.INF and not lm.has("eye_front"):
			lm = lm.duplicate()
			lm["eye_front"] = [at.x, at.y, at.z]
			lm["eye_deep"] = [at.x * 0.6, at.y, at.z]
		var hold := Node3D.new()
		root.add_child(hold)
		var bone := StandardMaterial3D.new()
		bone.albedo_color = Color(0.82, 0.78, 0.68)
		bone.roughness = 0.8
		var box := AABB()
		var first := true
		for k: String in (d.parts as Dictionary):
			var fv: Array = d.parts[k].v
			var ff: Array = d.parts[k].f
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in fv.size() / 3:
				var q := Vector3(float(fv[i * 3]), float(fv[i * 3 + 1]), float(fv[i * 3 + 2]))
				st.add_vertex(q)
				box = AABB(q, Vector3.ZERO) if first else box.expand(q)
				first = false
			for x in ff: st.add_index(int(x))
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = bone
			hold.add_child(mi)
		var s := box.size.length()
		if lm.has("eye_front"):
			for sx: float in [-1.0, 1.0]:
				_dot(hold, _lm(lm, "eye_front", sx), s * 0.012, Color(0.1, 1.0, 0.2))
				_dot(hold, _lm(lm, "eye_deep", sx), s * 0.008, Color(1.0, 0.15, 0.1))
			if grid > 0.0:
				var f := _lm(lm, "eye_front", 1.0)
				for gy in range(-4, 5):
					for gz in range(-4, 5):
						if gy != 0 or gz != 0: _dot(hold, Vector3(f.x + s * 0.02, f.y + gy * grid, f.z + gz * grid), s * 0.004, Color(1.0, 0.9, 0.2) if (gy > 0 and gz == 0) else (Color(1.0, 0.3, 1.0) if (gz > 0 and gy == 0) else Color(0.3, 0.6, 1.0)))
		var shots := []
		for view in 2:
			var cam := Camera3D.new()
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = s * (0.5 if (zoom and grid > 0.0) else 0.78)
			var dir := Vector3(1, 0.1, 0) if view == 0 else Vector3(0.75, 0.35, 0.7)
			var mid := box.get_center()
			if zoom and grid > 0.0 and lm.has("eye_front"):
				mid = _lm(lm, "eye_front", 1.0)
				if view == 1: dir = Vector3(0.3, 1.0, 0.02)
			cam.position = mid + dir.normalized() * s * 3.0
			root.add_child(cam)
			cam.look_at(mid)
			cam.current = true
			root.size = Vector2i(W, W)
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			shots.append(root.get_texture().get_image())
			cam.queue_free()
		var sheet := Image.create(W * 2, W, false, (shots[0] as Image).get_format())
		for i in 2:
			var im: Image = shots[i]
			if im.get_size() != Vector2i(W, W): im.resize(W, W)
			sheet.blit_rect(im, Rect2i(0, 0, W, W), Vector2i(i * W, 0))
		sheet.save_png("user://eyes_%s.png" % id)
		print("eyes ", id, " ", lm.get("eye_front", "none"))
		hold.queue_free()
		await process_frame
	quit()
