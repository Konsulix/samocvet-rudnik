## Reconstruct the clipped crystals from the shipped mesh. Check for detached
## clusters, unlabelled growth and misplaced pins. Run headless with -- first last.
extends SceneTree

var failures := 0
var seed_id := 0
var counts := {}
var examined := 0
var connections := 0

class Crystal:
    var center: Vector3
    var points := PackedVector3Array()
    var bounds: AABB
    var mesh := TriangleMesh.new()

    func _init(core: Vector4) -> void:
        center = Vector3(core.x,core.y,core.z)
        bounds = AABB(center, Vector3.ZERO)

    func add(p: Vector3) -> void:
        bounds = bounds.expand(p)
        points.append(p)

    # Work against the actual triangulation. A convex hull would fill in
    # steps and notches and could report contacts that do not exist.
    func crosses(other: TriangleMesh) -> bool:
        for i in range(0,points.size(),3):
            var a := points[i+2]
            for j in 3:
                var b := points[i+j]
                if not other.intersect_segment(a,b).is_empty():
                    return true
                a = b
        return false

    func pinned(p: Vector3, n: Vector3) -> bool:
        # A very short BVH probe may miss a narrow bevel. Intersect the
        # original faces over a longer interval, then check the actual gap.
        for i in range(0,points.size(),3):
            var hit: Variant = Geometry3D.segment_intersects_triangle(
                    p+n*0.25,p-n*0.25,points[i],points[i+1],points[i+2])
            if hit != null and p.distance_to(hit) < 0.0001:
                return true
        return false

func check(ok: bool, message: String) -> void:
    if not ok:
        print("CONTACT FAIL seed ",seed_id," ",message)
        failures += 1

func inspect(root_node: Node3D) -> void:
    var glass := root_node.get_node("Cleavage") as MeshInstance3D
    var druse := root_node.get_node("Druse") as MeshInstance3D
    var lode := root_node.get_node("Lode") as MeshInstance3D
    var shader := glass.mesh.surface_get_material(0) as ShaderMaterial
    var centers: PackedVector4Array = shader.get_shader_parameter("cores")
    var count: int = shader.get_shader_parameter("count")
    var lead: int = shader.get_shader_parameter("lead")
    check(count <= 10 and lead >= 0 and lead < count,"optical bounds")
    var cells: Array[Crystal] = []
    for i in count:
        cells.append(Crystal.new(centers[i]))
    var data := glass.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    for i in vs.size():
        var k := roundi(uv[i].x)
        if k==10:
            check(uv[i].y>0.0 and uv[i].y<0.09, "oversize contact crystal")
            continue
        cells[k].add(vs[i])
    var bed: PackedVector3Array = lode.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var rock := TriangleMesh.new()
    check(rock.create_from_faces(bed), "invalid matrix")
    var attached: Array[Crystal] = []
    var pending: Array[Crystal] = []
    for c in cells:
        check(c.mesh.create_from_faces(c.points), "invalid crystal")
        if c.crosses(rock):
            attached.append(c)
        else:
            pending.append(c)
    var j := 0
    while j < attached.size():
        var other := attached[j]
        for c in pending.duplicate():
            if not other.bounds.intersects(c.bounds):
                continue
            if c.crosses(other.mesh) or other.crosses(c.mesh):
                pending.erase(c)
                attached.append(c)
                connections += 1
        j += 1
    for c in pending:
        check(false, "detached cell %s at %s" % [cells.find(c),c.center])
    examined += count
    var genes: Dictionary = root_node.get_meta("astra_genes")
    var grown: Dictionary = root_node.get_meta("grown")
    var shards := druse.mesh.surface_get_arrays(0)
    var pts: PackedVector3Array = shards[Mesh.ARRAY_VERTEX]
    var ids: PackedVector2Array = shards[Mesh.ARRAY_TEX_UV]
    for key in genes:
        counts[key] = counts.get(key,0)+1
        var pin: Vector3 = grown[key][0][0]
        if key=="limonite":
            var joined := false
            for c in cells:
                if c.pinned(pin,grown[key][0][1]):
                    joined = true
                    break
            check(joined,"limonite anchor off host")
        elif key in ["druzy","silver"]:
            var colony := root_node.get_node("Druzy" if genes.has("druzy") else "Silver") as MeshInstance3D
            var coat_data := colony.mesh.surface_get_arrays(0)
            var points: PackedVector3Array = coat_data[Mesh.ARRAY_VERTEX]
            var kinds: PackedVector2Array = coat_data[Mesh.ARRAY_TEX_UV]
            var kind := 6 if key=="druzy" else 7
            var closest := INF
            for i in range(0,points.size(),3):
                if roundi(kinds[i].x)==kind:
                    var mid := (points[i]+points[i+1]+points[i+2])/3.0
                    closest = minf(closest,mid.distance_to(pin))
            check(closest<0.0001,key+" anchor off surface")
        elif key in ["barite","crocoite","gold"]:
            var kind := 4 + ["barite","crocoite","gold"].find(key)
            var d := INF
            for i in pts.size():
                if roundi(ids[i].x)==kind:
                    d = minf(d,pts[i].distance_to(pin))
            check(d < 0.025,"%s pin gap %.4f" % [key,d])
        else:
            var owner := lead
            if key=="gate" or key=="octa": owner = 0
            if key=="twins": owner = 1
            if key=="cascade": owner = 2
            check(cells[owner].pinned(pin,grown[key][0][1]),"%s anchor off surface" % key)

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var generator := load("res://scripts/astra/fluorite.gd") as GDScript
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        var opts := {"integ":int(args[2])} if args.size() > 2 else {}
        var stone: Node3D = generator.call("build",sd,opts)
        inspect(stone)
        stone.free()
    print("CONTACT ",examined," crystals, ",connections," rooted through neighbours, ",failures," failures")
    print("CONTACT genes ",counts)
    quit(1 if failures else 0)
