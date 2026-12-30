## Every layout is assembled at the fracture plane y=0, then turned as a
## whole. Composition and the later knapping have independent seed streams.
extends RefCounted

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
enum Form { FLAKE, CLEFT, FAN, TEARS, FLOW, ROSE, BLISTER, FLOAT }
enum Shape { BLOCK, KNIFE, NODULE, PETAL, SLICE, BASIN, SPINDLE }
const FORMS := ["flake","cleft","fan","tears","flow","rose","blister","floater"]

var form: int
var glass: Array[Dictionary] = []
var bed := {}
var _rng := RandomNumberGenerator.new()
var _pose := Basis.IDENTITY

static func choose(seed_v: int) -> int:
    var stream := RandomNumberGenerator.new()
    stream.seed=seed_v ^ 0x8BFE129
    var u := stream.randf()
    if u<0.22: return Form.FLOAT if Floater.occurs(seed_v,0.36) else Form.FLAKE
    if u<0.41: return Form.CLEFT
    if u<0.58: return Atypical.choose(u,0.50,0.062,[Form.BLISTER],Form.FAN)
    if u<0.67: return Form.TEARS
    if u<0.92: return Form.FLOW
    return Form.ROSE

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func _init(seed_v: int,fall := false) -> void:
    form=choose(seed_v)
    _rng.seed=seed_v ^ 0x3B78933
    var flip := 1.0 if _rng.randf()<0.5 else -1.0
    var slope := _f(-0.15,0.15)
    var swing := _f(-0.22,0.22)
    _pose=Basis.from_euler(Vector3(_f(0.01,0.19),swing,slope))
    if fall:
        _overhang(flip,swing)
        return
    match form:
        Form.FLAKE:
            _pose=Basis.IDENTITY
            var face := Basis.from_euler(Vector3(_f(-0.16,0.11),_f(-0.46,0.45),_f(-0.74,0.7)))
            _add(Vector3.ZERO,face,Vector3(_f(0.62,0.99),1.0,_f(0.36,0.61)),52)
        Form.CLEFT: _cleft(flip)
        Form.FAN: _fan(flip)
        Form.TEARS:
            _pose=Basis.from_euler(Vector3(_f(0.44,0.93),swing,_f(-0.52,0.52)))
            _tears(flip)
        Form.FLOW:
            _pose=Basis.from_euler(Vector3(_f(0.07,0.28),swing,flip*_f(0.18,0.55)))
            _flow(flip)
        Form.ROSE:
            _pose=Basis.from_euler(Vector3(_f(1.14,1.35),swing*0.57,_f(-1.3,1.3)),EULER_ORDER_ZYX)
            _rose(flip)
        Form.BLISTER: _blister(flip)
        Form.FLOAT:
            _pose=Basis.IDENTITY
            Floater.grow(_rng,_spindle,_f(2.08,2.52),_f(0.36,0.53),_rng.randi_range(1,4))

# A freely chilled spindle. The two broken points share one continuous
# glass body. Thin spalls still cling obliquely to its broad waist.
func _spindle(foot: Vector3, axis: Vector3, length: float, radius: float, roll: float, _both: bool) -> void:
    var main := glass.is_empty()
    if not main:
        # A spall follows the flow of the melt along the spindle.
        var spine: Vector3=glass[0].pose.y
        axis=(axis*0.53+spine*signf(axis.dot(spine))).normalized()
        foot*=0.86
        length*=0.84
    var across := axis.cross(Vector3.BACK).normalized()
    var frame := Basis(across,axis,across.cross(axis))*Basis(Vector3.UP,sin(roll)*0.43)
    var center := foot+axis*length*(0.5 if main else 0.31)
    _add(center,frame,Vector3(radius,length*0.56,radius*_f(0.58,0.84)),43 if main else 18,Shape.SPINDLE)

# A burst steam blister in a folded lava skin. Broken plates share edges
# around a skew empty throat. Their lips curl away on opposite sides.
func _blister(s: float) -> void:
    _host(_f(0.79,0.96),_f(0.23,0.36),_f(0.52,0.67))
    var width := _f(0.49,0.69)
    var height := _f(0.62,0.82)
    var rake := s*_f(0.18,0.56)
    var n := _rng.randi_range(6,8)
    var seam := PackedVector3Array()
    for i in n:
        var a := TAU*(i+_f(-0.15,0.15))/n
        var y := height*(1.0+cos(a))
        var x := width*sin(a)*_f(0.84,1.14)+rake*(y-height)
        seam.append(Vector3(x,y+0.055,_f(-0.16,0.13)))
    for i in n:
        var chord := seam[i]-seam[i-1]
        var axis := chord.normalized()
        var side := axis.cross(Vector3.BACK).normalized()
        var frame := Basis(side,axis,side.cross(axis))*Basis(Vector3.UP,_f(-0.48,0.32))
        var radius := _f(0.185,0.323)
        _add(seam[i-1].lerp(seam[i],0.44),frame,
            Vector3(radius,chord.length()*_f(0.97,1.18),_f(0.17,0.27)),22,Shape.SLICE)
    _blade(seam[0]-Vector3.UP*0.23,_f(0.38,0.68),_f(0.17,0.26),0.14,
        Vector3(_f(-0.23,0.26),s*0.25,-s*_f(0.76,1.33)),20)

func _add(at: Vector3, pose: Basis, size: Vector3, steps: int, shape := Shape.BLOCK) -> void:
    glass.append({at=_pose*at,pose=_pose*pose,size=size,steps=steps,shape=shape})

func _host(width: float, thickness: float, depth: float, offset := 0.0) -> void:
    bed={at=_pose*Vector3(offset,-thickness*0.81,0), pose=_pose,
        size=Vector3(width,thickness,depth)}

func _overhang(s: float, yaw: float) -> void:
    # Preserve vertical gravity. One end of the broken plate is buried
    # in the heel, the other projects out over a shallow glass pool.
    _pose=Basis(Vector3.UP,yaw)
    _host(_f(1.02,1.17),_f(0.27,0.35),_f(0.69,0.81))
    _add(Vector3(s*0.26,0.034,0.068),Basis(Vector3.RIGHT,-0.5*PI),
        Vector3(_f(0.71,0.8),_f(0.53,0.61),0.165),39,Shape.BASIN)
    var tall := form==Form.CLEFT
    var lean := _f(-0.13,0.18)
    var a := _f(0.18,0.46) if tall else _f(-0.31,0.09)
    var height := _f(1.12,1.32) if tall else _f(1.28,1.54)
    var brace := Basis.from_euler(Vector3(_f(-0.12,0.07),_f(-0.26,0.34),-s*lean))
    _add(Vector3(-s*0.51,0.49*height,-0.127),brace,
        Vector3(_f(0.36,0.49),height*0.742,_f(0.34,0.44)),34)
    var rake := Basis.from_euler(Vector3(_f(0.04,0.19),_f(-0.25,0.24),s*(a-0.5*PI)),EULER_ORDER_ZXY)
    var shape := Shape.KNIFE if tall else Shape.BLOCK
    _add(Vector3(-s*0.033,height+0.38*a,0.016),rake,
        Vector3(_f(0.39,0.53),_f(0.91,1.04),_f(0.28,0.42)),36,shape)
    if _rng.randf()<0.72:
        _blade(Vector3(-s*0.41,-0.02,0.197),_f(0.39,0.67),_f(0.17,0.26),_f(0.135,0.21),
            Vector3(_f(0.07,0.28),_f(-0.37,0.52),s*_f(0.24,0.65)),21)

func _blade(foot: Vector3, rise: float, width: float, thick: float, turn: Vector3, steps: int, shape := Shape.KNIFE) -> void:
    var pose := Basis.from_euler(turn,EULER_ORDER_ZXY)
    _add(foot+pose.y*rise*0.71,pose,Vector3(width,rise,thick),steps,shape)

func _cleft(s: float) -> void:
    _host(_f(0.80,1.03),_f(0.27,0.44),_f(0.56,0.74))
    var lean := _f(0.04,0.47)
    _blade(Vector3(s*0.06,-0.01,-0.12),_f(0.92,1.12),_f(0.42,0.58),_f(0.27,0.4),
        Vector3(_f(-0.21,0.06),_f(-0.31,0.4),-s*lean),40)
    _blade(Vector3(-s*0.23,0,0.12),_f(0.5,0.8),_f(0.245,0.361),_f(0.15,0.25),
        Vector3(_f(0.0,0.32),-s*_f(0.1,0.64),s*_f(0.42,0.84)),29)
    if _rng.randf()<0.61:
        _blade(Vector3(s*0.3,-0.05,0.24),_f(0.14,0.32),_f(0.12,0.22),_f(0.089,0.15),
            Vector3(0.3,s*0.31,-s*_f(0.33,1.01)),16)

func _fan(s: float) -> void:
    _host(_f(0.77,0.93),_f(0.25,0.38),_f(0.5,0.71),-s*0.07)
    var count := _rng.randi_range(4,6)
    var start := _f(-0.59,-0.25)
    var sweep := _f(1.17,1.72)
    var crest := _rng.randi_range(1,count-2)
    var yaw := _f(0.13,0.43)
    for i in count:
        var t := float(i)/(count-1)
        var a := start+t*sweep+_f(-0.117,0.112)
        var rise := _f(0.68,0.99)*(1.0-0.87*(t-0.37)*(t-0.37))
        var width := _f(0.227,0.417)
        var shape := Shape.SLICE if _rng.randf()<0.72 else Shape.KNIFE
        if i==crest:
            rise=_f(0.94,1.12)
            width=_f(0.32,0.46)
            shape=Shape.KNIFE
        var foot := Vector3(s*(-0.27+0.36*t),_f(-0.062,0.015),-0.29+0.59*t)
        var turn := Vector3(-0.26+0.58*t,s*(yaw+_f(-0.21,0.32)),-s*a)
        _blade(foot,rise,width,_f(0.098,0.198),turn,29 if i==crest else 24,shape)

func _tears(s: float) -> void:
    _host(_f(0.95,1.13),_f(0.36,0.54),_f(0.67,0.91))
    var big := _f(0.47,0.61)
    var pose := Basis.from_euler(Vector3(-_f(0.44,0.86),_f(-0.4,0.31),_f(-0.78,0.75)))
    _add(Vector3(-s*_f(0.16,0.32),big*_f(0.15,0.37),_f(-0.24,-0.035)),pose,
        Vector3(big,big*_f(0.91,1.27),big*_f(0.74,0.96)),41,Shape.NODULE)
    # A short seam with a second large pocket and tapering remnants.
    # Moving the seam independently of the block avoids a ring of beads.
    var small := _f(0.211,0.39)
    var seam := Vector3(s*_f(0.42,0.58),small*_f(0.04,0.34),_f(-0.3,0.27))
    _add(seam,Basis.from_euler(Vector3(_f(-1.09,-0.31),_f(-0.56,0.71),_f(0.0,PI))),
        small*Vector3(1,_f(0.86,1.28),_f(0.72,0.93)),27,Shape.NODULE)
    var n := _rng.randi_range(2,5)
    for i in n:
        var r := _f(0.095,0.207) if i<2 else _f(0.077,0.137)
        var along := _f(-0.26,0.31)
        var pos := Vector3(seam.x+s*along,0,seam.z+small+0.45*r)
        if i==1 or i==3:
            pos=Vector3(s*_f(-0.72,-0.19),0,_f(0.34,0.51))
        if i==2 or i==4:
            pos=Vector3(s*_f(0.08,0.47),0,_f(0.24,0.54))
        pos.y=r*_f(0.11,0.54)
        var turn := Vector3(_f(-1.3,1.3),_f(-1.4,1.4),_f(0.0,PI))
        _add(pos,Basis.from_euler(turn),r*Vector3(1,_f(0.92,1.48),_f(0.74,0.97)),15,Shape.NODULE)

func _flow(s: float) -> void:
    _host(_f(0.86,1.06),_f(0.39,0.57),_f(0.51,0.67),-s*0.13)
    var a := s*_f(-0.1,0.15)
    _add(Vector3(s*0.054,0.31,-0.03),Basis.from_euler(Vector3(_f(-0.35,-0.07),_f(-0.1,0.18),a)),
        Vector3(_f(1.03,1.21),_f(0.48,0.68),_f(0.44,0.61)),43)
    _add(Vector3(s*0.36,0.068,0.27),Basis.from_euler(Vector3(_f(-0.24,0.28),-s*0.16,-s*1.14)),
        Vector3(_f(0.16,0.28),_f(0.51,0.82),_f(0.12,0.25)),24,Shape.KNIFE)

# A single wound strip of knapped flakes. The outer lips fall away
# from the centre, exposing the next turn of the spiral underneath.
func _rose(s: float) -> void:
    _host(_f(0.59,0.79),_f(0.23,0.36),_f(0.51,0.73))
    var spread := _f(-0.07,0.11)
    var a := _f(0,TAU)
    for tier in 3:
        var t := tier*0.5
        var petals := tier+3
        a+=s*_f(0.54,0.95)
        for i in petals:
            var phi := a+s*TAU*(i+_f(-0.07,0.07))/petals
            var spin := Basis(Vector3.UP,phi)
            var rake := _f(0.11,0.19)+t*0.59+spread
            var pose := spin*Basis(Vector3.RIGHT,rake)*Basis(Vector3.UP,PI+s*_f(0.21,0.38))
            var size := Vector3(_f(0.21,0.264)+0.4*t,_f(0.368,0.42)+0.134*t,_f(0.066,0.086)+t*0.026)
            var center := spin*Vector3(s*0.088,0.445-0.164*t,0.103+0.432*t)
            _add(center,pose,size,17+tier*3,Shape.PETAL)
