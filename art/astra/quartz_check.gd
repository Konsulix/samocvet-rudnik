## Inspect what the card actually receives, without consulting the game.
## --headless --path godot --script <absolute path> -- 1 48
extends SceneTree

const Quartz := preload("res://scripts/astra/quartz.gd")
const Cluster := preload("res://scripts/astra/quartz_cluster.gd")
const SCALE := 256.0
const RES := 48
var seed_id := 0
var failures := 0
var attached := 0
var shares := {}
var triangles := 0
var max_faces := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if ok: return
    if failures<24: print("FAIL ",seed_id," ",message)
    failures += 1

func scale_mesh(points: PackedVector3Array) -> PackedVector3Array:
    var scaled := points.duplicate()
    for i in scaled.size(): scaled[i] *= SCALE
    return scaled

func index_mesh(points: PackedVector3Array) -> TriangleMesh:
    var mesh := TriangleMesh.new()
    check(mesh.create_from_faces(points),"cannot create triangle index")
    return mesh

func touches(p: PackedVector3Array, a: int, b: int, bed: TriangleMesh) -> bool:
    for i in range(a,b,3):
        var last := p[i+2]
        for j in 3:
            var v := p[i+j]
            if not bed.intersect_segment(v,last).is_empty(): return true
            last = v
    return false

func check_solids(node: MeshInstance3D, bed: TriangleMesh, habit: int) -> PackedVector3Array:
    var data := node.mesh.surface_get_arrays(0)
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var verts: PackedVector3Array = scale_mesh(data[Mesh.ARRAY_VERTEX])
    var ranges: Array[Vector2i] = []
    var i := 0
    var upper := node.name==&"Points" and habit in [Cluster.Habit.BRIDGE,Cluster.Habit.SCEPTRE]
    while i<verts.size():
        var start := i
        while i<verts.size() and uv[i].x==uv[start].x: i += 3
        ranges.append(Vector2i(start,i))
        if upper and start==0: continue
        check(touches(verts,start,i,bed),str(node.name," ",uv[start].x," misses bed"))
        attached += 1
    if node.name==&"Points":
        var material := node.mesh.surface_get_material(0) as ShaderMaterial
        check(ranges.size()<=Cluster.LIMIT,"too many major prisms")
        check(material.get_shader_parameter("count")==ranges.size(),"optical array length")
        check(material.get_shader_parameter("inclusion")==Cluster.draws(seed_id).y,"wrong inclusion")
    if upper:
        var lead := index_mesh(verts.slice(0,ranges[0].y))
        if habit==Cluster.Habit.SCEPTRE:
            check(touches(verts,ranges[1].x,ranges[1].y,lead),"sceptre misses stem")
        else:
            for j in [1,3]:
                check(touches(verts,ranges[j].x,ranges[j].y,lead),"bridge misses support "+str(j))
    return verts

# Sample vertically above the tilted top. Count as open if there is rock
# and no overhanging mineral before the first top triangle.
func exposed(rock: TriangleMesh, glass: TriangleMesh, shape: Vector4, kind: String) -> void:
    var total := 0
    var clear := 0
    for i in RES:
        for j in RES:
            var q := ((Vector2(i,j)+Vector2(0.5,0.5))/RES-Vector2(0.5,0.5))*2.52
            var start := Vector3(q.x*shape.x,4.0,q.y*shape.y)*SCALE
            var end := start-Vector3.UP*(6*SCALE)
            var hit := rock.intersect_segment(start,end)
            if hit.is_empty(): continue
            var p: Vector3 = hit.position/SCALE
            if p.y-p.x*shape.z-p.z*shape.w < -0.21: continue
            total += 1
            if glass.intersect_segment(start,hit.position).is_empty(): clear += 1
    check(total>100,"empty projection")
    if not shares.has(kind): shares[kind] = []
    shares[kind].append(float(clear)/maxi(1,total))

func inspect(root_node: Node3D) -> void:
    var info := Quartz.rock_share(seed_id)
    check(root_node.get_meta("rock_share")==info,"share disagrees")
    var genes: Dictionary = root_node.get_meta("astra_genes")
    var grown: Dictionary = root_node.get_meta("grown")
    var style := Cluster.draws(seed_id)
    var expected := {}
    if style.x: expected[Cluster.HABIT_KEYS[style.x]] = Cluster.LABELS[style.x]
    if style.y: expected[Cluster.INCLUSIONS[style.y]] = Cluster.NAMES[style.y]
    if Cluster.Stilbite.occurs(seed_id,info.kind): expected.stilbite = "Stilbite"
    var shared := {"enhydro":"Enhydro","anomaly":"Anomaly","limonite":"Limonite stains",
        "druzy":"Druzy coat","silver":"Silver"}
    for key in shared:
        if genes.has(key): expected[key] = shared[key]
    check(root_node.name==Quartz.TITLE and not root_node.is_inside_tree(),"root contract")
    check(genes==expected,"badge mismatch")
    check(root_node.has_node("Stilbite")==expected.has("stilbite"),"missing or extra companion")
    check(genes.size()==grown.size() and genes.size()<=5,"callout count")
    for gene in genes:
        check(grown.has(gene) and grown[gene][0][0].is_finite()
            and grown[gene][0][1].is_normalized(),"invalid anchor "+gene)
    var mass: Dictionary = root_node.get_meta("mass")
    check(mass.min>0 and mass.rock>0 and mass.span>0,"invalid mass")
    var lode := root_node.get_node("Lode") as MeshInstance3D
    var slab := scale_mesh(lode.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
    var bed := index_mesh(slab)
    var mat := lode.mesh.surface_get_material(0) as ShaderMaterial
    var glass := PackedVector3Array()
    for part in root_node.get_children():
        if not part is MeshInstance3D or part==lode: continue
        if part.name in [&"Points",&"Young"]:
            glass.append_array(check_solids(part,bed,Cluster.draws(seed_id).x))
        else:
            var other := scale_mesh(part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
            if part.name==&"Stilbite":
                check(touches(other,0,other.size(),bed),"companion loses contact")
            glass.append_array(other)
    var amount := roundi((slab.size()+glass.size())/3.0)
    check(amount<200000,"triangle budget")
    triangles += amount
    max_faces = maxi(amount,max_faces)
    exposed(bed,index_mesh(glass),mat.get_shader_parameter("shelf"),info.kind)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var start := int(args[0]) if args.size() else 1
    var finish := int(args[1]) if args.size()>1 else 48
    for sd in range(start,finish+1):
        seed_id = sd
        var root_node := Quartz.build(sd)
        inspect(root_node)
        root_node.free()
    for k: String in shares:
        var entries: Array = shares[k]
        var total := 0.0
        for f: float in entries: total += f
        print("OPEN ",k," n=",entries.size()," mean=",snappedf(total/entries.size(),0.001),
            " min=",snappedf(entries.min(),0.001)," max=",snappedf(entries.max(),0.001))
    print("CHECK ",start,"-",finish," grounded crystals ",attached," triangles ",triangles,
        " max ",max_faces," failures ",failures)
    quit(1 if failures>0 else 0)
