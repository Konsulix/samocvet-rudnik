## A sawn pair shares one contour and one mineral map in cut coordinates.
## Glacial copper keeps the rounded far side behind its plane of abrasion.
extends RefCounted

const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Growth := preload("res://scripts/astra/nativecu_growth.gd")
const SEG := 108

var metal: Ore
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var phase: float
var width: float
var height: float
var depth: float
var blade: float
var skew: float
var slope: float

func _init(sd: int,batch: Ore) -> void:
    metal=batch
    rng.seed=sd ^ 0x210050c3
    relief.seed=rng.randi_range(-10000000,10000000)
    relief.fractal_octaves=4
    relief.fractal_gain=0.57
    relief.frequency=_f(2.71,4.27)
    phase=_f(0,6.27)
    skew=_f(-0.49,0.49)
    slope=_f(-0.21,0.23)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _cut(center: Vector3,axes: Basis,rim: PackedVector3Array,kind: int) -> void:
    var start := metal.positions.size()
    for i in rim.size():
        metal.triangle(center,rim[i-1],rim[i],axes.z,Color(0.08,1.0,0.62,0.0),Vector2(0,kind))
    metal.film.resize(metal.positions.size())
    for i in range(start,metal.positions.size()):
        var d := axes.transposed()*(metal.positions[i]-center)
        metal.film[i]=Vector2(d.x,d.y)

# The rim is not planar. Each hollow stays distinct on the weathered
# bark of the slab. The two sides of the cut have different thicknesses.
func pair(growth: Growth) -> void:
    width=_f(0.416,0.553)
    height=_f(0.634,0.869)
    depth=_f(0.29,0.45)
    blade = _f(0.13,0.38)
    var gap := _f(0.046,0.093)
    var contour := PackedVector2Array()
    var low := 0.0
    var top := 0.0
    var high := 0.0
    for i in SEG:
        var a := TAU*i/SEG
        var q := Vector2.from_angle(a)
        var v := q.rotated(skew)
        var r := pow(pow(absf(v.x),3.25)+pow(absf(v.y),3.25),-1.0/3.25)
        var edge := relief.get_noise_2dv(q*0.81)
        var ripple := 0.069*sin(3*a+phase)+0.085*cos(6*a+skew)+0.19*edge
        var p := q*(r+ripple)
        p.x+=slope*p.y*0.73-0.11*cos(5.41*p.y)
        p.x*=width
        p.y=height*maxf(-0.89,p.y*(1.0+0.21*p.x))
        contour.append(p)
        low=minf(low,p.x)
        top=maxf(top,p.y)
        high=maxf(high,p.x)
    var yaw := _f(-0.126,0.15)
    for side: float in [-1,1]:
        var foot := growth.bed.foot(side*(gap-low)/growth.bed.width,-0.17)
        growth.bed.shade(foot,0.43)
        var cant := _f(-0.065,0.066)
        var axes := Basis(Vector3.UP,yaw-side*blade)*Basis(Vector3.RIGHT,-0.14)*Basis(Vector3.BACK,side*cant)
        axes.x*=side
        var center := Vector3(side*(gap-low),foot.y+height*0.72,foot.z)+axes.z*depth*0.5
        var front := PackedVector3Array()
        var ns := PackedVector3Array()
        for v in contour:
            front.append(center+axes*Vector3(v.x,v.y,0))
            ns.append(axes.z)
        _cut(center,axes,front,Ore.Finish.CUT)
        var length := depth*_f(0.84,1.16)
        var row := front
        for j in range(12):
            var t := j/11.0
            var old := row
            var prev := ns
            row=PackedVector3Array()
            ns=PackedVector3Array()
            for i in SEG:
                var v := contour[i]
                var tangent := (contour[(i+1)%SEG]-contour[i-1]).normalized()
                var n := Vector3(tangent.y,-tangent.x,0)
                var relief_k := relief.get_noise_3d(v.x,v.y,side*t*0.9)
                var x := 0.009 if j==0 else 0.021+0.049*relief_k+0.016*sin(14*t+phase+8*v.y)
                var shrink := 1.0-0.122*smoothstep(0.57,1.0,t)
                var p := Vector3(v.x,v.y,0)*shrink+n*x
                p.z=-0.011-length*t+0.095*relief_k*t
                row.append(center+axes*p)
                ns.append(axes*(n+Vector3.BACK*(0.62 if j==0 else -0.23*t)).normalized())
            var kind := Ore.Finish.EDGE if j==0 else Ore.Finish.RIND
            metal.band(old,row,prev,ns,Color(0.21 if j==0 else 0.82,0.95,0.45,0),kind,0.72)
        _reverse(row,center-axes.z*length,-axes.z)
        if side==growth.hand:
            metal.foot=foot
            metal.focus=center+axes.y*0.13
            metal.tip=center+axes.y*top*0.86

func _reverse(outside: PackedVector3Array,center: Vector3,n: Vector3) -> void:
    var row := outside
    var ns := PackedVector3Array()
    ns.resize(row.size())
    ns.fill(n)
    var rough := Color(0.74,0.91,0.51,0)
    for j in range(1,11):
        var old := row
        row=PackedVector3Array()
        for v in outside:
            var q := v.lerp(center,j/11.0)
            row.append(q+n*relief.get_noise_3dv(q)*0.103)
        metal.band(old,row,ns,ns,rough,Ore.Finish.RIND,0.62)
    for i in row.size():
        metal.triangle(center,row[i-1],row[i],n,rough,Vector2(0,Ore.Finish.RIND))

func _boulder(a: float,b: float) -> Vector3:
    var axis := Vector3(cos(a)*sin(b),sin(a)*sin(b),cos(b))
    var ridge := relief.get_noise_3dv(axis*0.67)
    var pinch := 0.18*exp(-pow((axis.x-skew)*4.3,2))
    var r := 1.0+0.17*ridge+0.068*sin(4*axis.y+5*axis.z+phase)
    r += 0.087*cos(5.6*axis.x+0.95*axis.z+phase)
    var p := axis*Vector3(width,height,depth)
    p.y*=1.-pinch
    p.y+=0.12*sin(2.74*p.x+phase)+0.069*p.z
    p.x+=0.12*p.y*p.y
    p.z+=slope*p.x+0.042*sin(7.*p.y+phase)
    return p*r

func nugget(window: bool) -> void:
    width = _f(0.98,1.24)
    height = _f(0.58,0.97)
    depth = _f(0.52,0.88)
    var axes := Basis(Vector3.BACK,_f(-0.74,0.78))*Basis(Vector3.RIGHT,_f(-0.46,-0.02))*Basis(Vector3.UP,_f(-0.27,0.31))
    blade=depth*_f(0.51,0.79)
    var front := axes.z*blade if window else axes*_boulder(0,0)
    var rear := axes*_boulder(0,PI)
    var starts := PackedFloat32Array()
    var rings: Array[PackedVector3Array] = []
    var shade := Color(0.68,1,0.56,0)
    var layers := 47
    for i in SEG:
        var a := TAU*i/SEG
        var lo := 0.0
        var hi := PI*0.62
        if window:
            for j in 14:
                var middle := (lo+hi)*0.5
                if _boulder(a,middle).z>blade: lo=middle
                else: hi=middle
        starts.append(lo)
    for k in range(0 if window else 1,layers):
        var points := PackedVector3Array()
        for i in SEG:
            var a := TAU*i/SEG
            var f := float(k)/layers
            var b := lerpf(starts[i],PI,f)
            var p := _boulder(a,b)
            if window: p.z=blade if k==0 else minf(p.z,blade-0.008)
            points.append(axes*p)
        rings.append(points)
    if window:
        _cut(front,axes,rings[0],Ore.Finish.WINDOW)
    var normals_at := PackedVector3Array()
    for k in rings.size():
        var ring := rings[k]
        var old := normals_at
        normals_at=PackedVector3Array()
        for i in SEG:
            var horizontal := ring[(i+1)%SEG]-ring[i-1]
            var down := rear if k==rings.size()-1 else rings[k+1][i]
            var up := (ring[i] if window else front) if k==0 else rings[k-1][i]
            var n := (down-up).cross(horizontal).normalized()
            if n.dot(ring[i])<0: n=-n
            if window and k==0: n=n.lerp(axes.z,0.49).normalized()
            normals_at.append(n)
        if k>0:
            metal.band(rings[k-1],ring,old,normals_at,shade,Ore.Finish.PEBBLE,0.114)
        if (k==0 and not window) or k==rings.size()-1:
            var point := front if k==0 else rear
            for i in SEG:
                metal.tri(point,ring[i-1],ring[i],point.normalized(),normals_at[i-1],normals_at[i],
                    shade,Ore.Finish.PEBBLE,0.09)
    metal.foot=-axes.y*height
    metal.focus=front
    metal.tip=axes*Vector3(0.39*width,0.72*height,depth*0.54)
