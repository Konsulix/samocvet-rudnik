extends SceneTree
## (14.12) the phoenix's plumage shader against its old self: the same uniforms in the same frame, pixel by pixel.
## Run: godot --path godot -s res://tests/plume_diff.gd  (needs tests/_plume_old.gdshader — the old copy)
func _init() -> void:
	_run.call_deferred()

func _vp(sh: Shader, u: Dictionary) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(1050, 1836)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new()
	r.size = Vector2(1050, 1836)
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in u: m.set_shader_parameter(k, u[k])
	r.material = m
	v.add_child(r)
	root.add_child(v)
	return v

func _run() -> void:
	var old: Shader = load("res://tests/_plume_old.gdshader")
	var new: Shader = load("res://shaders/card_phx_plume.gdshader")
	var tp := PackedVector4Array()
	tp.resize(16)
	for i in 16: tp[i] = Vector4(-999, -999, -99, 0)
	tp[13] = Vector4(60, 470, 0.5, 0)
	tp[14] = Vector4(80, 480, 1.0, 0)
	tp[15] = Vector4(300, 100, 1.5, 0)
	var worst := 0.0
	for mode in [0, 1, 2]:
		for burn in [-1.0, 40.0, 150.0, 300.0, 520.0, 800.0]:
			for live in [false, true]:
				var u := {"size": Vector2(350, 612), "pos": Vector2.ZERO, "card": Vector2(350, 612), "mode": mode,
					"win": Vector4(8, 8, 334, 380), "pan": Vector4(8, 360, 334, 244), "org": Vector2(175, 190),
					"burn": burn, "clock": maxf(burn, 0.0) / 260.0, "flare": 0.3, "live": live, "touch": tp, "now_t": 2.0, "pal": 2}
				if mode == 1:
					u["size"] = Vector2(334, 244)
					u["pos"] = Vector2(8, 360)
				var a := _vp(old, u)
				var b := _vp(new, u)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var ia := a.get_texture().get_image()
				var ib := b.get_texture().get_image()
				var mx := 0.0
				var bad := 0
				for y in range(0, 1836, 2):
					for x in range(0, 1050, 2):
						var ca := ia.get_pixel(x, y)
						var cb := ib.get_pixel(x, y)
						var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), maxf(absf(ca.b - cb.b), absf(ca.a - cb.a)))
						if d > 1.5 / 255.0: bad += 1
						mx = maxf(mx, d)
				worst = maxf(worst, mx)
				print("PLUMEDIFF mode %d burn %5.0f live %-5s max %.4f, pixels off %d" % [mode, burn, live, mx, bad])
				a.queue_free()
				b.queue_free()
	print("PLUMEDIFF worst %.4f" % worst)
	quit()
