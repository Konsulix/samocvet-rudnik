## A closed beryl in units of its radius. Opposite pairs of planes grow at
## independent distances. The shader uses the same three widths and taper.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const EYE := Vector3(0,0.24,1)
const SQRT3 := 1.73205081
const AXES := [Vector3(1,0,0),Vector3(-0.5,0,0.8660254),Vector3(-0.5,0,-0.8660254)]

var foot: Vector3
var frame: Basis
var radius: float
var height: float
var width: Vector3
var taper: float
var head: float
var heel: float
var inset: float
var hollow := 0.0
var bottom := 0.0
var offset := Vector3.ZERO
var tint: Color
var cuts: Array[Plane] = []
var pin: Vector3
var ends: Vector3
var _hull: Facets
var _kind := PackedFloat32Array()
var _bevel: float

func _init(rng: RandomNumberGenerator, recipe: Roll, origin: Vector3, direction: Vector3,
        length: float, size: float, roll: float, index: int, free: bool) -> void:
    foot = origin
    frame = Basis(Quaternion(Vector3.UP,direction.normalized()))*Basis(Vector3.UP,roll)
    radius = size
    height = length/size
    var small := smoothstep(0.32,0.075,size)
    var odd := rng.randf_range(0.028,0.076)+0.04*small
    width = Vector3(0.868+rng.randf_range(-odd,odd),0.861+rng.randf_range(-odd,odd),
            0.862+rng.randf_range(-odd,odd))
    taper = rng.randf_range(-0.052,0.103)/height
    var cloudy := rng.randf_range(0.05,0.32)+(1.0-recipe.purity)*0.46
    var erosion := clampf(recipe.erosion+rng.randf_range(-0.08,0.14),0.025,0.92)
    if index==0:
        cloudy = 0.035+0.38*(1.0-recipe.purity)
    else:
        cloudy += 0.29*small
        erosion += 0.15*small
    tint = Color(rng.randf(),minf(0.91,cloudy),0.0,minf(1.0,erosion))
    _bevel = rng.randf_range(0.009,0.019)+0.006*erosion+0.008*small
    head = minf(height*0.15,rng.randf_range(0.058,0.186)+0.065*small)
    heel = minf(height*0.18,rng.randf_range(0.068,0.195) if free else rng.randf_range(0.26,0.56))
    inset = rng.randf_range(0.048,0.175)
    var well := index==0 and recipe.form==Roll.Form.WELL
    if well:
        hollow = rng.randf_range(0.581,0.665)
        bottom = height*rng.randf_range(0.19,0.36)
        inset = 0.057
        head = 0.083
        offset = Vector3.RIGHT.rotated(Vector3.UP,tint.r*TAU)*(0.025+0.021*tint.a)
    _hull = Facets.new(foot,frame,radius)
    var basal := _ring(0.0,0.115 if free else 0.31)
    var skirt := _ring(heel,0)
    var crown := _ring(height-head,0)
    _face(basal,Vector3.DOWN)
    _belt(basal,skirt)
    _belt(skirt,crown)
    # A thin last growth step can be offset to one corner of the earlier
    # termination. The basal pinacoid always occupies most of the end.
    var step := rng.randf()
    if step<0.44 and not well:
        var rim := _ring(height-head*0.38,inset*0.51)
        _belt(crown,rim)
        var lateral := Vector3(rng.randf_range(-0.034,0.034),0,rng.randf_range(-0.034,0.034))
        crown = _ring(height-head*0.36,inset+0.058,lateral)
        _belt(rim,crown)
        var top := _ring(height,inset+0.079,lateral)
        _belt(crown,top)
        _face(top,Vector3.UP)
    else:
        var top := _ring(height,inset)
        _belt(crown,top)
        if well:
            _sink(top,rng)
        else:
            _face(top,Vector3.UP)
    # A narrow high-index face truncates one of the long edges. Its
    # slight departure from the axial direction makes it fade into a
    # neighbouring face. Keep the primary six sides dominant.
    if well or tint.r<0.44+0.34*tint.a:
        var k := floori(fposmod(tint.r*13.5,1.0)*6)
        var apex := _ring(height-head,0)[k]
        var edge := Vector3(apex.x,0,apex.z).normalized()
        var turn := 0.16*sin(tint.a*113.0+tint.r)
        var rise := 1.155*taper+(0.13*tint.r-0.032)/height
        var plane := (edge.rotated(Vector3.UP,turn)+Vector3.UP*rise).normalized()
        _strike(plane,plane.dot(apex)-(0.048+0.039*tint.a),0.135)
    pin = at(Vector3(0,0.59*height,0))
    ends = at(Vector3(0,height,0))

func at(p: Vector3) -> Vector3:
    return foot+frame*p*radius

func _ring(y: float, recess: float, drift := Vector3.ZERO, fraction := 1.0) -> PackedVector3Array:
    var points := PackedVector3Array()
    var apothem := width*fraction+Vector3.ONE*((height-y)*taper-recess)
    for i in 6:
        var a: Vector3 = AXES[i%3]*(1.0 if i%2==0 else -1.0)
        var tangent := a.cross(Vector3.UP)
        var u := apothem[i%3]
        # Consecutive normals turn clockwise by 60 degrees in XZ.
        var v := (2.0*apothem[(i+1)%3]-u)/SQRT3
        points.append(a*u-tangent*v+Vector3.UP*y+drift)
    return points

func _face(poly: PackedVector3Array, outward: Vector3, kind := 0.0) -> void:
    if poly.size()<3: return
    var n := (poly[1]-poly[0]).cross(poly[2]-poly[0]).normalized()
    if n.dot(outward)<0: n = -n
    _hull.add(poly,n)
    _kind.append(kind)

func _belt(a: PackedVector3Array, b: PackedVector3Array, inner := false) -> void:
    for i in 6:
        var outward: Vector3 = AXES[i%3]*(1.0 if i%2==0 else -1.0)
        if inner: outward = -outward
        _face(PackedVector3Array([a[i-1],a[i],b[i],b[i-1]]),outward,0.53 if inner else 0.0)

# Inward-facing risers with real annular shelves. Leave the sixfold opening
# clear of glass geometry all the way down to the last basal face.
func _sink(lip: PackedVector3Array, rng: RandomNumberGenerator) -> void:
    var ring := _ring(height,0,offset,hollow+0.093)
    for i in 6:
        _face(PackedVector3Array([lip[i-1],lip[i],ring[i],ring[i-1]]),Vector3.UP)
    var current := _ring(height-0.066,0,offset,hollow+0.049)
    _belt(ring,current,true)
    var steps := rng.randi_range(4,6)
    var last := 0.0
    for j in steps:
        var level := pow((j+1.0)/steps,1.47)
        var y := lerpf(height-0.066,bottom,level)
        var shift := offset*(1.0-level*0.78)
        var size := hollow+0.049-0.354*last
        ring = _ring(y,0,shift,size)
        _belt(current,ring,true)
        last = pow((j+1.0)/steps,1.09)
        current = _ring(y-0.014,0,shift,hollow+0.049-0.354*last)
        _belt(ring,current,true)
    _face(current,Vector3.UP,0.53)

# One cut affects every intersected face. Follow the common boundary in
# the plane of the blow, then close it with the fresh break. Deep blows
# on a well are restricted to its outer rim, away from the open shaft.
func _strike(n: Vector3, limit: float, facet := 0.30) -> void:
    var edges := {}
    var fresh := Plane(n,limit)
    for i in _hull.growth_faces.size():
        var poly := _hull.growth_faces[i]
        if poly.is_empty(): continue
        var clipped := PackedVector3Array()
        var ends_of_cut := PackedVector3Array()
        var a := poly[-1]
        var da := fresh.distance_to(a)
        for b in poly:
            var db := fresh.distance_to(b)
            if (da>0.0)!=(db>0.0):
                # Match the exact same bit pattern on both faces of an edge.
                var p := a.lerp(b,da/(da-db)) if da>0 else b.lerp(a,db/(db-da))
                clipped.append(p)
                ends_of_cut.append(p)
            if db<=0: clipped.append(b)
            da=db
            a=b
        _hull.growth_faces[i]=clipped
        if ends_of_cut.size()==2 and ends_of_cut[0]!=ends_of_cut[1]:
            for j in 2:
                var vertex := ends_of_cut[j]
                if not edges.has(vertex): edges[vertex]=[]
                edges[vertex].append(ends_of_cut[1-j])
    if edges.size()<3: return
    while not edges.is_empty():
        var p: Vector3 = edges.keys()[0]
        var cap := PackedVector3Array()
        while edges.has(p):
            var adjacent: Array = edges[p]
            cap.append(p)
            edges.erase(p)
            p = adjacent[0] if edges.has(adjacent[0]) else adjacent[-1]
        if cap.size()<3: continue
        _hull.add(cap,n)
        _kind.append(facet)
    cuts.append(fresh)

func chip(rng: RandomNumberGenerator, grade: int, side: float) -> void:
    var orientation := frame.transposed()*Vector3(side*0.86,0,0.67)
    var edge := Vector3(orientation.x,0,orientation.z).normalized()
    if edge.length_squared()<0.5: edge=Vector3.RIGHT
    # Aim at actual prism corners, so a light blow always takes a flake.
    var ring := _ring(height-head,0)
    var lead := ring[0]
    for p in ring:
        if p.dot(edge)>lead.dot(edge): lead=p
    edge = Vector3(lead.x,0,lead.z).normalized()
    var natural := rng.randf()
    if grade==0 and natural>0.20+0.30*tint.a: return
    var depth: float = [0.105,0.23,0.52,0.99][grade]*rng.randf_range(0.91,1.08)
    var pitch := rng.randf_range(0.54,0.91)
    if hollow>0.0:
        depth = minf(depth,0.19)
        pitch = 0.35
    var n := (edge+Vector3.UP*pitch).normalized()
    _strike(n,n.dot(lead)-depth*n.dot(edge))
    if grade>=2:
        var opposite := edge.rotated(Vector3.UP,side*(2.14 if hollow>0.0 else -0.56))
        n = (opposite+Vector3.UP*0.37).normalized()
        var bite := 0.82 if hollow>0.0 else (0.50 if grade==2 else 0.21)
        _strike(n,n.y*(height-head*0.6)+bite*n.dot(opposite))
    if grade>=3:
        var other := edge.rotated(Vector3.UP,-side*2.19)
        n = (other+Vector3.UP*1.12).normalized()
        var bite := 0.84 if hollow>0.0 else 0.25
        _strike(n,n.y*(height-head*0.3)+bite*n.dot(other))

# The foot cut off along a plane of the specimen (its normal down, what lies beyond it goes): it ends inside the rock.
# The shader knows four cuts to a crystal; hidden in the ground, this one can do without.
func bury(ground: Plane) -> void:
    var n := (frame.transposed()*ground.normal).normalized()
    _strike(n,(ground.d-ground.normal.dot(foot))/radius)
    if cuts.size()>4: cuts.resize(4)

# Centre-relative bounds for the common moving inclusion, in root axes.
func pocket_bounds() -> Array[Plane]:
    var bounds: Array[Plane] = []
    var center := Vector3.UP*height*0.55
    for plane in _hull.planes:
        var dist := plane.d-plane.normal.dot(center)
        if dist>0.0: bounds.append(Plane(frame*plane.normal,dist))
    return bounds

# Two cuts can enclose a sliver below Batch.local_tri's general-purpose
# area threshold. We already know its supporting plane. Keep the three
# vertices, even here, so the signed volume stays closed across the cut.
func _tile(batch: Batch, a: Vector3, b: Vector3, c: Vector3, n: Vector3, shade: Color, uv: Vector2) -> void:
    var world := frame*n
    batch.local_vertex(a,world,shade,uv)
    if (b-a).cross(c-a).dot(n)<0.0:
        batch.local_vertex(b,world,shade,uv)
        batch.local_vertex(c,world,shade,uv)
    else:
        batch.local_vertex(c,world,shade,uv)
        batch.local_vertex(b,world,shade,uv)

func emit(batch: Batch, index: int) -> void:
    batch.frame=frame
    batch.rotation=frame.get_rotation_quaternion()
    batch.origin=foot
    batch.scale=radius
    batch.height=height
    var uv := Vector2(index,radius)
    for k in _hull.growth_faces.size():
        var poly := _hull.growth_faces[k]
        if poly.size()<3: continue
        var normal := _hull.planes[k].normal
        var shade := tint
        shade.b = _kind[k]
        var center := Vector3.ZERO
        for p in poly: center+=p
        center/=poly.size()
        if shade.b>0.10 and shade.b<0.40:
            # Delay triangulation until all strikes are known. A strike
            # through two steps can leave a reentrant scar.
            var winding := 0.0
            var fan := true
            for i in poly.size():
                var area := normal.dot((poly[i-1]-center).cross(poly[i]-center))
                if area*winding<0.0: fan=false
                winding=area
            if fan:
                for i in poly.size():
                    _tile(batch,center,poly[i-1],poly[i],normal,shade,uv)
                continue
            var u := normal.cross(Vector3.UP).normalized()
            var v := normal.cross(u)
            var cut := PackedVector2Array()
            for p in poly: cut.append(Vector2(u.dot(p),v.dot(p))*128.0)
            var indices := Geometry2D.triangulate_polygon(cut)
            for j in range(0,indices.size(),3):
                _tile(batch,poly[indices[j]],poly[indices[j+1]],poly[indices[j+2]],normal,shade,uv)
            continue
        var trim := shade
        trim.b=1.0
        # Bevel normals are separate from the bulk. Changing a chipped
        # edge cannot inflate the plane of an adjacent intact facet.
        var bevel := _bevel*(0.62 if _kind[k]>0.0 else 1.0)
        var inside := PackedVector3Array()
        for i in poly.size():
            var a := poly[i-1]-poly[i]
            var b := poly[(i+1)%poly.size()]-poly[i]
            var bisect := (a.normalized()+b.normalized()).normalized()
            var sine := maxf(0.001,bisect.cross(a.normalized()).length())
            bevel = minf(bevel,0.26*minf(a.length(),b.length())*sine)
            inside.append(bisect/sine)
        # A clipped corner can be much shorter than the rest of the
        # polygon. Use the same safe perpendicular offset on every edge.
        if bevel<0.0016:
            for i in range(2,poly.size()):
                _tile(batch,poly[0],poly[i-1],poly[i],normal,shade,uv)
            continue
        for i in poly.size():
            inside[i]=poly[i]+inside[i]*bevel
        for i in poly.size():
            var border := normal.cross(poly[i]-poly[i-1]).normalized()
            if border.dot(center-poly[i])>0.0: border=-border
            var chamfer := (normal+border*0.40).normalized()
            _tile(batch,center,inside[i-1],inside[i],normal,shade,uv)
            _tile(batch,inside[i-1],poly[i-1],poly[i],chamfer,trim,uv)
            _tile(batch,inside[i-1],poly[i],inside[i],chamfer,trim,uv)
