extends SceneTree
## (15.12) The fern spring's frame shader (card_spring_frame.gdshader): old vs new, pixel by pixel, and GPU time.
## A card 360x600 pt at 2.5 px/pt, three moments: stone (no spring), spring (cracks and moss full), going (browning).
## Diff:  godot --path godot -s res://tests/spring_frame_bench.gd -- diff res://tests/_spring_frame_old.gdshader res://shaders/card_spring_frame.gdshader
## Bench: godot --path godot -s res://tests/spring_frame_bench.gd -- bench res://a.gdshader res://b.gdshader ...
## (bench: 16 stacked copies — one copy leaves the PC's GPU idling at a low clock, the time then says nothing)
const K := 2.5
const SIZE := Vector2(360, 600)
const PAD := 12.0
const CASES := [[0.0, 0.0, 0.0, 3.0], [260.0, 120.0, 0.0, 9.0], [150.0, 60.0, 0.6, 18.0]]

func _init() -> void:
	_run.call_deferred()

func _mat(path: String, c: Array) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("size", SIZE)
	m.set_shader_parameter("pad", PAD)
	m.set_shader_parameter("r", 19.5)
	m.set_shader_parameter("now", c[3])
	m.set_shader_parameter("panel", Vector4(7, 372, 346, 0))
	m.set_shader_parameter("panel_r", 22.0)
	m.set_shader_parameter("rim_x", Vector2(5.0 / 3.6 + 10.0 / 3.6, 360 - 5.0 / 3.6 - 10.0 / 3.6))
	m.set_shader_parameter("rim_w", 20.0 / 3.6)
	m.set_shader_parameter("rim_up", 46.0)
	m.set_shader_parameter("flags", PackedVector4Array([Vector4(300, 360, 40, 80), Vector4.ZERO]))
	var rts := PackedVector2Array([Vector2(40, 360), Vector2(320, 360), Vector2(9, 372), Vector2(351, 372),
		Vector2(30, 600), Vector2(330, 600)])
	m.set_shader_parameter("n_roots", rts.size())
	while rts.size() < 10: rts.append(Vector2(-9999, -9999))
	m.set_shader_parameter("roots", rts)
	m.set_shader_parameter("crack_r", c[0])
	m.set_shader_parameter("moss_r", c[1])
	m.set_shader_parameter("dry", c[2])
	m.set_shader_parameter("rock_tex", load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
	m.set_shader_parameter("rock_nrm", load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
	m.set_shader_parameter("moss_tex", load("res://assets/textures/concrete_moss/concrete_moss_diff_1k.jpg"))
	m.set_shader_parameter("moss_nrm", load("res://assets/textures/concrete_moss/concrete_moss_nor_gl_1k.jpg"))
	return m

func _vp(m: ShaderMaterial, copies: int) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i((SIZE + Vector2(PAD, PAD) * 2.0) * K)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in copies:
		var r := ColorRect.new()
		r.size = Vector2(v.size)
		r.material = m
		v.add_child(r)
	root.add_child(v)
	return v

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	var paths := args.slice(1)
	if mode == "diff":
		for ci in CASES.size():
			var imgs := []
			for path in paths:
				var v := _vp(_mat(path, CASES[ci]), 1)
				for i in 4: await RenderingServer.frame_post_draw
				imgs.append(v.get_texture().get_image())
				v.queue_free()
			var a: Image = imgs[0]
			var b: Image = imgs[1]
			var off := 0
			var mx := 0.0
			for y in a.get_height():
				for x in a.get_width():
					var ca := a.get_pixel(x, y)
					var cb := b.get_pixel(x, y)
					var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), maxf(absf(ca.b - cb.b), absf(ca.a - cb.a)))
					if d > 0.0: off += 1
					mx = maxf(mx, d)
			print("SPRINGDIFF case %d: %d px off, max %.4f" % [ci, off, mx])
			a.save_png("user://spring_frame_old_%d.png" % ci)
			b.save_png("user://spring_frame_new_%d.png" % ci)
	else:
		for round in 2:
			for ci in CASES.size():
				for path in paths:
					var m := _mat(path, CASES[ci])
					var v := _vp(m, 16)
					var rid := v.get_viewport_rid()
					RenderingServer.viewport_set_measure_render_time(rid, true)
					for i in 15: await RenderingServer.frame_post_draw
					var sum := 0.0
					for i in 80:
						await RenderingServer.frame_post_draw
						sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
					print("SPRINGBENCH case %d %s %.3f ms" % [ci, path.get_file(), sum / 80.0 / 16.0])
					v.queue_free()
					await RenderingServer.frame_post_draw
	quit()
