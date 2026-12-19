## Validate exported coordinates against the final triangles, including
## overhangs, buds and the coat of druzy. Run headless with -- first last [integ].
extends SceneTree

const Fluorite := preload("res://scripts/astra/fluorite.gd")
const MAG := 64.0
const UP := Vector3.UP*MAG
var seed_id := 0
var failures := 0
var total := 0
var smallest := INF
var largest := 0.0
var fewest := 60
var most := 0
var tilt := 1.0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, msg: String) -> void:
    if not ok:
        print("SITES FAIL ",seed_id," ",msg)
        failures += 1

func geometry(specimen: Node3D, names: Array) -> TriangleMesh:
    var positions := PackedVector3Array()
    for part: String in names:
        var mesh := specimen.get_node_or_null(part) as MeshInstance3D
        if not mesh: continue
        var arr: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        positions.append_array(arr)
    for i in positions.size():
        positions[i] *= MAG
    var mesh := TriangleMesh.new()
    check(mesh.create_from_faces(positions),"invalid triangles")
    return mesh

func probe(rock: TriangleMesh, growth: TriangleMesh, pos: Vector3, n: Vector3, r: float) -> void:
    var p := pos*MAG
    check(n.y>=0.60 and n.is_normalized() and pos.is_finite(),"malformed anchor")
    tilt = minf(tilt,n.y)
    var hit := rock.intersect_segment(p+UP*4,p-UP)
    check(not hit.is_empty(),"no rock below anchor")
    if not hit.is_empty():
        check(p.distance_to(hit.position)<0.0002*MAG,"anchor not on exposed top")
        check(n.dot(hit.normal)>0.999,"normal mismatch")
    check(growth.intersect_segment(p+UP*4,p-UP).is_empty(),"crystal above anchor")
    var points := 24 if r>0.02 else 6
    for i in points:
        var u := Vector2.from_angle(i*TAU/points)*MAG*r
        var sample := p+Vector3(u.x,0,u.y)
        check(growth.intersect_segment(sample+UP*4,sample-UP).is_empty(),"intrusion in reserved radius")
        if r>0.02 and i%3==0:
            check(not rock.intersect_segment(sample+0.16*UP,sample-0.16*UP).is_empty(),"unsupported slot")

func inspect(specimen: Node3D) -> void:
    var rock := geometry(specimen,["Lode"])
    var growth := geometry(specimen,["Druse","Cleavage","Druzy","Silver"])
    var sites: Array = specimen.get_meta("life_spots")
    var slot: Dictionary = specimen.get_meta("companion_slot")
    check(sites.size()>=20 and sites.size()<=60,"bad count")
    check(slot.size is float and slot.size>=0.075,"small slot")
    probe(rock,growth,slot.pos,slot.normal,slot.size)
    smallest = minf(smallest,slot.size)
    largest = maxf(largest,slot.size)
    fewest = mini(fewest,sites.size())
    most = maxi(most,sites.size())
    total += sites.size()
    for i in sites.size():
        var pair: Array = sites[i]
        check(pair.size()==2,"malformed pair")
        var p: Vector3 = pair[0]
        probe(rock,growth,p,pair[1],0.017)
        var xz := Vector2(p.x,p.z)
        var center: Vector3 = slot.pos
        check(xz.distance_to(Vector2(center.x,center.z))>slot.size+0.036,"life overlaps slot")
        for j in i:
            var other: Vector3 = sites[j][0]
            check(xz.distance_to(Vector2(other.x,other.z))>0.031,"duplicate sites")

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var opts := {"integ":int(args[2])} if args.size() > 2 else {}
    for i in range(int(args[0]),int(args[1])+1):
        seed_id = i
        var specimen := Fluorite.build(i,opts)
        inspect(specimen)
        specimen.free()
    print("SITES ",total," anchors, per seed ",fewest," to ",most,", lowest normal Y ",tilt,
            ", radii ",smallest," to ",largest,", failures ",failures)
    quit(1 if failures else 0)
