## In a real Mobile viewport, check the bridge against the assembled mineral.
## --path godot -s <absolute path> -- 8,12,21,28,59,94 [seed-list.csv]
extends SceneTree

const Stone = preload("res://scripts/astra/rhodochrosite.gd")
const SCALE := 128.0
var life: GDScript
var errors := 0
var checked := 0

func _init() -> void:
    run.call_deferred()

func faces(mesh: Mesh) -> PackedVector3Array:
    var tris := PackedVector3Array()
    for i in mesh.get_surface_count():
        var data := mesh.surface_get_arrays(i)
        var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
        if data[Mesh.ARRAY_INDEX]==null:
            tris.append_array(v)
        else:
            for j in data[Mesh.ARRAY_INDEX]: tris.append(v[j])
    return tris

func make(sd: int) -> Node3D:
    var stone := Stone.build(sd)
    life.call("grow",stone,sd)
    return stone

func test(stone: Node3D, sd: int) -> void:
    var mineral := PackedVector3Array()
    var plants := PackedVector3Array()
    var total := 0
    for part in stone.get_children():
        if part is MeshInstance3D:
            var points: PackedVector3Array = part.transform*faces(part.mesh)
            total += points.size()
            if part.has_meta("our_life"):
                plants.append_array(points)
            elif not part.has_meta("base"):
                mineral.append_array(points)
        elif part is MultiMeshInstance3D:
            var mm: MultiMesh = part.multimesh
            var body := faces(mm.mesh)
            total += body.size()*mm.instance_count
            if part.get_meta("gene","") in ["fronds","flowers","mushrooms","moss","lichen"]:
                for i in mm.instance_count:
                    plants.append_array(part.transform*mm.get_instance_transform(i)*body)
    var shell := TriangleMesh.new()
    shell.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*mineral)
    var hits := 0
    for i in range(0,plants.size(),3):
        var a := plants[i]*SCALE
        var b := plants[i+1]*SCALE
        var c := plants[i+2]*SCALE
        if not shell.intersect_segment(a,a+Vector3.UP*5.0*SCALE).is_empty() or \
                not shell.intersect_segment(a,b).is_empty() or not shell.intersect_segment(b,c).is_empty() or \
                not shell.intersect_segment(c,a).is_empty(): hits += 1
    errors += hits
    checked += plants.size()/3
    print("GROWTH ",sd," hits ",hits," of ",plants.size()/3," total before flight ",total/3)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    life = load("res://scripts/astra/our_life.gd")
    if args.size()>1:
        var dst := FileAccess.open(args[1],FileAccess.WRITE)
        dst.store_line("seed,life")
        for i in range(1,2001):
            dst.store_line("%d,%s" % [i," ".join(life.call("roll",i))])
        dst.close()
    life.set("kinds",["moss","fern","flowers","fungi","lichen","flies"])
    for key in args[0].split(",",false):
        var worker := Thread.new()
        worker.start(make.bind(int(key)))
        while worker.is_alive(): await process_frame
        var stone: Node3D = worker.wait_to_finish()
        test(stone,int(key))
        stone.free()
    print("CONTACT ",errors," of ",checked)
    quit(int(errors>0))
