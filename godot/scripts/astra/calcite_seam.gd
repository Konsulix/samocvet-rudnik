## Composition and palette. Rock, wear and growth have independent streams
## so that detailing a facet does not rearrange its neighbours.
extends RefCounted

const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Host := preload("res://scripts/astra/calcite_host.gd")
const Form := Habit.Form
const MAX_GEMS := 10

enum Group { CREST, LANCE, TWIN, STEPS, SPAR, VUG }
enum Body { HONEY, ROSE, TIDE, BLUE, FIG, CLEAR }
enum Deposit { NONE, HEMATITE, OXIDE, MILK }
enum Companion { NONE, AZURITE, COPPER }
const GROUP_NAMES := ["Dogtooth","Double point","Swallowtail","Nailheads","Iceland spar","Vug"]
const DEPOSIT_NAMES := ["","Iron ghost","Ink fern","Snow bands"]
const COMPANION_NAMES := ["","Azurite","Copper lace"]
# Transmission across one unit of the early and late growth, and backdrop.
const COLOURS := [
    [Vector3(0.94,0.255,0.024),Vector3(1.0,0.759,0.32),Color("b06929")],
    [Vector3(0.91,0.17,0.22),Vector3(1.0,0.715,0.59),Color("aa4556")],
    [Vector3(0.033,0.52,0.365),Vector3(0.59,0.995,0.82),Color("168976")],
    [Vector3(0.087,0.398,0.81),Vector3(0.57,0.945,0.97),Color("4071a9")],
    [Vector3(0.34,0.112,0.286),Vector3(0.976,0.669,0.391),Color("905575")],
    [Vector3(0.746,0.847,0.91),Vector3(0.976,0.958,0.905),Color("547898")],
]

var bed: Host
var gems: Array[Habit] = []
var rng := RandomNumberGenerator.new()
var scars := RandomNumberGenerator.new()
var group: Group
var body: Body
var deposit: Deposit
var companion: Companion
var hand: float
var wear: float
var density: float
var core: Vector3
var rim: Vector3
var glow: Color
var ink: Vector4

func _init(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x384fd91
    scars.seed = seed_v ^ 0x79088d6
    var rolls := RandomNumberGenerator.new()
    rolls.seed = seed_v ^ 0x15502ab9
    var h := rolls.randf()
    if h<0.30: group = Group.CREST
    elif h<0.47: group = Group.LANCE
    elif h<0.62: group = Group.TWIN
    elif h<0.77: group = Group.STEPS
    elif h<0.91: group = Group.SPAR
    else: group = Group.VUG
    var pigment := rolls.randf()
    if group==Group.SPAR: body = Body.CLEAR
    elif pigment<0.34: body = Body.HONEY
    elif pigment<0.54: body = Body.ROSE
    elif pigment<0.74: body = Body.TIDE
    elif pigment<0.87: body = Body.BLUE
    elif pigment<0.95: body = Body.FIG
    else: body = Body.CLEAR
    var zone := rolls.randf()
    if zone<0.16 or (group==Group.SPAR and zone<0.48): deposit = Deposit.OXIDE
    elif zone<0.34: deposit = Deposit.HEMATITE
    elif zone<0.49 and group!=Group.SPAR: deposit = Deposit.MILK
    else: deposit = Deposit.NONE
    var guest := rolls.randf()
    if guest<0.18: companion = Companion.AZURITE
    elif guest<0.33: companion = Companion.COPPER
    else: companion = Companion.NONE
    var stone := rolls.randf()
    var rock := 0 if stone<0.47 else (1 if stone<0.75 else 2)
    if body==Body.CLEAR and rock==2: rock = 0
    var age := rolls.randf()
    wear = 0.045 if age<0.045 else lerpf(0.19,0.88,age)
    if group==Group.SPAR: wear *= 0.53
    density = rolls.randf_range(0.75,1.28)
    core = COLOURS[body][0]
    rim = COLOURS[body][1]
    core = core.lerp(rim,rolls.randf_range(0.0,0.13))
    rim = rim.lerp(core,rolls.randf_range(0.01,0.19))
    glow = COLOURS[body][2]
    ink = Vector4(rolls.randf_range(-0.4,0.4),rolls.randf_range(0.21,0.49),
            rolls.randi_range(0,2),rolls.randf_range(-0.24,0.24))
    hand = 1.0 if rng.randf()<0.5 else -1.0
    var width := _f(0.89,1.08)
    var depth := _f(0.57,0.75)
    var height := _f(0.42,0.62)
    if group==Group.LANCE:
        width *= 0.87
        height *= 1.18
    elif group==Group.TWIN:
        width *= 0.87
    elif group==Group.VUG:
        width *= 1.09
        height *= 1.06
    bed = Host.new(seed_v,width,depth,height,_f(0.68,0.91) if group==Group.VUG else 0.0,rock)
    match group:
        Group.CREST: _crest()
        Group.LANCE: _lance()
        Group.TWIN: _twin()
        Group.STEPS: _steps()
        Group.SPAR: _spar()
        Group.VUG: _vug()

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _basis(axis: Vector3) -> Basis:
    var y := axis.normalized()
    var x := y.cross(Vector3.BACK).normalized().rotated(y,_f(0,TAU))
    return Basis(x,y,x.cross(y))

func ground(x: float,z: float) -> Vector3:
    var p := bed.point(x,z)
    while p.y< -2.0:
        p = bed.point(p.x*0.89,p.z*0.89)
    return p

func _make(at: Vector3, basis: Basis, r: float, form: Habit.Form, h: float,
        angle: float, cut: float, boundary: Plane = Plane(), widths := Vector3.ONE) -> Habit:
    var damage := clampf(wear*scars.randf_range(0.71,1.36),0.024,0.98)
    var crystal := Habit.new(at,basis,r,form,h,angle,cut,damage,scars.randf(),widths)
    crystal.finish(scars,boundary)
    gems.append(crystal)
    return crystal

func _tooth(x: float,z: float,axis: Vector3,r: float,h: float,lift: float) -> Habit:
    var dir := axis.normalized()
    var at := ground(x,z)+dir*r*h*lift
    return _make(at,_basis(dir),r,Form.TOOTH,h,_f(0.207,0.404),_f(0.84,1.0))

func _crest() -> void:
    var r := _f(0.33,0.432)
    var lean := _f(-0.06,0.47)*hand
    var axis := Vector3(lean,1.0,_f(-0.28,0.14))
    _tooth(-0.096*hand,_f(-0.15,0.03),axis,r,_f(2.49,3.02),_f(0.51,0.69))
    var spread := _f(0.27,0.89)
    var left := _f(0.64,0.86)
    _tooth(-0.43*hand,0.04,Vector3(-hand*spread,1,0.08),r*left,_f(2.27,2.95),0.46)
    _tooth(0.42*hand,0.16,Vector3(hand*(spread+0.18),1,0.13),r*_f(0.45,0.73),_f(2.0,2.69),0.38)
    _tooth(0.11*hand,0.28,Vector3(hand*_f(-0.64,0.47),1,0.48),r*_f(0.38,0.53),_f(2.07,2.77),0.43)
    for i in rng.randi_range(1,3):
        var x := _f(-0.57,0.57)
        _tooth(x,_f(-0.41,-0.23),Vector3(x+lean,1,-0.49),r*_f(0.36,0.72),_f(2.2,3.15),0.49)

func _lance() -> void:
    var r := _f(0.365,0.468)
    var h := _f(1.13,1.38)/r
    var axis := Vector3(hand,_f(0.19,0.49),_f(-0.25,0.18))
    var root := ground(0.0,-0.05)
    var lance := _make(root+Vector3.UP*(r*_f(0.94,1.19)),_basis(axis),r,Form.TOOTH,h,
            _f(0.228,0.383),_f(0.957,1.0))
    # Keep both ends clear. Sample the surfaces near the lower tip,
    # including the strip just inboard of the uneven silhouette.
    var rise := 0.0
    for face in lance.faces:
        for p in face:
            var tip := lance.to_root(p)
            if p.y> -0.62*h:
                continue
            for f: float in [0.76,0.87,1.0]:
                var sample := lance.center.lerp(tip,f)
                var top := bed.point(sample.x,sample.z).y
                rise = maxf(rise,top+0.073-sample.y)
            rise = maxf(rise,root.y+0.05-tip.y)
    lance.center.y += rise
    # A low saddle of intergrown teeth carries the long, free-ended one.
    _tooth(0.0,-0.09,Vector3(0.05,1,-0.08),r*0.71,1.86+rise/r,0.31)
    _tooth(0.37*hand,-0.07,Vector3(0.15*hand,1,-0.3),r*0.62,_f(2.27,2.68),0.46)
    _tooth(-0.41*hand,0.09,Vector3(-0.56*hand,1,0.39),r*0.39,2.13,0.31)
    for i in rng.randi_range(1,2):
        _tooth(hand*_f(0.29,0.61),_f(0.12,0.28),Vector3(hand*0.69,1,0.26),
                r*_f(0.26,0.44),_f(1.86,2.24),0.39)

func _twin() -> void:
    # Mirror the frame through an inclined composition plane. Reversing
    # local Z restores handedness without changing the paired facets.
    var r := _f(0.332,0.433)
    var h := _f(2.29,2.79)
    var angle := _f(0.239,0.346)
    var n := Vector3(hand,_f(-0.23,0.23),_f(-0.29,0.29)).normalized()
    var tangent := Vector3.UP.slide(n).normalized()
    var root := ground(0.0,0.0)+tangent*r*_f(1.11,1.56)
    var offset := r*_f(0.39,0.62)
    var main := _basis(n*_f(0.54,0.82)+tangent+Vector3.BACK*_f(-0.19,0.21))
    var other := Basis(main.x.bounce(n),main.y.bounce(n),-main.z.bounce(n))
    # Share a thin lamella to seal the seam between the worn lips.
    _make(root+n*offset,main,r,Form.TOOTH,h,angle,0.995,Plane(-n,root-n*r*0.024))
    _make(root-n*offset,other,r,Form.TOOTH,h,angle,0.995,Plane(n,root+n*r*0.024))
    for sign_v: float in [-1.0,1.0]:
        var x := _f(0.23,0.47)*sign_v
        _tooth(x,_f(0.05,0.19),Vector3(x*2.7,1,_f(0.13,0.64)),r*_f(0.42,0.63),_f(1.99,2.45),0.36)
    _tooth(_f(-0.08,0.08),0.27,Vector3(0.22,1,0.72),r*0.42,2.1,0.28)
    # Both limbs grow out of the same low foot at the twin boundary.
    _make(ground(0,0)+tangent*r*0.39,_basis(tangent),r*0.63,Form.RHOMB,1.79,0.0,1.09)

func _steps() -> void:
    var axis := Vector3(hand*_f(0.16,0.43),1,_f(0.12,0.37))
    var main := _basis(axis)
    var r := _f(0.362,0.478)
    var h := _f(1.84,2.32)
    for i in rng.randi_range(5,7):
        var side := 1.0 if i%2 else -1.0
        var x: float = hand*[-0.13,0.398,-0.54,-0.08,0.61,-0.49,0.34][i]
        var z: float = [-0.08,0.0,0.02,0.354,0.17,0.28,-0.37][i]
        var radius := r if i==0 else r*_f(0.52,0.82)*(1.0-0.058*i)
        var basis := main.rotated(Vector3.BACK,side*_f(-0.07,0.16)).rotated(Vector3.UP,_f(-0.16,0.16))
        var length_v := h if i==0 else h*_f(0.69,1.04)
        var root := ground(x,z)+basis.y*radius*length_v*_f(0.49,0.76)
        _make(root,basis,radius,Form.NAIL,length_v,_f(0.061,0.18),_f(0.73,1.04))

func _spar() -> void:
    # Present a broad cleavage face at an oblique angle. The optic axis
    # cuts the card diagonally, making the two images diverge across it.
    var r := _f(0.52,0.597)
    # Cleavage faces are about 45° to the optic axis. The c axis
    # joins the two blunt vertices of this rhomb, not its long tips.
    var h := _f(0.936,1.038)
    var front := Vector3(hand*_f(0.19,0.53),_f(0.1,0.39),1.0).normalized()
    var up := Vector3(hand*_f(-0.09,0.36),1,0).slide(front).normalized()
    var x := (front*h-up).normalized()
    var y := (front+up*h).normalized()
    var basis := Basis(x,y,x.cross(y))
    var center := ground(0.01*hand,-0.058)+Vector3.UP*(r*_f(0.77,0.97))
    var span := Vector3(_f(0.59,0.78),_f(1.27,1.55),_f(0.79,1.0))
    if hand<0:
        span = Vector3(span.x,span.z,span.y)
    var plate := _make(center,basis,r,Form.RHOMB,h,0.0,_f(0.94,1.19),Plane(),span)
    _seat(plate)
    for i in rng.randi_range(2,4):
        var dx := hand*(_f(0.38,0.60) if i==0 else (_f(-0.57,-0.37) if i==1 else _f(-0.5,0.49)))
        var z := _f(-0.12,0.32) if i<2 else _f(-0.37,-0.22)
        var size := r*(_f(0.33,0.56) if i==0 else _f(0.24,0.44))
        var shape := basis.rotated(Vector3.BACK,_f(-0.31,0.31))
        _make(ground(dx,z)+Vector3.UP*size*_f(0.25,0.71),shape,size,Form.RHOMB,h,
                0.0,_f(1.0,1.19),Plane(),span.lerp(Vector3.ONE,_f(0.09,0.52)))

# A short plate can sit on a single corner. Lower its actual hull until
# a vertex of the broken bed lies well inside its bevel, including when
# the lowest corner happens to overhang the front edge.
func _seat(plate: Habit) -> void:
    var inv := plate.frame.transposed()
    var up := inv*Vector3.UP
    var radius := plate.radius
    var best := INF
    for p in bed.points:
        var delta := p-plate.center
        if absf(delta.x)>plate.footprint or absf(delta.z)>plate.footprint:
            continue
        var v := inv*delta/radius
        var start := 0.0
        var end := best
        for plane in plate.planes:
            var rate := up.dot(plane.normal)
            var gap := -0.13-plane.distance_to(v)
            if rate>0.00001:
                end = minf(end,gap/rate)
            elif rate< -0.00001:
                start = maxf(start,gap/rate)
            elif gap<0.0:
                end = -1.0
            if start>=end:
                break
        if start<end:
            best = start
            if best<=0.0:
                return
    if best<INF:
        plate.center.y -= best*radius

func _vug() -> void:
    var t := _f(0.255,0.359)
    _tooth(-hand*0.61,-0.17,Vector3(hand*_f(0.43,0.93),1,-0.21),t,_f(2.24,2.8),0.45)
    _tooth(hand*0.655,-0.08,Vector3(hand*_f(-1.32,-0.71),1,0.07),t*_f(0.73,0.87),2.39,0.43)
    _tooth(0.11*hand,-0.09,Vector3(-hand*0.37,1,0.32),t*0.67,2.19,0.31)
    for i in rng.randi_range(4,7):
        var side := (1.0 if i%2 else -1.0)*hand
        var x := _f(0.49,0.83)*side
        var z := _f(0.01,0.36)
        _tooth(x,z,Vector3(-side*_f(0.86,1.81),1,z*1.41),_f(0.11,0.179),_f(2.08,2.8),0.54)
