## Measure the real game roll, including the first load of the life packs.
## --path godot -s <absolute script path> -- 1 48 [passes]
extends SceneTree

const Q := preload("res://scripts/astra/cuprite.gd")
var bridge: GDScript
var errors := 0

func _init() -> void:
    run.call_deferred()

func make(sd: int) -> Array:
    var start := Time.get_ticks_usec()
    var obj := Q.build(sd)
    var middle := Time.get_ticks_usec()
    bridge.call("grow_rolled",obj,sd)
    var end := Time.get_ticks_usec()
    return [obj,Vector3(middle-start,end-middle,end-start)*0.001]

func triangles(mesh: Mesh) -> int:
    var count := 0
    for i in mesh.get_surface_count():
        var arr := mesh.surface_get_arrays(i)
        var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
        count += (arr[Mesh.ARRAY_VERTEX].size() if indices.is_empty() else indices.size())/3
    return count

func measure(obj: Node3D, sd: int, elapsed: Vector3) -> int:
    var tris := 0
    var names := PackedStringArray()
    for part in obj.find_children("*","MeshInstance3D",true,false):
        if part.mesh: tris+=triangles(part.mesh)
    for part in obj.find_children("*","MultiMeshInstance3D",true,false):
        var mm: MultiMesh = part.multimesh
        if mm and mm.mesh: tris+=triangles(mm.mesh)*mm.instance_count
    var grown: Dictionary = obj.get_meta("grown")
    for key: String in obj.get_meta("astra_genes"):
        if key.begins_with("life_"): names.append(key.trim_prefix("life_"))
        if not grown.has(key): errors+=1
    if not obj.has_meta("astra_life_applied") or obj.has_meta("life_geometry"): errors+=1
    print("ROLL ",sd,",",",".join(bridge.call("roll",sd))," => ",",".join(names))
    print("TIME %d,%.3f,%.3f,%.3f,%d" % [sd,elapsed.x,elapsed.y,elapsed.z,tris])
    return tris

func run() -> void:
    bridge=load("res://scripts/astra/our_life.gd")
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size()>0 else 1
    var last := int(args[1]) if args.size()>1 else 48
    for pass_id in (int(args[2]) if args.size()>2 else 1):
        print("PASS ",pass_id+1)
        await series(first,last)
    quit(int(errors>0))

func series(first: int, last: int) -> void:
    var total := Vector3.ZERO
    var maximum := Vector3.ZERO
    var biggest := 0
    for sd in range(first,last+1):
        var result: Array
        if DisplayServer.get_name()=="headless":
            result=make(sd)
        else:
            var worker := Thread.new()
            worker.start(make.bind(sd))
            while worker.is_alive(): await process_frame
            result=worker.wait_to_finish()
        var obj: Node3D = result[0]
        var elapsed: Vector3 = result[1]
        total+=elapsed
        maximum=maximum.max(elapsed)
        biggest=maxi(biggest,measure(obj,sd,elapsed))
        obj.free()
    var n := last-first+1
    print("RESULT seeds=",n," errors=",errors," triangles=",biggest," mean_ms=",total/n," worst_ms=",maximum)
