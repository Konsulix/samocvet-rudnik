## A leaf grows between rough walls. Keep only the component attached
## to its foot, cut every perforation through both skins and close the lip.
extends RefCounted

const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Growth := preload("res://scripts/astra/nativecu_growth.gd")
var metal: Ore
var owner: Growth
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var phase: float
var width: float
var length: float
var twist: float
var fold: float
var axes: Basis
var pivot: Vector3
var xy := PackedVector2Array()
var charge := PackedFloat32Array()
var level := PackedFloat32Array()
var pts := PackedVector3Array()
var normals := PackedVector3Array()
var edges := {}
var cells := PackedInt32Array()
var boundary: Array[Vector2i] = []

func _init(sd: int,growth: Growth) -> void:
    owner=growth
    metal=growth.metal
    rng.seed = sd ^ 0x12317ed4
    noise.seed=rng.randi_range(-10000000,10000000)
    noise.fractal_gain=0.5
    noise.fractal_octaves=3
    noise.frequency=2.6
    phase=_f(0,TAU)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func sheets() -> void:
    var angle := owner.hand*_f(0.13,0.68)
    var elevation := _f(1.47,1.96)
    var bearing := _f(-0.49,0.47)
    var second := rng.randi_range(1,3)
    _blade(owner.main,angle,bearing,elevation,_f(0.52,0.78),42)
    metal.focus=pivot+axes.y*elevation*0.56+axes.z*0.06
    metal.tip=pivot+axes.y*elevation*0.92
    owner._root(owner.main,0.25)
    for i in second:
        var sign_v := owner.hand if i%2 else -owner.hand
        var root := owner.bed.foot(sign_v*_f(0.08,0.43),_f(-0.4,0.09))
        var minor := elevation*_f(0.39,0.72)
        _blade(root,sign_v*_f(0.34,1.02),bearing+sign_v*_f(0.45,1.23),minor,minor*_f(0.25,0.46),22)
        owner._root(root,0.134)

func _blade(p: Vector3,angle: float,yaw: float,h: float,r: float,m: int) -> void:
    width=r
    length=h
    twist=_f(-1.04,1.18)
    fold=_f(0.47,1.0)*(-1 if rng.randf()<0.5 else 1)
    axes=Basis(Vector3.BACK,-angle)*Basis(Vector3.RIGHT,_f(-0.19,0.14))*Basis(Vector3.UP,yaw)
    pivot=p-axes.y*h*0.146
    var holes: Array[Vector4] = []
    for i in rng.randi_range(3,10):
        var x := _f(-0.71,0.78)
        var y := _f(0.25,0.91)
        var a := _f(0.043,0.27)
        var b := _f(0.018,0.127)
        holes.append(Vector4(x,y,a,b))
    var dim := m+1
    xy.clear()
    charge.clear()
    edges.clear()
    cells.clear()
    boundary.clear()
    for j in dim:
        for i in dim:
            var u := 2.4*(i+_f(-0.21,0.21))/m-1.2
            var t := 1.16*(j+_f(-0.24,0.24))/m-0.08
            var q := Vector2(u,t)
            var outer := 0.88-pow(absf(t-0.5)*1.99,2.7)-0.62*pow(absf(u),2.71)
            var vein := 0.12*sin(12*u+phase+4.4*t)
            for hole in holes:
                var d := Vector2((u-hole.x)/hole.z,(t-hole.y)/hole.w)
                outer=minf(outer,(d.length()-1.0)*0.63)
            var val := outer+0.57*noise.get_noise_2d(u+phase,2.45*t)+vein
            if t<0.24 and absf(u)<0.31: val=maxf(val,0.5)
            if i==0 or j==0 or i==m or j==m: val=-0.42
            xy.append(q)
            charge.append(val)
    var origin := dim*maxi(1,roundi(m*0.17))+m/2
    var seen := PackedByteArray()
    seen.resize(dim*dim)
    seen[origin]=1
    var queue := [origin]
    while not queue.is_empty():
        var k: int = queue.pop_back()
        for d: int in [1,-1,dim,-dim,dim+1,-dim-1]:
            if seen[k+d] or charge[k+d]<=0: continue
            seen[k+d]=1
            queue.append(k+d)
    for i in dim*dim:
        if seen[i]==0 and charge[i]>0: charge[i]=-0.5
    for j in m:
        for i in m:
            var idx := i+j*dim
            _clip(idx,idx+1,idx+dim+1)
            _clip(idx,idx+dim+1,idx+dim)
    _solid()

func _crossing(a: int,b: int) -> int:
    var key := Vector2i(mini(a,b),maxi(a,b))
    if edges.has(key): return edges[key]
    var t := clampf(charge[a]/(charge[a]-charge[b]),0.004,0.996)
    edges[key]=xy.size()
    xy.append(xy[a].lerp(xy[b],t))
    charge.append(0)
    return xy.size()-1

func _clip(a: int,b: int,c: int) -> void:
    var positive := int(charge[a]>0)+int(charge[b]>0)+int(charge[c]>0)
    if positive==0: return
    if positive==3:
        cells.append(a)
        cells.append(b)
        cells.append(c)
        return
    if (charge[a]>0)==(charge[b]>0): _split(c,a,b,positive)
    elif (charge[a]>0)==(charge[c]>0): _split(b,c,a,positive)
    else: _split(a,b,c,positive)

func _split(a: int,b: int,c: int,count: int) -> void:
    var ab := _crossing(a,b)
    var ac := _crossing(a,c)
    if count==1:
        cells.append_array(PackedInt32Array([a,ab,ac]))
        boundary.append(Vector2i(ab,ac))
    else:
        cells.append_array(PackedInt32Array([ab,b,c,ab,c,ac]))
        boundary.append(Vector2i(ac,ab))

func _solid() -> void:
    var n := xy.size()
    var thickness := _f(0.025,0.049)*width
    pts.resize(n)
    normals.resize(n)
    normals.fill(Vector3.ZERO)
    level.resize(n)
    var front := PackedVector3Array()
    var back := PackedVector3Array()
    front.resize(n)
    back.resize(n)
    for i in n:
        var u := xy[i].x
        var t := xy[i].y
        var local := noise.get_noise_2d(1.7*u,4.2*t)
        var v := u*(0.39+0.68*smoothstep(-0.1,0.64,t))
        var x := v+0.18*sin(5.2*t+phase)+0.029*local
        var hollow := 0.12*cos(5.7*t+phase)+0.19*sin(v*4.3+2*t)
        var warp := 0.68*v*v*fold+twist*v*(t-0.41)+hollow+0.041*local
        var y := t+0.037*v*cos(5.2*t+phase)+0.011*local
        pts[i]=pivot+axes*Vector3(width*x,length*y,width*warp)
        level[i]=thickness*(0.74+0.41*local+0.54*exp(-absf(u)*3.3)+0.31*cos(12*t+1.6*v))
    for k in range(0,cells.size(),3):
        var a := cells[k]
        var b := cells[k+1]
        var c := cells[k+2]
        var cross := (pts[b]-pts[a]).cross(pts[c]-pts[a])
        normals[a]+=cross
        normals[b]+=cross
        normals[c]+=cross
    for i in n:
        normals[i]=normals[i].normalized()
        front[i]=pts[i]+normals[i]*level[i]
        back[i]=pts[i]-normals[i]*level[i]
    var col := Color(_f(0.28,0.57),0.97,0.68,0)
    var dim := Color(0.63,0.92,0.43,0)
    for i in range(0,cells.size(),3):
        var a := cells[i]
        var b := cells[i+1]
        var c := cells[i+2]
        var coordinates := Vector3(xy[a].x,xy[b].x,xy[c].x)
        metal.tri(front[a],front[b],front[c],normals[a],normals[b],normals[c],col,Ore.Finish.LEAF,0.19,coordinates)
        metal.tri(back[a],back[b],back[c],-normals[a],-normals[b],-normals[c],dim,Ore.Finish.LEAF,0.19,coordinates)
    for edge in boundary:
        var a := edge.x
        var b := edge.y
        var side := (pts[b]-pts[a]).cross(normals[a]+normals[b]).normalized()
        var lip := Color(0.32,0.97,0.72,0)
        metal.triangle(front[a],back[a],front[b],side,lip,Vector2(0,Ore.Finish.EDGE))
        metal.triangle(back[a],back[b],front[b],side,lip,Vector2(0,Ore.Finish.EDGE))
        if rng.randf()<0.074:
            owner._bud(pts[a],level[a]*_f(1.2,2.9),0.57,0.46)

# A thickened Möbius strip with an eccentric axis. The first and last
# sections share the same vertices, shifted by exactly half a perimeter.
func loop() -> void:
    var hand := owner.hand
    var ring := _f(0.61,0.83)
    var aspect := _f(0.72,1.12)
    var span := _f(0.211,0.341)
    var yaw := _f(-0.48,0.46)
    var slant := _f(-0.47,0.39)
    var frame := Basis(Vector3.BACK,slant)*Basis(Vector3.UP,yaw)
    var start := _f(-0.64,0.77)
    var count := 108
    var sides := 20
    var path := PackedVector3Array()
    var oldest := 0
    var top := 0
    for i in count:
        var a := TAU*i/count
        var r := ring*(1.0+0.094*sin(3*a+phase)+0.067*cos(5*a+phase))
        var p := Vector3(r*aspect*sin(a),-r*cos(a),0.183*sin(2*a+phase)+0.106*cos(a))
        path.append(frame*p)
        if path[i].y<path[oldest].y: oldest=i
        if path[i].y>path[top].y: top=i
    var center := owner.main-path[oldest]
    metal.tip=center+path[top]
    metal.focus=center+path[count/3]
    var first := PackedVector3Array()
    var first_n := PackedVector3Array()
    var row := PackedVector3Array()
    var ns := PackedVector3Array()
    for i in count+1:
        var old := row
        var prev := ns
        row=PackedVector3Array()
        ns=PackedVector3Array()
        var a := TAU*i/count
        var anchor := path[i%count]+center
        var dir := (path[(i+1)%count]-path[i-1]).normalized()
        var spin := hand*0.5*(a-0.65*sin(a+0.61*hand))+start+0.112*sin(3*a+phase)
        var u := dir.cross(frame.z).normalized().rotated(dir,spin)
        var v := dir.cross(u)
        var r := span*(1.0+0.082*cos(7*a+phase)+0.123*sin(2*a))
        var h := 0.046+0.014*cos(5*a+phase)
        for j in sides:
            if i==count:
                row.append(first[(j+sides/2)%sides])
                ns.append(first_n[(j+sides/2)%sides])
                continue
            var angle := TAU*j/sides
            var x := signf(cos(angle))*pow(absf(cos(angle)),0.67)
            var y := signf(sin(angle))*pow(absf(sin(angle)),0.67)
            var edge := 1.0+0.145*noise.get_noise_3dv(anchor+u*x*0.36)
            row.append(anchor+u*(r*x*edge)+v*(h*y+0.023*x*x*sin(a*0.5)))
            ns.append((u*(x*absf(x)/r)+v*(y*absf(y)/h)).normalized())
        if i==0:
            first=row
            first_n=ns
            continue
        var color := Color(0.39+0.17*sin(a*4+phase),0.98,0.5-0.5*cos(a),0)
        # A single clean arris can be followed for two full turns.
        for j in sides:
            var before := absf(cos(TAU*(j-1)/sides))
            var w := absf(cos(TAU*j/sides))
            metal.tri(old[j-1],old[j],row[j],prev[j-1],prev[j],ns[j],
                color,Ore.Finish.RIBBON,0.27,Vector3(before,w,w))
            metal.tri(row[j],row[j-1],old[j-1],ns[j],ns[j-1],prev[j-1],
                color,Ore.Finish.RIBBON,0.27,Vector3(w,before,before))
        for j: int in [0,sides/2]:
            if rng.randf()>0.32: continue
            var k := 0.67+0.38*sin(a*4+phase)+_f(-0.14,0.26)
            owner._bud(row[j],k*_f(0.036,0.112),color.b,0.58,rng.randf()<0.12)
    owner._root(owner.main,0.241)
