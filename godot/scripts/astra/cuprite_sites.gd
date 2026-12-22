## One index for front-facing pins, root disks and the shared life bridge.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Crystal := preload("res://scripts/astra/cuprite_crystal.gd")
const Bed := preload("res://scripts/astra/cuprite_ironstone.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const SCALE := Bed.SCALE
const EYE := Vector3(0,1.42,7)

var cover := TriangleMesh.new()
var bed: Bed
var parts := []
var metal: Batch
var rng := RandomNumberGenerator.new()
var labels := PackedVector2Array()
var bodies: Array[Crystal]
var mantle := false
var halls := false

func _init(sd: int, base: Bed, gems: Batch, extras: Array) -> void:
    bed = base
    metal = gems
    rng.seed = sd ^ 0x745be53
    var faces := metal.positions.duplicate()
    parts.append(bed.rock.positions)
    for extra: Batch in extras:
        if extra.positions.is_empty(): continue
        parts.append(extra.positions)
        faces.append_array(extra.positions)
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)

func _visible(p: Vector3, eye: Vector3) -> bool:
    return cover.intersect_segment(p*SCALE,eye*SCALE).is_empty() and bed.ground.intersect_segment(p*SCALE,eye*SCALE).is_empty()

# A ray can thread a sub-pixel gap between two needles. Prefer a point
# with a clear approach both at the surface and just above it, including
# a little of the card's sideways motion.
func _clear_view(p: Vector3, n: Vector3) -> bool:
    if not _visible(p+n*0.00007,EYE) or not _visible(p+n*0.0025,EYE): return false
    var u := p+n*0.00055
    var offset := Vector3(0.39,0.12,0.)
    return _visible(u,EYE) and _visible(u,EYE+offset) and _visible(u,EYE-offset)

# Bake the angular extent of the overhang onto the rock while the CPU
# index is live. Both sides of a shared edge take the identical sample.
func shade() -> void:
    var remembered := {}
    var casts := PackedVector3Array()
    for d: Vector3 in [Vector3(-0.88,1,0.44),Vector3(-0.42,1,-0.23),Vector3(0.13,1,0.36),
            Vector3(0.75,1,0.46),Vector3(0.13,1,-0.84)]:
        casts.append((bed.frame*d).normalized()*(SCALE*1.12))
    var positions := bed.rock.positions
    for i in bed.top_count+bed.lip.size()*30:
        var p := positions[i]
        if not remembered.has(p):
            var value := 1.0
            for ray in casts:
                var hit := cover.intersect_segment(p*SCALE,p*SCALE+ray)
                if not hit.is_empty():
                    var gap := p.distance_to(hit.position/SCALE)
                    value -= 0.175*(1.0-smoothstep(0.05,1.12,gap))
            remembered[p] = value
        bed.rock.tints[i].a = remembered[p]

func publish(obj: Node3D) -> void:
    var rock := bed.rock
    var samples := []
    # Walk all rings, including the exposed shoulders at the broken rim.
    var step := maxi(1,bed.top_count/2400)
    var limit := mini(rock.positions.size(),bed.top_count+bed.lip.size()*18)
    var vs := rock.positions
    for i in range(0,limit,3*step):
        var n := rock.normals[i]
        if n.y<0.39: continue
        var p := vs[i].lerp(vs[i+1].lerp(vs[i+2],rng.randf()),sqrt(rng.randf()))
        var q := p*SCALE
        var top := q+Vector3.UP*5.0*SCALE
        if not bed.ground.intersect_segment(q+Vector3.UP*0.008,top).is_empty(): continue
        if not cover.intersect_segment(top,q-Vector3.UP*4.0*SCALE).is_empty(): continue
        samples.append([p,n])
    var none := {"pos":Vector3(10,0,10),"size":0.0}
    var outlines := _shadows()
    # Any horizontal clearance disk outside a solid's convex silhouette
    # also clears every bevel and pit on it. Measure the short perimeter
    # instead of projecting each nested fracture a second time.
    var shadow := PackedVector3Array()
    for outline: PackedVector2Array in outlines:
        var a := Vector3(outline[0].x,0.0,outline[0].y)
        for i in range(2,outline.size()-1):
            shadow.append(a)
            shadow.append(Vector3(outline[i-1].x,0.0,outline[i-1].y))
            shadow.append(Vector3(outline[i].x,0.0,outline[i].y))
    var measured := Grains._measure(samples,shadow,none,bed.lip,rock)
    var slot := {}
    var reserved := 0.0
    var best := 0.0
    for row: Array in measured:
        var p: Vector3 = row[0]
        var n: Vector3 = row[1]
        var lean := 1.0+2.1*Vector2(n.x,n.z).length()
        var r := minf(0.187,0.93*row[2]/lean)
        var score := r*(1.0+0.15*n.y+0.087*p.z)
        if score>best:
            best = score
            slot = {"pos":p,"normal":n,"size":r}
            reserved = r*lean
    var dense := []
    var order: Array[Vector2] = []
    for row: Array in measured:
        var p: Vector3 = row[0]
        if not slot.is_empty():
            var q: Vector3 = p-slot.pos
            row[2] = minf(row[2],Vector2(q.x,q.z).length()-reserved)
        if row[2]<0.004: continue
        var merit: float = minf(0.16,row[2])+p.z*0.052+row[1].y*0.07+rng.randf()*0.16
        order.append(Vector2(merit,dense.size()))
        dense.append(row)
    order.sort()
    order.reverse()
    var spots := []
    for spacing: float in [0.196,0.115,0.073,0.038]:
        for rank in order:
            var row: Array = dense[int(rank.y)]
            var p: Vector3 = row[0]
            var free := true
            for site: Array in spots:
                if p.distance_squared_to(site[0])<spacing*spacing:
                    free = false
                    break
            if free: spots.append(row)
            if spots.size()>=48: break
        if spots.size()>=39: break
    obj.set_meta("life_area",dense)
    obj.set_meta("life_spots",spots)
    obj.set_meta("companion_slot",slot)
    Survey.publish(obj,metal.positions,parts)
    if Survey.ground: obj.set_meta("life_top",[bed.ground,SCALE])
    if Survey.crowns:
        # The casket and the suspended fault have particularly high
        # overhangs. Keep the whole ascent free, down to the moss bed.
        if not slot.is_empty():
            var disk := PackedVector2Array()
            for j in 24:
                disk.append(Vector2(slot.pos.x,slot.pos.z)+Vector2.from_angle(j*TAU/24)*reserved*1.012)
            outlines.append(disk)
        obj.set_meta("life_field",{outlines=outlines})

func _shadows() -> Array:
    var outlines := []
    var start := 0
    while start<metal.positions.size():
        var end := start+3
        while end<metal.positions.size() and metal.coords[end].x==metal.coords[start].x:
            end+=3
        _outline(outlines,metal.positions,start,end)
        start=end
    for i in range(1,parts.size()):
        var vertices: PackedVector3Array = parts[i]
        for j in range(0,vertices.size(),180):
            _outline(outlines,vertices,j,mini(j+180,vertices.size()))
    return outlines

func _outline(pool: Array, vertices: PackedVector3Array, start: int, end: int) -> void:
    var xy := PackedVector2Array()
    for j in range(start,end):
        var p := vertices[j]
        xy.append(Vector2(p.x,p.z))
    var hull := Geometry2D.convex_hull(xy)
    if hull.size()>=4: pool.append(hull)

# Follow the same short chord as the shader when pinning a ruby lip.
func _depth(p: Vector3, id: int) -> float:
    var gem := bodies[id]
    var point := gem.local(p)
    var d := gem.axes.transposed()*(p-EYE).normalized()/gem.extent
    var span := INF
    for plane in gem.shape.planes:
        var m := plane.normal.dot(d)
        if m>0.00001: span=minf(span,-plane.distance_to(point)/m)
    return maxf(0.0,span/gem.radius)

# The marker belongs on a visible triangle of this feature. Rank the
# true facet centres and shift the edge markers toward the actual lip.
func pin(key: String, start: int, stop: int, target := Vector3.INF, batch: Batch = null) -> Array:
    var data := batch if batch else metal
    var best := -INF
    var pair := []
    var fallback := []
    var maximum := -INF
    for i in range(start,stop,3):
        var n := data.normals[i]
        var facing := n.dot(Vector3(0,0.21,1))
        if facing<0.06: continue
        var a := data.positions[i]
        var b := data.positions[i+1]
        var c := data.positions[i+2]
        var p := (a+b+c)/3.0
        var score := facing*0.38+p.y*0.22+p.z*0.69+sqrt((b-a).cross(c-a).length())*0.55
        if target.is_finite(): score -= 2.67*p.distance_to(target)
        if data==metal:
            var id := int(data.coords[i].x)
            var side := data.tints[i].b
            var coated := mantle and (id==0 or id==2)
            if key=="irid" and not data.film.is_empty():
                if data.film[i].y<=0.0: continue
                p = a*0.71+(b+c)*0.145
            elif key=="cuprite_tide":
                p = a*0.077+(b+c)*0.4615
                score += 0.23*p.y+2.8*exp(-_depth(p,id)*6.7)
                if coated and side<0.25: score-=4.0
                if side>0.8: score-=1.1
            elif key=="cuprite_halls":
                if id>1 or side>0.21: score-=3.0
                score += 1.2*facing
            elif key=="cuprite_rind":
                score += 0.49 if side<0.25 else -3.0
            elif key=="zoned":
                var y := (data.optical[i*4+1]+data.optical[i*4+5]+data.optical[i*4+9])/3.0
                score -= absf(y+0.052)*4.3
            elif key=="limonite":
                score -= 3.2*absf(bed.frame.y.dot(p)-0.055)
            elif key=="cuprite_fault":
                if side>0.54 and side<0.64: score += 1.3
            elif key=="palette":
                # Prefer bare cuprite to the reflected arcade or the film.
                if halls and id<2: score-=1.75
                if not data.film.is_empty() and data.film[i].y>0.0: score-=0.93
                if coated and side<0.26: score-=3.0
                if side>0.75: score-=1.0
                if coated and side>0.6 and side<0.69: score+=0.89
                score -= n.y*0.38
            elif side>0.8:
                score -= 0.48
        var screen := Vector2(p.x,p.y-0.18*p.z)
        for used in labels:
            score -= 1.87*(1.-smoothstep(0.08,0.42,screen.distance_to(used)))
        if score<=best or not _visible(p+n*0.0007,EYE): continue
        if score>maximum:
            fallback = [p,n]
            maximum = score
        if _clear_view(p,n):
            pair = [p,n]
            best = score
    if pair.is_empty(): pair = fallback
    if not pair.is_empty():
        var q: Vector3 = pair[0]
        labels.append(Vector2(q.x,q.y-0.18*q.z))
    return pair
