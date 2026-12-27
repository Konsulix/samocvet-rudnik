## Two reniform growth fronts cleave along the same oblique fault.
## Instead of falling as powder the red streak holds the banks together.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Kidney := preload("res://scripts/astra/hematite_kidney.gd")
const Streak := preload("res://scripts/astra/hematite_streak.gd")
static var program := load("res://shaders/astra/hematite_pulse.gdshader") as Shader

var cut: Cut
var ore: Kidney
var rng := RandomNumberGenerator.new()
var plane := Basis.IDENTITY
var focus := Vector3.ZERO
var gap := 0.4
var beat := 0.3

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    ore = Kidney.new(sd,cut)
    rng.seed = sd ^ 0x645ca569

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var s := cut.roll.hand
    plane = Basis(Vector3.BACK,s*f(0.31,1.02)).rotated(Vector3.RIGHT,f(-0.15,0.31))
    plane = plane.rotated(Vector3.UP,f(-0.16,0.18))
    gap = f(0.374,0.445)
    # Complete a whole number of beats before the shader clock rolls over.
    beat = roundf(3600.0*f(0.27,0.38))/3600.0
    var high := f(0.69,0.82)
    var deep := f(0.46,0.55)
    var offset := f(-0.06,0.07)
    for side: float in [-1.0,1.0]:
        var p := plane*Vector3(side*gap,side*offset,side*f(-0.064,0.06))
        var size := Vector3(deep*f(0.96,1.13),high*f(0.91,1.07),f(0.34,0.53))
        _bank(p,size,side)
    var seam := Streak.new()
    focus = seam.grow(cut,rng,plane,Vector3(gap+0.107,high*0.86,deep*0.84))

func _bank(p: Vector3, size: Vector3, side: float) -> void:
    var inward := -side*plane.x
    var frame := Cut.facing(inward,plane.y).rotated(inward,f(-0.21,0.19))
    var film := f(0.76,1.0) if cut.roll.peacock else 0.0
    ore.nodule(p,frame,size,72,f(0.05,0.16),film,0.67,gap*f(0.21,0.32))
    var surface := ore.skin.duplicate()
    var normals := ore.normals.duplicate()
    var around := ore.slices
    var rows := ore.rings
    _selvage(surface,around,p,inward,side,film)
    var count := rng.randi_range(9,14)
    var start := rng.randf()
    for i in count:
        var a := start+(i+f(-0.28,0.28))/count
        var row := roundi(rows*f(0.16,0.8))
        var k := posmod(roundi(around*a),around)+row*around
        var at := surface[k]
        var n := normals[k]
        var r := size.z*f(0.16,0.55)
        var q := at-n*r*f(0.27,0.69)
        var outward := Cut.facing(n,frame.z).rotated(n,f(0.0,PI))
        var dim := Vector3(r,r*f(0.87,1.4),r*f(0.72,1.15))
        ore.nodule(q,outward,dim,25 if r>0.15 else 16,1.0,film*f(0.46,0.91),0.63)
        for j in rng.randi_range(1,4):
            var dir := Vector3(f(-1,1),f(-1,1),f(0.02,0.49)).normalized()
            var bud := q+outward*(dir*dim)*0.87
            ore.nodule(bud,outward,Vector3.ONE*r*f(0.23,0.49),11,1.0,film*0.49,0.17)

# Specularite intergrowths start on the fresh fracture. Cluster them
# only along short runs of the actual rim, leaving most of it exposed.
func _selvage(skin: PackedVector3Array, around: int, centre: Vector3,
        inward: Vector3, side: float, film: float) -> void:
    for arc in 3:
        var start := int(around*(cut.f(-0.086,0.086)+0.34*arc+(0.5 if side>0.0 else 0.0)))
        var count := cut.rng.randi_range(5,9)
        var scale := cut.f(0.056,0.104)
        var tilt := cut.f(-0.65,0.62)
        for j in count:
            var id := posmod(start+j,around)
            var site := skin[id]
            var radial := (site-centre).slide(inward).normalized()
            var tangent := radial.cross(inward)
            var up := inward.rotated(tangent,cut.f(0.23,1.32))
            var x := tangent.rotated(up,tilt+cut.f(-0.38,0.38))
            var frame := Basis(x,up,x.cross(up))
            var h := scale*cut.f(0.53,1.17)
            var w := h*cut.f(0.34,0.83)
            var q := site+up*h*0.16-radial*h*0.17
            cut.plate(q,frame,w,h,0.22*w,Cut.Shape.TABULAR,1,0.0,film*0.59,0.74)
            var sibling := frame.rotated(x,cut.f(-0.42,0.33))
            cut.plate(q-frame.z*w*0.19,sibling,w*0.63,h*1.11,0.13*w,Cut.Shape.SCALE,0,0.0,0.0,0.72)

func bind(mat: ShaderMaterial) -> void:
    mat.shader = program
    mat.set_shader_parameter("cleft",Vector4(plane.x.x,plane.x.y,plane.x.z,gap*0.53))
    mat.set_shader_parameter("beat",beat)
