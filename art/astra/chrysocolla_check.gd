## --headless --path godot -s <absolute path> -- 1-48 [all] [rays] [stability] [topology] [repeat] [guest]
## Render arrays are read by this diagnostic after build, never by the builder.
extends SceneTree

var species: GDScript
var errors := 0
var min_spots := 999
var min_area := 9999
var max_tris := 0
var slow := 0.0
var count := 0
var args := OS.get_cmdline_user_args()
var current := 0
var grade := 100
const K := 64.0
const VIEW := Vector3(0,0.20791,0.97815)
var hidden := 0
var pins := 0
var previous_targets := {}
var last_mass: float
var last_span: float
var exposure := {}

func check(ok: bool, message: String) -> void:
    if ok: return
    print("FAILED ",current,"/",grade," ",message)
    errors+=1

func volume(verts: PackedVector3Array, label := "Crust") -> float:
    var six := 0.0
    var edges := {}
    var unique := {}
    var topology := args.has("topology")
    for i in range(0,verts.size(),3):
        var a := verts[i]
        var b := verts[i+1]
        var c := verts[i+2]
        six += a.dot(b.cross(c))
        if not topology: continue
        for p in [a,b,c]:
            if not unique.has(p): unique[p]=unique.size()
        for j in 3:
            var x: int = unique[verts[i+j]]
            var y: int = unique[verts[i+(j+1)%3]]
            if not edges.erase((x<<32)|y):
                edges[(y<<32)|x] = true
    if topology: check(edges.is_empty(),"%s open edges %d"%[label,edges.size()])
    return absf(six)/6.0

func inspect() -> float:
    var t := Time.get_ticks_usec()
    var root := species.call("build",current,{integ=grade}) as Node3D
    var elapsed := (Time.get_ticks_usec()-t)*0.001
    slow = maxf(slow,elapsed)
    var chips: Dictionary = species.call("genes",current)
    var built: Dictionary = root.get_meta("astra_genes")
    check(chips==built and chips.keys()==built.keys(),"catalogue mismatch")
    var grown: Dictionary = root.get_meta("grown")
    if args.has("stability"):
        if grade==100: previous_targets=grown
        else:
            for key in ["quartz","cuprite","malachite","druzy","limonite"]:
                if key in grown and key in previous_targets:
                    var move: float = previous_targets[key][0][0].distance_to(grown[key][0][0])
                    if move>0.38: print("SHIFT %d %d %s %.3f"%[current,grade,key,move])
    check(grown.size()==built.size(),"badge count")
    for id in chips:
        check(grown.has(id) and not grown[id].is_empty(),"missing target "+id)
        for pin: Array in grown.get(id,[]):
            check(pin[0].is_finite() and pin[1].is_normalized(),"invalid target "+id)
    check(root.get_meta("rock_share")==species.call("rock_share",current),"rock share")
    if grade==100:
        var kind: String = root.get_meta("rock_share").kind
        var fraction: float = root.get_meta("rock_exposed")
        check(fraction>0.0 and fraction<1.0,"area")
        var acc: Vector2 = exposure.get(kind,Vector2.ZERO)
        exposure[kind] = acc+Vector2(fraction,1.0)
    var mass: Dictionary = root.get_meta("mass")
    check(mass.units>0.0 and is_finite(mass.units),"mass units")
    if grade<100:
        check(mass.units<=last_mass+0.001,"damage adds mass")
        check(is_equal_approx(mass.span,last_span),"scale changed after damage")
    last_mass = mass.units
    last_span = mass.span
    var tris := 0
    var rock_volume := 0.0
    var ore_volume := 0.0
    var minerals := PackedVector3Array()
    var rock := PackedVector3Array()
    var signature := []
    for mi in root.get_children():
        if not mi is MeshInstance3D: continue
        var arr: Array = mi.mesh.surface_get_arrays(0)
        var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        tris += points.size()/3
        var v := volume(points,mi.name)
        check(is_finite(v) and v>0.0,"nonpositive volume "+mi.name)
        if mi.has_meta("base"):
            rock_volume += v
            rock.append_array(points)
        else:
            ore_volume += v
            minerals.append_array(points)
        if args.has("repeat"):
            signature.append(hash(points))
            for n: Vector3 in arr[Mesh.ARRAY_NORMAL]:
                if not n.is_finite() or absf(n.length_squared()-1)>0.002:
                    check(false,"invalid normals "+mi.name)
                    break
    check(absf(rock_volume-mass.rock)<0.00005 and absf(ore_volume-mass.min)<0.00005,"incorrect volume")
    check(mass.span>0 and tris<200000,"size or triangle budget")
    max_tris = maxi(tris,max_tris)
    var spots: Array = root.get_meta("life_spots")
    var area: Array = root.get_meta("life_area")
    min_spots = mini(min_spots,spots.size())
    min_area = mini(min_area,area.size())
    check(not spots.is_empty() and not area.is_empty(),"no plants")
    var slot: Dictionary = root.get_meta("companion_slot",{})
    check(slot.get("size",0.0)>0.0,"no companion slot")
    if args.has("geometry") or args.has("rays"):
        var stone := TriangleMesh.new()
        var host := TriangleMesh.new()
        stone.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*minerals)
        host.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*rock)
        if args.has("rays"):
            for key in grown:
                for pin in grown[key]:
                    var end: Vector3 = K*pin[0]
                    var from := end+5.0*K*VIEW
                    var hit := false
                    for surface: TriangleMesh in [host,stone]:
                        var ray := surface.intersect_segment(from,end+VIEW*0.003*K)
                        if not ray.is_empty(): hit = true
                    pins+=1
                    if hit:
                        hidden+=1
                        check(false,"occluded callout "+key)
        var sites := spots+area
        if not slot.is_empty(): sites.append([slot.pos,slot.normal,slot.size])
        for item: Array in sites:
            var p: Vector3 = K*item[0]
            var hit := host.intersect_segment(p+Vector3.UP*K*4,p-Vector3.UP*K*4)
            if hit.is_empty() or p.distance_to(hit.position)>0.00012*K:
                check(false,"detached site %s n=%s hit=%s" % [item[0],item[1],hit.get("position",Vector3.ZERO)/K])
                break
            if not stone.intersect_segment(p-Vector3.UP*0.0001*K,p+Vector3.UP*5*K).is_empty():
                check(false,"growth blocked")
                break
    if args.has("repeat"):
        var other := species.call("build",current,{integ=grade}) as Node3D
        check(other.get_meta("grown")==grown and other.get_meta("mass")==mass,"changed replay")
        var j := 0
        for mi in other.get_children():
            if not mi is MeshInstance3D: continue
            check(hash(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])==signature[j],"unstable mesh")
            j+=1
        other.free()
    print("CHECK %d %d %.1f ms %d tris spots=%d area=%d volume=%.6f %.6f" % [
        current,grade,elapsed,tris,spots.size(),area.size(),rock_volume,ore_volume])
    root.free()
    count+=1
    return ore_volume

func inspect_guest() -> void:
    var radius := 0.075+0.013*(current%21)
    var t := Time.get_ticks_usec()
    var piece := species.call("companion_piece",current,radius) as Node3D
    var elapsed := (Time.get_ticks_usec()-t)*0.001
    slow = maxf(slow,elapsed)
    check(piece.transform==Transform3D.IDENTITY and piece.get_child_count()==1,"guest frame")
    var part := piece.get_child(0) as MeshInstance3D
    check(part.has_meta("crystal") and not part.has_meta("base"),"guest tag")
    var vertices: PackedVector3Array = part.transform*part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var radius_sq := 0.0
    for p in vertices:
        radius_sq = maxf(radius_sq,p.x*p.x+p.z*p.z)
    check(is_equal_approx(sqrt(radius_sq),radius),"guest footprint")
    check(volume(vertices)>0.0,"guest shell")
    max_tris = maxi(max_tris,int(vertices.size()/3.0))
    var crust := TriangleMesh.new()
    crust.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*vertices)
    var base := crust.intersect_segment(Vector3.DOWN*K,Vector3.UP*K)
    var cap := crust.intersect_segment(Vector3.UP*K,Vector3.DOWN*K)
    check(not base.is_empty() and not cap.is_empty() and
        base.position.y<0.0 and cap.position.y>0.0,"guest anchor")
    piece.free()
    count+=1

func _init() -> void:
    species = load("res://scripts/astra/chrysocolla.gd")
    var seeds := PackedInt32Array()
    for part in args[0].split(","):
        var pair := part.split("-")
        for sd in range(int(pair[0]),int(pair[-1])+1): seeds.append(sd)
    if args.has("guest"):
        for sd in seeds:
            current=sd
            inspect_guest()
        print("GUEST n=%d errors=%d max=%.1f ms tris=%d" % [count,errors,slow,max_tris])
        quit(int(errors>0))
        return
    for sd in seeds:
        current=sd
        var previous := INF
        for cond: int in ([100,78,58,27] if args.has("all") else [100]):
            grade=cond
            var v := inspect()
            check(v<=previous+0.0005,"damage adds volume")
            previous=v
    print("SUMMARY n=%d errors=%d max=%.1f ms tris=%d min_spots=%d min_area=%d" % [
        count,errors,slow,max_tris,min_spots,min_area])
    if args.has("rays"): print("MARKERS hidden=%d total=%d"%[hidden,pins])
    for kind in exposure:
        print("EXPOSED %s %d %.3f" % [kind,exposure[kind].y,exposure[kind].x/exposure[kind].y])
    quit(int(errors>0))
