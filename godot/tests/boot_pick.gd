## Stones for the loading screen, on its own background (Boot): godot --path godot res://tests/boot_pick.tscn --
## save=x jobs=amethyst2:89,fluorite:7 out=<folder> [px=300] [yaw=0,1.5] [sheet=<name>] [cols=10]
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var folder := String(a.get("out", "user://boot"))
	DirAccess.make_dir_recursive_absolute(folder)
	var px := int(a.get("px", "300"))
	var st := SpecStudio.make(px, Viewport.MSAA_4X, true)
	add_child(st.vp)
	st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	var jobs := String(a.jobs).split(",")
	var yaws := String(a.get("yaw", "0")).split(",")
	var cols := int(a.get("cols", "10"))
	var n := jobs.size() * yaws.size()
	var sheet := Image.create(px * cols, px * ceili(float(n) / cols), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("#0d121b"))
	var at := 0
	for job: String in jobs:
		var sd := int(job.get_slice(":", 1))
		var root := SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1,
			astra = job.get_slice(":", 0), astra_seed = sd, integ = 100}))
		var genes: Dictionary = root.get_meta("astra_genes", {})
		st.clear()
		var p := SpecStudio.seat(root)
		st.stage.add_child(p)
		for y: String in yaws:
			p.rotation = Vector3(0.12, float(y), 0)
			for i in 3:
				st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			var im := st.vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			sheet.blend_rect(im, Rect2i(0, 0, px, px), Vector2i(at % cols * px, at / cols * px))
			at += 1
		print("PICK ", at, " ", job, " ", genes.keys())
	sheet.save_png(folder.path_join(String(a.get("sheet", "pick")) + ".png"))
	st.clear()
	get_tree().quit()
