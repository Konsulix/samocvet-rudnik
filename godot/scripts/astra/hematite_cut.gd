## Crystal coordinates: XY in the basal plane, Z along the short c axis.
## A plate has two independent rims, terminal rhombohedra and an iron girdle.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

enum Face { TABLE, BEVEL, EDGE, BREAK, DOME, SECTION, DUST, SPAR }
enum Shape { TABULAR, PETAL, LANCE, SCALE }

var roll: Roll
var rng := RandomNumberGenerator.new()
var body := Batch.new()
var span := Vector2.ONE
var gauge := 0.1
var frame := Basis.IDENTITY
var centre := Vector3.ZERO
var finish := Color.WHITE
var bend := Vector3.ZERO
var mica := 0.0
var oxide := 0.0
var iris := 0.0
var anchor := Vector3.ZERO
var anchors := {}
var sites: Array = []

func _init(sd: int, plan: Roll) -> void:
    roll = plan
    rng.seed = sd ^ 0x5ca4b204

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo, hi)

static func facing(normal: Vector3, vertical := Vector3.UP) -> Basis:
    var n := normal.normalized()
    var x := vertical.cross(n).normalized()
    if x.length_squared() < 0.99:
        x = Vector3.RIGHT
    return Basis(x, n.cross(x), n)

func _outline(shape: Shape, detail: int) -> PackedVector2Array:
    var flat := f(0.31, 0.63)
    var tilt := f(-0.15, 0.15)
    var points := PackedVector2Array()
    match shape:
        Shape.PETAL:
            points = PackedVector2Array([
                Vector2(-f(0.29,0.65),-1.0), Vector2(f(0.3,0.58),-0.91),
                Vector2(1.0,f(0.01,0.4)), Vector2(f(0.33,0.74),1.0+tilt),
                Vector2(-f(0.28,0.74),1.0-tilt), Vector2(-1.0,f(-0.11,0.32))])
        Shape.LANCE:
            var tip := f(0.05,0.41)
            points = PackedVector2Array([
                Vector2(-0.86,-1), Vector2(0.47,-0.97), Vector2(1.0,f(-0.43,0.11)),
                Vector2(f(0.5,0.89),f(0.52,0.86)), Vector2(tip+tilt*1.6,1.0),
                Vector2(-f(0.61,1.0),f(0.48,0.93)), Vector2(-1.0,-0.28)])
        Shape.SCALE:
            points = PackedVector2Array([Vector2(-0.77,-1), Vector2(0.76,-0.88),
                    Vector2(1.0,f(0.19,0.73)), Vector2(tilt*2,1.03), Vector2(-1,f(0.3,0.9))])
        _:
            var trig := f(-0.18,0.18)
            points = PackedVector2Array([
                Vector2(-flat+trig,-1.0), Vector2(flat+trig,-1.0),
                Vector2(1.0+trig,tilt), Vector2(flat-trig,1.0),
                Vector2(-flat-trig,1.0), Vector2(-1.0+trig,-tilt)])
    var poly := PackedVector2Array()
    var count := points.size()
    for i in count:
        var a := points[i]
        var b := points[(i+1)%count]
        if detail > 0 and rng.randf() < 0.44:
            var reach := f(0.036,0.155)
            poly.append(a.lerp(points[(i+count-1)%count],reach*f(0.55,1.4)))
            poly.append(a.lerp(b,reach))
        else:
            poly.append(a)
        if detail >= 2 and rng.randf() < 0.17+0.38*roll.surface:
            # One locally broken and re-entrant edge.
            var mid := f(0.29,0.68)
            var lo := f(0.03,0.12)
            var bite := f(0.024,0.114)*roll.surface
            poly.append(a.lerp(b,mid-lo))
            poly.append(a.lerp(b,mid-0.26*lo)*(1.0-bite))
            poly.append(a.lerp(b,mid+0.67*lo)*(1.0-bite*0.77))
            poly.append(a.lerp(b,mid+lo))
    return poly

# Encode surface class separately from pigment. One draw call also covers
# the broken edges, the red lamellae and the optically dull powder between.
func put(p: Vector3, n: Vector3, t: Vector3, role: int, uv: Vector2, frac: float, ao: float) -> void:
    body.vertex(p, n, Color(finish.r, finish.g, finish.b, ao), uv)
    body.optical.append(t.x)
    body.optical.append(t.y)
    body.optical.append(t.z)
    body.optical.append(float(role))
    body.rotations.append(frac)
    body.rotations.append(mica)
    body.rotations.append(oxide)
    body.rotations.append(iris)

func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, role: int,
        ra: float, rb: float, rc: float) -> void:
    var n := (b-a).cross(c-a)
    if n.length_squared() < 1e-18:
        return
    var flip := n.dot(out) < 0.0
    n = (-n if flip else n).normalized()
    var t := frame.x
    if role == Face.EDGE or role == Face.BREAK:
        t = frame.z.cross(n).normalized()
    var u := Vector2((a-centre).dot(t),(a-centre).dot(frame.y))
    var v := Vector2((b-centre).dot(t),(b-centre).dot(frame.y))
    var w := Vector2((c-centre).dot(t),(c-centre).dot(frame.y))
    if role == Face.EDGE or role == Face.BREAK:
        u.y = (a-centre).dot(frame.z)
        v.y = (b-centre).dot(frame.z)
        w.y = (c-centre).dot(frame.z)
    var ao := finish.a
    put(a, n, t, role, u, ra, ao)
    if flip:
        put(b, n, t, role, v, rb, ao)
        put(c, n, t, role, w, rc, ao)
    else:
        put(c, n, t, role, w, rc, ao)
        put(b, n, t, role, v, rb, ao)

func _point(q: Vector2, h: float) -> Vector3:
    var z := bend.x*q.x*q.x + bend.y*q.y*q.y + bend.z*q.x*q.y
    return centre + frame*Vector3(q.x*span.x,q.y*span.y,z+gauge*h)

func _join(a: PackedVector3Array, b: PackedVector3Array, na: Vector3, role: int,
        ra: float, rb: float) -> void:
    for i in a.size():
        var j := (i+1)%a.size()
        var out := na
        if na == Vector3.ZERO:
            out = (a[j]-a[i]).cross(frame.z)
        tri(a[i],a[j],b[i],out,role,ra,ra,rb)
        tri(b[i],a[j],b[j],out,role,rb,ra,rb)

## width, length and depth are half-dimensions.
func plate(p: Vector3, axes: Basis, width: float, length: float, depth: float,
        kind: Shape, detail: int, red := 0.0, tarnish := 0.0, ao := 1.0) -> void:
    centre = p
    frame = axes
    span = Vector2(width,length)
    gauge = depth
    mica = red
    iris = tarnish
    oxide = 0.0
    finish = Color(rng.randf(),clampf(roll.surface*f(0.45,1.17),0.02,1.0),rng.randf(),ao)
    bend = Vector3(f(-0.05,0.05)*width, f(-0.028,0.028)*length,
            f(-0.053,0.053)*width)*(0.29+0.71*roll.surface)
    if kind == Shape.PETAL:
        bend += Vector3(f(0.08,0.18)*width,f(-0.093,0.047)*length,f(-0.12,0.12)*width)
    var poly := _outline(kind,detail)
    var waist1 := PackedVector3Array()
    var waist2 := PackedVector3Array()
    var front := PackedVector3Array()
    var back := PackedVector3Array()
    var inset := clampf(depth/width*f(0.29,0.77),0.027,0.245)
    var lower := f(0.83,1.25)
    var high := f(0.16,0.73)
    var low := f(0.21,0.82)
    for q in poly:
        var border := inset*f(0.61,1.34)
        var v := Vector2(1.0, maxf(0.32,width/length))*border
        var a := q*(Vector2.ONE-v)
        var b := q*(Vector2.ONE-lower*v)
        front.append(_point(a,1.0))
        back.append(_point(b,-1.0))
        waist1.append(_point(q,high*f(0.75,1.14)))
        waist2.append(_point(q*f(0.975,1.013),-low*f(0.73,1.1)))
    var tip := _point(Vector2.ZERO,1.0)
    var heel := _point(Vector2.ZERO,-1.0)
    var rim := 1.0-inset
    for i in poly.size():
        var j := (i+1)%poly.size()
        tri(tip,front[i],front[j],frame.z,Face.TABLE,0.0,rim,rim)
        tri(heel,back[j],back[i],-frame.z,Face.TABLE,0.0,rim,rim)
    _join(front,waist1,frame.z,Face.BEVEL,rim,1.0)
    _join(waist1,waist2,Vector3.ZERO,Face.EDGE,1.0,1.0)
    _join(waist2,back,-frame.z,Face.BEVEL,1.0,rim)
    anchor = tip.lerp(_point(Vector2(0,0.73),1.0),0.78)
    sites.append([anchor, frame.z, red, tarnish, width*length])
