## Heavy spar. Only immutable resources are shared by card workers.
extends RefCounted

const TITLE := "Barite"
const Plan := preload("res://scripts/astra/barite_plan.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Growth := preload("res://scripts/astra/barite_growth.gd")
const Pins := preload("res://scripts/astra/barite_pins.gd")
const Coats := preload("res://scripts/astra/barite_coats.gd")
const Sites := preload("res://scripts/astra/barite_sites.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Veins := preload("res://scripts/astra/barite_veins.gd")
const Guest := preload("res://scripts/astra/barite_guest.gd")
const SATIN := preload("res://assets/astra/barite_satin.png")
const SEAMS := preload("res://assets/astra/barite_seams.png")
const NEIGHBORS := 12
const MAX_TABLES := 48
static var _glass: Shader = load("res://shaders/astra/barite.gdshader")


static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges


static func rock_share(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).share


static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var plan := Plan.new(seed_v)
    var group := Habit.new(plan)
    var root := Node3D.new()
    root.name = TITLE
    var bed := Batch.new()
    var spar := Batch.new()
    var rock: Bed
    if plan.share.kind!="none":
        rock = Bed.new(plan)
        if plan.form!=Plan.Form.ANTIPODES:
            rock.seat(group)
    var overgrowth := Growth.new(group)
    overgrowth.lamellae()
    if rock and plan.form != Plan.Form.ANTIPODES:
        overgrowth.teeth(rock)
    var coat := Coats.new(group)
    var integ := clampi(int(opts.get("integ",100)),0,100)
    var scale_bounds := AABB()
    if integ<88:
        scale_bounds = _intact_bounds(group)
        group.damage(1 if integ>=70 else (2 if integ>=50 else 3))
    var mat := _material(group,spar)
    mat.set_shader_parameter("damaged",integ<88)
    if rock:
        rock.attach(root,mat,spar.positions)
        bed = rock.batch
    if plan.badges.has("irid"):
        var film := _film(spar,plan.sd)
        mat.set_shader_parameter("irid_area",film.area)
        root.set_meta("irid_area",film.area)
        group.grown["irid"] = [film.pin]
    spar.finish(root,"Tablets",mat,"crystal")
    var guest: Guest
    if rock and plan.guest!=Plan.Guest.NONE:
        guest = Guest.new(plan,rock)
        guest.attach(root,mat,group.grown,SATIN)
    if plan.badges.has("druzy"):
        coat.dust(root,group,rock,spar)
    Pins.fit(group,spar.positions,rock,guest,coat)
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",group.grown)
    root.set_meta("glow",plan.glow)
    root.set_meta("composition",Plan.HABITS[plan.form])
    root.set_meta("palette",Plan.COLORS[plan.color])
    root.set_meta("astra_palette",Plan.LABELS[Plan.COLORS[plan.color]])
    root.set_meta("rock_share",plan.share)
    _weigh(root,spar,bed,scale_bounds)
    Sites.publish(root,spar,rock,coat.grains,guest.batch if guest else null)
    if plan.badges.has("sprout"):
        coat.bloom(root,group)
        Sites.cover_buds(root,rock)
        Pins.socket(root,group,rock)
    return root


# The card uses span to convert to a physical scale. Retain the original
# envelope of breakable plates so a severed tip cannot enlarge the rest.
static func _intact_bounds(group: Habit) -> AABB:
    var box := AABB(group.plates[0].center,Vector3.ZERO)
    for p in group.plates:
        if p.role==2.0 or p.half.y<0.145: continue
        for face in p.outline.faces:
            for v in face.loop:
                box = box.expand(p.center+p.axes*v)
    return box


# Signed tetrahedra on the actual cut shells. The card expects the
# unscaled crystal volume in units, and the density-weighted value in min.
static func _weigh(root: Node3D, spar: Batch, bed: Batch, bounds := AABB()) -> void:
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.transform*part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var volume := spar.volume()
    root.set_meta("mass",{"rock":bed.volume()*1.47, "min":volume*4.48,
        "units":volume, "span":bounds.get_longest_axis_size()})


# Rainbow indexes by face normal and id, with the low bit marking a
# bevel. Give it a temporary view, keeping wear and roles intact.
static func _film(spar: Batch, sd: int) -> Rainbow:
    var view := Batch.new()
    view.positions = spar.positions
    view.normals = spar.normals
    view.coords.resize(spar.positions.size())
    for i in range(0,spar.positions.size(),3):
        var uv := spar.coords[i]
        var eligible := uv.x==0.0 and uv.y!=2.0
        view.coords[i] = Vector2(2.0*spar.optical[i*4+3]+float(not eligible),0)
    var film := Rainbow.new()
    film.coat(sd,view,1.0,0.036,true)
    spar.film = view.film
    return film


# The visible surface of a petal is closer to its tip than to the
# intergrown roots. Rank its neighbours there as well as at the centre.
# Four six-bit indices per RGB channel use exactly 24 mantissa bits.
static func _neighbours(group: Habit, id: int, n: int) -> Color:
    var source := group.plates[id]
    var tip := source.center+source.axes.y*source.half.y*0.68
    var candidates: Array[int] = []
    var rank := PackedFloat32Array()
    rank.resize(n)
    for i in n:
        if i==id: continue
        candidates.append(i)
        if n<=NEIGHBORS+1: continue
        var q := group.plates[i]
        var local := q.axes.transposed()
        var a := ((local*(source.center-q.center)).abs()-q.half).max(Vector3.ZERO)
        var b := ((local*(tip-q.center)).abs()-q.half).max(Vector3.ZERO)
        var distance := 0.39*a.length_squared()+0.61*b.length_squared()
        if q.tint!=source.tint: distance += 1.6
        rank[i] = distance-0.037*q.half.y-0.026*q.half.x
    if candidates.size()>NEIGHBORS:
        candidates.sort_custom(func(a: int,b: int) -> bool:
            return rank[a]<rank[b] or (rank[a]==rank[b] and a<b))
    var packed := Color(0,0,0,0)
    for j in mini(candidates.size(),NEIGHBORS):
        packed[j>>2] += candidates[j]<<((j&3)*6)
    return packed


static func _material(group: Habit, spar: Batch) -> ShaderMaterial:
    var plan := group.plan
    var data := Image.create(10,group.plates.size(),false,Image.FORMAT_RGBAF)
    var pivots := PackedVector4Array()
    var spins := PackedVector4Array()
    var bounds := PackedVector4Array()
    var profiles := PackedVector4Array()
    pivots.resize(MAX_TABLES)
    spins.resize(MAX_TABLES)
    bounds.resize(MAX_TABLES)
    profiles.resize(MAX_TABLES)
    var n := 0
    while n<mini(MAX_TABLES,group.plates.size()) and group.plates[n].role!=2.0:
        n += 1
    for i in group.plates.size():
        var p := group.plates[i]
        p.record(data,i)
        p.emit(spar,i)
        if p.role!=2.0:
            data.set_pixel(3,i,_neighbours(group,i,n))
        if i < n:
            var q := p.axes.get_rotation_quaternion().inverse()
            pivots[i] = Vector4(p.center.x,p.center.y,p.center.z,p.phase)
            spins[i] = Vector4(q.x,q.y,q.z,q.w)
            bounds[i] = Vector4(p.half.x,p.half.y,p.half.z,p.tint)
            profiles[i] = Vector4(p.slope.x,p.slope.y,(p.cuts.x+p.cuts.z)*0.5,(p.cuts.y+p.cuts.w)*0.5)
    var mat := ShaderMaterial.new()
    mat.shader = _glass
    mat.set_shader_parameter("shape_map",ImageTexture.create_from_image(data))
    mat.set_shader_parameter("satin",SATIN)
    mat.set_shader_parameter("seams",SEAMS)
    mat.set_shader_parameter("pivots",pivots)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("bounds",bounds)
    mat.set_shader_parameter("profiles",profiles)
    mat.set_shader_parameter("nearby",mini(NEIGHBORS,n-1))
    mat.set_shader_parameter("absorbance",plan.dye)
    mat.set_shader_parameter("other_dye",plan.other)
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("layer_kind",plan.zone)
    mat.set_shader_parameter("band",plan.band)
    if plan.badges.has("phantom"):
        mat.set_shader_parameter("buried",1)
    elif plan.badges.has("iris_veil"):
        mat.set_shader_parameter("buried",2)
        Plan.Iris.bind(mat,"iris_cloud","iris_scratches")
    if plan.form == Plan.Form.VEINS:
        mat.set_shader_parameter("vein_map",Veins.new().culture(plan.dice(0x56a722b)))
        mat.set_shader_parameter("living",true)
    return mat
