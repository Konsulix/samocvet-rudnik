## Run headless with --check-only -s <absolute path> -- 2000 [from=1].
## Add sites to test every sprouting stone plus controls on plain rock.
## The static entry point skips game startup. Check every built specimen
## against its fast recipe, including full growth and the result of a break.
extends SceneTree
const G := preload("res://scripts/astra/olivine.gd")
const P := G.Plan
const WONDERS := ["ol_volute","stillfall","ol_bloom","ol_tide","hidden_horizon"]
const GRADES := [100,80,60,30]

static func _static_init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0])
    var first := 1
    for option in args:
        if option.begins_with("from="): first=int(option.trim_prefix("from="))
    var errors := 0
    var times := PackedInt32Array()
    var highest := 0
    var largest := 0
    var slowest := 0
    var worst := 0
    var counts := {}
    var wonders := 0
    var columns := 0
    var start := Time.get_ticks_msec()
    print("RANGE ",first,"-",first+total-1)
    for sd in range(first,first+total):
        var plan := P.new(sd)
        for key in plan.badges:
            counts[key]=counts.get(key,0)+1
            if key in WONDERS: wonders+=1
        if args.has("growth") and not (plan.badges.has("druzy") or plan.badges.has("sprout")): continue
        if args.has("sites") and (not plan.has_bed() or (sd>50 and not plan.badges.has("sprout"))): continue
        var previous := INF
        for grade in (GRADES if args.has("damage") or (sd<=12 and not args.has("sites")) else [100]):
            var t := Time.get_ticks_msec()
            var node := G.build(sd,{integ=grade})
            var ms := Time.get_ticks_msec()-t
            if ms>worst:
                slowest=sd
                worst=ms
            times.append(ms)
            var pins: Dictionary=node.get_meta("grown")
            var mass: Dictionary=node.get_meta("mass")
            var volume: float=mass.min+mass.rock
            var reason := ""
            if args.has("sites"):
                var geometry: Array=node.get_meta("life_geometry")
                var all := PackedVector3Array()
                for i in geometry.size():
                    if i!=1: all.append_array(geometry[i])
                var test := TriangleMesh.new()
                test.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*all)
                for key in ["life_area","life_spots"]:
                    for row: Array in node.get_meta(key):
                        var at: Vector3=row[0]*32.0
                        columns+=1
                        if not test.intersect_segment(at,at+Vector3.UP*256.0).is_empty():
                            reason+=" blocked "+key
                            break
            if node.get_meta("astra_genes")!=G.genes(sd): reason+=" recipe"
            if node.get_meta("rock_share")!=G.rock_share(sd): reason+=" rock"
            if plan.has_bed() and (mass.rock<=0.0 or not node.get_node("Mantle").has_meta("base")): reason+=" bed"
            if pins.size()!=plan.badges.size(): reason+=" count"
            var tris := 0
            var bounds := AABB()
            for item in node.get_children():
                if not item is MeshInstance3D: continue
                var mesh := item.mesh as ArrayMesh
                if mesh==null or mesh.get_surface_count()==0:
                    reason+=" empty mesh"
                    continue
                var box: AABB=item.transform*item.get_aabb()
                bounds=bounds.merge(box) if bounds.has_volume() else box
                tris+=floori(mesh.surface_get_array_len(0)/3.0)
            for key in plan.badges:
                var marks: Array=pins.get(key,[])
                if marks.is_empty() or marks[0].size()!=2: reason+=" missing "+key
                elif not bounds.grow(0.005).has_point(marks[0][0]) or not marks[0][1].is_normalized():
                    reason+=" pin "+key
            if mass.min<=0 or not is_equal_approx(mass.span,bounds.get_longest_axis_size()): reason+=" mass"
            if volume>previous*1.001: reason+=" increased volume"
            if tris>=200000: reason+=" triangles"
            if tris>highest:
                highest=tris
                largest=sd
            if ms>=1000: print("SLOW ",sd," ",grade," ",ms," ms")
            if not reason.is_empty():
                errors+=1
                print("FAIL ",sd," ",grade,reason)
            previous=volume
            node.free()
        if sd%250==0: print("THROUGH ",sd," ",Time.get_ticks_msec()-start," ms")
    if args.has("sites"): print("COLUMNS ",columns)
    if times.is_empty(): return
    times.sort()
    print("GENES ",counts," wonders ",wonders)
    print("TOTAL ",times.size()," builds ",errors," errors, ms ",times[0],"/",times[times.size()>>1],
        "/",times[-1]," #",slowest,", max triangles ",highest," #",largest)
