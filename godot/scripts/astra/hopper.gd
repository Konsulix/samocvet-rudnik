## Stepped bismuth growth. Each square terrace has its own wall, bevel,
## coloured lip and shadowed inner riser. All metal shares a single surface.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Glints := preload("res://scripts/astra/scintillation.gd")

var rng := RandomNumberGenerator.new()
var metal := Batch.new()
var stars: Glints
var side := 1.0
var oxide := 0.0
var span := 1.48

func begin(sd: int, glints: Glints, mirror: float) -> void:
    rng.seed = sd ^ 0x3236d58
    stars = glints
    side = mirror
    oxide = rng.randf()
    span = _f(1.34,1.58)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _basis(axis: Vector3, roll: float) -> Basis:
    return Basis(Quaternion(Vector3.UP,axis.normalized())) * Basis(Vector3.UP,roll)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,n: Vector3,tint: Color) -> void:
    metal.triangle(a,b,c,n,tint)
    metal.triangle(c,d,a,n,tint)

func _square(center: Vector3, frame: Basis, r: float) -> PackedVector3Array:
    var x := frame.x * r
    var z := frame.z * r
    return PackedVector3Array([center-x-z,center+x-z,center+x+z,center-x+z])

func _band(a: PackedVector3Array,b: PackedVector3Array,up: Vector3,center: Vector3,amount: float,tint: Color) -> void:
    for i in 4:
        var radial := (a[i]+a[i-1]-center*2).slide(up).normalized()
        _quad(a[i-1],a[i],b[i],b[i-1],up*(1.0-absf(amount))+radial*amount,tint)

func _step(origin: Vector3, frame: Basis, size: float, height: float, levels: int, hue: float) -> Vector3:
    var axis := frame.y
    var top := origin + axis * height
    var bottom := _square(origin,frame,size*0.91)
    var wall := _square(top-axis*size*0.063,frame,size)
    var ring := _square(top,frame,size*0.946)
    _quad(bottom[0],bottom[1],bottom[2],bottom[3],-axis,Color(hue,0.28,0.02))
    # Reentrant growth also leaves thin terraces on the outside of a hopper.
    # Wider steps near the top break up the vertical faces of the larger crystals.
    var terraces := clampi(roundi(height/0.115),2,8)
    var prev := bottom
    for i in terraces:
        var t := (i+1.0)/terraces
        var mid := origin + axis*(height-size*0.063)*t
        var w := size * (0.91 + 0.09*t + 0.036*sin(t*16.0+hue*12.0))
        var rib := _square(mid-axis*size*0.052,frame,w*0.958)
        var step := _square(mid-axis*size*0.024,frame,w*1.034)
        var next := wall if i==terraces-1 else _square(mid,frame,w)
        var age := fposmod(hue - 0.091*(1.0-t),1.0)
        _band(prev,rib,axis,origin,1.0,Color(age,0.35+0.52*t,0))
        _band(rib,step,axis,origin,0.79,Color(age,0.51+0.41*t,0.22))
        _band(step,next,axis,origin,0.36,Color(age,0.38+0.54*t,0.42))
        prev = next
    _band(wall,ring,axis,origin,0.52,Color(hue,1,0.75))
    var r := size * 0.946
    var center := top
    var fall := minf(0.82 * height, size * 0.93) / levels
    var dx := frame.x * _f(-0.2,0.2) + frame.z * _f(-0.22,0.22)
    for i in levels:
        var step := size * 0.81 / levels
        var tier := fposmod(hue + i * 0.076,1)
        var ao := 1.0 - 0.46 * float(i)/levels
        var foot := center + dx * step
        var lip := _square(foot,frame,r-step*0.78)
        var edge := _square(foot-axis*step*0.19,frame,r-step)
        center = foot - axis*fall
        r -= step
        var inner := _square(center,frame,r)
        _band(ring,lip,axis,origin,0,Color(tier,ao,0.06))
        _band(lip,edge,axis,origin,-0.5,Color(tier,ao,0.77))
        _band(edge,inner,axis,origin,-1,Color(tier,0.49*ao,0))
        ring = inner
    _quad(ring[0],ring[1],ring[2],ring[3],axis,Color(hue,0.18,0))
    return top

func _basalt() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = rng.randi()
    noise.frequency = 2.8
    noise.fractal_octaves = 4
    var rows := 26
    var count := 77
    var last := PackedVector3Array()
    for j in rows+1:
        var ring := PackedVector3Array()
        for i in count:
            var a := TAU*(i+_f(-0.29,0.29))/count
            var t := PI*(j+(0.0 if j==0 or j==rows else _f(-0.24,0.24)))/rows
            var wave := 1.0 + 0.064*sin(4*a+oxide*TAU) + 0.046*sin(7*a-oxide*3.1)
            var rr := pow(maxf(0.0,sin(t)),0.85)*wave*(0.89+0.12*cos(t))
            var p := Vector3(span*rr*cos(a),-0.68+0.533*cos(t),1.02*rr*sin(a))
            var n := Vector3(p.x,1.93*(p.y+0.65),p.z).normalized()
            var cut := noise.get_noise_3dv(p)
            p += n * (0.25*cut + _f(-0.03,0.03)) * sin(t)
            p.y += 0.069*sin(p.x*3.6+oxide*4.2) - 0.108*p.z
            ring.push_back(p)
        if j>0:
            for i in count:
                var a := last[i-1]
                var b := last[i]
                var c := ring[i-1]
                var d := ring[i]
                var data := Color(0.4+_f(-0.11,0.11),0.8,0,0.25)
                metal.triangle(a,b,c,(b-a).cross(c-a),data)
                metal.triangle(c,b,d,(b-c).cross(d-c),data)
        last = ring

func nest(center: Vector3, radius: float) -> void:
    _basalt()
    var total := rng.randi_range(7,9)
    for i in total:
        var a := TAU*(i+_f(-0.23,0.23))/total
        var out := Vector3(cos(a),0,sin(a))
        var anchor := Vector3(out.x*span*0.615,-0.507,out.z*0.64)
        var frame := _basis(Vector3(out.x*_f(0.16,0.65),1.0,out.z*0.53+0.37),_f(-0.75,0.74))
        var size := _f(0.196,0.359) * (1.0 - 0.17 * maxf(0,out.z))
        var clearance := minf(1.0,(anchor-center).slide(Vector3.UP).length()/radius)
        var h := _f(0.393,0.56)+0.37*clearance-0.286*maxf(0,out.z)
        var hue := fposmod(oxide+_f(-0.28,0.28),1)
        var crown := _step(anchor,frame,size,h,rng.randi_range(4,6),hue)
        if i%2==0:
            stars.glint(crown+(frame.x+frame.z)*size*0.944,frame.y,0.112,0.65)
        for k in rng.randi_range(3,6):
            var x := frame.x * (-1.0 if k%2==0 else 1.0)
            var sub := size*_f(0.37,0.64)
            var p := anchor + (x*0.91 + frame.z*_f(-0.98,0.99))*size
            _step(p,frame,sub,h*_f(0.48,0.87),3,fposmod(hue+_f(-0.14,0.11),1))
    for j in 95:
        var a := _f(0,TAU)
        var outer := Vector3(cos(a),0,sin(a))
        var p := Vector3(outer.x*span*_f(0.65,0.83),_f(-0.57,-0.30),outer.z*_f(0.69,0.84))
        nugget(p,_f(0.025,0.093))

func tower() -> Vector3:
    var axis := Vector3(-side*_f(0.12,0.26),1,0.49).normalized()
    var frame := _basis(axis,_f(-0.58,0.45))
    var base := Vector3(-side*0.94,-0.58,-0.21)
    var top := _step(base,frame,0.41,_f(1.68,2.13),6,oxide)
    for i in 8:
        var a := TAU*i/8.0
        var outward := (frame.x*cos(a) + frame.z*sin(a))
        var h := _f(0.68,1.59)
        _step(base + outward * 0.48,frame,_f(0.133,0.278),h,4,fposmod(oxide+0.04*i,1))
    stars.glint(top+(frame.x+frame.z)*0.39,axis,0.194,0.75)
    return top

func _spike(p: Vector3,d: Vector3,blade: Vector3,wide: float,tint: Color) -> void:
    var up := d.normalized()
    var x := blade.slide(up).normalized()
    var z := x.cross(up).normalized()
    var mid := p + d * 0.68
    var tip := p+d
    var ring := [mid+x*wide,mid+z*wide*0.46,mid-x*wide,mid-z*wide*0.46]
    var ridge := tint
    ridge.b = 1.0 if tint.b > 0.95 else 0.27
    ridge.g = 1.0
    for i in 4:
        var a: Vector3 = ring[i-1]
        var b: Vector3 = ring[i]
        metal.triangle(a,b,p,a+b-mid*2.0,tint)
        metal.triangle(b,a,tip,a+b-mid*2.0,ridge)
    if tint.b < 0.95:
        # Gilded centre rib and tip, cut from the same facets as the outer blade.
        for sign_z: int in [-1,1]:
            var spine := mid + z*wide*0.461*sign_z
            var amber := Color(0.12,0.93,0.98)
            var half_width := wide*0.053
            var s := spine + z*0.003*sign_z
            metal.triangle(p,s+x*half_width,s-x*half_width,z*sign_z,amber)
            metal.triangle(tip,s-x*half_width,s+x*half_width,z*sign_z,amber)

func wings() -> Vector3:
    var mark := Vector3.ZERO
    for sign_x in [-1,1]:
        var root := Vector3(sign_x*0.48,-0.366,-0.34)
        var scale := 1.0 if sign_x==side else 0.86
        for i in 15:
            var a := 0.17 + i*0.059 + _f(-0.021,0.021)
            var len := (2.55 - 0.077*i + _f(-0.11,0.10))*scale
            var d := Vector3(sign_x*sin(a),cos(a),_f(-0.29,0.14)).normalized()*len
            var p := root+Vector3(_f(-0.15,0.15),0,_f(-0.11,0.12))
            var blade := Vector3(d.y,-d.x,_f(-0.55,0.55))
            var hue := fposmod(oxide+0.021*i,1)
            _spike(p,d,blade,_f(0.097,0.19),Color(hue,0.81,0.042))
            if i==2 and sign_x==side:
                mark = p+d
            if i%4==0:
                stars.glint(p+d,d.normalized(),0.135,0.64)
    return mark

func halo(center: Vector3,r: float) -> Vector3:
    var mark := Vector3.ZERO
    var amount := 54
    var prev := center + r * Vector3(1.075,0,-0.56)
    for i in range(1,109):
        var a := TAU*i/108.0
        var p := center + r * Vector3(1.075*cos(a),1.075*sin(a),-0.56)
        gold_link(prev,p,Vector3.BACK,0.013)
        prev = p
    for i in amount:
        var a := TAU*i/amount
        var u := Vector3(cos(a),sin(a),0)
        var start := center + u * (r*0.74) + Vector3.FORWARD * r * 0.56
        var d := u * r * (_f(0.59,0.87) if i%2==0 else _f(0.35,0.55))
        _spike(start,d,u.cross(Vector3.BACK),r*_f(0.035,0.077),Color(0.1,1,1))
        if i%6==0:
            stars.glint(start+d,u,0.132,0.96)
        if i==10:
            mark=start+d
    return mark

func gold_link(a: Vector3,b: Vector3,n: Vector3,w: float) -> void:
    var tangent := (b-a).normalized()
    var frame := Basis(n,tangent,n.cross(tangent))
    var u := _square(a-tangent*0.003,frame,w)
    var v := _square(b+tangent*0.003,frame,w)
    _band(u,v,tangent,a,1,Color(0.1,1,1))

func nugget(p: Vector3, r: float) -> void:
    var frame := _basis(Vector3(_f(-1,1),1,_f(-1,1)),_f(0,TAU))
    var ring := _square(p,frame,r*0.79)
    var tip := p+frame.y*r
    var foot := p-frame.y*r
    for i in 4:
        var n := ring[i]+ring[i-1]-p*2.0
        metal.triangle(ring[i-1],ring[i],tip,n+frame.y*r,Color(0.2,0.96,1))
        metal.triangle(ring[i-1],ring[i],foot,n-frame.y*r,Color(0.2,0.66,1))

func finish(parent: Node3D, center: Vector3, radius: float, glow: Color) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/hopper.gdshader")
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("oxide",oxide)
    mat.set_shader_parameter("emitter",Vector4(center.x,center.y,center.z,radius))
    mat.set_shader_parameter("spill",Vector3(glow.r,glow.g,glow.b))
    metal.finish(parent,"Bismuth",mat)
