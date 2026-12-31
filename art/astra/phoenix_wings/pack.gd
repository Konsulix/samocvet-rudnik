# Pack the Blender lofts directly, preserving signed UVs and quill anchors.
# Run with godot --resolution 320x240 --path godot --script <absolute>/pack.gd -- <dir> save=astra_phoenix3
# ImageTexture3D serializes via the renderer. The headless dummy has no images.
extends SceneTree

const OUT := "res://assets/astra/phoenix/"
const DIM := 96


func _init() -> void:
	if DisplayServer.get_name()=="headless":
		push_error("Packing the 3D texture requires a renderer")
		quit(1)
		return
	var dir := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for piece in ["flight","cascade","raven","hornbill","spoonbill","coals"]:
		var path := dir.path_join(piece+".raw")
		if not FileAccess.file_exists(path):
			continue
		var raw := FileAccess.open(path,FileAccess.READ)
		var data := _volume(raw) if piece=="coals" else _loft(raw)
		var err := ResourceSaver.save(data,OUT+piece+".res",ResourceSaver.FLAG_COMPRESS)
		print(piece," ",error_string(err))
		if err!=OK:
			quit(err)
			return
	quit()


func _loft(raw: FileAccess) -> Resource:
	var count := raw.get_32()
	var faces := raw.get_32()
	var stream := raw.get_buffer(72*count).to_float32_array()
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var color := PackedColorArray()
	var coords := PackedVector2Array()
	var joint := PackedVector2Array()
	var root := PackedFloat32Array()
	pos.resize(count)
	normal.resize(count)
	color.resize(count)
	coords.resize(count)
	joint.resize(count)
	root.resize(4*count)
	for i in count:
		var j := i*18
		pos[i] = Vector3(stream[j],stream[j+1],stream[j+2])
		normal[i] = Vector3(stream[j+3],stream[j+4],stream[j+5])
		color[i] = Color(stream[j+6],stream[j+7],stream[j+8],stream[j+9])
		coords[i] = Vector2(stream[j+10],stream[j+11])
		joint[i] = Vector2(stream[j+12],stream[j+13])
		for k in 4:
			root[4*i+k] = stream[j+14+k]
		assert(pos[i].is_finite() and normal[i].is_normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_COLOR] = color
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_TEX_UV2] = joint
	arrays[Mesh.ARRAY_CUSTOM0] = root
	arrays[Mesh.ARRAY_INDEX] = raw.get_buffer(faces*12).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	assert(mesh.get_surface_count()==1)
	print(mesh.get_aabb()," ",count," vertices ",faces," triangles")
	return mesh


func _volume(raw: FileAccess) -> Resource:
	var layers: Array[Image] = []
	for i in DIM:
		layers.append(Image.create_from_data(DIM,DIM,false,Image.FORMAT_RGBA8,raw.get_buffer(DIM*DIM*4)))
	var field := ImageTexture3D.new()
	var result := field.create(Image.FORMAT_RGBA8,DIM,DIM,DIM,false,layers)
	assert(result==OK)
	return field
