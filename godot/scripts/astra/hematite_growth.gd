## Centres and axes of tabular hematite. The row on the far side of the
## matrix always has its own pitch, even within a single epitaxial stack.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")

var cut: Cut
var stem: Cut
var plan: Roll
var rng := RandomNumberGenerator.new()
var hand: float
var main_position := Vector3.ZERO
var main_normal := Vector3.BACK
var bed_height := -0.39

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    plan = cut.roll
    stem = Cut.new(sd^0x127d7218,plan)
    stem.body = cut.body
    hand = plan.hand
    rng.seed = sd ^ 0x379466ce

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func iris(strength := 1.0) -> float:
    return strength*f(0.65,1.0) if plan.peacock else 0.0

func rose() -> void:
    var radius := f(0.71,0.89)
    var centre := Vector3(-hand*f(0.075,0.24),0.18,-0.063)
    var n := Vector3(hand*f(-0.25,0.12),f(0.34,0.81),1.0).normalized()
    var lateral := Vector3.RIGHT*hand
    _rosette(centre,n,radius,true)
    var satellite := centre+lateral*radius*f(0.81,1.04)+Vector3(0,-0.51,0.32)*radius
    _rosette(satellite,Vector3(hand*f(0.08,0.76),f(0.4,1.2),1.0).normalized(),radius*f(0.42,0.64),false)
    if rng.randf() < 0.69:
        var bud := centre+radius*(Vector3(0.0,-0.65,0.48)-lateral*f(0.08,0.59))
        _rosette(bud,Vector3(-hand*0.52,0.3,1).normalized(),radius*f(0.26,0.4),false)
    main_position = centre+n*radius*0.39
    main_normal = n
    bed_height = -0.37

func _rosette(centre: Vector3, n: Vector3, r: float, lead: bool) -> void:
    var base := Cut.facing(n)
    var offset := f(-PI,PI)
    var spiral := hand*f(0.24,0.51)
    var turn := f(0.23,0.43)*hand
    var cant := f(-0.17,0.15)
    var rows := 4 if lead else 3
    var outer := rng.randi_range(9,12) if lead else rng.randi_range(6,9)
    for row in rows:
        var k := float(row)/(rows-1)
        var pop := outer-roundi(k*(outer-4))+rng.randi_range(-1,1)
        var pigment := 1.0 if plan.sanguine and row == rows-2 else 0.0
        var max_r := lerpf(1.0,0.22,k)
        var length := lerpf(0.48,0.156,k)*r
        var cc := lerpf(0.55,0.114,k)*r
        var z := lerpf(-0.12,0.36,k)*r
        var slant := lerpf(0.32,1.16,k)
        if not lead: slant -= 0.13
        for i in pop:
            var a := offset+(i+f(-0.095,0.095))*TAU/pop
            var dir := base*Vector3(sin(a),cos(a),0)
            var across := dir.cross(n)
            var rad := dir.rotated(n,spiral*f(0.64,1.54))
            var inclination := slant+f(-0.16,0.17)+cant+0.1*sin(a*2.0+offset)
            var up := rad*cos(inclination)+n*sin(inclination)
            var x := rad.cross(n).rotated(up,turn+f(-0.14,0.17))
            var axes := Basis(x,up,x.cross(up))
            var p := centre+dir*cc*f(0.84,1.14)+n*(z+r*f(-0.059,0.047))+across*f(-0.029,0.029)*r
            var w := r*max_r*f(0.93,1.29)*sin(PI/pop)
            var h := length*f(0.79,1.16)
            var d := w*f(0.064,0.165)*(0.56 if pigment>0 else 1.0)
            var detail := (2 if row<2 else 1) if lead else 0
            var tarnish := iris(1.0-k*0.53)
            var red := pigment*f(0.61,1.0)
            cut.plate(p,axes,w,h,d,Cut.Shape.PETAL,detail,red,tarnish)
            if lead and row<3 and rng.randf()<0.63:
                var twin := axes.rotated(x,f(-0.1,0.13)).rotated(up,f(-0.07,0.07))
                var t := p-axes.z*d*f(1.1,1.8)+x*f(-0.18,0.18)*w+up*h*f(-0.07,0.14)
                cut.plate(t,twin,w*f(0.73,1.05),h*f(0.9,1.09),d*0.42,Cut.Shape.PETAL,1,red,tarnish,0.76)
        offset += hand*f(0.27,0.61)
    var pivot := centre+n*r*0.382
    var innermost := base.rotated(n,offset).rotated(base.x,f(-0.46,0.55))
    cut.plate(pivot,innermost,r*0.109,r*0.128,r*0.072,Cut.Shape.TABULAR,1,0.0,iris(0.52))
    # A short axial intergrowth is buried beneath the curled heart. It
    # crosses all the whorls even when a small side rose has only three.
    stem.plate(centre+n*r*0.119,base.rotated(n,offset),r*0.152,r*0.18,r*0.246,
            Cut.Shape.TABULAR,0,0.0,0.0,0.45)

func tables() -> void:
    var lean := -hand*f(0.17,0.67)
    var normal := Vector3(hand*f(-0.46,0.26),f(0.22,0.59),1.0).normalized()
    var frame := Cut.facing(normal).rotated(normal,lean)
    var p := Vector3(-hand*f(0.07,0.29),f(0.21,0.34),-0.053)
    var h := f(0.71,0.9)
    var w := h*f(0.67,1.02)
    var d := w*f(0.17,0.42)
    tablet(p,frame,w,h,d,4,0.0,iris())
    main_normal = normal
    main_position = p+normal*d+frame.y*0.25
    var secondary := Vector3(hand*f(0.33,0.59),f(-0.21,-0.073),f(0.071,0.33))
    var axis := Vector3(hand*f(0.07,0.93),f(0.17,0.84),1).normalized()
    var split := Cut.facing(axis).rotated(axis,hand*f(-1.22,-0.42))
    tablet(secondary,split,w*f(0.51,0.82),h*f(0.57,0.82),d*0.84,2,0.0,iris())
    bed_height = -0.47

func small_tables(bed: Host) -> void:
    for i in rng.randi_range(4,8):
        var aim := Vector3(hand*f(-0.61,0.55),f(-0.51,-0.36),f(0.19,0.43))
        var n := Vector3(f(-1.35,1.35),f(-0.31,1.02),1).normalized()
        var axes := Cut.facing(n).rotated(n,f(-1.54,1.54))
        var radius := f(0.135,0.33)
        var w := radius*f(0.56,0.97)
        var d := radius*f(0.16,0.42)*(0.29 if plan.sanguine else 1.0)
        var seat := bed.seat(aim)
        var p: Vector3 = seat[0]
        # Keep a point inside the basal plate on the actual broken rock.
        var towards: Vector3 = seat[1]
        var q := p+axes.y*radius*0.23*signf(towards.dot(axes.y))+axes.z*d*0.22
        tablet(q,axes,w,radius,d,1,
                f(0.81,1.0) if plan.sanguine else 0.0,iris(0.7))

func tablet(p: Vector3, axes: Basis, w: float, h: float, d: float,
        count: int, red: float, tarnish: float) -> void:
    var first := cut.body.positions.size()
    cut.plate(p,axes,w,h,d,Cut.Shape.TABULAR,2,red,tarnish)
    if count==4: _mirror_edge(first,p,axes,w,h,d,tarnish)
    var offset := axes.x*w*f(-0.27,0.27)+axes.y*h*f(-0.18,0.17)
    for i in count:
        var t := (i+1.0)/count
        var s := 1.09-0.38*t
        var rot := axes.rotated(axes.z,f(-0.133,0.133)).rotated(axes.x,f(-0.053,0.064))
        var q := p+offset*(0.6+t)+axes.z*d*(t-0.91)
        cut.plate(q,rot,w*s,h*s,d*f(0.14,0.47),Cut.Shape.TABULAR,1,red,tarnish,0.82)

# Small tabular twins track the damaged side of one large basal face.
# Locate the real surface here: the steep terminal bevel and the shallow
# growth steps are at different distances from the centre of the tablet.
func _mirror_edge(first: int, p: Vector3, axes: Basis, w: float, h: float,
        d: float, tarnish: float) -> void:
    var v := cut.body.positions
    var end := v.size()
    var turn := stem.f(-0.49,0.53)
    var side := -hand*stem.f(0.62,0.82)
    var offset := stem.f(-0.51,0.31)
    var size := stem.f(0.18,0.37)
    var group := stem.rng.randi_range(7,15)
    for i in group:
        var k := i/float(group)
        var t := 0.0 if i==0 else stem.f(-0.57,0.58)
        var x := side+t*turn+stem.f(-0.103,0.11)
        var y := offset+t
        var origin := p+axes.x*w*x+axes.y*h*y
        var surface := -INF
        for j in range(first,end,3):
            var hit: Variant = Geometry3D.segment_intersects_triangle(origin+axes.z*d*2.7,
                    origin-axes.z*d*2.7,v[j],v[j+1],v[j+2])
            if hit!=null: surface = maxf(surface,(hit-origin).dot(axes.z))
        if surface<0: continue
        var r := size*w*(1.0 if i==0 else stem.f(0.17,0.78)*(1.0-k*0.49))
        var angle := stem.f(-0.21,0.26)+turn*0.74
        var frame := axes.rotated(axes.z,angle).rotated(axes.y,hand*stem.f(0.071,0.43))
        var q := origin+axes.z*surface
        # A red generation can also emerge on the shoulder of the
        # mirror. Keep that mica clear of the deep overlap at its foot.
        var vein := 0.0
        if plan.sanguine and (i==0 or i%3!=0):
            vein = 0.97-0.18*k
            r *= 1.16
        var z := r*stem.f(0.074,0.209)*(0.43 if vein>0.0 else 1.0)
        stem.plate(q,frame,r,r*stem.f(0.93,1.54),z,Cut.Shape.TABULAR,1,vein,
                tarnish*stem.f(0.48,1.0),stem.f(0.76,1))
        if i==0:
            stem.plate(q+frame.z*z*1.17,frame.rotated(frame.x,0.053),r*0.83,r*0.91,
                    z*0.54,Cut.Shape.TABULAR,1,vein,tarnish,0.86)

func plume() -> void:
    var breadth := f(0.77,1.24)
    var apex := Vector3(-hand*f(0.05,0.33),-0.46,-0.09)
    var sweep := f(-0.41,0.26)*hand
    var axis := Vector3(hand*f(-0.31,0.2),f(-0.13,0.23),1).normalized()
    var fan := Cut.facing(axis)
    var height := f(1.29,1.71)
    var joint := apex+axis*0.137-Vector3.UP*0.068
    stem.plate(joint,fan.rotated(fan.x,-1.42),0.25,0.21,0.119,
            Cut.Shape.TABULAR,1,0.0,0.0,0.32)
    for i in 8:
        var q := joint+axis*stem.f(0.083,0.136)+fan.x*(i-3.5)*0.065
        var a := stem.f(-0.74,0.77)
        var frame := fan.rotated(fan.x,-0.51).rotated(fan.z,a)
        stem.plate(q,frame,stem.f(0.083,0.141),stem.f(0.127,0.204),
                stem.f(0.021,0.046),Cut.Shape.PETAL,1,0.0,0.0,0.51)
    for row in 3:
        var count := rng.randi_range(6,10)-row
        var level := [1.0,0.69,0.43][row] as float
        var root := apex+axis*row*0.16
        for i in count:
            var u := ((i+f(-0.31,0.31))/(count-1.0))*2-1.0
            var a := sweep+breadth*u
            var radial := fan*Vector3(sin(a),cos(a),0.0)
            var up := radial.rotated(radial.cross(axis),f(-0.24,0.22)+row*0.19)
            var across := up.cross(axis).normalized().rotated(up,hand*f(0.13,0.98)+u*0.42)
            var frame := Basis(across,up,across.cross(up))
            var h := 0.5*height*(1.0-0.36*u*u)*level*f(0.84,1.24)
            var w := h*f(0.16,0.36)
            var d := w*f(0.09,0.32)
            var p := root+up*h*f(0.74,0.94)+Vector3.RIGHT*u*0.17-Vector3.UP*row*0.021
            var red := f(0.8,1.0) if plan.sanguine and row==1 else 0.0
            if red > 0.0: d *= 0.45
            var tone := iris(1.0-row*0.11)
            cut.plate(p,frame,w,h,d,Cut.Shape.LANCE,2,red,tone)
            if i == count>>1 and row==0:
                main_position = p+up*h*0.7+frame.z*d
                main_normal = frame.z
            for j in rng.randi_range(1,3):
                var shift := f(-0.55,0.55)
                var twin := frame.rotated(frame.z,shift*0.19).rotated(up,f(-0.19,0.23))
                cut.plate(p+across*w*shift+frame.z*d*f(-1.1,1.2)-up*h*f(0.02,0.37),twin,
                        w*f(0.33,0.86),h*f(0.57,0.97),d*f(0.41,0.84),Cut.Shape.LANCE,1,red,tone,0.87)
    bed_height = -0.42
