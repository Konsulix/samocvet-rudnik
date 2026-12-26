## A ring interrupted in mid-collapse. The isolated mass has no armature.
## Large overlapping leaves break up along the orbit into smaller splinters.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Kernel := preload("res://scripts/astra/hematite_kidney.gd")
var cut: Cut
var rng := RandomNumberGenerator.new()
var sd: int
var basis := Basis.IDENTITY
var s := 1.0
var skew := 1.0
var start := 0.0
var span := TAU
var phase := 0.0
var focus := Vector3.ZERO
var core_radius := 0.21
var offset := Vector3.ZERO

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func _init(seed_v: int, shape: Cut) -> void:
    cut = shape
    sd = seed_v
    rng.seed = seed_v ^ 0x618f29d1
    s = cut.roll.hand
    var axis := Vector3(f(-0.31,0.28),f(0.014,0.48),1.0).normalized()
    basis = Cut.facing(axis).rotated(axis,f(-0.79,0.72))
    skew = f(0.84,1.04)
    start = f(0.44,2.4)
    span = f(4.83,5.67)
    phase = f(0.0,TAU)
    core_radius = f(0.172,0.231)
    offset = basis*Vector3(f(-0.051,0.046),f(-0.029,0.054),f(-0.047,0.11))

func _arc(a: float) -> Vector3:
    var r := 0.778+0.046*sin(3*a+phase)+0.029*sin(5*a+phase*3.0)
    return basis*Vector3(cos(a)*r,sin(a)*r*skew,0.091*sin(a*2.0+phase)+0.056*cos(4.0*a))

func grow() -> void:
    var lead := rng.randi_range(13,19)
    for i in lead:
        var t := (i+f(-0.19,0.19))/(lead-1.0)
        var a := start+s*(t-0.5)*span+PI
        var heft := pow(maxf(0.0,sin(PI*t)),0.62)
        var pulse := 0.84+0.16*sin(3*a+phase)
        var h := f(0.254,0.435)*(0.42+0.57*heft)*pulse
        var w := f(0.184,0.327)*(0.53+0.56*heft)
        var d := w*f(0.125,0.36)
        var axes := _tangent(a,f(0.24,0.64),f(-0.38,0.31),f(-0.81,0.85))
        var radial := basis*Vector3(cos(a),sin(a),0)
        var p := _arc(a)+radial*f(-0.063,0.084)
        var film := f(0.47,0.98) if cut.roll.peacock else 0.0
        var red := f(0.7,1.0) if cut.roll.sanguine and t>0.57 and t<0.92 else 0.0
        _leaf(p,axes,radial,w,h,d,2,red,film)
        for j in rng.randi_range(2,5):
            var q := p+radial*w*f(-0.71,0.72)+basis.z*f(-0.12,0.149)+axes.y*h*f(-0.5,0.57)
            var twist := axes.rotated(radial,f(-0.48,0.42)).rotated(axes.y,f(-0.48,0.39))
            _leaf(q,twist,radial,w*f(0.32,0.89),h*f(0.48,1.12),d*f(0.23,0.82),1,red,film)
        if i%3==1:
            var delta := f(0.09,0.18)
            for k in rng.randi_range(3,8):
                var q := _arc(a+delta)+radial*f(-0.16,0.14)+basis.z*f(0.07,0.22)
                var twist := _tangent(a+delta,f(-0.26,1.39),f(-0.25,0.61),f(-1.28,1.27))
                var r := f(0.052,0.157)
                _leaf(q,twist,radial,r*f(0.26,0.73),r,r*f(0.12,0.24),0,red,film)
    # A spray of long blades breaks the outside of the orbit on one flank.
    var crown := start+PI+s*f(-1.04,0.86)
    var side := basis*Vector3(cos(crown),sin(crown),0)
    for i in rng.randi_range(5,9):
        var a := crown+f(-0.33,0.26)
        var frame := _tangent(a,f(0.68,1.12),f(-0.28,0.32),f(-1.23,0.82))
        var h := f(0.25,0.49)
        var p := _arc(a)+side*f(0.02,0.23)+basis.z*f(-0.13,0.095)
        _leaf(p,frame,side,h*f(0.2,0.39),h,h*f(0.04,0.092),1,0.0,
                f(0.7,1.0) if cut.roll.peacock else 0.0)
    for i in rng.randi_range(11,19):
        var u := f(-0.61,0.63)
        var a := start+u*(TAU-span)
        var radial := basis*Vector3(cos(a),sin(a),0)
        var h := f(0.023,0.109)*(0.48+absf(u)*1.65)
        var q := _arc(a)+radial*f(-0.1,0.091)+basis.z*f(-0.1,0.108)
        var twist := _tangent(a,f(-0.32,0.74),f(-0.66,0.67),f(-1.21,1.21))
        _leaf(q,twist,radial,h*f(0.37,0.81),h,h*f(0.13,0.36),0,0.0,0.0)
    _heart()

func _tangent(a: float, reach: float, pitch: float, roll: float) -> Basis:
    var tangent := basis*Vector3(-s*sin(a),s*cos(a),0)
    var along := tangent.rotated(basis.z,-s*reach)
    var up := along*cos(pitch)+basis.z*sin(pitch)
    var x := along.cross(basis.z).rotated(up,roll)
    return Basis(x,up,x.cross(up))

func _leaf(p: Vector3, axes: Basis, radial: Vector3, width: float, length: float,
        thickness: float, detail: int, red: float, film: float) -> void:
    # Maintain a clear gap around the centre without making a circular cut.
    var proj := 0.84*absf(axes.x.dot(radial))*width+0.89*absf(axes.y.dot(radial))*length
    proj += absf(axes.z.dot(radial))*thickness
    p += radial*maxf(0.0,0.183+core_radius+proj-(p-offset).dot(radial))
    var kind := Cut.Shape.LANCE if length > width*1.41 else Cut.Shape.PETAL
    cut.plate(p,axes,width,length,thickness*(0.46 if red>0.0 else 1.0),kind,detail,red,film)

func _heart() -> void:
    var r := core_radius
    var kernel := Kernel.new(sd,cut)
    var vein := basis.x.rotated(basis.z,s*f(-0.93,-0.42))
    var up := basis.z.cross(vein).rotated(vein,f(-0.09,0.11))
    var toward := vein.cross(up)
    var cleft := Basis(vein,-toward,up)
    kernel.nodule(offset,cleft,Vector3(1.09,0.93,0.96)*r,72,1.0,0.0,1.08,0.0,true)
    # A few broken lamellae escape from just one end of the fissure.
    for i in rng.randi_range(5,9):
        var a := f(0.49,1.82)*s
        var radial := toward*cos(a)+vein*sin(a)
        var x := up.cross(radial)
        var frame := Basis(x,radial,x.cross(radial)).rotated(x,f(-0.95,0.16))
        var q := offset+r*(radial*f(0.64,0.83)-up*f(0.03,0.29))
        var w := r*f(0.18,0.34)
        cut.plate(q,frame,w,r*f(0.26,0.5),w*f(0.09,0.29),Cut.Shape.PETAL,1,
                f(0.43,0.91) if i%3!=0 else 0.0)
    focus = offset+(toward*0.83+up*0.42)*r
