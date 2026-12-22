extends RefCounted

const TITLE := "Fluorite"
const Cell := preload("res://scripts/astra/fluorite_cell.gd")
const Matrix := preload("res://scripts/astra/fluorite_matrix.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Druse := preload("res://scripts/astra/fluorite_druse.gd")
const Spray := preload("res://scripts/astra/fluorite_spray.gd")
const Sites := preload("res://scripts/astra/fluorite_sites.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const Tufts := Outcrop.Tufts
const FIBRES := {forms=[Tufts.Form.FAN,Tufts.Form.PUFF],
    tones=[Tufts.Tone.WHITE,Tufts.Tone.GOLD],radius=0.20,count=3}
var film := Rainbow.new()
var floating := false
var phantom_style := -1
const LIMIT := 10
# The game reserves the rock for its own companion. Keep the older
# spray generator available without shifting the other random rolls.
const ENABLE_COMPANIONS := false
enum Habit { POCKET, TWIN, STAIR, DIAMOND, GATE, TWIST }
enum Zone { CLEAR, TIDAL, HONEY, BLOSSOM, DUSK, BANDED }
const PALETTE_NAMES := {tidal="Green",honey="Honey",blossom="Wild rose",dusk="Violet",
    bands="Rainbow bands",green="Green",violet="Violet",clear="Clear",blue="Blue"}

const SHARED := {
    "enhydro":{"chance":0.082, "max_wear":1.0, "min_light":0.0},
    "chlorite":{"chance":0.096, "zone":0.076, "flakes":false},
    "anomaly":{"chance":0.065, "tint":Vector3(0.52,0.84,1.0), "scale":1.12,
        "density":0.76, "cubic":true, "shift":0.52},
    "limonite":{"chance":0.095, "tint":Vector3(1.0,0.93,0.74), "density":0.91, "height":0.92},
    "druzy":{"chance":0.115, "scale":1.19, "density":0.13, "slope":-0.045,
        "front":0.22, "tint":Vector3(0.73,0.92,1.0), "bounce":0.44},
    "silver":{"reserved":true, "chance":0.14, "scale":0.78, "clusters":3, "shine":0.68, "bounce":0.58}
}

var rng := RandomNumberGenerator.new()
var habit := Habit.POCKET
var hopper := false
var zone := Zone.CLEAR
var palette := ""
var bed: Matrix
var sites: Sites
var original_sizes := PackedFloat32Array()
var cells: Array[Cell] = []
var badges := {}
var grown := {}
var hand: float
var water: Vector3
var rim: Vector3
var pearl: Vector3
var glow := Color("236983")
var inclusion := 0
var plane := Vector4.ZERO
var weather := 0.0
var anchors := {}
var joints: Array[Array] = []
var layer_origin := Vector4.ZERO
var strata := Vector4.ZERO
var anomaly := -1.0

const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"fluorite")

static func rock_share(seed_v: int) -> Dictionary:
    # Replace only ordinary pockets. Keep the arch, stair and hopper seeds.
    var layout := RandomNumberGenerator.new()
    layout.seed = seed_v ^ 0x1cb7ca42
    var steps := RandomNumberGenerator.new()
    steps.seed = seed_v ^ 0x14e3dbb7
    if layout.randf()>=0.54 and steps.randf()>=0.145 and Floater.occurs(seed_v,0.20):
        return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x68af31c7, Vector3(0.19,0.47,0.68))

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return Outcrop.build(seed_v,opts,new()._make)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _badge(key: String, title: String, c: Cell, direction: Vector3) -> void:
    badges[key] = title
    grown[key] = [c.surface(direction)]
    anchors[key] = c

func _make(seed_v: int, opts: Dictionary) -> Node3D:
    floating = rock_share(seed_v).kind=="none"
    var integ := clampi(int(opts.get("integ",100)),0,100)
    var companion := _arrange(seed_v,integ)
    var root: Node3D = Enhydro.new() if badges.has("enhydro") else Node3D.new()
    root.name = TITLE
    if not badges.has(palette):
        var host := cells[1 if habit==Habit.STAIR else 0]
        _badge(palette,PALETTE_NAMES[palette],host,Vector3(-0.37*hand,0.26,1))
    _finish(root, seed_v, companion)
    root.set_meta("composition","Floater" if floating else ["Pocket","Twins","Cascade","Octahedra","Moon gate","Twist"][habit])
    root.set_meta("palette",palette)
    root.set_meta("astra_palette",PALETTE_NAMES[palette])
    # (22.12, owner) A coloured core is its palette (Green, Violet), not a Phantom: only the ghost cube inside the cube is.
    # The badge goes last, after every draw that counts badges, so nothing else on the stone moves.
    if phantom_style<0:
        badges.erase("phantom")
        grown.erase("phantom")
    # The green chlorite growing inside is no ghost of an earlier cube but an inclusion of its own (owner, 22.12).
    elif phantom_style==0:
        badges = _renamed(badges,"phantom","chlorite","Chlorite garden")
        grown = _renamed(grown,"phantom","chlorite")
    root.set_meta("phantom_style",phantom_style)
    root.set_meta("astra_genes",Batch.card_badges(badges,palette))
    root.set_meta("grown", grown)
    Inclusions.settle(root,seed_v,"fluorite")
    root.set_meta("glow", glow)
    return root

# A new key and name in the same place of the row.
static func _renamed(record: Dictionary, from: String, to: String, label := "") -> Dictionary:
    var out := {}
    for key in record:
        if key==from: out[to] = label if label else record[key]
        else: out[key] = record[key]
    return out

func _arrange(seed_v: int, integ: int = 100) -> float:
    window = Planet.OpticalWindow.new(genes(seed_v))
    rng.seed = seed_v ^ 0x5bc47f8e
    var traits := RandomNumberGenerator.new()
    traits.seed = seed_v ^ 0x1cb7ca42
    var roll := traits.randf()
    if roll < 0.18:
        habit = Habit.TWIN
    elif roll < 0.35:
        habit = Habit.STAIR
    elif roll < 0.47:
        habit = Habit.DIAMOND
    elif roll < 0.54:
        habit = Habit.GATE
    # About 46% of finds are single colonies. Give a fraction of those
    # a stepped habit, without taking away any of the four rarer forms.
    var growth := RandomNumberGenerator.new()
    growth.seed = seed_v ^ 0x14e3dbb7
    hopper = habit == Habit.POCKET and growth.randf() < 0.145
    if habit==Habit.POCKET and not hopper and not floating:
        habit = Atypical.choose(roll,0.54,0.096,[Habit.TWIST],Habit.POCKET)
    hand = -1.0 if rng.randf() < 0.5 else 1.0
    var tone := rng.randf()
    var shade := rng.randf()
    var width := _f(1.02, 1.15)
    if habit == Habit.STAIR:
        width *= 0.89
    if habit == Habit.GATE:
        width *= 1.09
    bed = Matrix.new(seed_v, width, _f(0.60, 0.80))
    match habit:
        Habit.TWIN: _twins()
        Habit.STAIR: _stair()
        Habit.DIAMOND: _diamonds()
        Habit.GATE: _gate()
        Habit.TWIST: _twist()
        _:
            if floating:
                Floater.grow(rng,_free_cell,1.18,0.59,rng.randi_range(0,4))
                _badge("floater","Floater",cells[0],Vector3(0,0.68,1))
            else: _pocket()
    if habit != Habit.GATE and not floating:
        _satellites()
    _palette(traits.randf(), tone, shade)
    for c in cells:
        c.grade = traits.randf()
    var companion := traits.randf()
    if window.allows(): _inclusion(traits)
    _age(seed_v,integ)
    _common(seed_v)
    _contrast(seed_v)
    return companion if ENABLE_COMPANIONS else 1.0

# Independent of habit, zoning and the original inclusions. The draws
# stay in the same order when a new common trait is added at the end.
func _common(seed_v: int) -> void:
    var extra := RandomNumberGenerator.new()
    extra.seed = seed_v ^ 0x23801aac
    var head := cells[1] if habit == Habit.STAIR else cells[0]
    var capacity := 4 if ENABLE_COMPANIONS else 5
    var common := Inclusions.draw(extra,SHARED,head.wear,Vector3.ZERO,true,false,window)
    if "druzy" in common and not floating:
        _badge("druzy","Druzy",head,Vector3(0,1,0.6))
    if "chlorite" in common and badges.size() < capacity:
        phantom_style = 0
        _badge("phantom","Phantom",head,Vector3(-0.2*hand,-0.23,1.0))
    if not floating and "limonite" in common and badges.size() < capacity:
        _iron_pin()
    if "anomaly" in common and badges.size() < capacity:
        var hues := RandomNumberGenerator.new()
        hues.seed = seed_v ^ 0x12236f5a
        anomaly = hues.randf()
        if Inclusions.kept(seed_v,"fluorite"): glow = Color(water.x,water.y,water.z).lerp(Color("494067"),0.74)
        else: anomaly = -1.0
        _badge("anomaly","Anomaly",head,Vector3(0.39*hand,0.44,1))
    if "enhydro" in common and badges.size() < capacity:
        _badge("enhydro","Enhydro",head,Vector3(0,0.13,1))
    if phantom_style<0 and window.roll(extra)<0.14 and badges.size()<capacity:
        phantom_style = 1 if head.grade<0.5 else 2
        _badge("phantom","Phantom",head,Vector3(-0.31*hand,0.34,1))
    if zone!=Zone.BANDED and window.roll(extra)<0.16 and badges.size()<capacity:
        _badge("zoned","Zoned",head,Vector3(0.42*hand,-0.18,1))
    if not floating and extra.randf()<0.067 and badges.size()<capacity:
        badges.silver = "Silver"

func _free_cell(foot: Vector3, axis: Vector3, length: float, r: float, roll: float, _closed: bool) -> void:
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    _grow(foot+axis*minf(0.5*length,0.69*r) if not cells.is_empty() else Vector3.ZERO,r,frame)


# Favour a visible contact with the rock. The lead of an arch or a
# cascade can be well above the height reached by the stain.
func _iron_pin() -> void:
    var best := -INF
    var foot := cells[0]
    var direction := Vector3.BACK
    for c in cells:
        if c.center.y > 1.65*c.size+0.22: continue
        for dip: float in [0.24,0.49,0.74,1.08]:
            var ray := Vector3(-0.15*hand,-dip,1)
            var hit := c.surface(ray)
            var p := hit[0]
            var rise := p.y-bed.point(p.x,p.z).y
            var score := p.z*0.68 + c.size + hit[1].z*0.19 - 3.8*absf(rise-0.123)
            if score > best:
                best = score
                foot = c
                direction = ray
    _badge("limonite","Limonite",foot,direction)

# Only a deep body or a dark shell can carry a pale slab. Even a dark
# banded specimen has a wide pale middle, so it stays on graphite.
# The independent draw leaves all growth and badge rolls unchanged.
func _contrast(seed_v: int) -> void:
    if (zone != Zone.CLEAR and zone != Zone.DUSK) or weather >= 0.80:
        return
    var value := water.lerp(rim,0.38).dot(Vector3(0.23,0.62,0.15))
    var blue := zone == Zone.CLEAR and water.z > water.y and water.y > water.x
    if value >= 0.30 or (blue and water.z-water.x < 0.39):
        return
    var roll := RandomNumberGenerator.new()
    roll.seed = seed_v ^ 0x321986ad
    bed.pale = roll.randf() >= (0.48 if blue else 0.66)

# The archive keeps its original habits, companions and inclusions. A new
# random stream records damage and recrystallisation after deposition.
func _age(seed_v: int, integ: int) -> void:
    var history := RandomNumberGenerator.new()
    history.seed = seed_v ^ 0x347bd913
    var roll := history.randf()
    if roll < 0.07:
        weather = history.randf_range(0.01,0.10)
    elif roll < 0.21:
        weather = history.randf_range(0.82,1.0)
    else:
        weather = history.randf_range(0.25,0.71)
    for c in cells:
        var spread := 0.055+0.23*sin(weather*PI)
        c.wear = clampf(weather+history.randf_range(-spread,spread),0.015,1.0)
    for c in cells:
        c.cleave(history)
    for c in cells:
        c.nick(history)
    for pair in joints:
        pair[0].join(pair[1])
    sites = Sites.new(seed_v,bed)
    if integ < 88:
        # Keep free ledges in the same places when a corner breaks off.
        for i in cells.size():
            var intact := Batch.new()
            cells[i].draw(intact,i)
            sites.shade(intact,cells[i].center)
            original_sizes.append(cells[i].size)
        _damage(seed_v,integ)
        for pair in joints:
            pair[0].join(pair[1])
    for key in anchors:
        var host: Cell = anchors[key]
        grown[key] = [host.surface(grown[key][0][0]-host.center)]

# A second history belongs to the find, not the mineral. Its stream is
# independent of the rolls for natural weathering, habit and inclusions.
func _damage(seed_v: int, integ: int) -> void:
    if integ >= 88: return
    var blows := RandomNumberGenerator.new()
    blows.seed = seed_v ^ 0x7d24f101
    var stage := 1 if integ >= 70 else (2 if integ >= 50 else 3)
    var lead := 1 if habit == Habit.STAIR else 0
    var tilt := blows.randf_range(0.19,0.64)*hand
    var axis := Vector3(tilt,0.95,0.86)
    cells[lead].impact(blows,stage,axis)
    if stage == 1: return
    for i in cells.size():
        if i == lead or cells[i].size < 0.19: continue
        var strength := stage-1
        if stage == 3 and (i == 1 or i == 2 or blows.randf() < 0.24):
            strength = 3
        if i > 2 and blows.randf() > 0.47: continue
        cells[i].impact(blows,strength,Vector3(blows.randf_range(-0.74,0.74),1,0.79))

# Also used by the cut gem, without generating a cluster.
static func band_palette(chance: float, tone: float, shade: float, direction: float) -> Dictionary:
    var water := Vector3(0.022,0.51,0.225).lerp(Vector3(0.032,0.59,0.54),tone)
    var rim := Vector3(0.245,0.046,0.495).lerp(Vector3(0.526,0.077,0.316),shade)
    var pearl := Vector3(0.65,0.81,0.93).lerp(Vector3(0.84,0.84,0.91),shade)
    var strata := Vector4(direction*(0.07+0.32*shade),-0.31+0.28*tone,
            0.124+0.076*shade,(chance-0.64)/0.12)
    # A late green overgrowth can reverse the order. The coolest
    # pockets have a steel blue base and a plum-coloured final layer.
    if strata.w < 0.17:
        var early := water
        water = rim
        rim = early
    elif strata.w > 0.84:
        water = Vector3(0.055,0.239,0.467).lerp(Vector3(0.036,0.422,0.472),tone)
        rim = Vector3(0.344,0.063,0.245).lerp(Vector3(0.496,0.161,0.302),shade)
    return {water=water, rim=rim, pearl=pearl, strata=strata}

func _palette(chance: float, tone: float, shade: float) -> void:
    var head := cells[1] if habit == Habit.STAIR else cells[0]
    var front := Vector3(0, 0.17, 1)
    if chance < 0.18:
        # Retain the pigment and palette name, without the buried core.
        zone = Zone.TIDAL if window.allows() else Zone.CLEAR
        water = Vector3(0.037,0.699,0.285).lerp(Vector3(0.042,0.668,0.58),tone)
        rim = Vector3(0.192,0.034,0.494).lerp(Vector3(0.318,0.065,0.418),shade)
        pearl = Vector3(0.42,0.80,0.61)
        glow = Color("393958")
        palette = "tidal"
        if window.allows(): _badge("phantom","Phantom",head,front)
    elif chance < 0.32:
        zone = Zone.HONEY
        water = Vector3(0.92,0.54,0.118).lerp(Vector3(0.91,0.72,0.29),tone)
        rim = Vector3(0.48,0.209,0.046).lerp(Vector3(0.72,0.38,0.105),shade)
        pearl = Vector3(0.96,0.82,0.48)
        glow = Color("765939")
        palette = "honey"
    elif chance < 0.44:
        zone = Zone.BLOSSOM
        water = Vector3(0.77,0.181,0.258).lerp(Vector3(0.82,0.28,0.41),tone)
        rim = Vector3(0.34,0.088,0.22).lerp(Vector3(0.54,0.146,0.22),shade)
        pearl = Vector3(0.93,0.52,0.42)
        glow = Color("704250")
        palette = "blossom"
    elif chance < 0.52:
        zone = Zone.DUSK if window.allows() else Zone.CLEAR
        water = Vector3(0.247,0.061,0.57).lerp(Vector3(0.51,0.104,0.562),tone)
        rim = Vector3(0.083,0.043,0.216).lerp(Vector3(0.188,0.049,0.297),shade)
        pearl = Vector3(0.98,0.58,0.32)
        glow = Color("483656")
        palette = "dusk"
        if window.allows(): _badge("phantom","Phantom",head,front)
    elif chance >= 0.64 and chance < 0.76:
        # A continuous deposit crosses several intergrown crystals. Its
        # inclination and width vary independently of the crystal axes.
        zone = Zone.BANDED
        palette = "bands"
        var bands := band_palette(chance,tone,shade,hand)
        water = bands.water
        rim = bands.rim
        pearl = bands.pearl
        strata = bands.strata
        glow = Color("314b54").lerp(Color("51395c"),tone)
        var mid := head.center
        var width := head.size
        if habit == Habit.STAIR:
            mid = mid.lerp(cells[0].center,0.32)
            width *= 1.94
        elif habit == Habit.TWIN:
            mid = mid.lerp(cells[1].center,0.38)
            width *= 1.14
        elif habit == Habit.GATE:
            mid = mid.lerp(cells[1].center.lerp(cells[5].center,0.5),0.36)
            width *= 2.04
        elif habit == Habit.DIAMOND:
            width *= 0.81
        layer_origin = Vector4(mid.x,mid.y,mid.z,1.0/width)
        _badge("bands","Rainbow bands",head,Vector3(0,0.08,1.0))
    elif tone < 0.43:
        palette = "green"
        # Bottle green through sea green.
        water = Vector3(0.068,0.466,0.18).lerp(Vector3(0.06,0.57,0.51),tone/0.43)
        rim = Vector3(0.042,0.16,0.117).lerp(Vector3(0.04,0.29,0.22),shade)
        pearl = Vector3(0.34,0.77,0.55)
        glow = Color("275745")
    elif tone < 0.61:
        palette = "violet"
        water = Vector3(0.245,0.104,0.42).lerp(Vector3(0.49,0.18,0.39),shade)
        rim = Vector3(0.095,0.045,0.19)
        pearl = Vector3(0.59,0.44,0.72)
        glow = Color("47395b")
    elif tone < 0.73:
        palette = "clear"
        water = Vector3(0.52,0.64,0.74).lerp(Vector3(0.79,0.71,0.55),shade)
        rim = water*0.52
        pearl = Vector3(0.87,0.85,0.78)
        glow = Color("454e59")
    else:
        palette = "blue"
        water = Vector3(0.155,0.386,0.485).lerp(Vector3(0.089,0.29,0.67),(tone-0.73)/0.27)
        rim = Vector3(0.047,0.142,0.228).lerp(Vector3(0.09,0.088,0.292),shade)
        pearl = Vector3(0.33,0.58,0.78)
        glow = Color("2a4361")

func _inclusion(traits: RandomNumberGenerator) -> void:
    # Reserve the small blocks of the stairway and arch, and the amber
    # nucleus, for their existing silhouettes and colour zones.
    if habit == Habit.STAIR or habit == Habit.GATE or zone == Zone.DUSK:
        return
    var roll := traits.randf()
    var angle: float
    if roll < 0.16:
        inclusion = 1
        angle = hand*traits.randf_range(0.39,0.82)
        _badge(IrisVeil.KEY,IrisVeil.LABEL,cells[0],Vector3(0.21*hand,0.04,1.0))
    elif habit in [Habit.POCKET,Habit.TWIST] and roll < 0.16+SHARED.silver.chance:
        _badge(Dendrite.KEY,Dendrite.LABEL,cells[0],Vector3(0.13,0.14,1))
        return
    else:
        return
    var axis := Vector2.from_angle(angle)
    var tilt := traits.randf_range(0.27,0.67)
    plane = Vector4(axis.x,axis.y,tilt,traits.randf_range(0.11,0.33))
    if zone == Zone.BANDED:
        grown["bands"] = [cells[0].surface(Vector3(-0.49*hand,0.14,1.0))]
    elif zone == Zone.TIDAL:
        grown.phantom = [cells[0].surface(Vector3(-0.42*hand,0.53,1.0))]

func _frame(roll: float, yaw: float, tilt: float) -> Basis:
    return Basis(Vector3.BACK, hand * roll) * Basis(Vector3.UP, hand * yaw) * Basis(Vector3.RIGHT, tilt)

func _plant(x: float, z: float, r: float, frame: Basis, buried: float, cut: float = 0.0) -> Cell:
    var c := _grow(bed.point(x * hand, z), r, frame, cut)
    var normal := Vector3(-bed.slope, 1, bed.pitch)
    c.center.y += c.reach(normal) - r * buried
    return c

func _grow(p: Vector3, r: float, frame: Basis, cut: float = 0.0) -> Cell:
    var c := Cell.new(p, frame, r, cut if cut > 0 else _f(2.61, 2.93), rng.randf(), _f(0.015, 0.033))
    cells.append(c)
    return c

func _pocket() -> void:
    var r := _f(0.57,0.66) if hopper else _f(0.48,0.61)
    var frame: Basis
    if hopper:
        frame = _frame(_f(-0.17,0.32),_f(0.16,0.41),_f(-0.03,0.17))
    else:
        frame = _frame(_f(-0.02,0.66),_f(0.25,0.76),_f(0.04,0.49))
    var head := _plant(_f(-0.25,-0.07),_f(-0.22,0.01),r,frame,_f(0.34,0.49) if hopper else _f(0.49,0.73))
    if hopper:
        head.hopper = true
        _badge("hopper","Hopper",head,frame*Vector3(0.19,0.77,1))
    var side := _frame(_f(-0.67, 0.14), _f(-0.53, 0.31), _f(-0.06, 0.55))
    _plant(_f(0.44, 0.67), _f(-0.16, 0.13), _f(0.28, 0.42), side, _f(0.41, 0.72))
    _plant(_f(-0.83, -0.65), _f(-0.12, 0.19), _f(0.16, 0.28), frame, 0.52)
    if rng.randf() < 0.49:
        _plant(_f(0.14, 0.56), -0.35, _f(0.27,0.41), frame, 0.47)

func _twins() -> void:
    # A penetration twin rotated a sixth turn about a shared body diagonal.
    var r := _f(0.46, 0.55)
    var axis := Vector3(hand, _f(-0.56, -0.12), _f(-0.21, 0.21)).normalized()
    var line := Vector3(hand, 1, 1).normalized()
    var frame := Basis(Quaternion(line,axis)) * Basis(line,_f(-0.65,0.31))
    var a := _plant(-0.35, _f(-0.18, 0.0), r, frame, 0.47)
    var b := _grow(a.center + axis * _f(0.63, 0.81), r*_f(0.86, 1.04), frame * Basis(line, PI / 3.0))
    _plant(-0.71, 0.05, _f(0.14,0.23), frame, 0.63)
    _plant(0.69, -0.13, _f(0.17,0.27), b.basis, 0.62)

func _stair() -> void:
    var frame := _frame(_f(-0.24, 0.21), _f(0.22,0.65), _f(0.03,0.22))
    var r := _f(0.33, 0.405)
    var foot := _plant(-0.33, -0.03, r, frame, 0.52)
    var crown := _grow(foot.center + frame*Vector3(-0.12*hand,1.59*r,-0.13), r*_f(0.85,1.10), frame)
    _grow(crown.center + frame*Vector3(-0.092*hand,1.21*r,-0.087), r*_f(0.57,0.83), frame)

    var p := crown.center
    for i in 3:
        r *= _f(0.72, 0.85)
        p += frame * Vector3(hand*r*1.35, -1.16*r, _f(0.045,0.136))
        p.y = maxf(p.y,bed.point(p.x,p.z).y + 0.60*r)
        _grow(p,r,frame)
    _plant(0.39, -0.13, _f(0.21,0.31), frame, 0.59)

func _diamonds() -> void:
    var frame := _frame(_f(-0.36, 0.29), _f(-0.58, 0.49), _f(-0.23,0.28))
    _plant(-0.18, -0.10, _f(0.72,0.85), frame, 0.34, _f(1.025,1.21))
    _plant(0.54, -0.04, _f(0.25,0.38), _frame(-0.44, 0.49, 0.12), 0.53)
    _plant(-0.68, 0.035, _f(0.17,0.24), _frame(0.37, 0.2, 0.13), 0.46)
    _plant(_f(0.21,0.44), 0.26, _f(0.28,0.41), _frame(0.59, 0.15, 0.03), 0.35, 1.10)

func _gate() -> void:
    # Two curving strings of intergrowths meet in a larger keystone.
    var shift := _f(-0.15, 0.15)
    var h := _f(1.40, 1.55)
    var head := _grow(Vector3(shift, h, -0.19), _f(0.33,0.41), _frame(_f(0.43,0.96),0.38,0.19))
    for side: float in [-1.0,1.0]:
        var tilt := _f(-0.10, 0.10)
        var x := side * _f(0.70,0.79)
        var base := _plant(x, -0.08, _f(0.30,0.34), _frame(side*0.25,0.24,0.21),0.63)
        var f := _frame(side*0.53+tilt,_f(0.07,0.65),_f(-0.19,0.46))
        var shoulder := Vector3(0.55*side*hand+shift*0.7,h-0.21+tilt,-0.14)
        var pier := _grow(base.center.lerp(shoulder,0.49) + Vector3(side*hand*0.116,0,0), _f(0.25,0.32), f)
        var lintel := _grow(shoulder, _f(0.27,0.34), f)
        joints.append([base,pier])
        joints.append([pier,lintel])
        joints.append([lintel,head])
        _plant(side*0.60, 0.28, _f(0.109,0.18), f, 0.53)
    _badge("moon_gate", "Moon gate", head, Vector3(0, 0.98, 0.14))

# Successive cubes turn about a bending axis. Keep the lower crystal
# large enough for its own inclusions, and join even chipped neighbours.
func _twist() -> void:
    var r := _f(0.38,0.46)
    var tilt := _f(-0.21,0.12)
    var turn := _f(0.43,0.69)
    var last := _plant(-0.19,-0.09,r,_frame(tilt,0.26,0.11),0.50)
    for i in range(1,5):
        tilt -= 0.39
        var axis := Vector3(-hand*sin(tilt),cos(tilt),-0.08).normalized()
        var p := last.center+axis*r*_f(1.27,1.46)
        r *= _f(0.72,0.83)
        var next := _grow(p,r,_frame(tilt,0.26+i*turn,0.11))
        joints.append([last,next])
        last = next
        if i==3: _badge(Atypical.KEY,Atypical.LABEL,next,Vector3.BACK)
    # A shorter counter-growth keeps the profile open even at card size.
    var shoulder := cells[1]
    var bud := _grow(shoulder.center+Vector3(-hand*0.41,0.20,0.09),0.23,_frame(0.64,-turn,0.22))
    joints.append([shoulder,bud])
    joints.append([bud,_grow(bud.center+Vector3(-hand*0.15,0.25,0),0.15,_frame(0.27,-2*turn,0.22))])

func _satellites() -> void:
    var frame := cells[0].basis
    var n := mini(LIMIT - cells.size(),rng.randi_range(2, 4))
    for i in n:
        var x := lerpf(-0.60, 0.61, (i + _f(0.03, 0.96)) / n)
        var z := _f(0.34, 0.50) - absf(x) * 0.12
        var f := frame if rng.randf() < 0.6 else _frame(_f(-0.6, 0.6), _f(-0.79, 0.79), _f(0, 0.59))
        _plant(x, z, _f(0.093, 0.206), f, 0.69)

# An embedded vein supplies its own second generation and host.
var embedded_volume := 0.0

func _finish(parent: Node3D, seed_v: int, companion: float, embedded: Array[Cell] = []) -> void:
    var centers := PackedVector4Array()
    var spins := PackedVector4Array()
    var optics := PackedVector4Array()
    var high := PackedVector4Array()
    var low := PackedVector4Array()
    var batch := Batch.new()
    for i in cells.size():
        var c := cells[i]
        var p := c.center
        var q := c.basis.get_rotation_quaternion()
        centers.append(Vector4(p.x, p.y, p.z, c.size))
        spins.append(Vector4(-q.x, -q.y, -q.z, q.w))
        optics.append(Vector4(c.cut, c.tone, c.grade, c.wear))
        high.append(c.high_cut)
        low.append(c.low_cut)
    centers.resize(LIMIT)
    spins.resize(LIMIT)
    optics.resize(LIMIT)
    high.resize(LIMIT)
    low.resize(LIMIT)
    var prisms: Array[Batch] = []
    var faces: Array[Facets] = []
    for i in cells.size():
        var prism := Batch.new()
        var c := cells[i]
        if badges.has("druzy"):
            c.coat = Facets.new(c.center,c.basis,c.size)
            faces.append(c.coat)
        c.draw(prism,i)
        if not floating and (original_sizes.is_empty() or cells[i].size > original_sizes[i]+0.00001):
            sites.shade(prism,cells[i].center)
        prisms.append(prism)
    var share := rock_share(seed_v)
    if embedded.is_empty(): parent.set_meta("rock_share",share)
    var lode: ShaderMaterial
    var crust := Druse.new(seed_v,bed,cells)
    if not embedded.is_empty(): crust.buds = embedded
    if not floating:
        lode = bed.bake(parent, centers, water, sites.plan.bind(share.kind), share.kind)
        lode.set_shader_parameter("spins",spins)
        lode.set_shader_parameter("habit",optics)
        Inclusions.iron(lode,SHARED.limonite if badges.has("limonite") else {})
        parent.set_meta("companion_slot",sites.slot)
        crust.carpet(sites)
        var spray := Spray.new(seed_v,crust)
        spray.grow(companion)
        if not spray.id.is_empty():
            badges[spray.id] = spray.label
            grown[spray.id] = [[spray.pin, spray.normal]]
        crust.finish(parent)
    var template := Batch.new()
    if not crust.buds.is_empty():
        var first := crust.buds[0]
        Cell.new(Vector3.ZERO,Basis.IDENTITY,1.0,first.cut,0.5,first.edge).draw(template,LIMIT)
    # Front to back at the reward's initial angle. The nearest glass writes
    # depth. Refracted neighbours are evaluated in the same coordinate system.
    var growth := cells + crust.buds
    var indices := range(growth.size())
    indices.sort_custom(func(i: int, j: int) -> bool:
        return growth[i].center.z + 0.22 * growth[i].center.y > growth[j].center.z + 0.22 * growth[j].center.y)
    # Survey the main bodies together, then restore their depth order among buds.
    var main := Batch.new()
    var starts := PackedInt32Array()
    for part in prisms:
        starts.append(main.positions.size())
        main.positions.append_array(part.positions)
        main.normals.append_array(part.normals)
        main.coords.append_array(part.coords)
        main.tints.append_array(part.tints)
    if badges.size()<5: film.coat(seed_v,main,0.18,0.045)
    parent.set_meta("irid_area",film.area)
    if film.area>0:
        badges.irid = film.label()
        grown.irid = [film.pin]
    for i: int in indices:
        if i < cells.size():
            var facets := prisms[i]
            if not main.film.is_empty():
                batch.film.resize(batch.positions.size())
                batch.film.append_array(main.film.slice(starts[i],starts[i]+facets.positions.size()))
            batch.positions.append_array(facets.positions)
            batch.normals.append_array(facets.normals)
            batch.tints.append_array(facets.tints)
            batch.coords.append_array(facets.coords)
            batch.optical.append_array(facets.optical)
            batch.rotations.append_array(facets.rotations)
        else:
            growth[i].stamp(batch,template,LIMIT)
    if not main.film.is_empty(): batch.film.resize(batch.positions.size())
    var lead := 1 if habit == Habit.STAIR else 0
    if parent is Enhydro:
        var host := cells[lead]
        host.water_shape(parent)
        grown["enhydro"] = [parent.anchor(host.surface,host.center,host.size)]
    var carpets := [crust.mesh]
    if badges.has("druzy") or badges.has("silver"):
        _surface(parent,seed_v,batch,faces,lead,centers,lode,carpets)
    if floating and embedded.is_empty():
        Floater.publish(parent)
        Outcrop.Survey.publish(parent,batch.positions,[])
    elif not floating:
        Outcrop.reserve(parent,seed_v)
        Grains.publish_life(parent,sites.life,sites.area,batch,carpets,bed.lip_ring,bed.rock)
        Outcrop.tufts(parent,seed_v,badges,grown,FIBRES,bed.rock.positions,bed.shade_root)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/fluorite.gdshader")
    bed.bind(mat)
    if not floating:
        var profile := bed.profile()
        lode.set_shader_parameter("bed_profile",profile)
        mat.set_shader_parameter("bed_profile",profile)
    mat.set_shader_parameter("floating",floating)
    mat.set_shader_parameter("irid_area",film.area)
    mat.set_shader_parameter("zoned",badges.has("zoned"))
    mat.set_shader_parameter("phantom_style",phantom_style)
    if badges.has(Dendrite.KEY):
        Dendrite.bind(mat,seed_v,{tones=[Dendrite.Tone.SILVER],habits=[Dendrite.Habit.LACE],scale=Vector2(1.86,0.96)})
    mat.set_shader_parameter("terraces", load("res://assets/astra/fluorite_steps.png"))
    mat.set_shader_parameter("cores", centers)
    mat.set_shader_parameter("spins", spins)
    mat.set_shader_parameter("habit", optics)
    mat.set_shader_parameter("high_cut", high)
    mat.set_shader_parameter("low_cut", low)
    mat.set_shader_parameter("count", cells.size())
    mat.set_shader_parameter("water", water)
    mat.set_shader_parameter("zone_rim", rim)
    mat.set_shader_parameter("zone_pearl", pearl)
    mat.set_shader_parameter("zone", zone)
    var optical_genes := badges.duplicate()
    if phantom_style==0: optical_genes.chlorite = true
    Inclusions.bind(mat,optical_genes,hand,anomaly,SHARED)
    if zone == Zone.BANDED:
        mat.set_shader_parameter("layer_origin",layer_origin)
        mat.set_shader_parameter("strata",strata)
    mat.set_shader_parameter("lead",lead)
    mat.set_shader_parameter("hopper",hopper)
    mat.set_shader_parameter("inclusion",inclusion)
    mat.set_shader_parameter("sheet",plane)
    if parent is Enhydro:
        parent.seal(mat)
    batch.finish(parent, "Cleavage", mat, "crystal")
    if not embedded.is_empty():
        embedded_volume = batch.volume()
        return
    Planet.bind(parent,seed_v,window.draw,badges,grown,mat,batch,cells[lead].center,cells[lead].size,lead)
    batch.set_mass(parent,Batch.new() if floating else bed.rock,1.47,3.2)
    Outcrop.grow(parent,seed_v,badges,grown,_bud,Color(0.38,1.0,0.89),Color(1.0,0.19,0.14))

func _bud(root: Node3D, source: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var mesh := Batch.new()
    var frame := Basis(Vector3.BACK,source.randf_range(-0.25,0.25))
    var size := r*0.94
    for i in 2:
        var bud := Cell.new(Vector3.UP*(r+1.54*r*i),frame,size,2.7,source.randf(),0.046)
        bud.draw(mesh,i)
        size *= length/(6.0*r)
    return Outcrop.finish_bud(root,mesh,water.lerp(rim,0.23),film.area)

func _surface(parent: Node3D, sd: int, glass: Batch, faces: Array[Facets], lead: int,
        centers: PackedVector4Array, lode: ShaderMaterial, carpets: Array) -> void:
    var grains := Batch.new()
    carpets.append(grains)
    var blockers := TriangleMesh.new()
    blockers.create_from_faces(glass.positions)
    var front := func(p: Vector3) -> bool:
        return blockers.intersect_segment(p,p+Vector3(0,0.86,4)).is_empty()
    var blocked := func(p: Vector3, r: float) -> bool: return not sites.allows(p,r)
    if badges.has("druzy"):
        var windows := {}
        for key in grown:
            if key!="druzy": windows[key] = grown[key][0][0]
        if lead!=0: faces.push_front(faces.pop_at(lead))
        var coat := Druzy.new(sd,grains,faces,windows,SHARED.druzy,blocked,front)
        if coat.pin.is_empty():
            badges.erase("druzy")
            grown.erase("druzy")
        else:
            grown["druzy"] = [coat.pin]
    var frame := Basis(Quaternion(Vector3.UP,Vector3(-bed.slope,1,bed.pitch).normalized()))
    if badges.has("silver"):
        var ore := Silver.new(sd,grains,SHARED.silver,bed.rock,frame,bed.thickness,bed.fissure.x*0.12,bed.phase,blocked,front)
        if ore.pin.is_empty(): badges.erase("silver")
        else: grown["silver"] = [ore.pin]
    var mat := Grains.material(centers,water.lerp(rim,0.35),SHARED.druzy,SHARED.silver)
    for key in ["stone","relief","phase"]:
        mat.set_shader_parameter(key,lode.get_shader_parameter(key))
    mat.set_shader_parameter("strata",frame.transposed())
    Grains.finish(parent,grains,mat)
