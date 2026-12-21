## Colour-change chrysoberyl. Layout, matrix size, weathering and inclusions
## have independent seeded draws. No mutable resources are shared by finds.
extends RefCounted

const TITLE := "Alexandrite"
const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/alex_prism.gd")
const Companion := preload("res://scripts/astra/alex_companion.gd")
const Mica := preload("res://scripts/astra/alex_mica.gd")
const Matrix := preload("res://scripts/astra/alex_matrix.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sites := preload("res://scripts/astra/alex_sites.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Ground := preload("res://scripts/astra/common/rock_growth.gd")
const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const CAPACITY := 12
const ENABLE_EMERALD := false
const ENABLE_PHENAKITE := false
const ENABLE_SILVER_WELLS := false
const DAY_BOUNCE := Vector3(0.074,0.54,0.37)
const LAMP_BOUNCE := Vector3(0.57,0.069,0.18)
const SHARED := {
    "inkspots":{"chance":0.65,"tones":[Dendrite.Tone.BLACK,Dendrite.Tone.GOLD],
        "habits":[Dendrite.Habit.PLUME],"scale":Vector2(2.04,0.79)},
    "enhydro":{"chance":0.29,"max_wear":0.64,"min_light":0.16,"width":0.94,"min_depth":0.22},
    "anomaly":{"chance":0.21,"scale":1.02,"density":0.94,"cubic":false,
        "shift":0.28,"tint":Vector3(0.91,0.77,1.0)},
    "phantom":{"chance":0.22},
    "limonite":{"chance":0.105,"height":0.79,"density":0.71,"tint":Vector3(1.09,0.91,0.71)},
    "druzy":{"chance":0.108,"scale":0.95,"density":-0.035,"slope":0.10,"front":-0.04,
        "tint":Vector3(0.91,1.0,0.98),"bounce":0.39},
    "silver":{"chance":0.11,"scale":0.89,"clusters":3,"shine":0.84,"bounce":0.46}
}

enum Form { PRISM, TRILLING, FAN, PASS, VEIN, FOLIO, CROSS, FREE, TWIN }
enum Core { PLAIN, SILK, SUN, FERN, COPPER, IRIS, WELLS, DENDRITE }
enum Growth { NONE, SNOW, INK }
const LAYOUTS := ["Prism","Trilling","Fan","Pass","Vein","Folio","Cross","Floater","Twin"]
const CORES := ["Plain","Cat's eye","Phantom","Gold fern","Rutile","Iris veil","Silver wells"]

var rng := RandomNumberGenerator.new()
var attrition := RandomNumberGenerator.new()
var bed: Matrix
var gems: Array[Prism] = []
var form := Form.PRISM
var core := Core.PLAIN
var growth := Growth.NONE
var badges := {}
var grown := {}
var refs := {}
var common: Array[String] = []
var ghost := 0 # 1 snow, 2 pearl outline, 3 green flakes
var anomaly := -1.0
var grains := Batch.new()
var sites: Sites
var share: Dictionary
var mirror: float
var age: float
var tone: float
var grade: float
var size: Vector3
var yaw: float
var pitch: float

const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"alexandrite")

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.08): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x201ae891,Vector3(0.27,0.52,0.71))

static func set_lamp(root: Node3D, k: float) -> void:
    # Absolute input, including when a new tween takes over mid-transition.
    if is_instance_valid(root):
        var level := clampf(k,0.0,1.0)
        var glass := root.get_meta("alex_glass",null) as ShaderMaterial
        if glass:
            glass.set_shader_parameter("lamp",level)
        if root.has_meta("sprout"):
            for part in root.get_children():
                if part.has_meta("sprout"):
                    part.material_override.set_shader_parameter("lamp",level)
        if root.has_meta("alex_grains"):
            var coat := root.get_meta("alex_grains") as ShaderMaterial
            coat.set_shader_parameter("reflected_glass",DAY_BOUNCE.lerp(LAMP_BOUNCE,level))
        if root.has_meta("alex_tufts"):
            var fibres := root.get_meta("alex_tufts") as ShaderMaterial
            fibres.set_shader_parameter("lamp",level)
        if root.has_meta("alex_associate"):
            var associate := root.get_meta("alex_associate") as ShaderMaterial
            associate.set_shader_parameter("lamp",level)

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._grow(seed_v,clampi(int(opts.get("integ",100)),0,100))

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _grow(seed_v: int, integ: int) -> Node3D:
    window = Planet.OpticalWindow.new(genes(seed_v))
    share = rock_share(seed_v)
    rng.seed = seed_v ^ 0x3741898a
    attrition.seed = seed_v ^ 0x431acd03
    var traits := RandomNumberGenerator.new()
    traits.seed = seed_v ^ 0x621039af
    var roll := traits.randf()
    if roll<0.20:
        # Keep the original three-way silhouettes of #4, #18 and #34.
        form = Form.TRILLING if roll>=0.072 and roll<0.176 else Form.TWIN
    elif roll<0.37:
        form = Form.FAN
    elif roll<0.52:
        form = Form.PASS
    elif roll<0.64:
        form = Form.VEIN
    elif roll<0.74:
        form = Form.FOLIO
    form = Atypical.choose(roll,0.74,0.071,[Form.CROSS],form) as Form
    if share.kind=="none": form = Form.FREE
    elif LifeSurvey.prefetch.is_valid(): LifeSurvey.prefetch.call(seed_v)
    var feature := window.roll(traits)
    if feature<0.16:
        core = Core.SILK
    elif feature<0.30:
        core = Core.SUN
    elif feature<0.46:
        core = Core.FERN
    elif feature<0.56:
        core = Core.COPPER
    elif feature<0.66:
        core = Core.IRIS
    elif ENABLE_SILVER_WELLS and feature<0.76:
        core = Core.WELLS
    var clarity := traits.randf()
    age = attrition.randf_range(0.014,0.089) if clarity<0.049 else (
        attrition.randf_range(0.72,0.96) if clarity<0.22 else attrition.randf_range(0.23,0.71))
    tone = traits.randf()
    grade = traits.randf()
    mirror = 1.0 if _f(0,1)<0.5 else -1.0
    yaw = mirror*_f(0.17,0.49)
    pitch = _f(-0.49,0.055)
    if form!=Form.FREE: _matrix(seed_v)
    match form:
        Form.FREE:
            Floater.grow(rng,_floating_plate,_f(1.70,2.13),_f(0.415,0.59),rng.randi_range(0,4))
            _mark("floater","Floater",0,Vector3(0,0.77,0.44))
        Form.CROSS: _cross()
        Form.TRILLING, Form.TWIN: _twinned()
        Form.FAN: _fan()
        Form.PASS: _pass()
        Form.VEIN: _vein()
        Form.FOLIO: _folio()
        _: _prism()
    # Independent of the inclusion. Roll after the original draws so the
    # host, matrix and optical axes stay the same for existing seeds.
    var overgrowth := traits.randf()
    if overgrowth>=0.88:
        if form in [Form.PRISM,Form.PASS,Form.FAN]:
            _cascade()
    elif window.allows() and overgrowth>=0.74:
        growth = Growth.INK
        _mark("ink","Ink tips",0,Vector3(0.0,0.82,0.58))
    elif window.allows() and overgrowth>=0.60:
        ghost = 1 if traits.randf()<0.67 else 2
        if ghost==1: growth = Growth.SNOW
        var level := -0.21+0.14*(gems[0].chromium-0.5)
        _mark("phantom","Phantom",0,Vector3(0.19,level-0.19*(0.23-0.42*tone) if ghost==1 else 0.57,0.86))
    if core!=Core.PLAIN:
        var key := ["","silk","phantom","fern","rutile","iris_veil","wells"][core] as String
        _mark(key,CORES[core],0,Vector3(0.0,0.18,0.75))
    _common(seed_v)
    var zones := RandomNumberGenerator.new()
    zones.seed = seed_v ^ 0x7f491d6
    if window.roll(zones)<0.144 and badges.size()+_pending()+int("enhydro" in common)<5:
        _mark("zoned","Zoned",0,Vector3(0.07,0.23,0.83))
    var root: Node3D = Enhydro.new() if "enhydro" in common else Node3D.new()
    if root is Enhydro:
        _water(root)
    if integ<88:
        _damage(seed_v,integ,root)
    if bed:
        sites = Sites.new(seed_v,bed.rock,gems)
        # Only a completely roofed compact matrix needs a wider shoulder.
        while sites.slot.is_empty() or sites.candidates.size()<72:
            bed = Matrix.new(seed_v,bed.frame,bed.size*Vector3(1.13,1.0/1.23,1.13))
            sites = Sites.new(seed_v,bed.rock,gems)
        root.set_meta("companion_slot",sites.slot)
        Mica.new(seed_v,bed,gems,sites.occupied)
    root.name = TITLE
    root.set_meta("rock_share",share)
    root.set_meta("composition",LAYOUTS[form])
    var palette := "Green" if tone<0.5 else "Blue-green"
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",palette)
    _mark("green" if tone<0.5 else "blue_green",palette,0,Vector3(-0.47,0.31,0.8))
    root.set_meta("glow",Color("30504d").lerp(Color("214957"),tone))
    root.set_meta("phantom_style",ghost)
    _assemble(root,seed_v)
    if bed and (ENABLE_EMERALD or ENABLE_PHENAKITE):
        var satellite := Companion.new(seed_v,bed,gems,share.kind,ENABLE_EMERALD,ENABLE_PHENAKITE)
        satellite.finish(root,badges,grown)
    root.set_meta("astra_genes",Batch.card_badges(badges,"green" if tone<0.5 else "blue_green"))
    # Species-specific valuation in Worth points. Never pay for both
    # a trilling and its component twins, or for a layout or palette.
    if badges.has("trilling"): root.set_meta("astra_points",{"trilling":2.0})
    root.set_meta("grown",grown)
    return root

func _damage(seed_v: int, integ: int, root: Node3D) -> void:
    var fracture := RandomNumberGenerator.new()
    fracture.seed = seed_v ^ 0x122b15e1
    var depth := lerpf(0.10,0.18,(87-integ)/17.0)
    if integ<50:
        depth = lerpf(0.66,0.87,(49-integ)/49.0)
    elif integ<70:
        depth = lerpf(0.32,0.49,(69-integ)/19.0)
    for i in gems.size():
        var gem := gems[i]
        var strength := 1.0 if i==0 else fracture.randf_range(0.40,0.88)
        if i>0 and integ>=70: continue
        # Break away from the foot and the stepped plates on the other shoulder.
        var side := mirror if i==0 else (-1.0 if fracture.randf()<0.5 else 1.0)
        var up := gem.axes.transposed()*(bed.frame.y if bed else Vector3.UP)
        var strike := Vector3(side*fracture.randf_range(0.53,0.86),1.0,0.34)
        strike += up*maxf(0.0,0.43-strike.dot(up))
        var nick := Vector3(-side,0.57,fracture.randf_range(0.48,0.94))
        var water := root as Enhydro if i==0 else null
        gem.fracture(strike,depth*strength,water,SHARED.enhydro.width)
        gem.fracture(nick,depth*strength*0.69,water,SHARED.enhydro.width)

# Draw separately from the original traits. Only one large inclusion can
# occupy the centre of a prism. The coat and seams can accompany any core.
func _pending() -> int:
    return int("druzy" in common)+int("silver" in common)

func _common(seed_v: int) -> void:
    var picks := RandomNumberGenerator.new()
    picks.seed = seed_v ^ 0x6034a091
    var lead := gems[0]
    var depth := (0.90+0.46*lead.abc.y)*(0.78+0.36*lead.chromium+0.26*lead.age)
    var sigma := Vector3(3.14,0.82,2.01).lerp(Vector3(4.53,1.08,1.21),tone)
    var rolls := Inclusions.draw(picks,SHARED,lead.age,sigma*depth,core==Core.PLAIN,true,window)
    var vacant := core==Core.PLAIN
    var slots := 5-badges.size()
    for key in ["enhydro","anomaly","phantom","druzy","limonite","silver"]:
        if not bed and key in ["druzy","limonite","silver"]: continue
        if key not in rolls or slots<=0:
            continue
        if key in ["enhydro","anomaly","phantom"]:
            if not vacant: continue
            if key=="enhydro" and lead.abc.z<SHARED.enhydro.min_depth: continue
            vacant = false
        if key!="phantom" or ghost==0: slots-=1
        common.append(key)
    if "anomaly" in common:
        anomaly = picks.randf()
        _mark("anomaly","Anomaly",0,Vector3(0,0.09,0.15))
    if "phantom" in common:
        ghost = 3
        growth = Growth.NONE if growth==Growth.SNOW else growth
        _mark("phantom","Phantom",0,Vector3(0.24*mirror,-0.05,0.43))
    if "limonite" in common:
        var foot := lead.axes.transposed()*(-bed.frame.y)
        _mark("limonite","Limonite stains",0,foot*0.49+Vector3(0.27*mirror,0,0.56))
    # Restrict the tree to otherwise empty interiors. The tip colour can
    # still coexist with it. Keep the old inclusion and weathering draws.
    if vacant and ghost==0 and slots>0 and window.roll(picks)<SHARED.inkspots.chance:
        core = Core.DENDRITE
        _mark(Dendrite.KEY,Dendrite.LABEL,0,Vector3(0.0,0.06,0.80))

func _water(drop: Enhydro) -> void:
    var lead := gems[0]
    var radius: float = lead.abc.x*SHARED.enhydro.width
    drop.shape(lead.bounds_in_root(radius),radius,grade,tone,mirror,lead.axes)
    var aim := (lead.axes.transposed()*drop.origin)*radius/lead.abc
    _mark("enhydro","Enhydro",0,aim)

func _front(p: Vector3) -> bool:
    for gem in gems:
        if gem.obscures(p,Vector3(0,0.215,1),0.0): return false
    return true

func _exposed(p: Vector3) -> bool:
    var q := bed.frame.transposed()*p
    return q.y>=bed.elevation(q.x,q.z)-0.007 and _front(p)

func _deposits(root: Node3D, seed_v: int, centres: PackedVector4Array) -> void:
    if "druzy" in common:
        var windows := {}
        for key in grown:
            windows[key] = grown[key][0][0]
        var faces: Array[Facets] = []
        for gem in gems:
            faces.append(gem.coating())
        var coat := Druzy.new(seed_v,grains,faces,windows,SHARED.druzy,sites.occupied,_exposed)
        if not coat.pin.is_empty():
            badges["druzy"] = "Druzy coat"
            grown["druzy"] = [coat.pin]
    if "silver" in common:
        var metal := Silver.new(seed_v,grains,SHARED.silver,bed.rock,bed.frame,
            bed.size.y,bed.slope,bed.phase,sites.occupied,_front)
        if not metal.pin.is_empty():
            badges["silver"] = "Silver"
            grown["silver"] = [metal.pin]
    if grains.positions.is_empty(): return
    Grains.finish(root,grains,_grain_material(root,centres))

func _grain_material(root: Node3D, centres: PackedVector4Array) -> ShaderMaterial:
    var mat := Grains.material(centres,DAY_BOUNCE,SHARED.druzy,SHARED.silver)
    mat.set_shader_parameter("strata",bed.frame.transposed())
    mat.set_shader_parameter("phase",bed.phase)
    mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    mat.set_shader_parameter("relief",load("res://assets/textures/rock_04/rock_04_nor_gl_1k.jpg"))
    root.set_meta("alex_grains",mat)
    return mat

func _matrix(seed_v: int) -> void:
    var tilt := _f(0.11,0.37)
    var roll := mirror*_f(-0.37,0.21)
    size = Vector3(_f(0.83,0.96),_f(0.48,0.77),_f(0.55,0.74))
    if form==Form.FAN:
        size.x *= 1.09
        size.y *= 0.81
        roll *= 0.7
    if form==Form.PASS:
        size.x *= 1.23
        roll = mirror*_f(-0.47,-0.17)
        size.y *= 0.91
    if form==Form.VEIN:
        size = Vector3(_f(1.11,1.29),_f(0.35,0.57),_f(0.54,0.70))
        tilt = _f(0.77,1.15)
        roll = mirror*_f(0.48,1.19)
    if form==Form.FOLIO:
        tilt = _f(0.26,0.52)
        size.y *= 0.82
    var frame := Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,_f(-0.21,0.20))
    var margin := Vector3(1.26,1.0,1.34)
    if share.kind=="compact":
        margin = Vector3.ONE
    elif share.kind=="wide":
        margin = Vector3(1.54,1.0,1.72)
    bed = Matrix.new(seed_v,frame,size*margin)

func _face(twist: float, lean: float, turn: float) -> Basis:
    return Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,lean)*Basis(Vector3.BACK,twist)

func _mark(id: String, label: String, index: int, spot: Vector3) -> void:
    badges[id] = label
    refs[id] = [index,spot]

func _habit() -> Vector4:
    var corner := _f(1.31,1.72)
    return Vector4(corner,_f(1.46,1.85),_f(1.51,1.83),corner+_f(0.52,0.79))

func _make(p: Vector3, basis: Basis, dims: Vector3, outline: Vector4) -> Prism:
    var wear := age+attrition.randf_range(-0.11,0.16)
    if gems.is_empty() and core!=Core.PLAIN:
        wear *= 0.73
    var color := grade+attrition.randf_range(-0.20,0.20)
    var gem := Prism.new(p,basis,dims,outline,wear,color,attrition)
    gems.append(gem)
    return gem

func _plant(x: float,z: float,axis: Basis,dims: Vector3,exposure: float,habit := Vector4.ZERO) -> Prism:
    var base := bed.point(x*size.x*mirror,z*size.z)
    var gem := _make(base,axis,dims,_habit() if habit==Vector4.ZERO else habit)
    gem.centre += bed.frame.y*gem.extent(-bed.frame.y)*exposure
    # Check the sloping foot against the height map under the actual
    # corners, not only the centre of the seam.
    var overlap := -INF
    for polygon in gem.cut.faces:
        for v in polygon:
            var site := bed.frame.transposed()*gem.world(v)
            overlap = maxf(overlap,bed.elevation(site.x,site.z)-site.y)
    gem.centre -= bed.frame.y*clampf(gem.abc.y*0.23-overlap,0.0,gem.abc.y*0.39)
    return gem

func _young(x: float,z: float,h: float) -> void:
    var frame := _face(-x*mirror*_f(0.32,1.18),_f(-0.65,0.15),_f(-0.68,0.68))
    _plant(x,z,frame,Vector3(_f(0.43,0.81),1.0,_f(0.29,0.63))*h,_f(0.19,0.58))

# A second complete blade pierces both shoulders of the first.
func _cross() -> void:
    var axis := _face(mirror*_f(0.18,0.46),pitch*0.49,yaw*0.62)
    var lead := _plant(0,-0.05,axis,Vector3(_f(0.27,0.35),0.89,0.255),0.78)
    var blade := axis*_face(-mirror*_f(1.31,1.64),_f(-0.15,0.15),-yaw)
    _make(lead.world(Vector3(0,0.14,-0.06)),blade,Vector3(0.198,_f(0.84,1.02),0.186),_habit())
    _mark(Atypical.KEY,Atypical.LABEL,1,Vector3(0.0,0.72,0.70))

func _floating_plate(foot: Vector3, axis: Vector3, length: float, radius: float,
        turn: float, _double_ended: bool) -> void:
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,turn*0.15-0.47)
    var outline := Vector4(_f(1.08,1.21),_f(1.27,1.43),_f(1.42,1.68),_f(1.73,1.93))
    _make(foot+axis*length*0.5,frame,Vector3(radius,length*0.5,radius*0.66),outline)

func _prism() -> void:
    var dims := Vector3(_f(0.43,0.65),_f(0.62,0.87),_f(0.29,0.46))
    _plant(_f(-0.20,0.06),_f(-0.18,0.04),_face(mirror*_f(0.05,0.56),pitch,yaw),dims,_f(0.52,0.79))
    if rng.randf()<0.79:
        _young(_f(0.46,0.65),_f(-0.13,0.33),_f(0.17,0.36))
    if rng.randf()<0.64:
        _young(_f(-0.65,-0.41),_f(0.26,0.49),_f(0.122,0.24))

func _cascade() -> void:
    # A succession of thin, imbricated tablets on one front shoulder.
    # The first penetrates the parent. Successive plates share broad faces.
    var lead := gems[0]
    var count := rng.randi_range(3,4)
    var side := -mirror
    var width := _f(0.43,0.59)
    for j in count:
        var t := j/float(count-1)
        var local := Vector3(side*(0.66+0.38*t),0.72-0.64*t,0.55+0.59*t)
        var span := lead.abc*Vector3(width,0.46,0.39)*(1.0-0.28*t)
        var axis := lead.axes*_face(-side*(0.11+0.24*t),-0.13,_f(-0.15,0.15))
        _make(lead.world(local),axis,span,_habit())

func _twinned() -> void:
    # Two or three individuals share the broad face, but differ in height, tilt
    # and termination. Narrow ends leave genuine concave twin junctions.
    var twist := mirror*_f(-0.47,0.48)
    var front := _face(twist,pitch*0.52-0.088,yaw*0.78)
    var span_y := _f(0.74,0.88)
    var dims := Vector3(span_y*_f(0.398,0.489),span_y,_f(0.162,0.263))
    var shape := Vector4(_f(1.61,1.83),_f(1.64,1.88),_f(1.61,1.83),_f(2.20,2.39))
    var lead := _plant(_f(-0.12,0.11),-0.09,front,dims,_f(0.62,0.81),shape)
    for side: float in [-1.0,1.0]:
        var turn := Basis(Vector3.BACK,side*_f(1.01,1.079))
        var drift := Basis(Vector3.UP,side*_f(0.063,0.17))*Basis(Vector3.RIGHT,_f(0.046,0.163))
        var shift := Vector3(_f(-0.036,0.036),_f(-0.041,0.057),_f(-0.076,-0.047))
        var span := dims*Vector3(_f(0.91,1.07),_f(0.91,1.05),_f(0.81,1.032))
        _make(lead.centre+front*shift,front*turn*drift,span,shape)
    if form==Form.TRILLING:
        _mark("trilling","Trilling",1,Vector3(0.05,0.81,0.34))
    else:
        # Keep both seeded draws so the young neighbour stays in place.
        gems.remove_at(1 if mirror<0.0 else 2)
        _mark("twin","Twin",1,Vector3(0.05,0.81,0.34))
    if rng.randf()<0.63:
        _young(_f(0.32,0.61),_f(0.35,0.52),_f(0.15,0.27))

func _fan() -> void:
    var front := _face(mirror*_f(0.09,0.31),pitch*0.68,yaw*0.62)
    var lead := _plant(-0.12,-0.18,front,Vector3(_f(0.25,0.36),_f(0.72,0.91),_f(0.225,0.38)),0.58)
    for i in [1,-1,2,-2]:
        if i==-2 and rng.randf()<0.36:
            continue
        var a := float(i)
        var s := absf(a)
        var frame := front*Basis(Vector3.BACK,-a*mirror*_f(0.296,0.54))*Basis(Vector3.UP,_f(-0.34,0.32))
        var length := lead.abc.y*(1.0-_f(0.128,0.247)*s)
        var gem := _plant(a*0.321,-0.14+0.12*a,frame,Vector3(_f(0.166,0.257),length,_f(0.135,0.24)),0.55)
        gem.centre += bed.frame.x*(a*mirror*0.052)
    _young(_f(0.08,0.32),_f(0.34,0.53),_f(0.20,0.38))
    if rng.randf()<0.56:
        _young(-0.37,0.32,_f(0.13,0.25))

func _pass() -> void:
    var span := _f(0.72,0.91)
    var lead := _plant(-0.403,-0.17,_face(mirror*_f(0.14,0.55),pitch,yaw),
        Vector3(_f(0.32,0.47),span,_f(0.26,0.39)),_f(0.56,0.78))
    var other := _face(-mirror*_f(0.21,0.61),_f(-0.39,0.07),-yaw*_f(0.61,1.21))
    _plant(_f(0.38,0.56),_f(-0.03,0.29),other,lead.abc*Vector3(0.83,_f(0.65,0.91),0.84),0.59)
    _young(_f(-0.05,0.18),0.34,_f(0.15,0.26))
    if rng.randf()<0.57:
        _young(-0.63,0.29,_f(0.156,0.29))

func _vein() -> void:
    # A steep hanging wall with plates growing obliquely out of one seam.
    var lead := _face(mirror*_f(-0.87,0.43),pitch,yaw)
    _plant(-0.045,0.012,lead,Vector3(_f(0.304,0.388),_f(0.47,0.56),0.26),0.60)
    for x: float in [0.51,-0.49,0.24,-0.26,0.67,-0.68]:
        var z := _f(-0.32,0.28)
        if absf(x)<0.31:
            z = signf(x)*_f(0.39,0.58)
        var axis := lead*Basis(Vector3.BACK,_f(-1.28,1.42))*Basis(Vector3.UP,_f(-0.54,0.51))
        var h := _f(0.291,0.386) if absf(absf(x)-0.50)<0.04 else _f(0.127,0.234)
        _plant(x,z,axis,Vector3(_f(0.53,0.83),1.0,_f(0.38,0.72))*h,_f(0.26,0.58))

func _folio() -> void:
    var turn := _f(0.36,0.91)
    var books := rng.randi_range(3,5)
    var h := _f(0.58,0.72)
    var phase := _f(-0.42,0.45)
    var normal := (bed.frame.y*0.83+Vector3.BACK*0.32+mirror*Vector3.LEFT*0.31).normalized()
    var base := Basis(Quaternion(Vector3.BACK,normal))*Basis(Vector3.BACK,phase)
    var anchor := bed.point(-0.085*mirror,-0.24)
    var thick := _f(0.133,0.172)
    var shape := Vector4(1.421,1.69,1.74,2.16)
    for j in books:
        var order := books-1-j
        var frac := order/float(books-1)
        var axis := base*Basis(Vector3.BACK,mirror*turn*order)*Basis(Vector3.RIGHT,_f(-0.114,0.131))
        var centre := anchor+normal*(0.012+1.49*thick*order)+base.x*mirror*frac*_f(-0.37,-0.11)
        var span := h*(1.14-0.47*frac)
        _make(centre,axis,Vector3(span*_f(0.53,0.88),span,thick*(0.78+0.32*frac)),shape)
    if rng.randf()<0.67:
        _young(0.64,0.26,_f(0.131,0.23))

func _copper(mat: ShaderMaterial, seed_v: int) -> void:
    # Two intersecting sprays and three stray hairs. Lay them out in the
    # prism box, then use a single length unit for ray distance and radius.
    var strands := RandomNumberGenerator.new()
    strands.seed = seed_v ^ 0x7574496c
    var scale_v := gems[0].abc/gems[0].abc.y
    var roots := PackedVector4Array()
    var chords := PackedVector4Array()
    var arcs := PackedVector4Array()
    var slope := mirror*strands.randf_range(0.30,0.71)
    for i in 20:
        var tilt := slope
        var x := strands.randf_range(-0.25,0.22)
        var z := strands.randf_range(-0.14,0.64)
        if i>=11:
            tilt = -mirror*0.68
            x += 0.17*mirror
            z = strands.randf_range(-0.56,0.39)
        if i>=17:
            tilt = strands.randf_range(-0.98,0.98)
            x = strands.randf_range(-0.62,0.62)
        tilt += strands.randf_range(-0.38,0.38)
        var length_y := strands.randf_range(0.42,1.51) if i%4!=0 else strands.randf_range(1.37,1.91)
        var y := strands.randf_range(-0.94,0.98-length_y)
        var drift := strands.randf_range(-0.33,0.33)
        var start := Vector3(x+tilt*y,y,z+drift*y)*scale_v
        var chord := Vector3(tilt,1.0,drift)*scale_v*length_y
        var arc := Vector3(strands.randf_range(-0.066,0.066),0,strands.randf_range(-0.043,0.043))
        arc *= minf(1.0,length_y)
        var radius := strands.randf_range(0.0013,0.0034)
        var gap := strands.randf_range(0.23,0.76) if i%4==1 else -1.0
        var kink := strands.randf_range(0.29,0.74) if i%3==0 else 0.0
        roots.append(Vector4(start.x,start.y,start.z,radius))
        chords.append(Vector4(chord.x,chord.y,chord.z,gap))
        arcs.append(Vector4(arc.x,arc.y,arc.z,kink))
    mat.set_shader_parameter("copper_roots",roots)
    mat.set_shader_parameter("copper_chords",chords)
    mat.set_shader_parameter("copper_arcs",arcs)

func _assemble(root: Node3D, seed_v: int) -> void:
    var centres := PackedVector4Array()
    var sizes := PackedVector4Array()
    var spins := PackedVector4Array()
    var habits := PackedVector4Array()
    var scars := PackedVector4Array()
    var batch := Batch.new()
    for i in gems.size():
        var gem := gems[i]
        gem.draw(batch,i)
        var p := gem.centre
        var a := gem.abc
        var q := gem.axes.get_rotation_quaternion()
        centres.append(Vector4(p.x,p.y,p.z,a.length()))
        spins.append(Vector4(-q.x,-q.y,-q.z,q.w))
        sizes.append(Vector4(a.x,a.y,a.z,gem.chromium))
        habits.append(gem.habit)
        scars.append_array(gem.scars)
    for key in refs:
        var pin: Array = refs[key]
        var anchor := gems[pin[0]].window(batch,pin[1],gems)
        if anchor.is_empty():
            for gem in gems:
                anchor = gem.window(batch,pin[1],gems)
                if not anchor.is_empty():
                    break
        if not anchor.is_empty():
            grown[key] = [anchor]
        else:
            badges.erase(key)
    var film := Rainbow.new()
    if badges.size()+_pending()<5:
        film.coat(seed_v,batch,0.18,0.045,false,0.4)
        if film.area>0.0:
            badges["irid"] = film.label()
            grown["irid"] = [film.pin]
    root.set_meta("irid_area",film.area)
    centres.resize(CAPACITY)
    sizes.resize(CAPACITY)
    spins.resize(CAPACITY)
    habits.resize(CAPACITY)
    scars.resize(CAPACITY*4)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/alexandrite.gdshader")
    mat.set_shader_parameter("centres",centres)
    mat.set_shader_parameter("sizes",sizes)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("habit",habits)
    mat.set_shader_parameter("scars",scars)
    mat.set_shader_parameter("core",core)
    if core==Core.COPPER:
        _copper(mat,seed_v)
    elif core==Core.DENDRITE:
        Dendrite.bind(mat,seed_v,SHARED.inkspots)
    mat.set_shader_parameter("growth_type",growth)
    mat.set_shader_parameter("tone",tone)
    mat.set_shader_parameter("lattice",load("res://assets/astra/alex_lattice.png"))
    mat.set_shader_parameter("silk_map",load("res://assets/astra/alex_silk.png"))
    mat.set_shader_parameter("phase",bed.phase if bed else TAU*tone)
    mat.set_shader_parameter("free_plate",not bed)
    mat.set_shader_parameter("zoned",badges.has("zoned"))
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("ghost_style",ghost)
    if ghost>=2: mat.set_shader_parameter("growth",load("res://assets/astra/garnet_growth.png"))
    Inclusions.bind(mat,badges,mirror,anomaly,SHARED)
    if root is Enhydro:
        root.seal(mat)
        mat.set_shader_parameter("water_scale",gems[0].abc.x*SHARED.enhydro.width/gems[0].abc.y)
    if bed:
        bed.finish(root,mat,centres,spins,sizes)
        Inclusions.iron(bed.host,SHARED.limonite if badges.has("limonite") else {})
    Planet.bind(root,seed_v,window.draw,badges,grown,mat,batch,gems[0].centre,gems[0].abc.x)
    batch.finish(root,"Chrysoberyl",mat,"crystal")
    if bed:
        _deposits(root,seed_v,centres)
        sites.publish(root,batch,bed.chips,grains)
    else:
        LifeSurvey.publish(root,batch.positions,[])
        Floater.publish(root)
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            bounds = bounds.merge(part.get_aabb()) if bounds.has_volume() else part.get_aabb()
    var volume := batch.volume()
    root.set_meta("mass",{"rock":bed.rock.volume()*1.47 if bed else 0.0,"min":volume*1.79,
        "span":bounds.get_longest_axis_size(),"units":volume})
    root.set_meta("alex_glass",mat)
    var lamp := CardLamp.new()
    lamp.apply = set_lamp # card events arrive only after the worker hands over the root
    root.add_child(lamp)
    if bed and badges.size()<5: _growths(root,seed_v,bounds.get_longest_axis_size(),centres)

func _growths(root: Node3D, sd: int, span: float, centres: PackedVector4Array) -> void:
    var pick := RandomNumberGenerator.new()
    pick.seed = sd ^ 0x29da781
    var draw := pick.randf()
    if draw<0.052:
        var pin := Sprout.grow(root,sd,_bud,0.154,Color("79ffbb"))
        if not pin.is_empty():
            badges["sprout"] = "Living druse"
            grown["sprout"] = [pin]
    elif draw<0.13:
        var pin := Coral.new().grow(root,sd,0.21,Color("ffb591"),3)
        if not pin.is_empty():
            badges["coral"] = "Coral"
            grown["coral"] = [pin]
    elif draw<0.21:
        var pins := Bubbles.place(root,sd,span)
        if not pins.is_empty():
            badges["bubbles"] = "Bubbles"
            grown["bubbles"] = pins
    elif draw<0.37:
        var tufts := Tufts.new()
        var style := {"forms":[Tufts.Form.FAN,Tufts.Form.NEEDLES],"visible":_open_shelf,
            "tones":[Tufts.Tone.WHITE,Tufts.Tone.RUST],"radius":span*0.08,"count":3}
        var pin := tufts.grow(root,sd,style,sites.pin)
        if not pin.is_empty():
            tufts.finish(root)
            root.set_meta("alex_tufts",root.get_child(-1).mesh.surface_get_material(0))
            badges[Tufts.KEY] = Tufts.LABEL
            grown[Tufts.KEY] = [pin]
    elif form==Form.PRISM and gems.size()==1 and grains.positions.is_empty() and not badges.has("limonite"):
        _crust(root,sd,span,centres)

func _open_shelf(p: Vector3, radius: float) -> bool:
    var tip := p+Vector3.UP*(0.42*radius)
    if not _front(tip): return false
    var eye := Vector3(0,0.215,1)
    return sites.ground.intersect_segment(tip*Sites.MAG,(tip+eye*4.0)*Sites.MAG).is_empty()

# Only a lone wedge without a coat or young neighbours leaves bare
# matrix for this late quartz crust. Each grain starts on the actual mesh.
func _crust(root: Node3D, sd: int, span: float, centres: PackedVector4Array) -> void:
    var patch := Batch.new()
    var coat := Druzy.new(sd,patch,[],{},SHARED.druzy,sites.occupied,_exposed)
    for k in 3:
        var site := Ground.take(root,span*(0.105 if k==0 else 0.073),span*0.043,_open_shelf)
        if site.is_empty(): break
        var p: Vector3 = site[0]
        var radius: float = site[2]
        for i in 93:
            var offset := Vector2.from_angle(2.399963*i)*sqrt(i/93.0)*radius*0.80
            offset.y *= 0.73
            var foot := sites.pin(Vector2(p.x,p.z)+offset)
            if not foot.is_finite(): continue
            var r := radius*coat.rng.randf_range(0.048,0.103)
            var side := Vector3.RIGHT.rotated(Vector3.UP,coat.rng.randf()*TAU)
            var axis := Vector3.UP.rotated(side,coat.rng.randf_range(-0.31,0.31))
            coat._grain(foot,axis,side,r,true)
    if coat.pin.is_empty(): return
    patch.finish(root,"Crystal crust",_grain_material(root,centres),"crust")
    if root.has_meta("life_geometry"):
        root.get_meta("life_geometry").append(patch.positions)
    badges["crust"] = "Crystal crust"
    grown["crust"] = [coat.pin]

# Local +Y and an independent material let the card animate every blade.
func _bud(root: Node3D, stream: RandomNumberGenerator, radius: float, length: float) -> MeshInstance3D:
    var half := length*0.39
    var gem := Prism.new(Vector3.UP*half,Basis.IDENTITY,Vector3(radius,half,0.42*radius),
        Vector4(1.34,1.56,1.52,2.01),0.11,stream.randf_range(0.33,0.71),stream)
    var batch := Batch.new()
    gem.draw(batch,0)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/alexandrite.gdshader")
    mat.set_shader_parameter("free_plate",true)
    mat.set_shader_parameter("tone",tone)
    mat.set_shader_parameter("lattice",load("res://assets/astra/alex_lattice.png"))
    mat.set_shader_parameter("sizes",PackedVector4Array([Vector4(radius,half,gem.abc.z,gem.chromium)]))
    mat.set_shader_parameter("habit",PackedVector4Array([gem.habit]))
    mat.set_shader_parameter("scars",gem.scars)
    if root.get_meta("irid_area")==1.0: mat.set_shader_parameter("irid_area",1.0)
    batch.finish(root,"Bud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",batch.positions)
    return body

# The reveal wraps the specimen and only copies selected metadata. Listen
# on the actual viewer, after its gesture recognizer has rejected drags.
class CardLamp extends Node:
    var apply: Callable
    var lamps: Array[Light3D] = []
    var daylight: Array[Color] = []
    var power := PackedFloat32Array()
    var level := 0.0
    var warm := false
    var transition: Tween

    func _ready() -> void:
        var studio := get_viewport()
        var view := studio.get_parent()
        if view and view.has_signal("tapped"):
            view.connect("tapped",toggle)
            for lamp in studio.find_children("*","Light3D",true,false):
                if lamp.get_viewport()!=studio: continue
                lamps.append(lamp)
                daylight.append(lamp.light_color)
                power.append(lamp.light_energy)

    func toggle() -> void:
        warm = not warm
        if transition: transition.kill()
        transition = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        transition.tween_method(fade,level,1.0 if warm else 0.0,0.82)

    func fade(k: float) -> void:
        level = k
        apply.call(get_parent(),k)
        illuminate(k)

    func illuminate(k: float) -> void:
        for i in lamps.size():
            if not is_instance_valid(lamps[i]): continue
            var tint := Color("ffbf7e") if i==0 else (Color("ffd4ac") if i%2 else Color("ffa657"))
            lamps[i].light_color = daylight[i].lerp(tint,k)
            lamps[i].light_energy = power[i]*lerpf(1.0,1.14 if i==0 else 0.87,k)

    func _exit_tree() -> void:
        if transition: transition.kill()
        if level>0.0: illuminate(0.0)
