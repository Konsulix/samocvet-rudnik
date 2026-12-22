## Malachite pseudomorphs retain the shape of the replaced tablets.
extends RefCounted

const Poly := preload("res://scripts/astra/alex_poly.gd")
const Growth := preload("res://scripts/astra/malachite_growth.gd")
const Surface := preload("res://scripts/astra/malachite_surface.gd")
var g: Growth
var seed_tint: Color
var target: Surface
var focus := Vector3.ZERO

func _init(sd: int, parent: Growth) -> void:
    g=Growth.new(sd ^ 0x184ca6,parent.bed,parent.injury)
    target=parent.shell

# Give each face a narrow weathered bevel and a faint bow from the
# centre. Breaks retain their positions in the original crystal axes.
func _face(poly: PackedVector3Array, n: Vector3, origin: Vector3, basis: Basis, fresh: bool) -> void:
    var tone := seed_tint
    if fresh:
        tone.g*=0.43
        tone.b=0.76
    var lip := tone
    lip.g=minf(1.0,lip.g+0.23)
    lip.b+=0.12
    var c := Poly.mean(poly)
    var mid := c+n*(0.014+0.028*seed_tint.r)
    var v := target.vertex(origin+basis*mid,tone,mid,Growth.Habit.PSEUDO)
    var inner := PackedInt32Array()
    var bevel := PackedInt32Array()
    var outer := PackedInt32Array()
    for q in poly:
        var cut := q.lerp(c,0.048)+n*0.013
        inner.append(target.vertex(origin+basis*cut,tone,cut,Growth.Habit.PSEUDO))
        bevel.append(target.vertex(origin+basis*cut,lip,cut,Growth.Habit.PSEUDO))
        outer.append(target.vertex(origin+basis*q,lip,q,Growth.Habit.PSEUDO))
    for j in poly.size():
        target.triangle(v,inner[j],inner[j-1])
        target.triangle(bevel[j-1],bevel[j],outer[j])
        target.triangle(bevel[j-1],outer[j],outer[j-1])

func _blade(foot: Vector3, axis: Vector3, h: float, w: float, d: float, twist: float, shock: float) -> Vector3:
    var cut := Poly.new()
    var rake := g.f(0.13,0.37)
    var flint := g.f(-0.096,0.096)
    for sx: float in [-1,1]:
        for sz: float in [-1,1]:
            cut.cut(Vector3(sx,flint,sz*g.f(0.52,0.89)),g.f(1.08,1.43))
    cut.cut(Vector3(rake,1,-0.084),g.f(0.79,0.95))
    cut.cut(Vector3(-0.41,1,g.f(-0.047,0.163)),g.f(1.079,1.29))
    cut.cut(Vector3(-0.05,1,g.f(0.26,0.39)),g.f(0.92,1.08))
    cut.cut(Vector3(-0.22,-1.0,0.081),0.83)
    var old := cut.faces.size()
    var defect := g.f(0.03,0.26)
    cut.cut(Vector3(0.42,1.0,0.39),1.31-defect-1.08*shock)
    cut.cut(Vector3(-0.36,0.69,0.82),1.47-defect-0.92*shock)
    cut.cut(Vector3(-1,0.11,0.68),1.58-defect-0.29*shock)
    var pose := Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis(Vector3.UP,twist)
    var basis := pose*Basis(Vector3(w,0,0),Vector3(0,h*0.58,0),Vector3(w*0.18,0,d))
    var origin := foot+pose.y*h*0.409
    seed_tint=Color(g.f(0.12,0.89),g.f(0.27,0.74),0,g.rng.randf())
    var best := -INF
    var tip := origin
    for i in cut.faces.size():
        var poly := cut.faces[i]
        if poly.size()<3: continue
        _face(poly,cut.planes[i].normal,origin,basis,i>=old)
        for q in poly:
            var p := origin+basis*q
            var pick := p.y+0.58*p.z
            if pick>best:
                best=pick
                tip=p
    target.seal()
    return tip

# Groups of unequal blades share one strike but the smaller ones diverge
# towards the foot. The replacing crust eats into the bottom third.
func casts(parent: Growth) -> void:
    var hand := parent.hand
    var twist := g.f(-0.44,0.43)
    var length := g.f(1.33,1.84)
    var span := g.f(0.238,0.397)
    var base := g.base(-hand*g.f(0.095,0.253),-0.15)
    var aim := Vector3(-hand*g.f(0.04,0.41),1,g.f(-0.11,0.04)).normalized()
    focus=_blade(base,aim,length,span,span*g.f(0.38,0.69),twist,g.injury)
    for j in g.rng.randi_range(1,3):
        var offset := Basis(Vector3.UP,twist)*Vector3(span*g.f(-0.39,0.43),0,span*(0.44+0.29*j))
        _blade(base+offset,aim+Vector3(g.f(-0.09,0.09),0,0.038*j),length*g.f(0.52,0.89),
                span*g.f(0.37,0.87),span*0.19,twist+g.f(-0.14,0.14),g.injury*g.f(0.35,1.0))
    var spread := g.f(0.56,0.98)
    var count := g.rng.randi_range(5,9)
    for i in count:
        var a := i*2.399963+twist
        var x := hand*(0.31 if i==0 else 0.47*cos(a))
        var z := 0.27*sin(a)-0.055
        var tilt := Vector3((x*1.72+hand*0.19)*spread,1.0,z+g.f(-0.15,0.16))
        var w := span*g.f(0.31,0.84)
        var height := length*(g.f(0.66,0.86) if i==0 else g.f(0.22,0.60))
        var at := g.base(x,z)
        var yaw := twist+g.f(-0.84,0.84)
        _blade(at,tilt,height,w,w*g.f(0.38,0.71),yaw,g.injury)
        if i%2==0:
            _blade(at+Vector3.BACK*w*0.43,tilt+Vector3(0.067,0,0.19),height*0.71,w*0.71,w*0.44,
                    yaw+0.12,g.injury*0.78)
    parent.focus=focus
    parent.carpet(g.f(0.171,0.253),g.rng.randi_range(16,25),0.242,0.71)
