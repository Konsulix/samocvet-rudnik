## Acicular growth. Each sheaf has its own opening angle, tilt and
## hierarchy of long splitting lances and hair-fine late needles.
extends RefCounted

const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Bed := preload("res://scripts/astra/aragonite_bed.gd")

var rng := RandomNumberGenerator.new()
var growth: Prism
var bed: Bed
var hand: float
var main := Vector3.ZERO
var oxide := Vector3.ZERO
var last_band := 0.0
var heart := Vector3.ZERO
var needle := Vector3.UP
var arc := Vector3.RIGHT

func _init(sd: int, spines: Prism, host: Bed, sense: float) -> void:
    rng.seed = sd ^ 0x5ca9220
    growth=spines
    bed=host
    hand=sense

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func sheaf(p: Vector3,d: Vector3,h: float,r: float,count: int,spread: float,age: float) -> void:
    var twist := _r(0.0,TAU)
    var frame := Prism.basis(d,twist)
    var broad := h/r<20.0
    growth.grow(p,d,h,r,twist,Prism.LANCE if broad else Prism.HAIR,age,_r(0.43,0.83))
    last_band=growth.oxide_level()*growth.reach/h
    for j in count:
        var a := j*2.39+_r(-0.15,0.19)
        var v := frame.x*cos(a)+frame.z*sin(a)
        var fan := _r(0.31,1.21)
        var dir := (d+v*spread*fan).normalized()
        var start := p+v*r*_r(0.19,0.68)+d*h*_r(0.032,0.17)
        var size := h*_r(0.54,0.98)*(1.08-0.17*fan)
        var width := r*_r(0.16,0.59)
        var style := Prism.LANCE if width>0.029 and j%3!=1 else Prism.HAIR
        growth.grow(start,dir,size,width,twist+_r(-0.42,0.36),style,minf(1,age+0.27))
    if r<0.042: return
    var burst := _r(-0.036,0.11)
    for i in rng.randi_range(2,7):
        var a := twist+i*2.39
        var v := frame.x*cos(a)+frame.z*sin(a)
        var dir := (d+v*spread*_r(0.44,0.97)).normalized()
        var start := p+v*r*0.53+d*h*_r(0.0,0.16)
        var reach := h*(_r(0.65,0.97)+burst)
        growth.grow(start,dir,reach,r*_r(0.061,0.17),a,Prism.HAIR,0.84)

# The broadest shafts run along the broken leading arc. The second row
# opens backwards rather than sitting in the same picture plane.
func fan() -> void:
    var frame := bed.frame
    var pos := bed.seat(_r(-0.37,-0.05)*hand,_r(-0.18,0.02),0.44)
    var hinge := frame.transposed()*pos
    var main_length := _r(1.47,1.96)
    var tilt := _r(0.09,0.43)
    var angle := _r(0.86,1.22)
    var sway := _r(-0.44,0.26)
    var side := _r(-0.34,0.32)
    var cnt := rng.randi_range(11,17)
    var best := 0.0
    var pin := 0.0
    var scale_v := _r(0.047,0.074)
    for rank in 2:
        for i in cnt:
            var u := (i+_r(-0.29,0.27))/(cnt-1)*2.0-1.0
            var a := (tilt+angle*u+rank*0.038)*0.94
            var az := sway+side*u+_r(-0.14,0.11)-rank*_r(0.32,0.67)
            var v := Vector3(hand*sin(a),cos(a),az)
            var axis := frame*v.normalized()
            var reach := main_length*(1.0-0.31*u*u)*_r(0.83,1.17)
            if rank==1: reach*=_r(0.61,0.96)
            var at := hinge+Vector3(0.10*u*hand,0,rank*-0.083+_r(-0.038,0.044))
            var site := bed.seat(at.x/bed.dim.x,at.z/bed.dim.z)
            var start := site-frame.y*0.084
            if axis.dot(frame.y)<0.31: axis=bed.emerging(site,axis,reach)
            var r := reach*scale_v*_r(0.71,1.12)
            var count := rng.randi_range(6,14) if rank==0 else rng.randi_range(4,8)
            sheaf(start,axis,reach,r,count,_r(0.071,0.151),rank*0.3)
            if rank==0 and reach>best:
                best=reach
                main=start+axis*reach*0.96
                needle=axis
                oxide=start+axis*reach*last_band
            if rank==0 and u< -0.11 and reach*(1.0+axis.z)>pin:
                pin=reach*(1.0+axis.z)
                heart=start+axis*reach*0.37
                arc=axis
        cnt-=rng.randi_range(3,5)
    # A small head growing across the front of the main spray, and
    # another on the far shoulder. A third, lower, spill over the lip.
    var a := _r(0.36,0.63)
    bouquet(bed.seat(hand*a,0.16,0.29),Vector3(hand*_r(0.35,0.79),1,0.35),
            main_length*_r(0.37,0.62),rng.randi_range(14,26),_r(0.67,1.11))
    bouquet(bed.seat(-hand*0.53,0.21,0.16),Vector3(-hand*0.79,0.7,0.13),
            main_length*_r(0.19,0.42),rng.randi_range(9,17),0.83)
    bouquet(bed.seat(hand*_r(-0.23,0.21),_r(0.12,0.41),0.19),Vector3(-hand*0.21,0.39,0.93),
            main_length*_r(0.16,0.38),rng.randi_range(13,23),0.98)

func bouquet(site: Vector3,d: Vector3,h: float,count: int,spread: float) -> void:
    var frame := Prism.basis(bed.frame*d,0)
    var p := site-bed.frame.y*minf(0.038,0.064*h)
    for i in count:
        var a := i*2.399+_r(-0.29,0.33)
        var fan_v := sqrt((i+0.5)/count)*spread
        var v := frame.x*cos(a)+frame.z*sin(a)
        var axis := (frame.y*cos(fan_v)+v*sin(fan_v)).normalized()
        var reach := h*_r(0.54,1.17)
        var r := h*_r(0.046,0.092)
        var dir := bed.emerging(site,axis,reach)
        sheaf(p,dir,reach,r,rng.randi_range(3,7),_r(0.067,0.17),0.47)
