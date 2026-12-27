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
var shear := 0.0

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
    shear = hand*f(0.076,0.24)
    var main := up.rotated(axis,angle)
    _line(main,height,size,0.039,true,false)
    var middle_dir := up.rotated(axis,angle+f(0.55,0.79))
    var middle_h := height*f(0.65,0.78)
    _line(middle_dir,middle_h,size*0.61,0.029,false,cut.roll.sanguine)
    _whiskers(main.rotated(axis,0.15),height*1.094,0.03)
    _whiskers(main.rotated(axis,-0.16),height*0.916,0.021)
    _whiskers(main.rotated(axis,-0.36),height*1.123,0.017)
    _whiskers(middle_dir.rotated(axis,0.14),middle_h*0.942,0.024)
    _whiskers(up.rotated(axis,angle-f(0.7,0.93)),height*f(0.44,0.59),0.036)
    _whiskers(up.rotated(axis,f(0.57,0.76)),height*f(0.46,0.61),0.03)
    return _site(Vector2(hand*f(-0.18,0.31),height),main)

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

# The upper part has slipped along the fault. All meridians share this
# displacement, which goes to zero at either point of attachment.
func _site(p: Vector2, up: Vector3) -> Vector3:
    return origin+axis*(p.x+shear*p.y*p.y)+up*p.y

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
        var p := _site(path[i],up)
        var a := _site(path[i-1],up)
        var b := _site(path[i+1],up)
        var along := (b-a).normalized()
        var radial := front.cross(along)
        var tilt := rake+0.23*sin(8.7*t+phase)+f(-0.12,0.12)
        var lean := 0.23*sin(12.1*t-phase)+f(-0.077,0.11)
        var z := along.rotated(radial,-tilt).rotated(front,lean)
        var angle := twist+0.36*cos(12.5*t+phase)+f(-0.23,0.24)
        var frame := Cut.facing(z,radial).rotated(z,angle)
        var vein := 1.0-smoothstep(0.026,0.23,absf(t-crest))
        var strength := smoothstep(0.04,0.46,absf(t-0.5))
        var r := size*(0.216+0.88*strength+0.078*cos(15.0*t+phase)+0.48*vein)*f(0.777,1.19)
        # Slipping a stack apart changes the distance between successive
        # nuclei. The bent basal planes must still overlap at the midpoint.
        var step := maxf(p.distance_to(a),p.distance_to(b))
        r = maxf(r,step*0.89)
        var w := r*f(0.77,1.27)
        var h := r*f(0.98,1.49)
        var d := step*f(0.56,0.72)
        var pigment := 1.0-smoothstep(0.11,0.38,absf(t-(0.5+0.13*hand)))
        var red := f(0.72,1.0)*pigment if mica else 0.0
        var tint := f(0.75,1.0)*(0.49+0.5*vein+0.19*strength) if cut.roll.peacock and not mica else 0.0
        var detail := 1 if large and strength>0.38 else 0
        var point := p+frame.y*f(-0.15,0.19)*r
        cut.plate(point,frame,w,h,d,Cut.Shape.TABULAR,detail,red,tint)
        if rng.randf()<0.24+0.66*strength:
            var corner := frame.x*f(-0.41,0.41)+frame.y*f(0.36,0.73)
            var outer := point+corner*r
            var twin := frame.rotated(frame.x,f(-0.28,0.29)).rotated(frame.y,f(-0.16,0.17))
            cut.plate(outer,twin,w*0.36,h*f(0.69,1.36),d*0.46,Cut.Shape.LANCE,0,red,tint,0.87)

# Where the flux is weaker only thin, lengthwise splinters accrete.
func _whiskers(up: Vector3, height: float, size: float) -> void:
    var path := _profile(height,0.049)
    var front := axis.cross(up)
    var phase := f(0.0,TAU)
    for i in range(1,path.size()-1):
        var t := i/float(path.size()-1)
        var p := _site(path[i],up)
        var a := _site(path[i-1],up)
        var b := _site(path[i+1],up)
        var along := (b-a).normalized()
        var radial := front.cross(along)
        if t>0.5: along = -along
        var rise := 0.13*sin(11*t+phase)+f(-0.102,0.166)
        var x := radial.rotated(along,0.68*cos(12*t+phase)+f(-0.62,0.54))
        var frame := Basis(x,along,x.cross(along)).rotated(x,rise)
        var w := size*f(0.67,1.22)*(0.58+1.23*absf(2.0*t-1.0))
        var tint := f(0.26,0.69) if cut.roll.peacock else 0.0
        var step := maxf(p.distance_to(a),p.distance_to(b))
        var thick := maxf(0.011+step*absf(rise)*0.41,w*0.43)
        cut.plate(p,frame,w,maxf(step,f(0.055,0.098)),thick,Cut.Shape.LANCE,0,0,tint)
