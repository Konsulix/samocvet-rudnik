extends Node
## the looks of a rare gene's light side by side, plain and for the rarest, filmed:
##   godot --path godot --resolution 780x1688 res://tests/gene_glow_view.tscn -- save=x out=<folder> [n=110]
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(a.get("out", "user://glow"))
	DirAccess.make_dir_recursive_absolute(out)
	var root := Control.new()
	root.scale = Vector2.ONE * float(a.get("k", "1.0"))
	add_child(root)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/kit/slate.png")
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.size = Vector2(1200, 1200)
	bg.scale = Vector2.ONE * 0.35
	root.add_child(bg)
	await get_tree().process_frame
	for i in 4:
		for j in 2:
			var c := Reveal.chip(["Anomaly", "Planets"][j], true)
			c.position = Vector2(62 + j * 150, 34 + i * 58)
			root.add_child(c)
			GeneGlow.look = i + 1
			GeneGlow.put(c, j == 1)
		var n := Kit.label(str(i + 1), 15, UI.display, Kit.DIM)
		n.position = Vector2(16, 34 + i * 58)
		root.add_child(n)
	var t0 := Time.get_ticks_msec()
	for f in int(a.get("n", "110")):
		var t := Time.get_ticks_msec()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().get_region(Rect2i(0, 0, int(330 * root.scale.x * 2.0), int(262 * root.scale.x * 2.0))).save_jpg(out.path_join("%03d.jpg" % f), 0.92)
		await get_tree().create_timer(maxf(0.0, 0.05 - (Time.get_ticks_msec() - t) * 0.001)).timeout
	print("FILMED %.1f s" % ((Time.get_ticks_msec() - t0) * 0.001))
	get_tree().quit()
