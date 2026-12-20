## Orthorhombic chrysoberyl. ABC are the *half* lengths of the three
## local axes. The generous pinacoid normally faces the viewer.
extends RefCounted

const Poly := preload("res://scripts/astra/alex_poly.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")

var cut := Poly.new()
var centre: Vector3
var axes: Basis
var abc: Vector3
var habit: Vector4
var scars := PackedVector4Array()
var breaks := 0
var age: float
var chromium: float
var intact: int
var start: int
var stop: int
var noise := FastNoiseLite.new()

func _init(at: Vector3, basis: Basis, size: Vector3, outline: Vector4,
        wear: float, tone: float, rng: RandomNumberGenerator) -> void:
    centre = at
    axes = basis.orthonormalized()
    abc = size
    habit = outline
    age = clampf(wear,0.008,1.0)
    chromium = clampf(tone,0.01,0.99)
    noise.seed = rng.randi_range(1,1073741824)
    noise.frequency = 6.72
    noise.fractal_octaves = 4
    noise.fractal_gain = 0.56
    # The same normalised intercepts are used for the optical exit.
    for a: float in [-1.0,1.0]:
        for b: float in [-1.0,1.0]:
            cut.cut(Vector3(a,b,0),habit.x)
            cut.cut(Vector3(0,a,b),habit.y)
            cut.cut(Vector3(a,0,b),habit.z)
    for a: float in [-1.0,1.0]:
        for b: float in [-1.0,1.0]:
            for c: float in [-1.0,1.0]:
                cut.cut(Vector3(a,b,c),habit.w)
    intact = cut.planes.size()
    var count := clampi(roundi(rng.randf_range(-0.49,0.67)+2.25*age),0,2)
    for j in 2:
        var strike := Vector3(rng.randf_range(-1,1),rng.randf_range(0.26,1),rng.randf_range(-0.58,1))
        if j==1:
            strike.y = rng.randf_range(-1.0,0.80)
        var face := strike.normalized()
        var depth := cut.support(face)-rng.randf_range(0.046,0.316)*age
        if j<count:
            cut.cut(face,depth)
            scars.append(Vector4(face.x,face.y,face.z,depth))
        else:
            scars.append(Vector4(0,0,0,8))
    for i in 2:
        scars.append(Vector4(0,0,0,8))

# Keep both natural wear planes. The two fresh cuts are also optical
# boundaries, with a guard for the scalloped fracture over a wet pocket.
func fracture(strike: Vector3, loss: float, drop: Enhydro, width: float) -> void:
    var n := strike.normalized()
    var tip := cut.support(n)
    var depth := tip*(1.0-loss)
    if drop:
        var axis := axes*(n/abc)
        var reach := axis.dot(drop.origin)+(drop.pocket.transposed()*axis).abs().dot(drop.axes)
        for satellite in drop.satellites:
            var delta := Vector3(satellite.x,satellite.y,satellite.z)
            var outer := axis.dot(drop.origin+drop.pocket*delta)
            outer += (drop.pocket.transposed()*axis).abs().dot(drop.axes)*satellite.w
            reach = maxf(reach,outer)
        depth = maxf(depth,reach*abc.x*width+0.075*abc.y*axis.length())
    if depth<tip-0.0001:
        cut.cut(n,depth)
        scars[2+breaks] = Vector4(n.x,n.y,n.z,depth)
        breaks += 1

func world(q: Vector3) -> Vector3:
    return centre+axes*(q*abc)

func extent(n: Vector3) -> float:
    return cut.support((axes.transposed()*n)*abc)

# The shared modules work in units of one radius. Transform normals
# with the inverse scale so that a thin plate keeps its true thickness.
func bounds_in_root(radius: float) -> Array[Plane]:
    var bounds: Array[Plane] = []
    for plane in cut.planes:
        var n := plane.normal*radius/abc
        bounds.append(Plane(axes*n.normalized(),plane.d/n.length()))
    return bounds

func coating() -> Facets:
    var faces := Facets.new(centre,axes,abc.y)
    for i in intact:
        var face := PackedVector3Array()
        for p in cut.faces[i]:
            face.append(p*abc/abc.y)
        faces.add(face,cut.planes[i].normal/abc)
    return faces

func contains(p: Vector3, margin: float) -> bool:
    var q := (axes.transposed()*(p-centre))/(abc+Vector3.ONE*margin)
    if q.length_squared()>3.01:
        return false
    for plane in cut.planes:
        if plane.distance_to(q)>0.0:
            return false
    return true

# Each face gets a slightly wavy rolled lip shared with its neighbours.
# A chip shortens the lip and breaks the broad plane in the same place.
func draw(batch: Batch, index: int) -> void:
    start = batch.positions.size()
    batch.origin = centre
    batch.frame = axes
    batch.rotation = axes.get_rotation_quaternion()
    batch.scale = abc.y
    batch.height = float(index)
    var scale_v := abc/abc.y
    var uv := Vector2(index,abc.y)
    var bevel := 0.0035+0.0131*age
    var steps := clampi(ceili(abc.y*19.0),3,18)
    for i in cut.faces.size():
        var poly := cut.faces[i]
        if poly.size()<3:
            continue
        var mid := Poly.mean(poly)*scale_v
        var n := (cut.planes[i].normal/scale_v).normalized()
        var scar := 1.0 if i>=intact else 0.0
        var shade := Color(chromium,age,scar,0.5+0.48*noise.get_noise_3dv(n))
        var outline := PackedVector3Array()
        var skin := PackedVector3Array()
        var distress := PackedFloat32Array()
        var narrow := INF
        for j in poly.size():
            var a := poly[j-1]*scale_v
            var b := poly[j]*scale_v
            narrow = minf(narrow,(b-a).normalized().cross(mid-a).length())
        for j in poly.size():
            var a := poly[j-1]*scale_v
            var b := poly[j]*scale_v
            var parts := clampi(ceili(a.distance_to(b)*steps),1,28)
            for k in parts:
                var p := a.lerp(b,k/float(parts))
                var f := noise.get_noise_3dv(p)
                var pit := smoothstep(0.13,0.56,absf(f))*age*age
                var width := bevel*(0.89+0.63*f)+0.051*pit
                outline.append(p*(1.0-0.44*width))
                skin.append(p.lerp(mid,minf(0.43,width/maxf(narrow,0.0001))))
                distress.append(pit)
        for j in outline.size():
            var a := outline[j-1]
            var b := outline[j]
            var c := skin[j]
            var d := skin[j-1]
            var edge := Color(chromium,age,0.42+0.36*maxf(distress[j-1],distress[j]),shade.a)
            if scar==0.0:
                batch.local_tri(mid,d,c,n,shade,uv)
            else:
                _scar(batch,n,mid,d,c,shade,uv,narrow)
            batch.local_tri(d,a,b,a+b,edge,uv)
            batch.local_tri(d,b,c,a+b,edge,uv)
    stop = batch.positions.size()

# Brittle fracture. A shallow scallop and uneven concentric ridges
# meet the intact skin at the exact same broken rim vertices.
func _scar(batch: Batch,n: Vector3,o: Vector3,a: Vector3,b: Vector3,
        shade: Color,uv: Vector2,width: float) -> void:
    var count := clampi(ceili(width*abc.y*47.0),2,7)
    var depth := minf(0.046*age,width*0.23)
    var u := o-n*depth
    var v := u
    for j in range(1,count+1):
        var t := j/float(count)
        var x := _step(o,a,n,t,depth)
        var y := _step(o,b,n,t,depth)
        batch.local_tri(u,x,y,n,shade,uv)
        if j>1:
            batch.local_tri(u,y,v,n,shade,uv)
        u = x
        v = y

func _step(o: Vector3,edge: Vector3,n: Vector3,t: float,dip: float) -> Vector3:
    if t>=1.0:
        return edge
    var q := o.lerp(edge,t)
    var f := noise.get_noise_3dv(q*1.73)
    var ridge := sin(62.0*(q-o).length()+1.11*f)
    var loss := (1.0-t*t)*(1.0+t*(0.69*ridge+0.75*f))
    return q-n*dip*loss

# Clip a prospective callout ray to this crystal. Allow a small guard
# band around the silhouette for the moving view on the actual card.
func obscures(p: Vector3,eye: Vector3,margin: float) -> bool:
    var local := (axes.transposed()*(p-centre))/(abc+Vector3.ONE*margin)
    var d := (axes.transposed()*eye)/(abc+Vector3.ONE*margin)
    var first := 0.0
    var last := 5.0
    for plane in cut.planes:
        var v := plane.normal.dot(d)
        var r := -plane.distance_to(local)
        if absf(v)<0.00001:
            if r<0.0:
                return false
        elif v>0.0:
            last = minf(last,r/v)
        else:
            first = maxf(first,r/v)
        if last<first:
            return false
    return true

# Choose an actual triangle near a feature. An upper plate can conceal
# most of a lower one. Search its remaining ledge before trying a neighbour.
func window(batch: Batch,aim: Vector3,others: Array) -> Array:
    var eye := Vector3(-0.15,0.22,1.0).normalized()
    var origin := world(aim)+eye*(abc.length()*3.0)
    var best := INF
    var result := []
    for i in range(start,stop,3):
        var n := batch.normals[i]
        var f := n.dot(eye)
        if f<=0.07:
            continue
        var a := batch.positions[i]
        var b := batch.positions[i+1]
        var c := batch.positions[i+2]
        var hit: Variant = Geometry3D.ray_intersects_triangle(origin,-eye,a,b,c)
        var p: Vector3 = hit if hit!=null else (a+b+c)/3.0
        var score := 0.03*origin.distance_to(p)+(p-origin).cross(eye).length()+0.042*(1.0-f)
        if score>=best:
            continue
        var blocked := false
        for other in others:
            if other!=self and other.obscures(p,eye,0.009):
                blocked = true
                break
        if not blocked:
            best = score
            result = [p,n]
    return result
