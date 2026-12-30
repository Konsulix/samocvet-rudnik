## Physical half spaces and the corresponding optical description.
## In local coordinates each crystal is constrained by six pairs of
## opposite planes and two accidental, independent cleavage surfaces.
extends RefCounted

const Plan = preload("res://scripts/astra/rhodo_plan.gd")
const Facets = preload("res://scripts/astra/common/facets.gd")
const Dendrite = preload("res://scripts/astra/common/dendrite.gd")
const Iris = preload("res://scripts/astra/common/iris_veil.gd")
const Hull = preload("res://scripts/astra/rhodo_hull.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const LIMIT := 64
const ASSETS := "res://assets/astra/rhodo_"
var glass := Batch.new()
var rng := RandomNumberGenerator.new()
var growth_faces: Array[Facets] = []
var coat := false
var planes := PackedVector4Array()
var sites := PackedVector4Array()
var spins := PackedVector4Array()
var anchors := PackedVector3Array()
var normals := PackedVector3Array()
var shade := 0.0
var wear := 0.0
var damage := 0
var density := 1.0
var record := Plan.Record.NONE
var inclusion_center := Vector3.ZERO
var window := Basis.IDENTITY
var span := Vector2.ONE
var inclusion_seed := 0
var record_point := Vector3.ZERO
var record_normal := Vector3.UP

func start(number: int, manganese: float) -> void:
    inclusion_seed = number
    rng.seed = number
    shade = manganese
    wear = rng.randf_range(0.18,0.82)
    density = rng.randf_range(0.87,1.14)

# The displayed face is a rhombus in local XY. The third edge leans
# into the acute corner. Off-axis truncations share its reciprocal frame.
func rhomb(skew: float, aspect: Vector3) -> RefCounted:
    var h := Hull.new()
    var lattice := Basis(Vector3(1,skew,0).normalized()*aspect.x,
            Vector3(skew,1,0).normalized()*aspect.y,Vector3(0.243,0.243,1).normalized()*aspect.z)
    var g := lattice.inverse().transposed()
    h.pair(g.x)
    h.pair(g.y)
    h.pair(g.z)
    h.pair((g.x-g.y)/rng.randf_range(1.81,1.99))
    h.pair((g.x-g.z)/rng.randf_range(1.82,1.99))
    h.pair((g.y-g.z)/rng.randf_range(1.80,1.99))
    return h

# Alternating steeper and shallower ridges give each tooth a zigzag
# girdle. All twelve faces run into two distinct termination points.
func tooth(height: float, girth: float, skew: float) -> RefCounted:
    var h := Hull.new()
    for i in 3:
        for sign_v in [-1.0,1.0]:
            var a: float = i*TAU/3.0+sign_v*skew
            h.pair(Vector3(cos(a),1.0/height,sin(a)/girth))
    return h

func add(hull: RefCounted, center: Vector3, orient: Basis, size: float, key := 0.0) -> int:
    var i := sites.size()
    assert(i<LIMIT)
    var spin := orient.get_rotation_quaternion()
    var weather := clampf(wear+rng.randf_range(-0.15,0.20),0.03,1.0)
    weather = minf(1.0,weather+0.095*damage)
    var seed_value := rng.randf_range(0.1,0.94)
    var variation := Color(seed_value,weather,key,rng.randf())
    var edge := rng.randf_range(0.008,0.021)*(1.12+0.59*weather)
    if hull.corners.is_empty(): hull.intersect()
    var length_max := 0.0
    var best_normal := Vector3.ZERO
    var best_score := -INF
    var target := Vector3.ZERO
    var front := 0
    for k in 6:
        var cut: Plane = hull.cuts[k*2]
        var dir := cut.normal/cut.d
        planes.append(Vector4(dir.x,dir.y,dir.z,0.0))
    for p: Vector3 in hull.corners: length_max = maxf(length_max,p.length())
    for k in 2:
        # Prefer chipping prominent upper points. A nearly perfect
        # specimen has vestigial breaks in place of large scars.
        var v := Vector3(rng.randf_range(-1,1),rng.randf_range(-0.63,1.0),rng.randf_range(-0.39,1.0))
        # Reuse the two planes rather than drawing new random numbers.
        # The blow always lands above the attachment to the matrix.
        v.y = 0.84+0.31*v.y
        v.z = 0.51+0.48*v.z
        v = (orient.transposed()*v).normalized()
        var how := rng.randf_range(0.017,0.267)*weather
        if rng.randf()<0.18: how *= 0.13
        var loss: float = [0.0,0.104,0.39,0.785][damage]
        how = minf(0.91,how+loss*(1.0 if k==0 else 0.55)*(1.0 if i==0 else 0.49+0.39*seed_value))
        var distance: float = hull.support(v)*(1.0-how)
        hull.cut(v,distance)
        planes.append(Vector4(v.x,v.y,v.z,distance))
    hull.intersect(edge)
    for k in hull.faces.size():
        var poly: PackedVector3Array = hull.faces[k]
        if poly.size()<3: continue
        var normal: Vector3 = orient*hull.cuts[k].normal
        var mid := Vector3.ZERO
        var area := Vector3.ZERO
        for j in poly.size():
            mid += poly[j]
            area += poly[j].cross(poly[j-1])
        mid /= poly.size()
        var facing := maxf(0.0,0.976*normal.z+0.212*normal.y)
        var score := area.length()*facing*facing
        if score>best_score:
            target = center+orient*mid*size+normal*size*edge
            best_score = score
            best_normal = normal
            front = k
    if coat:
        var facet := Facets.new(center,orient,size)
        for k in hull.faces.size():
            var n: Vector3 = hull.cuts[k].normal
            var patch: PackedVector3Array = hull.faces[k]
            if patch.size()<3: continue
            facet.add(Transform3D(Basis.IDENTITY,n*edge)*patch,n)
        growth_faces.append(facet)
    var ceiling: float = hull.support(Vector3.UP)
    planes[8*i+1].w = 1.0/maxf(0.01,ceiling)
    if i==0 and record!=Plan.Record.NONE:
        var patch: PackedVector3Array = hull.faces[front]
        var face_center := orient.transposed()*(target-center)/size
        retain_record(hull,patch,front,face_center,ceiling,center,orient,size)
        var highest := target
        for p in patch:
            var at := center+orient*p*size
            if at.y>highest.y: highest = at
        if record==Plan.Record.ZONED:
            for p in patch:
                var at := center+orient*p*size
                if at.y<highest.y: highest = at
        target = target.lerp(highest,0.51)
    anchors.append(target)
    normals.append(best_normal)
    glass.frame = orient
    glass.rotation = spin
    glass.origin = center
    glass.scale = size
    glass.height = length_max
    hull.emit(glass,edge,Vector2(i,size),variation)
    sites.append(Vector4(center.x,center.y,center.z,size))
    spins.append(Vector4(-spin.x,-spin.y,-spin.z,spin.w))
    planes[8*i].w = length_max*size
    return i

# Orient the older growth in the lattice before tracing. Project the
# second callout away from the first without leaving the visible face.
func retain_record(hull: RefCounted, poly: PackedVector3Array, k: int, mid: Vector3,
        ceiling: float, base: Vector3, orient: Basis, size: float) -> void:
    var n: Vector3 = hull.cuts[k].normal
    record_normal = orient*n
    record_point = base+orient*mid*size
    if record==Plan.Record.ZONED:
        var y := ceiling*0.39
        var best := -INF
        for i in hull.faces.size():
            var patch: PackedVector3Array = hull.faces[i]
            var section := PackedVector3Array()
            for j in patch.size():
                var p := patch[j-1]
                var q := patch[j]
                if (p.y-y)*(q.y-y)>=0.0: continue
                section.append(p.lerp(q,(y-p.y)/(q.y-p.y)))
            if section.size()<2: continue
            var normal: Vector3 = orient*hull.cuts[i].normal
            var score := section[0].distance_to(section[1])*(normal.z+normal.y*0.22)
            if score>best:
                best = score
                record_normal = normal
                record_point = base+orient*section[0].lerp(section[1],0.5)*size
        return
    if record not in [Plan.Record.DENDRITE,Plan.Record.IRIS]: return
    var axis := orient.transposed()*Vector3.UP
    var u := axis.cross(n).normalized()
    var v := n.cross(u)
    window = Basis(u,v,n)*Basis.from_euler(Vector3(0.13,-0.19,0.076))
    # Centre it a little closer to the seed than the glazing. The
    # longest diagonal of the patch defines the size of the old plate.
    inclusion_center = mid*0.49
    var ext := Vector2.ZERO
    for p in poly:
        ext = ext.max(Vector2(absf((p-mid).dot(u)),absf((p-mid).dot(v))))
    span = ext.clamp(Vector2(0.74,0.81),Vector2(1.37,1.35))*1.29
    record_point = base+orient*(mid-v*span.y*0.109)*size

func finish(root: Node3D, bed: RefCounted, atlas: Texture2D) -> void:
    if sites.is_empty(): return
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/astra/rhodochrosite.gdshader")
    bed.bind(mat,atlas)
    mat.set_shader_parameter("mist",preload(ASSETS+"mist.png"))
    mat.set_shader_parameter("skin",preload(ASSETS+"skin.png"))
    mat.set_shader_parameter("site_count",sites.size())
    planes.resize(8*LIMIT)
    sites.resize(LIMIT)
    spins.resize(LIMIT)
    mat.set_shader_parameter("planes",planes)
    mat.set_shader_parameter("sites",sites)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("record_kind",int(record))
    mat.set_shader_parameter("free_crystal",bed.ore.positions.is_empty())
    mat.set_shader_parameter("irid_area",root.get_meta("irid_area",0.0))
    if record in [Plan.Record.DENDRITE,Plan.Record.IRIS]:
        mat.set_shader_parameter("inclusion_center",inclusion_center)
        mat.set_shader_parameter("window_axes",window)
        mat.set_shader_parameter("window_span",span)
        if record==Plan.Record.DENDRITE:
            Dendrite.bind(mat,inclusion_seed,{
                tones=[Dendrite.Tone.MANGANESE,Dendrite.Tone.BLACK,Dendrite.Tone.MANGANESE],
                habits=[Dendrite.Habit.PLUME,Dendrite.Habit.FRACTURE,Dendrite.Habit.LACE,Dendrite.Habit.CORAL],
                scale=Vector2(span.x*1.36,0.986)})
        else:
            Iris.bind(mat,&"veil_clouds",&"veil_scratches")
    mat.set_shader_parameter("grade",shade)
    mat.set_shader_parameter("density",density)
    glass.finish(root,"Carbonate",mat,"crystal")
