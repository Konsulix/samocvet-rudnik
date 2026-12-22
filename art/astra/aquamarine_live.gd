## Measure the normal seed-driven life layer separately from the specimen.
## Run with --path godot --resolution 200x240 -s <absolute path> -- 1 48
## Two passes share a process and the game's own cache of plant scans.
extends SceneTree

var species: GDScript
var bridge: GDScript

func _init() -> void:
    run.call_deferred()

func worker(sd: int) -> Array:
    var start:=Time.get_ticks_usec()
    var specimen: Node3D=species.build(sd)
    var middle:=Time.get_ticks_usec()
    bridge.grow_rolled(specimen,sd)
    var end:=Time.get_ticks_usec()
    return [specimen,0.001*(middle-start),0.001*(end-start),0.001*(end-middle)]

func triangles(node: Node3D) -> int:
    var result:=0
    for part in node.get_children():
        var mesh: Mesh
        var count:=1
        if part is MeshInstance3D: mesh=part.mesh
        elif part is MultiMeshInstance3D and part.multimesh:
            mesh=part.multimesh.mesh
            count=part.multimesh.instance_count
        if not mesh: continue
        for i in mesh.get_surface_count():
            var arrays:=mesh.surface_get_arrays(i)
            var size: int=arrays[Mesh.ARRAY_VERTEX].size()
            if arrays[Mesh.ARRAY_INDEX]!=null: size=arrays[Mesh.ARRAY_INDEX].size()
            result+=count*floori(size/3.0)
    return result

func run() -> void:
    var args:=OS.get_cmdline_user_args()
    species=load("res://scripts/astra/aquamarine.gd")
    bridge=load("res://scripts/astra/our_life.gd")
    var failures:=0
    for cycle in [1,2]:
        print("PASS ",cycle)
        var layers:={}
        for sd in range(int(args[0]),int(args[1])+1):
            var result: Array
            if DisplayServer.get_name()=="headless":
                result=worker(sd)
            else:
                var task:=Thread.new()
                task.start(worker.bind(sd))
                while task.is_alive(): await process_frame
                result=task.wait_to_finish()
            var node: Node3D=result[0]
            var total:=triangles(node)
            print("TIME %d,%.3f,%.3f,%.3f"%[sd,result[1],result[2],result[3]])
            print("TRIANGLES ",sd," ",total)
            if total>=200000 or result[1]>=1000: failures+=1
            var pins: Dictionary=node.get_meta("grown")
            for key: String in node.get_meta("astra_genes"):
                if not pins.has(key): failures+=1
                if key.begins_with("life_"): layers[key]=layers.get(key,0)+1
            node.free()
        print("LAYERS ",layers)
    print("RESULT errors=",failures)
    quit(int(failures!=0))
