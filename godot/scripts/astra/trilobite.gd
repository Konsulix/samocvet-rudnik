extends RefCounted

const TITLE := "Trilobite"
const Testa = preload("res://scripts/astra/trilobite_mesh.gd")
const Shell = preload("res://scripts/astra/trilobite_shell.gd")
const Growth = preload("res://scripts/astra/trilobite_growth.gd")
const Bed = preload("res://scripts/astra/trilobite_bed.gd")
const Delta = preload("res://scripts/astra/trilobite_delta.gd")
const Molt = preload("res://scripts/astra/trilobite_molt.gd")
const Watch = preload("res://scripts/astra/trilobite_watch.gd")
const RockShare = preload("res://scripts/astra/common/rock_share.gd")
const Atypical = preload("res://scripts/astra/common/atypical.gd")
const Nodule = preload("res://scripts/astra/trilobite_nodule.gd")
const Deposits = preload("res://scripts/astra/trilobite_deposits.gd")
const LITHOLOGY := ["Carbon shale", "Pyrite", "Honey calcite", "Black opal"]
const PALETTE := ["carbon","pyrite","honey_calcite","black_opal"]
const GLOW := ["ab794b","6a466f","547690","315882"]
const LAYOUT := ["slab","free","nursery","enrolled","rising","split_nodule"]
enum Pose { SLAB, FREE, PAIR, ROLL, ARCH, SPLIT }
enum Myth { NONE, FLIGHT, AMMON, JANUS, DELTA, MOLT, WATCH }

class Plan:
    var mineral := 0
    var composition := Pose.SLAB
    var myth := Myth.NONE
    var thorns := false
    var fault := false
    var host := 0
    var wear := 0.0
    var labels := {}
    var anchors := {}
    var share := {}
    var preservation := 100
    var film := 0.0

# Natural preservation and the condition of the find resolve to ONE number.
# Each tier reduces the intact yield above 42%. Never roll a second fracture.
static func preservation(seed_v: int, integ := 100) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x5c7319
    var surviving := pow(rng.randf(),0.55)
    var condition := 1.0
    var q := clampi(integ,0,100)
    if q<50: condition = lerpf(0.0,0.38,q/49.0)
    elif q<70: condition = lerpf(0.47,0.66,(q-50)/19.0)
    elif q<88: condition = lerpf(0.73,0.86,(q-70)/17.0)
    return 42+roundi(58.0*surviving*condition)

# Roll everything before sculpting. Whether the shell grew a deposit
# depends only on the unexcavated fossil, never on a later repair.
static func plan(seed_v: int, opts: Dictionary = {}) -> Plan:
    var out := Plan.new()
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x7ab41d
    var dice := rng.randf()
    out.mineral = 0 if dice < 0.39 else (1 if dice<0.64 else (2 if dice<0.84 else 3))
    var m := rng.randf()
    if m<0.025:
        out.myth = Myth.FLIGHT
        out.composition = Pose.FREE
        out.labels.trilo_flight = "Stone wings"
    elif m<0.050:
        out.myth = Myth.AMMON
        out.composition = Pose.FREE
        out.labels.trilo_ammon = "Ammon's crown"
    elif m<0.075:
        out.myth = Myth.WATCH
        out.composition = Pose.FREE
        out.labels.trilo_watch = "Tail eye"
    elif m<0.139:
        out.myth = Myth.JANUS
        out.composition = Pose.SLAB if rng.randf()<0.72 else Pose.FREE
        out.labels.twin = "Twin · Janus"
    elif Atypical.choose(m,0.139,0.063,[Myth.DELTA],Myth.NONE)==Myth.DELTA:
        out.myth = Myth.DELTA
        out.composition = Pose.FREE
        out.labels[Atypical.KEY] = Atypical.LABEL+" · Three tails"
    elif m<0.261:
        out.myth = Myth.MOLT
        out.composition = Pose.FREE
        out.labels.phantom = "Phantom · Nested molts"
    else:
        var habit := rng.randf()
        if habit<0.371: out.composition = Pose.SLAB
        elif habit<0.544: out.composition = Pose.FREE
        elif habit<0.656: out.composition = Pose.PAIR
        elif habit<0.773: out.composition = Pose.ROLL
        elif habit<0.886: out.composition = Pose.ARCH
        else: out.composition = Pose.SPLIT
        out.thorns = out.composition in [Pose.SLAB,Pose.FREE,Pose.ARCH] and rng.randf()<0.29
    var lith := rng.randf()
    match out.mineral:
        0: out.host = 0 if lith<0.83 else 2
        1: out.host = 1 if lith<0.85 else 2
        2: out.host = 1 if lith<0.51 else 2
        3: out.host = 0 if lith<0.44 else (1 if lith<0.68 else 2)
    if out.composition in [Pose.SLAB,Pose.PAIR] and out.mineral in [0,3]:
        out.fault = rng.randf()<0.34
    if out.mineral==1: out.labels.trilo_pyrite = LITHOLOGY[1]
    if out.mineral==3: out.labels.trilo_opal = LITHOLOGY[3]
    if out.thorns: out.labels.trilo_thorns = "Long spines"
    if out.composition==Pose.PAIR and not opts.get("companions",true):
        out.composition = Pose.SLAB
    match out.composition:
        Pose.PAIR: out.labels.trilo_pair = "Nursery"
        Pose.ROLL: out.labels.trilo_roll = "Enrolled"
        Pose.ARCH: out.labels.trilo_arch = "Rising"
        Pose.SPLIT: out.labels.trilo_split = "Split nodule"
    out.share = RockShare.roll(seed_v ^ 0x71a519,Vector3(0.30,0.34,0.51))
    if out.composition==Pose.FREE: out.share = {kind="none",open=0.0}
    elif out.composition==Pose.ROLL: out.share = {kind="compact",open=0.0}
    var natural := preservation(seed_v)
    out.preservation = preservation(seed_v,int(opts.get("integ",100)))
    out.wear = (100-out.preservation)/58.0
    rng.seed = seed_v ^ 0x3ced115
    if out.myth==Myth.NONE and out.composition in [Pose.SLAB,Pose.FREE,Pose.PAIR,Pose.ARCH]:
        if natural<=87 and rng.randf()<0.21: out.labels.druzy = "Druzy"
        if out.mineral in [0,2] and rng.randf()<0.21: out.labels.silver = "Silver"
    if out.mineral!=3 and out.labels.size()<5 and rng.randf()<0.126:
        out.film = rng.randf_range(0.24,0.63)
        out.labels.irid = "Rainbow film"
    return out

static func genes(seed_v: int, opts: Dictionary = {}) -> Dictionary:
    return plan(seed_v,opts).labels

static func rock_share(seed_v: int) -> Dictionary:
    return plan(seed_v).share

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x94a517
    var find := plan(seed_v,opts)
    var skin: Testa
    match find.myth:
        Myth.DELTA: skin = Delta.new()
        Myth.MOLT: skin = Molt.Cast.new()
        _: skin = Testa.new()
    skin.setup(seed_v,0.0025+find.wear*0.017)
    var shell := Shell.new()
    shell.configure(skin,rng)
    shell.damage = find.wear
    shell.inclusions = find.labels.has("druzy")
    shell.replacement = find.labels.has("silver")
    if find.myth==Myth.NONE and find.composition!=Pose.ROLL:
        shell.vary(seed_v)
    shell.thorns = find.thorns
    shell.janus = find.myth==Myth.JANUS
    skin.sway = rng.randf_range(-0.082,0.082)
    skin.skew = rng.randf_range(-0.07,0.07)
    skin.crush = rng.randf_range(0.78,1.16)
    var side := -1 if rng.randf()<0.5 else 1
    var roll := side*rng.randf_range(0.36,1.16)
    var pitch := rng.randf_range(-0.31,0.10)
    var yaw := rng.randf_range(-0.35,0.35)
    if find.myth in [Myth.FLIGHT,Myth.AMMON]:
        roll = side*rng.randf_range(0.055,0.42)
        yaw *= 0.79
        pitch = rng.randf_range(-0.31,-0.12)
        shell.cheek = rng.randf_range(0.28,0.49)
    elif find.myth==Myth.DELTA:
        roll = side*rng.randf_range(0.11,0.46)
        yaw *= 0.66
        pitch = rng.randf_range(-0.19,0.06)
        skin.sway *= 0.33
    elif find.myth==Myth.MOLT:
        roll = side*rng.randf_range(0.19,0.87)
        yaw *= 0.46
        pitch = rng.randf_range(-0.25,-0.05)
    elif find.myth==Myth.WATCH:
        roll = side*rng.randf_range(0.19,0.84)
        yaw *= 0.56
        pitch = rng.randf_range(-0.31,-0.12)
    var matrix: Bed
    var halves: Nodule
    var breadth := 1.0
    if find.share.kind=="wide": breadth = 1.17
    elif find.share.kind=="compact": breadth = 0.91
    if find.composition in [Pose.SLAB,Pose.PAIR,Pose.ARCH]:
        matrix = Bed.new()
        matrix.configure(rng,find.host)
        matrix.r = Vector2(shell.width*rng.randf_range(1.02,1.13),rng.randf_range(1.51,1.68))
        var tilt := side*rng.randf_range(0.21,0.49)
        matrix.pose.basis = Basis(Vector3.RIGHT,pitch+0.12)*Basis(Vector3.UP,tilt)*Basis(Vector3.BACK,roll)
        skin.pose = matrix.pose*Transform3D(Basis(Vector3.BACK,rng.randf_range(-0.14,0.14)),Vector3(0,0,-0.019))
        skin.bend = rng.randf_range(0.005,0.044)
        if find.composition==Pose.PAIR:
            matrix.r = Vector2(1.49,1.66)
            skin.pose = matrix.pose*Transform3D(Basis(Vector3.BACK,0.085*side),Vector3(-0.43*side,0.036,-0.018))
        elif find.composition==Pose.ARCH:
            matrix.r = Vector2(rng.randf_range(0.90,1.04),0.93)
            matrix.center = Vector2(0,-0.61)
            matrix.lift = 0.23
            matrix.pose.basis = Basis(Vector3.BACK,side*rng.randf_range(0.38,0.66))*Basis(Vector3.UP,-0.368*side)*Basis(Vector3.RIGHT,-1.245)
            skin.pose = matrix.pose*Transform3D(Basis(Vector3.RIGHT,0.50),Vector3(0,0,0.214))
            skin.bend = -0.52
        matrix.r *= Vector2(breadth,lerpf(1.0,breadth,0.63))
        if find.composition==Pose.PAIR:
            matrix.r.x = maxf(matrix.r.x,0.53+shell.width*0.98)
        matrix.sculpt()
    elif find.composition==Pose.SPLIT:
        halves = Nodule.new()
        halves.place(rng,skin,find.host,shell.width,breadth)
        skin.crush *= 0.82
        skin.sway *= 0.35
    elif find.composition==Pose.ROLL:
        shell.cheek = 0.18
        skin.sway *= 0.42
        skin.bend = rng.randf_range(2.035,2.24)
        skin.crush *= 0.79
        skin.pose.basis = Basis(Vector3.BACK,side*rng.randf_range(0.23,0.73))*Basis(Vector3.UP,side*rng.randf_range(0.62,1.05))*Basis(Vector3.RIGHT,1.03)
        matrix = Bed.new()
        matrix.configure(rng,find.host)
        var radius := 1.0/skin.bend
        matrix.pose = skin.pose*Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(0,0,-radius))
        matrix.nodule(radius,shell.width*0.56)
    else:
        skin.bend = rng.randf_range(0.17,0.56)
        skin.pose.basis = Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)*Basis(Vector3.UP,yaw)
    var instar: Testa
    var watch: Watch
    match find.myth:
        Myth.DELTA:
            skin.bend *= 0.54
            find.anchors.atypical = (skin as Delta).fork(shell)
        Myth.MOLT:
            skin.bend *= 0.65
            instar = Molt.layers(shell,seed_v)
            # With a mineral badge the callout starts below the find.
            find.anchors.phantom = shell.pins.instar if find.mineral in [1,3] else shell.pins.molt
        Myth.WATCH:
            skin.bend *= 0.32
            watch = Watch.new()
            find.anchors.trilo_watch = watch.sculpt(shell)
        _: shell.sculpt()
    match find.myth:
        Myth.FLIGHT:
            find.anchors.trilo_flight = Growth.flight(shell)
        Myth.AMMON:
            find.anchors.trilo_ammon = Growth.ammon(shell)
        Myth.JANUS:
            find.anchors.twin = shell.pins.janus
    if find.mineral in [1,3]:
        var key := "trilo_pyrite" if find.mineral==1 else "trilo_opal"
        find.anchors[key] = shell.pins.crown if find.composition==Pose.ROLL else shell.pins.rachis
    if find.thorns:
        find.anchors.trilo_thorns = Growth.spines(shell)
    match find.composition:
        Pose.ROLL: find.anchors.trilo_roll = shell.pins.curve
        Pose.ARCH: find.anchors.trilo_arch = shell.pins.brow
        Pose.PAIR:
            var other := Shell.new()
            other.configure(skin,rng,true)
            other.damage = find.wear*0.72
            var twist := PI+side*rng.randf_range(-0.47,0.12)
            var scale_v := rng.randf_range(0.456,0.527)
            skin.pose = matrix.pose * Transform3D(Basis(Vector3.BACK,twist)*scale_v,Vector3(0.876*side,rng.randf_range(-0.48,0.29),0.008))
            skin.bend = 0.005
            other.sculpt()
            find.anchors.trilo_pair = other.pins.rachis
    if find.mineral==1: Growth.pyritise(skin,seed_v)
    var mat := material(find.mineral,find.wear,rng)
    if find.composition in [Pose.SLAB,Pose.PAIR,Pose.SPLIT]:
        var layer := halves.positive if halves else matrix
        var n := layer.pose.basis.z
        mat.set_shader_parameter("bedding",Vector4(n.x,n.y,n.z,-n.dot(layer.pose.origin)))
        mat.set_shader_parameter("silt",Color(Bed.PALETTE[find.host][0]))
    if find.fault:
        matrix.split(skin,mat,skin.p[shell.pins.vein],rng)
    if find.film>0.0:
        var at: int = shell.pins.brow
        find.anchors.irid = at
        mat.set_shader_parameter("irid_area",find.film)
        mat.set_shader_parameter("film_origin",skin.p[at])
    var sites := {}
    var trace := Deposits.grow(root,shell,seed_v,mat,find.labels,sites)
    skin.emit(root,"Testa",mat)
    var volume := skin.volume()
    var dense := volume*float([2.68,5.0,2.71,2.1][find.mineral])
    if instar:
        var fill := 2 if find.mineral in [0,3] else 0
        var inner := material(fill,find.wear*0.72,rng)
        inner.set_shader_parameter("molt",true)
        instar.emit(root,"Instar",inner)
        var v := instar.volume()
        volume += v
        dense += v*2.7
    if watch:
        watch.emit(root,find.mineral,rng)
        volume += watch.cap_volume
        dense += watch.cap_volume*2.71
    var host_volume := 0.0
    if matrix:
        matrix.emit(root,skin)
        host_volume = matrix.rock.volume()
    if halves:
        halves.sculpt(root,skin)
        sites.trilo_split = [halves.pin]
        host_volume = halves.positive.rock.volume()+halves.negative.rock.volume()
    for key in find.anchors:
        var k: int = find.anchors[key]
        sites[key] = [[skin.p[k],skin.n[k]]]
    var bounds := AABB()
    for part: MeshInstance3D in root.get_children():
        bounds = bounds.merge(part.get_aabb()) if bounds.has_volume() else part.get_aabb()
    var rock := host_volume*1.47
    root.set_meta("mass",{rock=rock,min=(dense+trace)/2.7,units=rock*2.7+dense+trace,
        span=bounds.get_longest_axis_size(),shell_volume=volume,rock_volume=host_volume})
    root.set_meta("rock_share",find.share)
    if host_volume>0.0: root.set_meta("rock_mineral",["limestone","shale","siltstone"][find.host])
    root.set_meta("astra_genes",find.labels)
    root.set_meta("grown",sites)
    root.set_meta("palette",PALETTE[find.mineral])
    root.set_meta("astra_palette",LITHOLOGY[find.mineral])
    root.set_meta("astra_tint",LITHOLOGY[find.mineral])
    root.set_meta("composition",LAYOUT[find.composition])
    root.set_meta("keep",find.preservation*0.01)
    root.set_meta("preserved",find.preservation)
    root.set_meta("preservation_label","Preserved %d%%" % find.preservation)
    root.set_meta("spar_vein",find.fault)
    root.set_meta("glow",Color(GLOW[find.mineral]))
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.64)
    return root

static func material(mineral: int, wear: float, rng: RandomNumberGenerator) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/trilobite.gdshader")
    mat.set_shader_parameter("fields",load("res://assets/astra/trilobite_spar.png"))
    mat.set_shader_parameter("mineral",mineral)
    mat.set_shader_parameter("offset",Vector3(rng.randf(),rng.randf(),rng.randf())*6.4)
    mat.set_shader_parameter("worn",wear)
    var lens_a := Color(["e7b66a","54a9aa","aa7244","eaca8c"][mineral])
    var lens_b := Color(["aac5c5","9bb5bd","708580","e99b46"][mineral])
    mat.set_shader_parameter("lens",lens_a.lerp(lens_b,rng.randf()))
    mat.set_shader_parameter("fire",rng.randf_range(-36.0,56.0))
    return mat
