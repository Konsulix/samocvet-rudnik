## An iron mirror that still reflects the red blades of an absent vein.
## Only the steel tablets and their supporting intergrowths are solid.
## The reflected habit exists in object space for secondary rays alone.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Eye := Vector3(0,0.216,0.976)
static var program := load("res://shaders/astra/hematite_false_mirror.gdshader") as Shader

var cut: Cut
var rng := RandomNumberGenerator.new()
var ghosts := PackedVector4Array()
var frame := Basis.IDENTITY
var focus := Vector3.ZERO
var hand := 1.0

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    hand = cut.roll.hand
    rng.seed = sd ^ 0x5da67e01

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var n := Vector3(hand*f(-0.15,0.15),f(0.09,0.29),1.0).normalized()
    frame = Cut.facing(n).rotated(n,hand*f(0.17,0.58))
    var h := f(0.75,0.91)
    var w := h*f(0.79,1.08)
    var d := w*f(0.131,0.24)
    focus = n*d
    _glass(Vector3.ZERO,frame,w,h,d)
    # A few broken tables partially overlap. Each catches the same vein
    # at a different angle and crops it at its own terrace edges.
    for side: float in [-1.0,1.0]:
        var shift := Vector3(w*side*f(0.68,0.86),h*f(-0.39,0.21),d*f(0.48,0.76))
        var local := frame.rotated(frame.y,-side*f(0.06,0.26)).rotated(frame.x,f(-0.103,0.086))
        local = local.rotated(local.z,f(-0.33,0.28))
        var width := w*f(0.31,0.52)
        var height := h*f(0.54,0.88)
        _glass(frame*shift,local,width,height,d*f(0.46,0.81))
        _stack(frame*shift-local.z*d*0.68,local,width,height,d,4)
    _stack(-n*d*0.88,frame,w,h,d,5)
    var root := frame*Vector3(hand*w*0.27,-h*0.69,d)
    var front := frame.rotated(frame.y,-hand*f(0.26,0.49)).rotated(frame.x,f(-0.19,0.13))
    _glass(root,front,w*0.53,h*0.39,d*0.72)
    _stack(root-n*d*0.68,front,w*0.53,h*0.39,d,4)
    _rubble(w,h,d)
    _vein(w,h,d)

func _glass(p: Vector3, axes: Basis, w: float, h: float, d: float) -> void:
    var first := cut.body.positions.size()
    cut.plate(p,axes,w,h,d,Cut.Shape.TABULAR,2)
    for i in range(first,cut.body.positions.size()):
        var k := i*4+3
        if cut.body.optical[k]==Cut.Face.TABLE:
            cut.body.optical[k] = Cut.Face.MIRROR

func _stack(p: Vector3, axes: Basis, w: float, h: float, d: float, count: int) -> void:
    var drift := axes.x*w*f(-0.26,0.26)+axes.y*h*f(-0.17,0.22)
    for i in count:
        var k := (i+0.5)/count
        var twist := axes.rotated(axes.z,f(-0.23,0.24)).rotated(axes.x,f(-0.12,0.13))
        var q := p+drift*k-axes.z*d*0.88*k
        var shrink := f(1.02,1.19)-0.25*k
        cut.plate(q,twist,w*shrink,h*shrink,d*f(0.21,0.65),Cut.Shape.TABULAR,2,0,0,0.91)

func _rubble(w: float, h: float, d: float) -> void:
    for side: float in [-1.0,1.0]:
        var corner := frame*Vector3(w*side*0.56,-h*0.69,d*0.09)
        var aim := frame.rotated(frame.y,side*f(0.36,0.73))
        var r := w*f(0.23,0.39)
        cut.plate(corner,aim,r,r*1.28,r*0.61,Cut.Shape.TABULAR,2)
        for i in rng.randi_range(16,29):
            var a := f(0,TAU)
            var across := aim.x*cos(a)+aim.y*sin(a)
            var point := corner+across*r*f(0.58,0.91)+aim.z*r*f(0.07,0.55)
            var size := r*f(0.23,0.94)
            var normal := (aim.z+across*f(-1.28,1.56)).normalized()
            var local := Cut.facing(normal,across).rotated(normal,f(-0.81,0.47))
            cut.plate(point,local,size*f(0.47,0.91),size,size*f(0.076,0.41),Cut.Shape.TABULAR,1)

# Inverse frame rows map a ray into a chipped, hexagonal prism. The
# dimensions belong to the absent blade, independent of the mirror size
# on screen. Group the long blades into twins, all rooted in one vein.
func _blade(p: Vector3, axes: Basis, w: float, h: float, d: float) -> void:
    ghosts.append(Vector4(p.x,p.y,p.z,f(0.0,1.0)))
    for row: Vector3 in [axes.x/w,axes.y/h,axes.z/d]:
        ghosts.append(Vector4(row.x,row.y,row.z,0))

func _vein(w: float, h: float, d: float) -> void:
    var reflected := (-Eye).bounce(frame.z)
    var centre := frame.z*d+reflected*f(0.47,0.68)
    var base := frame.rotated(frame.z,hand*f(-0.56,-0.01))
    var start := centre-base.y*h*f(0.55,0.77)-base.x*w*hand*0.13
    var cant := hand*f(-0.28,0.04)
    for i in 7:
        var k := (i+f(-0.19,0.19))/6.0
        var a := (k-0.5)*f(1.51,2.14)+cant
        var axis := (base.y*cos(a)+base.x*sin(a)).rotated(base.x,f(-0.24,0.26))
        var x := axis.cross(base.z).normalized().rotated(axis,hand*f(-0.82,0.68))
        var axes := Basis(x,axis,x.cross(axis))
        var width := w*f(0.14,0.32)
        var length := h*f(0.73,0.972)*(1.0-0.53*absf(2.0*k-1.0))
        var thick := width*f(0.141,0.29)
        var p := start+axis*length*0.91+base.z*f(-0.18,0.22)
        p += base.x*(k-0.5)*w*0.31
        _blade(p,axes,width,length,thick)
        var twin := axes.rotated(axis,f(-0.46,0.41)).rotated(axes.z,f(-0.12,0.19))
        var q := p+x*width*f(-0.81,0.71)-axis*length*f(0.08,0.36)-axes.z*thick
        _blade(q,twin,width*0.61,length*f(0.48,0.79),thick*0.58)

func bind(mat: ShaderMaterial) -> void:
    mat.shader = program
    mat.set_shader_parameter("vein",ghosts)
    mat.set_shader_parameter("midplane",frame.z)
