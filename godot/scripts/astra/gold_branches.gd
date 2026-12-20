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
var pit := Vector3.INF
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
    var bend := _f(-0.15,0.18)
    var bow := _f(-0.11,0.13)
    var kink := _f(-0.22,0.22)
    var elbow := _f(0.39,0.77)
    var lean := _f(-0.47,0.47)
    var breadth := _f(0.8,1.15)
    var end := _f(0.19,0.74)
    for i in count+1:
        var t := i/float(count)
        var s := t*t*length_v
        var q := p+y*t*length_v+(x*bend+z*bow)*s
        q += x*kink*maxf(0.0,t-elbow)*length_v
        if i>0:
            q += (x*_f(-0.14,0.14)+z*_f(-0.15,0.15))*radius
        path.append(q)
        radii.append(radius*_f(0.81,1.22)*lerpf(1.09,end,t*t))
    smith.sweep(path,radii,z,_f(0.37,0.71),_f(-0.52,0.52),wear,7,0.26)
    # The thinner branches can carry a row of flattened crystals sharing
    # one lattice direction. Shorten alternate ranks on one side of the rib.
    var sign_v := -1.0 if rng.randf()<0.5 else 1.0
    var spacing := 2 if order>0 else rng.randi_range(2,3)
    var skew := _f(0.29,0.91)
    var skip := rng.randi_range(0,4)
    for i in range(1,count+1,spacing):
        var t := i/float(count)
        var r := radii[i]*_f(0.74,1.39)
        var dir := y.rotated(z,sign_v*skew+_f(-0.16,0.16))
        var local := _basis(dir,z.rotated(y,_f(-0.32,0.32)))
        var center := path[i]-sign_v*x*r*_f(0.23,0.47)
        if i%5==skip:
            smith.clot(center,local,Vector3(0.83,1.38,0.72)*r,wear+0.21,0.81)
        else:
            smith.bud(center,local,Vector3(_f(0.78,1.37),_f(1.14,2.24),_f(0.41,0.73))*r,wear)
        if order<=0 or t>0.94 or i==1 or (i%5==skip and rng.randf()<0.46):
            sign_v = -sign_v
            continue
        var branch := y.rotated(z,sign_v*angle+_f(-0.11,0.11))
        var spread := breadth*(1.0+sign_v*lean)
        var extent := length_v*(1.0-0.58*t)*_f(0.31,0.53)*spread
        if extent>0.136:
            var plane := z.rotated(y,_f(-0.45,0.52))
            branch = (branch+z*_f(-0.37,0.28)).normalized()
            var girth := clampf(r*_f(0.42,0.72),0.024,extent*0.24)
            _shaft(path[i],branch,plane,extent,girth,order-1)
        if rng.randf()<0.81: sign_v = -sign_v
    var r_tip := maxf(radii[-1],radius*0.41)
    var head := basis.rotated(z,_f(-0.93,0.94))
    if rng.randf()<0.48:
        smith.bud(path[-1],head,Vector3(1.1,1.65,0.79)*r_tip,wear)
    else:
        smith.clot(path[-1],head,Vector3(0.96,1.28,0.81)*r_tip,wear+0.26)
    if order==2:
        main = path[roundi(count*0.64)]
        tip = path[-1]

func feather() -> void:
    var base := _root(_f(-0.39,-0.17),_f(-0.22,0.05))
    var length_v := _f(1.39,1.96)
    var lean := _f(-0.12,0.83)
    var axis := Vector3(lean*hand,1.0,_f(-0.21,0.23)).normalized()
    smith.stem(base)
    _shaft(base-0.08*axis,axis,front,length_v,_f(0.081,0.147),2)
    var start := _root(_f(0.07,0.34),_f(-0.12,0.14))
    var sister := Vector3(hand*_f(-0.09,1.01),1.0,_f(-0.24,0.27)).normalized()
    smith.stem(start)
    _shaft(start,sister,front.rotated(Vector3.UP,0.51*hand),length_v*_f(0.48,0.84),_f(0.073,0.105),1)
    var fork := axis.rotated(front,angle*hand*_f(0.51,0.95))
    smith.stem(base)
    _shaft(base+axis*0.09,fork,front.rotated(Vector3.UP,-0.47*hand),length_v*_f(0.36,0.69),0.074,1)
    for i in rng.randi_range(2,4):
        var q := _root(_f(-0.44,0.48),_f(0.05,0.28))
        var y := Vector3(_f(-0.91,0.75),1.0,_f(0.12,0.79)).normalized()
        smith.stem(q)
        _shaft(q,y,front,_f(0.22,0.55),_f(0.041,0.075),1)

# Secondary filaments run beside a broader ribbon for part of its length.
# Some split into a returning loop, others rejoin the wire further along.
func _split(path: PackedVector3Array,radii: PackedFloat32Array,normal: Vector3,
        first: int,last: int,peel: float) -> void:
    var strand := PackedVector3Array()
    var widths := PackedFloat32Array()
    var turn := _f(0.0,TAU)
    var winding := _f(-2.7,2.7)
    var width := _f(0.18,0.43)
    var axis := normal
    var length_v := 0.0
    var end := mini(path.size()-2,last)
    for i in range(first,end+1):
        var t := (i-first)/float(end-first)
        var a := turn+winding*t
        var tangent := (path[i+1]-path[i-1]).normalized()
        axis = (axis-axis.dot(tangent)*tangent).normalized()
        var x := tangent.cross(axis)
        var dir := x*cos(a)+axis*sin(a)
        if i>first:
            length_v += path[i].distance_to(path[i-1])
        var spread := sin(PI*t)*peel
        var r := radii[i]
        var offset := r*(0.35+0.68*sin(PI*t))+spread
        var k := length_v*18.0
        strand.append(path[i]+dir*offset+tangent*(spread*0.54*sin(t*TAU)+0.04*r*sin(k)))
        widths.append(r*width*(0.96+0.21*sin(k+turn)))
    smith.sweep(strand,widths,normal,0.81,_f(-2.0,2.0),wear+0.05,7,0.11)

func _curl(p: Vector3,side: Vector3,up: Vector3,height: float,r: float,
        turn: float,flat: float,hero: bool) -> void:
    smith.stem(p)
    var normal := side.cross(up).normalized()
    var path := PackedVector3Array()
    var radii := PackedFloat32Array()
    var count := 106 if hero else 66
    var sweep := _f(0.345,0.446)
    var eccentric := _f(0.51,0.93)
    var pitch := _f(0.14,0.31)
    var wobble := _f(0.0,TAU)
    var tilt := _f(-0.49,0.36)
    var kinks := _f(0.052,0.155)
    var rise := _f(0.33,0.69)
    var rot := _f(0.8,1.3)
    var stop := _f(0.52,0.91)
    # From a returning spiral to a strongly stretched, ascending wire.
    # The amount of pull also governs the way it necks into fine gold.
    var pull := smoothstep(-0.88,0.98,sin(wobble*2.08+rot+angle))
    var reach := (0.50+0.50*cos(5.41*wobble))
    var flare := -0.46+0.99*reach
    r *= 0.94-0.18*pull
    for i in count+1:
        var t := i/float(count)
        var a := (turn+pull*(4.17-2.69*reach))*t+0.31*sin(TAU*t)
        var amp := 1.0-stop*t*t+0.103*sin(2.6*a+wobble)
        var x := amp*sin(a)*eccentric+tilt*sin(0.5*a)+kinks*sin(3.1*a+wobble)
        var y := 1.0-amp*cos(a)+rise*smoothstep(0.0,0.23,t)
        y += kinks*(0.63*sin(3.7*a)+0.36*sin(6.7*a+wobble))
        var z := pitch*sin(1.63*a+wobble)+0.14*sin(0.6*a)+0.38*t
        var throw_x := 0.17*sin(a*1.52-0.23)*sin(t*PI)+flare*t
        x = x*(1.0-0.38*pull)+throw_x*(0.45+0.94*pull)
        y = lerpf(y,t*(2.13+0.32*reach)+0.57*sin(a-0.92)+0.16,pull*0.81)
        var hook_tip := smoothstep(0.78,1.0,t)
        y -= pull*hook_tip*(0.25+0.38*reach)
        x += pull*hook_tip*0.49*sin(wobble+2.3)
        z += 0.26*pull*sin(1.11*a+rot)
        # A local bend breaks the regular winding and opens the silhouette.
        var hook := maxf(0.0,1.0-absf(t-0.34-reach*0.42)*5.31)
        x += 0.37*hook*sin(wobble+0.53)
        y += 0.16*hook*cos(wobble)
        var turn_v := side.rotated(up,(rot-0.64)*sin(a*0.82+wobble))
        var q := p+(turn_v*x+up*y+normal*z)*sweep*height
        q += up*_f(-0.042,0.042)*r+side*_f(-0.054,0.054)*r
        q = (p-up*r*0.42).lerp(q,smoothstep(0.0,0.12,t))
        path.append(q)
        var vein := 1.0+0.24*sin(wobble+12.0*t)+0.12*sin(44.0*t)
        var neck := 1.0-0.28*smoothstep(0.64,1.0,sin(19.2*t+3.83*wobble))
        radii.append(r*vein*neck*(1.11-0.46*t-0.44*pow(t,5)))
    smith.sweep(path,radii,normal,flat,_f(-4.3,4.3),wear+0.13,13,0.142)
    if hero:
        var peak := 0
        for i in path.size():
            if path[i].y>path[peak].y:
                peak = i
        tip = path[peak]
        main = path[mini(peak+9,count)]
    var hairs := rng.randi_range(4,7) if hero else rng.randi_range(1,3)
    for i in hairs:
        var first := rng.randi_range(3,count-18)
        var end := first+rng.randi_range(17,count>>1)
        var release := height*(_f(0.042,0.203) if i%2 else 0.003)
        _split(path,radii,normal,first,end,release)
    for i in rng.randi_range(9,20):
        var k := rng.randi_range(2,count-2)
        var basis := _basis((path[k+1]-path[k-1]).normalized(),normal)
        var point := path[k]+basis.x*radii[k]*_f(-0.93,0.93)
        var size := Vector3(0.74,1.55,0.81)*radii[k]*_f(0.66,1.12)
        if i%3==0:
            smith.bud(point,basis,size,0.46)
        else:
            smith.clot(point,basis,size,0.61)
    smith.clot(path[-1],_basis(up,normal),Vector3(0.43,0.59,0.48)*r,0.51)

    # Short curls unwind from the thickest ribbons. The origin remains
    # inside the parent wire even where its cross-section is very flat.
    if hero or r>0.053:
        _filaments(path,radii,normal,wobble,hero)

func _filaments(path: PackedVector3Array,radii: PackedFloat32Array,normal: Vector3,
        phase: float,hero: bool) -> void:
    var winds := RandomNumberGenerator.new()
    winds.seed = roundi(phase*130671.0)
    var total := winds.randi_range(2,4) if hero else 1
    for j in total:
        var k := winds.randi_range(13,path.size()-18)
        var r := radii[k]
        var tangent := (path[k+1]-path[k-1]).normalized()
        var branch := tangent.cross(normal).normalized()
        if branch.length_squared()<0.5: continue
        branch = branch.rotated(tangent,winds.randf_range(-1.06,1.15))
        if j%2==0: branch = -branch
        var forward := tangent.cross(branch)
        var size := clampf(r*winds.randf_range(1.43,2.34),0.073,0.217)
        var turn := winds.randf_range(3.57,7.48)
        var step := winds.randf_range(-0.88,1.22)
        var d := winds.randf_range(0.13,0.26)*r
        var points := PackedVector3Array()
        var widths := PackedFloat32Array()
        for i in 28:
            var t := i/27.0
            var a := turn*t
            var w := 1.0-t*t*0.68
            var u := 1.0-cos(a)*w+0.12*sin(2.6*a)
            var v := sin(a)*w+0.32*t+0.055*sin(3.2*a)
            var h := step*t-0.18*sin(1.5*a)
            points.append(path[k]+(branch*u+tangent*v+forward*h)*size)
            widths.append(maxf(0.005,d*(1.0-0.54*t)*winds.randf_range(0.84,1.17)))
        smith.sweep(points,widths,forward,0.74,step*2.7,wear,8,0.14)
        var last := (points[-1]-points[-2]).normalized()
        var s := Vector3(1.29,1.85,1.17)*widths[-1]
        smith.clot(points[-1],_basis(last,forward),s,wear+0.18)

func wire() -> void:
    var height := _f(1.55,1.97)
    var count := rng.randi_range(5,8)
    var lean := _f(-0.17,0.27)
    var main_y := Vector3(hand*lean,1.0,_f(-0.12,0.17)).normalized()
    var axis := main_y.cross(front).normalized()
    var base := _root(_f(-0.18,0.051),-0.14)
    _curl(base,axis*hand,main_y,height,_f(0.088,0.142),_f(5.43,9.96),_f(0.49,0.81),true)
    for i in count:
        var sign_v := -1.0 if i%2==0 else 1.0
        var x := _f(0.04,0.37)*sign_v
        var p := _root(x,_f(-0.21,0.22))
        var angle_v := _f(-0.11,0.55)*sign_v*hand
        var frame := Basis(Vector3.BACK,-angle_v)*Basis(Vector3.UP,_f(-1.06,1.06))
        var length_v := height*_f(0.65,0.92) if i<2 else height*_f(0.27,0.61)
        var radius := _f(0.055,0.082) if i<2 else _f(0.025,0.054)
        _curl(p,frame.x*sign_v*hand,frame.y,length_v,radius,_f(3.44,9.12),_f(0.45,0.92),false)

# One dominant crystal grows across a lower twin. The young crystals
# nucleate along the parent ridges. Avoid stacking parallel copies along Y.
func octahedra(hopper: bool) -> void:
    var foot := _root(_f(-0.33,0.014),_f(-0.19,0.033))
    var r := _f(0.55,0.72)
    var y := Vector3(hand*_f(0.13,0.68),1.0,_f(-0.25,0.32)).normalized()
    var axes := _basis(y,front).rotated(y,hand*_f(0.31,1.14))
    var scale_v := Vector3(1.0,_f(0.96,1.34),_f(0.81,1.14))*r
    var steps := rng.randi_range(2,5) if hopper else 0
    var height := _f(0.77,1.18)
    var high := foot+y*r*height
    var low := foot+0.27*r*y
    var twin := axes.rotated((axes.y+axes.z-axes.x).normalized(),_f(0.81,1.36))
    var orientation := axes.rotated(front,_f(-0.30,0.26))
    var first := smith.positions.size()
    smith.bud(high,orientation,scale_v,wear,steps)
    var joint := smith.positions.size()
    smith.bud(low,twin,scale_v*_f(0.77,1.04),wear+0.09,mini(steps,2))
    var last := smith.positions.size()
    var neck := low.lerp(high,0.5)
    smith.clot(neck,axes,Vector3(0.39,0.67,0.39)*r,0.61,0.76)
    # Irregular skirts of bladed and blocky twins stop short of the most
    # exposed triangular hopper. Several share one crystallographic plane.
    var wing := axes.x*(-hand)
    if absf(wing.z)>0.70: wing = axes.z*(-1.0 if axes.z.x*hand>0.0 else 1.0)
    var big := high+wing*r*0.52-y*r*_f(0.21,0.44)
    smith.bud(big,twin,scale_v*_f(0.51,0.76),wear,mini(steps,3))
    var roots := [low,neck,high,big]
    for i in rng.randi_range(10,17):
        var index := rng.randi_range(0,roots.size()-1)
        var q: Vector3 = roots[index]
        var frame := orientation if index==2 else twin
        var distance := r*(_f(0.47,0.79) if index==2 else _f(0.28,0.53))
        if index==1: distance *= 0.53
        var axis := frame.x if rng.randf()<0.5 else frame.z
        axis *= -1.0 if rng.randf()<0.5 else 1.0
        var pos := q+axis*distance
        var size := r*_f(0.15,0.37)
        var s := Vector3(_f(0.68,1.41),_f(0.81,1.68),_f(0.48,1.08))*size
        smith.bud(pos,frame.rotated(y,_f(-0.18,0.17)),s,wear+0.09,mini(steps,1))
        if i%2==0:
            smith.clot(pos-axis*size*0.34,axes,s*0.83,0.53,0.72)
    main = high.lerp(low,0.61)
    tip = high+orientation.y*scale_v.y*0.83
    if hopper: pit = high+orientation.y*scale_v.y*0.24
    var side := _root(_f(0.32,0.57),_f(0.03,0.13))
    var frame := axes.rotated(front,-hand*_f(0.46,0.99))
    var size := _f(0.48,0.71)*r
    var point := side+frame.y*size*0.31
    smith.bud(point,frame,Vector3(0.84,1.27,0.73)*size,wear,mini(steps,2))
    smith.bud(point+frame.y*size*0.48,twin,Vector3(0.51,0.48,0.69)*size,wear)
    # Smaller twins follow the actual ragged arrises. Leave the leading
    # hopper legible while roughening the contact and the lower shoulder.
    _ranks(first,joint,orientation,high,r,rng.randi_range(2,5))
    _ranks(joint,last,twin,low,r,rng.randi_range(4,8))

func _ranks(start: int,end: int,axes: Basis,center: Vector3,r: float,count: int) -> void:
    for i in count:
        var anchor := Vector3.ZERO
        var distance := -INF
        var side := axes.x if i%2==0 else axes.z
        var goal := center+side*r*_f(-0.74,0.74)+Vector3.BACK*r*0.45
        var direction := Vector3.UP
        for j in 17:
            var idx := rng.randi_range(start,end-1)
            var p := smith.positions[idx]
            var score := -p.distance_to(goal)+0.22*absf(smith.normals[idx].dot(side))
            if score>distance:
                distance = score
                anchor = p
                direction = smith.normals[idx]
        var s := r*_f(0.074,0.215)
        var q := axes.rotated(direction,_f(-0.21,0.24))
        var size := Vector3(1.0,_f(0.61,1.41),_f(0.66,1.25))*s
        smith.bud(anchor,q,size,wear)
        var shift := q.x if absf(q.x.dot(direction))<0.7 else q.y
        for j in rng.randi_range(2,5):
            var p := anchor+shift*s*_f(-0.47,0.47)
            smith.clot(p,q,size*_f(0.31,0.84),_f(0.29,0.52),0.86)

# Late growth starts on the actual outer flank of the parent crystal.
# Keep the middle of the main habit open, especially the hopper terraces.
func overgrowth(comb: bool) -> Vector3:
    var side := Vector3.RIGHT*(-hand if main.x*hand>0.15 else hand)
    var high := 0.0
    for i in range(0,smith.positions.size(),13):
        high = maxf(high,smith.positions[i].y)
    var target := high*(_f(0.39,0.64) if comb else _f(0.66,0.85))
    var best := -INF
    var joint := main
    for i in range(0,smith.positions.size(),11):
        var p := smith.positions[i]
        var score := p.dot(side)+0.59*p.z-1.42*absf(p.y-target)
        if score>best:
            best = score
            joint = p
            smith.stem_id = smith.coords[i].y
    var size := clampf(high*0.36,0.48,0.74)
    if comb:
        return _comb(joint,side,size)
    return _silk(joint,side,size)

# One broad fan of flattened, lanceolate twins. Keep their long edges
# nearly parallel within each pair, with shorter teeth in front.
func _comb(root: Vector3,side: Vector3,size: float) -> Vector3:
    var count := rng.randi_range(7,11)
    var fan := _f(0.79,1.68)
    var tilt := _f(0.43,1.23)
    var closest := root
    var longest := 0.0
    var normal := Vector3.BACK.rotated(Vector3.UP,_f(-0.25,0.25))
    for j in count:
        var t := (j+_f(-0.17,0.17))/(count-1.0)-0.5
        var a := tilt+fan*t
        var dir := (side*sin(a)+Vector3.UP*cos(a)+Vector3.BACK*_f(0.12,0.32)).normalized()
        var axes := _basis(dir,normal).rotated(dir,_f(-0.33,0.35))
        var length_v := size*(1.0-1.52*t*t)*_f(0.65,1.21)
        var w := size*_f(0.073,0.124)
        var center := root+dir*length_v*0.41
        smith.bud(center,axes,Vector3(w,length_v*0.59,w*0.47),_f(0.08,0.28))
        if length_v>longest:
            longest = length_v
            closest = center+dir*length_v*0.28
        for k in rng.randi_range(1,3):
            var h := length_v*_f(0.13,0.43)
            var seat := root+dir*h+axes.x*w*_f(-0.43,0.39)+axes.z*w*0.28
            smith.bud(seat,axes.rotated(axes.x,_f(0.04,0.29)),Vector3(w*0.63,h*1.15,w*0.42),0.32)
    return closest

# Fibrous gold. Neighbouring filaments share the same swept-back arc,
# but split into loose hooks as they descend beyond the supporting ledge.
func _silk(root: Vector3,side: Vector3,size: float) -> Vector3:
    var count := rng.randi_range(14,21)
    var reach := _f(0.52,0.89)
    var drop := _f(0.83,1.43)
    var twist := _f(0.084,0.186)
    var frequency := _f(10.0,17.0)
    var marker := root
    for j in count:
        var t := j/(count-1.0)
        var extent := size*_f(0.88,1.08)
        var spread := reach*(0.39+0.74*t)
        var end := _f(0.73,1.09)
        var depth := _f(0.18,0.52)
        var phase := _f(-PI,PI)
        var radius := _f(0.014,0.031)*size
        var path := PackedVector3Array()
        var widths := PackedFloat32Array()
        for i in 29:
            var u := end*i/28.0
            var bend := u*(2.3-1.38*u)
            var curl := smoothstep(0.11,0.89,u)*twist
            var a := frequency*u+phase
            var x := spread*bend+curl*sin(a)+0.029*sin(a*1.8)*u
            var y := (0.46+0.27*t)*sin(u*PI)-u*drop*(0.67+0.22*t)+curl*cos(a)
            var z := depth*bend+curl*cos(a+0.61)
            path.append(root+(side*x+Vector3.UP*y+Vector3.BACK*z)*extent)
            widths.append(radius*_f(0.87,1.14)*(1.12-0.58*u))
        smith.sweep(path,widths,Vector3.BACK,0.76,_f(-1.6,1.6),0.29,8,0.092)
        if j%3==0:
            smith.clot(path[-1],Basis.IDENTITY,Vector3(1.02,1.94,1.07)*radius,0.48)
        if j==roundi(0.63*count): marker = path[18]
    return marker
