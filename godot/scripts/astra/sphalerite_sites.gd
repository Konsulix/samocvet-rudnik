## Resolve card threads on the surviving, front-facing polygons. All
## points and normals are in the same coordinates as the batched meshes.
extends RefCounted

const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Associate := preload("res://scripts/astra/sphalerite_associate.gd")
const Poly := preload("res://scripts/astra/alex_poly.gd")
const LOOK := Vector3(0.,.20082,.97963)
enum Role { IRON, STEPS, HABIT, COLOUR }

var grains: Array[Grain]
var young: Array[Grain]
var bed: Host
var points := PackedVector3Array()
var normals := PackedVector3Array()
var sizes := PackedFloat32Array()
var owners := PackedInt32Array()
var marked := PackedVector3Array()
var section: Plane
var first_layer: int
var camera: Vector3

func _init(crystals: Array[Grain], buds: Array[Grain], host: Host, root: Node3D) -> void:
    grains=crystals
    young=buds
    bed=host
    # Estimate the card's perspective from CPU mesh bounds. Parallel
    # rays can miss an overlapping neighbour near the edge of a cluster.
    var box := AABB()
    for child: MeshInstance3D in root.get_children():
        var b := child.mesh.get_aabb()
        box=box.merge(b) if box.has_volume() else b
    camera=box.get_center()+LOOK*box.get_longest_axis_size()*2.96

static func _distance(a: Vector3,b: Vector3) -> float:
    return (a-b).cross(LOOK).length()

func _add(p: Vector3,n: Vector3,area: float,index: int) -> void:
    if bed and p.y<.319 and bed.footing(Vector2(p.x,p.z)).y>p.y-.014: return
    points.append(p)
    normals.append(n)
    sizes.append(minf(.91,sqrt(area)))
    owners.append(index)

func _faces(g: Grain,index: int,bands: bool) -> void:
    for k in g.crystal.faces.size():
        var poly := g.crystal.faces[k]
        if poly.size()<3: continue
        var n := (g.frame*g.inverse(g.crystal.planes[k].normal)).normalized()
        var angle := n.dot(LOOK)
        if angle<.144: continue
        var center := g.world(Poly.mean(poly))
        var area := 0.
        var cuts := PackedVector3Array()
        for i in poly.size():
            var a := g.world(poly[i-1])
            var b := g.world(poly[i])
            area+=(a-center).cross(b-center).length()*.5*angle
            if bands:
                var da := section.distance_to(a)
                var db := section.distance_to(b)
                if (da>0.)!=(db>0.):
                    cuts.append(a.lerp(b,da/(da-db)))
        if area<.002: continue
        _add(center,n,area,index)
        if cuts.size()==2:
            _add(cuts[0].lerp(cuts[1],.5),n,area,index)
            if cuts[0].distance_to(cuts[1])>.27:
                for t in [.25,.75]: _add(cuts[0].lerp(cuts[1],t),n,area*.8,index)
        if area>.034:
            for a in poly:
                _add(center.lerp(g.world(a),.624),n,area*.73,index)

func _above_guest(p: Vector3) -> bool:
    var sight := (camera-p).normalized()
    for g in grains:
        if g.occludes(p,sight): return true
    for g in young:
        if g.occludes(p,sight): return true
    return bed.screens(p,sight)

func _visible(i: int) -> bool:
    var sight := (camera-points[i]).normalized()
    if normals[i].dot(sight)<.11: return false
    for k in grains.size():
        if k!=owners[i] and grains[k].occludes(points[i],sight): return false
    for g in young:
        if g.occludes(points[i],sight): return false
    return true

func _pick(pins: Dictionary,key: String,role: Role) -> void:
    var fallback: Vector3=pins[key][0][0]
    var best := -INF
    var selected := -1
    for i in points.size():
        var p := points[i]
        var separation := .79
        for other in marked:
            separation=minf(separation,_distance(p,other))
        var value := .36*normals[i].dot(LOOK)+.41*sizes[i]
        value+=.87*smoothstep(.091,.437,separation)+.47*separation
        value+=.19*p.dot(LOOK)
        match role:
            Role.STEPS:
                value+=1.75 if owners[i]>=first_layer else .0
                value-=2.3*_distance(p,fallback)
            Role.IRON:
                value-=6.*absf(section.distance_to(p))
                value-=.35*_distance(p,fallback)
            Role.HABIT:
                value-=.62*_distance(p,fallback)
                value+=.23*p.y
            Role.COLOUR:
                value-=.16*_distance(p,fallback)
        if value>best and _visible(i):
            best=value
            selected=i
    if selected>=0: pins[key]=[[points[selected],normals[selected]]]
    marked.append(pins[key][0][0])

func _guest(pins: Dictionary, guest: Associate) -> void:
    var p: Vector3=guest.pin[0]
    var n: Vector3=guest.pin[1]
    var verts := guest.mesh.positions
    # A warped rhomb sometimes begins behind the rim. Look for an
    # exposed petal before casting to the front of the accessory.
    if _above_guest(p):
        var center := p
        var best := -INF
        var stride := maxi(1,verts.size()/720)*3
        for i in range(0,verts.size(),stride):
            var other := guest.mesh.normals[i]
            if other.dot(LOOK)<.09: continue
            var q := (verts[i]+verts[i+1]+verts[i+2])/3.
            var value := .28*other.dot(LOOK)+.59*q.dot(LOOK)-q.distance_to(center)
            if value>best and not _above_guest(q):
                p=q
                n=other
                best=value
    var sight := (camera-p).normalized()
    for i in range(0,verts.size(),3):
        var other := guest.mesh.normals[i]
        if other.dot(sight)<.08: continue
        var hit = Geometry3D.ray_intersects_triangle(p,sight,verts[i],verts[i+1],verts[i+2])
        if hit!=null:
            p=hit
            n=other
    pins[Associate.GALENA_KEY if guest.lead else Associate.SPAR_KEY]=[[p,n]]
    marked.append(p)

# Select an unoccluded window into a substantial body. The shader and
# the callout always refer to the same crystal, even after breakage.
func window(pins: Dictionary, key: String) -> int:
    var best := -INF
    var lead := 0
    var pin := grains[0].pin()
    for i in points.size():
        var g := grains[owners[i]]
        var p := points[i]
        var separation := .66
        for other in marked: separation=minf(separation,_distance(p,other))
        var score := g.scale*1.6+sizes[i]+normals[i].dot(LOOK)*.55+.28*p.z
        score+=smoothstep(.04,.31,separation)*.59-.48*_distance(p,g.center)
        if score<=best or not _visible(i): continue
        lead=owners[i]
        pin=[p,normals[i]]
        best=score
    pins[key]=[pin]
    marked.append(pin[0])
    return lead

func resolve(pins: Dictionary, colour: String, habit: String, layers: int, zone: Vector4,
        guest: Associate) -> void:
    first_layer=grains.size()-layers
    if pins.is_empty(): return
    if pins.has("zoned"): section=Plane(Vector3(zone.x,zone.y,zone.z),zone.w)
    if guest: _guest(pins,guest)
    if pins.has("irid"): marked.append(pins["irid"][0][0])
    for i in grains.size(): _faces(grains[i],i,pins.has("zoned"))
    if layers>0: _pick(pins,"hopper",Role.STEPS)
    if pins.has("zoned"): _pick(pins,"zoned",Role.IRON)
    if habit in ["sph_harp","sph_hourglass"]: marked.append(pins[habit][0][0])
    elif pins.has(habit): _pick(pins,habit,Role.HABIT)
    if pins.has(colour): _pick(pins,colour,Role.COLOUR)
