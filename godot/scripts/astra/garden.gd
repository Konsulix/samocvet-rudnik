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
