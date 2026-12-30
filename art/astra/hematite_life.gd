## --headless --path godot -s <absolute>/hematite_life.gd -- 1 96 [grow]
## Use the same roll and game bridge after autoloads have finished.
extends SceneTree

const Generator := preload("res://scripts/astra/hematite.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

var failures := 0
var count := 0
var areas := {}
var widths := {}

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var bridge := load("res://scripts/astra/our_life.gd") as GDScript
    var first := int(args[0]) if args.size()>0 else 1
    var end := int(args[1]) if args.size()>1 else 96
    var flies := []
    for sd in range(first,end+1):
        var plan := Roll.new(sd)
        if plan.host<0: continue
        var pack: Array = bridge.call("roll",sd)
        if args.has("flies") and not pack.has("flies"): continue
        var root_n := Generator.build(sd)
        var spots: Array = root_n.get_meta("life_spots")
        var dense: Array = root_n.get_meta("life_area")
        var width := 0.0
        var test := TriangleMesh.new()
        var parts: Array = root_n.get_meta("life_geometry")
        var faces := PackedVector3Array()
        for i in parts.size():
            if i!=1: faces.append_array(parts[i])
        test.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
        for row: Array in spots+dense:
            var p: Vector3 = row[0]*32.0
            if row[2]<=0.0 or not test.intersect_segment(p-Vector3.UP*0.06,p+Vector3.UP*130.0).is_empty():
                failures+=1
                print("BAD GROUND ",sd," ",row)
            width=maxf(width,row[2])
            count+=1
        var kind: String = plan.rock.kind
        areas.get_or_add(kind,[]).append(root_n.get_meta("exposed_rock"))
        widths.get_or_add(kind,[]).append(width)
        print("GROUND ",sd," ",kind," ",spots.size()," ",dense.size()," ",snappedf(width,0.001)," ",pack)
        if args.has("grow"):
            bridge.call("grow_rolled",root_n,sd)
            var found: Dictionary = root_n.get_meta("astra_genes")
            if pack.has("flies"):
                flies.append(sd)
                print("FLIGHT ",sd," ",found.keys())
        root_n.free()
    for k: String in areas:
        var sum := 0.0
        var mean := 0.0
        for v: float in areas[k]: sum+=v
        for v: float in widths[k]: mean+=v
        print("ROCK ",k," n=",areas[k].size()," mean open=",sum/areas[k].size()," radius=",mean/areas[k].size())
    print("GARDEN tested=",count," failures=",failures," butterflies=",flies)
    quit(1 if failures>0 else 0)
