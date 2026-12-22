## The gems' colours side by side, one cut (22.12): every tint of AstraSpecies and the plain colour of the species the wheel takes
## that have none — or any colours asked for. godot --path godot --resolution 300x300 res://tests/gem_colours.tscn -- save=x
## [colours=Fig:b8688f,Fig:c2709a…] [sp=cuprite,emerald] [cols=6] out=<file.png>
extends Node

const PX := 260

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var jobs: Array = []   # [label, sRGB]
	if a.has("colours"):
		for c: String in String(a.colours).split(","): jobs.append([c, Color(c.get_slice(":", 1))])
	else:
		for sid: String in AstraSpecies.LIST:
			if a.has("sp") and not sid in String(a.sp).split(","): continue
			if not Lapidary.MOHS.has(sid): continue
			var t: Dictionary = AstraSpecies.LIST[sid].get("tints", {})
			for n: String in t: jobs.append(["%s · %s" % [sid, n], AstraSpecies.tint(sid, n)])
			if t.is_empty(): jobs.append([sid, Data.sp_color(sid)])
	var cols := int(a.get("cols", "6"))
	var st := SpecStudio.make(PX)
	add_child(st.vp)
	# (a perfect brilliant: every plane where the wheel would leave it)
	var fs := []
	for p: Vector4 in GemCuts.make("brilliant").planes: fs.append([p.x, p.y, p.z, p.w, 1])
	var sheet := Image.create(PX * cols, PX * ceili(jobs.size() / float(cols)), false, Image.FORMAT_RGBA8)
	var i := 0
	for j: Array in jobs:
		var c: Color = (j[1] as Color).srgb_to_linear()
		var g := SpecimenBuilder.build(Spec.of_stone({id = 7, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, cut = "brilliant", cq = 1.0, facets = fs, gem_col = [c.r, c.g, c.b, 0]}))
		st.clear()
		var p := SpecStudio.seat(g)
		p.rotation = Vector3(0.12, 0.25, 0.0)
		st.stage.add_child(p)
		for k in 3: await RenderingServer.frame_post_draw
		var im := st.vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(im, Rect2i(0, 0, PX, PX), Vector2i(i % cols * PX, i / cols * PX))
		print("GEM %d|%s|%s" % [i, j[0], (j[1] as Color).to_html(false)])
		i += 1
	st.clear()
	sheet.save_png(String(a.get("out", "user://gem_colours.png")))
	get_tree().quit()
