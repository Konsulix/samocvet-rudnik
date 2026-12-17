## Growth rooted on the surveyed agate triangles. This stream never draws
## from the crystal RNG, so adding a companion cannot change the main habit.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Agate := preload("res://scripts/astra/agate.gd")
const Associates := preload("res://scripts/astra/associates.gd")

var rock: Agate
var minerals: Associates
var starts: PackedVector3Array
var spans: PackedVector3Array
var sizes: PackedFloat32Array
var reserved: int
var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var id := ""
var label := ""
var marker := Vector3.ZERO
var normal := Vector3(0,0.42,1).normalized()
var bearing := 0.0
var seat := Vector3.ZERO
var out := Vector3.ZERO
var across := Vector3.ZERO

func _init(sd: int, stone: Agate, companions: Associates, bases: PackedVector3Array,
        axes: PackedVector3Array, radii: PackedFloat32Array) -> void:
    rock = stone
    minerals = companions
    starts = bases
    spans = axes
    sizes = radii
    reserved = minerals.seats.size()
    rng.seed = sd ^ 0x734add

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _room(p: Vector3) -> float:
    var space := 3.0
    for i in starts.size():
        var v := p-starts[i]
        var d := spans[i]
        var t := clampf(v.dot(d)/d.length_squared(),0.0,1.0)
        space = minf(space,(v-t*d).length()-sizes[i]*1.106)
    for i in reserved:
        var s := minerals.seats[i]
        space = minf(space,p.distance_to(Vector3(s.x,s.y,s.z))-s.w)
    return space

func _reserve(p: Vector3, r: float) -> void:
    minerals.seats.append(Vector4(p.x,p.y,p.z,r))

func _locate(height: float, flank: float, space_limit := 0.47) -> void:
    var best := -INF
    for j in 52:
        var a := lerpf(0.13,PI-0.13,(j+_f(0.13,0.87))/52.0)
        var p := rock.surface(a,_f(0.726,0.858))
        var d := Vector3(cos(a),0,sin(a))
        var space := _room(p+Vector3.UP*0.095)
        for k in range(1,4):
            space = minf(space,_room(p+(Vector3.UP+d*0.48)*(height*k/3.0)))
        var score := minf(space_limit,space)+0.253*sin(a)+flank*absf(cos(a))+_f(0,0.046)
        if score > best:
            best = score
            bearing = a
            seat = p
    seat = rock.pin(seat)
    if not seat.is_finite():
        seat = rock.pin(rock.surface(bearing,0.73))
    out = Vector3(cos(bearing),0,sin(bearing))
    across = out.cross(Vector3.UP)

func grow(root: Node3D) -> void:
    var roll := rng.randf()
    if roll < 0.16:
        _moss()
    elif roll < 0.32:
        _fern()
    if mesh.positions.is_empty():
        return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/garden.gdshader")
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mesh.finish(root,"Garden",mat)

func _tri(a: Vector3,b: Vector3,c: Vector3,n: Vector3,color: Color,kind := 0.0) -> void:
    mesh.triangle(a,b,c,n,color,Vector2(kind,0))

# Tapered stems, with a continuous frame along bends and curls.
func _tube(path: PackedVector3Array, widths: PackedFloat32Array, bottom: Color,
        top: Color, steps := 7, kind := 0.0) -> void:
    var u := Vector3.BACK
    var prev := PackedVector3Array()
    for j in path.size():
        var d := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
        u = u.slide(d)
        if u.length_squared() < 0.00001:
            u = Vector3.RIGHT.slide(d)
        u = u.normalized()
        var v := d.cross(u)
        var row := PackedVector3Array()
        for i in steps:
            var a := TAU*i/steps
            row.append(path[j]+(cos(a)*u+sin(a)*v)*widths[j])
        if j>0:
            var col := bottom.lerp(top,float(j)/(path.size()-1))
            for i in steps:
                var n := row[i-1]+row[i]-2*path[j]
                _tri(prev[i-1],prev[i],row[i],n,col,kind)
                _tri(row[i],row[i-1],prev[i-1],n,col,kind)
        prev = row

func _moss() -> void:
    _locate(0.25,0.005,0.294)
    var best := 0.0
    var shift := _f(-0.14,0.16)
    var count := 18 if absf(cos(bearing)) > 0.63 else 13
    for j in count:
        var q := 0.5 * (j+1) * (1 if j%2==0 else -1)
        var a := bearing+q*0.129 if j<13 else PI-bearing+(j-15)*0.154
        var p := seat if j==0 else rock.surface(a,_f(0.745,0.948))
        var r := _f(0.18,0.284) if j==0 else _f(0.076,0.226)*(1.0-0.031*j)
        if j>=13:
            r = _f(0.103,0.174)
        r = minf(r,_room(p+Vector3.UP*r*0.31)*0.79)
        if r < 0.064:
            continue
        if j>0:
            p = rock.pin(p)
        if not p.is_finite():
            continue
        var h := r*_f(0.50,0.83)
        _reserve(p,r+0.129)
        _cushion(p-Vector3.UP*h*0.144,r,h,clampf(_f(0.07,0.88)+shift,0.0,1.0))
        if r>best:
            best = r
            marker = p+Vector3(0,h*0.84,r*0.39)
    if best>0:
        id = "moss"
        label = "Moss"

func _cushion(p: Vector3,r: float,h: float,tone: float) -> void:
    var phase := _f(0,TAU)
    var foot := Color("1c5726").lerp(Color("52651a"),tone)
    var spring := Color("46b241").lerp(Color("abcd42"),tone)
    var count := 29
    var prev := PackedVector3Array()
    for j in 10:
        var t := -1.57 + j*0.349
        var row := PackedVector3Array()
        for i in count:
            var a := TAU*i/count
            var wave := 1.0+0.102*sin(3*a+phase)+0.077*sin(7*a-0.6*phase)
            var v := Vector3(cos(a)*r*wave*cos(t),h*sin(t),sin(a)*r*0.86*wave*cos(t))
            row.append(p+v*(1.0+_f(-0.085,0.083)))
        if j>0:
            for i in count:
                var range_start := mesh.positions.size()
                var n := row[i]-p
                _tri(prev[i-1],prev[i],row[i],n,foot)
                _tri(row[i],row[i-1],prev[i-1],n,foot)
                for k in range(range_start,mesh.positions.size()):
                    var v := mesh.positions[k]-p
                    mesh.normals[k] = (v*Vector3(1,r/h,1)).normalized()
                    mesh.tints[k] = foot.lerp(spring,smoothstep(-0.47,0.91,v.y/h)*0.84)
        prev = row
    # Short lanceolate leaves break up the silhouette at macro scale.
    for i in int(118+1320*r):
        var a := i*2.39996323
        var v := _f(-0.19,1)
        var span := sqrt(1.0-v*v)
        var ray := Vector3(cos(a),0,sin(a))
        var wave := 1.0+0.102*sin(3*a+phase)+0.077*sin(7*a-0.6*phase)
        var d := Vector3(ray.x*r*wave*span,h*v,ray.z*r*0.86*wave*span)
        var point := p+d*0.865
        var leaf := (d.normalized()+Vector3.UP*_f(0.31,1.34)).normalized()
        var x := Vector3(-ray.z,0,ray.x)*_f(0.004,0.013)
        var end := point+leaf*_f(0.023,0.063)
        var col := spring.lerp(Color("e6e963"),_f(0,0.4)).darkened(_f(0.0,0.36))
        _tri(point-x,point+x,end,ray+leaf,col)
        _tri(point-ray*x.length(),point+ray*x.length(),end,leaf,col)
        if i%97==0 and v>0.54:
            var neck := point+leaf*_f(0.07,0.126)
            _tube(PackedVector3Array([point,neck,neck+leaf*0.013,neck+leaf*0.035]),
                    PackedFloat32Array([0.004,0.003,0.009,0.001]),foot,Color("d8b65c"),5)

# A bent rachis with alternating, folded pinnae. Lobes are shaped in the
# leaf plane then twisted together, so both faces stay legible in a turn.
func _pinna(p: Vector3,d: Vector3,blade: Vector3,n: Vector3,len: float,age: float) -> void:
    var pulse := _f(0,TAU)
    var width := len*_f(0.135,0.183)
    var tip := Color("28a461").lerp(Color("bedc40"),age*age)
    var dark := Color("11563d").lerp(Color("35832d"),_f(0.04,0.89))
    var prev := [p,p,p]
    for j in range(1,16):
        var t := j/15.0
        var mid := p+len*(d*t+blade*(0.14*t*t)+n*(0.077*sin(t*4.4+pulse)-0.077*sin(pulse)))
        var wide := width*pow(maxf(0,sin(PI*pow(t,0.79))),0.62)
        var u := blade.rotated(d,0.42*sin(t*3.1+pulse))
        var rib := (1.0 if j%2==0 else 0.59)
        var left := mid+wide*(u*rib-n*0.23+d*0.37)
        var right := mid-wide*(u*(1.59-rib)+n*0.28-d*0.26)
        var row := [left,mid,right]
        for k in 2:
            var col := dark.lerp(tip,0.10+0.66*t+0.18*k)
            _tri(prev[k],row[k],row[k+1],n,col,1)
            _tri(prev[k],row[k+1],prev[k+1],n,col,1)
        if j<13:
            var edge := u*0.0025*(1.0-t)
            _tri(prev[1],mid+edge+n*0.0014,mid-edge+n*0.0014,n,tip,1)
        prev = row

func _frond(base: Vector3,lean: Vector3,size: float,arching: float) -> Vector3:
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    var orient := _f(-0.15,0.21)
    var skew := lean.cross(Vector3.UP)
    for i in 41:
        var t := i/40.0
        var y := (1.45*t-(0.43+0.34*arching)*t*t*t)
        var x := 0.065*t+(0.52+0.44*arching)*t*t
        var center := base+size*(Vector3.UP*y+lean*x+skew*orient*t*t)
        path.append(center)
        widths.append(size*lerpf(0.020,0.003,t))
    _tube(path,widths,Color("69622a"),Color("cbe750"),8,1)
    for i in 13:
        for side: int in [-1,1]:
            var j := 7+i*2+roundi(i*0.51)+(1 if side==1 else 0)
            var t := j/40.0
            var shaft := (path[j+1]-path[j-1]).normalized()
            var lateral := Vector3(shaft.y,-shaft.x,0).normalized().rotated(shaft,0.36*sin(4*t)+orient+0.09*side)
            var n := lateral.cross(shaft).normalized()
            var d := (lateral*side+shaft*_f(0.32,0.83)+n*_f(-0.13,0.17)).normalized()
            var blade := n.cross(d).normalized()
            var len := size*(0.055+0.259*sin(PI*pow(t,0.77)))*_f(0.81,1.14)
            while len>0.066 and _room(path[j]+d*len)<0.06:
                len *= 0.73
            if len>0.06 and _room(path[j]+d*len*0.56)>0.046:
                _pinna(path[j],d,blade,n,len,t)
    var end := (path[40]-path[39]).normalized()
    _pinna(path[40],end,end.cross(Vector3.BACK).normalized(),Vector3.BACK,0.116*size,0.94)
    return path[24]

func _crozier(p: Vector3,v: Vector3,h: float) -> void:
    # Turn an unfurling tip away from the adjacent quartz.
    if _room(p+h*(Vector3.UP+v*0.27))<0.124:
        v = out
    var path := PackedVector3Array()
    var widths := PackedFloat32Array()
    for i in 19:
        var t := float(i)/18.0
        path.append(p+h*(Vector3.UP*t+v*0.108*sin(1.81*t)))
        widths.append(0.018-0.007*t)
    var center := path[18]+v*(h*0.162)
    for i in range(1,57):
        var t := i/56.0
        var theta := t*TAU*1.53
        var r := h*0.162*(1.0-0.88*t)
        var normal_at := Vector3.UP*sin(theta)-v*cos(theta)
        var q := center+normal_at*r
        path.append(q)
        widths.append(lerpf(0.012,0.023,t))
        if i%2==0 and i<32:
            var lateral := Vector3.BACK.cross(normal_at)
            var end := q+normal_at*0.037+Vector3.BACK*_f(0,0.026)
            _tri(q-lateral*0.022,q+lateral*0.022,end,Vector3.BACK,Color("a5cc37"),1)
    _tube(path,widths,Color("759129"),Color("d4d945"),8,1)

func _fern() -> void:
    _locate(1.15,0.39,0.42)
    if not seat.is_finite():
        return
    var side := 1.0 if seat.x >= 0.0 else -1.0
    var outward := Vector3(side*0.9,0,0.34).normalized()
    var p := seat - Vector3.UP*0.085
    _reserve(seat,0.355)
    marker = _frond(p,outward,_f(1.03,1.36),_f(-0.22,0.31))
    var lower := Vector3(side*_f(0.25,0.82),0,0.95).normalized()
    _frond(p+Vector3.BACK*0.025,lower,_f(0.57,0.89),_f(0.75,1.16))
    _crozier(p+Vector3.BACK*0.057,Vector3(-side,0,0.32).normalized(),_f(0.57,0.78))
    _crozier(p+outward*0.037+Vector3.BACK*0.038,outward,_f(0.4,0.54))
    id = "fern"
    label = "Fern"
