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
    var height := f(1.19,1.46)
    var angle := f(-0.47,0.04)
    var size := f(0.128,0.175)
    var main := up.rotated(axis,angle)
    _line(main,height,size,0.052,true,false)
    _line(up.rotated(axis,angle+f(0.46,0.69)),height*f(0.736,0.85),size*0.68,0.041,false,cut.roll.sanguine)
    _line(up.rotated(axis,angle-f(0.53,0.84)),height*f(0.56,0.67),size*0.41,0.033,false,false)
    _line(up.rotated(axis,f(0.74,1.07)),height*f(0.46,0.66),size*0.38,0.031,false,false)
    return origin+main*height+axis*hand*f(-0.18,0.31)

func _pole(bed: Host, aim: Vector3, side: float) -> Vector3:
    var seat := bed.seat(aim)
    var foot: Vector3 = seat[0]
    var normal: Vector3 = seat[1]
    var up := (Vector3.UP+normal*0.26+Vector3.RIGHT*side*0.26).normalized()
    var pivot := foot+up*f(0.109,0.193)
    var facing := Vector3(f(-0.66,0.54),f(0.27,0.82),1)
    var frame := Cut.facing(facing,up).rotated(facing.normalized(),side*f(-0.55,0.01))
    var r := f(0.173,0.244)
    var tint := f(0.39,0.78) if cut.roll.peacock else 0.0
    cut.plate(foot.lerp(pivot,0.53),frame,r,r*1.14,r*0.63,Cut.Shape.TABULAR,2,0,tint)
    for i in rng.randi_range(10,15):
        var a := f(0.0,TAU)
        var radial := Vector3(cos(a),0,sin(a))
        var lift := (up+radial*f(0.63,2.4)).normalized()
        var x := lift.cross(radial).normalized().rotated(lift,f(-0.63,0.51))
        var axes := Basis(x,lift,x.cross(lift))
        var h := f(0.082,0.227)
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
    var crest := f(0.26,0.76)
    var direction := hand*(1.0 if large else -1.0)
    var rake := direction*f(0.26,0.67)
    var twist := f(-0.61,0.62)
    for i in range(1,path.size()-1):
        var t := i/float(path.size()-1)
        var p := origin+axis*path[i].x+up*path[i].y
        var v := (path[i+1]-path[i-1]).normalized()
        var along := axis*v.x+up*v.y
        var radial := front.cross(along)
        var tilt := rake+0.4*sin(8.7*t+phase)+f(-0.19,0.19)
        var lean := 0.23*sin(12.1*t-phase)+f(-0.11,0.16)
        var z := along.rotated(radial,-tilt).rotated(front,lean)
        var angle := twist+0.46*cos(14.5*t+phase)+f(-0.31,0.24)
        var frame := Cut.facing(z,radial).rotated(z,angle)
        var vein := 1.0-smoothstep(0.026,0.23,absf(t-crest))
        var r := size*(0.78+0.18*cos(15.0*t+phase)+0.43*vein)*f(0.79,1.2)
        var w := r*f(0.77,1.27)
        var h := r*f(0.84,1.32)
        var d := spacing*f(0.59,0.74)
        var red := f(0.78,1.0) if mica else 0.0
        var tint := f(0.72,1.0) if cut.roll.peacock and not mica else 0.0
        var detail := 1 if large or i%4==0 else 0
        var point := p+frame.y*f(-0.21,0.27)*r
        cut.plate(point,frame,w,h,d,Cut.Shape.TABULAR,detail,red,tint)
        if large or rng.randf()<0.29:
            var corner := frame.x*f(-0.68,0.71)+frame.y*f(0.52,0.95)
            var outer := point+corner*r
            var twin := frame.rotated(frame.x,f(-0.28,0.29)).rotated(frame.y,f(-0.16,0.17))
            cut.plate(outer,twin,w*0.41,h*f(0.38,0.73),d*0.41,Cut.Shape.SCALE,0,red,tint,0.87)
