## Survey the actual top of the rock. Use conservative vertical projections
## of individual closed bodies, including projections of overhanging lips.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Surface := preload("res://scripts/astra/malachite_surface.gd")
const Bed := preload("res://scripts/astra/malachite_bed.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")

var bed: Bed
var rows := []
var boxes: Array[Rect2] = []
var shapes: Array[PackedVector2Array] = []
var shades := []
var slot := {}
var cover: TriangleMesh
var maps := {}
const EYE := Vector3(0,1.58,6.60)
var guest_anchor := Vector3.INF

func _init(host: Bed, mineral: Surface) -> void:
    bed=host
    boxes.append_array(mineral.bounds)
    shapes.append_array(mineral.outlines)
    for count: int in [41,67,103]:
        rows.clear()
        for j in count:
            for i in count:
                var q := (Vector2(i+0.25+0.5*(j%2),j+0.5)/count-Vector2(0.5,0.5))*2.33*Vector2(bed.width,bed.depth+0.5*bed._apron)
                q.y+=0.5*bed._apron
                if not Geometry2D.is_point_in_polygon(q,bed.rim): continue
                if _inside(q): continue
                var hit := bed.hit(q)
                if hit.is_empty() or hit.normal.y<0.59: continue
                rows.append([hit.position/Bed.SCALE,hit.normal])
        if rows.size()>=510: break
    var candidates := []
    var n := mini(580,rows.size())
    for i in n:
        var row: Array = rows[floori((i+0.5)*rows.size()/n)]
        var p := Vector2(row[0].x,row[0].z)
        var gap := _gap(p,bed.rim,INF)
        gap=_clearance(p,gap)
        if gap>0.000025: candidates.append([row[0],row[1],sqrt(gap)])
    rows=candidates

# These hulls are convex and closed. A ray parity test at card scale can
# miss a root when its ray just grazes one of the many tiny bevels. Locate
# the enclosing fan triangle by its half-planes instead.
func _inside(p: Vector2) -> bool:
    for i in boxes.size():
        if not boxes[i].has_point(p): continue
        var hull := shapes[i]
        var o := hull[0]
        var d := p-o
        var lo := 1
        var hi := hull.size()-2
        if (hull[lo]-o).cross(d)<0 or (hull[hi]-o).cross(d)>0: continue
        while hi-lo>1:
            var m := (lo+hi)/2
            if (hull[m]-o).cross(d)<0: hi=m
            else: lo=m
        if (hull[hi]-hull[lo]).cross(p-hull[lo])>=0: return true
    return false

func _gap(p: Vector2, poly: PackedVector2Array, best: float) -> float:
    var a := poly[-1]
    for b in poly:
        best=minf(best,p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
        a=b
    return best

func _clearance(p: Vector2, best: float) -> float:
    for i in boxes.size():
        var box := boxes[i]
        if p.distance_squared_to(p.clamp(box.position,box.end))<best:
            best=_gap(p,shapes[i],best)
    return best

# The lowest groups grow through the gap between the malachite and
# the bed. The higher ones root on a shoulder of the kidney crust.
func pocket(sd: int, hand: float, body: Surface, form: String) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x25481c3
    var x := hand*rng.randf_range(0.13,0.73)
    var z := rng.randf_range(0.26,0.56)
    var relief := form in ["crust","cast","spires","pipes"]
    _index(body)
    if rng.randf()<(0.53 if relief else 0.21):
        var high := rng.randf_range(0.18,0.46) if relief else rng.randf_range(0.04,0.14)
        for i in 12:
            var origin := Vector3(x+rng.randf_range(-0.15,0.14),high,0.25)
            var aim := Vector3(0,0.22,1.0)
            var hit := cover.intersect_segment((origin+aim*2.0)*Bed.SCALE,(origin-aim*1.28)*Bed.SCALE)
            if hit.is_empty() or hit.normal.y< -0.38 or hit.normal.z<0.16: continue
            var p: Vector3 = hit.position/Bed.SCALE
            if p.z<0.015 or p.z>0.71: continue
            if not _lit(p+Vector3(0,0.101,0.079),cover): continue
            return [p,hit.normal,0.0,true]
    var choice := []
    var best := INF
    for row: Array in rows:
        var p: Vector3 = row[0]
        var cost := absf(p.x-x)+absf(p.z-z)*1.25+3.8*maxf(0.0,0.106-float(row[2]))
        if cost>=best: continue
        var crown := p+Vector3(0,0.148,0.028)
        if not _lit(crown,cover): cost+=0.61
        if not _lit(crown+Vector3(0.083,0.021,0),cover): cost+=0.17
        if not _lit(crown-Vector3(0.083,0.021,0),cover): cost+=0.17
        if cost<best:
            best=cost
            choice=[p,row[1],row[2],false]
    return choice

func _index(body: Surface) -> void:
    if not maps.has(body):
        var mesh := TriangleMesh.new()
        mesh.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*Bed.SCALE)*body.faces)
        maps[body]=mesh
    cover=maps[body]

func _lit(p: Vector3, host: TriangleMesh) -> bool:
    var start := EYE*Bed.SCALE
    var end := p*Bed.SCALE
    return host.intersect_segment(start,end).is_empty() and bed.rock.intersect_segment(start,end).is_empty()

func guest_pin(body: Surface, guest: Surface, aim: Vector3, drop: float) -> Array:
    _index(body)
    var host := cover
    _index(guest)
    var target := aim+Vector3.UP*drop
    for i in 56:
        var q := Vector2.from_angle(2.399963*i)*0.0043*i
        var ray := target+Vector3(q.x,q.y,0)-EYE
        var hit := cover.intersect_segment(EYE*Bed.SCALE,(EYE+1.35*ray)*Bed.SCALE)
        if hit.is_empty(): continue
        var p: Vector3 = hit.position/Bed.SCALE
        if _lit(p,host): return [p,hit.normal]
    return anchor(guest,aim,Vector2(0,drop))

# Callouts start on the visible surface, with a different target for
# each badge. Always intersect the damaged solid, never its original box.
func anchor(body: Surface, aim: Vector3, offset: Vector2) -> Array:
    _index(body)
    var ray := Vector3(0,0.21,1)
    for j in 17:
        var q := offset
        if j>0: q=Vector2.from_angle(2.399963*j)*j*0.022+offset*maxf(0.0,1.0-0.18*j)
        var at := aim+Vector3(q.x,q.y,0)
        var hit := cover.intersect_segment((at+ray*3.0)*Bed.SCALE,(at-ray*3.0)*Bed.SCALE)
        if not hit.is_empty(): return [hit.position/Bed.SCALE,hit.normal]
    # The nearest actual corner also works on a very narrow termination.
    var best := INF
    var index := 0
    for i in body.points.size():
        var d := body.points[i].distance_squared_to(aim)
        if d<best:
            best=d
            index=i
    return [body.points[index],body.normals[index]]

func foreground(hand: float) -> Array:
    var best := -INF
    var spot := []
    for row: Array in rows:
        var p: Vector3 = row[0]
        var score: float = 1.75*minf(0.21,row[2])+0.63*p.z+0.31*p.x*hand-0.53*absf(absf(p.x)-0.58)+0.21*row[1].y
        if score>best:
            best=score
            spot=row
    return spot

func exclude_guest(guest: Surface) -> void:
    boxes=guest.bounds
    shapes=guest.outlines
    var checked := []
    for row: Array in rows:
        var p := Vector2(row[0].x,row[0].z)
        if _inside(p): continue
        var room := _clearance(p,row[2]*row[2])
        if room>0.000025: checked.append([row[0],row[1],sqrt(room)])
    rows=checked

func _shadow(at: Vector3,r: float,_strength: float) -> void:
    shades.append([at,r])

func publish(root: Node3D, body: Surface, guest: Surface) -> void:
    Survey.publish(root,body.faces,[bed.shell.faces,guest.faces])
    if Survey.ground: root.set_meta("life_top",[bed.rock,Bed.SCALE])
    var best := -INF
    for row: Array in rows:
        var p: Vector3 = row[0]
        var room := minf(0.16,row[2]*0.89)
        var surplus := smoothstep(0.076,0.146,room)
        var score: float = room+(0.055*row[1].y-0.036*p.z+0.049)*surplus
        if score>best:
            best=score
            slot={pos=p,normal=row[1],size=room}
    root.set_meta("companion_slot",slot)
    root.set_meta("life_area",rows)
    root.set_meta("life_spots",[])
    if not slot.is_empty(): Ground.reserve(root,slot.pos,slot.size)
    var area: Array = root.get_meta("life_area")
    var sparse := []
    var options := area.duplicate()
    options.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])
    for spacing: float in [0.159,0.113,0.069,0.0]:
        for row: Array in options:
            if sparse.size()>=48: break
            var free := true
            for other: Array in sparse:
                if row[0].distance_squared_to(other[0])<=spacing*spacing:
                    free=false
                    break
            if free: sparse.append(row)
        if sparse.size()>=26: break
    root.set_meta("life_spots",sparse)

# Keep even the moss clear of overhangs. The common field accepts our
# precomputed outlines and tests the whole plant against each one. The
# disks reserve a guest and the full spread of each tuft of silk.
func protect(root: Node3D, body: Surface, guest: Surface, span: float) -> void:
    if not Survey.crowns: return
    var silhouettes := body.outlines+guest.outlines
    var groups := shades.duplicate()
    # One bare ridge projects beyond the garden. Keep the approach clear
    # for the common pilot, which still chooses and verifies its own route.
    if Survey.enabled and rows.size()>120:
        shapes=silhouettes
        boxes=body.bounds+guest.bounds
        var seat := _ledge(span)
        if not seat.is_empty():
            Ground.reserve(root,seat[0],seat[1])
            groups.append(seat)
    # A front-row flower can hide the entire blue pocket even when it
    # misses the actual crystal. Keep a narrow window for the card.
    if guest_anchor.is_finite():
        var radius := clampf(0.081*span,0.16,0.22)
        for i in 3:
            var at := guest_anchor+Vector3.BACK*radius*(0.39+1.55*i)
            if at.z>bed.depth+bed._apron+radius: break
            var free := 0
            for row: Array in root.get_meta("life_spots"):
                var delta := Vector2(row[0].x-at.x,row[0].z-at.z)
                if delta.length()>radius: free+=1
                if free>=8: break
            if free>=8:
                Ground.reserve(root,at,radius)
                groups.append([at,radius])
    if not slot.is_empty(): groups.append([slot.pos,slot.size])
    for row: Array in groups:
        var disk := PackedVector2Array()
        for i in 32:
            disk.append(Vector2(row[0].x,row[0].z)+Vector2.from_angle(i*TAU/32.0)*row[1]*1.006)
        silhouettes.append(disk)
    root.set_meta("life_field",{outlines=silhouettes})

func _ledge(span: float) -> Array:
    var radius := span*0.154
    var best := -INF
    var pos := Vector3.ZERO
    for i in [3,-3,-5,5,2,-2,7,-7,0,9,-9,10]:
        var a := float(i)*TAU/20
        var n := Vector3(sin(a),0.86,cos(a))
        var d := -INF
        var tip := Vector3.ZERO
        for v in bed.shell.points:
            var h := v.dot(n)
            if h>d:
                d=h
                tip=v
        var q := Vector2(tip.x,tip.z)
        if _inside(q): continue
        var gap := sqrt(_clearance(q,radius*radius*3.0))
        for row: Array in shades:
            gap=minf(gap,Vector2(row[0].x,row[0].z).distance_to(q)-row[1])
        if gap<radius*0.73: continue
        var score := minf(1.17,gap/radius)+0.29*tip.z+0.12*tip.y
        if score>best:
            best=score
            pos=tip
    if best==-INF: return []
    # Narrow finds need room to offer roots on the other side.
    var spare := 0
    for row: Array in rows:
        if row[2]<0.027: continue
        var d := Vector2(pos.x-row[0].x,pos.z-row[0].z)
        if d.length()>radius+0.03: spare+=1
        if spare>=32: return [pos,radius]
    return []

func _open_front(p: Vector3, r: float) -> bool:
    if guest_anchor.is_finite() and p.z>guest_anchor.z-0.09 and absf(p.x-guest_anchor.x)<r+0.13:
        return false
    return p.z> -0.02

func tufts(root: Node3D, sd: int) -> Array:
    var radius := 0.223
    var best := 0.0
    var open := 0.0
    var candidates: Array = root.get_meta("life_area")
    var visible := []
    for row: Array in candidates:
        best=maxf(best,row[2])
        if _open_front(row[0],minf(radius,row[2])):
            open=maxf(open,row[2])
            visible.append(row)
    var style := {forms=[Tufts.Form.FAN,Tufts.Form.PUFF,Tufts.Form.NEEDLES],
            tones=[Tufts.Tone.GREEN],count=3,radius=minf(radius,best*1.85)}
    # Keep secondary fans out of the line of sight as well. Restore the
    # full garden afterwards, reserving only the disks actually occupied.
    var protect_guest: bool = guest_anchor.is_finite() and open>0.32*style.radius
    if protect_guest: root.set_meta("life_area",visible)
    elif open>0.32*style.radius: style.visible=_open_front
    var fibres := Tufts.new()
    var anchor := fibres.grow(root,sd,style,bed.pin,_shadow)
    fibres.finish(root)
    if protect_guest:
        root.set_meta("life_area",candidates)
        for group: Array in shades: Ground.reserve(root,group[0],group[1]/1.18)
    return anchor
