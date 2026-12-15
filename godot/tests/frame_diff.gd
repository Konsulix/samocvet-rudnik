extends SceneTree
## (15.12) the lurker's frame shader against its old self (tests/_frame_old.gdshader), pixel by pixel.
func _init() -> void:
	_run.call_deferred()

func _vp(sh: Shader, u: Dictionary) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(720, 1240)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new()
	r.size = Vector2(720, 1240)
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in u: m.set_shader_parameter(k, u[k])
	r.material = m
	v.add_child(r)
	root.add_child(v)
	return v

func _run() -> void:
	var old: Shader = load("res://tests/_frame_old.gdshader")
	var new: Shader = load("res://shaders/card_lurk_frame.gdshader")
	var worst := 0.0
	for case in 3:
		var u := {"size": Vector2(360, 620), "now": 5.0 + case * 2.3, "panel_y": 380.0, "panel": Vector4(7, 380, 346, 0),
			"stir": [0.0, 0.6, 1.0][case], "wet": [0.0, 0.0, 0.7][case],
			"flags": PackedVector4Array([Vector4(290, 380, 60, 70), Vector4.ZERO])}
		var a := _vp(old, u)
		var b := _vp(new, u)
		for i in 3: await RenderingServer.frame_post_draw
		var ia := a.get_texture().get_image()
		var ib := b.get_texture().get_image()
		var mx := 0.0
		var bad := 0
		for y in 1240:
			for x in 720:
				var ca := ia.get_pixel(x, y)
				var cb := ib.get_pixel(x, y)
				var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), maxf(absf(ca.b - cb.b), absf(ca.a - cb.a)))
				if d > 1.5 / 255.0: bad += 1
				mx = maxf(mx, d)
		worst = maxf(worst, mx)
		print("FRAMEDIFF case %d max %.4f, pixels off %d" % [case, mx, bad])
		a.queue_free()
		b.queue_free()
	print("FRAMEDIFF worst %.4f" % worst)
	quit()
