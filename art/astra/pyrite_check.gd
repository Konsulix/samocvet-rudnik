## --headless --path godot --script <absolute path> -- 1-48 [repeat]
## Or give a comma-separated list. No image reads or timing thresholds.
extends SceneTree

const Pyrite := preload("res://scripts/astra/pyrite.gd")
const Crystal := preload("res://scripts/astra/pyrite_crystal.gd")
const Bed := preload("res://scripts/astra/pyrite_bed.gd")
var failures := 0
var count := 0
var anchors := 0
var blocked := 0
var totals := {"compact":Vector2.ZERO,"medium":Vector2.ZERO,"wide":Vector2.ZERO}

func _init() -> void:
    run.call_deferred()

func _require(test: bool, detail: String) -> void:
    if not test:
        print("PYR FAIL ",detail)
        failures += 1

func _census() -> void:
    var kinds := {}
    var styles := {}
    var patinas := 0
    var flowers := 0
    for i in range(1,4097):
        var share := Pyrite.rock_share(i)
        var traits := Pyrite.roll(i)
        var key: String = Pyrite.LOOKS[traits.form]
        kinds[share.kind] = kinds.get(share.kind,0)+1
        styles[key] = styles.get(key,0)+1
        if traits.peacock: patinas += 1
        if traits.get("barite",false): flowers += 1
    print("PYR 4096 ",kinds," ",styles," patina ",patinas," barite ",flowers)

# Estimate the open fraction of the bed from above. Test projected
# triangle centres against silhouettes of primary crystals. For the sun
# use its outer envelope. Exclude later small growth and companions.
func _open(obj: Pyrite) -> float:
    var bed := obj.bed
    var outlines: Array[PackedVector2Array] = []
    var inv := bed.frame.transposed()
    for gem: Crystal in obj.crystals:
        var points := PackedVector2Array()
        for polygon in gem.faces:
            for v in polygon:
                var p := inv*(gem.center+gem.frame*v*gem.radius)
                points.append(Vector2(p.x,p.z))
        outlines.append(Geometry2D.convex_hull(points))
    var total := 0.0
    var empty := 0.0
    var solar := Vector2(obj.solar.x,obj.solar.z)
    for k in range(0,bed.top_count,3):
        var a := bed.rock.positions[k]
        var b := bed.rock.positions[k+1]
        var c := bed.rock.positions[k+2]
        var area := absf((a-b).cross(c-b).dot(bed.frame.y))
        var p := inv*((a+b+c)/3.0)
        var q := Vector2(p.x,p.z)
        total += area
        var filled := q.distance_to(solar)<obj.solar.w*0.94
        for poly in outlines:
            if Geometry2D.is_point_in_polygon(q,poly):
                filled = true
                break
        if not filled: empty += area
    return empty/total

func _covered(p: Vector3, n: Vector3, vertices: PackedVector3Array) -> bool:
    var eye := (Vector3(0,1.37,7.0)-p).normalized()
    if eye.dot(n)<0.0: return true
    var origin := p + 0.001*n
    for i in range(0,vertices.size(),3):
        if Geometry3D.ray_intersects_triangle(origin,eye,vertices[i],vertices[i+1],vertices[i+2])!=null:
            return true
    return false

func _signature(root_node: Node3D) -> int:
    var values := [root_node.get_meta("grown"),root_node.get_meta("astra_genes"),
        root_node.get_meta("mass"),root_node.get_meta("glow"),root_node.get_meta("rock_share")]
    for item in root_node.get_children():
        if item is MeshInstance3D:
            values.append(item.mesh.surface_get_arrays(0))
    return hash(values)

func _on_worker(id: int) -> Node3D:
    return Pyrite.build(id)

func _test(id: int, repeat: bool) -> void:
    var obj := Pyrite.new()
    var node := obj._make(id)
    var share := Pyrite.rock_share(id)
    var places: Dictionary = node.get_meta("grown")
    var genes: Dictionary = node.get_meta("astra_genes")
    _require(share==node.get_meta("rock_share"),"share "+str(id))
    _require(places.size()==genes.size() and genes.size()<=5,"genes "+str(id))
    var open := _open(obj) if obj.bed else 0.0
    if obj.bed: totals[share.kind] += Vector2(open,1.0)
    var issues := PackedStringArray()
    for key in genes:
        _require(places.has(key) and not places[key].is_empty(),"missing "+key)
        var pin: Array = places[key][0]
        _require(pin.size()==2 and pin[0].is_finite() and pin[1].is_normalized(),"pin "+key)
        anchors += 1
        for item in node.get_children():
            if item is MeshInstance3D and _covered(pin[0],pin[1],item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]):
                blocked += 1
                issues.append(key)
                break
    if repeat:
        var worker := Thread.new()
        _require(worker.start(_on_worker.bind(id))==OK,"thread")
        # The main thread must still service the rendering server while
        # the worker constructs its resources. Compare arrays here only.
        var ref := _signature(node)
        while worker.is_alive():
            await process_frame
        var built := worker.wait_to_finish() as Node3D
        _require(_signature(built)==ref,"repeat "+str(id))
        built.free()
    for batch in ([obj.bed.rock,obj.metal] if obj.bed else [obj.metal]):
        _require(batch.volume()>0 and is_finite(batch.volume()),"volume "+str(id))
        for i in batch.positions.size():
            if not batch.positions[i].is_finite() or not batch.normals[i].is_normalized():
                _require(false,"mesh "+str(id))
                break
    print("PYR ",id," ",genes.keys()," ",Bed.STONE[obj.bed.tone] if obj.bed else "-", " ",share.kind," ",snappedf(open,0.01),
        " age ",snappedf(obj.age,0.01)," hidden ",issues)
    node.free()
    count += 1

func run() -> void:
    _census()
    var args := OS.get_cmdline_user_args()
    var list := args[0] if not args.is_empty() else "1-48"
    if "-" in list:
        for i in range(int(list.get_slice("-",0)),int(list.get_slice("-",1))+1):
            await _test(i,args.has("repeat"))
    else:
        for value in list.split(","):
            await _test(int(value),args.has("repeat"))
    for kind in totals:
        var sums: Vector2 = totals[kind]
        if sums.y>0.0:
            print("PYR open ",kind," ",sums.x/sums.y," n ",int(sums.y))
    print("PYR CHECK n ",count," errors ",failures," pins ",anchors," hidden from +Z ",blocked)
    quit(1 if failures>0 else 0)
