## Mica books and schorl use the same local vertex format, but the
## cleavage of the first and the striated trigonal habit of the second
## have independent geometry, material response and seed streams.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Group := preload("res://scripts/astra/aquamarine_group.gd")
const Bed := preload("res://scripts/astra/aquamarine_bed.gd")
const EYE := Vector3(0,0.27,1)
const SURFACE := preload("res://shaders/astra/aquamarine_guests.gdshader")
var body := Batch.new()
var anchors := {}
var _rng: RandomNumberGenerator
var _bed: Bed
var _block := TriangleMesh.new()
var _id := 0
var _claimed := PackedVector3Array()
var _volumes := Vector2.ZERO

func _init(sd: int, group: Group) -> void:
    var lot:=group.recipe
    if not (lot.badges.has(Roll.MICA) or lot.badges.has(Roll.SCHORL)): return
    _bed=group.bed
    _block.create_from_faces(group.glass.positions)
    # Reserve the old ledge even with mica off so adjacent schorl stays put.
    if lot.mica_site:
        _rng=Roll.stream(sd,0x297bee0)
        var r:=_f(0.171,0.264)
        var p:=_place(lot.hand,r,0.16)
        if lot.badges.has(Roll.MICA):
            _books(p,r)
            anchors[Roll.MICA]=[_pin(0,p+Vector3.UP*r*0.68)]
            _volumes.x=body.volume()
    if lot.badges.has(Roll.SCHORL):
        _rng=Roll.stream(sd,0x7925427)
        var r:=_f(0.098,0.162)
        var h:=_f(0.591,1.08)
        var p:=_place(-lot.hand,1.17*r,h*0.7)
        var first:=body.positions.size()
        _schorl(p,r,h)
        anchors[Roll.SCHORL]=[_pin(first,p+Vector3.UP*h*0.75)]
        _volumes.y=body.volume()-_volumes.x

func _f(low: float,high: float) -> float:
    return _rng.randf_range(low,high)

# A stone's own companion is present before the independent empty game
# slot is surveyed. Prefer a ledge whose upper half is clear in the card.
func _place(side: float,r: float,h: float) -> Vector3:
    var best:=-INF
    var where:=Vector3.ZERO
    for i in 45:
        var sign_v:=side if i<32 else -side
        var q:=_bed.extent*Vector2(sign_v*_f(0.18,0.81),_f(0.053,0.78))
        var row:=_bed.hit(q)
        if row.is_empty(): continue
        var p: Vector3=row.position/Bed.SCALE
        var v:=p+Vector3.UP*h
        var eye:=EYE*4.0
        var score: float=0.46*row.normal.y+q.y*0.46+absf(q.x)*0.46
        if sign_v==side: score+=0.45
        if not _block.intersect_segment(v,v+eye).is_empty(): score-=2.4
        if not _block.intersect_segment(p-Vector3.UP*0.17,p+Vector3.UP*h*1.25).is_empty(): score-=0.87
        if not Geometry2D.is_point_in_polygon(q+q.normalized()*r*0.43,_bed.outline): score-=0.71
        for other in _claimed:
            if other.distance_to(p)<r+0.29: score-=3.0
        if score>best:
            where=p
            best=score
    _claimed.append(where)
    return where

func _pin(first: int, target: Vector3) -> Array:
    var best:=-INF
    var result:=[]
    for i in range(first,body.positions.size(),3):
        var n:=body.normals[i]
        if n.dot(EYE)<0.14: continue
        var p:=(body.positions[i]+body.positions[i+1]+body.positions[i+2])/3.0
        var score:=0.22*n.dot(EYE)+0.48*p.z-p.distance_to(target)
        if score<=best or not _block.intersect_segment(p,p+EYE*3.0).is_empty(): continue
        result=[p,n]
        best=score
    if result.is_empty(): result=[body.positions[first],body.normals[first]]
    return result

func _start(p: Vector3, axes: Basis, r: float, height: float) -> void:
    body.frame=axes
    body.rotation=axes.get_rotation_quaternion()
    body.origin=p
    body.scale=r
    body.height=height
    _id+=1

func _band(a: PackedVector3Array,b: PackedVector3Array,c: Color) -> void:
    var uv:=Vector2(_id,body.scale)
    for i in a.size():
        var outer:=a[i]+a[i-1]
        outer.y=0.0
        body.local_tri(a[i-1],a[i],b[i],outer,c,uv)
        body.local_tri(a[i-1],b[i],b[i-1],outer,c,uv)

func _lid(points: PackedVector3Array,n: Vector3,c: Color) -> void:
    var uv:=Vector2(_id,body.scale)
    var center:=Vector3.ZERO
    for p in points: center+=p
    center/=points.size()
    for i in points.size():
        body.local_tri(center,points[i-1],points[i],n,c,uv)

func _books(p: Vector3,r: float) -> void:
    var az:=_f(-0.88,0.88)
    var tilt:=_f(0.68,1.27)
    var boxes:=_rng.randi_range(2,4)
    for j in boxes:
        var base:=p
        var scale_v:=r
        if j>0:
            var u:=Vector2.from_angle(az+j*2.39)*r*_f(0.88,1.74)
            base=_bed.point(Vector2(p.x,p.z)+u)
            if base==Vector3.INF: continue
            scale_v*=_f(0.38,0.75)
        var axes:=Basis(Vector3.UP,az+_f(-0.57,0.57))*Basis(Vector3.RIGHT,tilt+_f(-0.31,0.37))
        var sheets:=_rng.randi_range(11,21)
        var seam:=_f(0.59,1.21)/sheets
        var length:=_f(0.62,1.08)
        var spin:=_f(0,TAU)
        var body_tone:=_f(0.10,0.79)
        var corners:=PackedVector3Array()
        for i in 6:
            var angle:=i*TAU/6.0+_f(-0.132,0.132)
            corners.append(Vector3(cos(angle),0,sin(angle)*length)*_f(0.81,1.12))
        var profile:=PackedVector3Array()
        for i in 6:
            var bevel:=_f(0.024,0.24)
            profile.append(corners[i].lerp(corners[i-1],bevel))
            profile.append(corners[i].lerp(corners[(i+1)%6],bevel*_f(0.57,1.13)))
        var origin:=base-axes.y*scale_v*0.34
        var offset:=0.0
        var split:=_f(0.49,0.88)
        for i in sheets:
            var f:=float(i)/sheets
            if f>split: offset=0.15
            var drift:=axes.x*(0.09*f+offset+_f(-0.063,0.063))+axes.z*_f(-0.059,0.059)
            var lift:=pow(f,4.0)*_f(0.04,0.27)+_f(-0.024,0.024)
            var local:=axes*Basis(Vector3.UP,spin+offset+_f(-0.083,0.083))*Basis(Vector3.RIGHT,lift)
            var s:=scale_v*_f(0.81,1.16)*(1.0-0.18*pow(f,5.0))
            var thickness:=seam*_f(0.44,1.63)
            var h:=thickness*scale_v/s*_f(1.02,1.22)
            _start(origin+drift*scale_v,local,s,h)
            var low:=PackedVector3Array()
            var high:=PackedVector3Array()
            for v in profile:
                var edge:=v*_f(0.911,1.058)
                low.append(edge)
                high.append(edge*0.981+Vector3.UP*h)
            var tint:=Color(body_tone+_f(-0.075,0.092),1.0,0.0,0.42+0.57*f)
            _lid(low,Vector3.DOWN,tint)
            _band(low,high,tint)
            tint.b=1.0
            _lid(high,Vector3.UP,tint)
            origin+=axes.y*thickness*scale_v
        _bed.shade(base,scale_v*1.54,0.83)

func _schorl(p: Vector3, r: float, length: float) -> void:
    var side:=1.0 if p.x>0 else -1.0
    var az:=_f(0.05,0.63)
    var number:=_rng.randi_range(4,8)
    for j in number:
        var base:=p
        var s:=r
        var h:=length
        var angle:=az
        if j>0:
            var u:=Vector2.from_angle(j*2.39)*r*_f(0.68,1.91)
            base=_bed.point(Vector2(p.x,p.z)+u)
            if base==Vector3.INF: continue
            s*=_f(0.27,0.81)
            h*=_f(0.25,0.79)
            angle+=_f(-0.35,0.53)
        var axis:=Vector3(side*sin(angle),cos(angle),_f(-0.17,0.36)).normalized()
        var basis:=Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,_f(0.0,2.1))
        var unit:=(h+s*0.88)/s
        _start(base-axis*s*0.88,basis,s,unit)
        var low:=PackedVector3Array()
        var ridge:=PackedVector3Array()
        var point:=PackedVector3Array()
        var tip:=_f(0.17,0.49)
        var bite:=_f(-0.28,0.28)
        for i in 18:
            var a:=i*TAU/18.0
            var v:=Vector3(cos(a),0,sin(a))*(0.872+0.112*cos(3*a)+_f(-0.043,0.043))
            low.append(v*_f(0.98,1.054))
            ridge.append(v+Vector3.UP*(unit-tip+bite*v.x))
            point.append(v*0.67+Vector3.UP*(unit+bite*v.x*0.67))
        var tint:=Color(_rng.randf(),0.0,0.0,1.0)
        _lid(low,Vector3.DOWN,tint)
        _band(low,ridge,tint)
        tint.b=0.56
        _band(ridge,point,tint)
        tint.b=1.0
        _lid(point,Vector3.UP,tint)
        _bed.shade(base,s*1.72,0.85)

func finish(root: Node3D) -> void:
    if body.positions.is_empty(): return
    var mat:=ShaderMaterial.new()
    mat.shader=SURFACE
    mat.set_shader_parameter("grain",Bed.FIELD)
    mat.set_shader_parameter("steps",preload("res://assets/astra/aquamarine_growth.png"))
    body.finish(root,"Associates",mat,"crystal")
