## Check the actual unindexed rock mesh and small growths. Use the same
## headless invocation as fluorite_check.gd, with -- first last.
extends SceneTree

var failures := 0
var seed_id := 0
var facets := 0
var grains := 0
var buds := 0
var clusters := 0
var light_slabs := 0
var blue_on_white := 0

# Test the same triangles in smaller units. A power of two preserves the
# exact binary coordinates of narrow facets in Godot's float vectors.
const MAG := 1024.0
const Fluorite := preload("res://scripts/astra/fluorite.gd")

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

# The top seen through the crystal and the exposed wall must describe
# the same stone. Inspect the built materials, including their textures.
func contrast(lode: MeshInstance3D, glass: MeshInstance3D) -> void:
    var rock := lode.mesh.surface_get_material(0) as ShaderMaterial
    var fluorite := glass.mesh.surface_get_material(0) as ShaderMaterial
    for key in ["pale","carbonate","phase","shelf","bed_profile"]:
        var value: Variant = rock.get_shader_parameter(key)
        check(value != null and value == fluorite.get_shader_parameter(key),"substrate mismatch "+key)
    if not rock.get_shader_parameter("pale"):
        return
    light_slabs += 1
    var core: Vector3 = fluorite.get_shader_parameter("water")
    var rim: Vector3 = fluorite.get_shader_parameter("rim")
    var zone: int = fluorite.get_shader_parameter("zone")
    check(zone == Fluorite.Zone.CLEAR or zone == Fluorite.Zone.DUSK,"light or banded crystal on white")
    check(core.lerp(rim,0.38).dot(Vector3(0.23,0.62,0.15)) < 0.30,"pale crystal on white")
    if core.z > core.y and core.y > core.x:
        check(core.z-core.x >= 0.39,"pastel blue on white")
        blue_on_white += 1

func inspect(specimen: Node3D) -> void:
    var lode := specimen.get_node("Lode") as MeshInstance3D
    var faces: PackedVector3Array = lode.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    closed(faces)
    for k in faces.size():
        faces[k] *= MAG
    var rock := TriangleMesh.new()
    check(rock.create_from_faces(faces),"could not index rock")
    var glass := specimen.get_node("Cleavage") as MeshInstance3D
    contrast(lode,glass)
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
    var count := int(args[1])-int(args[0])+1
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        var specimen := Fluorite.build(sd)
        inspect(specimen)
        specimen.free()
    # Only assert distribution on a range containing the reference set.
    if int(args[0]) <= 1 and int(args[1]) >= 200:
        check(light_slabs < count*0.5 and blue_on_white > 0,"missing dark majority or blue on white")
    print("ROCK ",count-light_slabs," dark, ",light_slabs," light, ",blue_on_white," blue on white")
    print("ROCK ",facets," triangles, ",grains," grains, ",buds," buds, ",clusters,
            " companions, ",failures," failures")
    quit(1 if failures else 0)
