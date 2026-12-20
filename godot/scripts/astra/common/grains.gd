## Surface material for a mixed batch. Codes 0–5 are reserved for the
## host's accessory minerals, 6 and 7 for druzy quartz and native silver.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")

const Batch := preload("res://scripts/astra/batch.gd")

# Coatings are appended in runs. Keep one CPU list for visibility tests,
# then give each distinct deposit its own gene on the card.
static func finish(root: Node3D, grains: Batch, mat: Material) -> void:
    var start := 0
    var names := ["Mica","Druzy","Silver"]
    while start < grains.positions.size():
        var kind := maxi(5,roundi(grains.coords[start].x))
        var stop := start+3
        while stop < grains.positions.size() and maxi(5,roundi(grains.coords[stop].x)) == kind:
            stop += 3
        var part := grains
        if start>0 or stop<grains.positions.size():
            part = Batch.new()
            part.positions = grains.positions.slice(start,stop)
            part.normals = grains.normals.slice(start,stop)
            part.tints = grains.tints.slice(start,stop)
            part.coords = grains.coords.slice(start,stop)
        var label: String = names[kind-5]
        part.finish(root,label,mat,label.to_lower())
        start = stop

# A steep slab can also have sites on exposed folds beyond its top rim.
# Cancel shared edges of upward faces to find the lips of these shelves.
static func _shelves(rock: Batch) -> PackedVector2Array:
    var edges := {}
    var v := rock.positions
    for i in range(0,v.size(),3):
        if (v[i+2]-v[i]).cross(v[i+1]-v[i]).y <= 0.0: continue
        for j in 3:
            var a := v[i+j]
            var b := v[i+(j+1)%3]
            var key := [a,b] if a<b else [b,a]
            if not edges.erase(key): edges[key] = true
    var result := PackedVector2Array()
    for edge: Array in edges:
        for p: Vector3 in edge:
            result.append(Vector2(p.x,p.z))
    return result

static func _gap2(p: Vector2, a: Vector2, b: Vector2) -> float:
    return p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,b))

# The radius is that of a horizontal disk in root space. Consecutive
# triangles usually belong to the same grain. Skip a whole block only
# when its bounding box cannot improve the current nearest distance.
const BLOCK := 3*24
static func _measure(life: Array, faces: PackedVector3Array, slot: Dictionary,
        lip: PackedVector3Array, rock: Batch) -> Array:
    var rim := PackedVector2Array()
    for v in lip: rim.append(Vector2(v.x,v.z))
    var shelves := PackedVector2Array()
    var center := Vector2(slot.pos.x,slot.pos.z)
    var projected := PackedVector2Array()
    var boxes: Array[Rect2] = []
    for start in range(0,faces.size(),BLOCK):
        var box := Rect2(Vector2(faces[start].x,faces[start].z),Vector2.ZERO)
        for i in range(start,mini(start+BLOCK,faces.size())):
            var q := Vector2(faces[i].x,faces[i].z)
            projected.append(q)
            box = box.expand(q)
        boxes.append(box)
    # Cache nearby blocks for points sharing a square. Beyond 0.25 units the
    # largest requested disk (coral, 0.21) already fits with room to spare.
    var nearby := {}
    var ledges := {}
    var spots := []
    for row: Array in life:
        var p := Vector2(row[0].x,row[0].z)
        var gap: float = p.distance_to(center)-slot.size
        if gap <= 0.0: continue
        var best := minf(0.0625,gap*gap)
        for i in rim.size():
            best = minf(best,_gap2(p,rim[i-1],rim[i]))
        var cell := (p*4.0).floor()
        if not Geometry2D.is_point_in_polygon(p,rim):
            if shelves.is_empty():
                shelves = _shelves(rock)
                for i in range(0,shelves.size(),2):
                    var a := shelves[i]*4.0
                    var b := shelves[i+1]*4.0
                    var lo := a.min(b).floor()
                    var hi := a.max(b).floor()
                    for x in range(int(lo.x)-1,int(hi.x)+2):
                        for z in range(int(lo.y)-1,int(hi.y)+2):
                            var tile := Vector2(x,z)
                            if not ledges.has(tile): ledges[tile] = []
                            ledges[tile].append(i)
            for i: int in ledges.get(cell,[]):
                best = minf(best,_gap2(p,shelves[i],shelves[i+1]))
        if not nearby.has(cell):
            var candidates := PackedInt32Array()
            var region := Rect2(cell*0.25,Vector2.ONE*0.25).grow(0.25)
            for k in boxes.size():
                if boxes[k].intersects(region,true): candidates.append(k)
            nearby[cell] = candidates
        for j: int in nearby[cell]:
            var box := boxes[j]
            if p.distance_squared_to(p.clamp(box.position,box.end)) >= best: continue
            var start := j*BLOCK
            for i in range(start,mini(start+BLOCK,projected.size()),3):
                var a := projected[i]
                var b := projected[i+1]
                var c := projected[i+2]
                if Geometry2D.point_is_inside_triangle(p,a,b,c):
                    best = 0.0
                    break
                best = minf(best,_gap2(p,a,b))
                best = minf(best,_gap2(p,b,c))
                best = minf(best,_gap2(p,c,a))
            if best <= 0.0: break
        if best > 0.0: spots.append([row[0],row[1],sqrt(best)])
    return spots

# Sparse sites are reserved before the scatter. Check both pools against
# the final grains, silver wires and young crystals before publishing.
static func publish_life(root: Node3D, life: Array, area: Array, glass: Batch, carpets: Array,
        lip: PackedVector3Array, rock: Batch, samples := 540) -> void:
    if Survey.enabled or Survey.crowns:
        var parts := [rock.positions]
        for coat: Batch in carpets:
            if not coat.positions.is_empty(): parts.append(coat.positions)
        Survey.publish(root,glass.positions,parts)
        if Survey.crowns:
            var rim := PackedVector2Array()
            for v in lip: rim.append(Vector2(v.x,v.z))
            root.set_meta("life_field",{rim=rim,boxes=[],keys_by_part={0:glass.coords}})
    if Survey.ground:
        var top := TriangleMesh.new()
        top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*rock.positions)
        root.set_meta("life_top",[top,32.0])
    var faces := glass.positions.duplicate()
    for coat: Batch in carpets:
        faces.append_array(coat.positions)
    var cover := TriangleMesh.new()
    cover.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*32.0)*faces)
    var bare := func(row: Array) -> bool:
        var p: Vector3 = row[0]*32.0
        return cover.intersect_segment(p-Vector3.UP*0.16,p+Vector3.UP*128.0).is_empty()
    var sparse := life.filter(bare)
    var floor_points := area.filter(bare)
    # The survey follows the rock rings. Sample across the whole sequence
    # so the outer edge is still represented when the pool is large.
    var count := mini(samples,floor_points.size())
    var dense := []
    for i in count:
        dense.append(floor_points[floori((i+0.5)*floor_points.size()/count)])
    var measure_area := Survey.crowns or Survey.ground or root.has_meta("survey_growth")
    var points := sparse.duplicate()
    if measure_area: points.append_array(dense)
    var measured := _measure(points,faces,root.get_meta("companion_slot"),lip,rock)
    if measure_area:
        # Some blocked points vanish. Split by identity of the sparse sites,
        # which may also occur among the dense samples.
        var reserved := {}
        for row: Array in sparse: reserved[row[0]] = true
        sparse = []
        dense = []
        for row: Array in measured:
            if reserved.erase(row[0]): sparse.append(row)
            else: dense.append(row)
    else:
        sparse = measured
    root.set_meta("life_spots",sparse)
    root.set_meta("life_area",dense)

static func material(centers: PackedVector4Array, tint: Vector3,
        druzy: Dictionary, silver: Dictionary) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/common/grains.gdshader")
    var cores := centers.duplicate()
    cores.resize(10)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("reflected_glass",tint)
    mat.set_shader_parameter("quartz_tint",druzy.tint)
    mat.set_shader_parameter("quartz_bounce",druzy.bounce)
    mat.set_shader_parameter("silver_shine",silver.shine)
    mat.set_shader_parameter("silver_bounce",silver.bounce)
    return mat
