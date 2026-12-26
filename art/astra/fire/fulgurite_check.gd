## Headless checks of the recipe, render data, pins and repeatability.
## --script <this .gd> -- catalog count path.csv
## --script <this .gd> -- check 1,2,3 [repeat]
extends SceneTree

var failed := false
var maximum := 0

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var generator := load("res://scripts/astra/fulgurite.gd") as GDScript
    var plan := load("res://scripts/astra/fulgurite_stroke.gd") as GDScript
    if args[0]=="catalog":
        var out := FileAccess.open(args[2],FileAccess.WRITE)
        out.store_csv_line(["seed","form","hue","rock","strata","metal","max_radius","sum_area","traits"])
        for i in int(args[1]):
            var p = plan.new(i+1)
            var biggest := 0.0
            var estimate := 0.0
            for b in p.bolts:
                biggest = maxf(biggest,b.size)
                for k in range(1,b.knots.size()):
                    var span: float = b.knots[k].distance_to(b.knots[k-1])
                    estimate += span*(b.size+0.04)*(2.0 if b.mouth or b.cleft.z>0 else 1.0)
            out.store_csv_line([str(i+1),str(p.form),str(p.hue),str(p.rock),
                    str(int(p.band!=Vector4.ZERO)),str(int(p.echo)),str(biggest),str(estimate),
                    " ".join(p.badges.keys())])
        out.close()
        print("CATALOG ",args[1])
    else:
        var seeds := args[1].split(",",false)
        for key in seeds:
            var sd := int(key)
            var root: Node3D = generator.call("build",sd)
            var summary := inspect(root,sd)
            root.free()
            if "repeat" in args:
                root = generator.call("build",sd)
                if inspect(root,sd)!=summary: bad(sd,"nondeterministic")
                root.free()
        print("CHECK ",seeds.size()," seeds, max triangles ",maximum," ", "FAIL" if failed else "OK")
    quit(1 if failed else 0)

func bad(sd: int, why: String) -> void:
    failed = true
    push_error("Fulgurite "+str(sd)+" "+why)

func inspect(root: Node3D, sd: int) -> Array:
    var triangles := 0
    var summary := []
    var traits: Dictionary = root.get_meta("astra_genes")
    var points: Dictionary = root.get_meta("grown")
    var box := AABB()
    if points.keys()!=traits.keys() or traits.size()>5: bad(sd,"badge list")
    for item: MeshInstance3D in root.get_children():
        var mesh := item.mesh as ArrayMesh
        var arr := mesh.surface_get_arrays(0)
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
        var count := mesh.surface_get_array_index_len(0)
        if count==0: count = v.size()
        if count%3!=0 or n.size()!=v.size(): bad(sd,"mesh structure")
        triangles += floori(count/3.0)
        var bounds := item.transform*mesh.get_aabb()
        box = box.merge(bounds) if box.has_volume() else bounds
        for i in v.size():
            if not v[i].is_finite() or not n[i].is_finite() or absf(n[i].length_squared()-1.0)>0.003:
                bad(sd,"non-unit normal or non-finite vertex in "+item.name)
                break
        for id: int in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1]:
            if arr[id] is PackedFloat32Array:
                for value in (arr[id] as PackedFloat32Array):
                    if not is_finite(value):
                        bad(sd,"invalid optical frame")
                        break
        for field in arr:
            if field!=null: summary.append(hash(field))
        summary.append(item.transform)
    for k: String in points:
        var p: Vector3 = points[k][0][0]
        var n: Vector3 = points[k][0][1]
        if not box.grow(0.005).has_point(p) or not n.is_normalized():
            bad(sd,"pin "+k+" outside specimen")
    summary.append(points)
    summary.append(traits)
    if triangles>=200000: bad(sd,"triangles "+str(triangles))
    if triangles>maximum:
        maximum = triangles
        print("MAX ",sd," ",triangles)
    return summary
