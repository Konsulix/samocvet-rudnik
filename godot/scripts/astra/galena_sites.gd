## Pick a point on a visible triangle, not the centre of a proxy box.
## Important on stepped surfaces and on the openwork cube: a probe in
## the middle of the nominal face could go straight through the stone.
extends RefCounted

const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const NORTH := Vector3(0,.2425,.97015)
const HIGH := Vector3(0,.97015,-.2425)
var surface := TriangleMesh.new()
var metal: Surface
var lens: Vector3
var center: Vector3
var end_guest: int
var pinned := PackedVector3Array()
var misses: Array[String] = []
var full_film := false

func _init(ore: Surface, guest: PackedVector3Array, rock: PackedVector3Array, bounds: AABB) -> void:
    metal = ore
    var data := ore.triangles()
    data.append_array(guest)
    end_guest = data.size()
    data.append_array(rock)
    surface.create_from_faces(data)
    center = bounds.get_center()
    lens = center + NORTH*bounds.get_longest_axis_size()*3.26

func _quality(key: String, k: int) -> float:
    if k>=end_guest: return -1.0
    var guest := key=="calcite" or key=="sphalerite"
    if k>=metal.indices.size(): return 1.0 if guest else -1.0
    if guest: return -1.0
    var id := metal.indices[k]
    var body := int(metal.along[id*4+3])
    var c := metal.colors[id]
    match key:
        "atypical":
            if body<0 or body>4: return -1.0
            return 1.0 if absf(c.b-.104)<.01 else .47
        "irid":
            if body<0 or c.b>.8: return -1.0
            if not full_film and not metal.film.is_empty() and metal.film[id].y<=0.: return -1.0
            if c.b>.15 and c.b<.56: return -1.0 # bare, recently exposed metal
            return .68+.32*c.r
        "hopper": return 1.0 if body==0 and c.b>=.59 and c.b<.8 else -1.0
        "galena_infinity":
            if body!=0: return -1.0
            return 1.0 if c.b>.3 and c.b<.62 else .65
    if body!=0 or absf(c.b-.218)<.01: return -1.0
    return .97 if c.b<.3 else .49

# The triangle fan has UV2.x = 0 at the centre, 1 on the opposite
# edge. Stay within the actual coating, including the shader's feather.
func _coated(k: int, hit: Vector3) -> bool:
    if full_film or metal.film.is_empty(): return true
    var i := metal.indices[k]
    var a := metal.pos[i]
    var b := metal.pos[metal.indices[k+1]]
    var c := metal.pos[metal.indices[k+2]]
    var n := (b-a).cross(c-b)
    var limit := metal.film[i].y-.13
    return (hit-a).cross(c-b).dot(n)<limit*n.length_squared()

func _free(p: Vector3, yaw: float) -> bool:
    var eye := center+(lens-center).rotated(Vector3.UP,yaw)
    return surface.intersect_segment(eye,p+(eye-p).normalized()*.008).is_empty()

func _locate(key: String, target: Vector3) -> Array:
    var score := -INF
    var mark := []
    for trial in 298:
        var radius := .81*pow(float(trial)/297.,1.19)
        var a := trial*2.39996323
        var sample := target+radius*(Vector3.RIGHT*cos(a)+HIGH*sin(a))
        var hit := surface.intersect_ray(lens,(sample-lens).normalized())
        if hit.is_empty(): continue
        var weight := _quality(key,hit.face_index*3)
        if weight<.0: continue
        var p: Vector3 = hit.position
        if key=="irid" and not _coated(hit.face_index*3,p): continue
        var n: Vector3 = hit.normal
        var facing := n.dot((lens-p).normalized())
        var value := weight+.415*facing-radius*.79
        for other in pinned:
            var delta := (p-other).slide(NORTH)
            value -= .911*(1.-smoothstep(.064,.437,delta.length()))
        if value<=score: continue
        if not _free(p,.274): value -= .38
        if not _free(p,-.274): value -= .38
        if value>score:
            score = value
            mark = [[p,n]]
    return mark

func place(pins: Dictionary, _primary: Crystal) -> void:
    var order: Array = pins.keys()
    if order.has("irid"):
        order.erase("irid")
        order.append("irid")
    for key: String in order:
        var aim: Vector3 = pins[key][0][0]
        var site := _locate(key,aim)
        if site.is_empty(): site = _locate(key,center)
        if site.is_empty() and key=="irid" and not metal.film.is_empty():
            # The leading panel can be buried by a younger crystal. In
            # that case expose the common continuous-film variant.
            full_film = true
            site = _locate(key,center)
        if site.is_empty():
            misses.append(key)
            continue
        pins[key] = site
        pinned.append(site[0][0])
