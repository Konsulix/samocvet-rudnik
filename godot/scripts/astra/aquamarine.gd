## Blue beryl of Copper Mountain. All state belongs to this build, including
## the optional moving pocket. No scene-tree access or renderer readback.
extends RefCounted

const TITLE := "Aquamarine"
const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Group := preload("res://scripts/astra/aquamarine_group.gd")
const Bed := preload("res://scripts/astra/aquamarine_bed.gd")
const Guests := preload("res://scripts/astra/aquamarine_guests.gd")
const Prism := preload("res://scripts/astra/aquamarine_prism.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const COLONIES := {"tones":[Dendrite.Tone.BLACK,Dendrite.Tone.MANGANESE,Dendrite.Tone.GOLD],
        "habits":[Dendrite.Habit.PLUME,Dendrite.Habit.LACE,Dendrite.Habit.CORAL],
        "scale":Vector2(1.94,0.78)}
# A broad rising bow, its return crossing behind, then a finer loose end.
# Across, height fraction, depth and wire radius in the lead prism.
const WEAVE := [
    [Vector4(-0.49,0.00,-0.17,0), Vector4(-0.36,0.13,0.11,0.057),
     Vector4(-0.04,0.24,0.36,0.086), Vector4(0.39,0.35,0.31,0.069),
     Vector4(0.45,0.48,0.02,0.082), Vector4(0.13,0.61,-0.28,0.088),
     Vector4(-0.17,0.71,-0.32,0.063), Vector4(-0.19,0.86,0.04,0.048),
     Vector4(0.10,1.00,0.33,0)],
    [Vector4(0.17,0.08,-0.41,0), Vector4(-0.17,0.23,-0.28,0.043),
     Vector4(-0.45,0.35,0.02,0.065), Vector4(-0.36,0.50,0.26,0.055),
     Vector4(0.03,0.57,0.43,0.071), Vector4(0.34,0.62,0.29,0.060),
     Vector4(0.51,0.71,-0.08,0.051), Vector4(0.38,0.83,-0.32,0.033),
     Vector4(0.16,0.93,-0.39,0)],
    [Vector4(-0.53,0.17,0.05,0), Vector4(-0.37,0.25,0.17,0.024),
     Vector4(-0.12,0.31,0.24,0.034), Vector4(0.14,0.37,0.09,0.035),
     Vector4(0.18,0.45,-0.15,0.028), Vector4(-0.06,0.53,-0.38,0.039),
     Vector4(-0.39,0.60,-0.27,0.029), Vector4(-0.52,0.69,0.05,0.022),
     Vector4(-0.35,0.82,0.25,0)]
]
const STRIAE := preload("res://assets/astra/quartz_growth.png")
const ETCH := preload("res://assets/astra/aquamarine_growth.png")
const STUDIO := preload("res://assets/hdri/studio_small_09_1k.hdr")
const GLASS := preload("res://shaders/astra/aquamarine.gdshader")

static func genes(seed_v: int) -> Dictionary:
    return Roll.new(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Roll.rock_share(seed_v)

static func build(seed_v: int, opts := {}) -> Node3D:
    return Outcrop.build(seed_v,opts,_make)

static func _make(sd: int, opts: Dictionary) -> Node3D:
    var lot:=Roll.new(sd)
    var group:=Group.new(sd,lot,clampi(int(opts.get("integ",100)),0,100))
    var guests:=Guests.new(sd,group)
    var lead:=group.gems[0]
    var glass:=group.glass
    var bed:=group.bed
    var root: Node3D=Enhydro.new() if lot.deposit==Roll.Inside.WATER else Node3D.new()
    root.name=TITLE
    var mat:=_optics(sd,group)
    if bed:
        bed.bake()
        bed.bind(mat)
        bed.finish(root)
        root.set_meta("rock_mineral",Bed.ROCK[lot.matrix])
        guests.finish(root)
    else:
        mat.set_shader_parameter("free_crystal",true)
        Roll.Floater.publish(root)
        Survey.publish(root,glass.positions,[])
    var badges:=lot.badges
    var grown: Dictionary=guests.anchors
    if badges.has("irid"):
        var film:=Rainbow.new()
        film.coat(sd,glass,Roll.FILM_CHANCE,0.024)
        badges.irid=film.label()
        grown.irid=[film.pin]
        root.set_meta("irid_area",film.area)
        mat.set_shader_parameter("irid_area",film.area)
    if root is Enhydro:
        root.shape(lead.pocket_bounds(),lead.radius,0.76,lead.tint.r,lot.hand,lead.frame)
        root.seal(mat)
    _anchors(root,group,grown)
    glass.finish(root,"Beryl",mat,"crystal")
    _weigh(root,group,guests)
    if bed: bed.survey(root,glass,guests.body)
    root.set_meta("rock_share",lot.share)
    root.set_meta("composition",Roll.LAYOUT[lot.form])
    root.set_meta("palette",lot.palette)
    root.set_meta("astra_palette",Roll.NAMES[lot.water])
    root.set_meta("glow",Roll.GLOW[lot.water])
    root.set_meta("face",true)
    root.set_meta("face_at",0.065*lot.hand)
    root.set_meta("sway",0.58)
    root.set_meta("grown",grown)
    root.set_meta("astra_genes",badges)
    return root

static func _weigh(root: Node3D, group: Group, guests: Guests) -> void:
    var bounds:=AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB=part.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    var host:=group.bed.rock.volume()+group.bed.plates.volume() if group.bed else 0.0
    var beryl:=group.glass.volume()
    var mica:=guests._volumes.x
    var schorl:=guests._volumes.y
    # The game stores the two integrals scaled to the card's established
    # calibration. As in quartz, units is the raw non-rock volume.
    root.set_meta("mass",{rock=host*1.47,min=beryl*2.71+mica*2.83+schorl*3.1,
        span=bounds.get_longest_axis_size(),units=beryl+mica+schorl})

static func _anchors(root: Node3D, group: Group, grown: Dictionary) -> void:
    var lot:=group.recipe
    var lead:=group.gems[0]
    var end:=group.glass.positions.size()
    for i in range(0,end,3):
        if group.glass.coords[i].x>0:
            end=i
            break
    var front:=TriangleMesh.new()
    front.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*128.0)*group.glass.positions.slice(0,end))
    var eye:=Prism.EYE.normalized()
    var across:=lead.frame.y.cross(eye).normalized()
    for key in lot.badges:
        if grown.has(key): continue
        var target:=lead.pin
        match key:
            "floater": target=lead.at(Vector3(0,0.12*lead.height,0))
            "atypical": target=lead.ends
            Roll.WELL: target=lead.ends+across*0.71*lead.radius
            "zoned": target=lead.at(Vector3(0,0.464*lead.height,0))
            "enhydro": target=lead.at(Vector3(0,0.55*lead.height,0))+root.origin*lead.radius
            "phantom": target=lead.at(Vector3(0,0.71*lead.height,0))
        var result:=front.intersect_segment((target+eye*4.0)*128.0,(target-eye*4.0)*128.0)
        if result.is_empty():
            result=front.intersect_segment((lead.pin+eye*4.0)*128.0,(lead.pin-eye*4.0)*128.0)
        grown[key]=[[result.position/128.0,result.normal]] if not result.is_empty() else [[lead.ends,lead.frame.y]]

static func _optics(sd: int,group: Group) -> ShaderMaterial:
    var mat:=ShaderMaterial.new()
    mat.shader=GLASS
    var lot:=group.recipe
    var cores:=PackedVector4Array()
    var spins:=PackedVector4Array()
    var widths:=PackedVector4Array()
    var habits:=PackedVector4Array()
    var cuts:=PackedVector4Array()
    for gem: Prism in group.gems:
        var p:=gem.foot
        var q:=gem.frame.transposed().get_rotation_quaternion()
        cores.append(Vector4(p.x,p.y,p.z,gem.radius))
        spins.append(Vector4(q.x,q.y,q.z,q.w))
        widths.append(Vector4(gem.width.x,gem.width.y,gem.width.z,gem.taper))
        habits.append(Vector4(gem.height,gem.head,gem.heel,gem.inset))
        for cut in gem.cuts:
            cuts.append(Vector4(cut.normal.x,cut.normal.y,cut.normal.z,cut.d))
        for i in 4-gem.cuts.size(): cuts.append(Vector4(0,0,0,32))
    cores.resize(Group.MAX_GEMS)
    spins.resize(Group.MAX_GEMS)
    widths.resize(Group.MAX_GEMS)
    habits.resize(Group.MAX_GEMS)
    cuts.resize(Group.MAX_GEMS*4)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("widths",widths)
    mat.set_shader_parameter("habits",habits)
    mat.set_shader_parameter("cuts",cuts)
    mat.set_shader_parameter("count",group.gems.size())
    var lead:=group.gems[0]
    mat.set_shader_parameter("well",Vector4(lead.hollow,lead.bottom,lead.offset.x,lead.offset.z))
    mat.set_shader_parameter("beryl_dye",lot.dye)
    mat.set_shader_parameter("phase",lot.phase)
    mat.set_shader_parameter("deposit",lot.deposit)
    mat.set_shader_parameter("zoned",lot.badges.has("zoned"))
    mat.set_shader_parameter("fluted",lot.fluted)
    mat.set_shader_parameter("striae",STRIAE)
    mat.set_shader_parameter("etch",ETCH)
    mat.set_shader_parameter("veils",Bed.FIELD)
    mat.set_shader_parameter("studio_map",STUDIO)
    if lot.deposit==Roll.Inside.LOOM:
        Roll.Loom.bind(mat,sd,lead.frame,lead.height,lot.hand,WEAVE,
            {metal=Vector3(1.23,0.222,0.062),density=1.0,thick=1.07,low=0.105,high=0.946})
    elif lot.deposit==Roll.Inside.RUTILE:
        Roll.Rutile.bind(mat,sd,lead.frame,lead.height,lot.hand,{metal="copper",thick=1.3,width=0.85})
    elif lot.deposit==Roll.Inside.TREE:
        Dendrite.bind(mat,sd,COLONIES)
    elif lot.deposit==Roll.Inside.IRIS:
        IrisVeil.bind(mat,&"veils",&"striae")
    return mat
