## Small native companions. The rendering batch keeps the convex boundary
## of each crystal so a refracted ray finds the actual opposite face.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const Sites := preload("res://scripts/astra/nativecu_sites.gd")
const ROW := 16
const LIMIT := 14
var gems := Batch.new()
var planes := PackedVector4Array()
var rng := RandomNumberGenerator.new()
var sites: Sites
var pin := Vector3.ZERO
var kind: int
var count := 0
var damage: float
var main := Vector3.ZERO
var phase: float

func _init(sd: int,features: Sites,id: String,hand: float,integ: int) -> void:
    if id.is_empty(): return
    rng.seed = sd ^ 0x94c053b
    sites=features
    kind=["cuprite","calcite","quartz"].find(id)
    damage=0.0 if integ>=88 else (0.13 if integ>=70 else (0.49 if integ>=50 else 1.0))
    phase=_f(0,6.27)
    var patch := sites.shoulder(hand)
    main=patch.point
    var u: Vector3 = patch.axis
    var across := u.cross(Vector3.BACK).normalized()
    var front := across.cross(u)
    var scale_v: float = patch.size*(0.89 if kind==0 else (1.12 if kind==1 else 1.23))
    var spin := _f(0,TAU)
    var center := (u+across*_f(-0.21,0.22)+Vector3.UP*0.34).normalized()
    pin=main+center*(scale_v*0.71)
    _piece(main,center,spin,scale_v)
    var number := rng.randi_range(9,13)
    var k := _f(0.42,0.87)
    for i in number:
        var a := i*2.39996323+spin+_f(-0.31,0.34)
        var side := (across*cos(a)+front*sin(a))
        var d := scale_v*_f(0.19,0.69)
        var p := main+side*d
        var root := sites.bed.pin(Vector2(p.x,p.z))
        if not root.is_finite() or absf(root.y-p.y)>0.118 or sites.blocked(root,u):
            root=main+center*scale_v*_f(0.04,0.25)
        var axis := (center+side*k*_f(0.32,1.21)).normalized()
        var h := scale_v*_f(0.16,0.62)
        if i==0: h=scale_v*_f(0.67,0.91)
        sites.bed.shade(root,h*0.67)
        _piece(root,axis,spin+_f(-0.71,0.83),h)
    sites.accessory=sites.surface(gems)
    sites.hits[sites.accessory]=gems.positions

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _piece(p: Vector3,axis: Vector3,spin: float,size: float) -> void:
    var body := Poly.new()
    var aspect := Basis.IDENTITY
    var ratio := _f(0.28,0.47)
    match kind:
        0:
            var cut := _f(1.09,1.59)
            for i in 8:
                var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
                body.cut(n,cut+_f(-0.07,0.09))
            aspect=Basis.from_euler(Vector3(_f(-0.45,0.38),0,_f(-0.51,0.61)))
            aspect=aspect.scaled_local(Vector3(_f(0.76,1.04),1,_f(0.71,1.04)))
        1:
            # Acute rhombs, narrow cleavage edges and offset upper tables.
            for i in 4:
                var n := Vector3(1 if i&1 else -1,0,1 if i&2 else -1)
                body.cut(n,_f(1.72,1.98))
            body.cut(Vector3(0,1,1),_f(1.73,1.95))
            body.cut(Vector3(1,1,0),_f(1.42,1.91))
            var sx := _f(0.44,0.77)
            aspect=Basis(Vector3(sx,0.079,0.0),Vector3(0.236,0.82,0.1),Vector3(0.13,-0.23,sx*0.89))
        2:
            var apex := _f(0.94,1.09)
            var lean := Vector2(_f(-0.07,0.09),_f(-0.05,0.08))
            for i in 6:
                var v := Vector2.from_angle(i*PI/3.0+_f(-0.021,0.021))
                var across := Vector3(v.x,0,v.y)
                body.cut(across+Vector3.UP*_f(-0.024,0.032),ratio*_f(0.86,1.02))
                var slope := _f(0.97,1.18) if i%2 else _f(0.69,0.93)
                body.cut(across*slope+Vector3.UP,apex+slope*v.dot(lean))
    var n := Vector3(_f(0.37,1),1,_f(-0.29,1)).normalized()
    body.cut(n,body.support(n)*(1.0-_f(0.013,0.169)-0.25*damage))
    var up := axis.normalized()
    var x := up.cross(Vector3.BACK if absf(up.z)<0.89 else Vector3.RIGHT).normalized().rotated(up,spin)
    gems.frame=Basis(x,up,x.cross(up))
    gems.rotation=gems.frame.get_rotation_quaternion()
    gems.scale=size*0.56
    gems.height=gems.scale
    gems.origin=p+up*size*(0.313 if kind==0 else 0.362)
    var faces: Array[PackedVector3Array] = []
    var normals := PackedVector3Array()
    var initial := planes.size()
    for i in body.faces.size():
        var ring := body.faces[i]
        if ring.size()<3: continue
        var poly := PackedVector3Array()
        for v in ring: poly.append(aspect*v)
        faces.append(poly)
        var normal := (aspect.inverse().transposed()*body.planes[i].normal).normalized()
        normals.append(normal)
        planes.append(Vector4(normal.x,normal.y,normal.z,normal.dot(poly[0])))
    var total := planes.size()-initial
    assert(total<=ROW)
    planes.resize(initial+ROW)
    var milk := _f(0.28,0.79)
    var seed_v := rng.randf()
    for k in faces.size():
        var ring := faces[k]
        var mid := Poly.mean(ring)
        var normal := normals[k]
        var roof := _f(-0.004,0.014)
        var top := mid+normal*roof
        var bevel := _f(0.019,0.058)
        var shade := Color(milk,seed_v,_f(0.18,0.76),0)
        var bright := Color(milk,seed_v,0.97,0)
        var uv := Vector2(count,total)
        for j in ring.size():
            var a := ring[j-1]
            var b := ring[j]
            var c := a.lerp(mid,bevel)+normal*0.013
            var d := b.lerp(mid,bevel)+normal*0.013
            gems.local_tri(top,c,d,normal,shade,uv)
            gems.local_tri(a,c,d,normal,bright,uv)
            gems.local_tri(a,d,b,normal,bright,uv)
    count+=1

func finish(root: Node3D,field: Field,label: String) -> void:
    if count==0: return
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/nativecu_guest.gdshader")
    field.bind(mat)
    planes.resize(ROW*LIMIT)
    mat.set_shader_parameter("boundaries",planes)
    mat.set_shader_parameter("kind",kind)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("etch",load("res://assets/astra/gold_etch.png"))
    mat.set_shader_parameter("rock",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    gems.finish(root,label,mat,"crystal")
