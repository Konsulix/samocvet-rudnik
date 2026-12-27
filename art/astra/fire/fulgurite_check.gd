## Headless checks of the recipe, render data, pins and repeatability.
## --script <this .gd> -- catalog count path.csv
## --script <this .gd> -- census count path.csv [first]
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
    if args[0]=="census":
        var first := int(args[3]) if args.size()>3 else 1
        census(generator,plan,first,int(args[1]),args[2])
    elif args[0]=="catalog":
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
    if points.size()!=traits.size() or not points.has_all(traits.keys()) or traits.size()>5:
        bad(sd,"badge list")
    for node in root.get_children():
        if node is MultiMeshInstance3D:
            var mm: MultiMesh = node.multimesh
            var per := maxi(mm.mesh.surface_get_array_index_len(0),mm.mesh.surface_get_array_len(0))
            triangles += mm.instance_count*per/3
            summary.append(mm.instance_count)
            for i in mm.instance_count: summary.append(mm.get_instance_transform(i))
            continue
        var item := node as MeshInstance3D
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
        for id: int in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2]:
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
        if (k!="bubbles" and not box.grow(0.005).has_point(p)) or not n.is_normalized():
            bad(sd,"pin "+k+" outside specimen")
    summary.append(points)
    summary.append(traits)
    summary.append(root.get_meta("mass"))
    summary.append(root.get_meta("rock_share"))
    if triangles>=200000: bad(sd,"triangles "+str(triangles))
    if triangles>maximum:
        maximum = triangles
        print("MAX ",sd," ",triangles)
    return summary

func census(builder: GDScript, plan: GDScript, first: int, count: int, path: String) -> void:
    var file := FileAccess.open(path,FileAccess.WRITE)
    file.store_csv_line(["seed","form","palette","rock","genes","film","tris","ms","volume","life","druzy","beads"])
    var life := load("res://scripts/astra/our_life.gd")
    var peak := 0
    var counts := {}
    var specials := 0
    for sd in range(first,first+count):
        var fast: Dictionary = builder.genes(sd)
        var start := Time.get_ticks_usec()
        var root: Node3D = builder.build(sd)
        var ms := (Time.get_ticks_usec()-start)/1000
        var share: Dictionary = builder.rock_share(sd)
        var mass: Dictionary = root.get_meta("mass")
        var pins: Dictionary = root.get_meta("grown")
        var recipe = plan.new(sd,true)
        if fast!=root.get_meta("astra_genes") or fast.size()!=pins.size() or fast.size()>5:
            bad(sd,"gene mismatch "+str(fast)+" / "+str(pins.keys()))
        if root.get_meta("palette")!=plan.PALETTE[recipe.hue] or root.get_meta("astra_palette")!=plan.COLOUR[recipe.hue]:
            bad(sd,"palette")
        var odd := false
        for k: String in fast:
            if pins.get(k,[]).is_empty(): bad(sd,"no point for "+k)
            for p: Array in pins.get(k,[]):
                if not p[0].is_finite() or not p[1].is_normalized(): bad(sd,"invalid point for "+k)
            counts[k] = int(counts.get(k,0))+1
            if k in ["stillfall","fulgurite_negative","fulgurite_peal","fulgurite_ball","fulgurite_echo","bubbles"]:
                odd = true
        if odd: specials += 1
        if share!=root.get_meta("rock_share") or (share.kind=="none")!=(mass.rock==0.0):
            bad(sd,"rock share")
        if not mass.min>0.0 or not mass.span>0.0 or not is_finite(mass.min): bad(sd,"mass")
        if share.kind!="none":
            if not root.get_node("Impact").has_meta("base") or root.get_meta("life_area").is_empty():
                bad(sd,"unsupported rock")
        var tris := 0
        var druse := 0
        for node in root.get_children():
            var copies := 1
            var mesh: ArrayMesh
            if node is MultiMeshInstance3D:
                copies = node.multimesh.instance_count
                mesh = node.multimesh.mesh
            elif node is MeshInstance3D: mesh = node.mesh
            else: continue
            for j in mesh.get_surface_count():
                var size: int = mesh.surface_get_array_index_len(j)
                if size<=0: size = mesh.surface_get_array_len(j)
                tris += copies*size/3
                if node.name=="Druzy": druse += size/72
        if tris>=200000: bad(sd,"triangles "+str(tris))
        if ms>=1000: print("SLOW ",sd," ",ms)
        maximum = maxi(maximum,tris)
        peak = maxi(peak,ms)
        file.store_csv_line([str(sd),str(recipe.form),root.get_meta("palette"),share.kind,
                " ".join(fast.keys()),str(root.get_meta("irid_area")),str(tris),str(ms),
                str(mass.units)," ".join(life.roll(sd)),str(druse),str(root.get_meta("life_bubbles",0))])
        root.free()
        if sd%100==0:
            print("CENSUS ",sd," max ",maximum," tris ",peak," ms")
            file.flush()
    file.close()
    print("CENSUS ",counts," extraordinary ",specials," ", "FAIL" if failed else "OK")
