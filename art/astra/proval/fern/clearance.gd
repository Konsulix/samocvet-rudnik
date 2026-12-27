## Check the planting disks against the actual meshes, independent of the survey.
## --headless --path godot -s <absolute path> -- 2000
extends SceneTree

var disks := 0
var bad := 0
var stones := 0
var solids := 0

func _init() -> void:
    _run.call_deferred()

func _test(part: MeshInstance3D, seats: Array, sd: int) -> void:
    var points: PackedVector3Array = part.transform*part.mesh.get_faces()
    var boxes: Array[Rect2] = []
    # The XZ bounding rectangle of each triangle is a conservative test.
    # Work in root coordinates, even for an inclined raised frond.
    var limits := Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
    for i in range(0,points.size(),3):
        var a := points[i]
        var b := points[i+1]
        var c := points[i+2]
        var box := Rect2(Vector2(a.x,a.z),Vector2.ZERO)
        box = box.expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
        limits = limits.merge(box)
        boxes.append(box)
    for site: Array in seats:
        var p := Vector2(site[0].x,site[0].z)
        var r: float = site[2]
        if not limits.grow(r).has_point(p): continue
        for box in boxes:
            var closest := Vector2(clampf(p.x,box.position.x,box.end.x),clampf(p.y,box.position.y,box.end.y))
            if p.distance_to(closest)<r-0.00001:
                bad += 1
                if bad<8: print("OVERLAP ",sd," ",part.name," ",site)
                break

func _run() -> void:
    var fern := load("res://scripts/astra/fern.gd") as GDScript
    var limit := int(OS.get_cmdline_user_args()[0])
    for sd in range(1,limit+1):
        var genes: Dictionary = fern.genes(sd)
        if not (genes.has("fern_reprise") or genes.has("fern_cubes") or genes.has("druzy")): continue
        var root: Node3D = fern.build(sd)
        var area: Array = root.get_meta("life_area")
        disks += area.size()
        stones += 1
        var started := solids
        for part: MeshInstance3D in root.get_children():
            if part.has_meta("base"): continue
            _test(part,area,sd)
            solids += 1
        if solids==started or area.is_empty():
            print("MISSING ",sd)
            bad += 1
        root.free()
        if stones%25==0: await process_frame
    print("SITES ",stones," stones, ",solids," solid meshes, ",disks," planting disks, ",bad," failures")
    quit(1 if bad else 0)
