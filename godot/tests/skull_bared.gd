## (23.12) Skulls whose bone comes out through the underside of their slab: how many points of it, by beast.
## godot --headless --path godot res://tests/skull_bared.tscn -- save=x beasts=man,wolf,… [n=12] [from=1]
extends Node
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	# jobs=alligator:12:opal:smoky,… out=<folder> [yaw=0,0.5]: pictures (in a window)
	if a.has("jobs"):
		DirAccess.make_dir_recursive_absolute(String(a.out))
		var st := SpecStudio.make(420)
		add_child(st.vp)
		st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		await get_tree().process_frame
		for job: String in String(a.jobs).split(","):
			var j := job.split(":")
			var o := {"integ": 100, "beast": "" if j[0] == "man" else j[0]}
			if j.size() > 2 and j[2] != "": o.skin = j[2]
			if j.size() > 3: o.mineral = j[3]
			st.clear()
			var so := Spec.of_stone({id = int(j[1]), sid = "amethyst", kind = "druse", gi = 2, traits = [], legend = false, g = 700, tier = 1, integ = 100,
				form = "skull", skin = "bone", astra = "skull", astra_seed = int(j[1])})
			so.astra_opts = o
			var p := SpecStudio.seat(SpecimenBuilder.build(so))
			st.stage.add_child(p)
			for y: String in String(a.get("yaw", "0")).split(","):
				p.rotation.y = float(y)
				st.cam.look_at_from_position(Vector3(0, 0.3, 6.6), Vector3.ZERO)
				for i in 3:
					st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
				st.vp.get_texture().get_image().save_png(String(a.out).path_join(job.replace(":", "_") + "_" + y + ".png"))
		get_tree().quit()
		return
	for b: String in String(a.get("beasts", "man")).split(","):
		var on := 0
		var ex: Array = []
		for sd in range(int(a.get("from", 1)), int(a.get("from", 1)) + int(a.get("n", 12))):
			var opts := {"integ": 100, "beast": "" if b == "man" else b}
			var r: Node3D = load("res://scripts/astra/skull.gd").call("build", sd, opts)
			if r.has_node("Matrix"): on += 1
			if int(r.get_meta("bared", 0)) > 40: ex.append([sd, r.get_meta("bared"), r.get_meta("skull_genes").skin])
			r.free()
		print("BARED ", b, ": on rock ", on, ", through it ", ex.size(), " ", ex)
	get_tree().quit()
