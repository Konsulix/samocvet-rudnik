## Does a stone's picture jump as it turns? Films Astra's stones turning a hair a frame in the card's studio and measures, pixel by
## pixel, how far a frame is from the middle of its two neighbours (a smooth turn: near zero; a face that flickers: high).
## godot --path godot res://tests/astra_jitter.tscn -- save=x jobs=aquamarine:12,skull:5:smoky | plain=aquamarine out=<folder> [n=9] [step=0.12] [px=500] [yaw=0] [pitch=0.6]
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var folder := String(a.get("out", "user://jitter"))
	DirAccess.make_dir_recursive_absolute(folder)
	var px := int(a.get("px", "500"))
	var jobs: Array = Array(String(a.get("jobs", "")).split(",", false))
	if a.has("plain"):   # (aquamarines alone on their rock, the darkest colour, nothing inside: the owner's stone of 23.12)
		var Roll := load("res://scripts/astra/aquamarine_roll.gd")
		var sd := 1
		while jobs.size() < int(a.get("many", "8")):
			var r: RefCounted = Roll.new(sd)
			if r.form == 0 and r.badges.is_empty() and r.water == 3 and not r.fluted: jobs.append("aquamarine:%d" % sd)
			sd += 1
	var st := SpecStudio.make(px)
	add_child(st.vp)
	st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	for job: String in jobs:
		var sd := int(job.get_slice(":", 1))
		var root: Node3D
		if job.begins_with("skull:"):   # (skull:seed[:mineral[:beast]])
			var o := {integ = 100, beast = job.get_slice(":", 3) if job.get_slice_count(":") > 3 else ""}
			if job.get_slice_count(":") > 2: o.mineral = job.get_slice(":", 2)
			root = SpecimenBuilder.build({id = sd, seed = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, form = "skull",
				astra = "skull", astra_seed = sd, integ = 100, astra_opts = o})
		else:
			root = SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1,
				astra = job.get_slice(":", 0), astra_seed = sd, integ = 100}))
		st.clear()
		var p := SpecStudio.seat(root)
		var tilt := Node3D.new()   # (pitch: seen from above, as a finger turns it)
		tilt.rotation.x = float(a.get("pitch", "0"))
		st.stage.add_child(tilt)
		tilt.add_child(p)
		for i in int(a.get("n", "9")):
			p.rotation.y = float(a.get("yaw", "0")) + deg_to_rad(i * float(a.get("step", "0.12")))
			for k in (3 if i == 0 else 1):
				st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			var im := st.vp.get_texture().get_image()
			im.save_png(folder.path_join("%s_%02d.png" % [job.replace(":", "_"), i]))
		print("JITTER ", job, " ", root.get_meta("composition", ""), " ", (root.get_meta("astra_genes", {}) as Dictionary).keys())
	st.clear()
	get_tree().quit()
