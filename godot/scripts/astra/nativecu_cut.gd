## A sawn pair shares one contour and one mineral map in cut coordinates.
## Glacial copper keeps the rounded far side behind its plane of abrasion.
extends RefCounted

const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Growth := preload("res://scripts/astra/nativecu_growth.gd")
const SEG := 108
const MAP := 192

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
var copper := PackedByteArray()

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
    var steps := 12
    var row := rim
    var normal := PackedVector3Array()
    normal.resize(rim.size())
    normal.fill(axes.z)
    var colour := Color(0.08,1.0,0.62,0.0)
    for j in range(1,steps):
        var old := row
        row=PackedVector3Array()
        var u := float(j)/steps
        for v in rim: row.append(v.lerp(center,u))
        colour.r=0.07+0.59*(1.-smoothstep(0.0,0.29,u))
        metal.band(old,row,normal,normal,colour,kind,0.0)
    for i in row.size():
        metal.triangle(center,row[i-1],row[i],axes.z,colour,Vector2(0,kind))
    metal.film.resize(metal.positions.size())
    for i in range(start,metal.positions.size()):
        var d := axes.transposed()*(metal.positions[i]-center)
        metal.film[i]=Vector2(d.x/width,d.y/height)

# Distance to the copper in a section through a brecciated vein. Use an
# 8-bit field for the large branches. The shader adds the fine serrations.
func _vein(a: Vector2,b: Vector2,start: float,end: float) -> void:
    var pad := Vector2.ONE*(maxf(start,end)+0.13)
    var low := ((a.min(b)-pad)/3.2+Vector2.ONE*0.5)*MAP
    var high := ((a.max(b)+pad)/3.2+Vector2.ONE*0.5)*MAP
    var delta := b-a
    var inv := 1.0/maxf(0.0001,delta.length_squared())
    for y in range(maxi(0,floori(low.y)),mini(MAP,ceili(high.y))):
        for x in range(maxi(0,floori(low.x)),mini(MAP,ceili(high.x))):
            var p := (Vector2(x+0.5,y+0.5)-Vector2.ONE*MAP*0.5)*(3.2/MAP)-a
            var t := clampf(p.dot(delta)*inv,0,1)
            var signed := lerpf(start,end,t)-(p-delta*t).length()
            var value := mini(255,roundi(128.+signed*960.))
            var k := x+y*MAP
            if value>copper[k]: copper[k]=value

func _section() -> void:
    copper.resize(MAP*MAP)
    var phi := _f(-0.88,0.88)
    var fork := _f(0.65,1.11)
    var direction := Vector2.UP.rotated(phi+PI)
    var offset := _f(-0.22,0.23)
    var start := Vector2(offset,-1.47).rotated(phi)
    var a := start
    var width_v := _f(0.13,0.33)
    var mass := _f(0.58,1.13)
    for i in range(1,13):
        var b := start+direction*0.247*i+direction.orthogonal()*_f(-0.19,0.21)
        var radius := mass*_f(0.072,0.248)*(1.0-0.21*i/12.0)
        _vein(a,b,width_v,radius)
        for sign_v: float in [-1,1]:
            if rng.randf()<0.38: continue
            var side := direction.rotated(sign_v*(fork+_f(-0.25,0.29)))
            var base := a.lerp(b,_f(0.,1.))
            var thick := mass*_f(0.041,0.141)
            for j in rng.randi_range(2,5):
                var axis := side.rotated(_f(-0.31,0.34))
                var p := base+axis*_f(0.147,0.33)
                var size := maxf(0.019,thick*_f(0.47,1.22))
                _vein(base,p,thick,size)
                var turn := sign_v*(1. if j%2 else -1.)*fork
                _vein(p,p+side.rotated(turn)*_f(0.09,0.46),_f(0.028,0.093),_f(0.009,0.031))
                thick=size
                base=p
        a=b
        width_v=radius
    var map := Image.create_from_data(MAP,MAP,false,Image.FORMAT_R8,copper)
    map.generate_mipmaps()
    metal.section=ImageTexture.create_from_image(map)

# The rim is not planar. Each hollow stays distinct on the weathered
# bark of the slab. The two sides of the cut have different thicknesses.
func pair(growth: Growth) -> void:
    width=_f(0.416,0.553)
    height=_f(0.701,0.966)
    depth=_f(0.29,0.45)
    blade = _f(0.13,0.38)
    var gap := _f(0.046,0.093)
    var contour := PackedVector2Array()
    var low := 0.0
    var top := 0.0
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
    var yaw := _f(-0.126,0.15)
    for side: float in [-1,1]:
        var foot := growth.bed.foot(side*(gap-low)/growth.bed.width,-0.17)
        growth.bed.shade(foot,0.43)
        var cant := _f(-0.065,0.066)
        var axes := Basis(Vector3.UP,yaw-side*blade)*Basis(Vector3.RIGHT,-0.14)*Basis(Vector3.BACK,side*cant)
        axes.x*=side
        var center := Vector3(side*(gap-low),foot.y+height*0.72,foot.z)+axes.z*depth*0.5
        var closest := INF
        for v in contour:
            closest=minf(closest,side*(center+axes*Vector3(v.x,v.y,0)).x)
        center.x+=side*maxf(0.,gap-closest)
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
        _reverse(row,center-axes.z*length,axes)
        if side==growth.hand:
            metal.foot=foot
            metal.focus=center+axes.y*0.13
            metal.tip=center+axes.y*top*0.86
    _section()

# Rough rear face. Shrink the number of vertices on successive rings
# so the last few triangles have a similar aspect to the outside ones.
func _reverse(outside: PackedVector3Array,center: Vector3,axes: Basis) -> void:
    var n := -axes.z
    var row := outside
    var ns := PackedVector3Array()
    ns.resize(row.size())
    ns.fill(n)
    var rough := Color(0.69,0.91,0.51,0)
    var layers := 13
    for j in range(1,layers):
        var old := row
        var prev := ns
        row=PackedVector3Array()
        ns=PackedVector3Array()
        var t := float(j)/layers
        var count := roundi(outside.size()*(1.-t))
        for i in count:
            var u := (i+0.18*sin(2.6*i+1.4*j+phase))/count
            var along := u*outside.size()
            var ix := floori(along)
            var v := outside[ix].lerp(outside[(ix+1)%outside.size()],along-ix)
            var disk := axes*Vector3(width*cos(TAU*u),height*sin(TAU*u),0)
            var radial := (v-center).lerp(disk,smoothstep(0.032,0.71,t))
            var q := center+radial*(1.-t+0.011*cos(8.7*i+2.41*j))
            var depth_v := relief.get_noise_3dv(q)*0.103
            row.append(q+n*depth_v)
            var tangent := axes.x*0.024
            var up := axes.y*0.024
            var du := relief.get_noise_3dv(q+tangent)-relief.get_noise_3dv(q-tangent)
            var dv := relief.get_noise_3dv(q+up)-relief.get_noise_3dv(q-up)
            ns.append((n-1.72*(axes.x*du+axes.y*dv)).normalized())
        var a := 0
        var b := 0
        while a<old.size() or b<count:
            var x := a%old.size()
            var y := b%count
            if (a+1)*count<=(b+1)*old.size():
                var z := (a+1)%old.size()
                metal.tri(old[x],row[y],old[z],prev[x],ns[y],prev[z],rough,Ore.Finish.RIND,0.39)
                a+=1
            else:
                var z := (b+1)%count
                metal.tri(old[x],row[y],row[z],prev[x],ns[y],ns[z],rough,Ore.Finish.RIND,0.39)
                b+=1
    var mid := center+n*relief.get_noise_3dv(center)*0.103
    for i in row.size():
        metal.tri(mid,row[i-1],row[i],n,ns[i-1],ns[i],rough,Ore.Finish.RIND,0.32)

func _bulge(axis: Vector3) -> float:
    var ridge := relief.get_noise_3dv(axis*0.67)
    var r := 1.0+0.17*ridge+0.068*sin(4*axis.y+5*axis.z+phase)
    return r+0.087*cos(5.6*axis.x+0.95*axis.z+phase)

func _boulder(a: float,b: float) -> Vector3:
    var axis := Vector3(cos(a)*sin(b),sin(a)*sin(b),cos(b))
    var pinch := 0.18*exp(-pow((axis.x-skew)*4.3,2))
    var r := _bulge(axis)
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
    var pole := _boulder(0,0)
    blade=minf(depth*_f(0.67,0.891),pole.z-depth*0.114)
    var front := axes*Vector3(pole.x,pole.y,blade) if window else axes*pole
    var rear := axes*_boulder(0,PI)
    var starts := PackedFloat32Array()
    var rings: Array[PackedVector3Array] = []
    var shade := Color(0.68,1,0.56,0)
    # A glacier rubs the outermost lobes. Retain the oxides in hollows
    # and keep the ground window independent of the natural worn metal.
    var worn := {}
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
            var point := axes*p
            points.append(point)
            var gain := _bulge(Vector3(cos(a)*sin(b),sin(a)*sin(b),cos(b)))
            worn[point]=smoothstep(1.002,1.116,gain)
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
    for i in metal.positions.size():
        if metal.coords[i].y!=Ore.Finish.PEBBLE: continue
        var tint := metal.tints[i]
        tint.r=lerpf(0.74,0.085,worn.get(metal.positions[i],0.46))
        metal.tints[i]=tint
    metal.foot=-axes.y*height
    metal.focus=front
    metal.tip=axes*Vector3(0.39*width,0.72*height,depth*0.54)
