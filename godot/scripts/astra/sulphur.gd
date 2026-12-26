## Native sulphur. All random streams and mesh data are local to a build.
extends RefCounted

const TITLE := "Sulphur"
const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const Bed := preload("res://scripts/astra/sulphur_bed.gd")

var rng := RandomNumberGenerator.new()
var crystals: Array[Habit] = []
var damage: float
var mist: float
var honey: float
var plump: float
var aspect: float
var brass := Batch.new()
var bed := Bed.new()

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _make(seed_v: int) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    rng.seed = seed_v ^ 0x73260823
    damage = pow(rng.randf(),0.53)*0.84
    mist = rng.randf_range(0.055,0.51)
    honey = pow(rng.randf(),1.7)*0.43
    plump = rng.randf_range(0.037,0.39)
    aspect = rng.randf_range(1.0,1.56)
    var tilt := rng.randf_range(-0.49,0.59)
    var yaw := rng.randf_range(-1.43,1.33)
    bed.setup(seed_v,Vector3(1.04,rng.randf_range(0.25,0.38),0.69),
            Vector2(rng.randf_range(-0.21,0.22),-0.18),rng.randi_range(0,2),0.0)
    var hero := _add(Vector3(-0.17,0.41,0),0.64,Vector3(tilt,1,-0.13),yaw)
    for i in 11:
        var side := Vector3.RIGHT.rotated(Vector3.UP,0.03+i*2.39)
        var r := rng.randf_range(0.18,0.38) if i<6 else rng.randf_range(0.063,0.15)
        var at := side*Vector3(0.64,0,0.35)*rng.randf_range(0.7,1.14)
        at.y = maxf(bed.height(Vector2(at.x,at.z)),-0.28)+r*0.47
        _add(at,r,side*0.65+Vector3.UP,rng.randf()*TAU)
    _glass(root)
    root.set_meta("astra_genes",{"sulphur_spire":"High seat"})
    root.set_meta("grown",{"sulphur_spire":[[hero.highest(),hero.frame.y]]})
    root.set_meta("glow",Color("956423"))
    return root

func _add(at: Vector3, r: float, axis: Vector3, yaw: float, elongation := 1.0) -> Habit:
    var frame := Basis(Quaternion(Vector3.UP,axis.normalized())) * Basis(Vector3.UP,yaw)
    var gem := Habit.new(at,frame,r)
    var rise := aspect*elongation*rng.randf_range(0.88,1.1)
    var thick := rng.randf_range(0.63,0.89)
    var waist := plump*rng.randf_range(0.78,1.21)
    var end := (rise+waist)*rng.randf_range(0.74,0.98)
    gem.shape(rise,waist,thick,end,rng.randf_range(0.79,0.98),thick*rng.randf_range(0.65,0.98),
            rng.randf_range(1.02,1.19))
    gem.haze = clampf(mist*rng.randf_range(0.76,1.42),0.025,1)
    gem.honey = clampf(honey*rng.randf_range(0.76,1.28),0,1)
    gem.finish(rng,damage)
    crystals.append(gem)
    return gem

func _glass(root: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    var habit := PackedVector4Array()
    var trims := PackedVector4Array()
    var traits := PackedVector4Array()
    var scars := PackedVector3Array()
    var centers := PackedVector4Array()
    for i in crystals.size():
        var gem := crystals[i]
        gem.emit(brass,i,gem.radius>0.124)
        habit.append(gem.main)
        trims.append(gem.stops)
        traits.append(Vector4(gem.honey,gem.haze,rng.randf(),0.0))
        centers.append(Vector4(gem.at.x,gem.at.y,gem.at.z,gem.radius))
        for j in 3:
            var k := gem.plane_count+j
            scars.append(gem.cuts[k] if k<gem.cuts.size() else Vector3.ZERO)
    mat.set_shader_parameter("habit",habit)
    mat.set_shader_parameter("trims",trims)
    mat.set_shader_parameter("inclusions",traits)
    mat.set_shader_parameter("scars",scars)
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("count",crystals.size())
    bed.bind(mat)
    bed.finish(root,centers)
    brass.finish(root,"Sulphur",mat,"crystal")
