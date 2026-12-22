## Copper Mountain • cuprous oxide. Every resource belongs to this build.
extends RefCounted

const TITLE := "Cuprite"
const ENABLE_NATIVE_COPPER := true
const ENABLE_MALACHITE := true

const Plan := preload("res://scripts/astra/cuprite_plan.gd")
const Crystal := preload("res://scripts/astra/cuprite_crystal.gd")
const Cluster := preload("res://scripts/astra/cuprite_cluster.gd")
const Vein := preload("res://scripts/astra/cuprite_vein.gd")
const Sites := preload("res://scripts/astra/cuprite_sites.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const RELIEF := preload("res://assets/astra/cuprite_etch.png")
const STAINS := preload("res://assets/astra/inclusions.png")

# The shader programs and immutable maps are common to all finds. Never
# share a material or its per-specimen geometry, colours or animation.
static var crystal_shader := load("res://shaders/astra/cuprite.gdshader") as Shader
static var rock_shader := load("res://shaders/astra/cuprite_ironstone.gdshader") as Shader

static func rock_share(seed_v: int) -> Dictionary:
    return Plan.rock_share(seed_v)

static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v,ENABLE_NATIVE_COPPER,ENABLE_MALACHITE).badges

static func build(seed_v: int, opts := {}) -> Node3D:
    return Outcrop.build(seed_v,opts,_make)

static func _make(sd: int, opts: Dictionary) -> Node3D:
    var integrity := clampi(opts.get("integ",100),0,100)
    var plan := Plan.new(sd,ENABLE_NATIVE_COPPER,ENABLE_MALACHITE)
    var badges := plan.badges
    var share := rock_share(sd)
    var cluster := Cluster.new(sd,plan,share,integrity)
    var bed := cluster.bed
    var body := cluster.emit()
    var root := Node3D.new()
    root.name = TITLE
    var film := Rainbow.new()
    if "irid" in badges:
        film.coat(sd,body,1.0,0.038)
        badges["irid"] = film.label()
    var oxides: Dictionary = Plan.STAINS.limonite if "limonite" in badges else {}
    var stone := ShaderMaterial.new()
    stone.shader = rock_shader
    var mat := _material(plan,cluster.frame.y,bed.patina)
    for m: ShaderMaterial in [stone,mat]:
        _bind(m,cluster.gems)
        Inclusions.iron(m,oxides)
        m.set_shader_parameter("tide","cuprite_tide" in badges)
        m.set_shader_parameter("cycle",plan.phase)
    mat.set_shader_parameter("phase",bed.phase)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("zoned","zoned" in badges)
    mat.set_shader_parameter("halls","cuprite_halls" in badges)
    mat.set_shader_parameter("mantle",cluster.coat)
    if cluster.coat>=0: mat.set_shader_parameter("rind_plane",cluster.rind_plane)
    var extras := Vein.new().grow(root,sd,badges,bed,body)
    var sites := Sites.new(sd,bed,body,extras.values())
    sites.bodies = cluster.gems
    sites.mantle = cluster.coat>=0
    sites.halls = "cuprite_halls" in badges
    sites.shade()
    bed.finish(root,stone)
    body.finish(root,"Cuprite",mat,"crystal")
    sites.publish(root)
    var pins := {}
    var lead := cluster.gems[0]
    # Reserve the arrows of local features before pointing to a colour.
    # Preserve the collection order in both metadata dictionaries.
    var palette: String = Plan.TONES[plan.tone]
    pins[palette] = []
    for key: String in badges:
        if key==palette: continue
        var anchor: Array
        if key in extras:
            var piece: Batch = extras[key]
            anchor = sites.pin(key,0,piece.positions.size(),Vector3.INF,piece)
        elif key=="cuprite_fault":
            anchor = sites.pin(key,0,cluster.gems[1].stop,cluster.split)
        elif key=="cuprite_casket":
            anchor = sites.pin(key,cluster.gems[1].start,cluster.gems[6].stop)
        elif key=="cuprite_rind":
            anchor = sites.pin(key,lead.start,lead.stop)
        elif key=="irid" or key=="limonite":
            anchor = sites.pin(key,0,body.positions.size())
        elif key=="atypical":
            anchor = sites.pin(key,cluster.gems[1].start,cluster.gems[4].stop)
        else:
            anchor = sites.pin(key,0,cluster.gems[mini(2,cluster.gems.size()-1)].stop)
        if anchor.is_empty(): anchor = sites.pin("",0,lead.stop)
        pins[key] = [anchor]
    pins[palette] = [sites.pin("palette",0,cluster.gems[mini(4,cluster.gems.size()-1)].stop)]
    root.set_meta("astra_genes",badges)
    root.set_meta("grown",pins)
    root.set_meta("rock_share",share)
    root.set_meta("irid_area",film.area)
    root.set_meta("composition",Plan.NAMES[plan.habit])
    root.set_meta("palette",Plan.TONES[plan.tone])
    root.set_meta("astra_palette",Plan.LABELS[plan.tone])
    root.set_meta("glow",[Color("72333b"),Color("35435b"),Color("763429")][plan.tone])
    # Show the living ledge first. A finger can still turn the piece all
    # the way over, while the default sway keeps the front growth in view.
    root.rotation.x = 0.123
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.52)
    _mass(root,bed.rock,body)
    return root

static func _mass(root: Node3D, rock: Batch, body: Batch) -> void:
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var volume := body.volume()
    root.set_meta("mass",{rock=rock.volume()*1.47,min=volume,units=volume,span=bounds.get_longest_axis_size()})

static func _material(plan: Plan, up: Vector3, bed: Vector3) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = crystal_shader
    mat.set_shader_parameter("relief",RELIEF)
    mat.set_shader_parameter("veils",STAINS)
    mat.set_shader_parameter("variety",plan.tone)
    mat.set_shader_parameter("up",up)
    mat.set_shader_parameter("host",bed)
    return mat

static func _bind(mat: ShaderMaterial, gems: Array[Crystal]) -> void:
    var cores := PackedVector4Array()
    var dims := PackedVector4Array()
    var spins := PackedVector4Array()
    var chips := PackedVector4Array()
    chips.resize(4*Crystal.CUTS)
    chips.fill(Vector4(0,0,0,10))
    for i in mini(gems.size(),Crystal.MAX_BODIES):
        var g := gems[i]
        var p := g.center
        var q := g.axes.get_rotation_quaternion()
        var e := g.extent
        cores.append(Vector4(p.x,p.y,p.z,e.length()))
        dims.append(Vector4(e.x,e.y,e.z,g.intercept))
        spins.append(Vector4(q.x,q.y,q.z,q.w))
        if i<4:
            for j in g.scars.size(): chips[i*Crystal.CUTS+j] = g.scars[j]
    cores.resize(Crystal.MAX_BODIES)
    dims.resize(Crystal.MAX_BODIES)
    spins.resize(Crystal.MAX_BODIES)
    mat.set_shader_parameter("cores",cores)
    mat.set_shader_parameter("dimensions",dims)
    mat.set_shader_parameter("turns",spins)
    mat.set_shader_parameter("fractures",chips)

# Local origin is the host surface. The little octahedra sink their lower
# tips into it, with their projected radii contained in the reserved slot.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    root.set_meta("gene","cuprite")
    if size<=0.0: return root
    var plan := Plan.new(seed_v,false,false)
    var mat := _material(plan,Vector3.UP,Vector3(0.28,0.13,0.07))
    mat.set_shader_parameter("guest",true)
    var gems: Array[Crystal] = []
    var batch := Batch.new()
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x77985d
    var turns := Basis(Vector3.UP,rng.randf_range(-PI,PI))
    for pos: Vector4 in [Vector4(-0.19,0.29,-0.13,0.624),Vector4(0.372,0.19,0.045,0.434),
            Vector4(-0.014,0.079,0.438,0.272)]:
        var p := turns*Vector3(pos.x,pos.y,pos.z)*size
        var rot := Basis.from_euler(Vector3(rng.randf_range(-0.43,0.43),rng.randf_range(-1,1),rng.randf_range(-0.51,0.51)))
        var crystal := Crystal.new(p,rot,pos.w*size,rng.randf_range(1.03,1.18),plan.wear,rng.randi())
        crystal.emit(batch,gems.size())
        gems.append(crystal)
    _bind(mat,gems)
    batch.finish(root,"Octahedra",mat,"cuprite")
    return root
