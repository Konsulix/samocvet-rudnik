## Fossil resin, Whale Cove. Every internal feature is sampled on the
## refracted chord. Generation is independent of the scene and save file.
extends RefCounted

const TITLE := "Amber"
const Shell = preload("res://scripts/astra/amber_shell.gd")
const Motes = preload("res://scripts/astra/amber_motes.gd")
const Bed = preload("res://scripts/astra/amber_bed.gd")
const Atypical = preload("res://scripts/astra/common/atypical.gd")
const RockShare = preload("res://scripts/astra/common/rock_share.gd")
const Enhydro = preload("res://scripts/astra/common/enhydro.gd")
const Iris = preload("res://scripts/astra/common/iris_veil.gd")
const SCAN_DIR := "res://assets/astra/amber_scans/"

enum Habit { PEBBLE, SHARD, RUN, POCKET }
enum Hue { LEMON, HONEY, BRANDY, CHERRY, GREEN, BONE, BLACK, WINE, BLUE }
enum Life { CLEAR, SCAN, FISH, MEDUSA, ETNA, WATER, VEIL, TIDE }
const PALETTE := ["Lemon","Honey","Cognac","Cherry","Green","Bone","Black","Wine","Blue"]
const COLOR_KEYS := ["","","","amber_cherry","amber_green","amber_bone","amber_black","amber_wine","amber_blue"]
const HALOS := [Color("c78429"),Color("c86521"),Color("b64920"),Color("ad2c30"),Color("87a846"),
    Color("e6c594"),Color("995a33"),Color("872348"),Color("3b77b0")]
const DYES := [
    Vector3(0.21,0.85,2.79),Vector3(0.31,1.34,3.73),Vector3(0.74,2.21,4.12),
    Vector3(1.11,3.23,3.67),Vector3(1.52,0.91,2.77),Vector3(0.23,0.48,1.02),
    Vector3(4.65,7.41,9.33),Vector3(0.99,3.27,5.62),Vector3(0.71,2.04,4.12)]
const SPECIALS := {
    Life.FISH: {file="fish", id="amber_fish", title="Time scales", extent=Vector3(1.142,0.666,0.286),
        pin=Vector3(0.119,0.039,0.018)},
    Life.MEDUSA: {file="medusa", id="amber_medusa", title="Air medusa", extent=Vector3(0.79,1.15,0.575),
        pin=Vector3(0.19,0.337,0.43)},
    Life.ETNA: {file="etna", id="hidden_horizon", title="Hidden horizon"},
    Life.WATER: {file="water", id="enhydro", title="Enhydro"},
    Life.VEIL: {file="", id=Iris.KEY, title=Iris.LABEL},
    Life.TIDE: {file="", id="living_tide", title="Living tide"}}

# Snapshot of SpecFlower.INSECTS / BUGS / SPRIGS. The full legacy
# renderer requires the Save and Diag autoloads, absent in a worker or
# in an early SceneTree init. iter2_amber_check compares all three tables
# and checks this selector against the old game for all 2,000 seeds.
const INSECTS := [["wasp", 2.0], ["spider", 1.5], ["beetle", 3.0], ["cicada", 1.5], ["dragonfly", 1.0], ["moth", 1.2],
    ["mantis", 1.0], ["other", 1.2]]
const BUGS := {
    wasp = [["wasp_hornet", "black-tailed hornet"], ["wasp_carpenter", "carpenter bee"]],
    spider = [["spider_argiope", "wasp spider"], ["spider_scorpion", "forest scorpion"], ["spider_scorpion_b", "scorpion"]],
    beetle = [["beetle_longhorn", "blue longhorn beetle"], ["beetle_fruit", "fruit chafer"], ["beetle_tiger", "tiger beetle"],
        ["beetle_stag", "stag beetle"], ["beetle_diving", "diving beetle"], ["beetle_eudicella", "flower beetle"],
        ["beetle_dynastes", "rhinoceros beetle"], ["beetle_cerambyx", "longhorn beetle"]],
    cicada = [["cicada_kaempfer", "cicada"], ["cicada_locust", "migratory locust"]],
    dragonfly = [["dragonfly_demoiselle", "demoiselle"], ["dragonfly_darner", "dragonfly nymph"]],
    moth = [["moth_fritillary", "fritillary caterpillar"], ["moth_tiger", "tiger moth"], ["moth_sphinx", "sphinx moth"],
        ["moth_morpho", "blue morpho"], ["moth_luna", "luna moth"], ["moth_silk", "silk moth"]],
    mantis = [["mantis_korean", "mantis nymph"], ["mantis_stick", "stick insect"]],
    other = [["other_centipede", "centipede"], ["other_bug", "leaf-footed bug"], ["other_snail", "snail"]],
}
## plants held in it (scans too, laid the same way): a sprig in flower (content "flower"), or a leaf, acorns, pine
## cones, a fern frond (content "fern")
const SPRIGS := {
    flower = [["flower_camellia", "camellia sprig"], ["flower_azalea", "azalea"], ["flower_lotus", "lotus"],
        ["flower_plum", "plum blossom"], ["flower_magnolia", "magnolia"]],
    fern = [["leaf_fern", "fern frond"], ["leaf_oak", "oak leaf"], ["leaf_oak_b", "acorns"], ["leaf_pine", "pine cones"]],
}

static func _weighted(items: Array, rng: Rng32) -> String:
    var total := 0.0
    for pair: Array in items: total += pair[1]
    var t := rng.next()*total
    for pair: Array in items:
        t -= pair[1]
        if t<=0.0: return pair[0]
    return items[-1][0]

static func _scan(sd: int, saved: Dictionary) -> Dictionary:
    # Preserve the old roll order for host, content, insect group.
    var r := Rng32.new(sd*2246822519+77)
    r.next()
    var content := _weighted([["insect",7.0],["flower",2.0],["fern",1.5]],r)
    var group := _weighted(INSECTS,r)
    if not saved.is_empty():
        content = String(saved.get("content",content))
        if content=="feather": content = "fern"
        group = String(saved.get("insect",group))
        group = {"fly":"wasp","ant":"wasp","mosquito":"dragonfly"}.get(group,group)
        # Old plant records can contain both the unused bug and the sprig.
        var tag := collection_tag(saved)
        if not tag.is_empty():
            var key := tag.get_slice(":",0)
            var wanted := tag.get_slice(":",1)
            var catalogue: Dictionary = BUGS if key=="bug" else SPRIGS
            for kind: String in catalogue:
                for option: Array in catalogue[kind]:
                    if option[0]==wanted: return _variant(key,option)
    var plant := SPRIGS.has(content)
    var options: Array = SPRIGS[content] if plant else BUGS.get(group,BUGS.beetle)
    var stream := Rng32.new(sd*40503+8191 if plant else sd*69621+4127)
    return _variant("sprig" if plant else "bug",options[int(stream.next()*options.size())])

static func _variant(key: String, option: Array) -> Dictionary:
    var label := String(option[1])
    return {key=key, model=option[0], label=label.left(1).to_upper()+label.substr(1)}

# A tag uses exactly the old ID. Decode a stored badge as well, so future
# changes to draw weights cannot move a previously recorded collection entry.
static func collection_tag(rec: Dictionary) -> String:
    for key in ["sprig","bug"]:
        if not rec.has(key): continue
        var item := String(rec[key]).to_lower()
        var groups: Dictionary = BUGS if key=="bug" else SPRIGS
        for group in groups:
            for pair: Array in groups[group]:
                if item==pair[0] or item==pair[1]:
                    return key+":"+String(pair[0])
    return ""

static func rock_share(sd: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x5D7920A3
    if rng.randf()<0.76: return {"kind":"none","open":0.0}
    return RockShare.roll(sd ^ 0x27db31,Vector3(0.22,0.46,0.66))

static func recipe(sd: int, opts: Dictionary = {}) -> Dictionary:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ 0x5D7920A3
    var u := r.randf()
    var habit := Habit.PEBBLE if u<0.32 else (Habit.SHARD if u<0.56 else (Habit.RUN if u<0.76 else Habit.POCKET))
    var twin := u>=0.668 and u<0.76
    var pigment := r.randf()
    var hue := Hue.LEMON if pigment<0.23 else (Hue.HONEY if pigment<0.66 else (Hue.BRANDY if pigment<0.89 else Hue.CHERRY))
    var draw := r.randf()
    var plan := {habit=habit, form_seed=r.randi(), colour_seed=r.randi(), fossil_seed=r.randi(), bed_seed=r.randi()}
    var coat := r.randf()
    plan.scales = r.randf()<0.24
    var life := Life.CLEAR
    # A single inclusion slot. Preserve the original bell and fish rolls.
    if draw<0.63: life = Life.SCAN
    elif draw<0.69: life = Life.WATER
    elif draw<0.75: life = Life.VEIL
    elif draw>=0.88 and draw<0.90: life = Life.TIDE
    elif draw>=0.90 and draw<0.925: life = Life.ETNA
    elif draw>=0.925 and draw<0.945: life = Life.MEDUSA
    elif draw>=0.945 and draw<0.964: life = Life.FISH
    var saved: Dictionary = opts.get("fossil",opts)
    var legacy := saved.has("bug") or saved.has("sprig") or saved.has("content")
    if legacy: life = Life.SCAN
    var original := life in [Life.MEDUSA,Life.FISH]
    if not original and life!=Life.ETNA and life!=Life.TIDE:
        if coat<0.066 and not legacy: hue = Hue.BONE
        elif coat>=0.066 and coat<0.114 and not legacy: hue = Hue.BLACK
        elif coat>=0.114 and coat<0.19: hue = Hue.GREEN
        elif coat>=0.19 and coat<0.255: hue = Hue.WINE
        elif coat>=0.255 and coat<0.33: hue = Hue.BLUE
    var opaque := hue in [Hue.BONE,Hue.BLACK]
    if opaque: life = Life.CLEAR
    var odd := Atypical.choose(u,0.602,0.066,[1,2],0) if not original else 0
    var film := r.randf()<0.069 and not original and hue!=Hue.BLUE and life!=Life.VEIL
    var zoned := r.randf()<0.084 and not original and not opaque
    var badges := {}
    if life==Life.SCAN:
        plan.scan = _scan(sd,saved if legacy else {})
        badges[plan.scan.key] = plan.scan.label
    elif SPECIALS.has(life):
        badges[SPECIALS[life].id] = SPECIALS[life].title
    if not COLOR_KEYS[hue].is_empty(): badges[COLOR_KEYS[hue]] = PALETTE[hue]
    if odd: badges[Atypical.KEY] = Atypical.LABEL
    if zoned: badges.zoned = "Zoned"
    if film: badges.irid = "Rainbow film"
    plan.merge({life=life,hue=hue,opaque=opaque,twin=twin,odd=odd,film=film,zoned=zoned,
        badges=badges,share=rock_share(sd),integ=clampi(int(opts.get("integ",100)),0,100)})
    return plan

static func genes(sd: int) -> Dictionary:
    return recipe(sd).badges

static func _resin(shell: Shell, plan: Dictionary) -> ShaderMaterial:
    var r := RandomNumberGenerator.new()
    r.seed = plan.colour_seed
    var m := ShaderMaterial.new()
    match plan.life:
        Life.MEDUSA: m.shader = load("res://shaders/astra/amber_medusa.gdshader")
        Life.FISH: m.shader = load("res://shaders/astra/amber_fish.gdshader")
        Life.ETNA: m.shader = load("res://shaders/astra/amber_etna.gdshader")
        Life.WATER: m.shader = load("res://shaders/astra/amber_water.gdshader")
        Life.SCAN: m.shader = load("res://shaders/astra/amber_scan.gdshader")
        _: m.shader = load("res://shaders/astra/amber.gdshader")
    m.set_shader_parameter("fields",load("res://assets/astra/amber_fields.png"))
    m.set_shader_parameter("boundary",shell.boundary)
    m.set_shader_parameter("radius",shell.radius)
    m.set_shader_parameter("pose",shell.pose)
    m.set_shader_parameter("wear",shell.age)
    m.set_shader_parameter("heel",Vector4(shell.crust.x,shell.crust.y,shell.crust.z,shell.raw))
    m.set_shader_parameter("dye",DYES[plan.hue]*r.randf_range(0.87,1.14)/pow(shell.radius.z,0.63))
    m.set_shader_parameter("offset",Vector2(r.randf(),r.randf()))
    m.set_shader_parameter("slope",r.randf_range(-0.74,0.74))
    m.set_shader_parameter("milk",r.randf_range(0.01,0.17))
    m.set_shader_parameter("resin_hue",plan.hue)
    m.set_shader_parameter("zoned",plan.zoned)
    m.set_shader_parameter("irid_area",r.randf_range(0.19,0.47) if plan.film else 0.0)
    m.set_shader_parameter("damage",shell.damage)
    if plan.life==Life.VEIL:
        Iris.bind(m,&"veils",&"etchings")
        m.set_shader_parameter("iris",true)
    if plan.life==Life.TIDE: m.set_shader_parameter("living",true)
    return m

static func _bend(p: Vector3, bend: Vector2, kind: int) -> Vector3:
    if kind==Life.FISH: return p-Vector3(0,bend.x,bend.y)*(p.x*p.x-0.18)
    var fall := minf(0.0,p.y-0.32)
    return p-Vector3(bend.x,0,bend.y)*fall*fall

static func _included(shell: Shell, plan: Dictionary, m: ShaderMaterial, grown: Dictionary) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = plan.fossil_seed
    var sign_x := -1.0 if r.randf()<0.5 else 1.0
    var roll := sign_x*r.randf_range(0.17,0.86)
    var orientation := Basis.from_euler(Vector3(r.randf_range(-0.34,0.21),r.randf_range(-0.39,0.39),roll))
    var center := Vector3(r.randf_range(-0.1,0.1),r.randf_range(-0.05,0.1),r.randf_range(0.14,0.29))*shell.radius
    var size := minf(shell.radius.x,1.07)*r.randf_range(0.49,0.565)
    var flex := Vector2.ZERO
    var texture: Texture3D
    var key: String
    var extent: Vector3
    var target: Vector3
    var samples := PackedVector3Array()
    if plan.life==Life.SCAN:
        key = plan.scan.key
        texture = load(SCAN_DIR+String(plan.scan.model)+".res")
        extent = texture.get_meta("extent")
        target = texture.get_meta("pin")
        m.set_shader_parameter("pitch",texture.get_meta("pitch"))
        var wing: bool = String(plan.scan.model).begins_with("moth_") and plan.scan.model!="moth_fritillary"
        var turn := 0.5*PI if wing or plan.scan.model=="dragonfly_demoiselle" else 0.0
        if plan.habit==Habit.RUN:
            turn = 0.5*PI if extent.x>extent.y else 0.0
        elif extent.y>extent.x*1.35:
            turn = 0.5*PI
        if plan.scan.model in ["other_snail","cicada_locust","wasp_hornet","mantis_stick"]:
            turn = 0.5*PI if plan.habit==Habit.RUN else 0.0
        var tilt := turn-shell.pose.get_euler().z*0.68+roll*(0.39 if wing else 0.8)
        orientation = Basis.from_euler(Vector3(r.randf_range(-0.25,0.14),r.randf_range(-0.22,0.23),tilt))
        size = r.randf_range(1.02,1.26)*minf(1.19,0.33+0.69*shell.radius.x)
        center *= Vector3(0.63,0.61,0.71)
        if plan.habit==Habit.POCKET:
            center.y += 0.07
            size *= 0.88
        if plan.habit==Habit.RUN: center.y -= 0.07
        for q: Vector3 in texture.get_meta("envelope"):
            samples.append(orientation*q)
    else:
        var info: Dictionary = SPECIALS[plan.life]
        key = info.id
        texture = load("res://assets/astra/amber_%s.res" % info.file)
        extent = info.extent
        # Keep the draws and the relative pose of both original wonders.
        r.randf()
        var bank := r.randf_range(0.07,0.61) if plan.life==Life.MEDUSA else r.randf_range(0.13,0.51)
        if plan.life==Life.FISH and plan.habit==Habit.RUN: bank += 0.57
        var tilt := -shell.pose.get_euler().z*(0.62 if plan.life==Life.MEDUSA else 0.55)+sign_x*bank
        orientation = Basis.from_euler(Vector3(r.randf_range(-0.25,0.34),r.randf_range(-0.36,0.41),tilt))
        orientation = orientation*Basis.from_scale(Vector3(sign_x,1,1))
        center.x *= 0.62
        center.y *= 0.66
        size = minf(1.0,0.59+shell.radius.x*0.42)*r.randf_range(0.5,0.61)
        if plan.life==Life.MEDUSA:
            size *= 1.14
            center.y *= 0.36
            center.z *= 0.31
            m.set_shader_parameter("tint",r.randf())
        else:
            size = minf(1.22,shell.radius.x)*r.randf_range(0.598,0.681)
            center.y *= 0.31
            center.z *= 0.5
            if plan.habit==Habit.RUN:
                size *= 1.18
                center.y -= 0.044
            elif plan.habit==Habit.POCKET:
                size = minf(size,0.594*shell.radius.x)
                center.x *= 0.36
                center.y += 0.031
                var support := Bed.profile(RandomNumberGenerator.new(),plan.bed_seed)
                if support.wrap:
                    center.x -= 0.074*support.side*shell.radius.x
                    size *= 0.94
            m.set_shader_parameter("tint",r.randf())
            var dip := (Basis(Vector3.RIGHT,0.18)*shell.pose*orientation).x.z
            m.set_shader_parameter("dip",dip+r.randf_range(-0.066,0.098))
        flex = Vector2(r.randf_range(-0.16,0.16),r.randf_range(-0.069,0.069))
        flex = Vector2(flex.x-0.085,flex.y*1.41) if plan.life==Life.MEDUSA else Vector2(flex.x*1.37,flex.y*1.88)
        target = _bend(info.pin,flex,plan.life)
        for q: Vector3 in texture.get_meta("envelope"):
            samples.append(orientation*_bend(q*extent,flex,plan.life))
        m.set_shader_parameter("flex",flex)
    if plan.habit==Habit.RUN:
        center.y -= 0.117
        center.x *= 0.65
    for pass_i in 6:
        var outer := 0.0
        for sample in samples:
            outer = maxf(outer,shell.relative_depth(center+sample*size))
        if outer<=0.942: break
        center.z *= 0.89
        size *= clampf(0.931/outer,0.68,0.998)
    m.set_shader_parameter("guest",1)
    m.set_shader_parameter("amber_fossil",texture)
    m.set_shader_parameter("extent",extent)
    m.set_shader_parameter("attitude",orientation)
    m.set_shader_parameter("anchor",center)
    m.set_shader_parameter("size",size)
    grown[key] = [[shell.pose*(center+orientation*target*size),shell.pose*Vector3.BACK]]

static func _water(root: Enhydro, shell: Shell, plan: Dictionary, m: ShaderMaterial, grown: Dictionary) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = plan.fossil_seed
    var bounds: Array[Plane] = []
    # Inset support planes keep the whole moving bubble and any satellite
    # pockets inside the same shell in all four damage states.
    for i in 42:
        var y := (i+0.5)/21.0-1.0
        var h := sqrt(1.0-y*y)
        var v := Vector3(cos(i*2.39996)*h,y,sin(i*2.39996)*h)
        var n := v/shell.radius
        var limit := minf(0.81,1.0/shell.relative_depth(v*shell.radius)-0.07)
        bounds.append(Plane((shell.pose*n).normalized(),limit/n.length()))
    root.shape(bounds,1.0,r.randf(),r.randf(),1.0,shell.pose)
    root.seal(m)
    var spin := shell.pose.get_rotation_quaternion()
    m.set_shader_parameter("spin",Vector4(spin.x,spin.y,spin.z,spin.w))
    m.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    grown.enhydro = [[root.origin,shell.pose*Vector3.BACK]]

static func _horizon(shell: Shell, plan: Dictionary, m: ShaderMaterial, grown: Dictionary) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = plan.fossil_seed
    var basis := Basis(Vector3.BACK,r.randf_range(-0.09,0.09)-shell.pose.get_euler().z)
    var size := minf(shell.radius.x,shell.radius.y)*1.055
    var center := Vector3(0,-0.13 if plan.habit==Habit.RUN else 0.027,0.03)
    m.set_shader_parameter("setting",basis)
    m.set_shader_parameter("etna_span",size)
    m.set_shader_parameter("etna_center",center)
    m.set_shader_parameter("variation",Vector4(r.randf(),r.randf(),r.randf(),r.randf()))
    m.set_shader_parameter("organ",load("res://assets/astra/amber_etna.png"))
    m.set_shader_parameter("skin",load("res://assets/astra/amber_ash.png"))
    grown.hidden_horizon = [[shell.pose*(center+basis*Vector3(-0.06,0.1,0)*size),shell.pose*Vector3.BACK]]

static func build(sd: int, opts: Dictionary = {}) -> Node3D:
    var plan := recipe(sd,opts)
    var shell := Shell.new(plan)
    shell.make_mesh()
    var root: Node3D = Enhydro.new() if plan.life==Life.WATER else Node3D.new()
    root.name = TITLE
    var stone := MeshInstance3D.new()
    stone.name = "Resin"
    var m := _resin(shell,plan)
    shell.mesh.surface_set_material(0,m)
    stone.mesh = shell.mesh
    stone.set_meta("crystal",true)
    root.add_child(stone)
    var grown := {}
    if plan.life in [Life.SCAN,Life.MEDUSA,Life.FISH]:
        _included(shell,plan,m,grown)
        if plan.life==Life.SCAN:
            root.set_meta(plan.scan.key,plan.scan.model)
            root.set_meta("collection_tag",String(plan.scan.key)+":"+String(plan.scan.model))
    elif plan.life==Life.WATER:
        _water(root as Enhydro,shell,plan,m,grown)
    elif plan.life==Life.ETNA:
        _horizon(shell,plan,m,grown)
    elif plan.life==Life.VEIL:
        grown.iris_veil = [[shell.pose*Vector3(0,0.065,0),shell.pose*Vector3.BACK]]
    elif plan.life==Life.TIDE:
        grown.living_tide = [shell.pin(Vector3(0.19,-0.19,0.91))]
    if not plan.opaque:
        Motes.new().populate(plan,shell,m,plan.life==Life.CLEAR)
    if plan.habit==Habit.POCKET:
        Bed.new().attach(root,plan.bed_seed,shell,m,plan.share)
    if not COLOR_KEYS[plan.hue].is_empty():
        grown[COLOR_KEYS[plan.hue]] = [shell.pin(Vector3(-0.67,0.69,0.47) if plan.hue==Hue.BLUE else Vector3(0.57,0.23,0.74))]
    if plan.odd: grown.atypical = [shell.pin(Vector3(0.22,0.83,0.47))]
    if plan.film: grown.irid = [shell.pin(Vector3(-0.62,0.32,0.74))]
    if plan.zoned:
        var slope: float = m.get_shader_parameter("slope")
        grown.zoned = [shell.pin(Vector3(0.32,-0.26-slope*0.32,0.78))]
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",grown)
    root.set_meta("glow",HALOS[plan.hue])
    root.set_meta("astra_palette",PALETTE[plan.hue])
    root.set_meta("astra_tint",PALETTE[plan.hue])
    root.set_meta("rock_share",plan.share)
    var volume := shell.volume*1.47
    var rock := float(root.get_meta("rock_volume",0.0))*1.47
    var box := stone.get_aabb()
    if root.get_child_count()>1: box = box.merge((root.get_child(1) as MeshInstance3D).get_aabb())
    root.set_meta("mass",{rock=rock,min=volume,span=box.get_longest_axis_size(),units=volume*1.1+rock*2.7})
    return root
