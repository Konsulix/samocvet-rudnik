## Two companions with very different cleavage. Pick a ledge after the
## realgar has grown so the accent survives in the card's front view.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Relief := preload("res://scripts/astra/realgar_relief.gd")

var rng := RandomNumberGenerator.new()
var batch := Batch.new()
var plan: Group
var profile: Relief
var golden := false
var pin := []
var patches := PackedVector4Array()

func r(a: float, b: float) -> float:
    return rng.randf_range(a,b)

func _init(group: Group, bed: Relief) -> void:
    plan = group
    profile = bed
    rng.seed = hash([group.sd,"intergrowth"])
    golden = group.guest == 1
    var hand := -1.0 if rng.randf()<0.5 else 1.0
    var here := _ledge(hand, Vector3.ZERO)
    var scale := r(0.82,1.14)
    _patch(here, scale)
    if rng.randf() < 0.63:
        var there := _ledge(-signf(here.x),here)
        if here.distance_to(there) > 0.4:
            _patch(there, scale*r(0.48,0.72))
    plan.badge(Group.GUEST[group.guest], Group.GUEST_NAME[group.guest], pin)

# Test the proposed crown and points along the line of sight against
# the already tilted bodies. Leave clear space around the leader.
func _clearance(p: Vector3) -> float:
    var gap := 10.0
    for i in plan.bodies.size():
        if i >= plan.major and i < plan.rooted:
            continue
        var gem := plan.bodies[i]
        var local := gem.axes.transposed()*(p-gem.origin)/gem.radius
        var x := absf(local.x+gem.lines.z*local.z)-1.0
        var y := local.y+gem.lines.x*local.x+gem.lines.y*local.z
        var side := maxf(x,absf(local.z)-gem.depth)
        var v := maxf(-y, y-gem.high)
        gap = minf(gap, gem.radius*maxf(side,v))
        if gap < -0.07:
            return gap
    return gap

func _ledge(direction: float, avoid: Vector3) -> Vector3:
    var best := -INF
    var chosen := Vector3.ZERO
    for i in 72:
        var theta := r(0.03, PI-0.03)
        var radius := r(0.51,0.89)
        var p := Vector3(plan.spread.x*cos(theta)*radius, 0, plan.spread.z*sin(theta)*radius)
        p.y = profile.sample_y(p)
        if p.y < plan.seat(p.x,p.z).y-0.123 or (avoid != Vector3.ZERO and p.distance_to(avoid)<0.45):
            continue
        var support := 0.0
        for side: Vector3 in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
            var altitude := profile.sample_y(p+side*0.082)
            if absf(altitude-p.y)<0.11:
                support += 0.14
        var tip := p+Vector3(0,0.205,0.066)
        var mid := p+Vector3(0,0.082,0.028)
        var clearance := minf(_clearance(tip),_clearance(mid)+0.031)
        var sight := minf(_clearance(tip+Vector3(0,0.037,0.19)),
                _clearance(tip+Vector3(0,0.085,0.49)))
        var score := 3.2*minf(0.15,clearance)+2.0*minf(sight,0.09)
        score += 0.36*p.z/plan.spread.z+0.22*direction*p.x+0.39*p.y+support
        score -= 0.55*maxf(0.0,clearance-0.21)
        if score > best:
            best = score
            chosen = p
    if best == -INF:
        chosen.y = profile.sample_y(chosen)
    return chosen

func _patch(p: Vector3, scale: float) -> void:
    var hand := signf(p.x)
    var lean := r(0.1, 0.44)*hand
    var depth := r(0.12,0.43)
    patches.append(Vector4(p.x,p.y,p.z,scale))
    var count := rng.randi_range(13,21) if golden else rng.randi_range(8,15)
    for i in count:
        var f := i/float(count)
        var x := 0.0 if i==0 else r(-1,1)*sqrt(f)
        var z := 0.0 if i==0 else r(-1,1)*sqrt(f)
        var base := p+Vector3(x*0.244,0,z*0.154)*scale
        var surface := profile.sample_y(base)
        if surface <= Relief.EMPTY or absf(surface-p.y)>0.136:
            continue
        base.y = surface
        var angle := lean+x*0.92+r(-0.2,0.18)
        var pitch := depth+z*0.47+r(-0.2,0.19)
        var y := Vector3(sin(angle)*cos(pitch), cos(angle)*cos(pitch), sin(pitch))
        var size := scale*(1.0 if i==0 else r(0.72,1.08)*(1.0-0.62*f))
        var long := size*(0.283 if golden else 0.34)
        var width := size*(r(0.045,0.086) if golden else r(0.065,0.118))
        var turn := r(-0.74,0.68) if golden else r(-1.3,1.3)
        var basis := Habit.frame(y, turn)
        var stem := width*0.61+0.032
        var gem := Habit.new(base-y*stem, basis, width, long+stem, 0.22 if golden else 0.86)
        gem.roll = rng.randf()
        gem.wear = r(0.14,0.85)
        gem.heat = r(0.21,0.98)
        gem.rim = r(0.015,0.044)
        if golden:
            _orpiment(gem)
        else:
            _spar(gem)
        gem.emit(batch, 0, i < 6)
        profile.ground_shadow(base,width,0.49 if golden else 0.0)
        if pin.is_empty():
            pin = gem.pin(0.71)

# Orpiment books open at the tip, pinched and embedded at the root.
func _orpiment(gem: Habit) -> void:
    var a := Vector3(1,-r(0.018,0.069),r(-0.26,0.27))
    var b := Vector3(0,0,1)
    var c := Vector3(r(-0.45,0.33),1,0.23)
    var h := gem.high
    gem.cut(a, 0.78)
    gem.cut(Vector3(-a.x,a.y,-a.z), 0.74)
    gem.cut(b, gem.depth)
    gem.cut(-b, gem.depth)
    gem.cut(c,h)
    gem.cut(-c,0)
    gem.cut(a+c*0.71,0.41+h*0.71)
    gem.cut(-a+c*1.12,0.51+h*1.12)
    var split := r(0.55,0.82)
    gem.cut(a+b*1.8,split+0.29)
    gem.cut(-a-b*1.6,1.04)
    gem.cut(b+c*0.26,gem.depth*0.47+0.26*h)
    gem.cut(-b+c*0.41,gem.depth*0.61+0.41*h)

# Three asymmetric rhombohedral terminal faces over a narrow prism.
func _spar(gem: Habit) -> void:
    var x := Vector3.RIGHT
    var z := Vector3.BACK
    var y := Vector3.UP
    var h := gem.high
    var k := r(0.38,0.82)
    gem.cut(x,0.88)
    gem.cut(-x,0.88)
    gem.cut(z,gem.depth)
    gem.cut(-z,gem.depth)
    gem.cut(y,h)
    gem.cut(-y,0)
    for side: float in [-1.0,1.0]:
        for front: float in [-1.0,1.0]:
            gem.cut(side*x*0.5+front*z*0.866025,0.84)
    for i in 3:
        var a := TAU*i/3.0
        var n := Vector3(cos(a),0,sin(a))
        gem.cut(n+k*y,k*h+r(-0.07,0.22))
        gem.cut(-n+y*0.54,0.54*h+0.19)
