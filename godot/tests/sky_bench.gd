extends Node
## What the Mines tab costs: opening it (ms) and a frame of it on the graphics chip, turning, against the old list.
##   res://tests/sky_bench.tscn -- save=skyb area=4 winsize=1170x2532 [tiers=3,2,1]
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().size = Vector2i(1170, 2532)
	Save.d.area = 4
	Save.d.reached = 4
	Save.d.boss_tier = [3, 2, 1]
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 30: await get_tree().process_frame
	for who: String in ["old", "sky", "whirl", "sky", "whirl"]:
		var t0 := Time.get_ticks_usec()
		var s: Control = Mines.new() if who == "old" else MinesSky.new()
		add_child(s)
		var t1 := Time.get_ticks_usec()
		var worst := 0.0
		for i in 60:
			var q := Time.get_ticks_usec()
			await get_tree().process_frame
			worst = maxf(worst, (Time.get_ticks_usec() - q) / 1000.0)
		var g := 0.0
		var c := 0.0
		var slow: Array = []
		for i in 200:
			var q := Time.get_ticks_usec()
			if who == "sky": s._want.x += 0.006
			elif who == "whirl":
				# (flying at its fastest, never let to break)
				s._spin.x = SkyWhirl.TOP
				s._whirl.turned = TAU * 2.9
			await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - q) / 1000.0
			if ms > 22.0: slow.append("%d: %.0f" % [i, ms])
			g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			c += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		print("SKYBENCH %s open %.0f ms, worst frame after %.0f ms, gpu %.2f ms, frame %.2f ms, slow frames %s" % [who, (t1 - t0) / 1000.0, worst, g / 200, c / 200, slow])
		s.queue_free()
		await get_tree().process_frame
	get_tree().quit()
