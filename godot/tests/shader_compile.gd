extends Node
## Draws every shader of res://shaders once (a quad for spatial, a rect for canvas_item): compile errors show in the log.
##   "$G" --path godot --resolution 400x300 res://tests/shader_compile.tscn
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 0, 3)
	var n := 0
	for dir in ["res://shaders/", "res://shaders/gen/"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gdshader"): continue
			var sh := load(dir + f) as Shader
			if sh == null: continue
			var m := ShaderMaterial.new()
			m.shader = sh
			n += 1
			if sh.get_mode() == Shader.MODE_SPATIAL:
				var mi := MeshInstance3D.new()
				mi.mesh = QuadMesh.new()
				mi.material_override = m
				add_child(mi)
			elif sh.get_mode() == Shader.MODE_CANVAS_ITEM:
				var r := ColorRect.new()
				r.size = Vector2(20, 20)
				r.material = m
				add_child(r)
	print("SHADERS drawn ", n)
	for i in 4: await get_tree().process_frame
	print("SHADERS done")
	get_tree().quit()
