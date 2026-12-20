## --headless --path godot --script <absolute path> -- 1 4 21 ...
## Build on the worker, then compare the finished arrays on the main thread.
extends SceneTree

const Quartz := preload("res://scripts/astra/quartz.gd")
var failures := 0

func _init() -> void:
    run.call_deferred()

func verify(ok: bool, message: String) -> void:
    if ok: return
    if failures<12: print("REPLAY FAIL ",message)
    failures += 1

func compare(a: Node3D, b: Node3D, seed_id: int) -> void:
    var key := str(seed_id)+" "
    verify(a.name==b.name and a.name==Quartz.TITLE,key+"title")
    verify(a.get_child_count()==b.get_child_count(),key+"part count")
    for tag in ["rock_share","mass","glow","grown","astra_genes"]:
        verify(a.get_meta(tag)==b.get_meta(tag),key+tag)
    for node in a.get_children():
        var p := node as MeshInstance3D
        var q := b.get_node(NodePath(node.name)) as MeshInstance3D
        var data := p.mesh.surface_get_arrays(0)
        var again := q.mesh.surface_get_arrays(0)
        for i in data.size(): verify(data[i]==again[i],key+str(p.name," attribute ",i))
        var mat := p.mesh.surface_get_material(0) as ShaderMaterial
        var other := q.mesh.surface_get_material(0) as ShaderMaterial
        verify(mat.shader.resource_path==other.shader.resource_path,key+"shader")
        for uniform in mat.shader.get_shader_uniform_list():
            var name: String = uniform.name
            var value: Variant = mat.get_shader_parameter(name)
            var next: Variant = other.get_shader_parameter(name)
            if value is Texture2D:
                # Do not read the texture back. Check its contract only.
                verify(next is Texture2D and value.get_size()==next.get_size()
                    and value.get_width()<=1024 and value.get_height()<=1024,key+name)
            else:
                verify(value==next,key+name)

func run() -> void:
    var seeds := OS.get_cmdline_user_args()
    if seeds.is_empty(): seeds = PackedStringArray(["0","2","4","5","15","21","34","49","-8","2147483648"])
    for value in seeds:
        var sd := int(value)
        var worker := Thread.new()
        var err := worker.start(Quartz.build.bind(sd))
        if err!=OK:
            verify(false,"worker start "+error_string(err))
            continue
        var a := Quartz.build(sd)
        while worker.is_alive(): await process_frame
        var b := worker.wait_to_finish() as Node3D
        if b:
            compare(a,b,sd)
            b.free()
        else: verify(false,"no worker result "+str(sd))
        a.free()
    print("REPLAY ",seeds.size()," main/worker pairs, failures ",failures)
    quit(1 if failures>0 else 0)
