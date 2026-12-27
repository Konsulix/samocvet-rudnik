## Half of a septarian concretion. Local +Y is the exposed section.
## A continuous, dished carbonate layer lies under separate islands of
## mudstone. Gaps between their bevelled edges expose the honey seams.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const N := 108

var result: Batch
var rng: RandomNumberGenerator
var size: Vector3
var field: FastNoiseLite
var seeds := PackedVector2Array()
var boundary := PackedVector2Array()
var junctions := PackedVector2Array()
var slant: Vector2
var phi: float
var break_axis: Vector2
var fault: float
var neck: float

func _init(batch: Batch, stream: RandomNumberGenerator, shape: Vector3, noise: FastNoiseLite) -> void:
    result = batch
    rng = stream
    size = shape
    field = noise
    phi = rng.randf()*TAU
    break_axis = Vector2.from_angle(phi)
    fault = rng.randf_range(.27,.876)
    neck = rng.randf_range(-.148,.224)
    slant = Vector2(rng.randf_range(-.098,.097),rng.randf_range(-.11,.12))
    _shell()
    _septa()

func _warp(uv: Vector2) -> Vector2:
    # Split the concretion on an oblique joint. Apply the same chart
    # to the shell, sediment islands and all growth sites. The map
    # remains one-to-one even on the short, steeply broken side.
    var across := break_axis.orthogonal()
    var x := uv.dot(break_axis)
    var y := uv.dot(across)
    var u := x-.78*maxf(0.,x-fault-.12*y)
    var v := y*(1.+neck*x)+.141*x*x
    v += .61*maxf(.0,-v-.651+.17*x)
    uv = break_axis*u+across*v
    var g := field.get_noise_2dv(uv)
    var s := field.get_noise_2dv(uv*3.1)
    var warp_x := field.get_noise_2dv(uv+Vector2(12.,17.))
    var amount := 1.+.057*sin(uv.x*4.8+uv.y*2.+phi)+.037*g+.011*s
    return (uv*amount+Vector2(warp_x,g)*.024)*Vector2(size.x,size.z)

func _point(uv: Vector2, height: float) -> Vector3:
    var q := _warp(uv)
    var n := field.get_noise_2dv(uv*2.7)
    var s := field.get_noise_2dv(uv*8.7)
    var level := -.114+.292*uv.length_squared()+uv.dot(slant)+.019*n+.007*s
    return Vector3(q.x,level+height,q.y)

func _outer(uv: Vector2, h: float) -> Vector3:
    var q := _warp(uv)
    var p := Vector3(q.x,h+uv.dot(slant),q.y)
    var v := field.get_noise_3dv(p)
    var s := field.get_noise_3dv(p*3.63)
    var joint := q.dot(Vector2.from_angle(phi))
    p.y = maxf(p.y,-size.y*.827+joint*.42+.032*v)
    p.y = maxf(p.y,-size.y*.876-joint*.313)
    return p+p.normalized()*(.042*v+.018*s+.006*field.get_noise_3dv(p*10.))

# Keep the winding of the parametric domain, including the lip where
# the outward normal turns through ninety degrees within one strip.
func _face(a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
    var normal := (c-a).cross(b-a).normalized()
    result.vertex(a,normal,tone)
    result.vertex(b,normal,tone)
    result.vertex(c,normal,tone)

func _bridge(a: PackedVector3Array, b: PackedVector3Array, tone: Color) -> void:
    for i in a.size():
        _face(a[i-1],b[i-1],b[i],tone)
        _face(a[i-1],b[i],a[i],tone)

# Average within one continuous patch only. By area so that the narrow
# triangles at a suture do not leave a star of hard lighting edges.
func _weather(start: int, blend: float, rim: PackedVector3Array = []) -> void:
    var accum := {}
    var edge := {}
    for p in rim: edge[p]=true
    for i in range(start,result.positions.size(),3):
        var a := result.positions[i]
        var b := result.positions[i+1]
        var c := result.positions[i+2]
        var v := (c-a).cross(b-a)
        for j in 3:
            var p := result.positions[i+j]
            accum[p] = accum.get(p,Vector3.ZERO)+v
    for i in range(start,result.positions.size()):
        var p := result.positions[i]
        var n := result.normals[i]
        var avg: Vector3 = accum[p].normalized()
        var w := blend*smoothstep(-.16,.47,avg.dot(n))
        result.normals[i] = n.lerp(avg,w).normalized()
        if edge.has(p): result.tints[i].a = .06

func _circle(radius: float, y: float, outer := false) -> PackedVector3Array:
    var ring := PackedVector3Array()
    for i in N:
        var uv := Vector2.from_angle(i*TAU/N)*radius
        ring.append(_outer(uv,y) if outer else _point(uv,y))
    return ring

func _shell() -> void:
    var start := result.positions.size()
    # B is material class. 1 = fresh vein, 0.74 = thin oxide,
    # 0.5 = wall rock, 0.1 = exposed outer rind.
    var foot := _point(Vector2.ZERO,0.)
    var seam := Color(.16,.71,1.)
    var previous := _circle(.046,0.)
    for i in N:
        _face(foot,previous[i-1],previous[i],seam)
    for j in range(2,20):
        var ring := _circle(.046*j,0.)
        _bridge(previous,ring,seam)
        previous = ring
    _weather(start,.79)
    for level: Vector3 in [Vector3(.899,.036,.75),Vector3(.914,.044,.46),
            Vector3(.932,.043,.52),Vector3(.971,.019,.41)]:
        var ring := _circle(level.x,level.y)
        _bridge(previous,ring,Color(.42,.7,level.z))
        previous = ring
    var lip := _circle(.998,.087,true)
    _bridge(previous,lip,Color(.66,.57,.34))
    previous = lip
    start = result.positions.size()
    for j in 28:
        var arc := float(j)*PI/56.
        var ring := _circle(cos(arc),-size.y*sin(arc),true)
        _bridge(previous,ring,Color(.98,.56,.11))
        previous = ring
    foot = _outer(Vector2.ZERO,-size.y)
    for i in N:
        _face(foot,previous[i],previous[i-1],Color(.98,.56,.11))
    _weather(start,.56)

func _clip(poly: PackedVector2Array, n: Vector2, distance: float) -> PackedVector2Array:
    var out := PackedVector2Array()
    if poly.is_empty(): return out
    var a := poly[-1]
    var da := n.dot(a)-distance
    for b in poly:
        var db := n.dot(b)-distance
        if da*db<0.: out.append(a.lerp(b,da/(da-db)))
        if db<=0.: out.append(b)
        a = b
        da = db
    return out

func _septa() -> void:
    for i in 40: boundary.append(Vector2.from_angle(i*TAU/40.)*.887)
    # Large central blocks, longer narrow cracks near the crust.
    seeds.append(Vector2.from_angle(phi)*rng.randf_range(.04,.21))
    for j in 2:
        var amount := rng.randi_range(4,8) if j==0 else rng.randi_range(7,15)
        for i in amount:
            var u := (float(i)+rng.randf_range(-.31,.32))*TAU/amount
            var r := rng.randf_range(.31,.625) if j==0 else rng.randf_range(.677,.858)
            seeds.append(Vector2.from_angle(phi+u+j)*r)
    for a in seeds:
        var poly := boundary
        for b in seeds:
            if a==b: continue
            poly = _clip(poly,b-a,.5*(b.length_squared()-a.length_squared()))
        if poly.size()<3: continue
        for j in poly.size():
            if poly[j].length()<.783 and poly[j].distance_to(poly[j-1])>.116:
                junctions.append(_warp(poly[j].lerp(poly[j-1],rng.randf_range(.04,.66))))
        _island(poly)

func _island(poly: PackedVector2Array) -> void:
    var mid := Vector2.ZERO
    for p in poly: mid+=p
    mid /= poly.size()
    var wall := PackedVector2Array()
    for i in poly.size():
        var a := poly[i-1]
        var b := poly[i]
        var parts := maxi(1,ceili(a.distance_to(b)/.056))
        for k in parts:
            wall.append(a.lerp(b,float(k)/parts))
    var area := mid.length()
    var amount := rng.randf_range(.82,.942)+.048*area
    var relief := rng.randf_range(.031,.088)
    var dip := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.05,.173)
    var stone := Color(rng.randf_range(.27,.73),rng.randf_range(.22,.74),.5)
    var surface := _point(mid,relief)
    var previous := PackedVector3Array()
    var start := result.positions.size()
    for j in 7:
        var next := PackedVector3Array()
        var t := (j+1.)/6. if j<5 else (1. if j==5 else 1.067)
        for p in wall:
            var q := mid.lerp(p,t*amount)
            var h := relief+dip.dot(q-mid)
            if j==5: h = maxf(.012,h-.021)
            if j==6: h = -.049
            next.append(_point(q,h))
        if j==0:
            for i in next.size():
                _face(surface,next[i-1],next[i],stone)
        else:
            _bridge(previous,next,stone if j<5 else Color(.76,.44,.72))
        if j==4: _weather(start,.873,next)
        previous = next
    var base := _point(mid,-.079)
    for i in previous.size():
        _face(base,previous[i],previous[i-1],stone)
