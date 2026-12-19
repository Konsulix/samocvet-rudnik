## --headless --path godot --script <absolute path> -- 13,22,121
## Verify the same find at and around each grade boundary.
extends SceneTree

const Garnet := preload("res://scripts/astra/garnet.gd")
const Kind := Garnet.Mica.Kind
const LEVELS := [130,100,88,87,80,70,69,60,50,49,30,0,-12]
var failures := 0
var seed_id: int
var level: int
var most_triangles := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, why: String) -> void:
    if not ok:
        print("GRADE FAIL ",seed_id," ",level," ",why)
        failures += 1

func volume(data: Array, center: Vector3) -> float:
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var result := 0.0
    for i in range(0,vs.size(),3):
        if uv[i].x!=0.0:
            break
        result += absf((vs[i]-center).dot((vs[i+1]-center).cross(vs[i+2]-center)))/6.0
    return result

func features(data: Array, previous: Dictionary) -> Dictionary:
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var sugar := {}
    var silver := PackedVector3Array()
    for i in vs.size():
        var kind := roundi(uv[i].x)
        if kind==Kind.DRUZY:
            sugar[vs[i]] = true
            if not previous.is_empty():
                check(previous.sugar.has(vs[i]),"grain appeared after break")
        if kind==Kind.SILVER:
            silver.append(vs[i])
    if not previous.is_empty():
        check(silver==previous.silver,"silver moved")
    return {"sugar":sugar,"silver":silver}

func sweep() -> void:
    var last := INF
    var unchanged := []
    var original := []
    var minerals := {}
    var volumes := []
    for value: int in LEVELS:
        level = value
        var find := Garnet.new()
        var node := find._make(seed_id,{"integ":level})
        var lead := find.gems[0]
        var cuts := lead.planes.size()-lead.aged
        check(find.integ==clampi(level,0,100),"integrity clamp")
        check(cuts==(0 if level>=88 else 2 if level>=70 else 3),"plane count")
        var state := [node.get_meta("life_spots"),node.get_meta("companion_slot"),
            node.get_meta("astra_genes"),node.get_meta("glow"),find.pocket,find.axes]
        for gem in find.gems:
            state.append([gem.center,gem.frame,gem.wear,gem.cut,gem.radius])
        if unchanged.is_empty():
            unchanged = state
        else:
            check(unchanged==state,"sites, traits, or positions changed")
        var triangles := 0
        for part in node.get_children():
            if part is MeshInstance3D:
                triangles += floori(part.mesh.surface_get_array_len(0)/3.0)
        most_triangles = maxi(most_triangles,triangles)
        check(triangles<=200000,"triangle budget")
        var data := (node.get_node("Garnets") as MeshInstance3D).mesh.surface_get_arrays(0)
        var current := volume(data,lead.center)
        if original.is_empty():
            original = data
        elif level>=88:
            check(data==original,"pristine shape")
        check(current>0.0 and current<=last+0.00001,"increased volume")
        if level in [100,80,60,30,0]:
            volumes.append(snappedf(current,0.0001))
        if level<88 and level>=0:
            check(current<last,"no loss")
        last = current
        var grains := (node.get_node("Mica") as MeshInstance3D).mesh.surface_get_arrays(0)
        minerals = features(grains,minerals)
        node.free()
    print("GRADE ",seed_id," volumes ",volumes)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds := (args[0] if not args.is_empty() else "13,22,121").split(",")
    for item in seeds:
        seed_id = int(item)
        sweep()
    print("GRADE ",seeds.size()*LEVELS.size()," builds, ",failures," failures, max tris ",most_triangles)
    quit(1 if failures else 0)
