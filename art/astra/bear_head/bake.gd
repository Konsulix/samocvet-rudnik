# Blender -- <directory> --pack --views skip
# godot --headless --path godot --script <absolute path>/bake.gd -- <directory>
extends SceneTree

func _init() -> void:
	var dir := OS.get_cmdline_user_args()[0]
	var raw := FileAccess.open(dir.path_join("spelaeus.raw"),FileAccess.READ)
	var count := raw.get_32()
	var faces := raw.get_32()
	var data := raw.get_buffer(56*count).to_float32_array()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var texcoords := PackedVector2Array()
	var rig := PackedVector2Array()
	points.resize(count)
	normals.resize(count)
	colors.resize(count)
	texcoords.resize(count)
	rig.resize(count)
	for i in count:
		var j := i*14
		points[i] = Vector3(data[j],data[j+1],data[j+2])
		normals[i] = Vector3(data[j+3],data[j+4],data[j+5])
		colors[i] = Color(data[j+6],data[j+7],data[j+8],data[j+9]/15.0)
		texcoords[i] = Vector2(data[j+10],data[j+11])
		rig[i] = Vector2(data[j+12],data[j+13])
		assert(normals[i].is_normalized() and points[i].is_finite())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = texcoords
	arrays[Mesh.ARRAY_TEX_UV2] = rig
	arrays[Mesh.ARRAY_INDEX] = raw.get_buffer(faces*12).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var path := "res://assets/astra/den/spelaeus.res"
	var err := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
	print(path," ",mesh.get_aabb()," ",count," vertices ",faces," triangles ",error_string(err))
	quit(err)
