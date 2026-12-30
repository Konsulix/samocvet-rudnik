## Open columns on the specimen. Use the quartz survey on a conservative
## envelope of each solid, then project plants onto the actual ore mesh.
extends "res://scripts/astra/quartz_sites.gd"

const Life = preload("res://scripts/astra/life_survey.gd")
const Ground = preload("res://scripts/astra/common/rock_growth.gd")
const MAG := 256.0
const SAMPLES := 52
var ground := TriangleMesh.new()
var rim := PackedVector2Array()
var cover_faces := PackedVector3Array()
var outlines: Array[PackedVector2Array] = []
var ledges := []
var rock: RefCounted

func add_body(vertices: PackedVector3Array, start := 0, end := -1, margin := 0.0) -> void:
    if end<0: end = vertices.size()
    if start==end: return
    var xy := PackedVector2Array()
    for i in range(start,end):
        xy.append(Vector2(vertices[i].x,vertices[i].z))
    var poly := Geometry2D.convex_hull(xy)
    if poly.size()<4: return
    if margin>0.0:
        var outer := Geometry2D.offset_polygon(poly,margin,Geometry2D.JOIN_SQUARE)
        if not outer.is_empty(): poly = outer[0]
    if poly[-1]!=poly[0]: poly.append(poly[0])
    outlines.append(poly)
    var first := Vector3(poly[0].x,0,poly[0].y)
    for i in range(2,poly.size()-1):
        cover_faces.append(first)
        cover_faces.append(Vector3(poly[i-1].x,0,poly[i-1].y))
        cover_faces.append(Vector3(poly[i].x,0,poly[i].y))

func bodies(batch: RefCounted, margin := 0.0) -> void:
    var start := 0
    var coords: PackedVector2Array = batch.coords
    var positions: PackedVector3Array = batch.positions
    for i in range(3,positions.size(),3):
        if coords[i].x!=coords[start].x:
            add_body(positions,start,i,margin)
            start = i
    add_body(positions,start,positions.size(),margin)

func pin(q: Vector2) -> Dictionary:
    var site := Vector3(q.x,0.0,q.y)*MAG
    var v := Vector3.UP*MAG*2.0
    var hit := ground.intersect_segment(site+v,site-v)
    if not hit.is_empty(): hit.position /= MAG
    return hit

func survey(bed: RefCounted, glass: RefCounted, slice: RefCounted, plates: RefCounted, coated: bool) -> void:
    rock = bed
    ground.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*bed.ore.positions)
    bodies(glass,0.073 if coated else 0.0)
    if slice: add_body(slice.rock.positions)
    if plates:
        # The long primaries swing at the ends. Cover their entire travel.
        add_body(plates.layers.positions,0,-1,0.124 if plates.wing else 0.0)
    _index(cover_faces)
    var size := Vector2(bed.width,bed.depth)
    for j in SAMPLES:
        var radial := Vector2.from_angle(j*TAU/SAMPLES)*size
        var fraction := 0.35
        for n in range(13,42):
            var q := radial*(n*0.029)
            if bed.bed_at(q.x,q.y)<q.x*bed.strike-bed.thick*0.36: break
            fraction = n*0.029
        rim.append(radial*(fraction-0.037))
    var step := size*2.18/Vector2(36,26)
    for j in 26:
        for i in 36:
            var q := Vector2(i-17.75+0.5*(j%2),j-12.5)*step
            if not Geometry2D.is_point_in_polygon(q,rim): continue
            var ray := Vector3(q.x,0.0,q.y)*SCALE
            if not cover.intersect_segment(ray+Vector3.UP,ray-Vector3.UP).is_empty(): continue
            var hit := pin(q)
            if hit.is_empty() or hit.normal.y<0.56: continue
            var reach := _radius(q,rim)-0.006
            if reach<0.011: continue
            ledges.append([hit.position,hit.normal,reach])
    ledges.sort_custom(func(a: Array,b: Array) -> bool: return a[2]>b[2])

func shoulder(hand: float) -> Array:
    var best := -INF
    var result := []
    for row: Array in ledges:
        var p: Vector3 = row[0]
        var score: float = minf(row[2],0.268)+0.236*p.z+0.073*hand*p.x+0.053*row[1].y
        if score>best:
            result = row
            best = score
    if not result.is_empty(): return result
    # A flower can roof over the entire seam. For its companion alone
    # test the height below that overhang, facing out towards the viewer.
    for j in 35:
        var angle := 0.18+(PI-0.36)*j/34.0
        for reach: float in [0.87,0.72,0.58]:
            var q: Vector2 = Vector2.from_angle(angle)*Vector2(rock.width,rock.depth)*reach
            var at := pin(q)
            if at.is_empty() or at.normal.y<0.44: continue
            var info: Vector4 = rock.chart.sample(q.x,q.y)
            var score := minf(0.61,info.w-info.x)+0.35*q.y+0.21*reach
            if score>best:
                best = score
                result = [at.position,at.normal,0.132]
    if result.is_empty():
        var hit := pin(Vector2.ZERO)
        result = [hit.position,hit.normal,0.093]
    return result

func publish_rock(root: Node3D, glass: RefCounted, solids: Array) -> void:
    root.set_meta("life_top",[ground,MAG])
    root.set_meta("life_area",ledges)
    root.set_meta("life_spots",[])
    root.set_meta("companion_slot",{})
    Life.publish(root,glass.positions,[rock.ore.positions]+solids)

func reserve(root: Node3D, p: Vector3, r: float) -> void:
    Ground.reserve(root,p,r)
    disk(p,r)

func disk(p: Vector3, r: float) -> void:
    var circle := PackedVector2Array()
    for i in 16: circle.append(Vector2(p.x,p.z)+Vector2.from_angle(i*TAU/16)*r*1.022)
    outlines.append(circle)

func finish(root: Node3D) -> void:
    var slot := Ground.take(root,0.138,0.051)
    if not slot.is_empty():
        root.set_meta("companion_slot",{pos=slot[0],normal=slot[1],size=slot[2]})
        disk(slot[0],slot[2])
    var spots := []
    for gap: float in [0.19,0.119,0.078,0.051]:
        for row: Array in root.get_meta("life_area"):
            if row[2]<0.013: continue
            var ok := true
            for other: Array in spots:
                if row[0].distance_squared_to(other[0])<gap*gap:
                    ok = false
                    break
            if ok: spots.append(row)
            if spots.size()>=42: break
        if spots.size()>=30: break
    root.set_meta("life_spots",spots)
    root.set_meta("life_field",{outlines=outlines})
