## A copper seam works its way along bone. In an open cleft it spreads as
## perforated leaf or as a branching tree. In the jaw it stays folded back
## on itself. All of these growths share the same metal and tarnish.
extends "res://scripts/astra/skull_mineral.gd"

const Copper := preload("res://scripts/astra/nativecu.gd")
const Ore := Copper.Ore
const Growth := Copper.Growth
const Leaf := Copper.Leaf

var metal: Ore
var growth: Growth
var leaf: Leaf
var slant: float

func _axes(y: Vector3, angle: float) -> Basis:
    var x := y.cross(VIEW).normalized()
    if x.length_squared()<0.5: x=y.cross(Vector3.UP).normalized()
    return Basis(x,y,x.cross(y).normalized()).rotated(y,angle)

# Use the actual little dendrite with its tiny, joined lamellae. Reorient
# the whole tree by its trunk so that both forks can follow their own bed.
func _tree(s: Site, axis: Vector3, height: float, turn: float) -> void:
    var sd := rng.randi()
    var branch := Ore.new(sd)
    var shoot := Growth.new(sd,branch,null,true)
    shoot.tree()
    # Open a second fan on either side of two real forks. Let the young
    # tips follow the plate of the trunk, separated against the sky.
    var stem: PackedVector3Array = shoot.fans.front()[0]
    shoot.fans.clear()
    var up := branch.tip.normalized()
    var right := up.cross(Vector3.BACK).normalized()
    var front := right.cross(up).normalized()
    for side: float in [-1,1]:
        var pivot := stem[2 if side==shoot.hand else 4]
        var heading := (up+right*side*f(0.57,0.94)).normalized()
        var bough := shoot._shoot(pivot,heading,front,f(0.64,1.02),f(0.045,0.067),6,0.26,1.0,false)
        for i in [2,3,5]:
            var dir := heading.rotated(front,side*(0.62 if i==3 else -0.81))
            shoot._shoot(bough[i],dir,front,f(0.21,0.39),0.024,3,0.52,1.0,false)
    shoot._fringe()
    var align := Basis(Quaternion(branch.tip.normalized(),Vector3.UP))
    var frame := _axes(axis,turn)*align
    var scale_v := (height+s.r*0.42)/maxf(0.82,branch.tip.length())
    branch.wear(g.integ,shoot.hand,true)
    var pose := Transform3D(frame.scaled(Vector3.ONE*scale_v),s.p-axis*s.r*0.42)
    metal.positions.append_array(pose*branch.positions)
    metal.normals.append_array(Transform3D(frame,Vector3.ZERO)*branch.normals)
    metal.tints.append_array(branch.tints)
    metal.coords.append_array(branch.coords)

func _sheet(p: Vector3, axis: Vector3, h: float, w: float, turn: float, steps: int) -> void:
    var first := metal.positions.size()
    leaf._blade(Vector3.ZERO,0,turn,h*1.17,w,steps)
    var frame := _axes(axis,0.0)
    for i in range(first,metal.positions.size()):
        metal.positions[i]=p+frame*metal.positions[i]
        metal.normals[i]=frame*metal.normals[i]

# A torn ribbon buried at both ends. The little loop above the fissure
# catches the grazing reflection where a sheet or wire joins the bone.
func _root(s: Site, r: float) -> void:
    var frame := s.frame()
    var path := PackedVector3Array()
    var sizes := PackedFloat32Array()
    var step := f(3.21,5.64)
    for j in 7:
        var t := j/6.0
        var dip := sin(t*PI)
        var a := step*t
        var q := Vector3(cos(a)*0.63,dip*f(0.61,1.08)-0.25,sin(a)*0.56)
        path.append(s.p+frame*q*r)
        sizes.append(r*f(0.33,0.56))
    metal.strand(path,sizes,frame.y,0.56,slant+1.86,5,0.61,0.11,0.49)

func _bridge(a: Site, b: Site) -> void:
    var gap := b.p-a.p
    if gap.length()>0.164 or gap.length()<0.012: return
    var r := minf(a.r,b.r)
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    for i in 5:
        var t := i*0.25
        var n := a.axis.lerp(b.axis,t)
        var side := gap.cross(n).normalized()
        var p := a.p+gap*t+n*(sin(PI*t)*0.31-0.09)*r
        path.append(p+side*r*f(-0.4,0.4))
        widths.append(r*f(0.28,0.54))
    metal.strand(path,widths,VIEW.normalized(),0.53,f(-1.5,2.1),6,0.59,0.12,0.24)

func _vault(s: Site) -> Vector3:
    var axis := s.axis
    var r := s.r
    var h := s.h
    var prime: bool = s==lead.form
    var turn := slant+f(-0.41,0.44)
    match g.form:
        "plume":
            if prime:
                axis=axis.slerp(Vector3.UP,0.34)
                h*=1.38
                _tree(s,axis,h,turn)
                _sheet(s.p,axis,h*0.42,r*0.86,turn-0.58,15)
            else:
                h*=0.69
                growth._shoot(s.p,axis,_axes(axis,turn).z,h,r*0.36,5,0.0,0.91,true)
        "seam":
            var tilt := _axes(axis,0.0)
            h*=1.39 if prime else f(0.67,1.18)
            if r>0.042:
                _sheet(s.p,axis,h,r*f(1.09,1.61),turn,27 if prime else 15)
            if prime or r<0.064:
                var shoot := (axis+tilt.x*f(-0.58,0.78)).normalized()
                growth._shoot(s.p,shoot,tilt.z,h*0.73,r*0.31,5,0.0,1.0,true)
        "twins":
            if h==lead.form.h:
                axis=axis.slerp(Vector3.UP,0.29)
                h*=1.21
                _tree(s,axis,h,turn*signf(axis.x))
                _sheet(s.p,axis,h*0.45,r,turn,16)
            else:
                _sheet(s.p,axis,h,r*1.09,turn,13)
        "halo":
            if prime:
                axis=axis.slerp(Vector3.UP,0.18)
                _tree(s,axis,h*1.20,turn)
            elif h>0.49*lead.form.h:
                _sheet(s.p,axis,h*1.12,r*1.36,turn,21)
            else:
                growth._shoot(s.p,axis,_axes(axis,turn).z,h,r*0.47,4,0.0,1.0,false)
    _root(s,r*1.17)
    return s.p+axis*h*0.70

func _socket(s: Site) -> Vector3:
    var r := s.r
    var z := (s.axis+VIEW*0.34).normalized()
    var frame := Basis(Quaternion(Vector3.BACK,z))*Basis(Vector3.BACK,s.spin)
    var path := PackedVector3Array([s.p-s.axis*r*0.47,s.p])
    var sizes := PackedFloat32Array([r*0.71,r*0.62])
    var delta := s.focus-s.p
    path.append(s.p+delta*0.58+frame.x*r*0.24)
    sizes.append(r*0.48)
    # A bent sheet bridges the gap between the wall and the first winding.
    var stem := delta.normalized() if delta.length()>0.012 else s.axis
    _sheet(s.p,stem,delta.length()+r*0.73,r*0.91,s.spin,15)
    var phase := f(0.0,TAU)
    var turns := f(8.7,13.6)*growth.hand
    for j in 47:
        var t := j/46.0
        var a := phase+t*turns
        var reach := (0.37+t*0.84)*(1.0+0.15*sin(a*3.1)+f(-0.06,0.06))
        var q := Vector3(cos(a)*reach,sin(a)*reach,0.21*sin(a*1.68)+0.58-t*0.77)
        path.append(s.focus+frame*q*r)
        sizes.append(r*(0.36-0.18*t)*f(0.87,1.24))
    metal.strand(path,sizes,frame.z,0.61,turns*0.42,11,0.38,0.08,0.88)
    return s.focus+z*r*0.41

func _fang(s: Site) -> Vector3:
    var frame := _axes(s.axis,f(-0.69,0.78))
    var r := s.r*(0.83 if s.region=="tooth" else 0.95)
    var h := s.h*f(0.72,1.01)
    if s.broken: h*=0.41
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    var bend := f(-0.58,0.58)
    var phase := f(0,TAU)
    var tip := f(0.14,0.32) if s.region=="maw" else f(0.49,0.79)
    if s.broken: tip=0.73
    for j in 13:
        var t := j/12.0
        var x := r*(0.094*sin(t*8.15+phase)+bend*t*t)
        var z := r*(0.27*sin(t*3.91)+0.15*sin(t*7.26+phase))
        path.append(s.p+frame*Vector3(x,lerpf(-r*0.72,h,t),z))
        widths.append(r*lerpf(1.19,tip,t*t)*f(0.94,1.09))
    metal.strand(path,widths,frame.z,0.68,f(-2.01,1.93),12,f(0.23,0.49),0.14,0.96)
    if s.region=="maw":
        growth._shoot(path[2],frame.y.rotated(frame.z,bend),frame.z,h*0.67,r*0.38,4,0.1,1.0,true)
    return path[8]

func draw(root: Node3D, sites: Array[Site]) -> float:
    var variety: String = Copper._roll(seed_v).variety
    root.set_meta("palette",variety if not variety.is_empty() else "copper")
    metal=Ore.new(seed_v)
    growth=Growth.new(seed_v,metal,null,true)
    leaf=Leaf.new(seed_v,growth)
    slant=f(-0.56,0.56)
    var last: Site
    for s in sites:
        var first := metal.positions.size()
        var target := s.p
        if not s.main:
            _root(s,s.r*f(1.03,1.41))
            continue
        if last and last.region==s.region and s.region in ["joint","vault","bill"]: _bridge(last,s)
        last=s
        if s.region=="vault":
            target=_vault(s)
        elif s.focus!=Vector3.ZERO:
            target=_socket(s)
        elif s.region in ["tooth","maw"]:
            target=_fang(s)
        else:
            _root(s,s.r)
            var h := s.h*(0.56 if s.region=="eye" else 0.82)
            var frame := _axes(s.axis,s.spin)
            growth._shoot(s.p,s.axis,frame.z,h,s.r*0.36,3,0.0,1.0,true)
            target=s.p+s.axis*h*0.63
        s.pin(metal,first,target)
    metal.abrasion=lead.form.hit[0]
    var field := Copper.Field.new(metal.positions,PackedVector3Array(),PackedVector3Array())
    metal.upload(root,field,{magic="",variety=variety,film=0.0},Vector3.ZERO,g.integ)
    return metal.volume()
