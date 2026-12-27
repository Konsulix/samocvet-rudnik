## Heavy spar. Only immutable resources are shared by card workers.
extends RefCounted

const TITLE := "Barite"
const Plan := preload("res://scripts/astra/barite_plan.gd")
const Habit := preload("res://scripts/astra/barite_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/barite_bed.gd")
const Growth := preload("res://scripts/astra/barite_growth.gd")
const Pins := preload("res://scripts/astra/barite_pins.gd")
const Guest := preload("res://scripts/astra/barite_guest.gd")
const SATIN := preload("res://assets/astra/barite_satin.png")
const SEAMS := preload("res://assets/astra/barite_seams.png")
const NEIGHBORS := 12
static var _glass: Shader = load("res://shaders/astra/barite.gdshader")


static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges


static func build(seed_v: int) -> Node3D:
    var plan := Plan.new(seed_v)
    var group := Habit.new(plan)
    var root := Node3D.new()
    root.name = TITLE
    var bed := Batch.new()
    var spar := Batch.new()
    var rock: Bed
    if plan.form not in [Plan.Form.ROSE,Plan.Form.QUILL]:
        rock = Bed.new(plan)
        if plan.form not in [Plan.Form.ANTIPODES,Plan.Form.LOOM]:
            rock.seat(group)
    var overgrowth := Growth.new(group)
    overgrowth.lamellae()
    if rock and plan.form != Plan.Form.ANTIPODES:
        overgrowth.teeth(rock)
    var mat := _material(group,spar)
    if rock:
        rock.attach(root,mat,spar.positions)
        bed = rock.batch
    spar.finish(root,"Tablets",mat,"crystal")
    var guest: Guest
    if rock and plan.guest!=Plan.Guest.NONE:
        guest = Guest.new(plan,rock)
        guest.attach(root,mat,group.grown,SATIN)
    Pins.fit(group.grown,spar.positions,rock,guest)
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",group.grown)
    root.set_meta("glow",plan.glow)
    root.set_meta("composition",Plan.HABITS[plan.form])
    # Discount the intersecting roots before applying the specific gravity.
    spar.set_mass(root,bed,0.97 if plan.form == Plan.Form.ROSE else 1.26,4.48)
    if guest:
        var mass: Dictionary = root.get_meta("mass")
        var volume := guest.batch.volume()
        mass.min += volume
        mass.units += volume*(6.9 if guest.red else 4.2)
    return root


static func _material(group: Habit, spar: Batch) -> ShaderMaterial:
    var plan := group.plan
    var data := Image.create(8,group.plates.size(),false,Image.FORMAT_RGBAF)
    var pivots := PackedVector4Array()
    var spins := PackedVector4Array()
    var bounds := PackedVector4Array()
    var profiles := PackedVector4Array()
    var folds := PackedVector4Array()
    folds.resize(3)
    var knots := PackedVector4Array()
    knots.resize(24)
    pivots.resize(NEIGHBORS)
    spins.resize(NEIGHBORS)
    bounds.resize(NEIGHBORS)
    profiles.resize(NEIGHBORS)
    for i in group.plates.size():
        var p := group.plates[i]
        p.record(data,i)
        p.emit(spar,i)
        if i < 3:
            folds[i] = p.bend
            for j in p.links.size():
                knots[int(p.bend.w)+j] = p.links[j]
        if i < NEIGHBORS:
            var q := p.axes.get_rotation_quaternion().inverse()
            pivots[i] = Vector4(p.center.x,p.center.y,p.center.z,p.phase)
            spins[i] = Vector4(q.x,q.y,q.z,q.w)
            bounds[i] = Vector4(p.half.x,p.half.y,p.half.z,p.tint)
            profiles[i] = Vector4(p.slope.x,p.slope.y,(p.cuts.x+p.cuts.z)*0.5,(p.cuts.y+p.cuts.w)*0.5)
    var mat := ShaderMaterial.new()
    mat.shader = _glass
    mat.set_shader_parameter("shape_map",ImageTexture.create_from_image(data))
    mat.set_shader_parameter("folds",folds)
    mat.set_shader_parameter("knots",knots)
    mat.set_shader_parameter("loom",plan.form == Plan.Form.LOOM)
    mat.set_shader_parameter("satin",SATIN)
    mat.set_shader_parameter("seams",SEAMS)
    mat.set_shader_parameter("pivots",pivots)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("bounds",bounds)
    mat.set_shader_parameter("profiles",profiles)
    mat.set_shader_parameter("nearby",mini(NEIGHBORS,group.plates.size()))
    mat.set_shader_parameter("dye",plan.dye)
    mat.set_shader_parameter("other_dye",plan.other)
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("layer_kind",plan.zone)
    if plan.form == Plan.Form.QUILL:
        mat.set_shader_parameter("vanes",load("res://assets/astra/barite_vanes.png"))
        mat.set_shader_parameter("plume",plan.quill)
    return mat
