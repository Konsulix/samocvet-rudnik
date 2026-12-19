## A mixed garnet habit. Coordinates are fractions of the long diagonal
## radius of the unmodified dodecahedron. No state shared between finds.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const MAX_WEATHER := 3
const MAX_SCARS := 6 # Natural scars followed by the condition cuts.

var center: Vector3
var frame: Basis
var radius: float
var cut: float
var wear: float
var tone: float
var bevel: float
var planes: Array[Plane] = []
var scars := PackedVector4Array()
var faces: Array[PackedVector3Array] = []
var growth_planes: Array[Plane] = []
var deepest: Array[Plane] = []
var growth_faces: Array[PackedVector3Array] = []
var intact: int
var aged: int
var damage := 0.0

func _init(p: Vector3, basis: Basis, size: float, habit: float, age: float, rng: RandomNumberGenerator) -> void:
    center = p
    frame = basis
    cut = habit
    radius = size * 2.0 / cut
    wear = age
    tone = rng.randf()
    bevel = rng.randf_range(0.0016,0.0065) + 0.011*wear
    # |x|+|y| <= 1 and 2|x|+|y|+|z| <= cut, cyclically.
    for i in 3:
        for a: float in [-1.0,1.0]:
            for b: float in [-1.0,1.0]:
                var n := Vector3.ZERO
                n[i] = a
                n[(i+1)%3] = b
                if cut > 1.5001:
                    _plane(n,1.0)
                if cut < 1.9999:
                    n[i] *= 2.0
                    for c: float in [-1.0,1.0]:
                        n[(i+2)%3] = c
                        _plane(n,cut)
    intact = planes.size()
    for i in intact:
        faces.append(_section(i))
    var chips := clampi(roundi(3.35*age + rng.randf_range(-0.49,0.58)),0,MAX_WEATHER)
    for i in chips:
        _chip(rng)
    aged = planes.size()
    growth_planes = planes.duplicate()
    growth_faces = faces.duplicate()
    while scars.size() < MAX_SCARS:
        scars.append(Vector4(0,0,0,2))

func _plane(n: Vector3, distance: float) -> void:
    planes.append(Plane(n.normalized(),distance/n.length()))

# Clip a polygon in its own plane. Use the same signed distances for
# both sides of each new edge, including the accidental fracture planes.
func _clip(poly: PackedVector3Array, limit: Plane) -> PackedVector3Array:
    var out := PackedVector3Array()
    if poly.is_empty():
        return out
    var prev := poly[-1]
    var before := limit.distance_to(prev)
    for p in poly:
        var after := limit.distance_to(p)
        if (before>0.000002) != (after>0.000002):
            var q := prev.lerp(p,clampf(before/(before-after),0.0,1.0))
            if q.distance_squared_to(p)>1e-10 and q.distance_squared_to(prev)>1e-10:
                out.append(q)
        if after<=0.000002:
            out.append(p)
        prev = p
        before = after
    return out

func _section(index: int) -> PackedVector3Array:
    var face := planes[index]
    var t := face.normal.cross(Vector3.UP if absf(face.normal.y)<0.89 else Vector3.RIGHT).normalized()*1.6
    var s := t.cross(face.normal)
    var p := face.normal*face.d
    var poly := PackedVector3Array([p-t-s,p+t-s,p+t+s,p-t+s])
    for i in planes.size():
        if i != index:
            poly = _clip(poly,planes[i])
            if poly.size()<3:
                return PackedVector3Array()
    return poly

func _chip(rng: RandomNumberGenerator) -> void:
    var axis := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
    _split(axis,_support(axis)-rng.randf_range(0.018,0.163)*(0.25+wear))

func _support(axis: Vector3) -> float:
    var far := 0.0
    for polygon in faces:
        for p in polygon:
            far = maxf(far,axis.dot(p))
    return far

func _split(axis: Vector3, d: float) -> void:
    scars.append(Vector4(axis.x,axis.y,axis.z,d))
    var split := Plane(axis,d)
    planes.append(split)
    for i in faces.size():
        faces[i] = _clip(faces[i],split)
    faces.append(_section(planes.size()-1))

# Grow the same two impact marks at successive levels of damage. The
# secondary fracture meets the deep break in a fresh, oblique ridge.
func break_corner(integ: int, strike: Vector3, strength: float,
        pocket: Vector3, radii: Vector3, water_frame: Basis) -> void:
    var fall := 0.0
    if integ>=88:
        fall = 0.0
    elif integ>=70:
        fall = lerpf(0.066,0.137,(87-integ)/17.0)
    elif integ>=50:
        fall = lerpf(0.248,0.391,(69-integ)/19.0)
    else:
        fall = lerpf(0.51,0.74,(49-integ)/49.0)
    damage = strength*fall
    bevel += 0.016*damage
    var axis := (frame.transposed()*strike).normalized()
    var side := Vector3(-strike.x,0.23,0.74).normalized()
    var cross_axis := (frame.transposed()*side).normalized()
    var rake := (frame.transposed()*(strike+Vector3(0,-0.63,0.51))).normalized()
    var directions := [axis,cross_axis,rake]
    var tips := [_support(axis),_support(cross_axis),_support(rake)]
    var worst := 0.74*strength
    var full := [worst,minf(0.64*worst,0.079+0.14*worst),0.56*worst]
    var actual := [damage,minf(0.64*damage,0.079+0.14*damage),0.56*damage]
    scars.resize(aged-intact)
    for i in 3:
        var cut_axis: Vector3 = directions[i]
        var tip: float = tips[i]
        var depth := tip
        if radii.x>0.0:
            # Reserve the oriented channel even in the deepest break. Scale
            # the entire progression so a shallower chip can still grow.
            var n := frame*cut_axis
            var limit := n.dot(pocket)+(water_frame.transposed()*n).abs().dot(radii)+0.057
            depth = clampf((tip-limit)/full[i],0.0,tip)
        # Plan the coat using the maximum loss, independent of condition.
        deepest.append(Plane(cut_axis,tip-depth*full[i]))
        if integ<88 and (i<2 or integ<70):
            _split(cut_axis,tip-depth*actual[i])
    while scars.size()<MAX_SCARS:
        scars.append(Vector4(0,0,0,2))

func surface(direction: Vector3) -> Array:
    var ray := frame.transposed()*direction.normalized()
    var reach := INF
    var n := Vector3.ZERO
    for face in planes:
        var denom := face.normal.dot(ray)
        if denom > 0.00001 and face.d/denom < reach:
            reach = face.d/denom
            n = face.normal
    return [center+frame*ray*reach*radius,frame*n]

# Work backwards from a point in the inclusion to the face through
# which the card's initial view sees it. Directions are in root space.
func sightline(focus: Vector3) -> Vector3:
    var eye := frame.transposed()*Vector3(0,0.21,1).normalized()
    var target := frame.transposed()*focus
    var best := 0.16
    var ray := focus+Vector3(0,0.13,0.60)
    for face in planes:
        var n := face.normal
        var c := n.dot(eye)
        if c<best:
            continue
        var d := -0.562*eye+n*(0.562*c-sqrt(1.0-0.562*0.562*(1.0-c*c)))
        var p := target-d*(face.distance_to(target)/n.dot(d))
        var fits := true
        for side in planes:
            if side.distance_to(p)>0.00001:
                fits = false
                break
        if fits:
            ray = frame*p
            best = c
    return ray

func pin(batch: Batch, first: int, direction: Vector3) -> Array:
    var ray := direction.normalized()
    var start := center+ray*radius*1.32
    for i in range(first,batch.positions.size(),3):
        if batch.normals[i].dot(ray)<=0.0:
            continue
        var hit: Variant = Geometry3D.ray_intersects_triangle(start,-ray,
            batch.positions[i],batch.positions[i+1],batch.positions[i+2])
        if hit != null:
            var centre := (batch.positions[i]+batch.positions[i+1]+batch.positions[i+2])/3.0
            return [hit.lerp(centre,0.012),batch.normals[i]]
    # Force the final visibility pass to use another real triangle.
    return [surface(direction)[0],Vector3.ZERO]

func draw(batch: Batch, id: int) -> void:
    batch.origin = center
    batch.frame = frame
    batch.rotation = frame.get_rotation_quaternion()
    batch.scale = radius
    batch.height = cut
    var uv := Vector2(id,radius)
    var steps := 7 if radius>0.42 else (4 if radius>0.20 else 2)
    var grit := FastNoiseLite.new()
    grit.seed = int(tone*100000.0)+973
    grit.frequency = 4.91
    grit.fractal_octaves = 3
    for i in faces.size():
        var poly := faces[i]
        if poly.size() < 3:
            continue
        var mid := Vector3.ZERO
        for p in poly:
            mid += p
        mid /= float(poly.size())
        var n := planes[i].normal
        var color := Color(tone,wear,1.0 if i>=intact else 0.0,0.0 if i<aged else 1.0)
        var width := INF
        for j in poly.size():
            var line := (poly[j]-poly[j-1]).normalized()
            width = minf(width,line.cross(mid-poly[j]).length())
        # A continuous 3D field evaluated on the *shared* edge cuts
        # matching notches into both faces. Keep the centre planar.
        var lip := PackedVector3Array()
        var skin := PackedVector3Array()
        var breaks := PackedFloat32Array()
        for j in poly.size():
            var a := poly[j-1]
            var b := poly[j]
            for k in steps:
                var p := a.lerp(b,k/float(steps))
                var f := grit.get_noise_3dv(p)
                var bruise := smoothstep(0.08,0.67,f)*(wear*wear+damage*1.16)
                var dent := 0.048*bruise
                var inset := minf(0.37,(bevel*(1.0+f*wear*0.75)+1.16*dent)/maxf(0.002,width))
                lip.append(p*(1.0-0.43*bevel-dent))
                skin.append(p.lerp(mid,inset))
                breaks.append(bruise)
        if i>=aged:
            _fracture(batch,mid,n,skin,color,uv,grit,width)
        for j in lip.size():
            var u := skin[j-1]
            var v := skin[j]
            var a := lip[j-1]
            var b := lip[j]
            var edge := Color(tone,wear,minf(1.0,0.5+maxf(breaks[j-1],breaks[j])),damage)
            if i<aged:
                batch.local_tri(mid,u,v,n,color,uv)
            batch.local_tri(u,a,b,a+b,edge,uv)
            batch.local_tri(u,b,v,a+b,edge,uv)

# Uneven shell-like depressions in a fresh break. Share the undisturbed
# outer ring with the bevel. Leave enough glass to seal a water pocket.
func _fracture(batch: Batch, mid: Vector3, n: Vector3, rim: PackedVector3Array,
        shade: Color, uv: Vector2, grit: FastNoiseLite, width: float) -> void:
    var steps := clampi(ceili(radius*width*23.0),2,8)
    var depth := minf(0.038,width*0.19)
    var focus := mid.lerp(rim[int(tone*(rim.size()-1))],0.26)
    var prev := PackedVector3Array([focus-n*(depth*0.77)])
    for k in range(1,steps+1):
        var ring := PackedVector3Array()
        if k==steps:
            ring = rim
        else:
            var t := k/float(steps)
            # Coarser rings near the middle avoid a star of narrow
            # triangles converging at the point of impact.
            var segments := maxi(5,roundi(t*rim.size()))
            for j in segments:
                var at := float(j)*rim.size()/segments
                var index := floori(at)
                var p := rim[index].lerp(rim[(index+1)%rim.size()],at-index)
                var sample := focus.lerp(p,t)
                var f := grit.get_noise_3dv(sample*1.76)
                var q := focus.lerp(p,t+f*0.36/steps)
                var arc := 0.5+0.5*sin(37.0*q.distance_to(focus)+2.71*f+tone*5.0)
                var irregular := clampf(0.42+0.54*arc+0.68*f,0.073,1.0)
                var contour := lerpf(0.77,irregular,smoothstep(0.03,0.47,t))
                ring.append(q-n*depth*(1.0-t*t)*contour)
        _bridge(batch,n,prev,ring,shade,uv)
        prev = ring

func _bridge(batch: Batch, n: Vector3, inner: PackedVector3Array,
        outer: PackedVector3Array, shade: Color, uv: Vector2) -> void:
    var a := inner.size()
    var b := outer.size()
    if a==1:
        for i in b:
            batch.local_tri(inner[0],outer[i-1],outer[i],n,shade,uv)
        return
    var u := 0
    var v := 0
    while u<a or v<b:
        if (v+1)*a <= (u+1)*b:
            batch.local_tri(inner[u%a],outer[v%b],outer[(v+1)%b],n,shade,uv)
            v += 1
        else:
            batch.local_tri(inner[u%a],outer[v%b],inner[(u+1)%a],n,shade,uv)
            u += 1

func coating() -> Facets:
    var faces_v := Facets.new(center,frame,radius)
    faces_v.planes = planes
    faces_v.growth_faces = growth_faces
    faces_v.deepest = deepest
    faces_v.intact = intact
    faces_v.aged = aged
    return faces_v
