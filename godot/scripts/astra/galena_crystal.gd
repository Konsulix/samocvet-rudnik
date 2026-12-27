## Local coordinates are fractions of the half edge. Growth from a
## solution rounds corners on {111}. On a fresh break it is the three
## rectilinear families of {100} that remove pieces of the crystal.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Section := preload("res://scripts/astra/galena_section.gd")
const AXIS := Section.AXIS

enum Habit { BLOCK, OCTA, WELL }
var origin: Vector3
var axes: Basis
var extent: Vector3
var habit: Habit
var wear: float
var cut: float
var phase: float
var rng := RandomNumberGenerator.new()
var body := -1
var split := false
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

func world(p: Vector3) -> Vector3:
    return origin + axes * (p * extent)

func _trim(stock: Section, large: bool) -> void:
    # Thin, uneven {110} facets. The eight dominant {111} faces take
    # their place on octahedra.
    if habit != Habit.OCTA:
        var bevel := rng.randf_range(0.007,0.031) * (1.0 if large else 2.45)
        for k in 3:
            for i in 4:
                var n: Vector3 = AXIS[k] * (1 if i&1 else -1)
                n += AXIS[(k+1)%3] * (1 if i&2 else -1)
                stock.cut(n,2.0 - bevel*rng.randf_range(0.47,1.43),0.94)
    var scatter := 0.057 if habit == Habit.OCTA else 0.39*(3.0-cut)
    for i in 8:
        var n := Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
        stock.cut(n,cut + rng.randf_range(-scatter,scatter),0.104)
    if not large: return
    for i in roundi(rng.randf_range(1.8,6.8)*wear):
        var n := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
        var depth := rng.randf_range(0.015,0.115) * (0.36 + wear)
        stock.cut(n,stock.support(n)-depth,0.46)
        if depth > 0.04:
            var adjacent: Vector3 = (n + AXIS[i%3]*0.55).normalized()
            stock.cut(adjacent,stock.support(adjacent)-depth*0.52,0.46)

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

## The tops of successive shelves are not equally spaced. Every wall
## belongs to the actual mesh, so an oblique view conceals the floor.
func _well(mesh: Surface, poly: PackedVector3Array, n: Vector3, shade: Color) -> void:
    var count := rng.randi_range(5,9)
    var drift := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).slide(n)*0.064
    var sink := rng.randf_range(0.58,0.82)
    var floor_r := rng.randf_range(0.09,0.26)
    var span := 1.0
    var depth := 0.0
    var outer := poly
    var tip := n + drift
    for step in count:
        var target := (1.0 - floor_r - (1.0-span)) / (count-step)
        span -= target * (rng.randf_range(0.48,1.4) if step < count-1 else 1.0)
        var next_depth := sink*(1.0-span)*rng.randf_range(0.943,1.043)
        next_depth = clampf(next_depth,depth+0.015,1.0-span-0.012)
        for lip in 3:
            var height := depth if lip == 0 else (depth+0.013 if lip == 1 else next_depth)
            var run := span - (0.0 if lip == 0 else (0.013 if lip == 1 else 0.018))
            var inner := PackedVector3Array()
            for p in poly: inner.append(tip+(p-tip)*run-n*height)
            var c := shade
            c.b = [0.61,0.94,0.74][lip]
            c.r = fposmod(c.r + 0.064*step + (0.067 if lip == 2 else 0.0),1.0)
            c.a = (1.0 - height*0.995)*(0.65 if lip == 2 else 0.98)
            _bridge(mesh,outer,inner,c)
            outer = inner
        depth = next_depth
    shade.a = 0.26
    mesh.patch(outer,n,shade)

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

func grow(mesh: Surface) -> void:
    mesh.place(origin,axes,extent,body)
    var main := extent.length() > 0.27
    var stock := Section.new()
    _trim(stock,main)
    if split: _mirror_fault(stock)
    if main and habit == Habit.BLOCK and wear > 0.18: _cleavage(stock)
    if main and habit == Habit.OCTA:
        for k in 3:
            for i in 4:
                var plane: Vector3 = AXIS[k]*(1 if i&1 else -1)
                plane += AXIS[(k+1)%3]*(1 if i&2 else -1)
                stock.cut(plane,cut-rng.randf_range(.023,.055),.946)
    for f in stock.faces:
        var face_seed := fposmod(phase+f.n.dot(Vector3(0.173,0.426,0.30)),1.0)
        var c := Color(face_seed,wear,f.kind,1.0)
        if f.kind==.218:
            c.r = fposmod(face_seed+9.319*f.p[0].dot(f.n),1.0)
            c.g = rng.randf_range(.076,.263)
        if habit == Habit.WELL and f.kind == 0.0:
            _well(mesh,f.p,f.n,c)
        elif main and habit==Habit.OCTA and f.kind==.104 and rng.randf()<.677:
            _layers(mesh,f.p,f.n,c)
        else:
            mesh.patch(f.p,f.n,c)
