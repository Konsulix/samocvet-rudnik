## Astra's stones in the card's studio, one picture each, the same angle every run (for before / after on the same seeds):
## godot --path godot res://tests/astra_sheet.tscn -- save=x jobs=quartz:2,emerald:95 out=<folder> [px=420] [yaw=0,0.6,…] [fov=13 aim=rutile — close on a gene's callout]
## A builder that is not in the game yet is taken by its script's name too.
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var folder := String(a.get("out", "user://sheet"))
	DirAccess.make_dir_recursive_absolute(folder)
	var st := SpecStudio.make(int(a.get("px", "420")))
	add_child(st.vp)
	st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	for job: String in String(a.jobs).split(","):
		var script := job.get_slice(":", 0)
		var t0 := Time.get_ticks_msec()
		var sd := int(job.get_slice(":", 1))
		var root := SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1,
			astra = script, astra_seed = sd, integ = 100}))
		var ms := Time.get_ticks_msec() - t0
		var genes: Dictionary = root.get_meta("astra_genes", {})
		st.clear()
		var p := SpecStudio.seat(root)
		st.stage.add_child(p)
		var pin: Array = (root.get_meta("grown", {}) as Dictionary).get(String(a.get("aim", "")), [])
		for y: String in String(a.get("yaw", "0")).split(","):
			p.rotation.y = float(y)
			var at := p.transform * root.transform * (pin[0][0] as Vector3) if pin.size() else Vector3.ZERO
			st.cam.fov = float(a.get("fov", "28"))
			st.cam.look_at_from_position(Vector3(0, 0.3, 6.6), at)
			for i in 3:
				st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			st.vp.get_texture().get_image().save_png(folder.path_join(job.replace(":", "_") + ("" if y == "0" else "_" + y) + ".png"))
		print("SHEET ", job, " ", ms, " ms ", genes.keys())
	st.clear()
	get_tree().quit()
