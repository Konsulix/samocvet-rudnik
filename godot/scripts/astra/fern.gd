## Fossil Fern. No scene tree access, GPU readback or per-frame work.
extends RefCounted

const TITLE := "Fossil Fern"

const Bedding = preload("res://scripts/astra/fern_bedding.gd")
const Strata = preload("res://scripts/astra/fern_strata.gd")
const Habitat = preload("res://scripts/astra/fern_habitat.gd")
const Reprise = preload("res://scripts/astra/fern_reprise.gd")
const Guest = preload("res://scripts/astra/fern_guest.gd")

# Fresh split, old rind, healed seam, background tint.
const HOSTS := [
    ["293a40", "624732", "877359", "43838e"],
    ["a18a69", "6c4a34", "cfb691", "896141"],
    ["493237", "74432d", "94694c", "7c4554"],
]

# Low, mid, light, oxidation, vein, metal fraction.
const MINERALS := [
    ["79401a", "e9ad48", "ffe5a0", "754632", "fff0bc", 0.72],
    ["191922", "3e2e2a", "674538", "703e23", "d49651", 0.21],
    ["3a5164", "90adaf", "e1d3b6", "76483b", "f7e7c2", 0.54],
    ["7a2c20", "ec7440", "ffce7f", "306357", "ffde93", 0.64],
    ["1e3753", "2e9fa8", "afe5ac", "7a453d", "f7d888", 0.69],
]

const RockShare = preload("res://scripts/astra/common/rock_share.gd")
const Atypical = preload("res://scripts/astra/common/atypical.gd")
const Dendrite = preload("res://scripts/astra/common/dendrite.gd")
const Rainbow = preload("res://scripts/astra/common/rainbow.gd")

const BADGES := [
    ["fern_pyrite", "Pyrite"], ["fern_carbon", "Carbon film"], ["fern_mica", "White mica"],
    ["fern_copper", "Copper"], ["irid", "Rainbow film"]
]
const HABITS := ["Plume","Thicket","Crozier","Maidenhair","Ginkgo","Dawn redwood",
    "Horsetail","Palm","Annularia","Lepidodendron"]
const COMPANY := [[],["fern_damsel","Damselfly"],["fern_cubes","Pyrite cubes"],
    [Dendrite.KEY,Dendrite.LABEL],["druzy","Druzy"]]

static func rock_share(seed_v: int) -> Dictionary:
    return RockShare.roll(seed_v ^ 0x7CFB2145,Vector3(0.23,0.42,0.68))

## Preserve the original four plan coordinates. The other rolls are
## separate from every RNG used by the cutters and the garden.
static func recipe(seed_v: int) -> Dictionary:
    var dice := RandomNumberGenerator.new()
    dice.seed = seed_v ^ 0x67BF371DE55
    var style: int = [0,1,2,3,1,4][[20,62,72,81,91].bsearch(dice.randi_range(1,100))]
    var roll := dice.randi_range(1,100)
    var habit: int = [0,1,4,5,2,6,3,7,8,0,9][[22,37,47,55,64,72,80,87,93,95].bsearch(roll)]
    var reprise := roll in [94,95]
    var tone := dice.randf()
    var host: int = [2 if tone<0.22 else 0,1,2 if tone<0.70 else 0,0,2 if tone<0.67 else 0][style]
    var guest_roll := dice.randi_range(1,100)
    var feature := dice.randf()
    var odd := not reprise and Atypical.choose(feature,0.0,0.066,[1],0)==1
    var twin := not reprise and feature>=0.066 and feature<0.146
    var rich := style==4 and dice.randf()<0.186
    var guest := 0
    var extra := 0
    if not reprise and not twin:
        if guest_roll<=13: guest = 1
        elif guest_roll>=18 and guest_roll<=31: guest = 2
        var growth := dice.randf()
        if growth<0.136: extra = 3
        elif growth<0.237: extra = 4
    return {plan=Vector4i(habit,style,host,guest),twin=twin,odd=odd,rich=rich,reprise=reprise,extra=extra}

static func plan(seed_v: int) -> Vector4i:
    return recipe(seed_v).plan

static func _badges(spec: Dictionary) -> Dictionary:
    var result := {}
    if spec.twin: result["fern_pair"] = "Part and counterpart"
    if spec.reprise: result["fern_reprise"] = "Reprise"
    if spec.odd: result[Atypical.KEY] = Atypical.LABEL
    var ore: Array = BADGES[spec.plan.y]
    if spec.plan.y!=1: result[ore[0]] = ore[1]
    for i: int in [spec.plan.w,spec.extra]:
        if i: result[COMPANY[i][0]] = COMPANY[i][1]
    return result

static func genes(seed_v: int) -> Dictionary:
    return _badges(recipe(seed_v))

static func _press(mat: ShaderMaterial, spec: Dictionary, shift: Vector2, angle: float, loss: float) -> void:
    var palette: Array = MINERALS[spec.plan.y]
    for i in 5:
        mat.set_shader_parameter(["deep","field","light","oxide","vein"][i],Color(palette[i]))
    mat.set_shader_parameter("metal",palette[5])
    mat.set_shader_parameter("film",load("res://assets/astra/fern_film.png"))
    mat.set_shader_parameter("shift",shift)
    mat.set_shader_parameter("angle",angle)
    mat.set_shader_parameter("loss",loss)
    mat.set_shader_parameter("irid_area",1.0 if spec.plan.y==4 else 0.0)
    mat.set_shader_parameter("ammolite",spec.rich)

static func _seat_pair(l: MeshInstance3D, r: MeshInstance3D, rng: RandomNumberGenerator) -> void:
    # Turn the second piece over like a page. Reflection of X here and
    # reversal of relief at the cut reproduce a single mating interface.
    var yaw := rng.randf_range(0.095,0.26)
    var open := rng.randf_range(-0.15,0.14)
    var pose := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,open)
    l.basis = pose
    r.basis = Basis(Vector3.UP,-yaw)*Basis(Vector3.BACK,-open)*Basis.FLIP_X
    var lhs := l.transform*l.get_aabb()
    var rhs := r.transform*r.get_aabb()
    var a := -INF
    var b := INF
    # Use the actual rim. A rotated AABB leaves a conspicuous gulf.
    for p: Vector3 in l.get_meta("edge"): a = maxf(a,(l.basis*p).x)
    for p: Vector3 in r.get_meta("edge"): b = minf(b,(r.basis*p).x)
    l.position = Vector3(-a-0.034,-lhs.get_center().y,0.0)
    r.position = Vector3(-b+0.034,-rhs.get_center().y+rng.randf_range(-0.12,0.12),0.0)
    l.remove_meta("edge")
    r.remove_meta("edge")

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var root := Node3D.new()
    root.name = "Fern"
    var spec := recipe(seed_v)
    var host: int = spec.plan.z
    var style: int = spec.plan.y
    var share := rock_share(seed_v)
    var integ := clampi(int(opts.get("integ",100)),0,100)
    var grade := 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var dice := RandomNumberGenerator.new()
    dice.seed = seed_v ^ 0xD5C2138B03
    var rock_rng := RandomNumberGenerator.new()
    rock_rng.seed = dice.randi()
    var botany := RandomNumberGenerator.new()
    botany.seed = dice.randi()
    var bed := Bedding.new(rock_rng)
    bed.damage = grade
    bed.lay_out(spec,botany,share)
    var guests: Array[Guest] = []
    for i: int in [spec.plan.w,spec.extra]:
        if not i: continue
        var stream := RandomNumberGenerator.new()
        stream.seed = seed_v ^ (0x4FF2CDC136+i)
        var guest := Guest.new(bed,stream)
        guest.reserve(i,seed_v)
        guests.append(guest)
    var shift := Vector2(dice.randf(),dice.randf())
    var angle := dice.randf()*TAU
    var loss := dice.randf_range(0.43,0.91)+grade*0.093
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fern_split.gdshader")
    _press(mat,spec,shift,angle,loss)
    mat.set_shader_parameter("silt",load("res://assets/astra/fern_silt.png"))
    mat.set_shader_parameter("grit",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("shale",Color(HOSTS[host][0]))
    mat.set_shader_parameter("host",host)
    mat.set_shader_parameter("rind",Color(HOSTS[host][1]))
    mat.set_shader_parameter("seam",Color(HOSTS[host][2]))
    mat.set_shader_parameter("wear",dice.randf_range(0.61,1.0))
    mat.set_shader_parameter("damage",float(grade))
    mat.set_shader_parameter("reprise",spec.reprise)
    bed.specimens[0].bind(mat,"print_a")
    if bed.specimens.size()>1:
        bed.specimens[1].bind(mat,"print_b")
        mat.set_shader_parameter("litter",true)
    var state := rock_rng.state
    var slab := Strata.new(bed,rock_rng,host)
    slab.build()
    slab.rock.attach(root,"Split",mat)
    var part := root.get_child(0) as MeshInstance3D
    part.set_meta("base",true)
    var grown := {}
    var life := Habitat.new()
    var anchor := bed.anchor()
    var pin := [bed.at(anchor,-0.009),bed.normal(anchor)]
    if spec.twin:
        var echo := mat.duplicate() as ShaderMaterial
        echo.set_shader_parameter("counterpart",true)
        bed.face_sign = -1.0
        rock_rng.state = state
        var second := Strata.new(bed,rock_rng,host)
        second.build()
        second.rock.attach(root,"Counterpart",echo)
        var mate := root.get_child(1) as MeshInstance3D
        mate.set_meta("base",true)
        part.set_meta("edge",slab.rock.points)
        mate.set_meta("edge",second.rock.points)
        _seat_pair(part,mate,dice)
        life.rock.append_array(second.rock.facets(mate.transform))
        grown["fern_pair"] = [[mate.transform*bed.at(anchor,0.009),mate.basis*bed.normal(anchor)]]
        pin = [part.transform*pin[0],part.basis*pin[1]]
        bed.face_sign = 1.0
    life.rock.append_array(slab.rock.facets(part.transform))
    if spec.reprise:
        var leaf := Reprise.new()
        leaf.grow(bed,botany)
        mat.set_shader_parameter("shadow_offset",leaf.shadow)
        var lifted := ShaderMaterial.new()
        lifted.shader = load("res://shaders/astra/fern_cast.gdshader")
        _press(lifted,spec,shift,angle,loss)
        lifted.set_shader_parameter("scan",bed.specimens[0].scan.field)
        leaf.cast.attach(root,"Frond",lifted)
        root.get_child(-1).set_meta("crystal",true)
        life.solids.append_array(leaf.cast.facets())
        grown["fern_reprise"] = [leaf.pin]
    if spec.odd:
        var at := bed.guide*0.31-bed.hinge*0.12
        grown[Atypical.KEY] = [[bed.at(at),bed.normal(at)]]
    if style!=1: grown[BADGES[style][0]] = [pin]
    for guest in guests:
        grown[COMPANY[guest.kind][0]] = [guest.apply(root,mat,life.solids)]
    root.set_meta("astra_genes",_badges(spec))
    root.set_meta("grown",grown)
    root.set_meta("glow",Color(HOSTS[host][3]))
    root.set_meta("palette",BADGES[style][0])
    root.set_meta("astra_palette",BADGES[style][1])
    root.set_meta("composition",HABITS[spec.plan.x])
    root.set_meta("rock_share",share)
    root.set_meta("rock_mineral",["slate","limestone","ironstone"][host])
    if style==4:
        var coating := Rainbow.new()
        coating.area = 1.0
        root.set_meta("irid_area",coating.area)
        root.set_meta("ammolite",spec.rich)
    life.publish(root,bed,part.transform)
    return root
