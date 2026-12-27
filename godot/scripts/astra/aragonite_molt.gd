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
var leading := PackedVector3Array()
var skin_vertices: int
var crown: Basis
var shape: Basis
var buds := PackedVector4Array()
var spines: Prism
var births := PackedFloat32Array()
var dark: float

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(sd: int,growth: Prism,hand: float) -> void:
    rng.seed=sd ^ 0x481375
    spines=growth
    noise.seed=rng.randi_range(-1000000,1000000)
    noise.frequency=1.86
    noise.fractal_octaves=2
    axis=Vector3(hand*_r(0.52,1.26),1.0,_r(-0.49,-0.22)).normalized()
    crown=Prism.basis(axis,_r(-0.41,0.41))
    shape=crown*Basis.from_scale(Vector3(_r(0.94,1.06),_r(0.83,0.99),_r(0.88,1.01)))*crown.transposed()
    dark=_r(0.72,1.0) if rng.randf()<0.45 else _r(0.09,0.39)
    for i in rng.randi_range(4,8):
        var a := _r(0.0,TAU)
        var v := (axis*_r(-1.3,1.1)+crown.x*cos(a)+crown.z*sin(a)).normalized()
        buds.append(Vector4(v.x,v.y,v.z,_r(0.035,0.133)))
    var by := Basis.IDENTITY
    for i in 3:
        var n := by[i]
        _patch(n,by[(i+1)%3],by[(i+2)%3])
        _patch(-n,by[(i+2)%3],by[(i+1)%3])
    skin_vertices=shell.positions.size()
    pearl=_point((Vector3.BACK-axis*0.36).normalized())
    _plume()
    _laminae()

func _point(n: Vector3) -> Vector3:
    var height := 1.0+0.012*noise.get_noise_3dv(n)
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

# Incomplete shells lap over one another where the tablets start
# to stand on edge. Each patch has a bevel and a buried underside.
func _laminae() -> void:
    var gap := _r(0.0,TAU)
    var count := rng.randi_range(7,11)
    for i in count:
        var a := gap+TAU*(i+_r(-0.2,0.2))/count
        var size := _r(0.43,1.14)
        var z := _r(0.223,0.389)
        var slant := _r(-0.16,0.19)
        for layer in rng.randi_range(2,4):
            var start := a-size*0.5+_r(-0.082,0.09)
            _patch_layer(start,size*_r(0.83,1.07),z-0.062*layer,slant,layer)

func _patch_layer(start: float,width: float,lip: float,slant: float,rank: int) -> void:
    var height := _r(0.067,0.106)-rank*0.013
    var length_v := _r(0.206,0.354)
    var steps := maxi(9,roundi(width*24.0))
    var noise_phase := _r(0,TAU)
    var last := PackedVector3Array()
    # Cross section from the root, over the lip and back under the skin.
    const U := [0.0,0.31,0.55,0.74,0.87,0.978,1.0,1.0,0.0]
    const H := [0.0,0.19,0.37,0.56,0.79,1.0,0.9,0.0,0.0]
    var tone := _r(0.44,0.96)
    for i in steps+1:
        var s := float(i)/steps
        var a := start+s*width
        var lateral := crown.x*cos(a)+crown.z*sin(a)
        var tangent := crown.z*cos(a)-crown.x*sin(a)
        var extent := smoothstep(0.0,0.24,minf(s,1.0-s))
        var front := lip+slant*(s-0.5)+0.05*sin(a*8.0+noise_phase)+_r(-0.024,0.022)
        var lift := (height+_r(-0.009,0.009))*extent
        var row := PackedVector3Array()
        for j in U.size():
            var z: float = front-(1.0-U[j])*length_v
            var n := (axis*z+lateral*sqrt(maxf(0.0001,1.0-z*z))).normalized()
            var relief: float = -0.02+lift*H[j] if j<7 else -0.056
            row.append(_point(n)+relief*n)
        if i==0 or i==steps:
            var side := tangent if i else -tangent
            for j in range(1,row.size()-1):
                shell.triangle(row[-1],row[j-1],row[j],side,Color(0,tone,0))
        if i>0:
            for j in row.size():
                var outward := (row[j]-last[j]).cross(last[j]-last[j-1])
                var c := Color(0.0,tone,1.0 if j==6 else (0.12 if j>6 else 0.18+0.52*H[j]))
                shell.triangle(last[j-1],row[j-1],last[j],-outward,c)
                shell.triangle(last[j],row[j-1],row[j],-outward,c)
        last=row

# Encode the arrival of the growth front in vertex alpha. The leading
# twin stays exposed throughout the cycle, carrying the colour callout.
func _sprout(n: Vector3,d: Vector3,h: float,r: float,spin: float,kind: int,
        age: float,latitude: float) -> Vector3:
    var p := _point(n)
    var burial := maxf(0.052,1.36*r+0.085*h)
    var start := spines.glass.tints.size()
    spines.grow(p-d*burial,d,h+burial,r,spin,kind,age)
    if spines.centres.size()>births.size(): births.append(latitude)
    if latitude<1.0:
        var colour := spines.pigment
        colour.a=latitude
        for i in range(start,spines.glass.tints.size()): spines.glass.tints[i]=colour
    return p+d*(spines.reach-burial)

func _plume() -> void:
    var spin := _r(0.0,TAU)
    var spread := _r(0.13,0.56)
    var skew := _r(-0.25,0.32)
    var length_v := _r(1.29,1.75)
    var count := rng.randi_range(10,15)
    var old := []
    # Exposed, overlapping ends at the far shoulder of the pearl.
    for i in count:
        var a := i*2.399+_r(-0.32,0.32)+PI*0.5
        var radial := crown.x*cos(a)+crown.z*sin(a)
        var n := (axis+radial*sqrt((i+0.93)/count)*1.26).normalized()
        var d := (n+axis*spread+crown.x*skew+radial*_r(-0.16,0.23)).normalized()
        var h := length_v if i==0 else length_v*_r(0.46,1.23)*(1.0-0.024*i)
        var r := _r(0.26,0.335) if i==0 else _r(0.149,0.294)*(1.0-0.026*i)
        var emergence := 1.0 if i==0 else _r(0.68,0.93)
        var turn := spin+_r(-0.29,0.34)
        var end := _sprout(n,d,h,r,turn,Prism.TWIN,0.0,emergence)
        if i==0:
            tip=end-d*r*0.86
            leading=spines.glass.positions.duplicate()
        old.append([n,d,h,r,turn,emergence])
    for row in old:
        _flush(row[0],row[1],row[2],row[3],row[4],row[5])
    # A traveling boundary, from multi-layer projections to single
    # tablet terraces on the near hemisphere.
    for i in 41:
        var a := spin+(i%5)*TAU/5.0+_r(-0.41,0.45)
        var z := _r(-0.16,0.66)
        var n := axis*z+(crown.x*cos(a)+crown.z*sin(a))*sqrt(1.0-z*z)
        var d := (n+axis*_r(0.14,0.96)+crown.x*skew).normalized()
        var birth := clampf(0.23+0.91*z+_r(-0.05,0.05),0.0,1.0)
        var h := (0.17+1.22*birth)*_r(0.46,1.27)
        var r := _r(0.059,0.143)
        _sprout(n,d,h,r,a,Prism.SPAR,0.29,birth)
        _flush(n,d,h,r,a,birth)
    for i in 216:
        var a := _r(0.0,TAU)
        var z := _r(-0.125,0.36)+sin(3.0*a+spin)*0.154
        var n := axis*z+(crown.x*cos(a)+crown.z*sin(a))*sqrt(1.0-z*z)
        var d := (n+axis*_r(0.06,0.39)).normalized()
        var birth := clampf(0.34+0.94*z+_r(-0.04,0.04),0.0,1.0)
        var w := _r(0.031,0.084)
        _sprout(n,d,w*_r(0.44,2.13),w,spin,Prism.SPAR,0.81,birth)

func _flush(n: Vector3,d: Vector3,h: float,r: float,turn: float,birth: float) -> void:
    var f := Prism.basis(n,turn)
    var needle := rng.randf()<0.57
    for j in rng.randi_range(4,11):
        var a := j*2.399+_r(-0.36,0.36)
        var out := f.x*cos(a)+f.z*sin(a)
        var site := (n+out*r*_r(0.51,1.44)).normalized()
        var dir := (d+out*_r(0.036,0.43)).normalized()
        var width := r*_r(0.16,0.49)
        var size := h*_r(0.33,1.21)
        _sprout(site,dir,size,width,turn,Prism.LANCE if needle else Prism.SPAR,0.51,birth)

func finish(stone: Node3D,mat: ShaderMaterial) -> void:
    var skin := ShaderMaterial.new()
    skin.shader=load("res://shaders/astra/aragonite_nacre.gdshader")
    spines.bind(skin)
    for key in ["striae","cloud","phase","pearl","core_tint"]:
        skin.set_shader_parameter(key,mat.get_shader_parameter(key))
    skin.set_shader_parameter("pole",axis)
    skin.set_shader_parameter("dark",dark)
    births.resize(Prism.MAX_CAST)
    mat.set_shader_parameter("births",births)
    skin.set_shader_parameter("births",births)
    mat.set_shader_parameter("to_pearl",shape.inverse())
    shell.finish(stone,"Nacre",skin,"crystal")
