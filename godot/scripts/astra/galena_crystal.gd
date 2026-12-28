## Local coordinates are fractions of the half edge. Growth from a
## solution rounds corners on {111}. On a fresh break it is the three
## rectilinear families of {100} that remove pieces of the crystal.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Section := preload("res://scripts/astra/galena_section.gd")
const AXIS := Section.AXIS

enum Habit { BLOCK, OCTA, WELL, TABLE }
var origin: Vector3
var axes: Basis
var extent: Vector3
var habit: Habit
var wear: float
var cut: float
var thickness := .0
var phase: float
var rng := RandomNumberGenerator.new()
var body := -1
var split := false
var damage := 0
var clefts := PackedVector4Array()

func _init(at: Vector3, basis: Basis, size: Vector3, growth: Habit, weather: float, key: int) -> void:
    origin = at
    axes = basis
    extent = size
    habit = growth
    wear = clampf(weather,0.015,0.96)
    rng.seed = key
    phase = rng.randf()
    match habit:
        Habit.BLOCK: cut = rng.randf_range(2.55,2.966)
        Habit.OCTA: cut = rng.randf_range(1.21,1.66)
        Habit.WELL: cut = rng.randf_range(2.72,2.93)
        Habit.TABLE:
            cut = rng.randf_range(2.26,2.66)
            thickness = rng.randf_range(.211,.388)

func world(p: Vector3) -> Vector3:
    return origin + axes * (p * extent)

func _trim(stock: Section, large: bool) -> void:
    # Thin, uneven {110} facets. The eight dominant {111} faces take
    # their place on octahedra.
    if habit != Habit.OCTA:
        var bevel := rng.randf_range(0.017,0.038) * (1.0 if large else 1.83)
        for k in 3:
            for i in 4:
                var n: Vector3 = AXIS[k] * (1 if i&1 else -1)
                n += AXIS[(k+1)%3] * (1 if i&2 else -1)
                stock.cut(n,2.0 - bevel*rng.randf_range(0.77,1.28),0.94)
    var scatter := 0.057 if habit == Habit.OCTA else 0.39*(3.0-cut)
    for i in 8:
        var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        stock.cut(n,cut + rng.randf_range(-scatter,scatter),0.104)
    if habit==Habit.TABLE:
        stock.cut(Vector3.ONE,thickness,.104)
        stock.cut(-Vector3.ONE,thickness,.104)
    if not large: return
    for i in roundi(rng.randf_range(1.8,6.8)*wear):
        var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
        var depth := rng.randf_range(0.015,0.115) * (0.36 + wear)
        stock.cut(n,stock.support(n)-depth,0.46)
        if depth > 0.04:
            var adjacent: Vector3 = (n + AXIS[i%3]*0.55).normalized()
            stock.cut(adjacent,stock.support(adjacent)-depth*0.52,0.46)

# Clip the convex stock first. No additional draws from the growth
# stream, so the surrounding matrix and the older terraces stay put.
func _impact(stock: Section) -> void:
    var sign_x := 1. if axes.x.dot(Vector3(.0,.25,1.))>=.0 else -1.
    var side := Vector3.RIGHT*sign_x
    var u := .148+.096*phase
    var front := Vector3.BACK
    var up := Vector3.UP
    var n := (up+front*(.84+.312*phase)+side*(u+.48)).normalized()
    var amount := .074+.056*phase
    if damage>=2: amount += .351
    if damage>=3: amount += .174
    stock.cut(n,stock.support(n)-amount,.286)
    n = (side+up*(.54+.53*phase)-front*.23).normalized()
    stock.cut(n,stock.support(n)-amount*.72,.286)
    if damage>=2:
        n = (up*.69+front-side*(.43+.317*phase)).normalized()
        stock.cut(n,stock.support(n)-amount*.73,.286)
    if damage==3:
        # A near-{100} break takes the crown, including its old bevels.
        # Keep the centre of each remaining hopper inside its cut plane.
        var slope := Vector3(.093*sign_x,1.,.139+.086*phase)
        stock.cut(slope,.238+.148*phase,.286)
        stock.cut(Vector3(.41*sign_x,.35,1.),1.082+.077*phase if habit==Habit.WELL else .738+.114*phase,.286)

func _mirror_fault(stock: Section) -> void:
    # A fracture chases a stack of parallel {100} planes in from an
    # exposed upper edge. Each plate ends independently at the lip.
    var side := signf(axes.x.dot(Vector3(.0,.22,.98)))
    var outer := Vector3(side*1.05,1.05,1.05)
    var count := rng.randi_range(5,9)
    var x := rng.randf_range(1.236,1.77)
    var y := rng.randf_range(.874,1.521)
    var depth := rng.randf_range(.513,.787)
    var run := rng.randf_range(.33,.86)
    clefts.resize(9)
    for i in count:
        var t := (i+rng.randf_range(.21,.88))/count
        var u := x*(1.-run*t) + rng.randf_range(-.117,.041)
        var v := y*(1.-(.99-run*.43)*t) + rng.randf_range(-.086,.096)
        var corner := Vector3(side*(1.-u),1.-v,1.-t*depth)
        clefts[i] = Vector4(1.-u,1.-v,corner.z,side)
        stock.notch(AABB(outer,corner-outer).abs())
    for face in stock.faces:
        if face.kind==.34: face.kind = .218

func _cleavage(stock: Section) -> void:
    # A missing corner is seldom a single cube. The crack propagates
    # sideways below the surface and steps out at a neighbouring terrace.
    var fractures := 1 + roundi(rng.randf_range(0,2.6)*wear)
    var corners := rng.randi_range(0,7)
    for i in fractures:
        var k := (corners + 3*i)%8
        var s := Vector3(1 if k&1 else -1,1 if k&2 else -1,1 if k&4 else -1)
        var corner := s * 1.06
        var width := rng.randf_range(0.105,0.43)*(wear+0.58)
        var gap := Vector3(rng.randf_range(0.64,1.28),rng.randf_range(0.71,1.53),rng.randf_range(0.68,1.58))*width
        var along := rng.randi_range(0,2)
        for j in rng.randi_range(2,4):
            var inner := s*(Vector3.ONE-gap)
            stock.notch(AABB(corner,inner-corner).abs())
            gap[along] += rng.randf_range(0.035,0.72)*width
            gap[(along+1)%3] *= rng.randf_range(0.36,0.94)
            gap[(along+2)%3] *= rng.randf_range(0.5,0.95)

func _bridge(mesh: Surface, outer: PackedVector3Array, inner: PackedVector3Array, shade: Color) -> void:
    for i in inner.size():
        var a := outer[i-1]
        var b := outer[i]
        var c := inner[i]
        var d := inner[i-1]
        mesh.facet(a,b,c,d,(b-a).cross(c-a),shade)

## Recede faster on some edges than on their opposites. The lateral
## travel is bounded by 0.22 of the contraction of the mouth. Keeping
## the drop below 0.78 leaves a web between all six excavations.
func _well(mesh: Surface, poly: PackedVector3Array, n: Vector3, shade: Color) -> void:
    var count := rng.randi_range(4,8)
    var floor_r := rng.randf_range(.067,.321)
    var direction := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).slide(n).normalized()
    var weights := PackedFloat32Array()
    var total := .0
    for step in count:
        weights.append(pow(rng.randf_range(.35,1.22),1.8))
        total += weights[step]
    var shrink := .0
    var drift := Vector3.ZERO
    var depth := 0.0
    var outer := poly
    for step in count:
        var lost := .045 + (1.-floor_r-count*.045)*weights[step]/total
        var focus := direction.rotated(n,rng.randfn(0,.82))*rng.randf_range(.067,.219)
        shrink += lost
        drift += focus*lost
        var drop := lost*rng.randf_range(.421,.771)
        var bevel := minf(drop*.396,rng.randf_range(.005,.021))
        for lip in 3:
            var height := depth if lip==0 else depth+(bevel if lip==1 else drop)
            var inset := shrink + (0.0 if lip==0 else bevel+(.003 if lip==2 else .0))
            var inner := PackedVector3Array()
            for p in poly: inner.append(p*(1.-inset)+n*(inset-height)+drift)
            var c := shade
            c.b = [0.61,0.94,0.74][lip]
            c.r = fposmod(c.r + 0.064*step + (0.067 if lip == 2 else 0.0),1.0)
            c.a = (1.0 - height*0.995)*(0.65 if lip == 2 else 0.98)
            _bridge(mesh,outer,inner,c)
            outer = inner
        depth += drop
    shade.a = 0.26
    mesh.patch(outer,n,shade)

## A late growth front swept only part of the old face. Split the face
## under it so there are no duplicate polygons or decals at the rim.
func _ledge(mesh: Surface, poly: PackedVector3Array, n: Vector3, shade: Color) -> void:
    var k := n.abs().max_axis_index()
    var u: Vector3 = AXIS[(k+rng.randi_range(1,2))%3]*(-1 if rng.randi()&1 else 1)
    var v := n.cross(u)*(-1 if rng.randi()&1 else 1)
    var edge := poly
    for axis: Vector3 in [u,v]:
        var lo := INF
        var hi := -INF
        for p in edge:
            lo = minf(lo,p.dot(axis))
            hi = maxf(hi,p.dot(axis))
        var stop := lerpf(lo,hi,rng.randf_range(.25,.87) if axis==u else rng.randf_range(.49,.96))
        var cap := Section.clip(edge,axis,stop)
        if cap.size() < 3: break
        mesh.patch(Section.clip(edge,-axis,-stop),n,shade)
        edge = cap
    var focus := Section.centre(edge)
    var levels := rng.randi_range(1,4)
    for level in levels:
        if level:
            var axis := u if rng.randf()<.64 else v
            var stop := -INF
            for p in edge: stop = maxf(stop,p.dot(axis))
            stop -= rng.randf_range(.037,.158)
            if stop<focus.dot(axis)+.024: break
            mesh.patch(Section.clip(edge,-axis,-stop),n,shade)
            edge = Section.clip(edge,axis,stop)
            if edge.size()<3: return
        var height := rng.randf_range(.008,.031)
        var top := PackedVector3Array()
        var rise := n*height
        for p in edge: top.append(p.lerp(focus,.009)+rise)
        _bridge(mesh,edge,top,Color(shade.r,shade.g,.942,.89))
        shade.g *= rng.randf_range(.75,.959)
        shade.r = fposmod(shade.r+rng.randf_range(.005,.041),1.)
        edge = top
        focus += rise
    mesh.patch(edge,n,shade)

# Broad fracture across the crown. Each surviving strip ends at an
# unequal, straight cleavage step, with a bright vertical return.
func _scar(mesh: Surface, poly: PackedVector3Array, n: Vector3, shade: Color) -> void:
    var direction := Vector3.RIGHT.slide(n).normalized()*(-1. if phase<.5 else 1.)
    var rest := poly
    var steps := rng.randi_range(4,7)
    var center := Section.centre(poly)
    var origin_x := direction.dot(center)
    for i in steps:
        var d := origin_x+lerpf(-.83,.87,(i+rng.randf_range(.24,.76))/steps)
        var low := Section.clip(rest,direction,d)
        var high := Section.clip(rest,-direction,-d)
        if low.size()<3 or high.size()<3: continue
        mesh.patch(low,n,shade)
        var lift := n*rng.randf_range(.026,.127)
        var cap := PackedVector3Array()
        var middle := Section.centre(high)
        for p in high: cap.append(p.lerp(middle,.007)+lift)
        _bridge(mesh,high,cap,Color(shade.r,.05,.34,.71))
        shade.r = fposmod(shade.r+.19,1.)
        rest = cap
    mesh.patch(rest,n,shade)

func _wide(poly: PackedVector3Array) -> bool:
    var area := Vector3.ZERO
    for i in poly.size(): area += poly[i-1].cross(poly[i])
    return area.length_squared()>4.

func _layers(mesh: Surface, poly: PackedVector3Array, n: Vector3, shade: Color) -> void:
    var focus := Section.centre(poly).lerp(poly[rng.randi_range(0,poly.size()-1)],rng.randf_range(.12,.59))
    var previous := poly
    var size := 1.0
    var h := .0
    for step in rng.randi_range(1,4):
        size -= rng.randf_range(.046,.179)
        var inner := PackedVector3Array()
        var rim := PackedVector3Array()
        var lift := rng.randf_range(.006,.026)
        for p in poly:
            rim.append(focus+(p-focus)*size+n*h)
            inner.append(focus+(p-focus)*(size-.009)+n*(h+lift))
        _bridge(mesh,previous,rim,shade)
        _bridge(mesh,rim,inner,Color(shade.r,shade.g,.946,1.))
        previous = inner
        h += lift
    mesh.patch(previous,n,shade)

func grow(mesh: Surface, detail_radius := 0.27) -> void:
    mesh.place(origin,axes,extent,body)
    var main := extent.length() > detail_radius
    var stock := Section.new()
    _trim(stock,main)
    if damage: _impact(stock)
    if split: _mirror_fault(stock)
    if main and habit == Habit.BLOCK and wear > 0.18: _cleavage(stock)
    if main and habit == Habit.OCTA:
        for k in 3:
            for i in 4:
                var plane: Vector3 = AXIS[k]*(1 if i&1 else -1)
                plane += AXIS[(k+1)%3]*(1 if i&2 else -1)
                stock.cut(plane,cut-rng.randf_range(.023,.055),.946)
    # A missing face must not consume the next face's draws. In
    # particular the steps on the other five wells survive a broken lip.
    var key := rng.seed
    for f in stock.faces:
        rng.seed = key ^ hash(f.n) ^ hash(f.kind)
        var face_seed := fposmod(phase+f.n.dot(Vector3(0.173,0.426,0.30)),1.0)
        var c := Color(face_seed,wear,f.kind,1.0)
        if f.kind==.218:
            c.r = fposmod(face_seed+9.319*f.p[0].dot(f.n),1.0)
            c.g = rng.randf_range(.076,.263)
        if f.kind==.286:
            c.g = .048
            c.r = fposmod(face_seed*1.41,.99)
            if damage==3 and f.n.y>.90:
                _scar(mesh,f.p,f.n,c)
            elif damage>=2 and _wide(f.p):
                _ledge(mesh,f.p,f.n,c)
            else:
                mesh.patch(f.p,f.n,c)
        elif habit == Habit.WELL and f.kind == 0.0:
            _well(mesh,f.p,f.n,c)
        elif main and habit==Habit.BLOCK and not split and f.kind==0.0 and _wide(f.p) and rng.randf()<.62:
            _ledge(mesh,f.p,f.n,c)
        elif main and f.kind==.104 and (habit==Habit.TABLE or (habit==Habit.OCTA and rng.randf()<.677)):
            _layers(mesh,f.p,f.n,c)
        else:
            mesh.patch(f.p,f.n,c)
