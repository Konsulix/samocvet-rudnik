## Inspect the final triangles for detached growths, independently of
## generator bookkeeping. Group welded faces, then test each shell against
## the rock and its neighbours by segment intersections and containment.
## Run --headless --path godot --script <absolute path> -- 1 48
extends SceneTree

const Generator := preload("res://scripts/astra/gold.gd")
const SCALE := 25.0
const SHIFT := Vector3(1.0,0.3881,0.1979)
var parent := PackedInt32Array()
var islands := 0
var specimens := 0
var parts := 0

class Shell:
    var points := PackedVector3Array()
    var box: AABB
    var surface := TriangleMesh.new()
    var id := ""
    var first := 0

    func bind() -> void:
        surface.create_from_faces(points)
        box = AABB(points[0],Vector3.ZERO)
        for q in points: box = box.expand(q)
        box = box.grow(0.00012)

    func contains(p: Vector3) -> bool:
        if not box.has_point(p): return false
        var q := p+SHIFT*130
        var hits := 0
        for i in 32:
            var test := surface.intersect_segment(p,q)
            if test.is_empty(): break
            hits += 1
            p = test.position+SHIFT*0.00018
        return hits%2!=0

    func strikes(other: Shell) -> bool:
        if other.contains(points[0]): return true
        var lo := other.box.position
        var hi := other.box.end
        for i in range(0,points.size(),3):
            var a := points[i]
            var b := points[i+1]
            var c := points[i+2]
            var low := a.min(b).min(c)
            var high := a.max(b).max(c)
            if low.x>hi.x or low.y>hi.y or low.z>hi.z or high.x<lo.x or high.y<lo.y or high.z<lo.z:
                continue
            if not other.surface.intersect_segment(a,b).is_empty(): return true
            if not other.surface.intersect_segment(b,c).is_empty(): return true
            if not other.surface.intersect_segment(c,a).is_empty(): return true
        return false

    func connected(other: Shell) -> bool:
        if not box.intersects(other.box): return false
        if points.size()>other.points.size():
            return other.strikes(self) or strikes(other)
        return strikes(other) or other.strikes(self)

func leader(i: int) -> int:
    while parent[i]!=i:
        parent[i] = parent[parent[i]]
        i = parent[i]
    return i

func weld(mesh: MeshInstance3D,shells: Array[Shell]) -> void:
    var data := mesh.mesh.surface_get_arrays(0)
    var vertices := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*(data[Mesh.ARRAY_VERTEX] as PackedVector3Array)
    var hash_table := {}
    parent.resize(vertices.size())
    for i in range(0,vertices.size(),3):
        parent[i] = i
        for j in 3:
            var key := Vector3i((vertices[i+j]*4096).round())
            if hash_table.has(key):
                var a := leader(i)
                var b := leader(hash_table[key])
                if a!=b: parent[a] = b
            else:
                hash_table[key] = i
    var groups := {}
    for i in range(0,vertices.size(),3):
        var index := leader(i)
        if not groups.has(index):
            var s := Shell.new()
            s.id = mesh.name
            s.first = i
            groups[index] = s
            shells.append(s)
        var s: Shell = groups[index]
        s.points.append(vertices[i])
        s.points.append(vertices[i+1])
        s.points.append(vertices[i+2])

func inspect(i: int) -> void:
    var node := Generator.build(i)
    var shells: Array[Shell] = []
    weld(node.get_node("Lode"),shells)
    for mesh in node.get_children():
        if mesh.has_meta("base"): continue
        weld(mesh,shells)
    for shell in shells:
        shell.bind()
    parts += shells.size()
    parent.resize(shells.size())
    for j in shells.size():
        parent[j] = j
    for j in range(1,shells.size()):
        var s := shells[j]
        for k in j:
            var a := leader(j)
            var b := leader(k)
            if a!=b and s.connected(shells[k]):
                parent[maxi(a,b)] = mini(a,b)
    var lost := 0
    for j in range(1,shells.size()):
        if leader(j)!=0:
            lost += 1
            var s := shells[j]
            if lost<=6:
                print("DETACHED ",i," ",s.id," first=",s.first," verts=",s.points.size(),
                        " pos=",s.box.get_center()/SCALE," size=%.5f"%(s.box.get_longest_axis_size()/SCALE))
    islands += lost
    specimens += 1
    print("SUPPORT ",i," ",node.get_meta("astra_genes").keys()," parts=",shells.size()," detached=",lost)
    node.free()

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var start := int(args[0])
    var end := int(args[1])
    for i in range(start,end+1):
        inspect(i)
    print("SUPPORT total=",specimens," parts=",parts," detached=",islands)
    quit(1 if islands else 0)
