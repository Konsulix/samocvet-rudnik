## Audit ordinary game rolls separately from the all-kinds flight stress test.
## --headless --path godot -s <absolute path> -- 1 2000 [full]
extends SceneTree

const Stone := preload("res://scripts/astra/emerald.gd")
var counts := {}
var seen := {}
var cost := {}
var errors := 0

func _init() -> void:
    run.call_deferred()

# Includes nested butterfly and wave meshes. Inspect the result only here,
# outside the builder. Do not query dummy renderer instance transforms.
func _triangles(item: Node) -> int:
    var n := 0
    var m: Mesh
    var copies := 1
    if item is MeshInstance3D:
        m=item.mesh
    if item is MultiMeshInstance3D and item.multimesh:
        m=item.multimesh.mesh
        copies=item.multimesh.instance_count
    if m:
        if not cost.has(m.get_instance_id()):
            var total := 0
            for i in m.get_surface_count():
                var a := m.surface_get_arrays(i)
                var indices = a[Mesh.ARRAY_INDEX]
                total+=a[Mesh.ARRAY_VERTEX].size() if indices==null else indices.size()
            cost[m.get_instance_id()]=total/3
        n+=copies*cost[m.get_instance_id()]
    for node in item.get_children(): n+=_triangles(node)
    return n

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var first := int(args[0]) if args.size()>0 else 1
    var last := int(args[1]) if args.size()>1 else 48
    var bridge := load("res://scripts/astra/our_life.gd") as GDScript
    var kinds: Array=bridge.get("ROLL").keys()
    var full := args.has("full")
    if full: bridge.set("kinds",kinds)
    var maximum := Vector2i.ZERO
    for sd in range(first,last+1):
        var start := Time.get_ticks_usec()
        var obj := Stone.build(sd)
        var middle := Time.get_ticks_usec()
        if full: bridge.call("grow",obj,sd)
        else: bridge.call("grow_rolled",obj,sd)
        var end := Time.get_ticks_usec()
        var badges: Dictionary=obj.get_meta("astra_genes")
        var pins: Dictionary=obj.get_meta("grown")
        var extras := PackedStringArray()
        for key: String in badges:
            if not key.begins_with("life_"): continue
            if pins.get(key,[]).is_empty() or not pins[key][0][0].is_finite():
                errors+=1
                print("FAIL ",sd," no life pin ",key)
            extras.append(key)
            counts[key]=counts.get(key,0)+1
            if not seen.has(key): seen[key]=[]
            if seen[key].size()<10: seen[key].append(sd)
        for key in ["life_geometry","life_top","life_field","life_beads"]:
            if obj.has_meta(key):
                errors+=1
                print("FAIL ",sd," retained ",key)
        var total := _triangles(obj)
        if total>maximum.x: maximum=Vector2i(total,sd)
        if total>=200000 or total<=0:
            errors+=1
            print("FAIL ",sd," triangles ",total)
        print("ROLL %d %.3f %.3f %d "%[sd,(middle-start)*0.001,(end-middle)*0.001,total]," ".join(extras))
        obj.free()
        if sd%32==0:
            cost.clear()
            await process_frame
    for key in counts: print("CHIP ",key," ",counts[key]," ",seen[key])
    print("CHECKED ",last-first+1," MAX_TRIANGLES ",maximum," ERRORS ",errors)
    quit(int(errors>0))
