## Native sulphur. All random streams and mesh data are local to a build.
extends RefCounted

const TITLE := "Sulphur"
const Late := preload("res://scripts/astra/sulphur_late.gd")
const Sites := preload("res://scripts/astra/sulphur_sites.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")
const Seeds := preload("res://scripts/astra/sulphur_seeds.gd")
const Guest := preload("res://scripts/astra/sulphur_guest.gd")
const Melt := preload("res://scripts/astra/sulphur_melt.gd")

var brass := Batch.new()
var glass_material := ShaderMaterial.new()
var growth: Growth
var cap: Growth
var joint: Transform3D
var melt: Melt
var upper: RefCounted
var seeds := Seeds.new()
var guest := Guest.new()
var late := Late.new()

static func build(seed_v: int, opts := {}) -> Node3D:
    return new()._make(seed_v,opts)

static func genes(seed_v: int) -> Dictionary:
    return Growth.new(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Growth.rock_share(seed_v)

func _make(seed_v: int, opts := {}) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    growth = Growth.new(seed_v,clampi(int(opts.get("integ",100)),0,100))
    if growth.form!=Growth.Form.FLOATER and Sites.Survey.prefetch.is_valid():
        Sites.Survey.prefetch.call(seed_v)
    growth.grow()
    if growth.bed:
        seeds.make(growth,root)
        if growth.guest!=Growth.Guest.NONE:
            guest.grow(growth)
        growth.bed.finish_map()
        guest.finish(root)
    else:
        Growth.Floater.publish(root)
    if growth.form==Growth.Form.DUCTILE:
        melt = Melt.new()
        melt.build(growth,root)
    if growth.form==Growth.Form.POISE:
        cap = Growth.new(seed_v ^ 0x746970)
        joint = cap.counterweight(growth)
        _glass(root,cap.hero,joint)
        _invert(root)
    else:
        _glass(root)
    _seat_pins()
    if melt: growth.anchors["sulphur_ductile"] = [melt.pin]
    root.set_meta("rock_share",growth.share)
    root.set_meta("palette",Growth.SHADES[growth.shade])
    root.set_meta("astra_palette",Growth.PALETTE[growth.shade])
    root.set_meta("composition",Growth.ID[growth.form])
    _weigh(root)
    Sites.new().publish(root,self,late.coat.positions)
    if growth.badges.has("sprout"): late.sprout(root,growth)
    root.set_meta("astra_genes",growth.badges)
    root.set_meta("grown",growth.anchors)
    root.set_meta("glow",growth.glow)
    return root

# Astra uses calibration factors separately from the volume in model
# units. Include both partners of Poise and the closed, indexed melt.
func _weigh(root: Node3D) -> void:
    var rock := growth.bed.batch.volume() if growth.bed else 0.0
    var units := brass.volume()+seeds.young.volume()
    if cap:
        rock += cap.bed.batch.volume()
        units += upper.brass.volume()+upper.seeds.young.volume()
    if melt:
        var six := 0.0
        var ix := melt.indices
        var p := melt.points
        for i in range(0,ix.size(),3):
            six += p[ix[i]].dot(p[ix[i+1]].cross(p[ix[i+2]]))
        units += absf(six)/6.0
    var box := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var bounds: AABB = part.transform*part.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
    root.set_meta("mass",{rock=rock*1.47,min=units*2.07,span=box.get_longest_axis_size(),units=units})

# Local coordinates are shared by the mesh, its optical hull, its host
# profile and the contact shadows. Turn these together at the very end.
func _invert(root: Node3D) -> void:
    upper = new()
    upper.growth = cap
    cap.badges.clear()
    var first := root.get_child_count()
    upper.seeds.make(cap,root)
    cap.bed.finish_map()
    var film := Rainbow.new() if growth.badges.has("irid") else null
    upper._glass(root,growth.hero,joint.inverse(),film,growth.order_seed)
    if film:
        # One display value for the two druses. Coat the upper one in
        # its own axes, but weight the two masks by actual face area.
        var a := _area(brass.positions)
        var b := _area(upper.brass.positions)
        film.area = (root.get_meta("irid_area")*a+film.area*b)/(a+b)
        growth.badges.irid = film.label()
        root.set_meta("irid_area",film.area)
        glass_material.set_shader_parameter("irid_area",film.area)
        upper.glass_material.set_shader_parameter("irid_area",film.area)
        if film.area>=0.9999: upper.seeds.mat.set_shader_parameter("irid_area",1.0)
    for i in range(first,root.get_child_count()):
        var part := root.get_child(i) as MeshInstance3D
        part.transform = joint
        if part.has_meta("base"):
            var mat := part.mesh.surface_get_material(0) as ShaderMaterial
            mat.set_shader_parameter("overhang",true)

static func _area(p: PackedVector3Array) -> float:
    var area := 0.0
    for i in range(0,p.size(),3):
        area += (p[i+1]-p[i]).cross(p[i+2]-p[i]).length()
    return area*0.5

# Keep the callout inside a coated face instead of a shared corner.
# A small inward displacement also avoids hitting the seam of a fan.
func _film_pin(film: Rainbow) -> Array:
    var view := Vector3(0,0.2,1.0).normalized()
    var best := -INF
    var pin := film.pin
    for i in range(0,brass.positions.size(),3):
        if film.area<0.9999 and brass.film[i].y<=0.0: continue
        if brass.tints[i].b>0.8: continue
        var n := brass.normals[i]
        var facing := n.dot(view)
        if facing<0.12: continue
        var a := brass.positions[i]
        var b := brass.positions[i+1]
        var c := brass.positions[i+2]
        var p := a*0.68+(b+c)*0.16
        var area := (b-a).cross(c-a).length()
        var grade := area*facing*(0.1+growth._space(p))
        if grade<=best or not growth._exposed(p): continue
        pin = [p,n]
        best = grade
    return pin

func _seat_pins() -> void:
    # The envelope used to choose a label precedes the raised facets
    # and the open hopper. Seat its projection on the visible triangle.
    var view := Vector3(0,0.2,1).normalized()
    for key in growth.anchors:
        if key in ["sulphur_celestine","sulphur_aragonite","druzy"]: continue
        var pin: Array = growth.anchors[key][0]
        var p: Vector3 = pin[0]
        var src := p+view*3.0
        var nearest := 4.0
        for i in range(0,brass.positions.size(),3):
            var n := brass.normals[i]
            var at = Geometry3D.ray_intersects_triangle(src,-view,brass.positions[i],
                    brass.positions[i+1],brass.positions[i+2])
            if at==null: continue
            var t := src.distance_to(at)
            if t<nearest:
                nearest = t
                pin[0] = at
                pin[1] = n if n.dot(view)>0.0 else -n

# Keep a short list of crystals subtending a large angle at each
# neighbour. Indexing the optical data avoids a second drawing pass.
func _neighbours(gem: Habit) -> Vector4:
    var metric: Array[float] = []
    var ids := Vector4(-1,-1,-1,-1)
    for other in growth.crystals:
        var denominator := other.at.distance_squared_to(gem.at)+gem.radius*gem.radius*0.18
        metric.append(0.0 if other==gem else other.radius*other.radius/(0.0001+denominator))
    for j in 4:
        var i := metric.find(metric.max())
        if i<0 or metric[i]<0.001: break
        ids[j] = i
        metric[i] = 0.0
    return ids

func _glass(root: Node3D, opposite: Habit = null, relative := Transform3D.IDENTITY,
        top_film: Rainbow = null, top_film_seed := 0, on_bone := false) -> void:
    var crystals := growth.crystals
    var bed := growth.bed
    var mat := glass_material
    mat.shader = load("res://shaders/astra/sulphur.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/sulphur_fields.png"))
    var habit := PackedVector4Array()
    var trims := PackedVector4Array()
    var traits := PackedVector4Array()
    var scars := PackedVector3Array()
    var centers := PackedVector4Array()
    var axes := PackedVector4Array()
    var neighbours := PackedVector4Array()
    var path := PackedVector4Array()
    for i in crystals.size():
        var gem := crystals[i]
        gem.emit(brass,i,gem.radius>0.124)
        habit.append(gem.main)
        trims.append(gem.stops)
        traits.append(Vector4(gem.honey,gem.haze,growth.cut_rng.randf(),growth.intensity(gem)))
        centers.append(Vector4(gem.at.x,gem.at.y,gem.at.z,gem.radius))
        var inv := gem.frame.get_rotation_quaternion().inverse()
        axes.append(Vector4(inv.x,inv.y,inv.z,inv.w))
        neighbours.append(_neighbours(gem))
        path.append(growth.path_frame(i))
        for j in 3:
            var k := gem.plane_count+j
            scars.append(gem.cuts[k] if k<gem.cuts.size() else Vector3.ZERO)
    if opposite:
        # A ray leaving the pole can enter its opposite number. Bring
        # that crystal's optical envelope into this outcrop's frame.
        var at := relative*opposite.at
        var inv := (relative.basis*opposite.frame).get_rotation_quaternion().inverse()
        var peers := neighbours[0]
        peers.w = centers.size()
        neighbours[0] = peers
        centers.append(Vector4(at.x,at.y,at.z,opposite.radius))
        axes.append(Vector4(inv.x,inv.y,inv.z,inv.w))
        habit.append(opposite.main)
        trims.append(opposite.stops)
        traits.append(Vector4(opposite.honey,opposite.haze,0,0))
    mat.set_shader_parameter("habit",habit)
    mat.set_shader_parameter("trims",trims)
    mat.set_shader_parameter("inclusions",traits)
    mat.set_shader_parameter("scars",scars)
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("neighbours",neighbours)
    mat.set_shader_parameter("path_frame",path)
    mat.set_shader_parameter("cycle",growth.hero.phase*TAU)
    mat.set_shader_parameter("suspended",growth.form==Growth.Form.STILLFALL)
    mat.set_shader_parameter("aperture",growth.hero.aperture)
    mat.set_shader_parameter("terrace_widths",growth.hero.widths)
    mat.set_shader_parameter("terrace_floors",growth.hero.floors)
    mat.set_shader_parameter("pit_drift",growth.hero.drift)
    if melt: melt.bind(mat)
    if on_bone:
        mat.set_shader_parameter("on_bone",true)
    elif bed:
        bed.bind(mat)
        bed.finish(root,centers)
    else:
        mat.set_shader_parameter("free_growth",true)
    if growth.interior==Growth.Interior.IRIS:
        Growth.Iris.bind(mat,"iris_cloud","iris_detail")
        mat.set_shader_parameter("iris_radius",growth.hero.radius*0.72)
    if top_film:
        top_film.coat(top_film_seed,brass,Growth.FILM_CHANCE,Growth.FULL_FILM)
    if growth.badges.has("irid"):
        var film := Rainbow.new()
        film.coat(growth.order_seed,brass,Growth.FILM_CHANCE,Growth.FULL_FILM)
        mat.set_shader_parameter("irid_area",film.area)
        root.set_meta("irid_area",film.area)
        growth.badges.irid = film.label()
        if film.area>=0.9999: seeds.mat.set_shader_parameter("irid_area",1.0)
        growth.mark("irid",_film_pin(film))
    brass.finish(root,"Sulphur",mat,"crystal")
    if growth.badges.has("druzy"): late.coat_faces(root,growth,centers)
