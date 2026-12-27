## Two small associates. A ray survey finds a visible patch on either
## the front of a tablet or the edge of the matrix. Every crystal in
## the patch starts at a separate, measured contact.
extends RefCounted

const Plan := preload("res://scripts/astra/barite_plan.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Solid := preload("res://scripts/astra/barite_solid.gd")
const SCALE := Bed.RAY_SCALE
const EYE := Vector3(0,0.19988,0.97982)
static var _shader: Shader = load("res://shaders/astra/barite_guest.gdshader")

var batch := Batch.new()
var survey := TriangleMesh.new()
var rng: RandomNumberGenerator
var bed: Bed
var red: bool
var key: String
var focus: Vector3
var contact := PackedVector4Array()
var serial := 0


func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)


func _hit(screen: Vector2) -> Array:
    var plane := Vector3(screen.x,screen.y,0.38)
    var a := (plane+EYE*3.0)*SCALE
    var b := (plane-EYE*3.0)*SCALE
    var stone := bed.survey.intersect_segment(a,b)
    var spar := bed.cast.intersect_segment(a,b)
    if stone.is_empty() and spar.is_empty():
        return []
    var mineral := stone.is_empty() or (not spar.is_empty() and
        a.distance_squared_to(spar.position) < a.distance_squared_to(stone.position))
    var hit := spar if mineral else stone
    return [hit.position/SCALE,hit.normal,mineral]


func _site(side: float) -> Vector2:
    var best := -INF
    var center := Vector2.ZERO
    var goal := Vector2(side*0.43,0.24 if red else 0.03)
    for i in 64:
        var uv := goal+Vector2(_range(-0.49,0.49),_range(-0.28,0.29))
        var hit := _hit(uv)
        if hit.is_empty():
            continue
        var p: Vector3 = hit[0]
        var n: Vector3 = hit[1]
        var score := -uv.distance_to(goal) + n.dot(EYE)*0.37 + p.z*0.21
        if red == hit[2]:
            score += 0.29
        if p.y>0.62 or p.y< -0.22:
            score -= 0.94
        for delta: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
            var near := _hit(uv+delta*0.084)
            if not near.is_empty() and p.distance_squared_to(near[0])<0.0225:
                score += 0.101
        if score>best:
            best = score
            center = uv
    return center


func _init(plan: Plan, host: Bed) -> void:
    bed = host
    red = plan.guest==Plan.Guest.VANADINITE
    key = Plan.GUESTS[plan.guest]
    rng = plan.dice(0x3394ba)
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var target := _site(side)
    var radius := _range(0.073,0.099) if red else _range(0.087,0.119)
    var direction := Vector2.from_angle(_range(-0.97,0.97))
    var count := rng.randi_range(10,18)
    var twist := rng.randf()*TAU
    var used := PackedVector3Array()
    contact.resize(4)
    for i in count:
        var far := _range(-0.24,0.24)*direction
        var across := _range(-0.105,0.105)*direction.orthogonal()
        var at := target if i==0 else target+far+across
        var hit := _hit(at)
        if hit.is_empty():
            continue
        var p: Vector3 = hit[0]
        var n: Vector3 = hit[1]
        var r := radius if i==0 else radius*_range(0.43,0.87)*(1.0-i*0.49/count)
        if i>0 and (p.distance_to(focus)>0.42 or n.dot(EYE)<0.14):
            continue
        var separated := true
        for x in used:
            if x.distance_to(p)<r*0.94:
                separated = false
                break
        if not separated:
            continue
        var out := (n*_range(0.52,0.91)+Vector3(_range(-0.36,0.36),
            _range(0.28,0.88),0.17)).normalized()
        if out.dot(n)<0.21: out = n
        var axis := Basis(Quaternion(Vector3.UP,out))*Basis(Vector3.UP,twist+_range(-1.4,1.4))
        if red:
            _barrel(p,axis,r)
        else:
            r *= lerpf(1.16,1.055,smoothstep(0.074,0.12,r))
            _brass(p,axis,r)
        used.append(p)
        if serial==0:
            focus = p+out*r*0.33
        if serial < 4:
            contact[serial] = Vector4(p.x,p.y,p.z,r*1.72)
        serial += 1
    survey.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*batch.positions)


func _tri(a: Vector3,b: Vector3,c: Vector3,n: Vector3,color: Color,kind: float) -> void:
    batch.local_tri(a,b,c,n,color,Vector2(kind,serial))


# Short, honey-red hexagons. A true terraced hollow in some upper
# faces is bounded by an upper rim, six inward walls and a dark floor.
func _barrel(p: Vector3,axes: Basis,r: float) -> void:
    var h := _range(0.90,1.69)
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.origin = p-axes.y*r*0.38
    batch.scale = r
    batch.height = h
    var hollow := rng.randf()<0.47
    var pigment := Color(rng.randf(),rng.randf(),0.0,1.0)
    var tip := 0.71+0.179*pigment.g
    var rings := [Vector2(0.83,0),Vector2(1.0,0.11),Vector2(1.0,h-0.20),
        Vector2(0.92,h-0.046),Vector2(tip,h)]
    if hollow:
        rings.append_array([Vector2(0.53,h),Vector2(0.48,h-0.08),Vector2(0.38,h-0.15)])
    var v := PackedVector3Array()
    for i in 6:
        var xy := Vector2.from_angle(i*TAU/6)
        v.append(Vector3(xy.x,0,xy.y)*_range(0.90,1.09))
    for j in rings.size()-1:
        var a: Vector2 = rings[j]
        var b: Vector2 = rings[j+1]
        var radial := 1.0 if j<4 else (-1.0 if j>4 else 0.0)
        var kind := 0.0 if j==1 else (1.0 if j!=4 else 2.0)
        for i in 6:
            var u := v[i]
            var w := v[(i+1)%6]
            var a0 := u*a.x+Vector3.UP*a.y
            var a1 := w*a.x+Vector3.UP*a.y
            var b0 := u*b.x+Vector3.UP*b.y
            var b1 := w*b.x+Vector3.UP*b.y
            var normal := radial*(u+w)+Vector3.UP*(a.x-b.x)
            _tri(a0,b0,a1,normal,pigment,kind)
            _tri(b0,b1,a1,normal,pigment,kind)
    var top: Vector2 = rings[-1]
    var center := Vector3.UP*top.y
    for i in 6:
        var a := v[i]
        var b := v[(i+1)%6]
        _tri(Vector3.ZERO,a*0.83,b*0.83,Vector3.DOWN,pigment,0)
        _tri(center,center+a*top.x,center+b*top.x,Vector3.UP,pigment,3.0 if hollow else 2.0)


# On a long edge, slip in a narrow face halfway between the adjacent
# normals. Survey the original hull first so the cuts stay independent.
static func _brass_bevels(solid: Solid, depth: float) -> void:
    var planes := PackedVector4Array()
    for i in solid.faces.size():
        var f := solid.faces[i]
        var a := f.loop[-1]
        for b in f.loop:
            if a.distance_squared_to(b)>0.26:
                for j in range(i+1,solid.faces.size()):
                    var g := solid.faces[j]
                    var margin := g.n.dot(g.loop[0])
                    if absf(g.n.dot(a)-margin)>0.00001 or absf(g.n.dot(b)-margin)>0.00001:
                        continue
                    var angle := f.n.dot(g.n)
                    if angle>0.88: continue
                    var n := (f.n+g.n).normalized()
                    var inset := depth*sqrt((1.0-angle)*0.5)
                    planes.append(Vector4(n.x,n.y,n.z,n.dot(a)-inset))
                    break
            a = b
    for plane in planes:
        solid.cut(Vector3(plane.x,plane.y,plane.z),plane.w,2)

# The broad faces of a truncated disphenoid carry bands of tarnish.
func _brass(p: Vector3,axes: Basis,r: float) -> void:
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.origin = p+axes.y*r*0.29
    batch.scale = r
    batch.height = 1.0
    var h := _range(0.78,1.04)
    var solid := Solid.new(Vector3(0.92,h,0.97))
    var pigment := Color(rng.randf(),rng.randf(),1.0,1.0)
    for i in 4:
        var point := Vector2.from_angle(i*PI*0.5+0.21)
        var s := 1 if i%2==0 else -1
        solid.cut(Vector3(point.x,s*0.71,point.y),_range(0.69,0.79))
        solid.cut(Vector3(point.x,-s*0.56,point.y),_range(0.97,1.22),1)
    if r>0.066:
        _brass_bevels(solid,0.054+0.026*pigment.g)
    for f in solid.faces:
        for i in range(2,f.loop.size()):
            _tri(f.loop[0],f.loop[i-1],f.loop[i],f.n,pigment,f.kind)


func attach(parent: Node3D, gem: ShaderMaterial, grown: Dictionary, atlas: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = _shader
    mat.set_shader_parameter("satin",atlas)
    batch.finish(parent,"Guests",mat,key)
    gem.set_shader_parameter("contact_points",contact)
    bed.material.set_shader_parameter("contact_points",contact)
    grown[key] = [[focus,EYE.normalized()]]
