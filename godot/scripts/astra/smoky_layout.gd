## Alpine cleft. The envelope of the matrix has its own stream. All growth
## positions, including the small second generation, are in fixed root units.
extends RefCounted

const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Share := preload("res://scripts/astra/common/rock_share.gd")
const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")

enum Habit { OBELISK, GALE, JAPAN, TRAVERSE, GWINDEL, SCEPTRE, FLOATER }
enum Inside { NONE, GHOST, RUTILE, IRIS }
enum Guest { NONE, AMAZONITE, ALBITE }
const ENABLE_AMAZONITE := true
const ENABLE_ALBITE := false
const HABITS := ["Obelisk","Gale","Japan twin","Traverse","Gwindel","Sceptre","Floater"]
const HABIT_KEYS := ["","","twin",Atypical.KEY,"gwindel","scepter","floater"]
const HABIT_NAMES := {Atypical.KEY:Atypical.LABEL,"twin":"Twin","gwindel":"Gwindel",
        "scepter":"Scepter","floater":"Floater"}
const INCLUSIONS := ["","Phantom","Rutile","Iris veil"]
const GUESTS := ["","Amazonite","Albite"]

var rng := RandomNumberGenerator.new()
var finish_rng := RandomNumberGenerator.new()
var young_rng := RandomNumberGenerator.new()
var share: Dictionary
var habit: int
var inside: int
var guest: int
var rock: int
var warm: float
var opacity: float
var wear: float
var phase: float
var morion: bool
var hand: float
var slope: Vector2
var size: Vector2
var thickness: float
var burial: float
var prisms: Array[Cut] = []
var leaders := 0
var pockets := PackedVector2Array()
var visitor := Vector2.ZERO

static func rock_share(seed_v: int) -> Dictionary:
    # Expected fraction of the ledge visible from above, before live growth.
    if Floater.occurs(seed_v,0.08): return {"kind":"none","open":0.0}
    return Share.roll(seed_v ^ 0x7355a1b9,Vector3(0.21,0.45,0.64))

var sd := 0

func _init(seed_v: int) -> void:
    sd = seed_v
    share = rock_share(seed_v)
    rng.seed = seed_v ^ 0x5d3451ad
    var u := rng.randf()
    habit = Habit.OBELISK
    # Keep the bridge interval and reserve 0.81–0.90 for the twisted stack.
    for limit in [0.24,0.44,0.61,0.81,0.90]:
        if u>=limit: habit += 1
    if habit==Habit.TRAVERSE:
        var ordinary := Habit.OBELISK if u<0.71 or u>=0.77 else Habit.GALE
        habit = Atypical.choose(u,0.61,0.07,[Habit.TRAVERSE],ordinary)
    if share.kind=="none": habit = Habit.FLOATER
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var mineral := RandomNumberGenerator.new()
    mineral.seed = seed_v ^ 0x1b8c7819
    var deposit := mineral.randf()
    u = mineral.randf()
    morion = mineral.randf()<0.13
    window = Planet.OpticalWindow.new({} if morion else Planet.genes(seed_v,"smoky"))
    inside = Inside.NONE
    if window.allows():
        if deposit<0.21: inside = Inside.GHOST
        elif deposit<0.36: inside = Inside.RUTILE
        elif deposit<0.48: inside = Inside.IRIS
    guest = Guest.NONE
    if u<0.18:
        if ENABLE_AMAZONITE: guest = Guest.AMAZONITE
    elif ENABLE_ALBITE and u<0.41: guest = Guest.ALBITE
    if habit==Habit.FLOATER: guest = Guest.NONE
    warm = mineral.randf()
    opacity = mineral.randf_range(0.71,1.23)
    wear = mineral.randf_range(0.21,0.96)
    if mineral.randf()<0.045: wear = 0.045
    phase = mineral.randf()*7.0
    var matrix := RandomNumberGenerator.new()
    matrix.seed = seed_v ^ 0x6a2b17cd
    rock = matrix.randi_range(0,2)
    slope = Vector2(matrix.randf_range(-0.175,0.175),matrix.randf_range(-0.32,-0.13))
    thickness = matrix.randf_range(0.40,0.64)
    burial = 0.255*thickness
    size = Vector2(matrix.randf_range(0.95,1.06),matrix.randf_range(0.679,0.77))
    if share.kind=="wide": size *= Vector2(1.48,1.52)
    elif share.kind=="medium": size *= Vector2(1.167,1.17)
    else: size *= Vector2(0.934,0.915)
    finish_rng.seed = seed_v ^ 0x22f3d87a
    young_rng.seed = seed_v ^ 0x477b0201

func grow() -> void:
    match habit:
        Habit.OBELISK: _obelisk()
        Habit.GALE: _gale()
        Habit.JAPAN: _japan()
        Habit.TRAVERSE: _traverse()
        Habit.GWINDEL: _gwindel()
        Habit.SCEPTRE: _sceptre()
        Habit.FLOATER:
            Floater.grow(rng,_floating_point,_range(2.05,2.56),_range(0.398,0.51),rng.randi_range(0,5))
            leaders = prisms.size()
            return
    leaders = prisms.size()
    _juveniles()
    for i in range(leaders,prisms.size()):
        prisms[i].weather_young(young_rng,true)

func _floating_point(base: Vector3,axis: Vector3,length: float,r: float,yaw: float,both: bool) -> void:
    prisms.append(Cut.new(base,axis,r,length,yaw,prisms.size(),finish_rng,wear,both))

func _range(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func top(p: Vector2) -> float:
    # A rift, gently folded. The same datum seats the rock and all nuclei.
    return slope.dot(p)+0.038*sin(4.1*p.x+phase+1.6*p.y)+0.026*sin(7.7*p.y-2.1*p.x+phase*2.7)

func bed(p: Vector2) -> Vector3:
    return Vector3(p.x,top(p),p.y)

func _prism(start: Vector3,axis: Vector3,r: float,h: float,yaw: float,
        both: bool = false,flat: float = 1.0) -> Cut:
    var cut := Cut.new(start,axis,r,h,yaw,prisms.size(),finish_rng,wear,both,flat)
    cut.root_limit(slope,burial)
    prisms.append(cut)
    return cut

func _sprout(x: float,z: float,lean: float,pitch: float,r: float,h: float,
        turn: float = -90.0,flat: float = 1.0) -> Cut:
    var start := bed(Vector2(hand*x,z))-Vector3.UP*(r*0.52+0.045)
    var axis := Vector3(hand*lean,1,pitch).normalized()
    var yaw := turn if turn > -80.0 else _range(-PI,PI)
    var cut := _prism(start,axis,r,h,yaw,false,flat)
    if r<0.205 and prisms.size()>1:
        cut.weather_young(young_rng,false)
    return cut

func _obelisk() -> void:
    # A broad uninterrupted window, offset by a broken shoulder of young points.
    var r := _range(0.352,0.528)
    var h := _range(1.89,2.60)
    var axis := _range(0.04,0.448)
    _sprout(-0.09,-0.045,axis,_range(-0.18,0.16),r,h,
            hand*_range(-0.31,0.25)+rng.randi_range(-2,2)*PI/3.0)
    var shoulder := _range(0.032,1.29)
    _sprout(-0.38,0.014,-shoulder,_range(-0.18,0.27),_range(0.142,0.237),h*_range(0.34,0.63))
    if rng.randf()<0.54:
        _sprout(0.291,-0.175,axis+_range(0.23,1.02),-_range(0.08,0.32),0.17,h*_range(0.31,0.54))
    if rng.randf()<0.52:
        for k in rng.randi_range(1,3):
            var a := _range(-0.51,0.74)
            _sprout(-r*cos(a),r*sin(a),axis*0.81-0.18,_range(-0.05,0.09),
                    _range(0.086,0.147),h*_range(0.27,0.49))
    visitor = Vector2(0.42*hand,0.258)

func _gale() -> void:
    # A long wind-swept ridge. The interleaved back row breaks the silhouette.
    var lean := _range(0.42,0.94)
    var tallest := _range(1.87,2.29)
    var pitch := _range(-0.22,0.03)
    _sprout(-0.116,0.035,lean,pitch,_range(0.255,0.325),tallest)
    _sprout(-0.405,-0.175,lean*0.50,pitch-0.18,_range(0.156,0.22),tallest*_range(0.69,0.94))
    _sprout(0.23,-0.114,lean*1.72,pitch-0.05,0.204,tallest*_range(0.65,0.88))
    _sprout(-0.55,0.025,lean*0.19,pitch+0.09,0.145,tallest*_range(0.42,0.67))
    _sprout(0.36,0.08,lean*2.4,pitch+0.32,_range(0.14,0.185),tallest*_range(0.43,0.57))
    for k in rng.randi_range(2,4):
        _sprout(-0.38+k*0.225,_range(0.137,0.263),lean*_range(0.51,1.52),
                _range(0.12,0.49),_range(0.104,0.16),_range(0.51,1.13))
    visitor = Vector2(-0.492*hand,0.262)

func _japan() -> void:
    var angle := _range(0.54,0.78)
    var split := deg_to_rad(84.5)-angle
    var length := _range(1.66,2.17)
    var r := _range(0.279,0.394)
    var pitch := _range(-0.24,0.10)
    _sprout(0.03,-0.047,tan(angle),pitch,r,length,hand*_range(-0.12,0.27),0.78)
    _sprout(-0.07,-0.056,-tan(split),pitch-0.058,r*_range(0.81,1.02),length*_range(0.78,1.01),
            -hand*_range(0.068,0.31),0.78)
    if rng.randf()<0.68:
        _sprout(-0.36,-0.063,-tan(split)*1.12,-0.31,0.146,length*_range(0.36,0.62))
    _sprout(0.32,0.071,tan(angle)*1.96,0.38,0.148,_range(0.57,1.07))
    for k in rng.randi_range(1,3):
        _sprout(_range(-0.32,0.32),-_range(0.19,0.34),_range(-0.65,0.86),
                _range(-0.71,-0.31),_range(0.118,0.165),_range(0.53,0.795))
    visitor = Vector2(-0.21*hand,0.329)

func _traverse() -> void:
    # A doubly terminated crystal bridges two pedestal growths. The centre
    # crosses the taller one, leaving both rhombohedral ends in free space.
    var angle := _range(0.155,0.73)
    var length := _range(2.03,2.63)
    var radius := _range(0.286,0.397)
    var direction := Vector3(hand*cos(angle),sin(angle),_range(-0.26,0.21)).normalized()
    var clearance := _range(0.35,0.715)+0.87*sin(angle)
    var center := Vector3(_range(-0.138,0.162),clearance,_range(0.094,0.26))
    _prism(center-direction*length*0.5,direction,radius,length,_range(-0.4,0.46),true)
    # Aim a growth into the actual crossing, even when the head is offset.
    var anchor := bed(Vector2(hand*_range(-0.195,0.265),-0.165))-Vector3.UP*0.18
    var delta := center+direction*_range(-0.12,0.31)-anchor
    _prism(anchor,delta,_range(0.222,0.277),delta.length()+_range(0.117,0.304),_range(-PI,PI))
    var high := _range(0.43,0.94)
    _sprout(-0.33,-0.163,-_range(0.13,0.83),-_range(0.042,0.32),
            _range(0.174,0.261),center.y+high)
    _sprout(0.311,-0.118,_range(0.29,1.08),-0.23,0.182,_range(0.66,1.18))
    _sprout(-0.126,0.16,-0.54,0.56,0.139,_range(0.48,0.71))
    visitor = Vector2(0.33*hand,0.31)

func _gwindel() -> void:
    # Open gwindel. Successive short axes describe an arc while the c axes
    # rotate, so points overlap like a flight of steps rather than a fan.
    var count := rng.randi_range(6,9)
    var yaw := _range(-0.19,0.16)*hand
    var twist := _range(0.69,1.05)
    var high := _range(1.73,2.26)
    var sweep := _range(0.21,0.83)
    var step_size := _range(0.20,0.247)
    var peak := _range(0.0,0.42)
    var drop := _range(0.62,1.12)
    var bend := _range(-0.19,0.30)
    for k in count:
        var t := float(k)/(count-1)
        var rise := high-drop*pow(absf(t-peak),1.19)+0.082*sin(11*t+phase)
        var offset := (t-0.46)*minf(1.42,step_size*(count-1))
        var p := Vector2(hand*offset*0.85,0.044-0.166*sin(t*PI))
        var base := bed(p)-Vector3.UP*0.18
        var axis := Vector3(hand*(sweep+bend*t),1.0,(0.48-t)*twist)
        var r := _range(0.244,0.291)*(1.0-0.27*t)
        # Keep the seam joined even across a low patch of matrix.
        if k>0: base.y = minf(base.y,prisms[k-1].origin.y+0.065)
        _prism(base,axis,r,maxf(0.88,rise+0.13),yaw+hand*twist*(t-0.5)*0.82,false,0.72)
    visitor = Vector2(-0.37*hand,0.298)
    _sprout(-0.487,0.026,sweep*0.28,0.36,0.164,high*0.58)

func _sceptre() -> void:
    var axis := Vector3(hand*_range(0.015,0.46),1.0,_range(-0.18,0.13)).normalized()
    var p := bed(Vector2(-hand*0.105,-0.059))-Vector3.UP*0.165
    var roll := _range(-0.44,0.47)
    var r := _range(0.309,0.44)
    var stem := _range(0.647,1.253)
    _prism(p+axis*stem,axis,r,_range(3.35,4.52)*r,roll,true)
    _prism(p,axis,r*_range(0.55,0.711),stem+0.54,roll+0.032)
    if rng.randf()<0.57:
        var side := Vector3(-hand*_range(0.18,1.14),1.0,_range(-0.35,0.18)).normalized()
        var q := bed(Vector2(-0.32*hand,0.041))-Vector3.UP*0.136
        var rise := _range(0.354,0.73)
        var knob := r*_range(0.44,0.68)
        _prism(q+side*rise,side,knob,knob*_range(3.31,4.49),roll-0.11,true)
        _prism(q,side,knob*0.64,rise+0.32,roll-0.046)
    else:
        _sprout(-0.31,-0.123,-0.55,-0.09,0.18,_range(0.79,1.29))
    for k in rng.randi_range(2,4):
        _sprout(_range(-0.364,0.37),_range(-0.261,0.056),_range(-0.11,0.89),
                _range(-0.4,0.28),_range(0.127,0.195),_range(0.554,1.13))
    visitor = Vector2(0.37*hand,0.263)

func _juveniles() -> void:
    # Nucleation follows discontinuous pockets along the lip of the cleft.
    var start_angle := _range(-0.38,0.33)
    var islands := rng.randi_range(6,9)
    for k in islands:
        var a := start_angle + TAU*(k+_range(-0.24,0.24))/islands
        var p := Vector2(cos(a)*0.539,sin(a)*0.36)*_range(0.79,1.11)
        if guest!=Guest.NONE and p.distance_to(visitor)<0.265: continue
        pockets.append(p)
        var scale := _range(0.78,1.29)
        for j in rng.randi_range(3,6):
            var q := p+Vector2(_range(-0.135,0.135),_range(-0.096,0.096))
            if (q/Vector2(0.696,0.486)).length()>1.0: q *= 0.88
            var r := _range(0.071,0.127)*scale
            var length := r*_range(3.25,5.29)
            var lean := Vector3(q.x+_range(-0.33,0.33),_range(0.53,1.19),q.y+_range(-0.24,0.24))
            _prism(bed(q)-Vector3.UP*(0.043+0.55*r),lean,r,length,_range(-PI,PI))
    for p in pockets:
        for j in rng.randi_range(5,10):
            var q := p+Vector2(_range(-0.203,0.203),_range(-0.145,0.145))
            if (q/Vector2(0.692,0.477)).length()>1.0: continue
            var r := _range(0.031,0.068)
            var lean := Vector3(q.x+_range(-0.56,0.56),_range(0.45,0.96),q.y+_range(-0.51,0.51))
            _prism(bed(q)-Vector3.UP*0.058,lean,r,r*_range(3.02,4.76),_range(-PI,PI))
