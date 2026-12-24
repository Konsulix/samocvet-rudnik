## (24.12) Three of one Astra's stone side by side, the same butterflies on each, close: flown by SpecButterfly.Fly alone (the
## old builder's stones), by another version of her pilot (was=<script>; none - the left and right only), and by the pilot of
## today: godot --path godot --resolution 1560x900 --write-movie out.avi --fixed-fps 60 res://tests/butterfly_rhythm.tscn --
## save=x sid=calcite seed=8 secs=14 [was=res://…] [fov=15] [yaw=0.4]
extends Node
func _ready() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var sd := int(a.get("seed", "8"))
	var modes := ["plain", "was", "now"] if a.has("was") else ["plain", "now"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	for m: String in modes:
		var st := {id = 700000 + sd, sid = String(a.get("sid", "calcite")), kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 50, area = 1, dl = 1, test = true, integ = 100}
		Stones.astra_mark(st)
		st.astra_seed = sd
		var stu := SpecStudio.make(900)
		stu.vp.size = Vector2i(1560 / modes.size(), 900)
		stu.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(stu.vp)
		set_meta(m, stu)
		var r := stu.show(Spec.of_stone(st))
		if r == null: r = stu.stage.get_child(stu.stage.get_child_count() - 1)
		r.rotation.y += float(a.get("yaw", "0"))
		var fl: Array = stu.stage.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_method("update_pose") and "_leg" in n)
		var mates := []
		for f in fl:
			if m == "now": break
			f.set_process(false)
			f.fly.visible = false
			var root: Node3D = f.get_parent()
			var style: Dictionary = SpecButterfly.KINDS[f.fly.kind]
			if m == "plain":
				SpecButterfly.put_model(root, Rng32.new(sd + f.place), f.fly.kind, style.style, f.wings, true, Vector3.UP * f.sky, Vector3.UP, f.sites.map(func(q: Array) -> Array: return [q[0], q[1]]))
				continue
			var g: Node3D = (load(String(a.was)) as GDScript).new()
			for k: String in ["sites", "wings", "span", "sky", "place", "current"]: g.set(k, f.get(k))
			g.taken.assign(f.taken)
			mates.append(g)
			g.mates.assign(mates)
			g._launch(root, sd + f.place * 101, f.fly.kind, style)
			root.add_child(g)
		for g in mates: g.mates.assign(mates)
		stu.cam.fov = float(a.get("fov", str(stu.cam.fov)))
		stu.cam.v_offset += float(a.get("up", "0"))
		print("RHYTHM ", m, " ", fl.map(func(f: Node) -> String: return f.fly.kind), " fov ", stu.cam.fov)
		var t := TextureRect.new()
		t.texture = stu.vp.get_texture()
		row.add_child(t)
	print("FILM from frame ", Engine.get_process_frames())
	await get_tree().create_timer(float(a.get("secs", "14"))).timeout
	get_tree().quit()
