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
    var radius: float
    var inverse: Basis
    var cut := 0.0
    var bevel := 0.0
    var points := PackedVector3Array()
    var bounds: AABB

    func _init(core: Vector4, spin: Vector4) -> void:
        center = Vector3(core.x,core.y,core.z)
        radius = core.w
        inverse = Basis(Quaternion(spin.x,spin.y,spin.z,spin.w))
        bounds = AABB(center, Vector3.ZERO)

    func add(p: Vector3, limit: float) -> void:
        var q := (inverse*(p-center)).abs()
        cut = limit*radius
        bevel = maxf(bevel,q.x+q.y+q.z-q[q.min_axis_index()])
        bounds = bounds.expand(p)
        points.append(p)

    func margin(p: Vector3) -> float:
        var q := (inverse*(p-center)).abs()
        var t := q.x+q.y+q.z
        return maxf(q[q.max_axis_index()]-radius,
                maxf((t-cut)*0.57735027,(t-q[q.min_axis_index()]-bevel)*0.70710678))

    func contains_one(vertices: PackedVector3Array) -> bool:
        for p in vertices:
            if bounds.has_point(p) and margin(p) < -0.00001:
                return true
        return false

    # A crossing edge need not place either endpoint inside the other body.
    func crossed_by(vertices: PackedVector3Array) -> bool:
        var planes: Array[Plane] = []
        for x in range(-1,2):
            for y in range(-1,2):
                for z in range(-1,2):
                    var n := Vector3(x,y,z)
                    if n == Vector3.ZERO:
                        continue
                    var limit := [0.0,radius,bevel,cut][int(n.length_squared())] as float
                    var axis := inverse.transposed()*n.normalized()
                    planes.append(Plane(axis,axis.dot(center)+limit/n.length()))
        for i in range(0,vertices.size(),3):
            var a := vertices[i+2]
            for j in 3:
                var b := vertices[i+j]
                if bounds.intersects_segment(a,b) != null and Geometry3D.segment_intersects_convex(a,b,planes).size() > 0:
                    return true
                a = b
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
    var spins: PackedVector4Array = shader.get_shader_parameter("spins")
    var count: int = shader.get_shader_parameter("count")
    var lead: int = shader.get_shader_parameter("lead")
    check(count <= 10 and lead >= 0 and lead < count,"optical bounds")
    var cells: Array[Crystal] = []
    for i in count:
        cells.append(Crystal.new(centers[i],spins[i]))
    var data := glass.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var local: PackedFloat32Array = data[Mesh.ARRAY_CUSTOM0]
    for i in vs.size():
        var k := roundi(uv[i].x)
        if k==10:
            check(uv[i].y>0.0 and uv[i].y<0.09, "oversize contact crystal")
            continue
        cells[k].add(vs[i],local[4*i+3])
    var bed: PackedVector3Array = lode.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var attached: Array[Crystal] = []
    var pending: Array[Crystal] = []
    for c in cells:
        if c.contains_one(bed):
            attached.append(c)
        else:
            pending.append(c)
    var j := 0
    while j < attached.size():
        var other := attached[j]
        for c in pending.duplicate():
            if not other.bounds.intersects(c.bounds):
                continue
            if c.contains_one(other.points) or other.contains_one(c.points) or c.crossed_by(other.points):
                pending.erase(c)
                attached.append(c)
                connections += 1
        j += 1
    for c in pending:
        check(c.bounds.intersects(lode.get_aabb()) and c.crossed_by(bed), "detached cell %s at %s" % [cells.find(c),c.center])
    examined += count
    var genes: Dictionary = root_node.get_meta("astra_genes")
    var grown: Dictionary = root_node.get_meta("grown")
    var shards := druse.mesh.surface_get_arrays(0)
    var pts: PackedVector3Array = shards[Mesh.ARRAY_VERTEX]
    var ids: PackedVector2Array = shards[Mesh.ARRAY_TEX_UV]
    for key in genes:
        counts[key] = counts.get(key,0)+1
        var pin: Vector3 = grown[key][0][0]
        if key in ["barite","crocoite","gold"]:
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
            check(absf(cells[owner].margin(pin)) < 0.014,"%s anchor off surface" % key)

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var generator := load("res://scripts/astra/fluorite.gd") as GDScript
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        var stone: Node3D = generator.call("build",sd)
        inspect(stone)
        stone.free()
    print("CONTACT ",examined," crystals, ",connections," rooted through neighbours, ",failures," failures")
    print("CONTACT genes ",counts)
    quit(1 if failures else 0)
