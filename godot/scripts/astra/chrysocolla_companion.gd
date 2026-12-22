## The shoulder belongs to the deposit. Its guest supplies the solid
## and the material, including the optical coordinates of every face.
extends RefCounted

const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const BUILDERS := {
    "malachite":preload("res://scripts/astra/malachite.gd"),
    "quartz":preload("res://scripts/astra/quartz.gd"),
    "cuprite":preload("res://scripts/astra/cuprite.gd"),
}

var sites: Sites
var piece: Piece
var base: Vector3
var target: Vector3
var width: float

static func choose(sd: int, chips: Dictionary) -> String:
    var draw := RandomNumberGenerator.new()
    draw.seed = sd ^ 0x7d80b93e
    var u := draw.randf()
    if u<0.177:
        chips["quartz"] = "Quartz"
        return "quartz"
    if u<0.33:
        chips["cuprite"] = "Cuprite"
        return "cuprite"
    if u<0.525:
        chips["malachite"] = "Malachite"
        return "malachite"
    return ""

func _init(sd: int, survey: Sites, avoid: Vector3, kind: String) -> void:
    sites = survey
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x453cb7f0
    var side := sites.bed.hand
    if absf(avoid.x)>0.26: side = -signf(avoid.x)
    elif rng.randf()<0.5: side *= -1.0
    width = rng.randf_range(0.223,0.323)
    var pick := sites.shoulder("rock",side,avoid,width*1.41)
    base = pick[0]
    var normal: Vector3 = pick[1]
    var turn := rng.randf_range(-0.74,0.74)
    var axis := (normal*0.49+Vector3.UP*rng.randf_range(0.58,1.14)+Bed.VIEW*0.15
            +Vector3.RIGHT*rng.randf_range(0.19,0.53)*side).normalized()
    if axis.dot(normal)<0.31: axis = (normal+axis).normalized()
    if kind!="quartz": axis = (axis+normal).normalized()
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,turn)
    var radius := width*(0.93 if kind=="quartz" else 1.17)
    piece = Piece.new(BUILDERS[kind],sd,radius,Transform3D(frame,base))
    target = base+axis*radius*(0.94 if kind=="quartz" else 0.39)
    sites.include(kind,piece.batch.positions)

func add(root: Node3D, kind: String, host: ShaderMaterial, blue: ShaderMaterial, targets: Dictionary) -> float:
    piece.finish(root,kind.capitalize())
    var p := sites.bed.frame.transposed()*base
    var patch := Vector4(p.x,p.y,p.z,width)
    host.set_shader_parameter("accessory",patch)
    blue.set_shader_parameter("accessory",patch)
    targets[kind] = [target,kind,0.165]
    return piece.batch.volume()
