## --headless --path godot -s <absolute script> -- export|pack
## Between the two commands run Blender -b --factory-startup -P lush_flowers.py
extends SceneTree

const KEYS := ["rose","daisy_0"]

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var source = load("res://scripts/specimen/spec_flora.gd")
    var dir: String = get_script().resource_path.get_base_dir().path_join("lush_tmp")
    DirAccess.make_dir_recursive_absolute(dir)
    var export_mode := OS.get_cmdline_user_args()[0]=="export"
    var data := Resource.new()
    for key in KEYS:
        if export_mode:
            var a: Array = source.model(key).surface_get_arrays(0)
            var file := FileAccess.open(dir.path_join(key+".bin"),FileAccess.WRITE)
            for bytes: PackedByteArray in [a[Mesh.ARRAY_VERTEX].to_byte_array(),a[Mesh.ARRAY_TEX_UV].to_byte_array(),a[Mesh.ARRAY_INDEX].to_byte_array()]:
                file.store_32(bytes.size())
                file.store_buffer(bytes)
            file.close()
            continue
        var buf := FileAccess.get_file_as_bytes(dir.path_join(key+".lod")).to_float32_array()
        var tool := SurfaceTool.new()
        tool.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in range(0,buf.size(),8):
            tool.set_normal(Vector3(buf[i+3],buf[i+4],buf[i+5]))
            tool.set_uv(Vector2(buf[i+6],buf[i+7]))
            tool.add_vertex(Vector3(buf[i],buf[i+1],buf[i+2]))
        tool.generate_tangents()
        tool.index()
        tool.optimize_indices_for_cache()
        var mesh := tool.commit()
        var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var hull := PackedVector3Array()
        for v in mesh.create_convex_shape(true,false).points:
            var nearest := Vector3.INF
            for p in points:
                if p.distance_squared_to(v)<nearest.distance_squared_to(v): nearest=p
            hull.append(nearest)
        var foot := AABB()
        var faces := mesh.get_faces()
        for i in range(0,faces.size(),3):
            var a := faces[i]
            var b := faces[i+1]
            var c := faces[i+2]
            if minf(a.y,minf(b.y,c.y))<0.15: foot=foot.expand(a).expand(b).expand(c)
        var feet := PackedVector3Array()
        for i in 8: feet.append(foot.get_endpoint(i))
        print(key," tris ",faces.size()/3," vertices ",points.size()," hull ",hull.size()," foot ",foot)
        data.set_meta(key,{mesh=mesh,hull=hull,feet=feet})
    if export_mode: quit()
    else: quit(ResourceSaver.save(data,"res://assets/astra/life/flowers.res",ResourceSaver.FLAG_COMPRESS))
