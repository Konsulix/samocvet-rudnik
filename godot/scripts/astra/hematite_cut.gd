## Crystal coordinates: XY in the basal plane, Z along the short c axis.
## A plate has two independent rims, terminal rhombohedra and an iron girdle.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

enum Face { TABLE, BEVEL, EDGE, BREAK, DOME, SECTION, SPAR = 7, MIRROR = -1 }
enum Shape { TABULAR, PETAL, LANCE, SCALE }

var roll: Roll
var rng := RandomNumberGenerator.new()
var etch := RandomNumberGenerator.new()
var body := Batch.new()
var span := Vector2.ONE
var gauge := 0.1
var frame := Basis.IDENTITY
var centre := Vector3.ZERO
var finish := Color.WHITE
var bend := Vector3.ZERO
var slope_u := Vector3.ZERO
var slope_v := Vector3.ZERO
var mica := 0.0
var iris := 0.0
var breaks := {}

func _init(sd: int, plan: Roll) -> void:
    roll = plan
    rng.seed = sd ^ 0x5ca4b204
    etch.seed = sd ^ 0x15678ba2

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo, hi)

static func facing(normal: Vector3, vertical := Vector3.UP) -> Basis:
    var n := normal.normalized()
    var across := vertical.cross(n)
    if across.length_squared() < 0.000001:
        across = (Vector3.BACK if absf(n.z)<0.88 else Vector3.UP).cross(n)
    var x := across.normalized()
    return Basis(x, n.cross(x), n)

# Seat a small overgrowth on the actual parent, including its chipped
# corners. The range excludes earlier crystals and other overgrowths.
func surface_point(first: int, end: int, origin: Vector3, direction: Vector3) -> Vector3:
    var v := body.positions
    var ray := direction.normalized()
    var reach := INF
    var found := origin
    for i in range(first,end,3):
        var q: Variant = Geometry3D.ray_intersects_triangle(origin,ray,v[i],v[i+1],v[i+2])
        if q==null: continue
        var dist := origin.distance_squared_to(q)
        if dist<reach:
            found = q
            reach = dist
    return found

func _outline(shape: Shape, detail: int) -> PackedVector2Array:
    breaks.clear()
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
            var bite := f(0.014,0.083)*roll.surface
            poly.append(a.lerp(b,mid-lo))
            breaks[poly.size()] = bite
            poly.append(a.lerp(b,mid-0.26*lo)*(1.0-bite))
            breaks[poly.size()] = bite*0.77
            poly.append(a.lerp(b,mid+0.67*lo)*(1.0-bite*0.77))
            poly.append(a.lerp(b,mid+lo))
    return poly

# Encode surface class separately from pigment. One draw call also covers
# the broken edges, the red lamellae and the thickness of the crystal.
func put(p: Vector3, n: Vector3, t: Vector3, role: int, uv: Vector2, frac: float, ao: float) -> void:
    body.vertex(p, n, Color(finish.r, finish.g, finish.b, ao), uv)
    body.optical.append(t.x)
    body.optical.append(t.y)
    body.optical.append(t.z)
    body.optical.append(float(role))
    body.rotations.append(frac)
    body.rotations.append(mica)
    body.rotations.append(gauge)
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
    var na := n
    var nb := n
    var nc := n
    # A bent basal table reflects continuously up to the cleavage step.
    # Its exact derivative also works on the off-centre terrace triangles.
    if role==Face.TABLE:
        var sense := 1.0 if frame.z.dot(out)>0.0 else -1.0
        na = (frame.z-slope_u*u.x-slope_v*u.y).normalized()*sense
        nb = (frame.z-slope_u*v.x-slope_v*v.y).normalized()*sense
        nc = (frame.z-slope_u*w.x-slope_v*w.y).normalized()*sense
    put(a, na, t, role, u, ra, ao)
    if flip:
        put(b, nb, t, role, v, rb, ao)
        put(c, nc, t, role, w, rc, ao)
    else:
        put(c, nc, t, role, w, rc, ao)
        put(b, nb, t, role, v, rb, ao)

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

# Successive leaves cleave short of one flank. Very thin, offset steps
# interrupt the straight edge and catch a different part of the window.
func _parting(poly: PackedVector2Array, upper: PackedVector3Array,
        lower: PackedVector3Array, count: int) -> void:
    var u := upper
    var drift := Vector2(etch.randf_range(-1,1),etch.randf_range(-1,1))
    var reach := clampf(0.38*gauge/span.x,0.017,0.089)
    var inv := Vector2(1,span.x/span.y)
    var pivot := etch.randf_range(0.2,0.88)
    for level in count:
        var k := lerpf(0.11,0.87,(level+0.5)/count)
        var offset := drift*inv*reach*(0.6-absf(k-pivot))
        var lip := PackedVector3Array()
        var joint := PackedVector3Array()
        var lip_radius := reach*etch.randf_range(0.11,0.91)
        for i in poly.size():
            var q := poly[i]
            var rim := offset+q*inv*lip_radius*etch.randf_range(0.73,1.17)
            var recess := offset-q*inv*reach*etch.randf_range(0.21,0.62)
            lip.append(upper[i].lerp(lower[i],k)+frame*Vector3(rim.x*span.x,rim.y*span.y,0))
            joint.append(upper[i].lerp(lower[i],k+0.23/count)
                    +frame*Vector3(recess.x*span.x,recess.y*span.y,0))
        _join(u,lip,Vector3.ZERO,Face.EDGE,1.0,1.0)
        _join(lip,joint,-frame.z,Face.BEVEL,1.0,0.993)
        u = joint
    _join(u,lower,Vector3.ZERO,Face.EDGE,0.993,1.0)

func _terrace(front: PackedVector3Array, poly: PackedVector2Array, rim: float,
        steps: int) -> void:
    var r := rim
    var ring := front
    var growth := Vector2(etch.randf_range(-0.57,0.57),etch.randf_range(-0.59,0.59))
    var height := 1.0
    var rise := minf(0.054,0.006*span.x/gauge)
    for k in steps:
        var scale := 1.0-etch.randf_range(0.028,0.139)
        if k == 0 and not breaks.is_empty(): scale = minf(scale,0.864)
        growth = growth.lerp(Vector2(etch.randf_range(-0.74,0.74),etch.randf_range(-0.72,0.72)),0.36)
        var q := PackedVector3Array()
        var edge := PackedVector3Array()
        var delta := rise*etch.randf_range(0.43,1.27)
        var incline := delta*gauge/span.x*etch.randf_range(0.49,1.5)
        for i in poly.size():
            var a := frame.transposed()*(ring[i]-centre)
            var uv := Vector2(a.x/span.x,a.y/span.y)
            # The older terrace predates the chip in the rim.
            if k == 0 and i in breaks: uv /= 1.0-float(breaks[i])
            var b := growth.lerp(uv,scale)+poly[i]*etch.randf_range(-0.005,0.005)
            q.append(_point(b,height))
            edge.append(_point(b*(1.0-incline),height+delta))
        _join(ring,q,frame.z,Face.TABLE,r,r*scale)
        _join(q,edge,frame.z,Face.BEVEL,r*scale,r*scale-incline)
        height += delta
        r = r*scale-incline
        ring = edge
    var pole := _point(growth*(1.0-r),height)
    for i in ring.size():
        tri(pole,ring[i],ring[(i+1)%ring.size()],frame.z,Face.TABLE,0.0,r,r)

## width, length and depth are half-dimensions.
func plate(p: Vector3, axes: Basis, width: float, length: float, depth: float,
        kind: Shape, detail: int, red := 0.0, tarnish := 0.0, ao := 1.0,
        profile := PackedVector2Array()) -> void:
    centre = p
    frame = axes
    span = Vector2(width,length)
    gauge = depth
    mica = red
    iris = tarnish
    finish = Color(rng.randf(),clampf(roll.surface*f(0.45,1.17),0.02,1.0),rng.randf(),ao)
    bend = Vector3(f(-0.05,0.05)*width, f(-0.028,0.028)*length,
            f(-0.053,0.053)*width)*(0.29+0.71*roll.surface)
    if kind == Shape.PETAL:
        bend += Vector3(f(0.08,0.18)*width,f(-0.093,0.047)*length,f(-0.12,0.12)*width)
    if not profile.is_empty(): bend *= 0.39
    var cross_term := bend.z/(width*length)
    slope_u = frame.x*(2.0*bend.x/(width*width))+frame.y*cross_term
    slope_v = frame.y*(2.0*bend.y/(length*length))+frame.x*cross_term
    var poly := profile
    if poly.is_empty():
        poly = _outline(kind,detail)
    else:
        breaks.clear()
    var waist1 := PackedVector3Array()
    var waist2 := PackedVector3Array()
    var front := PackedVector3Array()
    var back := PackedVector3Array()
    var inset := clampf(depth/width*f(0.16,0.59),0.017,0.195)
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
    var heel := _point(Vector2.ZERO,-1.0)
    var rim := 1.0-inset
    for i in poly.size():
        var j := (i+1)%poly.size()
        tri(heel,back[j],back[i],-frame.z,Face.TABLE,0.0,rim,rim)
    var terraces := 0
    if detail >= 2 and width > 0.145:
        terraces = etch.randi_range(0,2) if kind != Shape.TABULAR else etch.randi_range(1,3)
    _terrace(front,poly,rim,terraces)
    # A thin flake, below a few pixels on the card, needs only a single
    # rim. Retain the same random draws as its larger neighbours.
    if detail==0 and width<0.135:
        _join(front,back,Vector3.ZERO,Face.EDGE,rim,rim)
        return
    _join(front,waist1,frame.z,Face.BEVEL,rim,1.0)
    var leaves := 0
    if detail >= 1 and depth > 0.015:
        leaves = etch.randi_range(1,3) if depth < 0.06 else etch.randi_range(3,6)
    _parting(poly,waist1,waist2,leaves)
    _join(waist2,back,-frame.z,Face.BEVEL,1.0,rim)
