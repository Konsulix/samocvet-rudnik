## Chrysocolla, Copper Mountain. The card calls build on a worker and
## adds its seed-rolled life afterwards. The catalogue only needs genes().
extends RefCounted

const TITLE := "Chrysocolla"
const Bed := preload("res://scripts/astra/chrysocolla_bed.gd")
const Sites := preload("res://scripts/astra/chrysocolla_sites.gd")
const Lens := preload("res://scripts/astra/chrysocolla_lens.gd")
const Coats := preload("res://scripts/astra/chrysocolla_coats.gd")
const Companion := preload("res://scripts/astra/chrysocolla_companion.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const COLORS := ["chrysocolla_sky","chrysocolla_taiga","chrysocolla_silica"]
const NAMES := ["Ural sky","Taiga water","Gem silica"]
const FORMS := ["lobes","seam","pocket","scarp","pipes","spindle","breccia"]
const ROCKS := ["hornfels","tuff","ironstone"]
const ENABLE_QUARTZ := true
const ENABLE_CUPRITE := true
const ENABLE_MALACHITE := true
const ENABLED := {quartz=ENABLE_QUARTZ,cuprite=ENABLE_CUPRITE,malachite=ENABLE_MALACHITE}

# Hold the two resources across finds. Loading them on the worker
# during the first plant scan can wait behind several large meshes.
static var host_shader := load("res://shaders/astra/chrysocolla_host.gdshader") as Shader
static var ore_shader := load("res://shaders/astra/chrysocolla.gdshader") as Shader

static func rock_share(seed_v: int) -> Dictionary:
    return RockShare.roll(seed_v ^ 0x7ad98253,Vector3(0.26,0.46,0.62))

static func traits(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x59824ef1
    var u := rng.randf()
    var i := 0 if u<0.24 else (1 if u<0.45 else (2 if u<0.64 else 3))
    if u>=0.926: i = 5
    i = Atypical.choose(u,0.861,0.065,[4],i)
    var tone := rng.randf()
    var palette := 0 if tone<0.33 else (1 if tone<0.58 else 2)
    var rock := rng.randi_range(0,2)
    var chips := {}
    if i==4: chips[Atypical.KEY] = Atypical.LABEL
    elif i==5: chips["chrysocolla_scroll"] = "Mistress' scroll"
    if palette==2: chips[COLORS[2]] = NAMES[2]
    var effect := Lens.choose(seed_v,palette,chips)
    if (u>=0.187 and u<0.24) or (u>=0.78 and u<0.861):
        # A broad matrix already restricts the available window. Keep
        # one unbroken slab of silica there for the optical inclusions.
        if palette!=2 or effect==0 or rock_share(seed_v).kind!="wide": i = 6
    var neighbour := Companion.choose(seed_v,chips)
    # Finish the original layout and coating draw before thinning. Even a
    # removed quartz cluster keeps its seed out of the druzy pool.
    var iron := Coats.choose(seed_v,chips,neighbour!="quartz",palette!=2)
    # Internal inclusions already entail a silica body. Only standalone
    # silica (including a surface tide) gets a separate badge and price.
    if effect>=2: chips.erase(COLORS[2])
    if effect==1:
        rng.seed = seed_v ^ 0x2fa15e07
        if rng.randf()>=0.62:
            chips.erase(Lens.KEYS[1])
            effect = 0
    if not ENABLE_QUARTZ: chips.erase("druzy")
    rng.seed = seed_v ^ 0x48cb2137
    if not neighbour.is_empty() and (not ENABLED[neighbour] or rng.randf()>=0.67):
        chips.erase(neighbour)
        neighbour = ""
    return {shape=FORMS[i],palette=palette,rock=rock,chips=chips,effect=effect,companion=neighbour,iron=iron}

static func genes(seed_v: int) -> Dictionary:
    return traits(seed_v).chips

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    if Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.51)
    var plan := traits(seed_v)
    var share := rock_share(seed_v)
    var condition := clampi(int(opts.get("integ",100)),0,100)
    var bed := Bed.new(seed_v,plan.shape,share,condition)
    root.set_meta("rock_share",share)
    root.set_meta("composition",plan.shape)
    root.set_meta("palette",COLORS[plan.palette])
    root.set_meta("astra_palette",NAMES[plan.palette])
    root.set_meta("rock_mineral",ROCKS[plan.rock])
    root.set_meta("glow",Color("3c7183") if plan.palette!=1 else Color("40776c"))
    var sites := Sites.new(seed_v,bed)
    var targets := {}
    var avoid := bed.frame*bed.peak
    var lens: Lens
    if plan.effect>=2:
        lens = Lens.new(sites)
        avoid = lens.target
    var cluster: Companion
    if not plan.companion.is_empty():
        cluster = Companion.new(seed_v,sites,avoid,plan.companion)
    var coatings := Coats.new(plan.chips,sites,avoid,plan.iron)
    bed.erode()
    root.set_meta("rock_exposed",bed.opened)
    var host := ShaderMaterial.new()
    host.shader = host_shader
    bed.bind(host)
    host.set_shader_parameter("bump",Bed.BUMP)
    host.set_shader_parameter("lithology",plan.rock)
    bed.rock.finish(root,"Host",host,"base")
    var mat := _material(bed,plan.palette)
    bed.blue.finish(root,"Chrysocolla",mat,"crystal")
    if lens:
        lens.bind(mat,seed_v,plan.effect)
        targets[Lens.KEYS[plan.effect]] = [lens.target,"ore",0.17]
    elif plan.effect==1:
        mat.set_shader_parameter("effect",1)
        mat.set_shader_parameter("inlay",preload("res://assets/astra/chrysocolla_inlay.png"))
        targets[Lens.KEYS[1]] = [bed.frame*bed.peak,"ore",0.23]
    var host_v := bed.rock.volume()
    var ore_v := bed.blue.volume()
    var extra := 0.0
    if cluster:
        extra = cluster.add(root,plan.companion,host,mat,targets)
    var grains := coatings.add(root,seed_v,sites,host,targets)
    sites.surfaces.ore = bed.deposit
    var bounds := (root.get_child(0) as MeshInstance3D).get_aabb()
    # Stones.settle divides by the cube of span. Calibrate that scale
    # on the intact host and crust. The later growths contribute mass.
    var scale_ref := bounds.merge(bed.intact_cap).get_longest_axis_size()
    for part in root.get_children():
        if part is MeshInstance3D: bounds = bounds.merge(part.transform*part.get_aabb())
    var density := 6.05 if plan.companion=="cuprite" else (3.95 if plan.companion=="malachite" else 2.65)
    var units := host_v*2.7+ore_v*2.2+grains*2.65+extra*density
    root.set_meta("mass",{rock=host_v,min=ore_v+extra+grains,span=scale_ref,units=units})
    var grown := sites.labels(plan.chips,targets)
    sites.publish(root,bounds)
    root.set_meta("astra_genes",plan.chips)
    root.set_meta("grown",grown)
    return root

static func _material(bed: Bed, palette: int) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = ore_shader
    bed.bind(mat)
    mat.set_shader_parameter("palette",palette)
    mat.set_shader_parameter("wear",bed.age/3.0)
    return mat

# The origin sits in the host, +Y points out, size is the footprint
# radius. Keep the root transform free for the host's placement frame.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var bed := Bed.new(seed_v,"lobes",{kind="guest",open=0.19},100,true)
    var root := Node3D.new()
    root.name = TITLE
    bed.blue.finish(root,"Crust",_material(bed,traits(seed_v).palette),"crystal")
    var radius_sq := 0.0
    for p in bed.blue.positions:
        radius_sq = maxf(radius_sq,p.x*p.x+p.z*p.z)
    var crust := root.get_child(0) as MeshInstance3D
    crust.scale = Vector3.ONE*(maxf(0.0001,size)/sqrt(radius_sq))
    root.set_meta("companion_faces",bed.blue.positions)
    return root
