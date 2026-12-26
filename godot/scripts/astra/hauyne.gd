## Haüyne · crystals of a volcanic vent. The entire build is worker-local.
extends RefCounted

const TITLE := "Haüyne"
const Habit := preload("res://scripts/astra/hauyne_habit.gd")
const Batch := preload("res://scripts/astra/hauyne_mesh.gd")
const LIMIT := 32

static func build(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v
    var cluster: Array[Habit] = []
    var batch := Batch.new()
    var intensity := rng.randf_range(0.8,1.3)
    var rotation := Basis.from_euler(Vector3(rng.randf_range(-0.5,0.5),rng.randf_range(-1,1),rng.randf_range(-0.7,0.7)))
    var stone := Habit.new(0,rng,Vector3.ZERO,rotation,0.87,Vector3(1.0,1.08,0.92),
        rng.randf_range(0.23,0.91),rng.randf_range(0.014,0.12),rng.randf_range(1.04,1.31))
    cluster.append(stone)
    stone.emit(batch)
    var glass := _glass(cluster)
    glass.set_shader_parameter("density",intensity)
    batch.finish(root,"Haüyne",glass)
    root.set_meta("glow",Color("315ed4"))
    root.set_meta("astra_genes",{})
    root.set_meta("grown",{})
    root.set_meta("face",true)
    root.set_meta("sway",0.48)
    return root

static func _glass(stones: Array[Habit]) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hauyne.gdshader")
    mat.set_shader_parameter("field",load("res://assets/astra/hauyne_growth.png"))
    var data := {}
    for key in ["origin","rotation_q","stretch","positive","negative","cut"]:
        var row := PackedVector4Array()
        row.resize(LIMIT)
        data[key] = row
    for s in stones:
        var q := s.frame.get_rotation_quaternion()
        var i := s.index
        data.origin[i] = Vector4(s.center.x,s.center.y,s.center.z,s.size)
        data.rotation_q[i] = Vector4(q.x,q.y,q.z,q.w)
        data.stretch[i] = Vector4(s.aspect.x,s.aspect.y,s.aspect.z,s.oct)
        data.positive[i] = Vector4(s.plus.x,s.plus.y,s.plus.z,s.wear)
        data.negative[i] = Vector4(s.minus.x,s.minus.y,s.minus.z,s.strength)
        data.cut[i] = s.cleavage
    for key in data:
        mat.set_shader_parameter(key,data[key])
    return mat
