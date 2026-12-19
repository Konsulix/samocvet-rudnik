## Check the actual unindexed rock mesh and small growths. Use the same
## headless invocation as fluorite_check.gd, with -- first last.
extends SceneTree

var failures := 0
var seed_id := 0
var facets := 0
var grains := 0
var buds := 0
var clusters := 0

# Test the same triangles in smaller units. A power of two preserves the
# exact binary coordinates of narrow facets in Godot's float vectors.
const MAG := 1024.0

func check(ok: bool, message: String) -> void:
    if not ok:
        if failures < 12:
            print("ROCK FAIL ",seed_id," ",message)
        failures += 1

# Every directed edge must have a unique mate facing the opposite way.
func closed(v: PackedVector3Array) -> void:
    var indices := {}
    var edges := {}
    var signed_volume := 0.0
    for i in range(0,v.size(),3):
        signed_volume += v[i].dot(v[i+2].cross(v[i+1]))/6.0
        var prev := v[i+2]
        for j in 3:
            var p := v[i+j]
            if not indices.has(prev):
                indices[prev] = indices.size()
            if not indices.has(p):
                indices[p] = indices.size()
            var key := Vector2i(indices[prev],indices[p])
            if edges.has(key):
                check(false,"duplicate half-edge")
                return
            edges[key] = true
            prev = p
    for edge: Vector2i in edges:
        if not edges.has(Vector2i(edge.y,edge.x)):
            check(false,"open edge")
            return
    var faces := floori(v.size()/3.0)
    check(faces==2*indices.size()-4,"unexpected topology")
    check(signed_volume>0.0,"reversed solid")
    facets += faces

func intersects(v: PackedVector3Array, start: int, end: int, rock: TriangleMesh) -> bool:
    for i in range(start,end,3):
        var a := v[i+2]
        for j in 3:
            var b := v[i+j]
            if not rock.intersect_segment(a*MAG,b*MAG).is_empty():
                return true
            a = b
    return false

func inspect(specimen: Node3D) -> void:
    var lode := specimen.get_node("Lode") as MeshInstance3D
    var faces: PackedVector3Array = lode.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    closed(faces)
    for k in faces.size():
        faces[k] *= MAG
    var rock := TriangleMesh.new()
    check(rock.create_from_faces(faces),"could not index rock")
    var glass := specimen.get_node("Cleavage") as MeshInstance3D
    var data := glass.mesh.surface_get_arrays(0)
    var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var i := 0
    while i < uv.size():
        var start := i
        while i < uv.size() and uv[i]==uv[start]:
            i += 3
        if roundi(uv[start].x)==10:
            check(intersects(v,start,i,rock),"bud off substrate")
            buds += 1
    var druse := specimen.get_node("Druse") as MeshInstance3D
    data = druse.mesh.surface_get_arrays(0)
    v = data[Mesh.ARRAY_VERTEX]
    uv = data[Mesh.ARRAY_TEX_UV]
    i = 0
    while i < uv.size() and uv[i].x<4.0:
        var start := i
        while i < uv.size() and uv[i]==uv[start]:
            i += 3
        check(intersects(v,start,i,rock),"grain off substrate at "+str(v[start]))
        grains += 1
    if i < uv.size():
        check(intersects(v,i,uv.size(),rock),"companion off substrate")
        clusters += 1

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var script := load("res://scripts/astra/fluorite.gd") as GDScript
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        var specimen: Node3D = script.call("build",sd)
        inspect(specimen)
        specimen.free()
    print("ROCK ",facets," triangles, ",grains," grains, ",buds," buds, ",clusters,
            " companions, ",failures," failures")
    quit(1 if failures else 0)
