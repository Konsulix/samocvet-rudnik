## --headless --path godot -s <absolute path> -- time|bare|flight [first] [last]
## Each timed build is one worker job, split at the bridge boundary.
extends SceneTree

const Q := preload("res://scripts/astra/quartz.gd")
const SCALE := 256.0
const HZ := 60
var bridge: GDScript
var errors := 0

func _init() -> void:
    run.call_deferred()

func make(sd: int) -> Array:
    var start := Time.get_ticks_usec()
    var obj := Q.build(sd)
    var middle := Time.get_ticks_usec()
    if bridge: bridge.call("grow",obj,sd)
    var end := Time.get_ticks_usec()
    return [obj,(middle-start)*0.001,(end-start)*0.001,(end-middle)*0.001]

func check_flight(obj: Node3D, sd: int) -> void:
    # Construct two independent indices from the actual output meshes.
    var glass := PackedVector3Array()
    var rock := PackedVector3Array()
    for part in obj.get_children():
        if not part is MeshInstance3D or part.has_meta("our_life"): continue
        # Quartz uses non-indexed triangles. Read the uploaded vertices
        # before scaling: get_faces() welds near vertices at unit scale.
        var faces: PackedVector3Array = part.transform*part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        if part.has_meta("base"): rock.append_array(faces)
        else: glass.append_array(faces)
    var indices: Array[TriangleMesh] = []
    for faces: PackedVector3Array in [glass,rock]:
        var tm := TriangleMesh.new()
        if not tm.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces):
            errors+=1
            return
        indices.append(tm)
    root.add_child(obj)
    var pilot = obj.get_child(-1)
    pilot.set_process(false)
    var fly = pilot.fly
    var prev: Vector3 = fly.position*SCALE
    var inside := [0,0]
    var cuts := 0
    var sits := 0
    var landings := 0
    var bad_feet := 0
    var was_down := false
    for frame in 60*HZ:
        pilot.update_pose(1.0/HZ)
        var p: Vector3 = fly.position*SCALE
        if not p.is_finite() or not p.is_equal_approx(fly.pos*SCALE): errors+=1
        # A completely clear ray to sky proves exterior even for overlapping
        # convex bodies. Also check the entire chord since the preceding tick.
        for j in indices.size():
            var tm := indices[j]
            if not tm.intersect_segment(p,p+Vector3.UP*10*SCALE).is_empty(): inside[j]+=1
            if prev!=p and not tm.intersect_segment(prev,p).is_empty(): cuts+=1
        prev=p
        var down: bool = fly.state==fly.SIT
        if down:
            sits+=1
            if not was_down: landings+=1
            var n: Vector3 = fly.basis.y
            var foot: Vector3 = p-n*pilot.FEET[fly.kind]*pilot.wings*SCALE
            var hit := indices[0].intersect_segment(foot+n*SCALE*0.003,foot-n*SCALE*0.003)
            if hit.is_empty() or foot.distance_to(hit.position)>0.00004*SCALE: bad_feet+=1
        was_down=down
    errors+=inside[0]+inside[1]+cuts+bad_feet+int(landings==0)
    print("FLIGHT seed=%d kind=%s seconds=60 samples=%d crystal=%d rock=%d crossings=%d landings=%d seated=%d missed_contact=%d" % [sd,fly.kind,60*HZ,inside[0],inside[1],cuts,landings,sits,bad_feet])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var validate := args.has("flight")
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 48
    if not args.has("bare"):
        bridge=load("res://scripts/astra/our_life.gd")
        bridge.set("kinds",["moss","fern","flowers","fungi","lichen","flies"])
    for sd in range(first,last+1):
        var worker := Thread.new()
        worker.start(make.bind(sd))
        while worker.is_alive(): await process_frame
        var result: Array = worker.wait_to_finish()
        var obj: Node3D = result[0]
        print("TIME %d,%.3f,%.3f,%.3f" % [sd,result[1],result[2],result[3]])
        if validate: check_flight(obj,sd)
        obj.free()
    print("RESULT seeds=%d errors=%d" % [last-first+1,errors])
    quit(int(errors>0))
