## Write one reference set before work, then compare the old specimens.
## Usage: -- path_to_reference [record]
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")

func describe(item: Node3D) -> Array:
    var values := []
    for key in item.get_meta_list():
        values.append([key,item.get_meta(key)])
    for part: MeshInstance3D in item.get_children():
        values.append([part.name,part.transform,part.get_meta_list()])
        var mat := part.get_active_material(0) as ShaderMaterial
        values.append(mat.shader.resource_path)
        for u in mat.shader.get_shader_uniform_list():
            var a: Variant = mat.get_shader_parameter(u.name)
            if a is Texture2D: a=[a.resource_path,a.get_size()]
            values.append([u.name,a])
        for a in part.mesh.surface_get_arrays(0):
            if a!=null: values.append(var_to_bytes(a).hex_encode().sha256_text())
    return values

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var record := args.has("record")
    var samples := FileAccess.open(args[0],FileAccess.WRITE if record else FileAccess.READ)
    if not samples:
        quit(2)
        return
    var unchanged := 0
    var failed := 0
    for sd in range(1,97):
        var old: Array = [] if record else samples.get_var()
        var draw := Stone.roll(sd)
        if draw.form not in ["star","fan","towers","flower","eclipse","crest"]:
            if record: samples.store_var([])
            print("NEW ",sd," ",draw.form)
            continue
        var item := Stone.build(sd)
        var data := describe(item)
        item.free()
        if record:
            samples.store_var(data)
        elif old!=data:
            print("MISMATCH ",sd)
            failed+=1
            continue
        unchanged+=1
    samples.close()
    print("BASELINE ",unchanged," specimens ",("recorded" if record else "equal"),", failures ",failed)
    quit(1 if failed>0 else 0)
