## Rock crystal. Each growth habit has its own scaffold and its own negative
## space. The bed margin, colour, facets and internal deposits roll separately.
extends RefCounted

const Planet := preload("res://scripts/astra/common/planet.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Point := preload("res://scripts/astra/quartz_point.gd")
const Crag := preload("res://scripts/astra/quartz_crag.gd")
const Young := preload("res://scripts/astra/quartz_young.gd")
const Stilbite := preload("res://scripts/astra/quartz_stilbite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Sites := preload("res://scripts/astra/quartz_sites.gd")
const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
var rainbow := Rainbow.new()
const SHARED := {
    "inkspots":{"chance":0.11, "scale":Vector2(2.02,0.70),
        "tones":[Dendrite.Tone.SILVER,Dendrite.Tone.MANGANESE,Dendrite.Tone.BLACK,Dendrite.Tone.GOLD],
        "habits":[Dendrite.Habit.LACE,Dendrite.Habit.CORAL,Dendrite.Habit.PLUME,
            Dendrite.Habit.WIRE,Dendrite.Habit.MOSS,Dendrite.Habit.FRACTURE]},
    "tufts":{"chance":0.16,"radius":0.219,"count":3,
        "forms":[Tufts.Form.FAN,Tufts.Form.NEEDLES,Tufts.Form.PUFF],
        "tones":[Tufts.Tone.GOLD,Tufts.Tone.WHITE,Tufts.Tone.RUST,Tufts.Tone.GREEN,Tufts.Tone.DARK]},
    "bubbles":{"chance":0.08},
    "coral":{"chance":0.078,"radius":0.21,"tint":Color(0.88,0.097,0.084),"count":3},
    "sprout":{"chance":0.052,"radius":0.15},
    "zoned":{"chance":0.144},
    "irid":{"chance":0.18,"blaze":0.045},
    "enhydro":{"chance":0.19, "max_wear":1.0, "min_light":0.55,
        "level":0.51, "grade":0.82, "tint":Vector3(0.73,0.93,1.0)},
    "anomaly":{"chance":0.144, "tint":Vector3(0.58,0.91,1.0), "scale":1.27,
        "level":0.55, "density":0.91, "cubic":false, "shift":0.36},
    "druzy":{"chance":0.095, "scale":1.21, "density":0.045, "slope":0.025,
        "front":0.16, "tint":Vector3(0.81,0.94,1.0), "bounce":0.47},
    "limonite":{"chance":0.09, "tint":Vector3(1.0,0.88,0.62), "density":0.94, "height":1.18},
    "silver":{"chance":0.085, "scale":0.86, "clusters":3, "shine":0.78, "bounce":0.48}
}
const LIMIT := 16
const HABITS := ["alpine","japan","cathedral","sceptre","bridge","spray","floater"]
const HABIT_KEYS := ["","twin","","scepter",Atypical.KEY,"","floater"]
const LABELS := ["","Twin","","Scepter",Atypical.LABEL,"","Floater"]
const INCLUSIONS := ["","rutile","phantom",IrisVeil.KEY,"fire_plume",Dendrite.KEY]
const NAMES := ["","Rutile","Phantom",IrisVeil.LABEL,"Fire plume",Dendrite.LABEL]
enum Habit { ALPINE, JAPAN, CATHEDRAL, SCEPTRE, BRIDGE, SPRAY, FLOATER }
enum Deposit { WATER, RUTILE, PHANTOM, IRIS, FIRE, DENDRITE }
enum Ghost { GREEN, SNOW, SILVER, NESTED }

# The dummy renderer allocates resource IDs without a thread-safe pool.
# Only serialize the upload there. No shared meshes, draws or seed state.
static var _dummy_upload := Mutex.new()

var asset_quartz := load("res://shaders/astra/quartz.gdshader") as Shader
var asset_quartz_growth := load("res://assets/astra/quartz_growth.png") as Texture2D
var rng := RandomNumberGenerator.new()
var facets := RandomNumberGenerator.new()
var crag: Crag
var habit: int
var inclusion: int
var ghost: int
var hand: float
var mist: float
var cast: float
var points: Array[Point] = []
var roots := PackedVector4Array()
var genes := {}
var grown := {}
var neck := 0.0
var anomaly := -1.0
var grains := Batch.new()
var sight := TriangleMesh.new()

var window: Planet.OpticalWindow

static func draws(seed_v: int, optical: Planet.OpticalWindow = null) -> Vector3i:
    if not optical: optical = Planet.OpticalWindow.new(Planet.genes(seed_v,"quartz"))
    var traits := RandomNumberGenerator.new()
    traits.seed = seed_v ^ 0x4ab35fc6
    var u := traits.randf()
    var v := optical.roll(traits)
    var form := Habit.ALPINE
    if u<0.15: form = Habit.JAPAN
    elif u<0.34: form = Habit.CATHEDRAL
    elif u<0.47: form = Habit.SCEPTRE
    elif u<0.59: form = Atypical.choose(u,0.47,0.07,[Habit.BRIDGE],Habit.ALPINE)
    elif u<0.72: form = Habit.SPRAY
    # Preserve both former seed ranges and the other deposits. Only the look varies.
    var look := Ghost.GREEN
    var inside := Deposit.WATER
    if v<0.15: inside = Deposit.RUTILE
    elif v<0.29: inside = Deposit.PHANTOM
    elif v<0.40: inside = Deposit.IRIS
    elif v<0.48: inside = Deposit.FIRE
    elif v<0.585:
        inside = Deposit.PHANTOM
        var pattern := traits.randf()
        look = Ghost.SNOW if pattern<0.32 else (Ghost.SILVER if pattern<0.64 else Ghost.NESTED)
    elif v<0.585+SHARED.inkspots.chance: inside = Deposit.DENDRITE
    return Vector3i(form,inside,look)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _badge(key: String, label: String, anchor: Array) -> void:
    genes[key] = label
    grown[key] = [anchor]

func _point(start: Vector3, dir: Vector3, length: float, r: float,
        roll: float, pointed := false, flat := 1.0) -> Point:
    var fog := mist+0.27*(1.0-smoothstep(0.09,0.30,r))
    var side := not points.is_empty() and not (habit==Habit.SCEPTRE and points.size()==1)
    var youth := 1.0-smoothstep(0.13,0.225,r) if side else 0.0
    var p := Point.new(facets,start,dir,roll,length,r,fog,pointed,flat,youth)
    points.append(p)
    return p

func _plant(x: float, z: float, dir: Vector3, length: float, r: float,
        roll := -10.0, flat := 1.0) -> Point:
    var q := Vector2(x*hand,z)
    var site := crag.pin(q)
    if not site.is_finite():
        site = crag.pin(q*0.75)
    if not site.is_finite(): site = crag.hub
    dir.x *= hand
    dir = dir.normalized()
    var depth := 0.67*r+0.026
    var p := _point(site-dir*depth,dir,length+depth,r,_f(0,TAU) if roll < -9 else roll,false,flat)
    crag.shadow(site,1.86*r+0.042,0.92)
    crag.shadow(site+dir*(r*0.79),1.31*r+0.059,0.77)
    roots.append(Vector4(site.x,site.z,r,points.size()-1))
    return p

# A broad, clear window, one high spur behind and a much lower counterweight.
func _alpine() -> void:
    var height := _f(1.55,1.98)
    var lean := _f(0.055,0.35)
    var width := _f(0.344,0.456)
    var flank := rng.randf()
    _plant(-0.09,0.035,Vector3(lean,1,_f(-0.13,0.13)),height,width)
    if flank<0.42:
        # A low fork, with a large uninterrupted prism above it.
        _plant(-0.346,-0.12,Vector3(_f(-0.83,-0.43),1,-0.06),height*_f(0.26,0.44),width*_f(0.39,0.57))
        _plant(0.23,-0.08,Vector3(0.38,1,0.05),height*_f(0.29,0.43),width*_f(0.42,0.61))
    elif flank<0.71:
        # A single large fellow growing up the back of the leader.
        _plant(0.23,-0.18,Vector3(lean+_f(0.13,0.34),1,-0.18),height*_f(0.61,0.79),width*_f(0.52,0.73))
        _plant(0.38,0.03,Vector3(_f(0.54,0.92),1,0.09),height*_f(0.21,0.39),width*_f(0.31,0.48))
    else:
        _plant(-0.34,-0.085,Vector3(_f(-0.66,-0.26),1,-0.09),height*_f(0.46,0.71),width*_f(0.49,0.71))
        _plant(0.31,-0.12,Vector3(lean+_f(0.28,0.64),1,-0.13),height*_f(0.31,0.56),width*_f(0.37,0.61))
    _plant(-0.28,0.19,Vector3(_f(-0.54,-0.21),1,0.52),_f(0.31,0.58),_f(0.12,0.18))

# The pair shares a nucleation site. Tilt the entire 84°33' V in space.
func _japan() -> void:
    var opening := deg_to_rad(42.275)
    var twist := _f(-0.15,0.15)
    var axis := Basis(Vector3.UP,_f(-0.24,0.24))*Basis(Vector3.BACK,twist)
    var r := _f(0.307,0.392)
    var height := _f(1.45,1.77)
    for i in 2:
        var dir := axis*Vector3.UP.rotated(Vector3.BACK,opening if i==0 else -opening)
        _plant(0,0,dir,height,r,PI*0.5+_f(-0.28,0.28),_f(0.69,0.88))
        height *= _f(0.79,1.04)
        r *= _f(0.83,1.05)
    _plant(0.068,-0.20,Vector3(0.14,1,-0.42),_f(0.44,0.67),_f(0.127,0.174))
    for sign_x: float in [-1.0,1.0]:
        _plant(sign_x*0.36,0.077,Vector3(sign_x*1.35,1,0.49),_f(0.39,0.72),_f(0.123,0.198))

# Parallel growth in stepped ribs. Leave one long unbroken front face.
func _cathedral() -> void:
    var dir := Vector3(_f(-0.06,0.19),1,_f(-0.12,0.11))
    var roll := _f(0.0,TAU)
    var h := _f(1.62,2.03)
    var r := _f(0.273,0.365)
    _plant(-0.065,0.025,dir,h,r,roll)
    var accent := -1.0 if rng.randf()<0.5 else 1.0
    for sign_x: float in [-1.0,1.0]:
        var start := _f(0.80,0.93) if sign_x==accent else _f(0.50,0.72)
        for i in 3:
            var x := -0.035+sign_x*(0.239+0.153*i)
            var z := _f(-0.16,0.105)
            var shaft := dir+Vector3(sign_x*(0.062+0.039*i),0,z*0.28)
            _plant(x,z,shaft,h*start,r*_f(0.55,0.81),roll+_f(-0.12,0.12))
            start = maxf(0.255,start-_f(0.12,0.233))
    for i in 3:
        var x := (i-1)*0.209+0.04
        var z := -0.26 if i==1 else _f(0.18,0.25)
        var length := 0.79 if i==1 else _f(0.30,0.57)
        _plant(x,z,dir+Vector3(x*0.21,0,z*0.34),h*length,r*_f(0.39,0.59),roll+0.07)

# A second generation encloses the end of a much narrower older prism.
func _sceptre() -> void:
    var axis := Vector3(_f(0.10,0.35),1,_f(-0.08,0.11)).normalized()
    var dir := axis*Vector3(hand,1,1)
    var r := _f(0.337,0.416)
    var roll := _f(0,TAU)
    var shaft := _f(0.81,1.01)
    var site := crag.pin(Vector2(-0.155*hand,0.02))
    var head := _point(site+dir*shaft,dir,r*_f(3.31,3.96),r,roll,true)
    var stem_r := r*_f(0.40,0.57)
    var apothem := 0.86
    neck = apothem*stem_r/r*head.widths.w
    var stem := _plant(-0.155,0.02,axis,shaft+neck*r,stem_r,roll)
    head.open_base(neck)
    stem.open_stem(apothem)
    _plant(-0.38,-0.08,Vector3(_f(-0.52,-0.25),1,-0.06),_f(0.67,1.1),_f(0.156,0.226))
    _plant(0.23,-0.17,Vector3(0.60,1,-0.29),_f(0.51,0.82),_f(0.146,0.191))
    _plant(0.24,0.17,Vector3(0.33,1,0.57),_f(0.32,0.49),0.127)

# A double-ended crystal resting across two pillars, with air underneath.
func _bridge() -> void:
    var axis := Vector3(hand,_f(0.36,0.72),_f(-0.21,0.12)).normalized()
    var mid := Vector3(-hand*0.058,_f(0.83,1.01),0.065)
    var length := _f(2.17,2.54)
    var r := _f(0.301,0.389)
    _point(mid-axis*length*0.5,axis,length,r,_f(0,TAU),true)
    # The low point beds into a dense short tuft. The opposite shoulder
    # grows through a tall oblique comb; keep an opening between them.
    for sign_x: float in [-1.0,1.0]:
        var high := sign_x>0.0
        var x := _f(0.20,0.37) if high else _f(-0.57,-0.42)
        var z := _f(-0.17,-0.055) if high else _f(0.02,0.11)
        var support := crag.pin(Vector2(hand*x,z))
        var end := mid+axis*(sign_x*length*0.228)
        end += Vector3(0,_f(0.087,0.21) if high else 0.037,-0.085)
        var dir := (end-support).normalized()
        var width := _f(0.184,0.226) if high else _f(0.152,0.196)
        _plant(x,z,dir*Vector3(hand,1,1),support.distance_to(end),width)
        if high:
            _plant(0.44,0.035,Vector3(_f(0.38,0.56),1,0.17),_f(0.59,0.88),_f(0.136,0.207))
        else:
            _plant(-0.37,-0.19,Vector3(-0.55,1,-0.16),_f(0.45,0.69),_f(0.136,0.186))
    _plant(0.33,-0.24,Vector3(_f(-0.27,-0.01),1,-0.12),_f(0.84,1.29),_f(0.142,0.188))
    _plant(0.51,-0.12,Vector3(_f(0.57,0.96),1,-0.25),_f(0.44,0.64),0.122)

func _spray() -> void:
    var angle := _f(-0.39,0.39)
    var tall := _f(1.51,1.81)
    _plant(0,0.064,Vector3(sin(angle),cos(angle),0.1),tall,_f(0.191,0.258))
    for sign_x: float in [-1.0,1.0]:
        var count := rng.randi_range(4,6)
        var span := _f(0.87,1.16)
        var taper := _f(0.28,0.55)
        for i in count:
            var u := (i+1.0)/count
            var theta := angle*(1.0-u)+sign_x*(span*u+_f(-0.078,0.11))
            var z := _f(-0.21,-0.10) if i%2==0 else _f(0.03,0.17)
            var h := tall*(1.0-taper*u)*_f(0.68,1.09)
            _plant(sign_x*u*0.33,z,Vector3(sin(theta),cos(theta),z*1.41),h,_f(0.093,0.166))
    _plant(-0.18,0.22,Vector3(-0.32,1,0.55),_f(0.54,0.85),0.134)

func _grow(seed_v: int, share: Dictionary, integ := 100) -> void:
    rng.seed = seed_v ^ 0x71f0ae65
    facets.seed = seed_v ^ 0x305b06ee
    window = Planet.OpticalWindow.new(Planet.genes(seed_v,"quartz"))
    var style := draws(seed_v,window)
    habit = style.x
    inclusion = style.y
    ghost = style.z
    hand = -1.0 if rng.randf()<0.5 else 1.0
    mist = lerpf(0.075,0.66,pow(_f(0,1),0.84))
    cast = _f(0.0,1.0)
    if share.kind=="none": habit=Habit.FLOATER
    var size := [0.872,0.96,0.94,0.84,1.04,0.98,0.0][habit] as float
    if habit!=Habit.FLOATER: crag = Crag.new(seed_v,size*_f(0.95,1.075),share.kind)
    match habit:
        Habit.FLOATER:
            Floater.grow(rng,_point,_f(2.05,2.56),_f(0.398,0.51),rng.randi_range(0,5))
        Habit.JAPAN: _japan()
        Habit.CATHEDRAL: _cathedral()
        Habit.SCEPTRE: _sceptre()
        Habit.BRIDGE: _bridge()
        Habit.SPRAY: _spray()
        _: _alpine()
    if integ<88:
        var broken := 0
        for i in points.size():
            if habit==Habit.SCEPTRE and i==1: continue
            if habit==Habit.BRIDGE and i in [1,3]: continue
            points[i].break_tip(integ,habit==Habit.BRIDGE and i==0,i==0)
            broken += 1
            if broken>=2 and integ>=70: break
            if broken>=3 and integ>=50: break
            if broken>=maxi(3,ceili(0.65*points.size())): break
    if not HABIT_KEYS[habit].is_empty():
        var piece := points[1] if habit==Habit.JAPAN else points[0]
        var level := 0.21 if habit==Habit.SCEPTRE else 0.77
        _badge(HABIT_KEYS[habit],LABELS[habit],piece.anchor(level))

func _common(seed_v: int) -> Array[String]:
    var extra := RandomNumberGenerator.new()
    extra.seed = seed_v ^ 0x5ba9f247
    var lead := points[0]
    # Give existing water pockets and anomalies priority on their original seeds.
    var empty := inclusion in [Deposit.WATER,Deposit.DENDRITE]
    var rolls := Inclusions.draw(extra,SHARED,lead.wear,Vector3.ONE*lead.haze*0.52,empty,false,window)
    if "anomaly" in rolls:
        anomaly = extra.randf()
        if not Inclusions.kept(seed_v,"quartz"): anomaly = -1.0
        _badge("anomaly","Anomaly",lead.anchor(SHARED.anomaly.level))
    elif empty and "enhydro" in rolls:
        _badge("enhydro","Enhydro",lead.anchor(SHARED.enhydro.level))
    if genes.has("anomaly") or genes.has("enhydro"): inclusion=Deposit.WATER
    if inclusion!=Deposit.WATER:
        var level := 0.61 if inclusion==Deposit.PHANTOM else (0.53 if inclusion==Deposit.DENDRITE else 0.50)
        _badge(INCLUSIONS[inclusion],NAMES[inclusion],lead.anchor(level))
    if crag and "limonite" in rolls:
        var best := -INF
        var pin := []
        for root in roots:
            var point := points[int(root.w)]
            var level := (0.67*point.radius+0.15)/(point.height*point.radius)
            var hit := point.anchor(clampf(level,0.12,0.61))
            var pos: Vector3 = hit[0]
            var rise := pos.y-crag.height(Vector2(pos.x,pos.z))
            var score := pos.z+point.radius-absf(rise-0.09)*2.5
            if score>best:
                pin = hit
                best = score
        _badge("limonite","Limonite stains",pin)
    var zones := RandomNumberGenerator.new()
    zones.seed = seed_v ^ 0x7d43211
    if window.roll(zones)<SHARED.zoned.chance: _badge("zoned","Zoned",lead.anchor(0.47))
    return rolls

# Express the host's actual half spaces about the cavity, in specimen
# axes and units of one prism radius. Include the open neck of a scepter.
func _water(drop: Enhydro) -> void:
    var lead := points[0]
    var level: float = lead.height*SHARED.enhydro.level
    var walls: Array[Plane] = []
    for wall in lead.bounds:
        var n := Vector3(wall.x,wall.y,wall.z)
        walls.append(Plane(lead.frame*n,wall.w-n.y*level).normalized())
    if neck>0.0: walls.append(Plane(-lead.frame.y,level-neck))
    drop.shape(walls,lead.radius,SHARED.enhydro.grade,lead.phase,hand)
    var start := Vector3.UP*level+lead.frame.transposed()*drop.origin
    grown.enhydro = [lead.project(start,Vector3(0,0.21,1))]

func _visible(p: Vector3) -> bool:
    return sight.intersect_segment(p*64.0,(p+Druzy.VIEW*5.0)*64.0).is_empty()

func _coats(seed_v: int, rolls: Array[String], solids: PackedVector3Array) -> void:
    if not ("druzy" in rolls or "silver" in rolls): return
    var scene := solids.duplicate()
    scene.append_array(crag.slab.positions)
    sight.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*64.0)*scene)
    # Choose the companion and life sites after both carpets are complete.
    var reserved := func(_p: Vector3,_r: float) -> bool: return false
    if "druzy" in rolls and genes.size()<5:
        var windows := {}
        for key in grown: windows[key] = grown[key][0][0]
        var hosts: Array[Facets] = []
        for p in points:
            var host := Facets.new(p.origin,p.frame,p.radius)
            for i in p.faces.size():
                var plane := p.bounds[i]
                if plane==p.chip or plane==p.fracture: continue
                host.add(p.faces[i],Vector3(plane.x,plane.y,plane.z))
            hosts.append(host)
        var frost := Druzy.new(seed_v,grains,hosts,windows,SHARED.druzy,reserved,_visible)
        if not frost.pin.is_empty(): _badge("druzy","Druzy coat",frost.pin)
    if "silver" in rolls and genes.size()<5:
        var up := Vector3(-crag.dip.x,1,-crag.dip.y).normalized()
        var bed := Basis(Quaternion(Vector3.UP,up))
        var metal := Silver.new(seed_v,grains,SHARED.silver,crag.slab,bed,crag.depth,
            crag.parting.x-crag.dip.x,crag.phase,reserved,_visible)
        if not metal.pin.is_empty(): _badge("silver","Silver",metal.pin)

func _finish_coats(root: Node3D) -> void:
    if grains.positions.is_empty(): return
    var centers := PackedVector4Array()
    for p in points:
        var center := p.world(Vector3.UP*p.height*0.5)
        centers.append(Vector4(center.x,center.y,center.z,p.radius))
    var ice := Vector3(0.6,0.79,1.0).lerp(Vector3(1,0.91,0.74),cast)
    var mat := Grains.material(centers,ice,SHARED.druzy,SHARED.silver)
    mat.set_shader_parameter("strata",Basis.IDENTITY)
    mat.set_shader_parameter("phase",crag.phase)
    mat.set_shader_parameter("stone",crag._scan)
    mat.set_shader_parameter("relief",crag._relief)
    Grains.finish(root,grains,mat)

func _rutile(mat: ShaderMaterial) -> void:
    var p := points[0]
    var starts := PackedVector4Array()
    var stems := PackedVector4Array()
    var front := p.frame.transposed()*Vector3.BACK
    front.y = 0
    front = front.normalized()
    var side := Vector3.UP.cross(front)*hand
    # A tangled fan, a tighter crossing sheaf and loose fragments. Bends
    # are offsets from the chord, stored in the same frame as the glass.
    var bends := PackedVector4Array()
    var joint := -side*_f(0.25,0.65)+Vector3.UP*(p.height*_f(0.26,0.42))
    var branch := side*_f(0.30,0.67)+Vector3.UP*(p.height*_f(0.23,0.37))
    var spread := _f(0.64,1.42)
    var reach := _f(0.71,0.89)
    var cross_level := _f(0.49,0.72)
    var phase := _f(-0.19,0.21)
    var fan := rng.randi_range(13,20)
    for i in 28:
        var t := (i+_f(-0.32,0.32))/float(fan)
        var a := joint+side*_f(-0.065,0.065)+front*_f(-0.19,0.17)+Vector3.UP*_f(-0.19,0.13)
        var x := clampf((t-0.35)*spread+phase,-0.77,0.79)
        var b := side*x+Vector3.UP*(p.height*(reach+_f(-0.14,0.087)))+front*_f(-0.49,0.46)
        if i>=fan:
            a = branch+side*_f(-0.08,0.09)+Vector3.UP*_f(-0.13,0.19)+front*_f(-0.34,0.15)
            b = -side*_f(0.29,0.85)+Vector3.UP*(p.height*(cross_level+_f(-0.07,0.13)))+front*_f(-0.53,0.29)
        if i>=24:
            a += front*_f(-0.21,0.34)+Vector3.UP*_f(0.24,0.79)
            b += side*_f(-0.19,0.51)+Vector3.UP*_f(-0.86,0.74)
        b = a.lerp(b,_f(0.38,0.78) if i%4==2 else _f(0.81,1.09))
        if i%5==1: a = a.lerp(b,_f(0.14,0.52))
        var chord := b-a
        var thickness := _f(0.0016,0.0068)
        var bend := (side*_f(-0.054,0.054)+front*_f(-0.083,0.083)).slide(chord.normalized())
        bend *= minf(1.0,0.51*chord.length())
        var kink := _f(0.27,0.74) if rng.randf()<0.31 else 0.0
        starts.append(Vector4(a.x,a.y,a.z,thickness))
        stems.append(Vector4(chord.x,chord.y,chord.z,_f(0.22,0.81) if i%6==2 else -1.0))
        bends.append(Vector4(bend.x,bend.y,bend.z,kink))
    mat.set_shader_parameter("needles",starts)
    mat.set_shader_parameter("stems",stems)
    mat.set_shader_parameter("bends",bends)

# The same closed points and optical planes on another mineral's ledge.
# The host still owns the grounding, shadows, survey and mass accounting.
func companion_piece(batch: Batch, foot: Vector3, axis: Vector3, h: float, r: float) -> void:
    assert(points.size()<LIMIT)
    var p := Point.new(facets,foot-axis*r,axis,facets.randf()*TAU,h+r,r,
        facets.randf_range(0.055,0.26))
    p.emit(batch,points.size())
    points.append(p)

func finish_companion(root: Node3D, batch: Batch, sd: int) -> void:
    cast = 0.19
    var zoning := RandomNumberGenerator.new()
    zoning.seed = sd ^ 0x7f491d6
    var zoned := zoning.randf()<0.27
    if zoned: genes.zoned = "Zoned"
    root.set_meta("quartz_zoned",zoned)
    _glass(root,batch,sd)

func _glass(root: Node3D, crystal: Batch, sd: int, draw := {}) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = asset_quartz
    mat.set_shader_parameter("zoned",genes.has("zoned"))
    mat.set_shader_parameter("irid_area",rainbow.area)
    if crag: crag.bind(mat)
    else:
        mat.set_shader_parameter("free_crystal",true)
        mat.set_shader_parameter("bed",Vector4(1,1,0,0))
    if inclusion == Deposit.DENDRITE: Dendrite.bind(mat,sd,SHARED.inkspots)
    if inclusion == Deposit.RUTILE: _rutile(mat)
    var params := {}
    for key in ["cores","spins","widths","crowns","cuts","breaks","traits"]:
        var uniform := PackedVector4Array()
        uniform.resize(LIMIT)
        params[key] = uniform
    for i in points.size():
        var p := points[i]
        var q := p.frame.get_rotation_quaternion().inverse()
        params.cores[i] = Vector4(p.origin.x,p.origin.y,p.origin.z,p.radius)
        params.spins[i] = Vector4(q.x,q.y,q.z,q.w)
        params.widths[i] = p.widths
        params.crowns[i] = p.crown
        params.cuts[i] = p.chip
        params.breaks[i] = p.fracture
        params.traits[i] = Vector4(p.height,p.phase,p.haze,p.wear)
    for key in params: mat.set_shader_parameter(key,params[key])
    mat.set_shader_parameter("count",points.size())
    mat.set_shader_parameter("neck",neck)
    mat.set_shader_parameter("inclusion",inclusion)
    if inclusion==Deposit.PHANTOM: mat.set_shader_parameter("phantom_style",ghost)
    mat.set_shader_parameter("quartz_tint",cast)
    IrisVeil.bind(mat,&"veils",&"striae")
    Inclusions.bind(mat,genes,hand,anomaly,SHARED)
    if root is Enhydro:
        mat.set_shader_parameter("channel_level",SHARED.enhydro.level)
        mat.set_shader_parameter("water_tint",SHARED.enhydro.tint)
        root.seal(mat)
    if anomaly>=0: mat.set_shader_parameter("channel_level",SHARED.anomaly.level)
    if not draw.is_empty():
        var lead := points[0]
        var center := lead.world(Vector3.UP*lead.height*0.55)
        Planet.bind(root,sd,draw,genes,grown,mat,crystal,center,lead.radius)
    crystal.finish(root,"Points",mat,"crystal")

func _bud(root: Node3D, stream: RandomNumberGenerator, radius: float, length: float) -> MeshInstance3D:
    var bud := Young.new()
    bud.bed=crag
    bud.rng=stream
    bud.cut=stream
    bud._add(Vector3.UP*radius*1.14,Vector3.UP,radius,length-1.14*radius)
    bud.finish(root,cast,asset_quartz_growth)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override=body.mesh.surface_get_material(0)
    body.remove_meta("crystal")
    body.set_meta("sprout_faces",bud.batch.positions)
    return body

func _growth_kind(sd: int) -> String:
    if genes.size()>=5 or not crag: return ""
    var pick := RandomNumberGenerator.new()
    pick.seed = sd ^ 0x29da781
    var draw := pick.randf()
    var limit := 0.0
    for key in ["sprout","coral","bubbles",Tufts.KEY]:
        limit+=SHARED[key].chance
        if draw<limit: return key
    return ""

func _growth(root: Node3D, sd: int, span: float, kind: String) -> void:
    if kind=="sprout":
        var pin := Sprout.grow(root,sd,_bud,SHARED.sprout.radius,Color.WHITE)
        if not pin.is_empty(): _badge("sprout","Living druse",pin)
    elif kind=="coral":
        var style: Dictionary = SHARED.coral
        var pin := Coral.new().grow(root,sd,style.radius,style.tint,style.count)
        if not pin.is_empty(): _badge("coral","Coral",pin)
    elif kind=="bubbles":
        var pins := Bubbles.place(root,sd,span)
        if not pins.is_empty():
            genes["bubbles"]="Bubbles"
            grown["bubbles"]=pins

func make(seed_v: int, share: Dictionary, integ := 100) -> Node3D:
    if LifeSurvey.prefetch.is_valid() and share.kind!="none": LifeSurvey.prefetch.call(seed_v)
    _grow(seed_v,share,integ)
    var rolls := _common(seed_v)
    var root := Enhydro.new() if genes.has("enhydro") else Node3D.new()
    if root is Enhydro: _water(root)
    root.name = "Rock Crystal"
    var companion := Stilbite.new()
    if crag: companion.place(seed_v,crag,points,share.kind)
    if companion.span>0:
        _badge("stilbite","Stilbite",companion.pin)
    var young := Young.new()
    if crag: young.populate(seed_v,crag,points,roots,Vector3(companion.site.x,companion.site.z,companion.span))
    var glass := Batch.new()
    for i in points.size():
        points[i].emit(glass,i)
    rainbow.coat(seed_v,glass,SHARED.irid.chance,SHARED.irid.blaze)
    root.set_meta("irid_area",rainbow.area)
    if rainbow.area>0: _badge("irid",rainbow.label(),rainbow.pin)
    var solids := glass.positions.duplicate()
    solids.append_array(young.batch.positions)
    solids.append_array(companion.batch.positions)
    var growth := ""
    var tufts: Tufts
    var image: Image
    if crag:
        _coats(seed_v,rolls,solids)
        solids.append_array(grains.positions)
        LifeSurvey.publish(root,glass.positions,[crag.slab.positions,young.batch.positions,companion.batch.positions,grains.positions])
        if LifeSurvey.crowns:
            var boxes := []
            for point in points:
                var box := AABB()
                for face in point.faces:
                    for v in face: box=box.expand(v*point.radius)
                boxes.append({bounds=box,inverse=Transform3D(point.frame,point.origin).inverse()})
            root.set_meta("life_field",{rim=crag.rim,boxes=boxes,keys_by_part={0:glass.coords,2:young.batch.coords}})
        if LifeSurvey.ground: root.set_meta("life_top",[crag.top,Crag.MAG])
        Sites.new().publish(root,crag,solids)
        growth=_growth_kind(seed_v)
        if growth==Tufts.KEY:
            tufts=Tufts.new()
            var pin := tufts.grow(root,seed_v,SHARED.tufts,crag.pin,crag.shadow)
            if not pin.is_empty(): _badge(Tufts.KEY,Tufts.LABEL,pin)
        image = crag.profile()
    else:
        LifeSurvey.publish(root,glass.positions,[])
        Floater.publish(root)
    var guard := DisplayServer.get_name()=="headless"
    var quartz := glass.volume()+young.batch.volume()
    var guest := companion.batch.volume()
    var rock := crag.slab.volume()*1.47 if crag else 0.0
    if guard: _dummy_upload.lock()
    var oxide: Dictionary = SHARED.limonite if genes.has("limonite") else {}
    if crag: crag.finish(root,image,oxide)
    young.finish(root,cast,asset_quartz_growth,oxide)
    companion.finish(root)
    _glass(root,glass,seed_v,window.draw)
    _finish_coats(root)
    var span := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            span = span.merge(part.get_aabb()) if span.has_volume() else part.get_aabb()
    root.set_meta("mass",{rock=rock, min=quartz*2.65+guest*2.16,
        span=span.get_longest_axis_size(), units=quartz+guest})
    if tufts: tufts.finish(root)
    else: _growth(root,seed_v,span.get_longest_axis_size(),growth)
    if guard: _dummy_upload.unlock()
    root.set_meta("rock_share",share)
    root.set_meta("astra_genes",Batch.card_badges(genes))
    root.set_meta("grown",grown)
    Inclusions.settle(root,seed_v,"quartz")
    root.set_meta("glow",Color("26465c").lerp(Color("71503a"),cast*cast))
    return root
