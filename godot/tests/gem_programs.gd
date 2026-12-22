## Every gem program the finds can call for, compiled and drawn once (GemInside.programs): a name clash between a gene's
## shader and gem_carve shows as a white gem on one card only (22.12: the wheel's `heat` against the planets').
## godot --path godot --resolution 300x300 res://tests/gem_programs.tscn -- save=x quiet [part=0/3]   (look for SHADER ERROR, WHITE)
extends Node

func _ready() -> void:
	var gi := preload("res://scripts/astra/gem_inside.gd")
	var part := 0
	var of := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.get_slice("=", 1).get_slice("/", 0))
			of = int(a.get_slice("/", 1))
	var src: Dictionary = gi.programs(9999)
	var st := SpecStudio.make(96)
	add_child(st.vp)
	var pl: Array[Vector4] = []
	for p: Vector4 in GemCuts.make("brilliant").planes: pl.append(p)
	var kd := PackedFloat32Array()
	kd.resize(pl.size())
	kd.fill(1.0)
	var fs := GemCuts.shave([], pl)
	var mi := MeshInstance3D.new()
	mi.mesh = GemCuts.surface(fs, pl, kd)
	mi.basis = Basis(Vector3.RIGHT, 1.2)
	st.stage.add_child(mi)
	var i := 0
	var bad := 0
	for n: String in src:
		i += 1
		if i % of != part: continue
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = src[n]
		m.set_shader_parameter("body", Color(0.05, 0.2, 0.1))
		m.set_shader_parameter("inner_axes", Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP))
		m.set_shader_parameter("inner_origin", Vector4(0, -0.27, 0, 1))
		for u: Dictionary in m.shader.get_shader_uniform_list():   # (an unset map is white: no false alarm)
			if String(u.get("hint_string", "")).begins_with("Texture"): m.set_shader_parameter(u.name, preload("res://assets/astra/inclusions.png"))
		GemCuts.set_shell(m, fs, pl, kd)
		mi.material_override = m
		for k in 2: await RenderingServer.frame_post_draw
		var im := st.vp.get_texture().get_image()
		var c := Color(0, 0, 0)
		for q: Vector2i in [Vector2i(40, 40), Vector2i(56, 44), Vector2i(48, 56), Vector2i(42, 54)]: c += im.get_pixelv(q) * 0.25
		if m.shader.get_shader_uniform_list().is_empty() or minf(c.r, minf(c.g, c.b)) > 0.85:
			bad += 1
			print("WHITE ", n, " ", c)
	print("PROGRAMS part %d of %d: %d in all, bad %d" % [part, of, src.size(), bad])
	get_tree().quit()
