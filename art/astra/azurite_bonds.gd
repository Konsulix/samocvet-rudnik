## Verify the main tablets grow into the matrix, directly or through
## intergrown neighbours. -- first last [all] [seed-list-as-csv]
## Uses only the closed polyhedra that supply the ray table.
extends SceneTree

const SCALE := 32.0
const Az := preload("res://scripts/astra/azurite.gd")
const Blades := Az.Blades
const Clusters := Az.Clusters

class Shell:
    var triangles := TriangleMesh.new()
    var box := AABB()
    var sides := PackedVector3Array()
    var center: Vector3
    var back: Basis
    var item: Blades.Body

    func _init(piece: Blades.Body, vertices: PackedVector3Array) -> void:
        item=piece
        var data := vertices.slice(piece.start,piece.end)
        center=piece.center*SCALE
        back=piece.frame.transposed()
        var tris := Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*data
        triangles.create_from_faces(tris)
        box=AABB(tris[0],Vector3.ZERO)
        for i in range(0,tris.size(),3):
            box=box.expand(tris[i+1])
            sides.append(tris[i+1])
            sides.append(tris[i+2])

    func contains(p: Vector3) -> bool:
        var q := back*(p-center)/(item.facets.radius*SCALE)
        for plane in item.facets.planes:
            if plane.distance_to(q)>0.00001: return false
        return true

    func crosses(mesh: TriangleMesh) -> bool:
        for i in range(0,sides.size(),2):
            if not mesh.intersect_segment(sides[i],sides[i+1]).is_empty(): return true
        return false

    func shares(other: Shell) -> bool:
        if not box.intersects(other.box): return false
        return contains(other.center) or other.contains(center) or crosses(other.triangles) or other.crosses(triangles)

var detached := {}
var checked := 0

func _init() -> void:
    run.call_deferred()

func inspect(sd: int, level: int) -> void:
    var pack := Blades.new(sd,Az.genes(sd),level)
    var group := Clusters.new(sd,Az.HABITS[Az.habit(sd)],Az.rock_share(sd),pack)
    var bed := group.bed
    var growth: Array[Shell]=[]
    var fixed := []
    var loose := {}
    for i in pack.bodies.size():
        var piece := Shell.new(pack.bodies[i],pack.mesh.positions)
        growth.append(piece)
        if piece.crosses(bed.surface): fixed.append(i)
        else: loose[i]=true
        checked+=1
    while not loose.is_empty() and not fixed.is_empty():
        var j: int=fixed.pop_back()
        for i: int in loose.keys():
            if growth[i].shares(growth[j]):
                loose.erase(i)
                fixed.append(i)
    for i: int in loose.keys():
        # A shell can be entirely inside the rock.
        var here := bed.frame.transposed()*growth[i].center/SCALE
        var surface := bed.point(here.x,here.z)
        if surface.is_finite() and here.y<=surface.y: loose.erase(i)
    if not loose.is_empty():
        var key := group.shape
        detached[key]=detached.get(key,0)+loose.size()
        if detached[key]<34: print("LOOSE ",sd," ",level," ",key," ",loose.keys())

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds := range(int(args[0]),int(args[1])+1)
    if args.size()>=4:
        seeds.clear()
        for s in args[3].split(","): seeds.append(int(s))
    for sd in seeds:
        for level: int in ([100,77,57,32] if args.has("all") else [100,32]):
            inspect(sd,level)
        if sd%250==0: print("THROUGH ",sd)
    print("BONDS ",checked," disconnected ",detached)
    quit(int(not detached.is_empty()))
