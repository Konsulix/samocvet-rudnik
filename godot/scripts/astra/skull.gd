## A weak seam opens in the bone and feeds a vein of native mineral.
extends RefCounted

const TITLE := "Skull"
const Scan := preload("res://scripts/astra/skull_scan.gd")
const Growth := preload("res://scripts/astra/skull_growth.gd")
# Keep this order in sync with skull.gdshader.
const SKINS := ["bone","nacre","gilt","kintsugi","glass","agate","opal","pyrite","geode","copper","silver","gold"]
const COATS := ["Magpie","Starling","Pheasant","Peacock","Owl"]
const GRADES := ["Pristine","Fine","Chipped","Damaged"]
const BEAST_NAMES := {"trex":"T. rex", "musk_ox":"Musk ox"}
const BITES := ["wolf","trex","alligator"]
# The original seed stream has nine slots. The mine passes newer species explicitly.
const OLD_ADIT := ["amethyst2","quartz","smoky","fluorite","garnet","gold","alexandrite","calcite","pyrite"]

# Label, species gene and chip (empty for layout only), colour in the fracture, studio glow.
const MINERALS := {
    "celestine":["Celestine","","",Vector3(.055,.122,.184),Color(.27,.41,.58)],
    "trilobite":["Trilobite","","",Vector3(.105,.097,.083),Color(.35,.32,.28)],
    "ammonite":["Ammonite","","",Vector3(.089,.061,.037),Color(.41,.33,.23)],
    "wood":["Petrified Wood","","",Vector3(.164,.074,.031),Color(.51,.26,.18)],
    "amber":["Amber","","",Vector3(.213,.087,.024),Color(.56,.295,.12)],
    "opal":["Precious Opal","","",Vector3(.067,.143,.173),Color(.23,.37,.45)],
    "selenite":["Selenite","","",Vector3(.107,.096,.073),Color(.42,.41,.38)],
    "amethyst2":["Amethyst","","",Vector3(.11,.047,.16),Color(.39,.25,.54)],
    "quartz":["Quartz","scepter","Scepter",Vector3(.094,.135,.164),Color(.25,.39,.54)],
    "smoky":["Smoky quartz","morion","Morion",Vector3(.072,.037,.021),Color(.48,.32,.23)],
    "fluorite":["Fluorite","hopper","Hopper",Vector3(.035,.124,.116),Color(.20,.45,.43)],
    "garnet":["Garnet","","",Vector3(.134,.033,.031),Color(.49,.16,.22)],
    "gold":["Gold","wire","Wire curls",Vector3(.128,.064,.016),Color(.52,.35,.15)],
    "alexandrite":["Alexandrite","","",Vector3(.023,.129,.11),Color(.18,.43,.42)],
    "calcite":["Calcite","iceland_spar","Iceland spar",Vector3(.19,.124,.083),Color(.51,.36,.25)],
    "pyrite":["Pyrite","sun","Pyrite sun",Vector3(.132,.091,.043),Color(.42,.33,.18)],
    "nativecu":["Native Copper","","",Vector3(.116,.048,.025),Color(.50,.25,.16)],
    "chrysocolla":["Chrysocolla","","",Vector3(.018,.115,.120),Color(.11,.37,.45)],
    "malachite":["Malachite","","",Vector3(.012,.090,.042),Color(.16,.40,.25)],
    "emerald":["Emerald","","",Vector3(.011,.084,.057),Color(.11,.41,.30)],
    "aquamarine":["Aquamarine","","",Vector3(.052,.144,.171),Color(.19,.42,.55)],
    "cuprite":["Cuprite","","",Vector3(.113,.025,.019),Color(.44,.18,.20)],
    "azurite":["Azurite","","",Vector3(.014,.040,.141),Color(.20,.30,.57)],
    "hauyne":["Haüyne","","",Vector3(.013,.038,.158),Color(.16,.31,.60)],
    "hematite":["Hematite","","",Vector3(.094,.044,.032),Color(.33,.30,.39)],
    "realgar":["Realgar","","",Vector3(.164,.027,.009),Color(.55,.18,.09)],
    "olivine":["Olivine","","",Vector3(.078,.103,.015),Color(.36,.46,.16)],
    "fulgurite":["Fulgurite","","",Vector3(.044,.092,.098),Color(.18,.39,.43)],
    "obsidian":["Obsidian","","",Vector3(.027,.023,.042),Color(.28,.33,.46)],
    "aragonite":["Aragonite","","",Vector3(.091,.119,.135),Color(.32,.42,.51)],
    "sulphur":["Sulphur","","",Vector3(.158,.103,.009),Color(.55,.39,.11)],
    "rhodochrosite":["Rhodochrosite","","",Vector3(.117,.021,.047),Color(.5,.18,.27)],
    "fern":["Fossil Fern","","",Vector3(.054,.074,.069),Color(.22,.33,.31)],
    "agate":["Svalbard Agate","","",Vector3(.028,.071,.129),Color(.21,.37,.53)],
    "sphalerite":["Sphalerite","","",Vector3(.102,.036,.027),Color(.51,.17,.13)],
    "galena":["Galena","","",Vector3(.047,.059,.095),Color(.22,.31,.40)],
    "barite":["Barite","","",Vector3(.089,.111,.144),Color(.22,.39,.56)],
    "siderite":["Siderite","","",Vector3(.116,.059,.022),Color(.49,.29,.16)],
}

# (22.12, owner) A skull with a crown of crystals, crystals in its sockets and crystal teeth is a King, any two of them a
# Prince: a name for what the roll has already built, nothing is rolled for it. A crown is the form that stands over the
# brow on both sides (the pair of horns, the ring); the ridge runs down the face and the tuft leans to one side. Garnets
# lie flat on the bone in any form: no crown.
const CROWNS := ["twins","halo"]

# What makes it royal, as `marks` name them: form (the crown), iris (the sockets), crystal_teeth or maw.
static func regalia(g: Dictionary) -> Array[String]:
    var out: Array[String] = []
    if g.form in CROWNS and g.mineral!="garnet": out.append("form")
    if g.iris or g.get("twin_lenses",false): out.append("iris")
    if g.crystal_teeth: out.append("crystal_teeth")
    elif g.maw: out.append("maw")
    return out

# "king", "prince" or "" by the seed alone (the opts as for build).
static func rank(seed_v: int, opts := {}) -> String:
    var layout := {}
    var g := _roll(seed_v,opts,layout)
    return ["","","prince","king"][regalia(g.merged(layout)).size()]

static func genes(seed_v: int, opts := {}) -> Dictionary:
    return _roll(seed_v,opts,{})

static func title(seed_v: int, opts := {}) -> String:
    return _title(genes(seed_v,opts).beast)

static func _title(id: String) -> String:
    return TITLE if id=="" else String(BEAST_NAMES.get(id,id.capitalize()))+" "+TITLE

# Keep cosmetic choices on their original random stream, private to the builder.
static func _roll(seed_v: int, opts: Dictionary, layout: Dictionary) -> Dictionary:
    var r := RandomNumberGenerator.new()
    r.seed = seed_v ^ 0x7f2388
    var id := String(opts.get("beast",Scan.IDS[r.randi_range(0,Scan.IDS.size()-1)]))
    if id not in Scan.IDS: id = ""
    var roll := r.randi_range(0,19)
    var skin := String(opts.get("skin",SKINS[roll] if roll < SKINS.size() else "bone"))
    if id != "" and not opts.has("skin") and roll in [15,16]: skin = "feathers"
    if skin not in SKINS and (skin!="feathers" or id==""): skin = "bone"
    var ore := RandomNumberGenerator.new()
    ore.seed = seed_v ^ 0x2941b1
    var mineral := String(opts.get("mineral",OLD_ADIT[ore.randi_range(0,OLD_ADIT.size()-1)]))
    if not MINERALS.has(mineral): mineral = "amethyst2"
    var integ := clampi(int(opts.get("integ",r.randi_range(36,111))),0,100)
    var stage := 0 if integ >= 88 else (1 if integ >= 70 else (2 if integ >= 50 else 3))
    var f := r.randf()
    var form := "seam" if f < 0.37 else ("plume" if f < 0.66 else ("twins" if f < 0.86 else "halo"))
    var maw := bool(opts.get("maw",r.randf() < 0.49)) and id in BITES
    var iris := r.randf() < 0.32 and id != "triceratops"
    var echo := r.randf()
    var result := {beast=id, pulse=echo<0.083, tide=echo>=0.35 and echo<0.43,
        skin=skin, mineral=mineral, integ=integ, stage=stage, maw=maw}
    layout.form = form
    layout.iris = iris
    layout.crystal_teeth = id=="" and r.randf()<0.125
    if skin=="feathers":
        result.feather_pal = clampi(int(opts.get("feather_pal",r.randi_range(0,4))),0,4)
        result.feather_k = clampf(float(opts.get("feather_k",r.randf_range(0.18,1.0))),0.0,1.0)
    elif skin!="bone":
        # Separate stream so a preview can change coverage without moving a single crystal.
        ore.seed = seed_v ^ 0x156c3b
        var share := 1.0 if ore.randf()<0.055 else ore.randf_range(0.20,0.95)
        result.skin_k = clampf(float(opts.get("skin_k",share)),0.0,1.0)
    ore.seed = seed_v ^ int(mineral.hash()) ^ 0x751fb
    var rare := ore.randf() < 0.079
    var key: String = MINERALS[mineral][1]
    if mineral=="amethyst2": layout.violet_scar = rare
    elif mineral=="alexandrite": layout.twin_lenses = rare
    elif mineral=="smoky":
        layout.comb = rare
        result.morion = rare or preload("res://scripts/astra/smoky_layout.gd").new(seed_v).morion
    elif key!="": result[key] = rare
    ore.seed = seed_v ^ 0x43f817
    var on_rock := ore.randf()<0.4
    result.show = opts.get("show","rock" if on_rock else "loose")
    if result.show!="rock": result.show = "loose"
    # (24.12, owner) a quarter of the skulls with a jaw of their own lost it; own stream. The crystal teeth and the
    # druse in the mouth need the jaw, so their skulls keep it.
    ore.seed = seed_v ^ 0x6a3d29
    var lost_jaw := ore.randf()<0.25
    if opts.has("teeth"): result.teeth = String(opts.teeth)
    result.jaw = bool(opts.get("jaw",not lost_jaw)) or result.maw or layout.crystal_teeth or id not in ["","wolf"]
    return result

static func build(seed_v: int, opts := {}) -> Node3D:
    var layout := {}
    var rolled := _roll(seed_v,opts,layout)
    var skull := new()
    skull.root.set_meta("skull_genes",rolled)
    skull.root.set_meta("astra_title",_title(rolled.beast))
    return skull._make(seed_v,rolled.merged(layout))

# (tests: the look before 24.12 — every tooth and the jaw — for before/after sheets)
static var classic := false

var pose: Basis
var root := Node3D.new()
var traits: Dictionary
var marks := {}
var light: Dictionary
var material := ShaderMaterial.new()
var focus := []
var best_focus := -INF
var volume := 0.0
var best_skin := -INF
var bared := 0   # bone that has come through the slab (tests/skull_bared)

func _make(sd: int, g: Dictionary) -> Node3D:
    traits = g
    var scan := Scan.read_scan(g.beast)
    if g.crystal_teeth:
        scan.parts.erase("teeth_up")
        scan.parts.erase("teeth_low")
    var lm: Dictionary = scan.lm
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ 0xa933
    var hand := -1.0 if r.randf() < 0.5 else 1.0
    var yaw := absf(float(lm.get("yaw",0.39)))
    if lm.get("mount",false): yaw = 0.19
    if g.beast in ["mouflon","ram"]: yaw = 0.46
    if g.beast == "triceratops": yaw = 0.88
    if g.beast == "wolf": yaw = 0.89
    if g.beast in ["raven","spoonbill","hornbill"]: yaw = 1.04
    if g.form == "twins": yaw *= 0.77 if g.beast in ["wolf","triceratops","raven"] else 0.48
    if g.form == "halo": yaw *= 0.91 if g.beast=="raven" else 0.70
    if g.form=="halo" and g.beast in ["bear","fox","lion"]: yaw = 0.92
    if g.maw: yaw = 1.10 if g.beast != "wolf" else 0.93
    if g.skin=="feathers":
        if lm.get("mount",false): yaw = 0.48
        if g.beast in ["wolf","raven","triceratops"]: yaw = 1.09
    var pitch := float(lm.get("lean",0.08)) - 0.21
    if g.beast == "": pitch = -0.13
    if lm.get("mount",false): pitch = -0.07
    if g.form=="halo" and g.beast in ["bear","fox","lion"]: pitch += 0.22
    if g.beast=="raven" and g.skin=="feathers":
        pitch = 0.19
        yaw = 0.90
    if g.beast=="spoonbill":
        yaw = 0.49 if g.form=="twins" else 0.62
        pitch = 0.96 if g.form=="seam" else (0.77 if g.form=="halo" else 0.86)
    pose = Basis(Vector3.BACK,r.randf_range(-0.11,0.11)) * Basis(Vector3.UP,-hand*(yaw+r.randf_range(-0.14,0.14))) * Basis(Vector3.RIGHT,pitch)
    if g.maw and lm.has("hinge"):
        var hinge := Vector3(lm.hinge[0],lm.hinge[1],lm.hinge[2])
        var jaw: Scan = scan.parts.mandible
        var opened := Basis(Vector3.RIGHT,lm.open*0.68)
        if g.skin=="feathers":
            material.set_shader_parameter("close_jaw",opened.transposed())
            material.set_shader_parameter("hinge",hinge)
        for i in jaw.verts.size():
            jaw.verts[i] = hinge + opened*(jaw.verts[i]-hinge)
            jaw.normals[i] = opened*jaw.normals[i]
    light = load(Scan.LIGHT).get_meta("scan_"+g.beast)
    if not g.get("jaw",true) and not classic:
        scan.parts.erase("mandible")
        scan.parts.erase("teeth_low")
    # (24.12, owner) not every tooth is there: some fell out, some are worn to the root, one may lean.
    if not g.crystal_teeth and not classic and scan.parts.has("teeth_up"):
        light = light.duplicate()
        preload("res://scripts/astra/skull_teeth.gd").thin(sd,scan.parts,light,String(traits.get("teeth",""))=="full")
    material.shader = load("res://shaders/astra/skull.gdshader")
    if g.beast in ["raven","spoonbill","hornbill"]:
        var eye: Array = lm.eye_front
        material.set_shader_parameter("orbit",Vector4(eye[0],eye[1],eye[2],lm.eye_r))
        material.set_shader_parameter("to_scan",pose.transposed())
    material.set_shader_parameter("pattern",load("res://assets/astra/skull_fields.png"))
    var share := float(g.get("skin_k",0.0))
    material.set_shader_parameter("kind",SKINS.find(g.skin) if share>0.0 else 0)
    material.set_shader_parameter("offset",Vector3(r.randf(),r.randf(),r.randf()))
    material.set_shader_parameter("age",[0.0,0.22,0.6,1.0][g.stage])
    var ore: Array = MINERALS[g.mineral]
    material.set_shader_parameter("ore_colour",ore[3])
    material.set_shader_parameter("brass",g.mineral=="pyrite")
    material.set_shader_parameter("smoked",g.mineral=="smoky")
    var chips := {mineral=ore[0]}
    var regal := regalia(g)
    var royal: String = ["","","prince","king"][regal.size()]
    if royal!="": chips[royal] = royal.capitalize()
    if g.get(ore[1],false): chips[ore[1]] = ore[2]
    if g.has("skin_k") and g.skin_k>0.0:
        chips.skin = String(g.skin).capitalize()+" bone"
        if g.skin_k<1.0: chips.skin += " %d%%" % clampi(roundi(g.skin_k*100),1,99)
    if g.skin=="feathers":
        chips.skin = COATS[g.feather_pal]+" feathers %d%%" % roundi(g.feather_k*100)
        if g.feather_k>=0.75: chips.feather_k = "Fully Fledged"
    if g.pulse: chips.pulse = "Marrow pulse"
    if g.tide: chips.tide = "Inner tide"
    if g.maw and royal=="": chips.maw = "Bite down"
    var growth := Growth.new()
    root.set_meta("survey_crystals",[])
    growth.grow(sd,g,scan,hand,pose,root,marks)
    if growth.rock: growth.rock_volume = growth.rock.finish(root,g.mineral,ore[3])
    marks.mineral = marks.form
    if chips.has(ore[1]): marks[ore[1]] = marks.get("rare",marks.form)
    var inside: Dictionary = root.get_meta("inside",{})
    for key: String in inside:
        chips[key] = key.capitalize()
        marks[key] = inside[key]
    if royal!="":
        # One callout that forks to each of them (SpecCallouts).
        if not marks.has("iris") and marks.has("rare"): marks.iris = marks.rare
        var forks: Array = regal.map(func(part: String) -> Array: return marks.get("crest",marks.form) if part=="form" else marks[part])
        marks[royal] = []
        for spots: Array in forks: marks[royal].append_array(spots)
        root.set_meta("grown_forks",{royal:forks})
    marks.erase("rare")
    material.set_shader_parameter("fault",growth.fault)
    var plumes := PackedVector3Array()
    if g.skin=="feathers" and g.feather_k>0:
        var coat := preload("res://scripts/astra/skull_feathers.gd").new()
        coat.dress(root,growth,light.cranium,material)
        for i in coat.indices: plumes.append(coat.mesh.positions[i])
    var fronts := {}
    if share>0.0 and share<1.0:
        fronts = preload("res://scripts/astra/skull_front.gd").spread(growth,light,share)
        material.set_shader_parameter("partial",true)
    for key: String in scan.parts:
        _surface(key,scan.parts[key],growth,fronts.get(key,PackedVector2Array()))
    if g.stage==1 or g.pulse or g.tide: material.set_shader_parameter("heart",focus[0])
    if g.pulse or g.tide:
        var key := "pulse" if g.pulse else "tide"
        marks[key] = [focus]
        material.set_shader_parameter("echo",1 if g.pulse else 2)
    var bounds := AABB()
    for mesh in root.get_children():
        if not mesh is MeshInstance3D: continue
        bounds = bounds.merge(mesh.get_aabb()) if bounds.has_volume() else mesh.get_aabb()
    root.set_meta("bared",bared)
    root.set_meta("mass",{rock=growth.rock_volume, min=volume+growth.quartz_volume, span=bounds.get_longest_axis_size(),
        bone_volume=volume, quartz_volume=growth.quartz_volume})
    root.set_meta("astra_genes",chips)
    for key in marks.keys():
        if not chips.has(key): marks.erase(key)
    root.set_meta("grown",marks)
    preload("res://scripts/astra/skull_life.gd").publish(root,growth,plumes)
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.34 if not lm.get("mount",false) else 0.21)
    if not root.has_meta("glow"): root.set_meta("glow",ore[4])
    return root

func _surface(key: String, part: Scan, growth: Growth, front: PackedVector2Array) -> void:
    var field: PackedByteArray = light[key]
    var tint := PackedColorArray()
    var uv := PackedVector2Array()
    var xyz := part.verts
    var nrm := part.normals
    var wear: float = [0.0,0.28,0.63,1.0][traits.stage]
    var metal: bool = traits.get("skin_k",0.0)>0.0 and traits.skin in ["silver","gold","copper"]
    var coat: bool = key in ["cranium","mandible"] and traits.skin=="feathers" and traits.feather_k>0.0
    var flag := (-3.0 if key=="mandible" else -2.0) if coat else -1.0
    var enamel := 1.0 if key.begins_with("teeth") else 0.0
    var noise := FastNoiseLite.new()
    noise.frequency = 9.0
    noise.seed = growth.seed_v & 0x7fffffff
    for i in xyz.size():
        var p := xyz[i]
        var n := nrm[i]
        var ao := field[2*i]/255.0
        var ridge := field[2*i+1]/255.0
        var bed := float(growth.crust[key][i])
        var chip := 0.0
        if wear > 0.0 and bed < 0.32:
            var scar := noise.get_noise_3dv(p) + 0.74*(ridge-0.48)
            chip = smoothstep(0.56-0.34*wear,0.75-0.32*wear,scar)*wear
            var depth := 0.031
            if metal: depth = 0.014 if front.is_empty() else lerpf(depth,0.014,smoothstep(-0.04,0.04,front[i].x))
            p -= n*chip*depth
        if growth.rock:
            var seat := growth.rock.hit(pose*p)
            if not seat.is_empty():
                # (23.12) all bone below the slab's roof was in its shadow, black, though the slab is thin: a jaw or an
                # occiput that comes out of its front or underside is in the light again, dark only at the joint
                var above: float = (pose*p).y-seat.position.y
                var lit := smoothstep(0.0,0.106,above)
                if above<0.0:
                    var out_by: float = growth.rock.below(pose*p)
                    if out_by>0.0: bared += 1
                    # (from a little inside: the scan is coarse, a black buried point would draw its shade over the edge)
                    lit = smoothstep(-0.11,0.015,out_by)*smoothstep(0.0,0.05,-above)
                ao *= 0.18+0.82*lit
        tint.append(Color(ao,ridge,bed,chip))
        uv.append(Vector2(part.horn[i] if key=="horns" else flag,enamel))
        xyz[i] = pose*p
        nrm[i] = pose*n
        if key == "cranium":
            var face := xyz[i].z+0.22*xyz[i].y+0.08*nrm[i].z
            var clear := ao*0.43+nrm[i].z*0.24+0.32*face-bed-absf(p.y-0.18)*0.20
            var score := clear+0.29*xyz[i].y-absf(xyz[i].x+0.12)*0.48
            if score > best_focus:
                best_focus = score
                focus = [xyz[i],nrm[i]]
            if not front.is_empty(): clear += 1.8*smoothstep(-0.025,0.09,front[i].x)
            if clear > best_skin and traits.skin!="bone" and (traits.skin!="feathers" or not marks.has("skin")):
                best_skin = clear
                marks.skin = [[xyz[i],nrm[i]]]
    if key=="cranium" and (traits.get("iceland_spar",false) or traits.mineral=="quartz"):
        var spar: bool = traits.mineral=="calcite"
        var glass := root.get_node("Spar" if spar else "Points") as MeshInstance3D
        var source: Vector3 = growth.lead.rare.p if spar else growth.lead.form.p
        preload("res://scripts/astra/skull_volume.gd").bind(glass.mesh.surface_get_material(0),source,traits.skin,xyz,nrm,tint)
    if key=="cranium" and traits.mineral in ["aquamarine","emerald"]:
        var beryl := root.get_node("Beryl") as MeshInstance3D
        # Cover the orbit and brow as well as both roots of a split crown.
        var centre: Vector3 = growth.lead.form.p*0.47
        preload("res://scripts/astra/skull_volume.gd").bind(beryl.mesh.surface_get_material(0),centre,traits.skin,xyz,nrm,tint)
    # Sum oriented tetrahedra within each separate scan before taking
    # the magnitude. Centre the reference point locally for open scans.
    var origin := Vector3.ZERO
    for p in xyz: origin += p
    origin /= xyz.size()
    var six := 0.0
    for i in range(0,part.faces.size(),3):
        var a := xyz[part.faces[i]]-origin
        var b := xyz[part.faces[i+1]]-origin
        var c := xyz[part.faces[i+2]]-origin
        six += a.dot(b.cross(c))
    volume += absf(six)/6.0
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = xyz
    arrays[Mesh.ARRAY_INDEX] = part.faces
    arrays[Mesh.ARRAY_NORMAL] = nrm
    arrays[Mesh.ARRAY_COLOR] = tint
    arrays[Mesh.ARRAY_TEX_UV] = uv
    if not front.is_empty(): arrays[Mesh.ARRAY_TEX_UV2] = front
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh.surface_set_material(0,material)
    var node := MeshInstance3D.new()
    node.name = key
    node.mesh = mesh
    root.add_child(node)
