extends SceneTree
## (15.12) GPU time of the lurker's water shader variants over a phone-sized panel (1080x780 px), one at a time.
## Run: godot --path godot -s res://tests/swamp_bench.gd -- res://a.gdshader res://b.gdshader ...
func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var paths := OS.get_cmdline_user_args()
	for round in 3:
		for path in paths:
			var v := SubViewport.new()
			v.size = Vector2i(1080, 900)
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var bg := TextureRect.new()
			bg.texture = load("res://assets/ui/level_bg/0_1.png")
			bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg.stretch_mode = TextureRect.STRETCH_SCALE
			bg.size = Vector2(1080, 900)
			v.add_child(bg)
			var bc := BackBufferCopy.new()
			bc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
			v.add_child(bc)
			var m := ShaderMaterial.new()
			m.shader = load(path)
			m.set_shader_parameter("size", Vector2(360, 260))
			m.set_shader_parameter("spx", Vector2(3.0 / 1080, 3.0 / 900))
			m.set_shader_parameter("strider_tex", load("res://assets/specimen/lurker/strider.png"))
			m.set_shader_parameter("head_tex", load("res://assets/specimen/lurker/head.png"))
			m.set_shader_parameter("body_tex", load("res://assets/specimen/lurker/body.png"))
			var ws := PackedVector4Array([Vector4(10, 15, 60, 18), Vector4(175, 15, 50, 18), Vector4(10, 50, 90, 18),
				Vector4(175, 50, 40, 18), Vector4(10, 85, 60, 18), Vector4(175, 85, 70, 18), Vector4.ZERO, Vector4.ZERO])
			m.set_shader_parameter("words", ws)
			m.set_shader_parameter("dry", PackedVector4Array([Vector4(20, 200, 140, 44), Vector4(200, 200, 140, 44), Vector4.ZERO, Vector4.ZERO]))
			m.set_shader_parameter("head", Vector2(220, 130))
			m.set_shader_parameter("up", 1.0)
			# (stacked: one copy leaves the GPU idling at a low clock, the time then says nothing)
			for k in 16:
				var r := ColorRect.new()
				r.position = Vector2(0, 120)
				r.size = Vector2(1080, 780)
				r.material = m
				v.add_child(r)
			root.add_child(v)
			var rid := v.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(rid, true)
			for i in 20: await RenderingServer.frame_post_draw
			var sum := 0.0
			for i in 150:
				m.set_shader_parameter("now", 10.0 + i * 0.016)
				await RenderingServer.frame_post_draw
				sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			print("SWAMPBENCH %s %.3f ms" % [path.get_file(), sum / 150.0 / 16.0])
			v.queue_free()
			await RenderingServer.frame_post_draw
	quit()
