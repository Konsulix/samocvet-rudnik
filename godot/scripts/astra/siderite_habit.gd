## A saddle of siderite. U and V follow the edges of a rhomb, Z the
## inclined third cleavage. Coordinate Z is measured *before* bending.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const DX := 0.31
const DY := -0.29

var center: Vector3
var axes: Basis
var size: Vector3
var bow: float
var salt: float
var tone: float
var wear: float
var snips: Vector4
var face_center: Vector2
var tint: Color
var finest: int
var mark: Vector2
var outline := PackedVector2Array()
var losses := PackedVector2Array()
var ink: Batch

func _init(rng: RandomNumberGenerator, at: Vector3, basis: Basis, radii: Vector3,
        bend: float, iron: float, etch: float, detail: int) -> void:
    center = at
    axes = basis
    size = radii
    bow = bend / radii.z
    salt = rng.randf()
    tone = clampf(iron, 0.0, 1.0)
    wear = clampf(etch, 0.0, 1.0)
    finest = detail
    # Four independent truncations, stored losslessly as one float.
    # A rare large spall can take off most of one corner.
    var bits := 0
    var scar := rng.randi_range(0,3) if rng.randf()<0.19+0.52*wear else -1
    for i in 4:
        var cut := rng.randf_range(0.012,0.062+0.12*wear)
        if i==scar:
            cut += rng.randf_range(0.093,0.31)*(.4+.6*wear)
        var code := clampi(roundi(cut*128.0),1,63)
        bits = bits*64+code
        snips[i] = float(code)/128.0
    mark = Vector2(size.z,float(bits))
    face_center = Vector2(rng.randf_range(-.58,.5),rng.randf_range(-.54,.56))
    var rim := PackedVector2Array([
        Vector2(1,1-snips.x), Vector2(1-snips.x,1),
        Vector2(-1+snips.y,1), Vector2(-1,1-snips.y),
        Vector2(-1,-1+snips.z), Vector2(-1+snips.z,-1),
        Vector2(1-snips.w,-1), Vector2(1,-1+snips.w)])
    # Break small notches across several ledges in the same place.
    # No extra calls on the main stream when a corner needs more cuts.
    var fracture := RandomNumberGenerator.new()
    fracture.seed = bits ^ int(salt*16777216.)
    for i in 8:
        var count := detail if i%2==1 else maxi(1,roundi(snips[i>>1]*detail))
        var spacing := PackedFloat32Array()
        for j in count: spacing.append(float(j)/count)
        var chip := -1.0
        var radius := 0.0
        var depth := 0.0
        if i%2==1 and detail>3 and fracture.randf()<.12+.72*wear:
            chip = fracture.randf_range(.184,.856)
            radius = fracture.randf_range(.036,.091)
            depth = fracture.randf_range(.064,.192)*(.61+wear)
            for f: float in [-1.,-.51,-.14,.36,1.]:
                var location := chip+f*radius
                var gap := 1.
                for t in spacing: gap=minf(gap,absf(t-location))
                if gap>.006: spacing.append(location)
            spacing.sort()
        for t in spacing:
            outline.append(rim[i].lerp(rim[(i+1)%8],t))
            var loss := 0.0
            var grit := 0.0
            if detail>=3 and i%2==1:
                grit = wear*fracture.randf_range(.0,.016)
            if absf(t-chip)<radius:
                loss = depth*(1.-absf(t-chip)/radius)*fracture.randf_range(.649,1.18)
            losses.append(Vector2(minf(.135,loss*.54+grit),loss+grit*.62))

func point(p: Vector3) -> Vector3:
    var z := (p.z+bow*(.85*p.x*p.y+.23*(p.x*p.x+p.y*p.y-1.)))*size.z
    return center+axes*Vector3(0.5*size.x*(p.x-p.y)+DX*z,
        0.5*size.y*(p.x+p.y)+DY*z,z)

func normal(p: Vector3, axis: Vector3) -> Vector3:
    var g := Vector2(axis.x,axis.y)-axis.z*bow*(.85*Vector2(p.y,p.x)+.46*Vector2(p.x,p.y))
    var a := (g.x-g.y)/size.x
    var b := (g.x+g.y)/size.y
    return (axes*Vector3(a,b,axis.z/size.z-DX*a-DY*b)).normalized()

func pin(uv: Vector2) -> Array:
    var p := Vector3(uv.x,uv.y,1.0)
    return [point(p),normal(p,Vector3.BACK)]

# Inverse frame for contacts and for seeing neighbouring faces through
# the refracting shell. All coordinates here are in specimen space.
func pack_frame(frames: PackedVector4Array, i: int) -> void:
    var u := axes*Vector3(1./size.x,1./size.y,-DX/size.x-DY/size.y)
    var v := axes*Vector3(-1./size.x,1./size.y,DX/size.x-DY/size.y)
    var z := axes.z/size.z
    frames[i*4] = Vector4(u.x,u.y,u.z,-center.dot(u))
    frames[i*4+1] = Vector4(v.x,v.y,v.z,-center.dot(v))
    frames[i*4+2] = Vector4(z.x,z.y,z.z,-center.dot(z))
    frames[i*4+3] = Vector4(bow,size.x,size.z,tone)

func _add(p: Vector3, world: Vector3, n: Vector3) -> void:
    ink.vertex(world,n,tint,Vector2(size.x,size.y))
    ink.film.append(mark)
    ink.optical.append(p.x)
    ink.optical.append(p.y)
    ink.optical.append(p.z)
    ink.optical.append(bow)
    ink.rotations.append(ink.rotation.x)
    ink.rotations.append(ink.rotation.y)
    ink.rotations.append(ink.rotation.z)
    ink.rotations.append(ink.rotation.w)

# The broad faces have continuous curvature within a growth domain.
# Keep the tiny risers, side cleavages and truncations optically sharp.
func _facet(a: Vector3, b: Vector3, c: Vector3, polish: float) -> void:
    var wa := point(a)
    var wb := point(b)
    var wc := point(c)
    var n := (wc-wa).cross(wb-wa)
    if n.length_squared()<1e-20: return
    n = n.normalized()
    if polish>0.0:
        var axis := (c-a).cross(b-a).normalized()
        _add(a,wa,n.lerp(normal(a,axis),polish).normalized())
        _add(b,wb,n.lerp(normal(b,axis),polish).normalized())
        _add(c,wc,n.lerp(normal(c,axis),polish).normalized())
    else:
        _add(a,wa,n)
        _add(b,wb,n)
        _add(c,wc,n)

func _row(pivot: Vector2, r: float, z: float) -> PackedVector3Array:
    var ring := PackedVector3Array()
    var exposed := smoothstep(.667,1.,r)*(1. if z>.0 else .18)
    for i in outline.size():
        var loss := losses[i]*exposed
        var uv := pivot.lerp(outline[i],r-loss.x)
        ring.append(Vector3(uv.x,uv.y,z-signf(z)*loss.y))
    return ring

func _join(a: PackedVector3Array, b: PackedVector3Array, polish: float) -> void:
    for i in b.size():
        _facet(a[i-1],a[i],b[i],polish)
        _facet(a[i-1],b[i],b[i-1],polish)

func _cap(rng: RandomNumberGenerator, side: float) -> PackedVector3Array:
    var pivot := face_center*side
    var home := Vector3(pivot.x,pivot.y,side)
    var rings := maxi(1,finest-1)
    var polished := rng.randf_range(0.79,0.97)-0.125*wear
    var stairs := 0
    if finest>=4:
        stairs = rng.randi_range(1,4) if side>0.0 else rng.randi_range(0,2)
    var start := 1.0-rng.randf_range(0.01,0.055)-float(stairs)*rng.randf_range(0.019,0.055)
    if finest<=1: start=1.0
    var row := _row(pivot,start/rings,side)
    for i in row.size():
        if side>0:
            _facet(home,row[i],row[i-1],polished)
        else:
            _facet(home,row[i-1],row[i],polished)
    for j in range(2,rings+1):
        var next := _row(pivot,start*j/rings,side)
        if side>0:
            _join(row,next,polished)
        else:
            _join(next,row,polished)
        row = next
    var z := 1.0
    var r := start
    for j in stairs:
        var stride := (1.0-r)/float(stairs-j+1)*rng.randf_range(0.69,1.24)
        z -= rng.randf_range(.009,.051)
        var ledge := _row(pivot,r+stride*rng.randf_range(.15,.43),side*z)
        r += stride
        var next := _row(pivot,r,side*(z-0.003))
        if side>0:
            _join(row,ledge,0.17)
            _join(ledge,next,polished)
        else:
            _join(ledge,row,0.17)
            _join(next,ledge,polished)
        z -= .003
        row = next
    if start==1.0: return row
    var edge := _row(pivot,1.0,side*(z-rng.randf_range(.078,.209)))
    if side>0:
        _join(row,edge,0.23)
    else:
        _join(edge,row,0.23)
    return edge

func emit(mesh: Batch, rng: RandomNumberGenerator, role := 0.0) -> void:
    ink = mesh
    ink.rotation = axes.get_rotation_quaternion()
    tint = Color(tone,wear,salt,role)
    var front := _cap(rng,1.0)
    var back := _cap(rng,-1.0)
    _join(front,back,0.0)
    ink = null
