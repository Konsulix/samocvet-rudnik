## Composition and palette. Rock, wear and growth have independent streams
## so that detailing a facet does not rearrange its neighbours.
extends RefCounted

const Habit := preload("res://scripts/astra/calcite_habit.gd")
const Host := preload("res://scripts/astra/calcite_host.gd")
const Form := Habit.Form
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const MAX_GEMS := 10
const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

enum Group { CREST, LANCE, TWIN, STEPS, SPAR, VUG, FRAME, FREE }
enum Body { HONEY, ROSE, TIDE, BLUE, FIG, CLEAR }
enum Deposit { NONE, HEMATITE, OXIDE, MILK, GREEN, PEARL, IRIS }
enum Companion { NONE, AZURITE, COPPER }
const ENABLE_COPPER := true
const ENABLE_AZURITE := false
const GROUP_KEYS := ["","","twin","","iceland_spar","",Atypical.KEY,"floater"]
const GROUP_NAMES := ["Dogtooth","Double point","Twin","Nailheads","Iceland spar","Vug",Atypical.LABEL,"Floater"]
const DEPOSIT_KEYS := ["","phantom",Dendrite.KEY,"zoned","phantom","phantom",IrisVeil.KEY]
const DEPOSIT_NAMES := ["","Phantom",Dendrite.LABEL,"Zoned","Phantom","Phantom",IrisVeil.LABEL]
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
var profile: Vector3

func _init(seed_v: int, margin := Vector2.ONE, floating := false) -> void:
    rng.seed = seed_v ^ 0x384fd91
    scars.seed = seed_v ^ 0x79088d6
    var rolls := RandomNumberGenerator.new()
    rolls.seed = seed_v ^ 0x15502ab9
    var h := rolls.randf()
    if floating: group = Group.FREE
    elif h<0.30: group = Atypical.choose(h,0.225,0.075,[Group.FRAME],Group.CREST) as Group
    elif h<0.47: group = Group.LANCE
    elif h<0.62: group = Group.TWIN
    elif h<0.77: group = Group.STEPS
    elif h<0.874: group = Group.SPAR
    else: group = Group.VUG
    var pigment := rolls.randf()
    if group==Group.SPAR: body = Body.CLEAR
    elif pigment<0.34: body = Body.HONEY
    elif pigment<0.54: body = Body.ROSE
    elif pigment<0.74: body = Body.TIDE
    elif pigment<0.87: body = Body.BLUE
    elif pigment<0.95: body = Body.FIG
    else: body = Body.CLEAR
    window = Planet.OpticalWindow.new(Planet.genes(seed_v,"calcite"))
    var zone := window.roll(rolls)
    if zone<0.16 or (group==Group.SPAR and zone<0.30): deposit = Deposit.OXIDE
    elif group==Group.SPAR and zone<0.48: deposit = Deposit.IRIS
    elif zone<0.34: deposit = Deposit.HEMATITE
    elif zone<0.49 and group!=Group.SPAR: deposit = Deposit.MILK
    else: deposit = Deposit.NONE
    var guest := rolls.randf()
    if guest<0.18: companion = Companion.AZURITE if ENABLE_AZURITE else Companion.NONE
    elif guest<0.33 and ENABLE_COPPER: companion = Companion.COPPER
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
    profile = Vector3(rolls.randf(),rolls.randf(),rolls.randf())
    hand = 1.0 if rng.randf()<0.5 else -1.0
    if floating:
        companion = Companion.NONE
        Floater.grow(rng,_free_body,_f(1.62,1.96),_f(0.68,0.8),rng.randi_range(0,3))
        return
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
    bed = Host.new(seed_v,width*margin.x,depth*margin.y,height,_f(0.68,0.91) if group==Group.VUG else 0.0,rock)
    match group:
        Group.CREST: _crest()
        Group.LANCE: _lance()
        Group.TWIN: _twin()
        Group.STEPS: _steps()
        Group.SPAR: _spar()
        Group.VUG: _vug()
        Group.FRAME: _frame()

func _free_body(foot: Vector3,axis: Vector3,length: float,r: float,roll: float,_both: bool) -> void:
    var basis := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    var center := foot+axis*length*(0.5 if gems.is_empty() else 0.21)
    var widths := Vector3(_f(0.69,0.96),_f(1.04,1.33),_f(0.88,1.1))
    var gem := Habit.new(center,basis,r,Form.RHOMB,clampf(length/(2*r),0.94,1.45),
            0.0,_f(0.89,1.07),wear,scars.randf(),widths)
    gem.finish(scars,Plane(),Plane())
    gems.append(gem)

# Skeletal growth along four edges of the same cleavage rhombohedron.
# Invert the plane normals to lay out the bars in oblique face coordinates.
func _frame() -> void:
    var h := _f(0.93,1.08)
    var r := _f(0.49,0.56)
    var front := Vector3(hand*_f(0.12,0.36),_f(0.02,0.26),1).normalized()
    var up := Vector3(hand*_f(-0.45,0.37),1,0).slide(front).normalized()
    var x := (front*h-up).normalized()
    var y := (front+up*h).normalized()
    var basis := Basis(x,y,x.cross(y))
    var n := Vector3(1,1/h,0)
    var dual := Basis(n,n.rotated(Vector3.UP,TAU/3),n.rotated(Vector3.UP,2*TAU/3)).transposed().inverse()
    var reach := Vector3(0.55,_f(1.34,1.57),_f(1.29,1.48))
    var center := ground(0,-0.05)+Vector3.UP*r*1.94
    var low := INF
    for side: float in [1.0,-1.0]:
        for j in [1,2]:
            var span := reach
            span[j] = _f(0.31,0.45)
            span.x *= _f(0.84,1.14)
            var shift := dual[j]*side*(reach[j]-span[j])
            var gem := _make(center+basis*shift*r,basis,r,Form.RHOMB,h,0.0,0.71,Plane(),span)
            for poly in gem.faces:
                for v in poly:
                    var p := gem.to_root(v)
                    low = minf(low,p.y-bed.point(p.x,p.z).y)
    for gem in gems: gem.center.y -= low+0.14

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _basis(axis: Vector3) -> Basis:
    var y := axis.normalized()
    var x := y.cross(Vector3.BACK).normalized().rotated(y,_f(0,TAU))
    return Basis(x,y,x.cross(y))

func ground(x: float,z: float) -> Vector3:
    return bed.anchor(x,z)

func _make(at: Vector3, basis: Basis, r: float, form: Habit.Form, h: float,
        angle: float, cut: float, boundary: Plane = Plane(), widths := Vector3.ONE) -> Habit:
    var damage := clampf(wear*scars.randf_range(0.71,1.36),0.024,0.98)
    var crystal := Habit.new(at,basis,r,form,h,angle,cut,damage,scars.randf(),widths)
    var lower := Plane(Vector3(bed.slope,-1.0,-bed.pitch),0.49*bed.thickness).normalized()
    crystal.finish(scars,boundary,lower)
    gems.append(crystal)
    return crystal

func _tooth(x: float,z: float,axis: Vector3,r: float,h: float,lift: float) -> Habit:
    var dir := axis.normalized()
    var foot := ground(x,z)
    var at := foot+dir*r*h*lift
    var stop := Plane()
    if group==Group.VUG:
        stop = Plane(-dir,foot-dir*r*0.47)
    return _make(at,_basis(dir),r,Form.TOOTH,h,_f(0.207,0.404),_f(0.84,1.0),stop)

func _crest() -> void:
    # Vary continuously from an open fan to a windblown, nearly parallel
    # row. Keep the highest tooth offset from its neighbours' tips.
    var flow := profile.x*profile.x
    var spacing := 0.39+0.18*profile.z
    var r := _f(0.33,0.432)
    var lean := (_f(-0.06,0.47)+flow*0.32)*hand
    var axis := Vector3(lean,1.0,_f(-0.28,0.14))
    _tooth(-(0.096+0.088*flow)*hand,_f(-0.15,0.03),axis,r,_f(2.49,3.02),_f(0.51,0.69))
    var spread := _f(0.27,0.89)
    var left := _f(0.64,0.86)*(0.81+0.36*profile.y)
    var left_axis := Vector3(lerpf(-hand*spread,lean,flow),1,0.08+0.25*flow)
    var right_axis := Vector3(lerpf(hand*(spread+0.18),lean*1.12,flow),1,0.13-0.31*flow)
    _tooth(-spacing*hand,0.04+0.088*flow,left_axis,r*left,_f(2.27,2.95),0.46)
    _tooth(0.42*hand,0.16-0.21*flow,right_axis,r*_f(0.45,0.73)*(1.23-0.37*profile.y),
            _f(2.0,2.69)+0.4*flow,0.38+0.23*flow)
    _tooth(0.11*hand,0.28,Vector3(lerpf(hand*_f(-0.64,0.47),lean,flow),1,0.48-0.21*flow),
            r*_f(0.38,0.53),_f(2.07,2.77),0.43)
    for i in rng.randi_range(1,3):
        var x := _f(-0.57,0.57)
        _tooth(x,_f(-0.41,-0.23),Vector3(x*(1.0-flow)+lean,1,-0.49),r*_f(0.36,0.72),_f(2.2,3.15),0.49)

func _lance() -> void:
    var climb := profile.x*profile.x
    var r := _f(0.368,0.481)*(0.94+0.12*profile.z)
    var h := _f(1.13,1.38)/r
    var axis := Vector3(hand,_f(0.17,0.48)+0.53*climb,_f(-0.31,0.25))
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
    _tooth(0.37*hand,-0.07,Vector3(0.15*hand,1,-0.3),r*(0.56+0.17*profile.y),
            _f(2.27,2.68)+rise*1.1,0.46)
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
    var n := Vector3(hand,_f(-0.29,0.29),_f(-0.34,0.34)).normalized()
    var tangent := Vector3.UP.slide(n).normalized()
    var root := ground(0.0,0.0)+tangent*r*_f(1.11,1.56)
    var offset := r*_f(0.39,0.62)
    var main := _basis(n*_f(0.36,1.02)+tangent+Vector3.BACK*_f(-0.214,0.253))
    var other := Basis(main.x.bounce(n),main.y.bounce(n),-main.z.bounce(n))
    # Share a thin lamella to seal the seam between the worn lips.
    _make(root+n*offset,main,r,Form.TOOTH,h,angle,0.995,Plane(-n,root-n*r*0.024))
    _make(root-n*offset,other,r,Form.TOOTH,h,angle,0.995,Plane(n,root+n*r*0.024))
    for sign_v: float in [-1.0,1.0]:
        var x := _f(0.23,0.47)*sign_v
        _tooth(x,_f(0.05,0.19),Vector3(x*2.7,1,_f(0.13,0.64)),r*_f(0.42,0.63),_f(1.99,2.45),0.36)
    _tooth(_f(-0.08,0.08),0.27,Vector3(0.22,1,0.72),r*(0.31+0.19*profile.x),2.1,0.28)
    var side := (profile.z*2.0-1.0)*0.58
    _tooth(side,-0.254,Vector3(side*1.54,1,-0.29),r*(0.36+0.31*profile.y),2.35,0.46)
    # Both limbs grow out of the same low foot at the twin boundary.
    _make(ground(0,0)+tangent*r*0.39,_basis(tangent),r*0.63,Form.RHOMB,1.79,0.0,1.09)

func _steps() -> void:
    var axis := Vector3(hand*_f(0.11,0.47),1,_f(0.16,0.44))
    var main := _basis(axis)
    var r := _f(0.344,0.448)
    var h := _f(1.76,2.32)*(0.74+0.47*profile.x)
    var flare := 0.04+profile.y*profile.y*0.48
    for i in rng.randi_range(5,7):
        var x: float = hand*[-0.13,0.419,-0.535,0.02,0.571,-0.38,0.24][i]
        var z: float = [-0.11,-0.02,0.0,0.298,0.21,0.258,-0.33][i]
        var radius := r if i==0 else r*_f(0.44,0.74)*(1.0-0.056*i)
        var basis := main.rotated(Vector3.BACK,-x*flare+_f(-0.12,0.12)).rotated(Vector3.UP,_f(-0.23,0.23))
        var length_v := h if i==0 else h*_f(0.65,1.24)*(1.04-0.046*i)
        var foot := ground(x,z)
        var root := foot+basis.y*radius*length_v*_f(0.51,0.79)
        # Older columns end in a plane inside the bed, under the crust.
        # Avoid a second cap poking out of a broken wall.
        var base := (Vector3.DOWN-basis.y).normalized()
        var boundary := Plane(base,foot+base*radius*0.46)
        _make(root,basis,radius,Form.NAIL,length_v,_f(0.061,0.18),_f(0.73,1.04),boundary)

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
    # Opposite walls close around an uneven pocket with a lower step
    # at its throat. The older teeth point inwards from the two lips.
    var rise := 0.87+0.29*profile.z
    _tooth(-hand*(0.538+0.147*profile.x),-0.155,
            Vector3(hand*_f(0.37,0.91),rise,-0.061),t,_f(2.24,2.88),0.45)
    _tooth(hand*(0.49+0.191*profile.y),-0.093,
            Vector3(hand*_f(-1.39,-0.64),1.0,0.086),t*_f(0.67,0.91),2.39,0.43)
    _tooth((profile.x-0.46)*0.46*hand,-0.12,Vector3(-hand*0.37,1,0.32),
            t*(0.61+0.19*profile.z),2.19,0.31)
    for i in rng.randi_range(4,7):
        var side := (1.0 if i%2 else -1.0)*hand
        var x := _f(0.404,0.706)*side
        var z := _f(0.016,0.318)
        _tooth(x,z,Vector3(-side*_f(0.79,1.81),1,z*1.52),_f(0.103,0.169),_f(2.08,2.8),0.51)
