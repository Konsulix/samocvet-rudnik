## Small milky quartz sprays or spear-twinned marcasite. The group is
## chosen after the fronts and the late siderite overgrowth are complete.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Host := preload("res://scripts/astra/siderite_host.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Piece := preload("res://scripts/astra/copper_piece.gd")
const SCALE := 20.

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var pin := []
var metal: bool
var piece: Piece
var wall: Host
var bed: Basis
var eye := Vector3(.045,.191,.981).normalized()
var top := Vector2.ZERO
var base := Vector3.ZERO
var direction: Vector3
var side: float
var main_length: float

func _init(sd: int, kind: int, stone: Host, bodies: Batch) -> void:
    rng.seed = sd ^ 0x14dc1261
    metal = kind==2
    wall = stone
    bed = wall.frame
    main_length = _f(.241,.368) if metal else _f(.422,.562)
    if wall.section: main_length *= .765
    _site(bodies)
    if metal: _cockscomb()
    else: _quartz(sd)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _site(bodies: Batch) -> void:
    var survey := TriangleMesh.new()
    survey.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*bodies.positions)
    var best := -INF
    var first := -1. if rng.randf()<.5 else 1.
    # Of the exposed ledges favour the one where the root, shaft and
    # termination are in clear view. Look through the front, not the top.
    for j in 52:
        var sign_v := first if j<28 else -first
        var theta := _f(.064,1.31)
        var r := _f(.56,.799) if wall.section else _f(.583,.864)
        var xz := Vector2(sign_v*cos(theta)*wall.radii.x,sin(theta)*wall.radii.z)*r
        var hit := wall.sample_at(xz.x,xz.y)
        if hit.is_empty(): continue
        var p: Vector3 = bed*hit.position
        var normal: Vector3 = bed*hit.normal
        var axis := (Vector3.UP*.78+bed.y*.426+Vector3.BACK*.14+normal*.197+
                Vector3.RIGHT*sign_v*_f(.26,.64)).normalized()
        var score := .93*normal.dot(axis)+.36*normal.dot(eye)+.58*p.z
        score -= 2.8*maxf(0.,r-.704)
        score += .22 if sign_v==first else .0
        score -= .68*absf(absf(p.x)-.546)
        for t: float in [.088,.44,.76,.978]:
            var test := p+axis*(main_length*t)
            if survey.intersect_ray(test*SCALE,eye).is_empty(): score += .53
            if survey.intersect_ray(test*SCALE,-axis).is_empty(): score += .043
        var across := Vector3.RIGHT*.073
        for sign_x: float in [-1.,1.]:
            var test := p+axis*main_length*.42+across*sign_x
            if survey.intersect_ray(test*SCALE,eye).is_empty(): score+=.31
        if score<=best: continue
        best = score
        base = p
        top = xz
        direction = axis
        side = sign_v

func _seat(angle: float, radius: float) -> Vector3:
    var xz := top+Vector2.from_angle(angle)*radius
    var hit := wall.sample_at(xz.x,xz.y)
    if hit.is_empty(): return base
    return bed*hit.position

func _axes(up: Vector3, turn: float) -> Basis:
    var y := up.normalized()
    var x := y.cross(Vector3.BACK).normalized()
    x = x.rotated(y,turn)
    return Basis(x,y,x.cross(y))

func _join(prev: PackedVector3Array, ring: PackedVector3Array, tint: Color, phase: float) -> void:
    for i in ring.size():
        # A clipped tip can be entirely to one side of its stem.
        # The wide shoulder still gives the correct outward direction.
        var outward := prev[i-1]+prev[i]
        outward.y = .0
        mesh.local_tri(prev[i-1],prev[i],ring[i],outward,tint,Vector2(phase,float(i)))
        mesh.local_tri(prev[i-1],ring[i],ring[i-1],outward,tint,Vector2(phase,float(i)))

func _point(at: Vector3, frame: Basis, length_v: float, width: float, leader: bool) -> void:
    mesh.origin = at
    mesh.frame = frame
    mesh.rotation = frame.get_rotation_quaternion()
    mesh.scale = length_v
    mesh.height = length_v
    var tone := Color(_f(.21,.89),_f(.07,.87),rng.randf(),1.)
    var ring := PackedVector3Array()
    var shoulder := PackedVector3Array()
    var neck := PackedVector3Array()
    var count := 4
    var stretch := _f(.294,.561)
    var waist := _f(.496,.677)
    var tip := Vector3(_f(-.19,.19)*width,1.,width*_f(-.125,.089))
    var base_v := Vector3(0.,-.265,0.)
    var cut := _f(.169,.429) if rng.randf()<.215 else _f(.016,.14)
    var longest := -INF
    for i in count:
        var phi := i*TAU/count
        var p := Vector3(cos(phi),0.,sin(phi)*stretch)*width*_f(.93,1.08)
        ring.append(base_v+p*.59)
        var high := p+Vector3.UP*(waist+_f(-.044,.044))
        if i%2==1: high.y -= _f(.034,.12)
        shoulder.append(high)
        neck.append(tip.lerp(high,cut))
        var front := (frame*p).dot(eye)
        if leader and front>longest:
            longest = front
            var seat := high
            pin = [at+frame*seat*length_v,frame*p.normalized()]
    _join(ring,shoulder,tone,.0)
    _join(shoulder,neck,tone,1.)
    for i in count:
        mesh.local_tri(base_v,ring[i-1],ring[i],Vector3.DOWN,tone,Vector2.ZERO)
        mesh.local_tri(tip.lerp(Vector3.UP*waist,cut),neck[i-1],neck[i],Vector3.UP,tone,Vector2(2.,float(i)))

# Keep the companion's crystal planes and shader in quartz space.
# Contact shadow, mass and the callout use the transformed triangles.
func _quartz(sd: int) -> void:
    var frame := Transform3D(_axes(direction,_f(-.37,.48)),base-direction*main_length*.078)
    piece = Piece.new(Quartz,sd,main_length*.567,frame)
    mesh = piece.facets()
    # Keep quartz's own ray and geometry. Its per-prism haze is
    # the distinguishing feature of the milky variety.
    var mat := piece.mesh.surface_get_material(0) as ShaderMaterial
    var traits: PackedVector4Array = mat.get_shader_parameter("traits")
    for i in int(mat.get_shader_parameter("count")):
        traits[i].z = .784+.32*traits[i].z
    mat.set_shader_parameter("traits",traits)
    mat.set_shader_parameter("quartz_tint",.481)
    var best := -INF
    for i in range(0,mesh.positions.size(),3):
        var n := mesh.normals[i]
        if n.dot(eye)<.08: continue
        var p := (mesh.positions[i]+mesh.positions[i+1]+mesh.positions[i+2])/3.
        var score := p.dot(direction)+.34*p.dot(eye)+.073*n.dot(eye)
        if score>best:
            best=score
            pin=[p,n]

func _cockscomb() -> void:
    var turn := _f(-.28,.431)
    var ridge := direction.rotated(Vector3.BACK,side*_f(-.18,.34))
    _point(base,_axes(ridge,turn),main_length,_f(.281,.392),true)
    for j in 4:
        var phi := float(j)*1.517+turn
        var at := _seat(phi,_f(.049,.179))
        var azimuth := _f(-.741,.719)
        var length_v := main_length*(.876-.092*j)
        var count := rng.randi_range(5,9)
        for i in count:
            var u := 2.*i/(count-1.)-1.
            var y := ridge.rotated(Vector3.BACK,azimuth+u*.749)
            y = y.rotated(Vector3.RIGHT,_f(-.26,.32))
            var h := length_v*_f(.68,1.04)*(1.-.29*absf(u))
            _point(at,_axes(y,turn+_f(-.28,.28)),h,_f(.203,.342),false)
    for i in rng.randi_range(18,33):
        var phi := _f(-PI,PI)
        var y := ridge.rotated(Vector3.BACK,_f(-1.22,1.22))
        _point(_seat(phi,_f(.082,.216)),_axes(y,_f(-.73,.79)),
                main_length*_f(.13,.41),_f(.34,.586),false)

func finish(parent: Node3D, silt: Texture2D) -> void:
    if piece:
        piece.finish(parent,"Milky points","quartz")
        return
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/siderite_guest.gdshader")
    mat.set_shader_parameter("silt",silt)
    mesh.finish(parent,"Spear twins",mat,"marcasite")
