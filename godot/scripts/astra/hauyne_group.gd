## Layout coordinates are directions from the centre of the host.
## A traditional vent exposes one large face. A fault follows a low seam,
## whereas the chimney turns that seam over the lip and down one side.
extends RefCounted

const Plan := preload("res://scripts/astra/hauyne_plan.gd")
const Host := preload("res://scripts/astra/hauyne_host.gd")
const Habit := preload("res://scripts/astra/hauyne_habit.gd")

var plan: Plan
var bed: Host
var stones: Array[Habit] = []
var overgrowth: Habit
var rng := RandomNumberGenerator.new()
var hand: float

func _init(sd: int, blueprint: Plan, level: int) -> void:
    plan = blueprint
    rng.seed = sd ^ 0x126df5
    if plan.form!=Plan.Form.FREE:
        bed = Host.new(sd,plan.scale,plan.axes,plan.palette,plan.cleft)
    hand = plan.hand
    match plan.form:
        Plan.Form.VENT: _vent()
        Plan.Form.SADDLE: _saddle()
        Plan.Form.VEIN: _vein()
        Plan.Form.CHIMNEY: _chimney()
        Plan.Form.CALDERA: _caldera()
        Plan.Form.RAIN: _spring()
        Plan.Form.FREE: Plan.Floater.grow(rng,_floating,2.1,0.86,rng.randi_range(0,5))
        Plan.Form.HOPPER: _hopper()
    for stone in stones:
        var severity := 1.0 if stone.index==0 else 0.67
        if plan.form==Plan.Form.HOPPER: severity = 0.28
        if level>0 and plan.form==Plan.Form.FREE and stone.index>0:
            # Follow a newly exposed host face without changing the roll
            # or count of the daughter crystals on a damaged floater.
            var out := stone.attachment.normalized()
            var contact := stones[0].shoulder(out)
            stone.center += contact-stone.attachment
            stone.attachment = contact
        stone.damage(sd,level,severity)
    if plan.overgrown:
        _second_growth()

func _vary(a: float, b: float) -> float:
    return rng.randf_range(a,b)

func _sit(x: float, z: float, radius: float, lift: float, tall := 1.0,
        level := 1.0, free := false) -> bool:
    if stones.size()>=32: return false
    var i := stones.size()
    var point := bed.site(x*hand,z,level)
    var normal := bed.frame*Vector3(0.31*hand*x,level,0.42*z).normalized()
    if level<0.92:
        normal = bed.frame*Vector3(hand*x,level*0.52,z).normalized()
    var center := point+normal*lift*radius
    if free:
        var allowance := 0.065 if plan.form==Plan.Form.CALDERA else 0.36
        for older in stones:
            if older.clearance(center)<allowance*radius:
                return false
    var aspect := Vector3(_vary(0.87,1.08),tall*_vary(0.92,1.08),_vary(0.83,1.09))
    var orientation := Basis.from_euler(Vector3(_vary(-0.74,0.64),_vary(-1.5,1.5),_vary(-0.9,0.9)))
    var wear := _vary(0.017,0.074)+0.085*pow(rng.randf(),4.0)
    if plan.eroded:
        wear = _vary(0.25,0.465)
        aspect *= Vector3(1.11,0.88,1.02)
    if radius<0.18: wear += _vary(0.0,0.11)
    var polish := clampf(plan.purity+_vary(-0.13,0.14),0.14,0.99)
    var habit := clampf(plan.cut+_vary(-0.085,0.085),0.98,1.32)
    if plan.broad and i==0:
        # A broad {110} face aimed at the viewer.
        var face := Basis(Vector3(0,1,1).normalized(),Vector3(0,-1,1).normalized(),Vector3.RIGHT)
        var pose := Vector3(_vary(-0.31,-0.035),_vary(-0.19,0.19),_vary(-0.38,0.38))
        orientation = Basis.from_euler(pose)*face
        aspect = Vector3(_vary(1.05,1.16),_vary(1.02,1.12),_vary(1.02,1.21))
        polish = _vary(0.69,0.92)
        wear = _vary(0.021,0.075)
        habit = _vary(1.015,1.12)
    var growth := Habit.new(i,rng,center,orientation,radius,aspect,polish,wear,habit)
    # Keep the actual sampled point inside the grain, even if a cleavage
    # plane removed most of the underside of an unusually shallow crystal.
    var reach := growth.shoulder(-normal).distance_to(center)
    if lift*radius>reach*0.88:
        growth.center = point+normal*reach*0.88
    growth.attachment = point
    stones.append(growth)
    return true

func _tail(count: int, begin: Vector2, end: Vector2, largest: float) -> void:
    for j in count:
        var along := (_vary(0.0,1.0)+j)/count
        var p := begin.lerp(end,along)
        var r := largest*(1.0-0.64*along)*_vary(0.61,1.11)
        _sit(p.x+_vary(-0.19,0.19),p.y+_vary(-0.19,0.19),r,_vary(0.08,0.37),1.0,1.0,true)

func _vent() -> void:
    var r := _vary(0.68,0.83)
    if not plan.broad:
        r = minf(0.76*plan.scale.x,r*(0.84 if plan.eroded else 0.93))
    var lower := 0.47 if plan.broad else 0.37
    _sit(_vary(-0.29,0.03),_vary(-0.21,0.08),r,_vary(lower,0.51),_vary(1.0,1.16))
    _tail(rng.randi_range(5,11),Vector2(0.38,0.12),Vector2(1.34,0.53),_vary(0.16,0.29))
    if rng.randf()<0.57:
        _tail(6,Vector2(-0.09,0.72),Vector2(-1.04,0.69),0.115)

func _saddle() -> void:
    var r := _vary(0.57,0.68)
    _sit(-_vary(0.40,0.61),-0.17,r,0.47,_vary(1.06,1.27))
    _sit(_vary(0.46,0.72),0.12,r*_vary(0.68,0.96),_vary(0.29,0.48),_vary(0.86,1.05))
    if rng.randf()<0.78:
        _sit(_vary(-0.15,0.25),0.89,r*_vary(0.34,0.53),0.31,1.06)
    _tail(9,Vector2(0.67,0.63),Vector2(-0.83,1.07),0.165)

func _vein() -> void:
    var width := _vary(0.41,0.56)
    var length := rng.randi_range(4,6)
    var stop := rng.randi_range(1,length-2)
    for k in length:
        var j := posmod(k+stop,length)
        var t := 2.0*j/(length-1)-1.0
        var x := t*1.12+_vary(-0.096,0.096)
        var z := -t*0.32+_vary(-0.26,0.27)
        var r := width if k==0 else width*_vary(0.49,0.88)*(1.0-absf(t)*0.20)
        _sit(x,z,r,_vary(0.19,0.49),_vary(1.02,1.34))
    _tail(14,Vector2(1.24,0.18),Vector2(-1.25,0.92),0.19)
    _tail(7,Vector2(-1.04,-0.36),Vector2(0.78,-0.59),0.16)

func _chimney() -> void:
    var r := _vary(0.46,0.60)
    _sit(_vary(-0.48,-0.08),_vary(-0.12,0.26),r,0.36,_vary(0.96,1.27))
    var shoulder := _vary(0.27,0.68)
    _sit(0.84,_vary(0.73,1.13),r*_vary(0.39,0.63),0.31,1.05,shoulder)
    var count := rng.randi_range(5,9)
    var fall := _vary(0.75,1.4)
    for j in count:
        var t := float(j)/count
        var height := shoulder+0.22-fall*t+_vary(-0.12,0.12)
        var x := lerpf(0.83,-0.51,t)+_vary(-0.34,0.34)
        _sit(x,1.0,_vary(0.084,0.237)*(1.0-t*0.37),_vary(0.12,0.33),1.09,height,true)
    for j in 17:
        var t := rng.randf()
        _sit(0.82-1.41*t+_vary(-0.35,0.35),1.0,_vary(0.029,0.084),0.12,1.0,shoulder+0.24-fall*t,true)

func _caldera() -> void:
    _sit(-0.3,-0.22,_vary(0.29,0.38),0.42,1.16)
    for j in 110:
        var a := rng.randf()*TAU
        var d := 0.83*sqrt(rng.randf())
        var r := _vary(0.158,0.265) if j<30 else _vary(0.054,0.147)
        _sit(d*cos(a),d*sin(a),r,_vary(0.14,0.45),_vary(0.87,1.19),1.0,true)
        if stones.size()>=26: break

func _spring() -> void:
    _sit(-0.16,0.03,0.58,0.32,1.04)
    _sit(0.74,0.22,0.29,0.28)
    _tail(8,Vector2(0.51,0.67),Vector2(-1.16,0.37),0.156)

func _floating(foot: Vector3, axis: Vector3, length: float, radius: float,
        roll: float, _double_ended: bool) -> void:
    var main := stones.is_empty()
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    var center := foot+axis*(length*0.5)
    var aspect := Vector3(1.0,0.5*length/radius,_vary(0.85,1.09))
    var socket := center
    if not main:
        # Euhedral daughters crop out on the fully formed lower faces too.
        var out := foot.normalized()
        socket = stones[0].shoulder(out)
        center = socket-out*0.24*radius
        aspect.y = _vary(1.04,1.46)
        for i in range(1,stones.size()):
            if stones[i].clearance(center)<radius*0.24: return
    var growth := Habit.new(stones.size(),rng,center,frame,radius,aspect,plan.purity,
        _vary(0.018,0.11),plan.cut)
    growth.attachment = socket
    stones.append(growth)

func _hopper() -> void:
    # Skeletal growth on a {111} corner. The three fast edges advance
    # in tilted, overlapping tiers around a slow, recessed centre.
    _sit(-0.15,-0.16,0.52,0.29)
    var axis := Vector3(hand*_vary(-0.36,0.36),_vary(0.63,1.37),1.0).normalized()
    var right := axis.cross(Vector3.UP).normalized()
    var start := right.cross(axis).rotated(axis,hand*_vary(0.12,1.57))
    var count := rng.randi_range(4,6)
    var opening := _vary(0.385,0.47)
    var height := _vary(0.64,0.81)
    var stride := Vector3(1.0,_vary(0.71,1.09),_vary(0.54,0.72))
    var next := rng.randi_range(0,2)
    for j in 3:
        var out := start.rotated(axis,TAU*(j+next)/3+_vary(-0.14,0.14))
        var along := out.cross(axis)
        var bearing := Basis(along,out,axis).rotated(along,_vary(-0.43,-0.08))
        var sweep := _vary(-0.15,0.19)
        var roll := _vary(-0.24,0.13)
        var extent := _vary(0.81,1.16)
        var thickness := _vary(0.20,0.257)
        for tier in count:
            var k := float(tier)/(count-1)
            var climb := lerpf(0.13,height*stride[j],k)
            var gap := lerpf(0.16,opening*extent,k)
            var mid := stones[0].center+axis*climb+out*gap+along*(sweep*k)
            var r := thickness*_vary(0.95,1.06)
            var aspect := Vector3(lerpf(1.49,2.1,k)*_vary(0.93,1.12),1.06,0.84)
            var twist := bearing.rotated(axis,roll*k+_vary(-0.038,0.038))
            var rib := Habit.new(stones.size(),rng,mid,twist,r,aspect,
                _vary(0.24,0.78),_vary(0.032,0.167),_vary(1.06,1.24))
            stones.append(rib)
        var tip := stones.back() as Habit
        for sign_x: float in [-1.0,1.0]:
            if rng.randf()<0.54: continue
            var corner := along*sign_x
            var bud := tip.shoulder((corner+axis*0.27).normalized())
            stones.append(Habit.new(stones.size(),rng,bud,bearing,thickness*_vary(0.39,0.87),
                Vector3(1.14,1.0,1.26),_vary(0.41,0.78),0.047,_vary(1.01,1.22)))
    _tail(12,Vector2(0.29,0.39),Vector2(1.24,0.51),0.229)

func _second_growth() -> void:
    # A younger generation follows an exposed, oblique ridge of the parent.
    # The axes stay close to the older lattice. Fresh edges survive even
    # where the first, much larger grain was partly dissolved.
    var parent := stones[0]
    var side := -hand if plan.form!=Plan.Form.CHIMNEY else hand
    var rise := _vary(-0.15,0.67)
    var face := Vector3(side*_vary(0.69,1.08),rise,_vary(0.56,0.91)).normalized()
    var row := Vector3(-side*_vary(-0.21,0.88),1.0,_vary(-0.36,0.34))
    row = row.slide(face).normalized()
    var across := face.cross(row)
    var first := stones.size()
    var radius := _vary(0.294,0.374)
    for k in rng.randi_range(7,11):
        if stones.size()>=32: break
        var along := [0.0,-0.47,0.46,-0.77,0.76][k] as float if k<5 else _vary(-0.81,0.81)
        var shift := _vary(-0.08,0.08) if k<5 else _vary(0.18,0.37)
        var normal := (face+row*along+across*shift).normalized()
        var grade := maxf(0.34,1.0-0.18*k)
        var size := radius*grade*parent.size*_vary(0.81,1.13)
        var p := parent.shoulder(normal)+size*normal*_vary(0.02,0.21)
        var open := true
        for i in range(1,stones.size()):
            if stones[i].clearance(p)<size*(-0.15 if i>=first else 0.37):
                open = false
                break
        if not open and k!=0: continue
        var frame := parent.frame.rotated(normal,_vary(-0.17,0.17))
        var aspect := parent.aspect*Vector3(_vary(0.84,1.05),_vary(0.98,1.27),_vary(0.82,1.06))
        var new_grain := Habit.new(stones.size(),rng,p,frame,size,aspect,
            _vary(0.39,0.95),_vary(0.018,0.089),_vary(1.01,1.19))
        new_grain.strength *= _vary(0.61,0.92)
        if k==0: overgrowth = new_grain
        stones.append(new_grain)
