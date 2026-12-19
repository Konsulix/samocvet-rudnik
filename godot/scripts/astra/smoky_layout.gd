## Alpine cleft. The envelope of the matrix has its own stream. All growth
## positions, including the small second generation, are in fixed root units.
extends RefCounted

const Cut := preload("res://scripts/astra/smoky_cut.gd")
const Share := preload("res://scripts/astra/common/rock_share.gd")

enum Habit { OBELISK, GALE, JAPAN, TRAVERSE, GWINDEL, SCEPTRE }
enum Inside { NONE, GHOST, RUTILE, IRIS }
enum Guest { NONE, AMAZONITE, ALBITE }
const HABITS := ["Obelisk","Gale","Japan twin","Traverse","Gwindel","Sceptre"]
const INCLUSIONS := ["","Phantom","Rutile","Iris"]
const GUESTS := ["","Amazonite","Albite"]

var rng := RandomNumberGenerator.new()
var finish_rng := RandomNumberGenerator.new()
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
var prisms: Array[Cut] = []
var leaders := 0
var pockets := PackedVector2Array()
var visitor := Vector2.ZERO

static func rock_share(seed_v: int) -> Dictionary:
    return Share.roll(seed_v ^ 0x7355a1b9,Vector3(0.24,0.46,0.66))

func _init(seed_v: int) -> void:
    share = rock_share(seed_v)
    rng.seed = seed_v ^ 0x5d3451ad
    var u := rng.randf()
    habit = Habit.OBELISK
    for limit in [0.24,0.44,0.61,0.77,0.90]:
        if u>=limit: habit += 1
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var mineral := RandomNumberGenerator.new()
    mineral.seed = seed_v ^ 0x1b8c7819
    u = mineral.randf()
    inside = Inside.NONE
    if u<0.21: inside = Inside.GHOST
    elif u<0.36: inside = Inside.RUTILE
    elif u<0.48: inside = Inside.IRIS
    u = mineral.randf()
    guest = Guest.NONE
    if u<0.18: guest = Guest.AMAZONITE
    elif u<0.41: guest = Guest.ALBITE
    morion = mineral.randf()<0.13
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
    size = Vector2(matrix.randf_range(0.95,1.06),matrix.randf_range(0.679,0.77))
    if share.kind=="wide": size *= Vector2(1.48,1.52)
    elif share.kind=="medium": size *= Vector2(1.219,1.24)
    finish_rng.seed = seed_v ^ 0x22f3d87a

func grow() -> void:
    match habit:
        Habit.OBELISK: _obelisk()
        Habit.GALE: _gale()
        Habit.JAPAN: _japan()
        Habit.TRAVERSE: _traverse()
        Habit.GWINDEL: _gwindel()
        Habit.SCEPTRE: _sceptre()
    leaders = prisms.size()
    _juveniles()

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
    prisms.append(cut)
    return cut

func _sprout(x: float,z: float,lean: float,pitch: float,r: float,h: float,
        turn: float = -90.0,flat: float = 1.0) -> Cut:
    var start := bed(Vector2(hand*x,z))-Vector3.UP*(r*0.52+0.045)
    var axis := Vector3(hand*lean,1,pitch).normalized()
    var yaw := turn if turn > -80.0 else _range(-PI,PI)
    return _prism(start,axis,r,h,yaw,false,flat)

func _obelisk() -> void:
    # A broad uninterrupted window, offset by a broken shoulder of young points.
    var r := _range(0.382,0.495)
    var h := _range(1.98,2.52)
    _sprout(-0.09,-0.045,_range(0.095,0.365),_range(-0.18,0.16),r,h,
            hand*_range(-0.31,0.25)+rng.randi_range(-2,2)*PI/3.0)
    _sprout(-0.38,0.014,-_range(0.48,1.06),_range(-0.11,0.22),_range(0.153,0.214),h*_range(0.35,0.56))
    if rng.randf()<0.67:
        _sprout(0.291,-0.175,_range(0.69,1.13),-_range(0.08,0.32),0.17,h*_range(0.31,0.47))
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
    var length := _range(1.63,2.01)
    var r := _range(0.303,0.39)
    var pitch := _range(-0.24,0.10)
    _sprout(0.03,-0.047,tan(angle),pitch,r,length,hand*_range(-0.12,0.27),0.78)
    _sprout(-0.07,-0.056,-tan(split),pitch-0.058,r*_range(0.81,1.02),length*_range(0.78,1.01),
            -hand*_range(0.068,0.31),0.78)
    if rng.randf()<0.59:
        _sprout(-0.36,-0.063,-tan(split)*1.12,-0.31,0.146,length*0.5)
    _sprout(0.32,0.071,tan(angle)*1.96,0.38,0.148,_range(0.59,0.85))
    visitor = Vector2(-0.21*hand,0.329)

func _traverse() -> void:
    # A doubly terminated crystal bridges two pedestal growths. The centre
    # crosses the taller one, leaving both rhombohedral ends in free space.
    var angle := _range(0.30,0.53)
    var length := _range(2.21,2.58)
    var radius := _range(0.286,0.397)
    var direction := Vector3(hand*cos(angle),sin(angle),_range(-0.13,0.19)).normalized()
    var center := Vector3(0,0.58+0.66*sin(angle),0.114)
    _prism(center-direction*length*0.5,direction,radius,length,_range(-0.4,0.46),true)
    _sprout(0.11,-0.105,0.136,_range(-0.124,0.045),0.264,center.y+_range(0.46,0.79))
    _sprout(-0.32,-0.106,-_range(0.15,0.55),0.13,0.215,center.y+_range(0.07,0.33))
    _sprout(0.334,0.046,0.67,0.23,0.14,_range(0.59,0.85))
    visitor = Vector2(0.33*hand,0.31)

func _gwindel() -> void:
    # Open gwindel. Successive short axes describe an arc while the c axes
    # rotate, so points overlap like a flight of steps rather than a fan.
    var count := rng.randi_range(6,9)
    var yaw := _range(-0.19,0.16)*hand
    var twist := _range(0.69,1.05)
    var high := _range(1.78,2.05)
    var sweep := _range(0.33,0.72)
    var step_size := _range(0.21,0.236)
    for k in count:
        var t := float(k)/(count-1)
        var rise := high - 0.97*pow(t,1.56)
        var offset := (t-0.46)*minf(1.48,step_size*(count-1))
        var p := Vector2(hand*offset*0.85,0.044-0.18*sin(t*PI))
        var base := bed(p)-Vector3.UP*0.18
        var axis := Vector3(hand*(sweep+0.075*t),1.0,(0.48-t)*twist)
        var r := _range(0.251,0.283)*(1.0-0.32*t)
        # Keep the seam joined even across a low patch of matrix.
        if k>0: base.y = minf(base.y,prisms[k-1].origin.y+0.065)
        _prism(base,axis,r,rise+0.13,yaw+hand*twist*(t-0.5)*0.82,false,0.72)
    visitor = Vector2(-0.37*hand,0.298)
    _sprout(-0.487,0.026,sweep*0.28,0.36,0.164,high*0.58)

func _sceptre() -> void:
    var axis := Vector3(hand*_range(0.065,0.33),1.0,_range(-0.14,0.10)).normalized()
    var p := bed(Vector2(-hand*0.105,-0.059))-Vector3.UP*0.165
    var roll := _range(-0.44,0.47)
    var r := _range(0.32,0.402)
    var stem := _range(0.958,1.225)
    _prism(p+axis*stem,axis,r,_range(3.43,3.98)*r,roll,true)
    _prism(p,axis,r*0.589,stem+0.48,roll+0.032)
    var side := Vector3(-hand*_range(0.51,0.93),1.0,-0.13).normalized()
    var q := bed(Vector2(-0.32*hand,0.041))-Vector3.UP*0.116
    _prism(q+side*0.54,side,r*0.586,r*2.21,roll-0.11,true)
    _prism(q,side,r*0.332,0.866,roll-0.046)
    _sprout(0.26,-0.09,0.62,0.04,0.17,_range(0.67,0.91))
    visitor = Vector2(0.37*hand,0.263)

func _juveniles() -> void:
    # Nucleation follows discontinuous pockets along the lip of the cleft.
    var start_angle := _range(-0.38,0.33)
    var islands := rng.randi_range(4,7)
    for k in islands:
        var a := start_angle + TAU*(k+_range(-0.24,0.24))/islands
        var p := Vector2(cos(a)*0.545,sin(a)*0.349)*_range(0.84,1.17)
        if guest!=Guest.NONE and p.distance_to(visitor)<0.265: continue
        pockets.append(p)
        var scale := _range(0.72,1.38)
        for j in rng.randi_range(2,5):
            var q := p+Vector2(_range(-0.135,0.135),_range(-0.096,0.096))
            var r := _range(0.059,0.115)*scale
            var length := r*_range(3.21,5.74)
            var lean := Vector3(q.x+_range(-0.33,0.33),_range(0.53,1.19),q.y+_range(-0.24,0.24))
            _prism(bed(q)-Vector3.UP*(0.043+0.55*r),lean,r,length,_range(-PI,PI))
    for p in pockets:
        for j in rng.randi_range(5,12):
            var q := p+Vector2(_range(-0.203,0.203),_range(-0.145,0.145))
            if (q/Vector2(0.757,0.535)).length()>1.0: continue
            var r := _range(0.022,0.061)
            var lean := Vector3(q.x+_range(-0.56,0.56),_range(0.45,0.96),q.y+_range(-0.51,0.51))
            _prism(bed(q)-Vector3.UP*0.038,lean,r,r*_range(3.02,4.76),_range(-PI,PI))
