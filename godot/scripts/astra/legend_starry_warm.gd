# Keep runs this once on the splash. A canvas shader warmed with a
# ColorRect needs a different pipeline for indexed 2D vertices. Compile
# those tiny batches here too, never from attach or the first discharge.
extends RefCounted


static func _static_init() -> void:
	if Engine.is_editor_hint():
		return
	var tree := Engine.get_main_loop() as SceneTree
	if not tree or not tree.root:
		return
	var cover := CanvasLayer.new()
	cover.layer = -125
	var clip := Control.new()
	clip.clip_contents = true
	clip.size = Vector2(2.,2.)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(clip)
	for path in ["stars","tail","sparks"]:
		var m := ShaderMaterial.new()
		m.shader = Keep.res("res://shaders/astra_night_"+path+".gdshader")
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])
		data[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])
		if path!="tail":
			data[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE])
		data[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		var sample := MeshInstance2D.new()
		sample.material = m
		sample.mesh = mesh
		clip.add_child(sample)
	tree.root.add_child(cover)
	RenderingServer.frame_post_draw.connect(cover.queue_free,CONNECT_ONE_SHOT)
