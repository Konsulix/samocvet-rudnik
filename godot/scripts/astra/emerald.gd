## Copper Mountain emerald. All geometry, wet pockets and materials are
## private to the returned specimen and can be created on the card worker.
extends RefCounted

const TITLE := "Emerald"
const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Cluster := preload("res://scripts/astra/emerald_cluster.gd")
const Prism := preload("res://scripts/astra/emerald_prism.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Sites := preload("res://scripts/astra/emerald_sites.gd")
const Marks := preload("res://scripts/astra/emerald_marks.gd")
const Growth := preload("res://scripts/astra/emerald_growth.gd")
const Guest := preload("res://scripts/astra/emerald_guest.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Enhydro := preload("res://scripts/astra/emerald_pocket.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

# Stones weighs both volumes at 2.7 for beryl. Calibrate like the bed,
# applying only the guests' relative densities here.
const VOLUME_K := 1.47
const ENABLE_MICA := false
const ENABLE_CALCITE := true
const ENABLE_PYRITE := true
const GUESTS := {"emerald_mica":ENABLE_MICA,"calcite":ENABLE_CALCITE,"pyrite":ENABLE_PYRITE}
const Dendrite := Recipe.Dendrite
const STYLE := {
    "inkspots":{"tones":[Dendrite.Tone.BLACK,Dendrite.Tone.GOLD,Dendrite.Tone.SILVER],
        "habits":[Dendrite.Habit.MOSS,Dendrite.Habit.CORAL,Dendrite.Habit.FRACTURE],
        "scale":Vector2(1.96,0.87)},
    "limonite":{"tint":Vector3(0.91,0.63,0.43),"density":0.68,"height":1.21},
    "anomaly":{"tint":Vector3(1.0,0.69,0.32),"scale":1.11,"density":0.95,"cubic":false,"shift":0.37}
}
# Immutable resources are shared. Uniforms, the height map and the
# cavity cursor belong to the individual card, including a second copy.
static var _beryl: Shader=load("res://shaders/astra/emerald.gdshader")
static var _matrix: Shader=load("res://shaders/astra/emerald_bed.gdshader")
const GARDEN := preload("res://assets/astra/emerald_garden.png")

const DYE := [Vector3(4.31,0.93,2.18),Vector3(4.94,0.91,1.58),
        Vector3(3.43,0.76,2.64),Vector3(5.42,1.38,2.56)]
const GLOW := [Color("168766"),Color("17828a"),Color("57945a"),Color("137057")]

static func rock_share(seed_v: int) -> Dictionary:
    return Recipe.rock_share(seed_v)

static func genes(seed_v: int) -> Dictionary:
    return Recipe.new(seed_v,GUESTS).badges

static func build(seed_v: int, opts := {}) -> Node3D:
    return Outcrop.build(seed_v,opts,_make)

static func _make(seed_v: int, opts: Dictionary) -> Node3D:
    var plan := Recipe.new(seed_v,GUESTS)
    var group := Cluster.new(plan,clampi(int(opts.get("integ",100)),0,100))
    var root: Node3D=Enhydro.new() if plan.heart==9 else Node3D.new()
    root.name=TITLE
    var lead := group.bodies[0]
    var grown := {}
    var badges := plan.badges
    var palette: String=Recipe.PALETTE[plan.palette]
    var form: String=Recipe.FORM_KEY[plan.form]
    var heart: String=Recipe.INTERIOR[plan.heart]
    if not form.is_empty():
        var gem := group.bodies[1] if group.bodies.size()>1 and form!="floater" else lead
        var level := -0.81 if form=="floater" else 0.36
        grown[form]=[gem.pin(Vector3.UP*gem.half*level)]
    if not heart.is_empty():
        var target := Vector3.UP*(lead.half*0.13)
        if plan.heart==1: target=Vector3.UP*lead.wheel()
        if root is Enhydro:
            root.shape(lead.specimen_planes(),lead.radius,0.73,plan.tint,plan.hand,lead.frame)
            root.crystallise(seed_v)
            target=lead.frame.transposed()*root.origin
        grown[heart]=[lead.pin(target)]
    if badges.has("zoned"): grown.zoned=[lead.pin(Vector3.DOWN*lead.half*0.072)]
    var film := Rainbow.new()
    if badges.has("irid"):
        film.coat(seed_v,group.glass,1.0,0.046)
        badges.irid=film.label()
        grown.irid=[film.pin]
    root.set_meta("irid_area",film.area)
    var host: ShaderMaterial
    if group.bed:
        host=ShaderMaterial.new()
        host.shader=_matrix
        Inclusions.iron(host,STYLE.limonite if plan.deposit=="limonite" else {})
    var mat := _glass(plan,group.bodies,host)
    mat.set_shader_parameter("heart",plan.heart)
    mat.set_shader_parameter("rooted",group.bed!=null)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("zoned",badges.has("zoned"))
    # The iron stain still spans the rock and the foot of the prism.
    var optics := badges.merged({"limonite":true}) if plan.deposit=="limonite" else badges
    Inclusions.bind(mat,optics,plan.hand,plan.tint,STYLE)
    if root is Enhydro: root.seal(mat)
    if plan.heart>0 and plan.heart<9: _window(mat,plan,lead)
    group.glass.finish(root,"Beryl",mat,"crystal")
    var guest_volume := 0.0
    var guest_mass := 0.0
    var rock := 0.0
    var sites: Sites
    if group.bed:
        sites=Sites.new(group)
        var visitor := Guest.new(plan,group.bed,sites.guest)
        if not plan.guest.is_empty():
            visitor.finish(root,plan.guest)
            guest_volume=visitor.batch.volume()
            guest_mass=visitor.density()*guest_volume/2.7
            grown[plan.guest]=[visitor.pin]
        var grains := Growth.coat(root,group,sites,grown)
        sites.publish(root,group.glass,visitor.batch,grains)
        Growth.fibres(root,group,grown)
        group.bed.finish(root,mat,host)
        rock=group.bed.slab.volume()*VOLUME_K
    else:
        Floater.publish(root)
        Survey.publish(root,group.glass.positions,[])
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB=part.transform*part.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    var volume := group.glass.volume()
    root.set_meta("mass",{rock=rock,min=(volume+guest_mass)*VOLUME_K,
            span=bounds.get_longest_axis_size(),units=volume+guest_volume})
    Growth.late(root,plan,grown,_bud.bind(plan))
    if sites: sites.complete(root,plan.deposit,grown)
    Marks.new().place(group,sites,grown,bounds.get_longest_axis_size())
    root.set_meta("composition",Recipe.LAYOUT[plan.form])
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",Recipe.LABEL[palette])
    root.set_meta("rock_share",plan.share)
    root.set_meta("glow",GLOW[plan.palette].darkened(0.35))
    root.set_meta("face",true)
    root.set_meta("face_at",-0.088*plan.hand)
    root.set_meta("sway",0.31 if plan.form==Recipe.Form.SECTION else 0.50)
    root.set_meta("grown",grown)
    root.set_meta("astra_genes",badges)
    return root

static func _glass(plan: Recipe,bodies: Array[Prism],host: ShaderMaterial = null) -> ShaderMaterial:
    var centres := PackedVector4Array()
    var turns := PackedVector4Array()
    var habit := PackedVector4Array()
    var plus := PackedVector3Array()
    var minus := PackedVector3Array()
    var strikes := PackedVector4Array()
    for gem in bodies:
        var c := gem.center
        var q := gem.frame.transposed().get_rotation_quaternion()
        centres.append(Vector4(c.x,c.y,c.z,gem.radius))
        turns.append(Vector4(q.x,q.y,q.z,q.w))
        habit.append(Vector4(gem.half,gem.taper,gem.top,gem.bottom))
        plus.append(gem.plus)
        minus.append(gem.minus)
        strikes.append_array(gem.scars)
        strikes.resize(centres.size()*3)
    centres.resize(Prism.LIMIT)
    turns.resize(Prism.LIMIT)
    habit.resize(Prism.LIMIT)
    plus.resize(Prism.LIMIT)
    minus.resize(Prism.LIMIT)
    strikes.resize(Prism.LIMIT*3)
    var mat := ShaderMaterial.new()
    mat.shader=_beryl
    for m: ShaderMaterial in [mat,host]:
        if not m: continue
        m.set_shader_parameter("centres",centres)
        m.set_shader_parameter("turns",turns)
        m.set_shader_parameter("habit",habit)
    mat.set_shader_parameter("plus_wall",plus)
    mat.set_shader_parameter("minus_wall",minus)
    mat.set_shader_parameter("scars",strikes)
    mat.set_shader_parameter("phase",plan.tint*TAU)
    mat.set_shader_parameter("absorption",DYE[plan.palette]*(0.87+0.27*plan.tint))
    mat.set_shader_parameter("jardin",GARDEN)
    return mat

# One tall folded loop, a low returning hook and a hairline crossing
# behind the fold. Knot coordinates are in the common loom's front plane.
const WEAVE := [
    [
        Vector4(-0.49,0.00,-0.23,0.009), Vector4(-0.26,0.17,0.05,0.047),
        Vector4(0.39,0.36,0.19,0.058), Vector4(0.57,0.54,0.03,0.044),
        Vector4(0.28,0.71,-0.24,0.035), Vector4(-0.28,0.72,-0.12,0.046),
        Vector4(-0.37,0.59,0.14,0.049), Vector4(0.04,0.63,0.34,0.038),
        Vector4(0.31,0.98,0.09,0.005)
    ],[
        Vector4(0.52,0.06,0.13,0.006), Vector4(0.13,0.20,0.31,0.033),
        Vector4(-0.43,0.29,0.21,0.048), Vector4(-0.52,0.42,-0.06,0.041),
        Vector4(-0.21,0.45,-0.29,0.039), Vector4(0.15,0.37,-0.15,0.039),
        Vector4(0.08,0.29,0.12,0.032), Vector4(-0.22,0.54,0.27,0.031),
        Vector4(-0.51,0.88,0.14,0.005)
    ],[
        Vector4(-0.19,0.02,0.20,0.005), Vector4(0.04,0.14,0.07,0.021),
        Vector4(0.50,0.30,-0.12,0.026), Vector4(0.61,0.45,-0.24,0.023),
        Vector4(0.13,0.52,-0.28,0.019), Vector4(-0.38,0.61,-0.21,0.024),
        Vector4(-0.52,0.78,0.01,0.028), Vector4(-0.16,0.90,0.19,0.020),
        Vector4(0.42,1.00,0.16,0.003)
    ]
]

static func _window(mat: ShaderMaterial,plan: Recipe,lead: Prism) -> void:
    var eye := lead.frame.transposed()*Prism.VIEW
    var u := Vector3.UP.cross(eye).normalized()
    if u.length_squared()<0.5: u=Vector3.RIGHT
    mat.set_shader_parameter("beryl_side",u)
    match plan.heart:
        1: mat.set_shader_parameter("wheel_level",lead.wheel())
        2: Recipe.Loom.bind(mat,plan.sd,lead.frame,lead.half*2.0,plan.hand,WEAVE,
                {metal=Vector3(1.54,0.177,0.075),density=1.0,thick=1.16,
                low=0.12,high=0.94,depth=0.12})
        5: mat.set_shader_parameter("phantom_style",int(plan.tint<0.44))
        6: Dendrite.bind(mat,plan.sd,STYLE.inkspots)
        7: Recipe.Iris.bind(mat,"veils","silk_map")
        8: Recipe.Rutile.bind(mat,plan.sd,lead.frame,lead.half*2.0,plan.hand,
                {metal="gold",thick=1.3,width=0.9})

static func _bud(root: Node3D,rng: RandomNumberGenerator,r: float,length: float,
        plan: Recipe) -> MeshInstance3D:
    var split := Recipe.stream(rng.randi(),0x6da21f)
    var crown := length>5.5*r
    var slant := split.randf_range(0.055,0.26 if crown else 0.53)
    var side := Vector3.RIGHT.rotated(Vector3.UP,split.randf()*TAU)
    var axis := (Vector3.UP+side*slant).normalized()
    var h := length*split.randf_range(0.93 if crown else 0.63,1.045)
    var size := r*split.randf_range(0.78 if crown else 0.57,0.99)
    var gem := Prism.new(split.randi(),Vector3.ZERO,axis,h,size,rng.randf()*TAU,
            rng.randf_range(0.19,0.89),int(split.randf()<0.45),false)
    var pieces: Array[Prism]=[gem]
    # Some roots bifurcate just above the rock, near the milky foot.
    if split.randf()<0.52 and h>3.1*r:
        var stem := (Vector3.UP-side*split.randf_range(0.27,0.62)).normalized()
        pieces.append(Prism.new(split.randi(),Vector3.UP*r*0.42-side*size*0.26,stem,
                h*split.randf_range(0.38,0.62),size*split.randf_range(0.49,0.81),
                split.randf()*TAU,split.randf_range(0.52,0.94),1,false))
    var bud := Batch.new()
    for i in pieces.size(): pieces[i].emit(bud,i)
    var mat := _glass(plan,pieces)
    mat.set_shader_parameter("absorption",DYE[plan.palette]*split.randf_range(0.65,1.26))
    mat.set_shader_parameter("young",true)
    if root.get_meta("irid_area",0.0)>0.999: mat.set_shader_parameter("irid_area",1.0)
    bud.finish(root,"Bud",mat)
    var node := root.get_child(-1) as MeshInstance3D
    node.material_override=mat
    node.set_meta("sprout_faces",bud.positions)
    return node

# Local +Y is the supporting normal. The caller places the origin on
# the rock and rotates the whole piece. Both roots straddle that plane.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    root.set_meta("partner",true)
    var p := Recipe.new(seed_v,{})
    var rng := Recipe.stream(seed_v,0x964437)
    var gems: Array[Prism]=[]
    var r := size*rng.randf_range(0.39,0.56)
    var dir := Vector3(p.hand*rng.randf_range(0.07,0.21),1,rng.randf_range(-0.15,0.14)).normalized()
    gems.append(Prism.new(seed_v,Vector3.DOWN*r*0.59,dir,size*rng.randf_range(1.71,2.27),
            r,rng.randf()*TAU,0.17+0.75*p.wear,0,false))
    if rng.randf()<0.58:
        dir=Vector3(-p.hand*rng.randf_range(0.24,0.43),1,0.16).normalized()
        var start := Vector3(-p.hand*0.54,-0.36,0.19)*r
        gems.append(Prism.new(seed_v ^ 0x883,start,dir,size*rng.randf_range(0.69,1.37),
                r*rng.randf_range(0.44,0.69),rng.randf()*TAU,0.36+0.51*p.wear,0,false))
    # The slot reserves one radius across the normal and 2.1 along it.
    var fit := 1.0
    for gem in gems:
        for poly in gem.body.faces:
            for v in poly:
                var p0 := gem.world(v)
                fit=minf(fit,0.994*size/maxf(size,maxf(Vector2(p0.x,p0.z).length(),p0.y/2.1)))
    var batch := Batch.new()
    for i in gems.size():
        gems[i].center*=fit
        gems[i].radius*=fit
        gems[i].emit(batch,i)
    var mat := _glass(p,gems)
    mat.set_shader_parameter("young",true)
    batch.finish(root,"Beryl",mat,"crystal")
    root.get_child(0).set_meta("gene","emerald")
    root.set_meta("mass",{"rock":0.0,"min":batch.volume()*VOLUME_K,
            "span":root.get_child(0).get_aabb().get_longest_axis_size(),"units":batch.volume()})
    return root
