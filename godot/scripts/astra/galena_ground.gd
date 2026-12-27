## CPU survey shared by the game's plants, animal perches and the
## living druse. The upward rays land on the rendered stone itself.
extends RefCounted

const Survey := preload("res://scripts/astra/life_survey.gd")
const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Bed := preload("res://scripts/astra/galena_bed.gd")
const SCALE := 48.
const SIDE := Survey.Mask.SIDE/2

# A disk of this radius is inside the open column. The chessboard
# distance is a lower bound for Euclidean clearance. Subtract the radius
# of the obstructed square so even a corner crossing is counted.
static func _distance(steps: PackedInt32Array) -> void:
    for j in range(1,SIDE-1):
        for i in range(j*SIDE+1,(j+1)*SIDE-1):
            if steps[i]:
                steps[i] = 1+mini(mini(steps[i-1],steps[i-SIDE]),mini(steps[i-SIDE-1],steps[i-SIDE+1]))
    for j in range(SIDE-2,0,-1):
        for i in range((j+1)*SIDE-2,j*SIDE,-1):
            if steps[i]:
                var back := mini(mini(steps[i+1],steps[i+SIDE]),mini(steps[i+SIDE-1],steps[i+SIDE+1]))
                steps[i] = mini(steps[i],back+1)

static func publish(root: Node3D, ore: Surface, bed: Bed, parts: Array, living: bool) -> Array:
    root.set_meta("companion_slot",{})
    var faces: PackedVector3Array = parts[0]
    var top := TriangleMesh.new()
    top.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*SCALE)*parts[1])
    var keys := PackedVector2Array()
    keys.resize(faces.size())
    for i in range(0,keys.size(),3):
        var id := Vector2(ore.along[4*ore.indices[i]+3],0.)
        keys[i] = id
        keys[i+1] = id
        keys[i+2] = id
    # Keep one footprint per parent. A single hull around the whole
    # specimen would hide all the coves between adjacent crystals.
    var data := {rim=PackedVector2Array(),boxes=[],keys_by_part={0:keys},shelves=true}
    root.set_meta("life_field",data)
    root.set_meta("life_geometry",parts)
    var field := Survey.Field.new()
    field.collect(root)
    var span := maxf(bed.dims.x,bed.dims.z)*2.
    var mask := Survey.Mask.new(field,bed.center,span)
    var width := 2./mask.scale_v
    var steps := PackedInt32Array()
    steps.resize(SIDE*SIDE)
    # A growing crystal needs a solid foot. Its upper cubes may overhang
    # a lip as long as their whole projection stays clear of other solids.
    var overhead := PackedInt32Array()
    if living: overhead.resize(SIDE*SIDE)
    var candidates := []
    for z in range(1,SIDE-1):
        for x in range(1,SIDE-1):
            var p := mask.origin+Vector2(x+.5,z+.5)*width
            var k := 2*(z*Survey.Mask.SIDE+x)
            if mask.occupied[k] or mask.occupied[k+1] or mask.occupied[k+Survey.Mask.SIDE] or mask.occupied[k+Survey.Mask.SIDE+1]:
                continue
            if living: overhead[z*SIDE+x] = SIDE
            var hit := top.intersect_ray(Vector3(p.x,2.,p.y)*SCALE,Vector3.DOWN)
            if hit.is_empty() or hit.normal.y<.41: continue
            var index := z*SIDE+x
            steps[index] = SIDE
            if hit.normal.y>=.58:
                candidates.append([hit.position/SCALE,hit.normal,index])
    _distance(steps)
    if living: _distance(overhead)
    var nursery := []
    var area := []
    var count := mini(570,candidates.size())
    for i in count:
        var row: Array = candidates[floori((i+.5)*candidates.size()/count)]
        var radius := width*(steps[row[2]]-.712)
        area.append([row[0],row[1],radius])
        if living and row[1].y>.68 and (radius>width*.55 or row[1].y>.92):
            var up := (row[1] as Vector3).lerp(Vector3.UP,.76).normalized()
            nursery.append([row[0],up,width*(overhead[row[2]]-.712)])
    var order := area.duplicate()
    order.sort_custom(func(a: Array,b: Array) -> bool:
        return a[2]*(1.+.27*a[0].z)>b[2]*(1.+.27*b[0].z))
    var sparse := []
    for row: Array in order:
        var free := true
        for other: Array in sparse:
            if row[0].distance_squared_to(other[0])<.0096:
                free = false
                break
        if free: sparse.append(row)
        if sparse.size()==48: break
    root.set_meta("life_spots",sparse)
    root.set_meta("life_area",area)
    if Survey.ground: root.set_meta("life_top",[top,SCALE])
    if Survey.crowns: root.set_meta("life_field",data)
    root.remove_meta("life_geometry")
    Survey.publish(root,faces,parts.slice(1))
    return nursery if not nursery.is_empty() else area
