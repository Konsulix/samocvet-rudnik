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

func _init(ore: Surface, guest: PackedVector3Array, rock: PackedVector3Array, bounds: AABB) -> void:
    metal = ore
    var data := PackedVector3Array()
    data.resize(ore.indices.size())
    for i in data.size(): data[i] = ore.pos[ore.indices[i]]
    data.append_array(guest)
    end_guest = data.size()
    data.append_array(rock)
    surface.create_from_faces(data)
    center = bounds.get_center()
    lens = center + NORTH*bounds.get_longest_axis_size()*3.26

func _quality(key: String, k: int) -> float:
    if k>=end_guest: return -1.0
    var guest := not key.begins_with("galena_")
    if k>=metal.indices.size(): return 1.0 if guest else -1.0
    if guest: return -1.0
    var id := metal.indices[k]
    var body := int(metal.along[id*4+3])
    var c := metal.colors[id]
    match key:
        "galena_leadwing": return 1.0 if body==-2 else -1.0
        "galena_indigo":
            if body==-1 or (c.b>.16 and c.b<.51) or c.b>.86: return -1.0
            return .68+.32*c.r
        "galena_cleavage": return 1.0 if body==0 and absf(c.b-.218)<.01 else -1.0
        "galena_hoppers": return 1.0 if body==0 and c.b>=.59 else -1.0
        "galena_infinity":
            if body!=0: return -1.0
            return 1.0 if c.b>.3 and c.b<.62 else .65
        "galena_octahedra":
            if body!=0: return -1.0
            return 1.0 if absf(c.b-.104)<.01 else .59
    if body!=0 or absf(c.b-.218)<.01: return -1.0
    return .97 if c.b<.3 else .49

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

func place(pins: Dictionary, primary: Crystal) -> void:
    var order: Array = pins.keys()
    if order.has("galena_indigo"):
        order.erase("galena_indigo")
        order.append("galena_indigo")
    for key: String in order:
        var aim: Vector3 = pins[key][0][0]
        if key=="galena_cleavage":
            aim = primary.world(Vector3(.58*primary.clefts[0].w,.56,.71))
        if key=="galena_infinity": aim = primary.world(Vector3(.131,.443,.972))
        if key=="galena_hoppers": aim = primary.world(Vector3(.097,.616,.77))
        var site := _locate(key,aim)
        if site.is_empty():
            misses.append(key)
            continue
        pins[key] = site
        pinned.append(site[0][0])
