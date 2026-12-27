## --headless --path godot -s <absolute path> -- 1,2,3 [more sequential builds]
## All mesh inspection is outside the builder and on the main thread.
extends SceneTree

var generator: GDScript
var errors := 0
var max_faces := 0
var max_sd := 0
var slowest := 0
var slow_sd := 0
var badges := {}
var trials := 0
var total_time := 0
var least := 99999
var least_faces := 999999
var most := 0
var empty_sites := 0

func check(ok: bool, message: String) -> void:
    if ok: return
    if errors<40: print("FAILED ",message)
    errors += 1

func fingerprint(obj: Node3D, sd: int, detailed: bool) -> Array:
    var pins: Dictionary = obj.get_meta("grown")
    var genes: Dictionary = obj.get_meta("astra_genes")
    var mass: Dictionary = obj.get_meta("mass")
    var key := [genes,pins,obj.get_meta("glow"),mass,obj.get_meta("palette"),obj.get_meta("composition")]
    var faces := 0
    var bounds := AABB()
    var rocks := 0
    var actual := Vector2.ZERO
    check(genes==generator.genes(sd),"%d fast genes differ" % sd)
    check(obj.get_meta("rock_share")==generator.rock_share(sd),"%d rock share" % sd)
    check(mass.rock>0 and mass.min>=0 and mass.span>0 and is_finite(mass.units),"%d mass" % sd)
    check(genes.size()==pins.size() and genes.size()<=5,"%d labels" % sd)
    check(obj.has_meta("life_geometry") and obj.has_meta("life_top"),"%d missing survey" % sd)
    if obj.get_meta("life_area",[]).is_empty(): empty_sites += 1
    for part: MeshInstance3D in obj.get_children():
        var mesh: ArrayMesh = part.mesh
        var box := part.transform*mesh.get_aabb()
        check(box.is_finite() and box.has_volume(),"%d bad bounds" % sd)
        bounds = bounds.merge(box) if bounds.has_volume() else box
        if part.has_meta("base"): rocks += 1
        for i in mesh.get_surface_count():
            var count := mesh.surface_get_array_index_len(i)
            if count==0: count = mesh.surface_get_array_len(i)
            faces += count/3
            if not detailed: continue
            var data := mesh.surface_get_arrays(i)
            var points: PackedVector3Array = part.transform*data[Mesh.ARRAY_VERTEX]
            for p in points:
                if not p.is_finite():
                    check(false,"%d non-finite vertex" % sd)
                    break
            var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX] if data[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
            for index in ids:
                if index<0 or index>=points.size():
                    check(false,"%d mesh index" % sd)
                    break
            # Re-measure every transformed mesh independently of the
            # generator's CPU arrays, also checking its oriented boundary.
            var edges := {}
            var six := 0.0
            for j in range(0,count,3):
                var a := j if ids.is_empty() else ids[j]
                var b := j+1 if ids.is_empty() else ids[j+1]
                var c := j+2 if ids.is_empty() else ids[j+2]
                six += points[a].dot(points[b].cross(points[c]))
                if ids.is_empty(): continue
                for edge in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
                    var flip := Vector2i(edge.y,edge.x)
                    if edges.has(flip):
                        edges[flip] -= 1
                        if edges[flip]==0: edges.erase(flip)
                    else: edges[edge] = int(edges.get(edge,0))+1
            check(edges.is_empty(),"%d %s open edges %d" % [sd,part.name,edges.size()])
            actual[0 if part.has_meta("base") else 1] += absf(six)/6.0
            key.append([part.name,points.size(),count,hash(data),part.transform])
    if detailed:
        check(actual.distance_to(Vector2(mass.rock,mass.min))<0.00006,"%d volume mismatch %s %s" % [sd,actual,mass])
    check(is_equal_approx(obj.get_meta("fragment_span"),bounds.get_longest_axis_size()),"%d span" % sd)
    check(rocks==(2 if genes.has("fern_pair") else 1),"%d base" % sd)
    for k in genes:
        badges[k] = badges.get(k,0)+1
        check(pins.has(k) and not pins[k].is_empty(),"%d missing pin %s" % [sd,k])
        if not pins.has(k): continue
        for entry in pins[k]:
            if entry.size()<2:
                check(false,"%d no position for %s" % [sd,k])
                continue
            var n: Vector3 = entry[1]
            check(bounds.grow(0.03).has_point(entry[0]) and n.is_normalized(),"%d bad anchor %s" % [sd,k])
    check(faces>0 and faces<200000,"%d cost %d" % [sd,faces])
    if faces>max_faces:
        max_faces = faces
        max_sd = sd
    least_faces = mini(faces,least_faces)
    most = maxi(most,genes.size())
    key.append(faces)
    obj.free()
    return key

func construct(sd: int) -> Node3D:
    return generator.build(sd)

func _init() -> void:
    _run.call_deferred()

func _run() -> void:
    generator = load("res://scripts/astra/fern.gd") as GDScript
    var args := OS.get_cmdline_user_args()
    var seeds := args[0].split(",",false)
    for code in seeds:
        var sd := int(code)
        var worker := Thread.new()
        check(worker.start(construct.bind(sd))==OK,"Could not start worker")
        while worker.is_alive(): await process_frame
        var stone: Node3D = worker.wait_to_finish()
        var a := fingerprint(stone,sd,true)
        var b := fingerprint(construct(sd),sd,true)
        check(a==b,"%d worker and main differ" % sd)
        print("COMPARE ",sd," ","match" if a==b else "mismatch"," ",a[-1]," ",a[0])
        trials += 2
    if args.size()>2:
        for code in args[2].split(",",false):
            var sd := int(code)
            var last := INF
            var scale_span := 0.0
            var history := []
            for group in [[100,88],[87,70],[69,50],[49,0]]:
                var v: Array = fingerprint(generator.build(sd,{integ=group[0]}),sd,true)
                var end: Array = fingerprint(generator.build(sd,{integ=group[1]}),sd,true)
                check(v==end,"%d boundary %d" % [sd,group[0]])
                if group[0]==100: scale_span = v[3].span
                check(is_equal_approx(scale_span,v[3].span),"%d unstable physical scale %d" % [sd,group[0]])
                check(v[3].rock<last,"%d deterioration %d" % [sd,group[0]])
                last = v[3].rock
                history.append(snappedf(last,0.0001))
                trials += 2
            print("LOSS ",sd," ",history)
    var more := int(args[1]) if args.size()>1 else 0
    badges.clear()
    for sd in range(1,more+1):
        if sd%7==0: await process_frame
        var start := Time.get_ticks_usec()
        var stone := construct(sd)
        var ms := int((Time.get_ticks_usec()-start)*0.001)
        total_time += ms
        least = mini(least,ms)
        if ms>slowest:
            slowest = ms
            slow_sd = sd
        fingerprint(stone,sd,false)
        trials += 1
        if sd%200==0: print("CHECKPOINT ",sd," errors ",errors)
    print("CHECK ",trials," builds, ",errors," failures, ",least_faces,"..",max_faces," faces (",max_sd,") ",
        least,"..",slowest," ms (",slow_sd,") mean ",total_time/float(maxi(1,more))," empty sites ",empty_sites,
        " max badges ",most," genes ",badges)
    quit(1 if errors else 0)
