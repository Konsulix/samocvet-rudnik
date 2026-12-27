## A baroque pearl sheds layers of its own mineral. The same seed field
## that locates the nacre also seats the roots of the emerging prisms.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const RES := 34
var shell := Batch.new()
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var axis: Vector3
var pearl: Vector3
var tip: Vector3
var crown: Basis
var shape: Basis
var buds := PackedVector4Array()
var glass: Prism

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int,growth: Prism,hand: float) -> void:
    rng.seed=sd ^ 0x481375
    glass=growth
    noise.seed=rng.randi_range(-1000000,1000000)
    noise.frequency=2.3
    noise.fractal_octaves=3
    axis=Vector3(hand*_r(0.52,1.26),1.0,_r(-0.49,-0.22)).normalized()
    crown=Prism.basis(axis,_r(-0.41,0.41))
    shape=crown*Basis.from_scale(Vector3(_r(0.91,1.12),_r(0.77,0.94),_r(0.81,0.98)))*crown.transposed()
    for i in rng.randi_range(4,8):
        var a := _r(0.0,TAU)
        var v := (axis*_r(-1.3,1.1)+crown.x*cos(a)+crown.z*sin(a)).normalized()
        buds.append(Vector4(v.x,v.y,v.z,_r(0.058,0.179)))
    var by := Basis.IDENTITY
    for i in 3:
        var n := by[i]
        _patch(n,by[(i+1)%3],by[(i+2)%3])
        _patch(-n,by[(i+2)%3],by[(i+1)%3])
    pearl=_point((Vector3.BACK-axis*0.36).normalized())
    _plume()

func _point(n: Vector3) -> Vector3:
    var height := 1.0+0.036*noise.get_noise_3dv(n)
    for bud in buds:
        var x := maxf(0.0,1.0-3.1*(1.0-n.dot(Vector3(bud.x,bud.y,bud.z))))
        height+=bud.w*x*x*x
    return shape*n*height

func _patch(side: Vector3,right: Vector3,up: Vector3) -> void:
    var before := PackedVector3Array()
    var normals := PackedVector3Array()
    for y in RES+1:
        var row := PackedVector3Array()
        var ns := PackedVector3Array()
        for x in RES+1:
            var n := (side*RES+right*(2*x-RES)+up*(2*y-RES)).normalized()
            var p := _point(n)
            var f := Prism.basis(n,0.0)
            var a := _point((n+0.006*f.x).normalized())-_point((n-0.006*f.x).normalized())
            var b := _point((n+0.006*f.z).normalized())-_point((n-0.006*f.z).normalized())
            row.append(p)
            ns.append(b.cross(a).normalized())
        if y>0:
            for i in range(1,RES+1):
                _vertex(before[i-1],normals[i-1])
                _vertex(row[i-1],ns[i-1])
                _vertex(row[i],ns[i])
                _vertex(before[i-1],normals[i-1])
                _vertex(row[i],ns[i])
                _vertex(before[i],normals[i])
        before=row
        normals=ns

func _vertex(p: Vector3,n: Vector3) -> void:
    shell.vertex(p,n,Color.WHITE)

# Encode latitude in vertex alpha. The first generation, along the pole,
# is fixed and acts as the source of the shadows on the lustrous shell.
func _sprout(n: Vector3,d: Vector3,h: float,r: float,spin: float,kind: int,
        age: float,latitude: float) -> Vector3:
    var p := _point(n)
    var burial := maxf(0.052,1.36*r+0.085*h)
    var start := glass.glass.tints.size()
    glass.grow(p-d*burial,d,h+burial,r,spin,kind,age)
    if latitude<1.0:
        var colour := glass.pigment
        colour.a=latitude
        for i in range(start,glass.glass.tints.size()): glass.glass.tints[i]=colour
    return p+d*h

func _plume() -> void:
    var spin := _r(0.0,TAU)
    var spread := _r(0.21,0.59)
    var skew := _r(-0.25,0.32)
    var length_v := _r(1.09,1.61)
    var old := []
    # Exposed, overlapping ends at the far shoulder of the pearl.
    for i in 20:
        var a := i*2.399+_r(-0.32,0.32)
        var radial := crown.x*cos(a)+crown.z*sin(a)
        var n := (axis+radial*sqrt((i+0.1)/20.0)*1.13).normalized()
        var d := (n+axis*spread+crown.x*skew+radial*_r(-0.16,0.23)).normalized()
        var h := length_v*_r(0.61,1.14)*(1.0-0.019*i)
        var r := _r(0.108,0.219)*(1.0-0.009*i)
        var turn := spin+_r(-0.29,0.34)
        var end := _sprout(n,d,h,r,turn,Prism.TWIN,0.0,1.0)
        if i==0: tip=end-d*r*0.86
        old.append([n,d,h,r,turn])
    for row in old:
        _flush(row[0],row[1],row[2],row[3],row[4],1.0)
    # A traveling boundary, from multi-layer projections to single
    # tablet terraces on the near hemisphere.
    for i in 76:
        var a := spin+i*2.399+_r(-0.25,0.25)
        var z := _r(-0.11,0.71)
        var n := axis*z+(crown.x*cos(a)+crown.z*sin(a))*sqrt(1.0-z*z)
        var d := (n+axis*_r(0.14,0.96)+crown.x*skew).normalized()
        var birth := clampf(0.23+0.91*z+_r(-0.05,0.05),0.0,1.0)
        var h := (0.114+0.88*birth)*_r(0.49,1.41)
        var r := _r(0.041,0.118)
        _sprout(n,d,h,r,a,Prism.SPAR,0.29,birth)
        _flush(n,d,h,r,a,birth)
    for i in 174:
        var a := _r(0.0,TAU)
        var z := _r(-0.23,0.54)
        var n := axis*z+(crown.x*cos(a)+crown.z*sin(a))*sqrt(1.0-z*z)
        var d := (n+axis*_r(0.06,0.39)).normalized()
        var birth := clampf(0.34+0.94*z+_r(-0.04,0.04),0.0,1.0)
        var w := _r(0.018,0.066)
        _sprout(n,d,w*_r(0.58,2.38),w,spin,Prism.SPAR,0.81,birth)

func _flush(n: Vector3,d: Vector3,h: float,r: float,turn: float,birth: float) -> void:
    var f := Prism.basis(n,turn)
    var needle := rng.randf()<0.57
    for j in rng.randi_range(5,13):
        var a := j*2.399+_r(-0.36,0.36)
        var out := f.x*cos(a)+f.z*sin(a)
        var site := (n+out*r*_r(0.51,1.44)).normalized()
        var dir := (d+out*_r(0.036,0.43)).normalized()
        var width := r*_r(0.11,0.43)
        var size := h*_r(0.41,1.28)
        _sprout(site,dir,size,width,turn,Prism.LANCE if needle else Prism.SPAR,0.51,birth)

func finish(stone: Node3D,mat: ShaderMaterial,growth: Prism) -> void:
    var skin := ShaderMaterial.new()
    skin.shader=load("res://shaders/astra/aragonite_nacre.gdshader")
    growth.bind(skin)
    for key in ["striae","cloud","phase","pearl","core_tint"]:
        skin.set_shader_parameter(key,mat.get_shader_parameter(key))
    skin.set_shader_parameter("pole",axis)
    mat.set_shader_parameter("to_pearl",shape.inverse())
    shell.finish(stone,"Nacre",skin,"crystal")
