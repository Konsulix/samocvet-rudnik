## An azurite blade survives replacement by malachite. Use the same
## terminated, striated habit at two scales and change the substance.
extends RefCounted

const Poly := preload("res://scripts/astra/alex_poly.gd")
const Growth := preload("res://scripts/astra/malachite_growth.gd")
const Surface := preload("res://scripts/astra/malachite_surface.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const RIND := preload("res://assets/astra/malachite_rind.png")
const RIBBON := preload("res://assets/astra/malachite_ribbon.png")
const FRONT := Vector3(0,0.42,1)

static var surface_shader: Shader = load("res://shaders/astra/malachite_accessory.gdshader")

var g: Growth
var seed_tint: Color
var target: Surface
var focus := Vector3.ZERO

func _init(sd: int, parent: Growth, is_host: bool) -> void:
    g=Growth.new(sd ^ (0x184ca6 if is_host else 0x572d59),parent.bed,parent.injury)
    target=parent.shell if is_host else g.shell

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

func _root(ledge: Array, q: Vector2, width: float) -> Vector3:
    var p: Vector3 = ledge[0]
    if ledge[3]:
        # Inside the central crystal's foot. Never strand young blades
        # on the opposite side of a steep face.
        var delta := Vector3(q.x-p.x,0,q.y-p.z).limit_length(width*0.48)
        return p+delta-ledge[1]*width*0.31
    var rock := g.bed.pin(q)
    if not rock.is_finite() or absf(rock.y-p.y)>width: return Vector3.INF
    return rock

func azurite(ledge: Array, hand: float) -> void:
    var at: Vector3 = ledge[0]
    var style := g.rng.randi_range(0,2)
    var size := g.f(0.315,0.50)*(0.81 if ledge[3] else 1.0)
    var spread := g.f(0.61,1.08) if style==0 else (0.33 if style==1 else 1.26)
    var tilt := g.f(-0.26,0.19)+0.26*hand
    var towards := Vector3.BACK*(0.39 if ledge[3] else -0.032)
    var twist := g.f(-0.31,0.36)
    var w := g.f(0.16,0.26)*size*(1.22 if style==1 else 1.0)
    focus=_blade(at,Vector3(tilt,1,0)+towards,size,w,w*g.f(0.41,0.70),twist,g.injury)
    var count := g.rng.randi_range(7,13) if style==0 else (5 if style==1 else 17)
    for i in count:
        var a := 2.399963*i+twist
        var dir := Vector2(cos(a),sin(a))
        var s := g.f(0.41,1.13)
        var drift := Vector3(dir.x,0,dir.y)*spread*s
        var axis := (Vector3(tilt+drift.x,1.0,0.72*drift.z)+towards).normalized()
        var h := size*g.f(0.41,0.91)*(1.0-0.23*dir.y)
        var q := Vector2(at.x,at.z)+Vector2(drift.x,drift.z)*size*0.24
        var foot := _root(ledge,q,w)
        if not foot.is_finite(): continue
        var width := w*g.f(0.34,0.88)*(0.66 if style==2 else 1.0)
        var turn := twist+g.f(-0.79,0.76)
        _blade(foot,axis,h,width,width*g.f(0.35,0.92),turn,g.injury*g.rng.randf())
    # A short run of small crystals, rooted in rock, leads into the cluster.
    for i in g.rng.randi_range(9,17):
        var q := Vector2(at.x,at.z)+Vector2(hand*g.f(-0.49,0.51),g.f(-0.32,0.34))*size
        var foot := _root(ledge,q,w*0.94)
        if not foot.is_finite(): continue
        var axis := Vector3(g.f(-0.61,0.61),1.0,g.f(-0.28,0.59))
        var width := size*g.f(0.038,0.118)
        _blade(foot,axis,g.f(0.13,0.42)*size,width,width*g.f(0.43,1.0),g.f(-1.3,1.3),g.injury)

func chrysocolla(ledge: Array, hand: float) -> void:
    var at: Vector3 = ledge[0]
    var r := g.f(0.132,0.212)*(0.82 if ledge[3] else 1.0)
    if ledge[3]: at+=(Vector3.BACK*0.23+ledge[1]*0.095)*r
    g.kidney(at,r,g.f(0.88,1.33),27,10)
    focus=at+FRONT*r*0.82
    var fall := g.f(-0.71,0.32)
    for i in 12:
        var u := g.f(-1.35,1.29)
        var q := Vector2(at.x,at.z)+Vector2(u*hand,g.f(-0.63,0.52)+u*fall)*r
        var foot := _root(ledge,q,r)
        if not foot.is_finite(): continue
        g.kidney(foot,r*g.f(0.17,0.56),g.f(0.61,1.36),14,g.rng.randi_range(1,4))

func finish(root: Node3D, name_v: String, field: Field) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=surface_shader
    mat.set_shader_parameter("azure",name_v=="azurite")
    mat.set_shader_parameter("rind",RIND)
    mat.set_shader_parameter("ribbon",RIBBON)
    field.bind(mat)
    target.finish(root,name_v.capitalize(),mat)
