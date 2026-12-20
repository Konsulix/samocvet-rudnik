## Regenerate the shared plant samples with the game's own generator.
## Godot --headless --path godot -s <absolute path to this script>
extends SceneTree

func _init() -> void:
    run.call_deferred()

func sample(kind: String, sd: int) -> Array:
    var b = load("res://scripts/specimen/specimen_builder.gd").new()
    b.root = Node3D.new()
    b.rng = Rng32.new(sd * 7 + 3)
    b.seed0 = sd
    b.boxes = []
    b.keep_out = []
    var pick := func() -> Vector3: return Vector3.ZERO
    var normal := func(_p: Vector3) -> Vector3: return Vector3.UP
    var st := {rocky=true, rock=b.root, pick=pick, nrm=normal, pick_any=pick, hollows=[], hollows_all=[], irk=0.0}
    var gene := {accents=[kind], palette={pompom=0, straw=0, lichen=sd%5, frond=sd%3, moss=sd%5, clouds=0},
        scale=1.0, nest="", form="", shroom_seed=sd, flora=sd%8, shroom=sd%8, fly_kinds=[], fx="", lustre="glass"}
    b.gene_m = gene
    b.dt = {local=true, h=-100.0}
    b._accents(null,null,gene,st,"single")
    var samples := []
    for m in b.root.get_children():
        if m is MeshInstance3D and kind=="lichen":
            samples.append({mesh=m.mesh,material=m.material_override,tint=Color.WHITE,data=m.mesh.surface_get_arrays(0)})
            break
        if not m is MultiMeshInstance3D: continue
        var mm: MultiMesh = m.multimesh
        if not mm.mesh is ArrayMesh: continue
        var buf: PackedFloat32Array = m.get_meta("mmbuf",m.get_meta("ibuf",PackedFloat32Array()))
        if buf.size()<16: continue
        var tint := Color(buf[12],buf[13],buf[14],buf[15])
        samples.append({mesh=mm.mesh,material=m.material_override,tint=tint})
        break
    b.root.free()
    return samples

# One real support point in mesh space for each flower and cap.
func support() -> void:
    var data := Resource.new()
    for kind in ["mushrooms","flowers"]:
        var tips := PackedVector3Array()
        var stems := PackedFloat32Array()
        var turns := PackedFloat32Array()
        for sample_v in load("res://assets/astra/life/"+kind+".res").get_meta("parts"):
            var arrays: Array = sample_v.mesh.surface_get_arrays(0)
            var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            var tip := points[0]
            for p in points:
                if p.y>tip.y: tip=p
            tips.append(tip)
            var projection := PackedVector2Array()
            for p in points: projection.append(Vector2(p.x,p.z))
            var hull := Geometry2D.convex_hull(projection)
            var axis := Vector2.ZERO
            for a in hull:
                for b in hull:
                    if a.distance_squared_to(b)>axis.length_squared(): axis=b-a
            turns.append(axis.angle())
            # Include the entire triangle when it straddles the cut.
            var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
            var cut: float = sample_v.height*(0.30 if kind=="flowers" else 0.42)
            var reach := 0.0
            for i in range(0,indices.size(),3):
                var low := INF
                var rad := 0.0
                for j in 3:
                    var q: Vector3 = points[indices[i+j]]-sample_v.base
                    low=minf(low,q.y)
                    rad=maxf(rad,Vector2(q.x,q.z).length())
                if low<=cut: reach=maxf(reach,rad)
            assert(reach>0.0)
            stems.append(minf(1.0,reach/sample_v.radius+0.001))
        data.set_meta(kind,tips)
        data.set_meta(kind+"_stem",stems)
        data.set_meta(kind+"_yaw",turns)
    var err := ResourceSaver.save(data,"res://assets/astra/life/support.res",ResourceSaver.FLAG_COMPRESS)
    if err!=OK: push_error("Could not save plant support points")

func run() -> void:
    if "support" in OS.get_cmdline_user_args():
        support()
        quit()
        return
    for kind: String in ["fronds","flowers","mushrooms","lichen"]:
        var group := Resource.new()
        var parts := []
        var count := 8
        if kind=="fronds": count=3
        if kind=="lichen": count=5
        for sd in range(1,count+1):
            for part: Dictionary in sample(kind,sd):
                var mesh: ArrayMesh = part.mesh
                var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
                var bounds := mesh.get_aabb()
                var low := bounds.position.y + bounds.size.y*0.055
                var base := Vector3.ZERO
                var total := 0
                for p in points:
                    if p.y>low: continue
                    base += p
                    total += 1
                base /= maxf(total,1)
                if kind in ["fronds","lichen"]: base=Vector3.ZERO
                base.y=bounds.position.y
                # Farthest horizontal reach about the actual root, in mesh units.
                var radius := 0.0
                for p in points:
                    radius=maxf(radius,Vector2(p.x-base.x,p.z-base.z).length())
                part.base=base
                part.radius=radius
                part.height=bounds.size.y
                part.tris=int(mesh.surface_get_array_index_len(0)/3.0)
                if part.tris==0: part.tris=int(points.size()/3.0)
                parts.append(part)
                print(kind," ",sd," ",part.tris," tris ",base," radius ",radius," height ",part.height," ",mesh.resource_path)
        group.set_meta("parts",parts)
        var file := "res://assets/astra/life/"+kind+".res"
        var status := ResourceSaver.save(group,file,ResourceSaver.FLAG_COMPRESS)
        if status!=OK or parts.is_empty():
            push_error("Could not bake "+kind)
            quit(2)
            return
    support()
    quit()
