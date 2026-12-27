## --headless --path godot -s <absolute>/hematite_conditions.gd -- 37,75,14,102
extends SceneTree

const Stone := preload("res://scripts/astra/hematite.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

var failures := 0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var ids := args[0] if not args.is_empty() else "37,75,14,102,47,20,155,62"
    for id in ids.split(","):
        _conditions(int(id))
    print("CONDITIONS failures ",failures)
    quit(1 if failures>0 else 0)

func _test(ok: bool, sd: int, integ: int, note: String) -> void:
    if ok: return
    print("BAD ",sd," ",integ," ",note)
    failures += 1

func _conditions(sd: int) -> void:
    var signatures := []
    var quantities := []
    var genes := Stone.genes(sd)
    var expected := Stone.rock_share(sd)
    var values := [-1,88,87,70,69,50,49,0]
    var worst := 0
    for i in values.size():
        var condition: int = values[i]
        var start := Time.get_ticks_msec()
        var stone := Stone.build(sd) if i==0 else Stone.build(sd,{"integ":condition})
        worst = maxi(worst,Time.get_ticks_msec()-start)
        var mass: Dictionary = stone.get_meta("mass")
        _test(stone.get_meta("astra_genes")==genes,sd,condition,"roll")
        _test(stone.get_meta("rock_share")==expected,sd,condition,"rock")
        var pins: Dictionary = stone.get_meta("grown")
        _test(pins.size()==genes.size() and pins.has_all(genes.keys()),sd,condition,"pins "+str(pins.keys()))
        var rock := 0.0
        var mineral := 0.0
        var signature := hash([mass,pins])
        for child in stone.get_children():
            if not child is MeshInstance3D: continue
            if child.has_meta("gene"): continue
            # get_faces() snaps collision vertices to 1e-4. Weigh the
            # original render buffers so fine partings are not rounded off.
            var raw: PackedVector3Array = child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            var faces: PackedVector3Array = child.transform*raw
            var six := 0.0
            for j in range(0,faces.size(),3):
                six += faces[j].dot(faces[j+1].cross(faces[j+2]))
            if child.has_meta("base"): rock+=absf(six)/6.0
            else: mineral+=absf(six)/6.0
            signature=hash([signature,faces])
        _test(mineral>0.0 and is_equal_approx(mass.min,mineral),sd,condition,"metal volume")
        _test(is_equal_approx(rock,mass.rock) and (rock>0)==(expected.kind!="none"),sd,condition,"base volume")
        if i%2==0:
            _test(signature not in signatures,sd,condition,"same shape")
            _test(quantities.is_empty() or mineral<quantities[-1],sd,condition,"volume did not decrease")
            signatures.append(signature)
            quantities.append(mineral)
        else:
            _test(signatures[-1]==signature,sd,condition,"threshold")
        stone.free()
    var plan := Roll.new(sd)
    print("VOLUME ",sd," ",Roll.NAMES[plan.form]," ",expected.kind," ",quantities," worst ",worst)
