## The large prisms establish a silhouette. Small ones colonise only one
## or two of the contacts, leaving a broad, off-centre window in the lead.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Prism := preload("res://scripts/astra/aquamarine_prism.gd")
const Bed := preload("res://scripts/astra/aquamarine_bed.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const MAX_GEMS := 16

var bed: Bed
var gems: Array[Prism] = []
var contacts := []
var recipe: Roll
var glass := Batch.new()
var _rng: RandomNumberGenerator
var _growth: RandomNumberGenerator
var _cuts: RandomNumberGenerator
var _side: float
var _grade: int
var _phase: float
var _free_tilt := Basis.IDENTITY
static var _cut_foot := true   # (tests: false - as before 25.12)

func _init(sd: int, lot: Roll, integ: int, external_sites := false) -> void:
    recipe=lot
    _rng=Roll.stream(sd,0x71412f4)
    _growth=Roll.stream(sd,0x3854245)
    _cuts=Roll.stream(sd,0x192dae6)
    _side=lot.hand
    _grade=0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    _phase=0.524+_side*_f(0.08,0.41)
    if external_sites: return
    if lot.form==Roll.Form.FREE:
        var brood:=0 if _rng.randf()<0.64 else _rng.randi_range(1,3)
        var tilt:=Roll.stream(sd,0x645b0e)
        var sign_v:=-1 if tilt.randf()<0.36 else 1
        _free_tilt=Basis(Vector3.RIGHT,sign_v*tilt.randf_range(0.23,0.59))
        if lot.deposit!=Roll.Inside.CLEAR: brood=mini(brood,1)
        Floater.grow(_rng,_free,_f(2.07,2.88),_f(0.38,0.59),brood)
    else:
        bed=Bed.new(sd,lot)
        match lot.form:
            Roll.Form.SOLITAIRE: _solitaire()
            Roll.Form.PAIR: _pair()
            Roll.Form.FAN: _fan()
            Roll.Form.BANK: _bank()
            Roll.Form.TRAVERSE: _traverse()
            Roll.Form.TABLE: _table()
            Roll.Form.WELL: _well()
        _offspring()
        bed.feldspar(lot,contacts)

func _f(a: float,b: float) -> float:
    return _rng.randf_range(a,b)

func _free(foot: Vector3, direction: Vector3, length: float, size: float, roll: float, free: bool) -> void:
    var p:=_free_tilt*foot
    var n:=_free_tilt*direction
    if not gems.is_empty():
        # A younger crystal shares part of the parent's growth direction.
        # A perpendicular stub across the middle obscures the long facets.
        var lead:=gems[0]
        var along:=lead.frame.y
        var sign_v:=1.0 if n.dot(along)>0.0 else -1.0
        var root_side:=1.0 if p.dot(along)>0.0 else -1.0
        p+=along*root_side*lead.radius*0.49
        n=(n+along*sign_v*(0.62+0.29*lead.tint.r)).normalized()
        length*=0.96+0.16*lead.tint.a
    if not gems.is_empty() and recipe.deposit!=Roll.Inside.CLEAR:
        # Turn a parasitic prism around the primary axis until it leaves
        # the viewing window. The root stays embedded in its parent.
        var axis:=gems[0].frame.y
        var best:=-INF
        var turn:=Basis.IDENTITY
        for i in 12:
            var rotation:=Basis(axis,i*TAU/12.0)
            var tip:=rotation*(p+n*length)
            var score:=absf(tip.dot(axis.cross(Prism.EYE)))-0.25*tip.z
            if score>best:
                turn=rotation
                best=score
        p=turn*p
        n=turn*n
    _grow(p,n,length,size,roll,free)

func _grow(foot: Vector3, direction: Vector3, length: float, size: float, roll: float, free: bool, ground := Plane()) -> void:
    var i:=gems.size()
    if i>=MAX_GEMS: return
    var g:=Prism.new(_growth,recipe,foot,direction,length,size,roll,i,free)
    var grade:=_grade if i==0 else maxi(0,_grade-i)
    g.chip(_cuts,grade,_side if i%2==0 else -_side)
    if ground.normal!=Vector3.ZERO: g.bury(ground)
    gems.append(g)
    g.emit(glass,i)

func _plant(q: Vector2, axis: Vector3, reach: float, r: float, roll: float) -> void:
    if gems.size()>=MAX_GEMS: return
    if r>0.17 and _cut_foot: q=_inland(q,axis.normalized(),r)
    var p:=bed.point(q)
    if p==Vector3.INF:
        p=bed.point(q*0.74)
        if p==Vector3.INF: p=bed.point(q*0.37)
    var n:=axis.normalized()
    var buried:=minf(r*0.69,0.293)
    var foot:=p-n*buried
    # (25.12, the user: the foot vanished at some turns) A thick, leaning prism went right through the rock: its square end stood
    # out under and behind it in scraps. Cut its foot level with the ground, a little under it, and let the rock close below.
    var ground:=Plane()
    if r>0.17 and _cut_foot:
        ground=bed.footing(foot,r)
        bed.close_under(foot,r,ground)
    _grow(foot,n,reach+buried,r,roll,false,ground)
    contacts.append([p,r])
    bed.shade(p,r*1.52,0.89)
    bed.shade(p+Vector3(r*0.43,0,-r*0.34),r*1.97,0.44)

# A thick one planted on the brink hung over it: drawn in towards the middle while its foot reaches past the rim.
func _inland(q: Vector2, n: Vector3, r: float) -> Vector2:
    var back:=Vector2(n.x,n.z)*minf(r*0.69,0.293)
    for step in 7:
        var out:=Vector2.ZERO
        for k in 12:
            var u:=Vector2.from_angle(k*TAU/12.0)
            if not Geometry2D.is_point_in_polygon(q-back+u*r*0.92,bed.outline): out+=u
        if out.length()<0.3: break
        q-=out.normalized()*0.055
    return q

func _solitaire() -> void:
    var r:=_f(0.36,0.554)
    var height:=_f(1.71,2.54)
    var tilt:=_f(0.018,0.38)
    var q:=Vector2(-_side*tilt*0.66,_f(-0.15,0.035))
    var axis:=Vector3(_side*tilt,1,_f(0.116,0.43))
    _plant(q,axis,height,r,_phase)
    if _rng.randf()<0.38:
        var n:=axis+Vector3(-_side*_f(0.07,0.25),0,-0.05)
        _plant(q+Vector2(-_side*r*0.71,0.08),n,height*_f(0.25,0.51),r*_f(0.29,0.62),_phase+0.12)

func _pair() -> void:
    var r:=_f(0.342,0.478)
    var h:=_f(1.72,2.39)
    var gap:=_f(0.107,0.329)
    var slope:=_f(-0.027,0.294)
    _plant(Vector2(_side*gap,-0.146),Vector3(_side*slope,1,_f(0.101,0.421)),h,r,_phase)
    _plant(Vector2(-_side*gap,0.096),Vector3(-_side*_f(0.24,0.71),1,_f(0.035,0.31)),
            h*_f(0.49,0.88),r*_f(0.51,0.91),_phase+_f(0.22,0.64))
    if _rng.randf()<0.67:
        _plant(Vector2(_side*r,_f(0.12,0.29)),Vector3(_side*_f(0.41,1.04),1,0.25),
                h*_f(0.24,0.53),r*_f(0.34,0.56),_f(-1,1))

func _fan() -> void:
    var r:=_f(0.315,0.427)
    var h:=_f(1.76,2.42)
    var start:=Vector2(-_side*_f(0.026,0.18),_f(-0.203,-0.056))
    _plant(start,Vector3(_side*_f(0.02,0.25),1,_f(0.093,0.38)),h,r,_phase)
    var count:=_rng.randi_range(3,5)
    for i in count:
        var side:=_side*(1.0 if i%2==0 else -1.0)
        var angle:=side*(_f(0.35,0.59)+floorf(i*0.5)*_f(0.35,0.48))
        var n:=Vector3(sin(angle),cos(angle),_f(-0.16,0.33))
        var q:=start+Vector2(side*_f(0.13,0.38),_f(-0.06,0.31))
        var reach:=h*_f(0.65,0.92)*(1.0-0.108*i)
        _plant(q,n,reach,r*_f(0.45,0.77)*(1.0-0.057*i),_f(-1.0,1.0))

func _bank() -> void:
    var r:=_f(0.29,0.412)
    var h:=_f(1.65,2.34)
    var axis:=Vector3(-_side*_f(-0.14,0.37),1.0,_f(0.126,0.39))
    var east:=bed.extent.x*_f(0.16,0.39)
    _plant(Vector2(_side*east,-0.109),axis,h,r,_phase)
    var count:=_rng.randi_range(3,6)
    for i in count:
        var t:=(i+1.0)/count
        var q:=Vector2(_side*(east-bed.extent.x*t*0.92),_f(-0.26,0.22))
        var n:=axis+Vector3(-_side*t*_f(-0.07,0.28),0,_f(-0.16,0.29))
        var l:=h*(1.0-0.66*t)*_f(0.81,1.06)
        _plant(q,n,l,r*_f(0.47,0.84),_phase+_f(-0.43,0.43))

func _traverse() -> void:
    var r:=_f(0.33,0.454)
    var h:=_f(1.9,2.54)
    var q:=Vector2(-_side*bed.extent.x*_f(0.34,0.59),_f(-0.16,0.0))
    var n:=Vector3(_side,_f(0.36,0.77),_f(0.081,0.35))
    _plant(q,n,h,r,_phase)
    _plant(q+Vector2(-_side*0.137,-0.053),Vector3(-_side*_f(0.02,0.47),1,0.04),
        h*_f(0.42,0.76),r*_f(0.46,0.77),_phase+0.35)
    if _rng.randf()<0.61:
        _plant(q+Vector2(_side*0.32,0.18),n+Vector3(0,-0.21,0.16),h*0.47,r*0.49,_phase+0.71)

func _table() -> void:
    var n:=Vector3(_side*_f(0.15,0.52),_f(0.62,1.15),1.0)
    var r:=_f(0.684,0.854)
    var q:=Vector2(-_side*0.062,-bed.extent.y*0.28)
    _plant(q,n,_f(0.86,1.14),r,_phase)
    var n2:=Vector3(-_side*_f(0.09,0.34),1,0.47)
    _plant(q+Vector2(-_side*0.34,-0.047),n2,_f(0.70,1.15),r*_f(0.39,0.58),_phase+0.27)

func _well() -> void:
    var r:=_f(0.53,0.705)
    var axis:=Vector3(_side*_f(0.05,0.32),1,_f(0.59,0.99))
    var q:=Vector2(-_side*0.123,-0.24*bed.extent.y)
    _plant(q,axis,_f(1.21,1.71),r,_phase)
    for i in _rng.randi_range(1,3):
        var side:=_side*(1 if i%2==0 else -1)
        _plant(q+Vector2(side*r*_f(0.66,1.02),_f(-0.15,0.28)),
                Vector3(side*_f(0.12,0.73),1,_f(-0.17,0.31)),_f(0.46,1.26),r*_f(0.19,0.41),_f(0,2))

func _offspring() -> void:
    var roll:=_rng.randf()
    if roll<0.24: return
    var count:=_rng.randi_range(2,5) if roll<0.79 else _rng.randi_range(6,10)
    var base: Array=contacts[_rng.randi_range(0,contacts.size()-1)]
    var theta:=_f(-0.48,3.54)
    var p:=Vector2(base[0].x,base[0].z)
    var lean:=_f(0.23,1.11)
    for i in count:
        var a:=theta+_f(-0.91,0.91)
        var u:=Vector2.from_angle(a)
        var q:=p+u*float(base[1])*_f(0.84,1.48)
        if not Geometry2D.is_point_in_polygon(q,bed.outline): continue
        var n:=Vector3(u.x*lean+_f(-0.34,0.34),1,u.y*lean+_f(-0.27,0.32))
        var r:=_f(0.048,0.144)
        _plant(q,n,r*_f(1.91,4.27),r,_f(0,TAU))
