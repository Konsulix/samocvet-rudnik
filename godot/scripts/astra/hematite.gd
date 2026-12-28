## Ferric oxide. All per-find resources are local to the worker.
extends RefCounted

const TITLE := "Hematite"
const Roll := preload("res://scripts/astra/hematite_plan.gd")
const Druzy := preload("res://scripts/astra/hematite_druzy.gd")
const Ground := preload("res://scripts/astra/hematite_ground.gd")
const Sprout := preload("res://scripts/astra/hematite_sprout.gd")
const Wear := preload("res://scripts/astra/hematite_wear.gd")
const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Habit := preload("res://scripts/astra/hematite_habit.gd")
const Growth := preload("res://scripts/astra/hematite_growth.gd")
const Shadow := preload("res://scripts/astra/hematite_shadow.gd")
const Host := preload("res://scripts/astra/hematite_host.gd")
const Foot := preload("res://scripts/astra/hematite_foot.gd")
const Kidney := preload("res://scripts/astra/hematite_kidney.gd")
const Ascent := preload("res://scripts/astra/hematite_ascent.gd")
const Pulse := preload("res://scripts/astra/hematite_pulse.gd")
const Flux := preload("res://scripts/astra/hematite_field.gd")
const Mirror := preload("res://scripts/astra/hematite_false_mirror.gd")
const Spar := preload("res://scripts/astra/hematite_spar.gd")
const Sites := preload("res://scripts/astra/hematite_sites.gd")
const LIGHT := preload("res://assets/astra/hematite_light.png")
const STEPS := preload("res://assets/astra/hematite_steps.png")
static var metal := load("res://shaders/astra/hematite.gdshader") as Shader

static func genes(seed_v: int) -> Dictionary:
    return Roll.new(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Roll.new(seed_v).rock

static func bind_metal(mat: ShaderMaterial, plan: Roll, field: Shadow) -> void:
    mat.set_shader_parameter("tent",LIGHT)
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("phase",plan.phase)
    mat.set_shader_parameter("steel",plan.shade)
    if plan.peacock: mat.set_shader_parameter("irid_area",1.0)
    field.bind(mat)

static func build(seed_v: int, opts := {}) -> Node3D:
    var plan := Roll.new(seed_v)
    var wear := Wear.grade(clampi(int(opts.get("integ",100)),0,100))
    var cut := Cut.new(seed_v,plan)
    var group := Growth.new(seed_v,cut)
    var ascent: Ascent
    var pulse: Pulse
    var mirror: Mirror
    match plan.form:
        Roll.Form.HOPPER: group.main_position = Habit.new(seed_v,cut).skeleton()
        Roll.Form.FREE: group.main_position = Habit.new(seed_v,cut).free_growth()
        Roll.Form.TABLES: group.tables()
        Roll.Form.PLUME: group.plume()
        Roll.Form.KIDNEY:
            var ore := Kidney.new(seed_v,cut)
            ore.grow()
            group.main_position = ore.centre
        Roll.Form.ASCENT:
            ascent = Ascent.new(seed_v,cut)
            ascent.grow()
            group.main_position = ascent.focus
            group.bed_height = ascent.level
        Roll.Form.PULSE:
            pulse = Pulse.new(seed_v,cut)
            pulse.grow()
            group.main_position = pulse.focus
        Roll.Form.FIELD: group.bed_height = -0.48
        Roll.Form.FALSE_MIRROR:
            mirror = Mirror.new(seed_v,cut)
            mirror.grow()
            group.main_position = mirror.focus
        Roll.Form.ROSE: group.rose()
    var root := Node3D.new()
    root.name = TITLE
    var bed: Host
    var spar: Spar
    if plan.host >= 0:
        bed = Host.new(seed_v,plan,group.bed_height)
        if plan.form==Roll.Form.TABLES: group.small_tables(bed)
        if plan.form==Roll.Form.FIELD:
            group.main_position = Flux.new(seed_v,cut).grow(bed)
    if wear: Wear.new().break_ore(cut,wear)
    var end := cut.body.positions.size()
    var parts := [cut.body]
    if bed:
        Foot.new(seed_v,cut,bed).grow()
        if plan.siderite:
            spar = Spar.new(seed_v,cut,bed)
            spar.grow(plan.form==Roll.Form.FIELD)
        parts.append(bed.rock)
    var field := Shadow.new(parts,not plan.badges.is_empty())
    var mat := ShaderMaterial.new()
    if pulse: pulse.bind(mat)
    elif mirror: mirror.bind(mat)
    else: mat.shader = metal
    bind_metal(mat,plan,field)
    mat.set_shader_parameter("wear",float(wear))
    if bed:
        mat.set_shader_parameter("ground",bed.stain)
        bed.rock.finish(root,"Breccia",bed.material(field),"base")
        root.set_meta("matrix",Roll.ROCKS[plan.host])
    cut.body.finish(root,"Specularite",mat,"crystal")
    if ascent: ascent.finish(root)
    # Sum signed tetrahedra of closed meshes in root space, before life.
    var mineral := cut.body.volume()
    if ascent: mineral += ascent.motes.body.volume()
    var rock := bed.rock.volume() if bed else 0.0
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = box if not bounds.has_volume() else bounds.merge(box)
    root.set_meta("mass",{rock=rock,min=mineral,span=bounds.get_longest_axis_size(),
            units=rock*2.7+mineral*5.26})
    root.set_meta("rock_share",plan.rock)
    var points := Sites.locate(cut,field,parts,end,group.main_position,spar.centre if spar else Vector3.ZERO)
    var sugar: Druzy
    if plan.druzy:
        sugar = Druzy.new()
        sugar.grow(root,seed_v,cut,parts,field,points)
    Ground.new().publish(root,cut.body,bed.rock if bed else null,
            sugar.crust if sugar else null,ascent.motes.body if ascent else null,plan.sprout)
    if plan.sprout: Sprout.new().grow(root,seed_v,plan,points)
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",points)
    root.set_meta("composition",Roll.NAMES[plan.form])
    root.set_meta("palette","hematite_red" if plan.sanguine else "steel")
    root.set_meta("astra_palette","Blood mica" if plan.sanguine else "Steel")
    root.set_meta("glow",Color("694035") if plan.sanguine or pulse else Color("374961"))
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.46)
    return root
