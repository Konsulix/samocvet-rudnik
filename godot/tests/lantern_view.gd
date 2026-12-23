extends Control
## The interface's lantern, big, for a look: `--resolution 900x600 res://tests/lantern_view.tscn -- save=x shot=<abs path> [after=2]`
func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#24262c")
	bg.size = Vector2(4000, 4000)
	add_child(bg)
	for a: Array in [[340.0, Vector2(300, 6)], [64.0, Vector2(640, 40)]]:
		var l := KitLantern.new(a[0])
		l.position = a[1]
		add_child(l)
	var t := KitMetal.Taut.new()
	t.position = Vector2(640, 260)
	t.scale = Vector2(3, 3)
	add_child(t)
	t.pull([[Vector2(0, 0), Vector2(14, 26)]])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await get_tree().create_timer(2.0).timeout
			# (poke: a finger pushes the big one; saved before and 0.5 s after)
			if "poke" in OS.get_cmdline_user_args():
				get_viewport().get_texture().get_image().save_png(a.trim_prefix("shot=").replace(".png", "_0.png"))
				var e := InputEventScreenTouch.new()
				e.pressed = true
				e.position = get_viewport().get_screen_transform() * Vector2(660, 95)
				Input.parse_input_event(e)
				await get_tree().create_timer(3.0 if "long" in OS.get_cmdline_user_args() else 0.5).timeout
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("shot="))
			get_tree().quit()
