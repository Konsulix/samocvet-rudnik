## In this habit a field line itself becomes a growth axis. Integrate
## the field of two poles on the rock, then let the short c axes of the
## plates follow its direction, right round to the opposite pole.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")

var cut: Cut
var rng := RandomNumberGenerator.new()
var pole := Vector2.ZERO
var origin := Vector3.ZERO
var axis := Vector3.RIGHT
var hand := 1.0

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    rng.seed = sd ^ 0x28c940f6
    hand = cut.roll.hand

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow(bed: Host) -> Vector3:
    var offset := f(-0.15,0.17)
    var span := f(0.39,0.55)
    var run := Vector3(span,0.0,hand*f(0.07,0.23))
    var middle := Vector3(offset,bed.level+0.07,-0.063)
    var a := _pole(bed,middle-run,-1.0)
    var b := _pole(bed,middle+run,1.0)
    origin = (a+b)*0.5
    axis = (b-a).normalized()
    pole = Vector2(0.5*a.distance_to(b),0.0)
    var up := Vector3.UP.slide(axis).normalized()
    var height := f(1.22,1.49)
    var angle := f(-0.48,-0.09)
    var size := f(0.151,0.194)
    var main := up.rotated(axis,angle)
    _line(main,height,size,0.039,true,false)
    var middle_dir := up.rotated(axis,angle+f(0.49,0.72))
    var middle_h := height*f(0.68,0.79)
    _line(middle_dir,middle_h,size*0.61,0.029,false,cut.roll.sanguine)
    _whiskers(main.rotated(axis,-0.19),height*1.092,0.036)
    _whiskers(middle_dir.rotated(axis,0.17),middle_h*0.92,0.027)
    _whiskers(up.rotated(axis,angle-f(0.61,0.84)),height*f(0.56,0.74),0.047)
    _whiskers(up.rotated(axis,f(0.57,0.97)),height*f(0.46,0.66),0.039)
    return origin+main*height+axis*hand*f(-0.18,0.31)

func _pole(bed: Host, aim: Vector3, side: float) -> Vector3:
    var seat := bed.seat(aim)
    var foot: Vector3 = seat[0]
    var normal: Vector3 = seat[1]
    var up := (Vector3.UP+normal*0.26+Vector3.RIGHT*side*0.26).normalized()
    var pivot := foot+up*f(0.109,0.193)
    var facing := Vector3(f(-0.66,0.54),f(0.27,0.82),1)
    var frame := Cut.facing(facing,up).rotated(facing.normalized(),side*f(-0.55,0.01))
    var r := f(0.194,0.266)
    var tint := f(0.39,0.78) if cut.roll.peacock else 0.0
    cut.plate(foot.lerp(pivot,0.53),frame,r,r*1.14,r*0.63,Cut.Shape.TABULAR,2,0,tint)
    for i in rng.randi_range(10,15):
        var a := f(0.0,TAU)
        var radial := Vector3(cos(a),0,sin(a))
        var lift := (up+radial*f(0.63,2.4)).normalized()
        var x := lift.cross(radial).normalized().rotated(lift,f(-0.63,0.51))
        var axes := Basis(x,lift,x.cross(lift))
        var h := f(0.126,0.29)
        var w := h*f(0.43,0.93)
        var p := pivot+lift*h*f(0.25,0.72)-up*f(0.043,0.159)
        cut.plate(p,axes,w,h,w*f(0.17,0.43),Cut.Shape.LANCE,1,0,tint*0.75)
    return pivot

func _direction(p: Vector2) -> Vector2:
    var a := p+pole
    var b := p-pole
    return (a.normalized()/a.length_squared()-b.normalized()/b.length_squared()).normalized()

# Trace from the apex towards one pole in the meridian plane. Both
# halves have equal field strength. Their actual crystals are independent.
func _profile(height: float, spacing: float) -> PackedVector2Array:
    var p := Vector2(0,height)
    var half := PackedVector2Array([p])
    while p.distance_to(pole)>spacing*1.32 and half.size()<96:
        var tangent := _direction(p+_direction(p)*(0.5*spacing))
        p += tangent*spacing
        half.append(p)
    half.append(pole)
    var trace := PackedVector2Array()
    for i in range(half.size()-1,0,-1):
        trace.append(Vector2(-half[i].x,half[i].y))
    trace.append_array(half)
    return trace

func _line(up: Vector3, height: float, size: float, spacing: float, large: bool, mica: bool) -> void:
    var path := _profile(height,spacing)
    var front := axis.cross(up)
    var phase := f(0,TAU)
    var crest := f(0.17,0.38) if hand<0 else f(0.62,0.83)
    var direction := hand*(1.0 if large else -1.0)
    var rake := direction*f(0.41,0.87)
    var twist := f(-0.61,0.62)
    for i in range(1,path.size()-1):
        var t := i/float(path.size()-1)
        var p := origin+axis*path[i].x+up*path[i].y
        var v := (path[i+1]-path[i-1]).normalized()
        var along := axis*v.x+up*v.y
        var radial := front.cross(along)
        var tilt := rake+0.23*sin(8.7*t+phase)+f(-0.12,0.12)
        var lean := 0.23*sin(12.1*t-phase)+f(-0.077,0.11)
        var z := along.rotated(radial,-tilt).rotated(front,lean)
        var angle := twist+0.36*cos(12.5*t+phase)+f(-0.23,0.24)
        var frame := Cut.facing(z,radial).rotated(z,angle)
        var vein := 1.0-smoothstep(0.026,0.23,absf(t-crest))
        var strength := smoothstep(0.07,0.48,absf(t-0.5))
        var r := size*(0.34+0.69*strength+0.13*cos(15.0*t+phase)+0.47*vein)*f(0.86,1.14)
        var w := r*f(0.77,1.27)
        var h := r*f(0.89,1.54)
        var d := spacing*f(0.56,0.72)
        var pigment := 1.0-smoothstep(0.11,0.38,absf(t-(0.5+0.13*hand)))
        var red := f(0.72,1.0)*pigment if mica else 0.0
        var tint := f(0.75,1.0)*(0.49+0.5*vein+0.19*strength) if cut.roll.peacock and not mica else 0.0
        var detail := 1 if (large and i%2==0) or i%5==0 else 0
        var point := p+frame.y*f(-0.21,0.27)*r
        cut.plate(point,frame,w,h,d,Cut.Shape.TABULAR,detail,red,tint)
        if rng.randf()<0.24+0.66*strength:
            var corner := frame.x*f(-0.51,0.51)+frame.y*f(0.36,0.79)
            var outer := point+corner*r
            var twin := frame.rotated(frame.x,f(-0.28,0.29)).rotated(frame.y,f(-0.16,0.17))
            cut.plate(outer,twin,w*0.34,h*f(0.67,1.18),d*0.46,Cut.Shape.LANCE,0,red,tint,0.87)

# Where the flux is weaker only thin, lengthwise splinters accrete.
func _whiskers(up: Vector3, height: float, size: float) -> void:
    var path := _profile(height,0.063)
    var front := axis.cross(up)
    var phase := f(0.0,TAU)
    for i in range(1,path.size()-1):
        var t := i/float(path.size()-1)
        var p := origin+axis*path[i].x+up*path[i].y
        var v := (path[i+1]-path[i-1]).normalized()
        var along := axis*v.x+up*v.y
        var radial := front.cross(along)
        if t>0.5: along = -along
        var rise := 0.26*sin(11*t+phase)+f(-0.17,0.22)
        var x := radial.rotated(along,0.68*cos(12*t+phase)+f(-0.62,0.54))
        var frame := Basis(x,along,x.cross(along)).rotated(x,rise)
        var w := size*f(0.64,1.13)*(0.68+0.73*absf(2.0*t-1.0))
        var tint := f(0.26,0.69) if cut.roll.peacock else 0.0
        cut.plate(p,frame,w,f(0.073,0.119),maxf(0.014,w*0.47),Cut.Shape.LANCE,0,0,tint)
