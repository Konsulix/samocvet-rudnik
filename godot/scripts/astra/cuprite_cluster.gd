## Growth in the coordinates of the exposed ironstone ledge.
extends RefCounted

const Plan := preload("res://scripts/astra/cuprite_plan.gd")
const Habit := Plan.Habit
const Crystal := preload("res://scripts/astra/cuprite_crystal.gd")
const Bed := preload("res://scripts/astra/cuprite_ironstone.gd")
const Batch := preload("res://scripts/astra/batch.gd")

var gems: Array[Crystal] = []
var rng := RandomNumberGenerator.new()
var plan: Plan
var frame: Basis
var bed: Bed
var hand: float
var width: Vector3
var grains := Batch.new()
var split := Vector3.ZERO
var suspension := Vector4.ZERO
var coat: int = -1
var rind_plane := Vector4.ZERO

func _init(sd: int, traits: Plan, share: Dictionary, integ: int) -> void:
    plan = traits
    hand = plan.hand
    rng.seed = sd ^ 0x7d394e
    var pitch := _f(0.11,0.31)
    var tilt := _f(-0.31,0.27)
    width = Vector3(_f(0.96,1.08),_f(0.47,0.68),_f(0.70,0.83))
    match plan.habit:
        Habit.BANK:
            tilt = _f(0.38,0.81)
            pitch = _f(0.23,0.44)
            width *= Vector3(1.21,0.82,0.87)
        Habit.SADDLE:
            tilt = _f(-0.07,0.29)
            width *= Vector3(1.14,0.96,0.92)
        Habit.TERRACE:
            pitch = _f(0.56,0.84)
            tilt = _f(-0.64,-0.23)
            width *= Vector3(1.09,0.81,1.29)
        Habit.SCREW:
            tilt = _f(-0.19,0.11)
            pitch = _f(0.01,0.16)
            width *= Vector3(0.83,0.85,0.83)
        Habit.CASKET:
            pitch = _f(0.035,0.135)
            tilt = _f(-0.21,0.18)
            width *= Vector3(0.89,0.87,0.86)
    frame = Basis(Vector3.BACK,hand*tilt)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,_f(-0.12,0.17))
    var margin := Vector3(1.17,1.0,1.23)
    if share.kind=="compact":
        margin = Vector3.ONE
        # A low plate can cover almost the entire compact shelf when
        # seen from above. Leave some room for the common growers.
        if plan.habit==Habit.SCREW: margin = Vector3(1.12,1.07,1.14)
        if plan.habit==Habit.CUBES: margin = Vector3(1.063,1.04,1.072)
        if plan.habit==Habit.SUMMIT: margin = Vector3(1.028,1.03,1.057)
    if share.kind=="wide": margin = Vector3(1.39,1.07,1.51)
    bed = Bed.new(sd,frame,width*margin)
    match plan.habit:
        Habit.SUMMIT: _summit()
        Habit.BANK: _bank()
        Habit.CUBES: _cubes()
        Habit.SADDLE: _saddle()
        Habit.TERRACE: _terrace()
        Habit.SCREW: _screw()
        Habit.CASKET: _casket()
    if plan.badges.has("cuprite_fault"): _cleft()
    if plan.badges.has("cuprite_rind"):
        coat = 0
        # The mantle grows before the fresh oblique break.
        gems[0].chip(Vector3(-0.53*hand,0.16,1.0),0.38,0.66)
        rind_plane = gems[0].scars[-1]
    if integ<88:
        var count := 2 if integ>=70 else (3 if integ>=50 else 5)
        for i in mini(gems.size(),count):
            gems[i].strike(integ,hand if i%2==0 else -hand,1.0-0.085*i)
    _skirt(sd)

func _f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _turn(q: Vector3) -> Basis:
    return frame*Basis.from_euler(Vector3(q.x,hand*q.y,hand*q.z))

func _angle() -> Vector3:
    return Vector3(_f(-0.37,0.56),_f(-0.97,0.93),_f(-0.68,0.59))

func _add(p: Vector3, rot: Basis, r: float, limit: float, stretch := Vector3.ONE) -> Crystal:
    var age := plan.wear if gems.is_empty() else clampf(plan.wear+_f(-0.13,0.23),0.025,0.99)
    var aspect := Vector3(_f(0.945,1.071),_f(0.948,1.116),_f(0.92,1.04))
    var gem := Crystal.new(p,rot,r,limit,age,rng.randi(),stretch*aspect)
    gems.append(gem)
    return gem

func _root(x: float, z: float, r: float, lift: float, angle: Vector3, limit: float,
        stretch := Vector3.ONE) -> Crystal:
    var ledge := bed.ledge(x*hand,z)
    var gem := _add(ledge,_turn(angle),r,limit,stretch)
    # A stretched, tilted octahedron can have a shallower root than its
    # radius suggests. Leave the actual point on the rock inside the gem.
    var down := (gem.axes.transposed()*(-frame.y))/gem.extent
    gem.center += frame.y*minf(r*lift,gem.shape.reach(down)*0.89)
    _stop_at_sole(gem,ledge)
    return gem

# Clip deeply buried roots before weathering the exposed tips. A ray from
# underneath meets the actual bottom of the slab, even on a tilted terrace.
# Keep the contact point and leave the four optical cuts for visible chips.
func _stop_at_sole(gem: Crystal, ledge: Vector3) -> void:
    var down := -frame.y
    var axis := (gem.axes.transposed()*down)*gem.extent
    var centre := down.dot(gem.center)
    var contact := down.dot(ledge)+0.05
    var start := 0
    for pass_id in 4:
        var limit := INF
        var seen := {}
        for i in range(start,gem.shape.faces.size()):
            for tip in gem.shape.faces[i]:
                var depth := centre+axis.dot(tip)
                if depth<maxf(0.13,contact+0.001) or seen.has(tip): continue
                seen[tip]=true
                var sole := bed.project(gem.world(tip),down)
                if not sole.is_finite(): continue
                var floor_depth := down.dot(sole)
                if depth>floor_depth-0.012:
                    limit = minf(limit,maxf(contact,floor_depth-0.055))
        if limit==INF: break
        # On a broken slope, check just the new rim against the rock.
        start = gem.shape.faces.size()
        gem.shape.cut(axis,limit-centre)

func _summit() -> void:
    var a := Vector3(_f(-0.29,0.11),_f(0.22,0.66),_f(-0.41,0.026))
    var r := _f(0.779,0.938)
    _root(_f(-0.265,-0.088),-0.103,r,_f(0.41,0.59),a,_f(1.025,1.165),Vector3(1,1.18,1))
    _root(_f(0.42,0.59),_f(-0.1,0.17),_f(0.358,0.554),0.51,_angle(),_f(1.02,1.38))
    _root(-0.57,0.24,_f(0.178,0.38),0.37,_angle(),_f(1.03,1.27))
    if rng.randf()<0.72: _root(_f(-0.24,0.38),0.402,_f(0.17,0.29),0.26,_angle(),1.18)
    if rng.randf()<0.49: _root(0.66,0.31,_f(0.12,0.22),0.42,_angle(),1.08)

func _bank() -> void:
    var limit := _f(1.047,1.37)
    var main := _angle()*0.72
    _root(_f(0.02,0.22),-0.063,_f(0.55,0.691),0.52,main,limit)
    _root(-0.507,0.088,_f(0.434,0.541),0.45,main*0.58+_angle()*0.47,limit)
    _root(0.677,-0.054,_f(0.322,0.455),0.49,_angle(),limit+0.07)
    _root(-0.86,-0.116,_f(0.243,0.354),0.36,_angle(),1.063)
    _root(0.926,0.091,_f(0.129,0.246),0.46,_angle(),1.13)
    _root(-0.152,0.319,_f(0.185,0.277),0.37,_angle(),limit)
    if rng.randf()<0.65: _root(0.413,0.331,0.219,0.42,_angle(),1.16)

func _cubes() -> void:
    var angle := Vector3(_f(-0.19,0.17),_f(0.32,0.74),_f(-0.53,-0.137))
    _root(-0.212,-0.13,_f(0.719,0.901),0.53,angle,_f(2.44,2.85))
    _root(0.433,0.083,_f(0.444,0.667),0.41,angle+Vector3(0.18,-0.78,0.64),_f(2.19,2.76))
    _root(-0.609,0.16,_f(0.254,0.387),0.43,_angle(),_f(2.29,2.73))
    _root(0.017,0.393,_f(0.181,0.302),0.3,_angle(),_f(1.36,2.26))
    if rng.randf()<0.62: _root(0.67,-0.195,0.255,0.29,_angle(),1.82)

func _saddle() -> void:
    var h := _f(0.98,1.37)
    _root(-0.395,-0.09,_f(0.59,0.746),0.56,Vector3(_f(-0.25,0.17),_f(-0.6,0.43),_f(0.17,0.59)),
        _f(1.09,1.41),Vector3(1,h,1))
    _root(0.452,0.019,_f(0.484,0.667),0.58,Vector3(0.04,_f(0.21,0.79),_f(-0.54,-0.03)),
        _f(1.027,1.27),Vector3(1,_f(1.0,1.37),1))
    _root(0.045,0.286,0.314,0.41,_angle(),1.37)
    _root(0.736,-0.213,0.241,0.49,_angle(),1.17)
    if rng.randf()<0.63: _root(-0.59,0.369,0.204,0.36,_angle(),1.127)

func _terrace() -> void:
    var a := _angle()
    _root(-0.213,-0.182,_f(0.517,0.706),0.59,a,_f(1.62,2.04))
    _root(0.42,0.129,_f(0.352,0.513),0.42,_angle(),_f(1.71,2.16))
    _root(-0.257,0.415,_f(0.281,0.422),0.39,_angle(),1.894)
    _root(0.273,-0.521,0.302,0.49,_angle(),1.73)
    _root(-0.66,0.118,0.244,0.43,_angle(),1.83)
    for k in rng.randi_range(1,4):
        var t := _f(-2.2,2.8)
        _root(0.797*cos(t),0.627*sin(t),_f(0.135,0.24),0.33,_angle(),_f(1.1,1.97))

# Strongly tabular crystals overlap in a rising, oblique spiral. The
# uppermost plate is first in the batch, to take the brunt of any damage.
func _screw() -> void:
    var rise := _f(1.14,1.47)
    var begin := _f(-0.39,0.43)
    var step := _f(0.298,0.517)
    var slope := _f(-0.22,0.08)
    var base := bed.ledge(0.0,0.0)
    for k in range(7,-1,-1):
        var u := k/7.0
        var angle := begin+step*k+_f(-0.089,0.089)
        var q := Vector3(hand*(0.19*cos(1.53*angle)+slope*u),rise*u+0.066,0.129*sin(angle*1.77))
        var r := _f(0.453,0.571)*(1.08-0.36*u*u)
        var s := Vector3(_f(1.21,1.46),_f(0.53,0.71) if k!=7 else 1.18,_f(0.79,1.06))
        var rot := _turn(Vector3(_f(-0.13,0.17),angle,0.21-0.41*u+_f(-0.12,0.11)))
        var gem := _add(base+frame*q,rot,r,_f(1.16,1.61),s)
        if k<7 and rng.randf()<0.67:
            var p := gem.world(Vector3(0.79 if k%2==0 else -0.81,0.0,0.15))
            for j in rng.randi_range(2,5):
                _grain(p+rot.x*_f(-0.054,0.054)+rot.z*_f(-0.048,0.048),_f(0.058,0.123),rot)
    _root(-0.392,0.104,0.282,0.51,_angle(),1.18)
    _root(0.368,0.201,0.249,0.37,_angle(),1.11)

# An octahedron grew its twelve ribs but no faces. Daylight crosses the
# chamber around a separate, unsupported octahedron.
func _casket() -> void:
    var cage := _turn(Vector3(_f(-0.118,0.139),_f(0.49,0.89),_f(-0.24,0.18)))
    var radius := _f(0.843,0.973)
    var origin := bed.ledge(0,0)+cage.y*(radius*0.963)
    var post := Vector3(_f(0.85,1.02),1.08,_f(0.81,1.04))*radius
    var corners: Array[Vector3] = []
    for axis: Vector3 in [Vector3.UP,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN]:
        corners.append(origin+cage*(axis*post))
    _add(origin+cage.y*0.093,_turn(_angle()),radius*_f(0.368,0.428),1.145,Vector3(1,1.15,1))
    for j in 6:
        var r := _f(0.135,0.214)*(1.11 if j==0 else 1.0)
        _add(corners[j],cage*Basis.from_euler(_angle()*0.36),r,_f(1.04,1.47))
    var frost := _f(0.83,1.19)
    for j in range(1,5):
        for k: int in [0,5,j%4+1]:
            var a := corners[j]
            var b := corners[k]
            var axis := (b-a).normalized()
            var n := axis.cross(a-origin).normalized()
            var turn := Basis(n,axis,n.cross(axis))*Basis(Vector3.UP,_f(-0.47,0.71))
            var width_v := _f(0.036,0.061)*frost
            var half := 0.53*a.distance_to(b)
            var beam := _add((a+b)*0.5,turn,half,_f(1.34,1.69))
            beam.extent = Vector3(width_v,half,width_v*_f(0.83,1.33))
            # Parallel growth at the corners, isolated tooth-like
            # overgrowths at the waist. Leave the space at the centre open.
            var branch := _f(0.73,1.06)*frost*(1.28 if k==5 else 1.0)
            var teeth := rng.randi_range(6,11)
            for i in teeth:
                var t := (i+_f(0.21,0.87))/teeth
                var span := _f(0.066,0.112)*branch*(0.65+1.23*absf(2.0*t-1.0))
                var p := a.lerp(b,t)+span*(n*_f(-0.34,0.39)+turn.z*_f(-0.15,0.35))
                var rot := (cage if rng.randf()<0.69 else turn)*Basis.from_euler(_angle()*0.219)
                _grain(p,span,rot)
                if rng.randf()<0.57: _grain(p+turn.x*span*0.51,span*0.63,rot)
    _root(0.36,0.02,0.327,0.37,_angle(),1.35)
    _root(-0.284,0.057,0.289,0.4,_angle(),1.087)

# Matching, parallel cleavage planes. Lift the cap along the normal and
# keep a few partially separated splinters in the gap.
func _cleft() -> void:
    var gem := gems[0]
    var upper := Crystal.new(gem.center,gem.axes,gem.radius,gem.intercept,gem.rough,gem.salt)
    upper.extent = gem.extent
    var dir := (frame*Vector3(hand*_f(-0.38,0.28),1,_f(-0.09,0.077))).normalized()
    # A steep terrace would hide the gap behind the raised part.
    var eye := (Vector3(0,1.42,7)-gem.center).normalized()
    dir = (dir-0.79*eye*dir.dot(eye)).normalized()
    var plane := gem.clip_axis(dir)
    var level := gem.shape.support(plane)*_f(0.086,0.248)
    gem.section(plane,level,0.59)
    upper.section(-plane,-level,0.59)
    var lift := 0.36*gem.radius
    upper.center += dir*lift
    split = gem.world(plane*level)+dir*lift*0.5
    gems.insert(0,upper)
    var u := dir.cross(Vector3.BACK).normalized()
    var v := u.cross(dir)
    # The first grains precede all growth on the stationary ledge.
    var crumbs := rng.randi_range(6,11)
    suspension = Vector4(dir.x*lift,dir.y*lift,dir.z*lift,crumbs)
    for k in crumbs:
        var at := split+u*_f(-0.54,0.56)*gem.radius+v*_f(-0.33,0.33)*gem.radius
        _grain(at+dir*_f(-0.048,0.056),_f(0.024,0.082)*gem.radius,_turn(_angle()))

func _grain(p: Vector3, r: float, basis: Basis) -> void:
    var s := Vector3(_f(0.72,1.18),_f(0.87,1.51),_f(0.81,1.14))*r
    Crystal.grain(grains,100+grains.positions.size()/24,p,basis,s,_f(0.34,0.98),rng.randf())

# Find the foot of the original growth, independent of later damage.
# This stays fixed when a player compares the same stone at different
# integrities. A plate can overhang the rock without touching it here.
func _clearance(p: Vector3) -> float:
    var closest := 1.0
    for gem in gems:
        var q := gem.local(p).abs()
        var cube := maxf(q.x,maxf(q.y,q.z))-1.0
        var oct := (q.x+q.y+q.z-gem.intercept)*0.57735
        var scale_v := minf(gem.extent.x,minf(gem.extent.y,gem.extent.z))
        closest = minf(closest,maxf(cube,oct)*scale_v)
    return closest

func _seam(side: float) -> void:
    var best := -INF
    var found := Vector3.ZERO
    var span := _f(0.101,0.178)
    for i in 28:
        var p := bed.ledge(side*bed.size.x*_f(0.04,0.79),bed.size.z*_f(0.16,0.76))
        var tip := p+frame.y*span
        var gap := _clearance(tip)
        var score := -3.2*absf(gap-0.09)+0.26*p.z+_f(0.,0.17)
        if gap<0.0: score+=gap*5.0
        if score>best:
            best = score
            found = frame.transposed()*p
    var angle := _f(-0.74,0.68)
    var drift := Vector2.from_angle(angle)
    var rot := _turn(_angle())
    var width_v := _f(1.05,1.98)
    bed.shade(frame*found,span*1.54)
    for i in rng.randi_range(16,32):
        var t := _f(-1.0,1.0)
        var v := _f(-0.8,0.86)
        var offset := (drift*t*width_v+drift.orthogonal()*v)*span
        var foot := bed.ledge(found.x+offset.x,found.z+offset.y)
        var r := span*(1.12-0.58*absf(t)-0.25*absf(v))*_f(0.28,1.18)
        var axis := rot*Basis.from_euler(_angle()*_f(0.17,0.91))
        _grain(foot+frame.y*r*_f(0.11,0.37),r,axis)

func _skirt(sd: int) -> void:
    rng.seed = sd ^ 0x37b528d
    var groups := rng.randi_range(2,6)
    for k in groups:
        var gem := gems[rng.randi_range(0,mini(4,gems.size()-1))]
        var home := frame.transposed()*gem.center
        if plan.habit in [Habit.CASKET,Habit.SCREW]: home = Vector3.ZERO
        var angle := _f(-PI,PI)
        var r := minf(0.58,gem.radius)*_f(0.45,0.95)
        var x := home.x+cos(angle)*r
        var z := home.z+sin(angle)*r
        var span := _f(0.066,0.163)
        var center := bed.ledge(x,z)
        var rot := _turn(_angle())
        bed.shade(center,span*1.29)
        for j in rng.randi_range(7,19):
            var a := _f(0,TAU)
            var t := pow(rng.randf(),0.74)
            var foot := bed.ledge(x+2*t*span*cos(a),z+t*span*sin(a))
            var radius := span*_f(0.31,1.05)*(1.0-0.62*t)
            _grain(foot+frame.y*radius*_f(0.04,0.44),radius,rot*Basis.from_euler(_angle()*0.63))
    var side := -1. if rng.randf()<0.5 else 1.
    if rng.randf()<0.87: _seam(side)
    if rng.randf()<0.52: _seam(-side)

func emit() -> Batch:
    var batch := Batch.new()
    for i in gems.size():
        gems[i].emit(batch,i)
    batch.positions.append_array(grains.positions)
    batch.normals.append_array(grains.normals)
    batch.tints.append_array(grains.tints)
    batch.coords.append_array(grains.coords)
    batch.optical.append_array(grains.optical)
    batch.rotations.append_array(grains.rotations)
    return batch
