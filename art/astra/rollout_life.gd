## Use Vulkan for flight (the dummy renderer omits instance transforms).
## --path godot -s <absolute path> -- time|bare|flight [first] [last]
## Each timed build is one worker job, split at the bridge boundary.
extends SceneTree

const Q := preload("res://scripts/astra/amethyst2.gd")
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
    if bridge: print("SITES ",sd," ",obj.get_child(-1).sites.map(func(s):return s[2]))
    return [obj,(middle-start)*0.001,(end-start)*0.001,(end-middle)*0.001]

var totals := {"crystal":0,"rock":0,"mushrooms":0,"flowers":0,"moss":0}
var collisions := 0
var contacts := 0
var crossings := 0
var plant_hits := 0
var plant_tris := 0

# Expand indexed surfaces without welding vertices. Read MultiMeshes from
# the live renderer here, never in the worker that builds the stone.
func triangles(mesh: Mesh) -> PackedVector3Array:
    var faces := PackedVector3Array()
    for i in mesh.get_surface_count():
        var arr := mesh.surface_get_arrays(i)
        var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        if arr[Mesh.ARRAY_INDEX]==null:
            faces.append_array(points)
        else:
            for j in arr[Mesh.ARRAY_INDEX]: faces.append(points[j])
    return faces

func category(kind: String) -> int:
    if kind=="crystal": return 0
    if kind=="rock": return 1
    return 2

func check_flight(obj: Node3D, sd: int) -> void:
    var soups := [PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
    var growth := PackedVector3Array()
    for part in obj.get_children():
        if part is MeshInstance3D:
            var j := 2 if part.has_meta("our_life") else (1 if part.has_meta("base") else 0)
            var faces: PackedVector3Array = part.transform*triangles(part.mesh)
            soups[j].append_array(faces)
            if j==2: growth.append_array(faces)
        elif part is MultiMeshInstance3D:
            var mm: MultiMesh = part.multimesh
            var faces := triangles(mm.mesh)
            for i in mm.instance_count:
                var placed: PackedVector3Array = (part.transform*mm.get_instance_transform(i))*faces
                soups[2].append_array(placed)
                if part.get_meta("gene","") in ["fronds","flowers","mushrooms","moss","lichen"]:
                    growth.append_array(placed)
    var indices: Array[TriangleMesh] = []
    for faces: PackedVector3Array in soups:
        if faces.is_empty():
            indices.append(null)
            continue
        var tm := TriangleMesh.new()
        if not tm.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces):
            errors+=1
            return
        indices.append(tm)
    if OS.get_cmdline_user_args().has("plants"):
        # Against actual crystal faces, outside of the timed worker.
        # A sky ray also catches a triangle completely inside a solid.
        var stones := indices[0]
        var hits := 0
        for i in range(0,growth.size(),3):
            var a := growth[i]*SCALE
            var b := growth[i+1]*SCALE
            var c := growth[i+2]*SCALE
            if not stones.intersect_segment(a,a+Vector3.UP*10*SCALE).is_empty() or not stones.intersect_segment(a,b).is_empty() or not stones.intersect_segment(b,c).is_empty() or not stones.intersect_segment(c,a).is_empty():
                hits+=1
        print("PLANTS ",sd," hits=",hits,"/",growth.size()/3)
        plant_hits+=hits
        plant_tris+=growth.size()/3
        errors+=hits
    root.add_child(obj)
    var pilot = obj.get_child(-1)
    pilot.set_process(false)
    var fly = pilot.fly
    var prev: Vector3 = fly.position*SCALE
    # A ray exactly through a ridge vertex may miss both adjacent faces.
    # Check those supports independently against actual mesh vertices.
    var verified := {}
    for site: Array in pilot.sites:
        if site[2]=="crystal": continue
        for vertex: Vector3 in soups[category(site[2])]:
            if vertex.distance_squared_to(site[0])<0.00004*0.00004:
                verified[site[0]]=true
                break
    var inside := [0,0,0]
    var by_kind := totals.duplicate()
    for k in by_kind: by_kind[k]=0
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
            if tm==null: continue
            if not tm.intersect_segment(p,p+Vector3.UP*10*SCALE).is_empty(): inside[j]+=1
            if prev!=p and not tm.intersect_segment(prev,p).is_empty(): cuts+=1
        prev=p
        var down: bool = fly.state==fly.SIT
        if down:
            sits+=1
            var kind: String = fly.spot[2]
            if not was_down:
                landings+=1
                totals[kind]+=1
                by_kind[kind]+=1
            var n: Vector3 = fly.basis.y
            var foot: Vector3 = p-n*pilot.FEET[fly.kind]*pilot.wings*SCALE
            if kind=="crystal":
                var hit := indices[0].intersect_segment(foot+n*SCALE*0.003,foot-n*SCALE*0.003)
                if hit.is_empty() or foot.distance_to(hit.position)>0.00004*SCALE: bad_feet+=1
            elif not verified.has(fly.spot[0]) or foot.distance_to(fly.spot[0]*SCALE)>0.00004*SCALE:
                bad_feet+=1
        was_down=down
    collisions+=inside[0]+inside[1]+inside[2]
    contacts+=bad_feet
    crossings+=cuts
    errors+=inside[0]+inside[1]+inside[2]+cuts+bad_feet+int(landings==0)
    print("FLIGHT seed=%d kind=%s seconds=60 samples=%d crystal=%d rock=%d plants=%d crossings=%d landings=%d seated=%d missed_contact=%d %s" % [sd,fly.kind,60*HZ,inside[0],inside[1],inside[2],cuts,landings,sits,bad_feet,by_kind])

# As in the quartz measurement, include all plant and bead instances.
# The separate skinned butterfly is outside this count.
func triangle_count(obj: Node3D) -> int:
    var count := 0
    for part in obj.get_children():
        var mesh: Mesh
        var copies := 1
        if part is MeshInstance3D:
            mesh=part.mesh
        elif part is MultiMeshInstance3D:
            mesh=part.multimesh.mesh
            copies=part.multimesh.instance_count
        else: continue
        if not mesh: continue
        for i in mesh.get_surface_count():
            var data := mesh.surface_get_arrays(i)
            var indexes = data[Mesh.ARRAY_INDEX]
            var size: int = data[Mesh.ARRAY_VERTEX].size() if indexes==null else indexes.size()
            count+=copies*size/3
    return count

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var validate := args.has("flight")
    var first := int(args[1]) if args.size()>1 else 1
    var last := int(args[2]) if args.size()>2 else 48
    if not args.has("bare"):
        bridge=load("res://scripts/astra/our_life.gd")
        bridge.set("kinds",["moss","fern","flowers","fungi","lichen","flies"])
    for sd in range(first,last+1):
        var result: Array
        # The dummy renderer does not support concurrent uploads. Use
        # Vulkan for worker timings and for reading back instance transforms.
        if DisplayServer.get_name()=="headless":
            result=make(sd)
        else:
            var worker := Thread.new()
            worker.start(make.bind(sd))
            while worker.is_alive(): await process_frame
            result=worker.wait_to_finish()
        var obj: Node3D = result[0]
        print("TIME %d,%.3f,%.3f,%.3f" % [sd,result[1],result[2],result[3]])
        if args.has("tris"): print("TRIS ",sd,",",triangle_count(obj))
        if validate: check_flight(obj,sd)
        obj.free()
    if validate:
        print("TOTAL samples=",60*HZ*(last-first+1)," inside=",collisions," crossings=",crossings," missed_contact=",contacts," landings=",totals)
        if args.has("plants"): print("PLANT_HITS ",plant_hits,"/",plant_tris)
    print("RESULT seeds=%d errors=%d" % [last-first+1,errors])
    quit(int(errors>0))
