## Crystalline growth above the fissure. The main tree and its smaller
## neighbours share an orientation, but not a plane, age or exact habit.
extends RefCounted

const Gold := preload("res://scripts/astra/gold_smith.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")

var smith: Gold
var bed: Lode
var rng := RandomNumberGenerator.new()
var hand: float
var main := Vector3.ZERO
var tip := Vector3.ZERO
var pit := Vector3.ZERO
var front := Vector3.BACK
var angle: float
var wear: float

func _init(seed_v: int, metal: Gold, rock: Lode, mirror: float) -> void:
    smith = metal
    bed = rock
    hand = mirror
    rng.seed = seed_v ^ 0x47ac335c
    front = Vector3(_f(-0.3,0.28),_f(-0.24,0.21),1.0).normalized()
    angle = _f(0.82,1.14)
    wear = _f(0.16,0.54)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _basis(up: Vector3, normal: Vector3) -> Basis:
    var x := up.cross(normal).normalized()
    return Basis(x,up,x.cross(up))

func _root(x: float,z := 0.0) -> Vector3:
    return bed.point(x*hand,z+bed.fault*x*hand)

func _shaft(p: Vector3,y: Vector3,z: Vector3,length_v: float,radius: float,order: int) -> void:
    var basis := _basis(y,z)
    var x := basis.x
    var path := PackedVector3Array()
    var radii := PackedFloat32Array()
    var count := maxi(5,roundi(length_v*17.0))
    var bend := _f(-0.10,0.12)
    var bow := _f(-0.11,0.13)
    for i in count+1:
        var t := i/float(count)
        var s := t*t*length_v
        var q := p+y*t*length_v+(x*bend+z*bow)*s
        path.append(q+(x*_f(-0.1,0.1)+z*_f(-0.15,0.15))*radius)
        radii.append(radius*_f(0.86,1.13)*(1.12-0.44*t-0.39*t*t*t))
    smith.sweep(path,radii,z,_f(0.42,0.79),_f(-0.4,0.4),wear,7,0.21)
    # Parallel, interrupted stacks make up a feather. The ends grow out
    # in the two preferred directions of a triangular lattice.
    var sign_v := -1.0 if rng.randf()<0.5 else 1.0
    var spacing := 2 if order>0 else rng.randi_range(2,3)
    for i in range(1,count+1,spacing):
        var t := i/float(count)
        var r := radii[i]*_f(0.9,1.47)
        var dir := y.rotated(z,sign_v*_f(0.32,0.65))
        var local := _basis(dir,z.rotated(y,_f(-0.27,0.27)))
        var center := path[i]-sign_v*x*r*_f(0.24,0.59)
        smith.bud(center,local,Vector3(_f(0.61,1.14),_f(1.13,1.97),_f(0.43,0.79))*r,wear)
        if order<=0 or t>0.89 or i==1:
            sign_v = -sign_v
            continue
        var branch := y.rotated(z,sign_v*angle+_f(-0.092,0.092))
        var extent := length_v*(1.0-0.66*t)*_f(0.31,0.61)
        if extent>0.124:
            var plane := z.rotated(y,_f(-0.48,0.52))
            branch = (branch+z*_f(-0.37,0.28)).normalized()
            var girth := clampf(r*_f(0.36,0.63),0.019,extent*0.26)
            _shaft(path[i],branch,plane,extent,girth,order-1)
        sign_v = -sign_v
    smith.bud(path[-1],basis,Vector3(0.68,1.21,0.53)*radius,wear)
    if order==2:
        main = path[roundi(count*0.66)]
        tip = path[-1]

func feather() -> void:
    var base := _root(_f(-0.39,-0.17),_f(-0.22,0.05))
    var length_v := _f(1.47,1.93)
    var lean := _f(0.11,0.61)
    var axis := Vector3(lean*hand,1.0,_f(-0.20,0.19)).normalized()
    _shaft(base-0.09*axis,axis,front,length_v,_f(0.092,0.148),2)
    var start := _root(_f(0.09,0.34),_f(-0.12,0.14))
    var sister := Vector3(hand*_f(0.39,1.13),1.0,_f(-0.14,0.21)).normalized()
    _shaft(start,sister,front.rotated(Vector3.UP,0.51*hand),length_v*_f(0.41,0.69),0.088,1)
    var fork := axis.rotated(front,angle*hand*_f(0.62,1.0))
    _shaft(base+axis*0.21,fork,front.rotated(Vector3.UP,-0.47*hand),length_v*_f(0.36,0.69),0.074,1)
    for i in rng.randi_range(2,4):
        var q := _root(_f(-0.44,0.48),_f(0.05,0.28))
        var y := Vector3(_f(-0.91,0.75),1.0,_f(0.12,0.79)).normalized()
        _shaft(q,y,front,_f(0.22,0.47),_f(0.041,0.075),1)

# Unequal, gradually opening curls. The two sides of the metal ribbon
# edge past each other at different depths rather than crossing in 2D.
func _curl(p: Vector3, side: Vector3, up: Vector3, height: float, r: float,
        turn: float, flat: float, hero: bool) -> void:
    var normal := side.cross(up).normalized()
    var path := PackedVector3Array()
    var radii := PackedFloat32Array()
    var count := 86 if hero else 53
    var sweep := _f(0.38,0.57)
    var eccentric := _f(0.59,0.96)
    var pitch := _f(0.14,0.32)
    var wobble := _f(0.0,TAU)
    var tilt := _f(-0.36,0.17)
    for i in count+1:
        var t := i/float(count)
        var a := lerpf(0.0,turn,t)+0.21*sin(TAU*t)
        var amp := 1.0-0.71*t*t+0.071*sin(3.1*a+wobble)
        var x := amp*sin(a)*eccentric+tilt*sin(0.5*a)+0.13*sin(2.4*a)
        var y := 1.0-amp*cos(a)+0.53*smoothstep(0.0,0.25,t)
        var z := pitch*sin(1.41*a+wobble)-pitch*sin(wobble)+0.42*t
        var q := p+(side*x+up*y+normal*z)*sweep*height
        q += up*_f(-0.036,0.036)*r + side*_f(-0.052,0.052)*r
        path.append(q)
        radii.append(r*(1.0+0.19*sin(wobble+12.0*t)+0.06*sin(33.0*t))*(1.17-0.42*t-0.54*pow(t,5)))
    smith.sweep(path,radii,normal,flat,_f(-3.2,3.2),wear+0.18,13,0.10)
    if hero:
        var peak := 0
        for i in path.size():
            if path[i].y>path[peak].y:
                peak = i
        tip = path[peak]
        main = path[mini(peak+9,count)]
    for i in rng.randi_range(3,8):
        var k := rng.randi_range(1,count-2)
        var basis := _basis((path[k+1]-path[k-1]).normalized(),normal)
        smith.bud(path[k],basis,Vector3(1.16,1.59,0.69)*radii[k],0.64)
    smith.bud(path[-1],_basis(up,normal),Vector3(0.44,0.61,0.38)*r,0.51)

func wire() -> void:
    var height := _f(1.54,1.86)
    var count := rng.randi_range(3,5)
    var lean := _f(-0.12,0.32)
    var main_y := Vector3(hand*lean,1.0,_f(-0.09,0.13)).normalized()
    var axis := main_y.cross(front).normalized()
    var base := _root(_f(-0.18,0.051),-0.14)
    _curl(base,axis*hand,main_y,height,_f(0.072,0.119),_f(4.64,8.52),_f(0.50,0.88),true)
    for i in count:
        var sign_v := -1.0 if i%2==0 else 1.0
        var x := _f(0.04,0.38)*sign_v
        var p := _root(x,_f(-0.14,0.22))
        var angle_v := _f(0.09,0.57)*sign_v*hand
        var frame := Basis(Vector3.BACK,-angle_v)*Basis(Vector3.UP,_f(-1.06,1.06))
        var length_v := height*_f(0.55,0.78) if i<2 else height*_f(0.22,0.47)
        _curl(p,frame.x*sign_v*hand,frame.y,length_v,_f(0.042,0.075),_f(3.81,7.68),_f(0.39,0.87),false)

func octahedra(hopper: bool) -> void:
    var base := _root(_f(-0.18,0.08),_f(-0.20,0.07))
    var r := _f(0.43,0.59)
    var y := Vector3(_f(0.09,0.52)*hand,1,_f(-0.26,0.15)).normalized()
    var axes := _basis(y,front).rotated(y,_f(0.27,0.98)*hand)
    var scales := Vector3(1.0,_f(0.88,1.38),_f(0.78,1.18))
    var tip_count := rng.randi_range(2,4)
    var steps := rng.randi_range(3,5) if hopper else 0
    var root := base+y*0.12
    var high := root
    for i in tip_count:
        var t := i/float(tip_count-1)
        var radius := r*(0.79+0.32*t)
        if i>0:
            high += y*(1.47*scales.y*r/(tip_count-1))
            high += axes.x*_f(-0.27,0.33)*r+axes.z*_f(-0.23,0.09)*r
        smith.bud(high,axes,scales*radius,wear,steps)
        for j in rng.randi_range(2,5):
            var side := axes.x if rng.randf()<0.5 else axes.z
            var point := high+side*radius*_f(0.49,0.88)*(-1 if j%2==0 else 1)
            var size := scales*radius*_f(0.26,0.62)
            smith.bud(point,axes.rotated(y,_f(-0.21,0.19)),size,wear,mini(steps,2))
    main = high
    tip = high+y*scales.y*r*0.97
    pit = high
    for i in 2:
        var q := _root(_f(0.26,0.53)*(-1 if i==0 else 1),_f(0.01,0.25))
        var axis := axes.rotated(front,_f(-0.7,0.7))
        var size := _f(0.42,0.73)*r
        smith.bud(q+axis.y*size*0.32,axis,scales*size,wear,mini(steps,2))
        smith.bud(q+axis.y*size*1.04+axis.x*size*0.24,axis,scales*size*0.7,wear,mini(steps,2))
