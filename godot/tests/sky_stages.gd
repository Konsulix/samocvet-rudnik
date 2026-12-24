extends Node
## Every stage of the Mines sky's keepers in one go, at a phone's size (the constellation cut out, a column a stage):
##   res://tests/sky_stages.tscn -- save=<name> quiet mines=1,3 out=user://x.png [old_fig]
func _ready() -> void:
	var out := "user://sky_stages.png"
	var mines: Array = [1, 3]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.trim_prefix("out=")
		if a.begins_with("mines="): mines = Array(a.trim_prefix("mines=").split(",")).map(func(s: String) -> int: return int(s))
	get_window().size = Vector2i(1170, 2532)
	Save.d.area = 7
	Save.d.reached = 7
	for i in 20: await get_tree().process_frame
	var sheet := Image.create_empty(4 * 1000, mines.size() * 1160, false, Image.FORMAT_RGB8)
	for r in mines.size():
		for w in 4:
			var a: int = mines[r]
			while (Save.d.boss_tier as Array).size() <= a: Save.d.boss_tier.append(0)
			while (Save.d.boss_won as Array).size() <= a: Save.d.boss_won.append(false)
			Save.d.boss_tier[a] = w
			Save.d.boss_won[a] = w > 0
			MinesSky.test_look = [MinesSky.place(a).x, MinesSky.place(a).y + MinesSky.AIM]
			var s := MinesSky.new()
			add_child(s)
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(90, 700, 990, 1150), Vector2i(w * 1000 + 5, r * 1160 + 5))
			s.queue_free()
			await get_tree().process_frame
	sheet.save_png(out)
	print("STAGES saved")
	get_tree().quit()
