## Normal bridge roll and forced full growth. Count every submitted
## triangle, including repeated MultiMesh instances and butterfly skins.
## --path godot -s <path>/azurite_life.gd -- first last [full] [repeat]
extends SceneTree

var az: GDScript
var bridge: GDScript
var full := false
var errors := 0

func _init() -> void:
    run.call_deferred()

func make(sd: int) -> Array:
    var start := Time.get_ticks_usec()
    var obj: Node3D = az.build(sd)
    var middle := Time.get_ticks_usec()
    if full: bridge.grow(obj,sd)
    else: bridge.grow_rolled(obj,sd)
    var end := Time.get_ticks_usec()
    return [obj,0.001*(middle-start),0.001*(end-start),0.001*(end-middle)]

func triangles(mesh: Mesh) -> int:
    var count := 0
    for i in mesh.get_surface_count():
        if mesh is ArrayMesh:
            var indices: int = mesh.surface_get_array_index_len(i)
            count+=(indices if indices>0 else mesh.surface_get_array_len(i))/3
        else:
            var arrays := mesh.surface_get_arrays(i)
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
            count+=(indices.size() if not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size())/3
    return count

func count_triangles(node: Node) -> int:
    var count := 0
    if node is MeshInstance3D and node.mesh and node.visible: count+=triangles(node.mesh)
    if node is MultiMeshInstance3D and node.multimesh and node.visible:
        var mm: MultiMesh=node.multimesh
        var n := mm.visible_instance_count if mm.visible_instance_count>=0 else mm.instance_count
        count+=triangles(mm.mesh)*n
    for child in node.get_children(): count+=count_triangles(child)
    return count

func run() -> void:
    # The game's model materials require the autoloads.
    az=load("res://scripts/astra/azurite.gd")
    bridge=load("res://scripts/astra/our_life.gd")
    if not az.can_instantiate() or not bridge.can_instantiate():
        quit(2)
        return
    var args := OS.get_cmdline_user_args()
    full=args.has("full")
    if full:
        bridge.forced=true
        bridge.kinds=["moss","lichen","fern","flowers","fungi","flies"]
    var first := int(args[0])
    var stop := int(args[1])+1
    for run_id in (2 if args.has("repeat") else 1):
        var peak := 0
        var live := {}
        var duration := Vector3.ZERO
        var worst := Vector3.ZERO
        for sd in range(first,stop):
            var worker := Thread.new()
            worker.start(make.bind(sd))
            while worker.is_alive(): await process_frame
            var result: Array=worker.wait_to_finish()
            var obj: Node3D=result[0]
            var n := count_triangles(obj)
            var genes: Dictionary=obj.get_meta("astra_genes")
            var pins: Dictionary=obj.get_meta("grown")
            var keys: Dictionary=az.genes(sd)
            var kinds := []
            for key: String in genes:
                if key.begins_with("life_"):
                    kinds.append(key)
                    live[key]=live.get(key,0)+1
                elif not keys.has(key) or not pins.has(key):
                    errors+=1
                    print("FAIL ",sd," unexpected gene ",key)
            for key in keys:
                if not genes.has(key):
                    errors+=1
                    print("FAIL ",sd," gene loss ",key)
            if n>199999:
                errors+=1
                print("FAIL ",sd," triangle budget ",n)
            var times := Vector3(result[1],result[2],result[3])
            duration+=times
            worst=worst.max(times)
            peak=maxi(peak,n)
            print("TIME %d,%.3f,%.3f,%.3f" % [sd,result[1],result[2],result[3]])
            print("TRIANGLES ",sd," ",n," ",kinds)
            obj.free()
        print("PASS ",run_id," forced ",full," genes ",live," peak ",peak,
            " avg(base,total,life) ",duration/(stop-first)," max(base,total,life) ",worst)
    print("RESULT seeds=",stop-first," errors=",errors)
    quit(int(errors>0))
