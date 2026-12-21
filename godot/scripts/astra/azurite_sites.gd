## One survey for deposits, callouts, the optional companion seat and
## the game's life layer. All tests are in root space on CPU-side triangles.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Matrix := preload("res://scripts/astra/azurite_matrix.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const SCALE := Matrix.SCALE
const EYE := Vector3(0,1.22,7.0)
const VIEW := Vector3(0,0.18,1.0)

var bed: Matrix
var body: Batch
var extras: Array[Batch] = []
var faces := PackedVector3Array()
var cover := TriangleMesh.new()

func _init(host: Matrix, gems: Batch) -> void:
    bed=host
    body=gems
    faces=body.positions.duplicate()
    _index()

func _index() -> void:
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*faces)

func include(part: Batch) -> void:
    if part.positions.is_empty(): return
    extras.append(part)
    faces.append_array(part.positions)
    _index()

func visible(p: Vector3) -> bool:
    var start := p*SCALE
    return cover.intersect_segment(start,EYE*SCALE).is_empty() and bed.surface.intersect_segment(start,EYE*SCALE).is_empty()

func visible_film(part: Batch, target: float) -> float:
    # Try broad reflections first. Tiny triangles around the buried
    # heart of a sun rarely contribute, and rays there cross every blade.
    var score := 0.0
    var candidates: Array[Vector2] = []
    for i in range(0,part.film.size(),3):
        var r := part.film[i].y
        if r<=0.0: continue
        var n := part.normals[i]
        var facing := n.dot(VIEW)
        if facing<0.064: continue
        var a := part.positions[i]
        var b := part.positions[i+1]
        var c := part.positions[i+2]
        var weight := 0.5*(b-a).cross(c-a).length()*facing*r*r
        candidates.append(Vector2(-weight,i))
    candidates.sort()
    for v in candidates:
        var i := int(v.y)
        var p := part.positions[i].lerp((part.positions[i+1]+part.positions[i+2])*0.5,part.film[i].y*0.68)
        if visible(p+part.normals[i]*0.00055):
            score-=v.x
            if score>=target: break
    return score

func deposit_pin(part: Batch, goal: Vector3) -> Array:
    var best := -INF
    var pin := []
    for i in range(0,part.positions.size(),3):
        var n := part.normals[i]
        var q := (part.positions[i]+part.positions[i+1]+part.positions[i+2])/3.0
        var score := 0.21*n.dot(VIEW)-q.distance_to(goal)+0.23*q.z
        if score<=best or n.dot(VIEW)<=0.13: continue
        # A ray can escape through a hairline gap at a crossing of
        # two strands. Prefer a point exposed from the surface through
        # the small normal offset used by the card.
        if not visible(q+n*0.00055): continue
        if not visible(q+n*0.0001) or not visible(q+n*0.0015): continue
        best=score
        pin=[q,n]
    return pin

# Aim through an interior point of a real facet. The fill of a partial
# rainbow occupies only the inner portion of each polygon fan.
func badge(first: int, last: int, key: String, reserved: Dictionary, full_film: bool) -> Array:
    var best := -INF
    var best_hidden := -INF
    var pin := []
    var fallback := []
    var upper := 0.0
    if key=="azurite_hour":
        for i in range(first,last,3):
            upper=maxf(upper,body.positions[i].y)
    for i in range(first,last,3):
        var n := body.normals[i]
        var face := n.dot(VIEW)
        if face<0.064: continue
        if key=="irid" and not full_film and (body.film.is_empty() or body.film[i].y<0.01): continue
        var a := body.positions[i]
        var b := body.positions[i+1]
        var c := body.positions[i+2]
        var t := 0.53 if key!="irid" or full_film else body.film[i].y*0.68
        var p := a.lerp((b+c)*0.5,t)
        var area := (a-b).cross(c-b).length()
        var score := 0.53*face+0.38*p.z+0.71*minf(0.65,sqrt(area))
        var y := (1.0+lerpf(body.optical[i*4+1],0.5*(body.optical[i*4+5]+body.optical[i*4+9]),t)/absf(body.optical[i*4+3]))*0.5
        if key=="limonite": score-=8.7*absf(bed.frame.y.dot(p)-0.086)
        elif key=="zoned": score-=3.9*absf(y-0.503)
        elif key=="azurite_sun": score-=0.74*p.length()
        elif key=="azurite_spindle":
            # The waist shows both directions of the twist. The solitary
            # terminal crystal above it could belong to an ordinary lode.
            score-=1.73*absf(bed.frame.y.dot(p)-0.87)
        elif key=="atypical":
            # Follow the descending lamellae on the inside of the fork.
            var plate := body.coords[i].x
            if plate>=1.0 and plate<=5.0: score+=0.41
            score-=1.12*absf(bed.frame.y.dot(p)-0.93)
        elif key=="azurite_hour":
            score+=0.58*sqrt(area)-0.47*absf(y-0.58)-0.97*absf(p.y-upper*0.58)
        else: score+=0.23*p.y
        for other: String in reserved:
            var delta: Vector3=p-reserved[other][0][0]
            score-=0.75*(1.0-smoothstep(0.0,0.41,delta.cross(VIEW).length()))
        if score>best_hidden:
            best_hidden=score
            fallback=[p,n]
        if score>best and visible(p+n*0.00055):
            best=score
            pin=[p,n]
    return fallback if pin.is_empty() else pin

func _sample(sd: int, footprints: PackedVector3Array) -> Array:
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x451b839
    var points := []
    var pos := bed.mesh.positions
    var columns := TriangleMesh.new()
    columns.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*footprints)
    for pass_id in 5:
        for i in range(0,pos.size(),3):
            var n := bed.mesh.normals[i]
            if n.y<0.29: continue
            var p := (pos[i]+pos[i+1]+pos[i+2])/3.0
            if pass_id: p=pos[i].lerp(pos[i+1].lerp(pos[i+2],rng.randf()),sqrt(rng.randf()))
            var ray := p*SCALE
            var top := Vector3(ray.x,SCALE*4.6,ray.z)
            if not bed.surface.intersect_segment(ray+Vector3.UP*0.012,top).is_empty(): continue
            # A sloping prism can have an invisible, embedded heel. Test
            # the entire column, including the material below the rock.
            if not columns.intersect_segment(top,Vector3(ray.x,-SCALE,ray.z)).is_empty(): continue
            points.append([p,n])
        if points.size()>=430: break
    var selected := []
    var count := mini(396,points.size())
    for i in count:
        selected.append(points[floori((i+0.5)*points.size()/count)])
    return selected

func _outlines() -> Array:
    # Reserve the complete silhouette of each blade right down to its
    # heel. Moss cannot creep beneath a lip, even on a steep sun slab.
    var outlines := []
    for batch: Batch in [body]+extras:
        var points := PackedVector2Array()
        var sector := 0
        for i in range(0,batch.positions.size(),3):
            var split := i>0 and batch.coords[i].x!=batch.coords[i-1].x
            if split and batch==body and bed.sun:
                # The narrow blades go round in order. A small sector
                # has one conservative footprint, including every ray.
                sector+=1
                var dust := batch.coords[i].x>=1024.0
                split=sector>=(24 if dust else 5) or (dust and batch.coords[i-1].x<1024.0)
            if split or (batch!=body and points.size()>=648):
                if points.size()>=3: outlines.append(Geometry2D.convex_hull(points))
                points.clear()
                sector=0
            for j in 3:
                var p := batch.positions[i+j]
                points.append(Vector2(p.x,p.z))
        if points.size()>=3: outlines.append(Geometry2D.convex_hull(points))
    return outlines

# The root and crown tests use the same conservative horizontal
# silhouettes. Triangulate each closed convex outline once. The shared
# clearance solver only reads XZ. Flight still sees every 3D triangle.
func _footprints(outlines: Array) -> PackedVector3Array:
    var projected := PackedVector3Array()
    for hull: PackedVector2Array in outlines:
        if hull.size()<4: continue
        var a := Vector3(hull[0].x,0,hull[0].y)
        var b := Vector3(hull[1].x,0,hull[1].y)
        for i in range(2,hull.size()-1):
            var c := Vector3(hull[i].x,0,hull[i].y)
            projected.append(a)
            projected.append(b)
            projected.append(c)
            b=c
    return projected

func publish(root: Node3D, sd: int, end: int) -> void:
    var rest := [bed.mesh.positions]
    # Keep every solid in the corridor check. A butterfly can sit on
    # a real face, but cannot balance on the very ends of the velvet.
    if end<body.positions.size(): rest.append(body.positions.slice(end))
    for part in extras: rest.append(part.positions)
    Survey.publish(root,body.positions.slice(0,end),rest)
    if Survey.ground: root.set_meta("life_top",[bed.surface,SCALE])
    var neutral := {pos=Vector3(10,0,10),size=0.0}
    var outlines := _outlines()
    var footprints := _footprints(outlines)
    var measured := Grains._measure(_sample(sd,footprints),footprints,neutral,bed.lip,bed.mesh)
    var slot := {}
    var merit := -INF
    var reach := 0.0
    var middle := Vector2(10.0,10.0)
    for row: Array in measured:
        var p: Vector3=row[0]
        var n: Vector3=row[1]
        var lean := 1.0+2.0*Vector2(n.x,n.z).length()
        var r := minf(0.18,0.92*row[2]/lean)
        var score := r*(1.0+0.32*n.y-0.21*p.z)
        if score>merit:
            merit=score
            middle=Vector2(p.x,p.z)
            reach=r*lean
            slot={pos=p,normal=n,size=r}
    root.set_meta("companion_slot",slot)
    if Survey.crowns:
        if not slot.is_empty():
            var disk := PackedVector2Array()
            for j in 24:
                disk.append(middle+Vector2.from_angle(j*TAU/24)*reach*1.01)
            outlines.append(disk)
        root.set_meta("life_field",{outlines=outlines})
    var area := []
    var order: Array[Vector2] = []
    for row: Array in measured:
        var p: Vector3=row[0]
        var n: Vector3=row[1]
        var gap := Vector2(p.x,p.z).distance_to(middle)-reach
        if gap<0.008: continue
        row[2]=minf(row[2],gap)
        var score: float=row[2]+0.087*p.z+0.049*n.y
        if visible(p+n*0.001): score+=0.16
        order.append(Vector2(-score,area.size()))
        area.append(row)
    order.sort()
    var spots := []
    for v in order:
        var row: Array=area[int(v.y)]
        var accept := true
        for chosen: Array in spots:
            if row[0].distance_squared_to(chosen[0])<0.105*0.105:
                accept=false
                break
        if accept:
            spots.append(row)
            if spots.size()==42: break
    root.set_meta("life_area",area)
    root.set_meta("life_spots",spots)
