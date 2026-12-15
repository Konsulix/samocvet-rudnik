extends SceneTree
## (15.12) the lurker's water shader against its old self: the same picture under it, the same uniforms, pixel by pixel.
## Run: godot --path godot -s res://tests/swamp_diff.gd  (needs tests/_swamp_old.gdshader — the old copy)
const W := 780
const H := 900
const PS := Vector2(360, 260)
const K := 2.0   # pixels a point

func _init() -> void:
	_run.call_deferred()

func _vp(sh: Shader, u: Dictionary) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(W, H)
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/level_bg/0_1.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.size = Vector2(W, H)
	v.add_child(bg)
	# some words and a button under it, bright on the dark
	for i in 6:
		var l := Label.new()
		l.text = ["Weight", "320 g", "Condition", "Fine", "Value", "1,250"][i]
		l.add_theme_font_size_override("font_size", 30)
		l.position = Vector2(40 + (i % 2) * 330, 330 + (i / 2) * 70)
		v.add_child(l)
	var bc := BackBufferCopy.new()
	bc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	v.add_child(bc)
	var r := ColorRect.new()
	r.position = Vector2(30, 300)
	r.size = PS * K
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in u: m.set_shader_parameter(k, u[k])
	r.material = m
	v.add_child(r)
	root.add_child(v)
	return v

func _arr(n: int, fill: Vector4, set: Dictionary) -> PackedVector4Array:
	var a := PackedVector4Array()
	a.resize(n)
	for i in n: a[i] = set.get(i, fill)
	return a

func _run() -> void:
	var old: Shader = load("res://tests/_swamp_old.gdshader")
	var new: Shader = load(OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "res://shaders/card_swamp.gdshader")
	var worst := 0.0
	for case in 4:
		var now := 10.0 + case * 3.7
		var u := {"size": PS, "spx": Vector2(K / W, K / H), "now": now,
			"strider_tex": load("res://assets/specimen/lurker/strider.png"), "head_tex": load("res://assets/specimen/lurker/head.png"),
			"body_tex": load("res://assets/specimen/lurker/body.png"),
			"words": _arr(8, Vector4.ZERO, {0: Vector4(10, 15, 60, 18), 1: Vector4(175, 15, 50, 18), 2: Vector4(10, 50, 90, 18),
				3: Vector4(175, 50, 40, 18), 4: Vector4(10, 85, 60, 18), 5: Vector4(175, 85, 70, 18)}),
			"dry": _arr(4, Vector4.ZERO, {0: Vector4(20, 200, 140, 44), 1: Vector4(200, 200, 140, 44)}),
			"rings": _arr(10, Vector4(0, 0, -99, 0), {0: Vector4(120, 120, now - 0.6, 1.0), 1: Vector4(260, 60, now - 1.5, 0.4)}),
			"bubs": _arr(12, Vector4.ZERO, {0: Vector4(90, 140, now - 0.5, 2.5), 1: Vector4(300, 150, now - 1.8, 2.0)}),
			"striders": _arr(3, Vector4.ZERO, {0: Vector4(140, 165, 0.7, 1.0), 1: Vector4(300, 120, 2.0, 1.0)}),
			"strider_v": _arr(3, Vector4.ZERO, {0: Vector4(20, 10, 0.3, 4), 1: Vector4(0, 0, 1.0, 6)}),
			"trail": _arr(24, Vector4.ZERO, {0: Vector4(60, 170, now - 5.0, 1), 1: Vector4(80, 160, now - 4.0, 1),
				2: Vector4(100, 150, now - 3.0, 1), 3: Vector4(130, 140, now - 2.0, 1), 4: Vector4(160, 135, now - 1.0, 1)}),
		}
		if case >= 1:
			u["head"] = Vector2(220, 130)
			u["dir"] = Vector2(-0.8, 0.3).normalized()
			u["up"] = 0.4 + 0.2 * case
			u["speed"] = 0.5
			u["beat"] = 1.3
		if case >= 2:
			u["burst"] = Vector4(200, 110, now - 1.2, 1)
			u["mud"] = Vector4(200, 110, now - 1.2, 1)
			u["sink_k"] = 0.6
			u["sink_at"] = Vector2(200, 110)
		if case == 3:
			u["finger"] = Vector4(90, 120, 1.0, 0)
			u["fpath"] = _arr(32, Vector4(0, 0, -99, 0), {0: Vector4(40, 100, now - 1.0, 1), 1: Vector4(60, 110, now - 0.6, 1),
				2: Vector4(80, 118, now - 0.3, 1), 3: Vector4(90, 120, now - 0.05, 1)})
			u["fpath_n"] = 4
			u["fpath_box"] = Vector4(20, 80, 110, 140)
			u["flag"] = _arr(2, Vector4.ZERO, {0: Vector4(300, 0, 60, 60)})
		var a := _vp(old, u)
		var b := _vp(new, u)
		for i in 3: await RenderingServer.frame_post_draw
		var ia := a.get_texture().get_image()
		var ib := b.get_texture().get_image()
		var mx := 0.0
		var bad := 0
		for y in range(0, H):
			for x in range(0, W):
				var ca := ia.get_pixel(x, y)
				var cb := ib.get_pixel(x, y)
				var d := maxf(maxf(absf(ca.r - cb.r), absf(ca.g - cb.g)), absf(ca.b - cb.b))
				if d > 1.5 / 255.0: bad += 1
				mx = maxf(mx, d)
		worst = maxf(worst, mx)
		print("SWAMPDIFF case %d max %.4f, pixels off %d" % [case, mx, bad])
		if case == 3:
			ia.save_png("user://swamp_old.png")
			ib.save_png("user://swamp_new.png")
		a.queue_free()
		b.queue_free()
	print("SWAMPDIFF worst %.4f" % worst)
	quit()
