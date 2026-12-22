## One set of collision surfaces for the growth positions, projected
## labels and the shared life bridge. All coordinates are in root space.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Bed := preload("res://scripts/astra/nativecu_bed.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const K := Bed.K
const VIEW := Ore.VIEW
const VERTICAL := Vector3(0,0.9781476,-0.2079117)
const REACH := 6.0*K

var bed: Bed
var metal: Ore
var rng := RandomNumberGenerator.new()
var ore: TriangleMesh
var accessory: TriangleMesh
var late: TriangleMesh
var used := PackedVector3Array()
var marks := {}
var hits := {}

func _init(sd: int,rock: Bed,copper: Ore) -> void:
    rng.seed = sd ^ 0x9a1787
    bed=rock
    metal=copper
    ore=surface(copper)
    if bed: hits[bed.skin]=bed.rock.positions

func surface(batch: Batch) -> TriangleMesh:
    if batch.positions.is_empty(): return null
    var shell := TriangleMesh.new()
    shell.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*K)*batch.positions)
    return shell

func blocked(p: Vector3,direction: Vector3,ignore: TriangleMesh = null) -> bool:
    var start := (p+direction*0.00072)*K
    var end := start+direction*REACH
    if ore!=ignore and not ore.intersect_segment(start,end).is_empty(): return true
    if bed and bed.skin!=ignore and not bed.skin.intersect_segment(start,end).is_empty(): return true
    if accessory and accessory!=ignore and not accessory.intersect_segment(start,end).is_empty(): return true
    return late and late!=ignore and not late.intersect_segment(start,end).is_empty()

func hit(shell: TriangleMesh,p: Vector3) -> Array:
    var q := p*K
    var h := shell.intersect_segment(q+VIEW*REACH,q-VIEW*REACH)
    if h.is_empty(): return []
    var point: Vector3 = h.position/K
    if blocked(point,VIEW,shell): return []
    var n: Vector3 = h.normal
    return [point,n if n.dot(VIEW)>0 else -n]

# Prefer a visible shoulder looking into the empty half of the card.
# Score the whole expected cluster, not just the root below it.
func shoulder(sign_v: float) -> Dictionary:
    var point := Vector3.ZERO
    var axis := Vector3.UP
    var score := -INF
    var size := clampf(0.204+bed.width*0.126,0.301,0.396)
    var pos := bed.rock.positions
    for i in range(0,pos.size(),39):
        var n := (pos[i+2]-pos[i]).cross(pos[i+1]-pos[i]).normalized()
        if n.y<0.56 or n.dot(VIEW)< -0.09: continue
        var p := (pos[i]+pos[i+1]+pos[i+2])/3.
        var dir := (n*0.37+Vector3.UP*0.97+VIEW*0.064+Vector3.RIGHT*sign_v*0.28).normalized()
        var q := p+dir*size*0.68
        if blocked(q,VIEW): continue
        var rank := 0.37*sign_v*p.x+0.58*n.y+1.24*p.y+0.33*rng.randf()
        rank-=1.4*absf(p.x/bed.width-sign_v*0.41)+1.2*absf(p.z/bed.depth-0.31)
        if bed.pin(Vector2(p.x,p.z)+Vector2(0,size*0.48)).is_finite(): rank+=0.71
        if not blocked(p,dir): rank+=0.92
        if not blocked(p,VIEW): rank+=0.62
        if not blocked(q+Vector3.RIGHT*size*0.32,VIEW): rank+=0.39
        if not blocked(q-Vector3.RIGHT*size*0.32,VIEW): rank+=0.39
        if rank<=score: continue
        score=rank
        point=p
        axis=dir
    if score== -INF:
        var anchor := mark(metal.foot,ore)
        point=anchor[0]
        axis=(anchor[1]+Vector3.UP*0.54).normalized()
        used.clear()
    bed.shade(point,size*0.86)
    return {point=point,axis=axis,size=size}

func mark(target: Vector3,shell: TriangleMesh,waterline := false) -> Array:
    var pick := []
    var score := -INF
    for j in 173:
        var r := 0.0048*j*(1.0+0.009*j)
        if r>0.42 and score> -0.34: break
        var d := Vector2.from_angle(j*2.39996323)*r
        var q := target+d.x*Vector3.RIGHT+d.y*VERTICAL
        var pin := hit(shell,q)
        if pin.is_empty(): continue
        var p: Vector3 = pin[0]
        var gap := 1.0
        for other in used: gap=minf(gap,(p-other).cross(VIEW).length())
        var fit: float = pin[1].dot(VIEW)*0.28+0.89*smoothstep(0.09,0.31,gap)-r*2.1-p.distance_to(target)*0.21
        if waterline:
            var age := (p.y-metal.tide.x)*metal.tide.y+0.096*p.x+0.07*sin(5.2*p.x+metal.phase)
            fit-=3.9*absf(age-0.398)
        if fit>score:
            score=fit
            pick=pin
    if pick.is_empty():
        # Very narrow wires can fall between spiral samples. Their
        # triangle centres are exact even at the edge of the silhouette.
        var samples: PackedVector3Array = hits.get(shell,metal.positions)
        for i in range(0,samples.size(),3):
            var q := (samples[i]+samples[i+1]+samples[i+2])/3.
            var pin := hit(shell,q)
            if not pin.is_empty():
                pick=pin
                break
    if not pick.is_empty(): used.append(pick[0])
    return pick

func _pin(key: String,p: Vector3,shell: TriangleMesh) -> void:
    if key.is_empty(): return
    var at := mark(p,shell,key=="living_tide")
    if not at.is_empty(): marks[key]=[at]

func labels(pick: Dictionary,guest: Vector3,deposit: Vector3) -> Dictionary:
    var focus := metal.focus
    var eye := metal.tip
    _pin(pick.guest,guest,accessory)
    # Keep the original space reserved beside the iron stain so the
    # centre of an existing colour zone does not slide across the ore.
    if pick.late=="limonite" and pick.film>0:
        mark(bed.frame*Vector3(bed.width*0.26,-bed.thickness*0.41,bed.depth*0.79),bed.skin)
    if late:
        _pin(pick.late,deposit,late)
    if pick.film>0: _pin("zoned",focus,ore)
    var glint := focus.lerp(eye,0.32)
    if pick.magic=="living_tide": glint=metal.shoreline()
    if pick.magic=="nativecu_forge" and pick.form=="atypical":
        glint=metal.foot.lerp(focus,0.51)
    _pin(pick.magic,glint,ore)
    _pin(pick.form,focus.lerp(eye,0.13),ore)
    return marks

# Reserve the complete vertical column below the copper, including
# tips high above moss. Use the existing bridge's outline interface.
# Group by triangle centre in the XZ plane, keep all three vertices
# even where the face crosses the bin boundary.
func _columns(all: PackedVector3Array) -> Array:
    var bins := {}
    for i in range(0,all.size(),3):
        var q := all[i]+all[i+1]+all[i+2]
        var cell := Vector2i(floori(q.x*4.),floori(q.z*4.))
        if not bins.has(cell): bins[cell]=PackedVector2Array()
        var batch: PackedVector2Array = bins[cell]
        for j in range(i,i+3):
            batch.append(Vector2(all[j].x,all[j].z))
    var out := []
    for points: PackedVector2Array in bins.values():
        var shape := Geometry2D.convex_hull(points)
        if shape.size()>=4: out.append(shape)
    return out

# The shared disk query only needs the shadows of the actual solids.
# Reuse the crown envelopes to skip redundant faces in a crowded tree.
func _shadows(outlines: Array) -> PackedVector3Array:
    var shadow := PackedVector3Array()
    for polygon: PackedVector2Array in outlines:
        var a := Vector3(polygon[0].x,0,polygon[0].y)
        var b := Vector3(polygon[1].x,0,polygon[1].y)
        for i in range(2,polygon.size()-1):
            var c := Vector3(polygon[i].x,0,polygon[i].y)
            shadow.append(a)
            shadow.append(b)
            shadow.append(c)
            b=c
    return shadow

# A sunlit ridge gives the pilot a second option when the stems are
# crowded. Leave just one edge clear of crowns. The flight bridge still
# chooses its own approach and checks every obstacle after growth.
func _ledge(all: PackedVector3Array,rows: Array,slot: Dictionary) -> Vector3:
    if slot.is_empty() or rows.size()<14 or not Survey.enabled or not Survey.crowns: return Vector3.ZERO
    var survey := Survey.new()
    survey.index([bed.rock.positions,all])
    var box: AABB = survey.boxes[0]
    for b in survey.boxes: box=box.merge(b)
    var width := box.get_longest_axis_size()
    var choices := []
    for side in 40:
        var a := TAU*(side%20)/20.0
        var n := Vector3(sin(a),0.86 if side<20 else 0.46,cos(a)).normalized()
        var p := survey.support(0,bed.rock.positions.size(),n)
        # Prefer the same shoulder as the companion reserve, leaving
        # the opposite side free for the flowers and fronds.
        var score: float = p.z*0.32+p.y*0.41-0.65*p.distance_to(slot.pos)
        choices.append([score,p,n])
    choices.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
    # The bridge can retry with a smaller wingspan on a tight base.
    for room: float in [width*0.143,width*0.112]:
        for place: Array in choices:
            var p: Vector3 = place[1]
            if not survey.clear(p,place[2],room): continue
            var losses := 0
            var center := Vector2(p.x,p.z)
            for row: Array in rows:
                if Vector2(row[0].x,row[0].z).distance_to(center)<room+0.026: losses+=1
            if losses<rows.size()*0.22: return Vector3(p.x,p.z,room)
    return Vector3.ZERO

func _disk(at: Vector2,radius: float) -> PackedVector2Array:
    var disk := PackedVector2Array()
    for k in 24: disk.append(at+Vector2.from_angle(k*TAU/24.)*radius*1.012)
    return disk

# Drop a jittered grid onto the uppermost wall-rock triangles. Mask every
# overhang using the shared exact disk query, then reserve a future guest.
func life(root: Node3D,guest: Batch,coating: Batch) -> void:
    var parts := [bed.rock.positions]
    var all := metal.positions.duplicate()
    for batch in [guest,coating]:
        if batch.positions.is_empty(): continue
        all.append_array(batch.positions)
        parts.append(batch.positions)
    Survey.publish(root,metal.positions,parts)
    if Survey.ground: root.set_meta("life_top",[bed.skin,K])
    var list := []
    for z in 28:
        for x in 34:
            var u := (x+rng.randf_range(0.1,0.9))/34.0
            var v := (z+rng.randf_range(0.1,0.9))/28.0
            var h := bed.ray((u-0.5)*2.54*bed.width,(v-0.5)*2.83*bed.depth)
            if h.is_empty() or h.normal.y<0.34: continue
            var p: Vector3 = h.position/K
            if blocked(p,Vector3.UP,bed.skin) or blocked(p,h.normal): continue
            list.append([p,h.normal])
    # Use the measured boundary of every upward-facing patch. The inner
    # loop is empty, so no concavity or tilted shelf assumes a flat rim.
    var outside := {pos=Vector3(10,0,10),size=0.0}
    var contours := _columns(all)
    var measured := Grains._measure(list,_shadows(contours),outside,PackedVector3Array(),bed.rock)
    if measured.size()<10:
        measured=Grains._measure(list,all,outside,PackedVector3Array(),bed.rock)
    var score := 0.0
    var slot := {}
    var reach := 0.0
    for row: Array in measured:
        var radius: float = row[2]
        var n: Vector3 = row[1]
        var span := 1.0+2.1*Vector2(n.x,n.z).length()
        var size := minf(radius*(0.62 if measured.size()<19 else 0.96)/span,0.179)
        var rank: float = size*(1.0+0.31*row[0].z)
        if rank<=score: continue
        score=rank
        slot={pos=row[0],normal=n,size=size}
        reach=span*size
    root.set_meta("companion_slot",slot)
    var ledge := _ledge(all,measured,slot)
    var center := Vector2(ledge.x,ledge.y)
    if Survey.crowns:
        if not slot.is_empty(): contours.append(_disk(Vector2(slot.pos.x,slot.pos.z),reach))
        if ledge.z>0: contours.append(_disk(center,ledge.z))
        root.set_meta("life_field",{outlines=contours})
    var sparse := []
    var dense := []
    var choices: Array[Vector2] = []
    for row: Array in measured:
        var p: Vector3 = row[0]
        var offset: Vector3 = p-slot.pos
        var r := minf(row[2],Vector2(offset.x,offset.z).length()-reach)
        if ledge.z>0: r=minf(r,Vector2(p.x,p.z).distance_to(center)-ledge.z)
        if r<=0.006: continue
        var rank: float = r*2.6+0.41*row[1].y+0.37*p.z+rng.randf()*0.22
        choices.append(Vector2(rank,dense.size()))
        dense.append([p,row[1],r])
    choices.sort()
    choices.reverse()
    for spacing: float in [0.16,0.094,0.049]:
        for choice in choices:
            var q: Array = dense[int(choice.y)]
            var clear := true
            for other: Array in sparse:
                if q[0].distance_squared_to(other[0])<spacing*spacing:
                    clear=false
                    break
            if clear: sparse.append(q)
            if sparse.size()>=42: break
        if sparse.size()>=21: break
    root.set_meta("life_area",dense)
    root.set_meta("life_spots",sparse)
