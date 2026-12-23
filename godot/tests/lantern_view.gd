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
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("shot="))
			get_tree().quit()
