## Surface queries in root coordinates. No viewport, physics server or GPU
## readback is needed to place a label or find an exposed ledge.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Lode := preload("res://scripts/astra/gold_lode.gd")
const K := Lode.SCALE
const VIEW := Vector3(0,0.2079,0.97815)
const VERTICAL := Vector3(0,0.97815,-0.2079)

var bed: Lode
var ore := TriangleMesh.new()
var associate: TriangleMesh
var featured := ""
var used := PackedVector3Array()

func _init(rock: Lode,metal: Batch) -> void:
    bed = rock
    ore.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*metal.positions)

func include(label: String,addition: Batch) -> void:
    if addition.positions.is_empty():
        return
    featured = label
    associate = TriangleMesh.new()
    associate.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*addition.positions)

func _blocked(p: Vector3,direction: Vector3,ignore: TriangleMesh = null) -> bool:
    var start := (p+direction*0.0007)*K
    var end := start+direction*(K*5.5)
    if bed and ignore!=bed.skin and not bed.skin.intersect_segment(start,end).is_empty():
        return true
    if ignore!=ore and not ore.intersect_segment(start,end).is_empty():
        return true
    return associate!=null and ignore!=associate and not associate.intersect_segment(start,end).is_empty()

# Choose a shoulder that actually faces the card. Test the volume the
# group will grow into, so even a tilted ore face can carry a companion.
func shoulder(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x79aaf1b
    var sign_v := 1.0 if rng.randf()<0.5 else -1.0
    var v := bed.rock.positions
    var score := -INF
    var spot := {}
    var size := clampf(0.138+bed.width*0.17,0.26,0.39)
    for i in range(floori(bed.top_end/9.0)*3,bed.top_end,27):
        var n := bed.rock.normals[i]
        if n.dot(bed.frame.y)<0.48: continue
        var p := (v[i]+v[i+1]+v[i+2])/3.0
        var local := bed.frame.transposed()*p
        var dir := (n*0.33+bed.frame.y*0.59+Vector3.UP*0.51+VIEW*0.22).normalized()
        var aim := p+dir*size*0.63
        var value := p.x*sign_v*0.43+0.38*p.z+0.37*n.dot(VIEW)
        value += rng.randf()*0.22-0.44*absf(local.x)/bed.width
        value -= 0.33*Vector2(local.x/bed.width,local.z/bed.depth).length()
        if not _blocked(aim,VIEW):
            value += 1.46
        if not _blocked(p+dir*0.026,VIEW):
            value += 0.61
        if not _blocked(p,dir):
            value += 0.47
        if not _blocked(aim+Vector3.RIGHT*size*0.27,VIEW):
            value += 0.31
        if not _blocked(aim-Vector3.RIGHT*size*0.27,VIEW):
            value += 0.31
        if value>score:
            score = value
            spot = {"point":p,"normal":dir,"size":size}
    return spot

# Cast a spiral of rays around the anatomical target. The nearest point
# on the named batch must be unobstructed. Separate adjacent badges in
# projection, not in depth, and prefer a point visible through a small turn.
func _pin(target: Vector3,mesh: TriangleMesh) -> Array:
    var best := -INF
    var pin := []
    for i in 152:
        var radius := 0.0067*pow(float(i),1.08)
        if radius>0.38 and best>0.0:
            break
        var off := Vector2.from_angle(2.399963*i)*radius
        var center := (target+off.x*Vector3.RIGHT+off.y*VERTICAL)*K
        var hit := mesh.intersect_segment(center+VIEW*5.5*K,center-VIEW*5.5*K)
        if hit.is_empty(): continue
        var point: Vector3 = hit.position/K
        var normal: Vector3 = hit.normal
        if normal.dot(VIEW)<0.0: normal = -normal
        var separation := 1.0
        for other in used:
            var delta := point-other
            separation = minf(separation,Vector2(delta.x,delta.dot(VERTICAL)).length())
        var score := 0.42*normal.dot(VIEW)-1.9*radius-0.34*point.distance_to(target)
        score += 1.18*smoothstep(0.095,0.36,separation)
        if _blocked(point,VIEW,mesh):
            score -= 4.0
        if score<=best: continue
        if _blocked(point,Vector3(0.29,0.21,0.94)): score -= 0.11
        if _blocked(point,Vector3(-0.25,0.21,0.95)): score -= 0.11
        if score>best:
            best = score
            pin = [point,normal.normalized()]
    if not pin.is_empty():
        used.append(pin[0])
    return pin

func labels(targets: Dictionary) -> Dictionary:
    var grown := {}
    # Constrained features get first choice. The habit can be indicated
    # by any of several nearby tips on the same growth.
    var keys := targets.keys()
    keys.reverse()
    for key in keys:
        var point: Vector3 = targets[key]
        var arrow := _pin(point,associate if key==featured else ore)
        if not arrow.is_empty():
            grown[key] = [arrow]
    return grown
