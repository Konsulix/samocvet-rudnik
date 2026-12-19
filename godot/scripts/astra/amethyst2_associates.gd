## Companion growths. All faces, including the bevels, are also planes in the
## material's ray hull. The scale along the growth axis varies per crystal.
extends RefCounted

const Arc := preload("res://scripts/astra/amethyst2_crescent.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/amethyst2_bed.gd")
const Point := preload("res://scripts/astra/amethyst2_point.gd")
const PLANES := 16

var rng := RandomNumberGenerator.new()
var bed: Bed
var quartz: Array[Point]
var honey := false
var data := Batch.new()
var faces: Array[PackedVector3Array] = []
var planes := PackedVector4Array()
var focus: Vector3
var has_focus := false

func _init(seed_v: int, vein: Bed, prisms: Array[Point], companion: String) -> void:
    rng.seed = seed_v ^ 0x61907aa2
    bed = vein
    quartz = prisms
    honey = companion=="calcite"
    if honey:
        _tooth()
        _pocket()
    else:
        _tablet()
        if bed is Arc: _rosette()
        else: _blades()

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _face(poly: PackedVector3Array) -> void:
    var n := (poly[1]-poly[0]).cross(poly[2]-poly[0]).normalized()
    if n.dot(poly[0]-Vector3.UP*0.49)<0: n = -n
    planes.append(Vector4(n.x,n.y,n.z,n.dot(poly[0])))
    faces.append(poly)

# The six alternating high and low shoulders of a scalenohedron.
func _tooth() -> void:
    var rim := PackedVector3Array()
    for i in 6:
        var a := TAU*i/6.0
        rim.append(Vector3(cos(a),0.23+0.211*(i%2),sin(a)))
    # Later cleavage truncates one end. The cut is oblique to the
    # scalenohedron and tilts with each crystal in the group.
    var top := PackedVector3Array()
    var cut := Vector3(0.275,1.0,-0.128)
    var width := 0.049+0.092*bed.flags.x
    for p in rim:
        top.append(Vector3.UP.lerp(p,width/(1.0-p.dot(cut))))
    for i in 6:
        _face(PackedVector3Array([top[i-1],top[i],rim[i],rim[i-1]]))
        _face(PackedVector3Array([Vector3.ZERO,rim[i-1],rim[i]]))
    _face(top)

# Two broad pinacoids and sloping, bevelled chisel terminations.
func _tablet() -> void:
    var shape := [Vector2(-1,0),Vector2(1,0),Vector2(1,0.81),
                  Vector2(0.39,1),Vector2(-0.49,1),Vector2(-1,0.86)]
    var front := PackedVector3Array()
    var back := PackedVector3Array()
    var rim := PackedVector3Array()
    for xy: Vector2 in shape:
        var p := Vector3(xy.x,xy.y,0)
        var q := p.lerp(Vector3(0,0.5,0),0.114)
        front.append(q+Vector3.BACK*0.293)
        back.append(q+Vector3.FORWARD*0.293)
        rim.append(p)
    _face(front)
    _face(back)
    for i in 6:
        _face(PackedVector3Array([rim[i-1],rim[i],front[i],front[i-1]]))
        _face(PackedVector3Array([rim[i-1],rim[i],back[i],back[i-1]]))

func _grow(p: Vector3, direction: Vector3, r: float, height: float, turn: float) -> void:
    var d := direction.normalized()
    data.origin = p
    data.frame = Basis(Quaternion(Vector3.UP,d))*Basis(Vector3.UP,turn)
    data.rotation = data.frame.get_rotation_quaternion()
    data.scale = r
    data.height = height/r
    var stretch := Vector3(1,height/r,1)
    var tint := Color(rng.randf(),rng.randf(),rng.randf(),1)
    var uv := Vector2(r,0)
    for i in faces.size():
        var poly := faces[i]
        var plane := planes[i]
        var outward := Vector3(plane.x,plane.y,plane.z)/stretch
        tint.a = 1.0 if (honey and i<12) or (not honey and i<2) else 0.0
        for k in range(2,poly.size()):
            data.local_tri(poly[0]*stretch,poly[k-1]*stretch,poly[k]*stretch,outward,tint,uv)
    if not has_focus:
        has_focus = true
        focus = p+d*height*0.71
    bed.contact(p+d*r*0.61,1.85*r,0.86)

func _pocket() -> void:
    var gem := bed.basis.transposed()*quartz[0].foot
    var hand := -1.0 if gem.x>0 else 1.0
    var a := PI/2-hand*_f(0.64,1.19)
    var count := rng.randi_range(7,11)
    var span := _f(0.59,0.815)
    var length := _f(0.653,0.89)*bed.size.y
    for i in count:
        var angle := a if not i else a+_f(-0.28,0.37)
        var rim := span if not i else span+_f(-0.118,0.068)
        var p := bed.polar(angle,bed.mouth*rim)
        var lean := _f(-0.52,0.52) if i else _f(-0.13,0.13)
        var d := bed.basis*Vector3(-cos(angle+lean),_f(0.43,0.84),-sin(angle+lean)).normalized()
        var reach := length if not i else length*_f(0.31,0.76)
        var r := reach*_f(0.187,0.271)
        _grow(p-d*r*0.77,d,r,reach,_f(-PI,PI))

# Pick a front shoulder with actual clearance. Test the prism axes at
# two heights so a low bridge cannot hide the entire spray of blades.
func _ledge() -> Vector2:
    var best := -INF
    var chosen := Vector2.ZERO
    var eye := Vector3(0,0.22,1).normalized()
    var prefer := -1 if rng.randf()<0.5 else 1
    var width := clampf(bed.size.x*0.61,0.46,0.79)
    for i in 64:
        var t := _f(0.23,1.40)
        var p := bed.polar(t if i%2==0 else PI-t,_f(0.50,0.845))
        var local := bed.basis.transposed()*p
        var distance := 1.0
        for gem in quartz:
            if gem.radius<0.064: continue
            var a := gem.foot
            var b := gem.tip()
            var q := Geometry3D.get_closest_point_to_segment(p+Vector3.UP*0.10,a,b)
            distance = minf(distance,q.distance_to(p+Vector3.UP*0.10)-gem.radius)
            var relative := q-p-Vector3.UP*0.19
            if relative.dot(eye)>0.0:
                distance = minf(distance,relative.cross(eye).length()-gem.radius)
        var score := -absf(distance-0.155)-0.44*absf(absf(p.x)-width)
        score += 0.089*prefer*p.x+0.34*p.z+_f(-0.046,0.046)
        if score>best:
            chosen = Vector2(local.x,local.z)
            best = score
    return chosen

func _blades() -> void:
    var centre := _ledge()
    var p := bed.at(centre)
    var hand := 1.0 if p.x>0 else -1.0
    var size := clampf(0.36*bed.size.x,0.32,0.487)*_f(0.88,1.126)
    var tilt := _f(-0.23,0.26)
    var bias := _f(-0.58,0.63)
    var count := rng.randi_range(14,22)
    for i in count:
        var u := _f(-0.97,1.0) if i>0 else 0.0
        var bend := _f(-0.28,0.46) if i>0 else 0.04
        var turn := bias+_f(-0.74,0.74)+u*0.36
        var d := Vector3(sin(tilt+u)*hand,cos(tilt+u),bend).normalized()
        var length := size if not i else size*_f(0.37,0.95)*(1.0-0.26*absf(u))
        var offset := Vector2(hand*u,bend*1.1)*size*0.24
        var start := bed.at(bed.on_ledge(centre+offset,0.056))
        var r := length*_f(0.139,0.287)
        _grow(start-d*r*0.69,d,r,length,turn)
    # Younger, irregular handfuls on the same fracture fill the gap down
    # to the contact. Leave the opposite side of the main spray exposed.
    var course := Vector2(-hand,_f(-0.65,0.39)).normalized()
    for i in rng.randi_range(2,4):
        var source := centre+course*size*_f(0.30,0.85)
        var lean := _f(-0.39,0.27)
        for j in rng.randi_range(6,12):
            var xz := bed.on_ledge(source+Vector2.from_angle(_f(-PI,PI))*_f(0.0,0.066),0.05)
            var direction := Vector3(lean+_f(-0.31,0.31),1.0,_f(0.14,0.88)).normalized()
            var reach := size*_f(0.179,0.519)
            _grow(bed.at(xz)-direction*0.041,direction,reach*_f(0.147,0.233),reach,_f(-1.39,1.29))

# A small rosette of the same tabular barite on the front of the lower
# horn. Grow out of the three-dimensional cut, following its curvature.
func _rosette() -> void:
    var crescent := bed as Arc
    var shell := crescent.arc
    var a := minf(5.52,shell.last-0.445)+_f(-0.114,0.097)
    var hand := shell.side
    var size := _f(0.223,0.318)
    var tilt := _f(-0.49,0.49)
    for j: int in [13,9,5]:
        var spread := float(j)/13.0
        for i in j:
            var turn := TAU*(i+_f(-0.206,0.206))/j+tilt
            var v := Vector2.from_angle(turn)
            var axis := Vector3(hand*v.x*spread,v.y*spread,1.19-0.87*spread).normalized()
            var t := a+v.y*0.075*spread
            var b := PI*0.559-v.x*0.157*spread
            var p := crescent.seat(shell.profile(t,b),Vector3.BACK)
            var length := size*_f(0.68,1.19)*(0.55+0.57*spread)
            var r := length*_f(0.293,0.448)
            _grow(p-axis*0.053,axis,r,length,_f(-0.38,0.48)+turn)

func finish(parent: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/amethyst2_associates.gdshader")
    mat.set_shader_parameter("fields",load(Bed.FIELDS))
    mat.set_shader_parameter("honey",honey)
    mat.set_shader_parameter("count",planes.size())
    planes.resize(PLANES)
    mat.set_shader_parameter("planes",planes)
    var label := "Calcite" if honey else "Barite"
    data.finish(parent,label,mat,label.to_lower())
