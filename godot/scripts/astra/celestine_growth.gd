## Composition in specimen space. A separate stream cuts the faces, so
## changing the weathering never rearranges the groups on a given seed.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Bed := preload("res://scripts/astra/celestine_bed.gd")
const Prism := preload("res://scripts/astra/celestine_prism.gd")
const Breath := preload("res://scripts/astra/celestine_breath.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const ENABLE_CALCITE := true
const ENABLE_SULPHUR := true
enum Form { SAIL, FAN, SURF, HOLLOW, CROSS, ROSE, FREE, NEEDLES, PLATES }
const NAMES := ["Sail","Tradewind","Breakers","Geode","Crosswind","Wind rose","Floater","Needle spray","Broad tablets"]

var rng := RandomNumberGenerator.new()
var faces := RandomNumberGenerator.new()
var cells: Array[Prism] = []
var bed: Bed
var form: Form
var stone: int
var hand: float
var haze: float
var wear: float
var blue: float
var absorption: Vector3
var glow: Color
var marks := {}
var pins := {}
var plumes := false
var first_plume := -1
var traits := RandomNumberGenerator.new()
enum Deposit { CLEAR, ZONED, CIRRUS, RUTILE, PHANTOM, IRIS, WATER }
var deposit := Deposit.CLEAR
enum Wonder { NONE, AURORA, ECHO, BREATH }
var wonder := Wonder.NONE
var breath: Breath
var phase: float
enum Guest { NONE, SULPHUR, SPAR }
var guest := Guest.NONE

var sd: int
var damage: int
var share: Dictionary
var shade: String
var colour_key: String
var clarity: float
var graduated: bool
var frosted: bool
var visible := {}
var specimen := false

func _init(seed_v: int, opts := {}) -> void:
    sd = seed_v
    var integ := clampi(int(opts.get("integ",100)),0,100)
    damage = 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    rng.seed = seed_v ^ 0x45c301
    faces.seed = seed_v ^ 0xf1287
    var u := rng.randf()
    if u<0.24: form = Form.SAIL
    elif u<0.44: form = Form.FAN
    elif u<0.64: form = Form.SURF
    elif u<0.78: form = Form.HOLLOW
    elif u<0.92: form = Form.CROSS
    else: form = Form.ROSE
    var v := rng.randf()
    stone = 0 if v<0.42 else (1 if v<0.75 else 2)
    hand = -1.0 if rng.randf()<0.5 else 1.0
    haze = 0.042+0.72*pow(rng.randf(),0.68)
    wear = 0.06+0.78*sqrt(rng.randf())
    blue = rng.randf()
    # Keep a colour first in this internal dictionary for skull_celestine.
    # Only the remaining entries are badges, prices and callouts.
    _shade(blue)
    _recipe(opts)

func _shade(t: float) -> void:
    blue = t
    if blue<0.22:
        absorption = Vector3(0.48,0.268,0.131)*lerpf(0.71,1.11,blue/0.22)
        glow = Color("547b8c")
        marks.celestine_ice = "Ice blue"
    elif blue<0.81:
        absorption = Vector3(1.28,0.54,0.126)*lerpf(0.78,1.28,(blue-0.22)/0.59)
        glow = Color("3b678f")
        marks.celestine_sky = "Sky blue"
    else:
        absorption = Vector3(2.07,1.19,0.175)*lerpf(0.94,1.39,(blue-0.81)/0.19)
        glow = Color("494798")
        marks.celestine_vespers = "Vespers"
    colour_key = marks.keys()[0]
    shade = marks[colour_key]

func _recipe(opts: Dictionary) -> void:
    traits.seed = sd ^ 0x7d1f0002
    plumes = traits.randf()<0.26 and form in [Form.SAIL,Form.FAN,Form.CROSS]
    var mineral := RandomNumberGenerator.new()
    mineral.seed = sd ^ 0x6ab128
    phase = mineral.randf()
    var layer := mineral.randf()
    if layer<0.19 and form!=Form.HOLLOW:
        deposit = Deposit.ZONED
    elif layer>=0.19 and layer<0.36 and form in [Form.SAIL,Form.CROSS,Form.FAN]:
        deposit = Deposit.CIRRUS
    elif layer>=0.36 and layer<0.49 and form in [Form.SAIL,Form.CROSS]:
        deposit = Deposit.RUTILE
    if form not in [Form.ROSE,Form.CROSS]:
        var neighbour := mineral.randf()
        if neighbour<0.18:
            if ENABLE_SULPHUR and opts.get("sulphur",true): guest = Guest.SULPHUR
        elif neighbour<0.35 and ENABLE_CALCITE and opts.get("calcite",true):
            guest = Guest.SPAR
    if not opts.get("companions",true): guest = Guest.NONE
    # Keep the original three wonder rolls and their review seeds.
    if deposit==Deposit.CLEAR and form in [Form.SAIL,Form.CROSS]:
        var rare := mineral.randf()
        if rare<0.12: wonder = Wonder.AURORA
        elif rare<0.24: wonder = Wonder.ECHO
        elif rare<0.46 and form==Form.SAIL and not plumes: wonder = Wonder.BREATH

    mineral.seed = sd ^ 0x77de031
    if form in [Form.FAN,Form.SURF] and deposit!=Deposit.CIRRUS:
        form = Atypical.choose(mineral.randf(),0.30,0.18,[Form.NEEDLES,Form.PLATES],form)
        if form in [Form.NEEDLES,Form.PLATES]:
            plumes = false
            marks[Atypical.KEY] = Atypical.LABEL
    # Partition Crosswind on the shared Floater stream, preserving both
    # historical examples around the edges of the interval as real twins.
    if form==Form.CROSS:
        if Floater.occurs(sd,0.62) and not Floater.occurs(sd,0.12):
            form = Form.FREE
            plumes = false
            marks.floater = "Floater"
        else:
            marks.twin = "Twin"
    share = {"kind":"none","open":0.0} if form in [Form.CROSS,Form.FREE,Form.ROSE] else RockShare.roll(
            sd ^ 0x24ad0b,Vector3(0.20,0.36,0.55))
    mineral.seed = sd ^ 0x6a2e3
    var inside := mineral.randf()
    if wonder==Wonder.NONE and deposit==Deposit.CLEAR and form not in [Form.HOLLOW,Form.NEEDLES,Form.ROSE]:
        if inside<0.26: deposit = Deposit.PHANTOM
        elif inside<0.45: deposit = Deposit.IRIS
        elif inside<0.66 and form not in [Form.FAN,Form.FREE]: deposit = Deposit.WATER
    match deposit:
        Deposit.ZONED: marks.zoned = "Zoned"
        Deposit.CIRRUS: marks.celestine_cloud = "Cloud sea"
        Deposit.RUTILE: marks.rutile = "Rutile"
        Deposit.PHANTOM: marks.phantom = "Phantom"
        Deposit.IRIS: marks.iris_veil = "Iris veil"
        Deposit.WATER: marks.enhydro = "Enhydro"
    match wonder:
        Wonder.AURORA: marks.hidden_horizon = "Hidden horizon"
        Wonder.ECHO: marks.celestine_echo = "Fossil echo"
        Wonder.BREATH: marks.celestine_breath = "Deep breath"
    if guest==Guest.SULPHUR: marks.sulphur = "Sulphur"
    elif guest==Guest.SPAR: marks.calcite = "Calcite"
    mineral.seed = sd ^ 0x41001a
    var coat := mineral.randf()
    if wonder==Wonder.NONE and form!=Form.HOLLOW:
        if coat<0.18: marks.irid = "Rainbow film"
        elif coat<0.31 and form!=Form.NEEDLES: marks.druzy = "Druzy"
    mineral.seed = sd ^ 0x185b22
    clarity = mineral.randf()
    graduated = clarity>=0.40 and clarity<0.79
    frosted = clarity>=0.79 and deposit==Deposit.CLEAR and wonder==Wonder.NONE
    visible = marks.duplicate()
    visible.erase(colour_key)

func grow() -> void:
    specimen = true
    match form:
        Form.SAIL: _sail()
        Form.FAN: _fan()
        Form.SURF: _breakers()
        Form.HOLLOW: _grotto()
        Form.CROSS,Form.FREE: _cross()
        Form.ROSE: _rose()
        Form.NEEDLES,Form.PLATES: _atypical()
    if plumes: _pinions()
    match form:
        Form.FREE: pins.floater = _mark(0,Vector2(0,-0.73),Vector2(-0.25,-0.5))
        Form.CROSS: pins.twin = _mark(1,Vector2(0,0.61),Vector2(0,-0.65))
        Form.NEEDLES,Form.PLATES: pins.atypical = _mark(0,Vector2(0,0.73),Vector2(0.43,0.25))
    match deposit:
        Deposit.ZONED: pins.zoned = _mark(0,Vector2(hand*0.22,0.32),Vector2(-hand*0.28,0.26))
        Deposit.CIRRUS: pins.celestine_cloud = _mark(0,Vector2(0,0.17),Vector2(0.29,0.12))
        Deposit.RUTILE: pins.rutile = _mark(0,Vector2(-hand*0.15,0.09),Vector2(0,-0.12))
        Deposit.PHANTOM: pins.phantom = _mark(0,Vector2(-0.1,0.49),Vector2(0.36,0.37))
        Deposit.IRIS: pins.iris_veil = _mark(0,Vector2(0,0.07),Vector2(0.26,0.17))
    if breath: pins.celestine_breath = breath.pin(0.02)
    if wonder==Wonder.AURORA:
        pins.hidden_horizon = _mark(0,Vector2(0.08,-0.025),Vector2(-0.25,0.08))
    if wonder==Wonder.ECHO:
        pins.celestine_echo = _mark(0,Vector2(0,0.13),Vector2(0.25,0.24))

func _mark(index: int, preferred: Vector2, alternate: Vector2, last := Vector2(0,0.37)) -> Array:
    var target := cells[index]
    for q: Vector2 in [preferred,alternate,last]:
        var pair := target.pin(q.x,q.y)
        var unobstructed := true
        for other in cells:
            if other!=target and other.obscures(pair[0]):
                unobstructed = false
                break
        if unobstructed: return [pair]
    return [target.pin(preferred.x,preferred.y)]

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _axes(lean: float, pitch: float, twist: float) -> Basis:
    return Basis(Vector3.BACK,-lean)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,twist)

func _facing(direction: Vector3, turn: float) -> Basis:
    var axis := direction.normalized()
    var right := axis.cross(Vector3.BACK)
    if right.length_squared()<0.001: right = axis.cross(Vector3.UP)
    right = right.normalized()
    return Basis(right,axis,right.cross(axis))*Basis(Vector3.UP,turn)

func _put(p: Vector3, basis: Basis, size: float, t: float, length: float) -> Prism:
    var crystal := Prism.new(faces,cells.size(),p,basis,size,t,length,haze,wear,damage)
    cells.append(crystal)
    return crystal

func _base(shape: Vector3, basis: Basis, hollow: bool) -> void:
    var margin := 0.90 if share.kind=="compact" else (1.0 if share.kind=="medium" else 1.18)
    var width := Vector3(margin,1.0,margin)
    bed = Bed.new(rng,shape*width,basis,hollow,stone)
    # The cavity occupies the original footprint. Extra margin is a wider
    # limestone rim, so a wide roll actually exposes more of the host.
    bed.lip_scale = 1.0/maxf(1.0,margin) if hollow else 1.0
    bed.roots = 1.0/maxf(1.0,margin)

func _plant(q: Vector2, axis: Basis, size: float, t: float, length: float) -> Prism:
    var foot := bed.surface(q*bed.roots)
    var sink := minf(0.37*length,0.47*size+0.034)
    if size>0.25: sink = minf(sink,0.147+0.13*size)
    bed.shadow(foot,size*1.56+0.046)
    return _put(foot+axis.y*(length*0.5-sink),axis,size,t,length)

func _fringe(count: int, centre: Vector2, spread: Vector2, size: float) -> void:
    var lean := f(0.12,0.58)
    for i in count:
        var q := (centre+Vector2.from_angle(f(0,TAU))*spread*sqrt(rng.randf())).limit_length(0.92)
        var r := size*f(0.37,1.18)
        var axis := bed.frame*_axes(f(-0.74,0.74)+q.x*lean,f(-0.34,0.69)+q.y*0.46,f(-1.43,1.43))
        _plant(q,axis,r,f(0.49,0.94),r*f(2.07,3.54)+0.029)

func _sail() -> void:
    var size := f(0.71,0.94)
    var basis := _axes(-hand*f(0.09,0.29),f(0.01,0.23),f(-0.18,0.18))
    _base(Vector3(size,f(0.36,0.55),f(0.51,0.74)),basis,false)
    var a := _axes(hand*f(0.22,0.59),f(-0.14,0.08),hand*f(0.15,0.53))
    var r := f(0.437,0.63)
    var thickness := f(0.58,0.83)
    var height := f(1.77,2.11)
    if wonder==Wonder.BREATH:
        # A taller table, nearly face on, so there is air between the cuts.
        a = _axes(hand*(0.18+0.32*phase),0.065-haze*0.17,hand*(0.073+0.11*wear))
        r *= 0.87
        thickness *= 0.79
        height *= 1.11
    var hero := _plant(Vector2(-hand*0.10,-0.125),a,r,thickness,height)
    if wonder==Wonder.BREATH:
        breath = Breath.new(hero,traits,hand if phase<0.64 else -hand)
    var shoulder := hero.axes*_axes(-hand*f(0.32,0.82),-0.18,f(-0.48,0.74))
    _plant(Vector2(-hand*f(0.38,0.55),-0.14),shoulder,r*f(0.30,0.60),f(0.51,0.82),f(0.68,1.18))
    var n := rng.randi_range(2,5)
    for i in n:
        var q := Vector2(f(-0.41,0.56),f(-0.48,0.57))
        var blade := _axes(q.x*1.49,f(0.08,0.43)+q.y*0.71,f(-0.68,1.13))
        _plant(q,blade,f(0.137,0.219),f(0.36,0.84),f(0.46,0.79))
    _fringe(rng.randi_range(7,20),Vector2(hand*0.17,0.41),Vector2(0.63,0.28),f(0.061,0.114))

func _fan() -> void:
    var basis := _axes(hand*f(0.02,0.26),f(0.06,0.38),f(-0.14,0.14))
    _base(Vector3(f(0.69,0.94),f(0.34,0.55),f(0.48,0.72)),basis,false)
    var tilt := hand*f(-0.24,0.29)
    var centre := Vector2(-tilt*0.47,-0.11)
    var crown := f(1.42,1.86)
    var initial := f(-0.24,-0.028)
    var r := f(0.245,0.331)
    _plant(centre,_axes(tilt,initial,f(-0.42,0.51)),r,f(0.39,0.71),crown)
    for sign_x: float in [1.0,-1.0]:
        var n := rng.randi_range(2,4)
        var arc := f(0.78,1.26)
        for i in range(1,n+1):
            var u := (float(i)+f(-0.17,0.14))/n
            var length := crown*f(0.71,1.09)*(1.0-0.37*u*u)*lerpf(1.0,0.91,0.5+0.5*sign_x*hand)
            var lean := tilt+sign_x*u*arc
            var q := centre+Vector2(sign_x*u*f(0.18,0.32),f(-0.14,0.27))
            var pitch := initial+f(-0.12,0.29)
            if plumes and sign_x==_wing_side():
                # Keep the inner blades behind the younger shoulder.
                pitch -= 0.31*(1.0-smoothstep(0.22,0.92,u))
            var frame := _axes(lean,pitch,f(-0.49,0.61))
            _plant(q,frame,r*f(0.51,0.86)*(1.0-0.22*u),f(0.31,0.62),length)
    for i in rng.randi_range(4,8):
        var lean := f(-1.19,1.19)
        _plant(Vector2(lean*0.37,f(0.09,0.39)),_axes(lean,f(0.18,0.64),f(-1.28,1.28)),
                f(0.091,0.186),f(0.36,0.66),f(0.51,0.95))
    _fringe(12,Vector2(0,0.35),Vector2(0.56,0.43),0.087)

func _breakers() -> void:
    var basis := _axes(-hand*f(0.35,0.64),f(0.25,0.53),f(-0.24,0.23))
    _base(Vector3(f(1.06,1.29),f(0.43,0.64),f(0.59,0.83)),basis,false)
    var drift := f(0.09,0.32)
    _plant(Vector2(hand*f(0.12,0.4),-0.15),_axes(-hand*f(0.06,0.35),f(-0.26,0.17),hand*f(0.29,0.59)),
            f(0.39,0.48),f(0.66,0.94),f(1.02,1.28))
    for i in rng.randi_range(8,13):
        var q := Vector2(hand*lerpf(-0.84,0.86,i/12.0),f(-0.43,0.37))
        var r := f(0.165,0.304)*(1.0-0.18*smoothstep(-0.02,0.36,q.y))
        var axis := basis*_axes(f(-0.78,0.49)+q.x*drift,f(-0.78,0.23)+q.y*0.81,f(-1.39,1.47))
        _plant(q,axis,r,f(0.52,0.94),r*f(2.24,3.26))
    _fringe(22,Vector2(-hand*0.23,0.37),Vector2(0.82,0.42),0.154)
    _fringe(20,Vector2(hand*0.57,-0.16),Vector2(0.46,0.61),0.111)

func _grotto() -> void:
    var basis := _axes(hand*f(0.18,0.72),f(1.16,1.41),f(-0.29,0.34))
    _base(Vector3(f(1.02,1.23),f(0.82,1.0),f(0.85,1.10)),basis,true)
    # Let the largest block nucleate on either wall, on the back of
    # the cavity or (most often) on the shelf at the open lower edge.
    var origin := PI*0.5+f(-0.49,0.43)
    if phase<0.21: origin -= 1.68
    elif phase>0.79: origin += 1.68
    elif phase>0.49 and phase<0.61: origin += PI
    var tallest := f(0.68,0.82)
    for i in 12:
        var a := origin+i*TAU/12.0+f(-0.09,0.09)
        var q := Vector2.from_angle(a)*f(0.67,0.815)
        var direction := basis*Vector3(-q.x+f(-0.33,0.33),f(0.44,1.13),-q.y+f(-0.27,0.21))
        var r := f(0.114,0.186) if i else 0.226
        var length := r*f(2.17,2.97) if i else tallest
        _plant(q,_facing(direction,f(-0.71,0.71)),r,f(0.56,0.92),length)
    for i in 74:
        var q := Vector2.from_angle(f(0,TAU))*f(0.62,0.854)
        var direction := basis*Vector3(-q.x+f(-0.52,0.52),f(0.09,0.95),-q.y+f(-0.47,0.51))
        var r := f(0.043,0.117)
        _plant(q,_facing(direction,f(-1.41,1.41)),r,f(0.45,0.9),r*f(2.06,3.29)+0.032)
    _fringe(27,Vector2.ZERO,Vector2(0.63,0.6),0.083)

# Small drusy crystals have the same roof and path as their parents.
# Reuse a few local hulls within this build only. Every placement has
# a fresh size, orientation and degree of frosting.
func cavity_lining(batch: Batch) -> void:
    var bank: Array[Prism] = []
    for i in 12:
        bank.append(Prism.new(faces,Prism.DETAILED,Vector3.ZERO,Basis.IDENTITY,1.0,
                f(0.48,0.91),f(2.07,3.53),haze,wear))
    var patches := rng.randi_range(10,15)
    var gap := f(0,TAU)
    var seeds := PackedVector2Array()
    for i in patches:
        var a := gap+float(i)*TAU/patches
        seeds.append(Vector2.from_angle(a)*f(0.74,0.865))
    for i in 296:
        var q: Vector2
        if i<186:
            var a := f(0,TAU)
            var r := sqrt(f(0.017,0.51))
            if r<0.27 and cos(a-gap)>0.26: r += 0.26
            q = Vector2.from_angle(a)*r
        else:
            q = seeds[i%patches]+Vector2.from_angle(f(0,TAU))*f(0.012,0.092)
            q = q.limit_length(0.887)
        var shard := bank[rng.randi_range(0,bank.size()-1)]
        var dir := Vector3(-q.x+f(-0.74,0.74),f(0.38,1.16),-q.y+f(-0.74,0.74))
        shard.axes = _facing(bed.frame*dir,f(-PI,PI))
        shard.width = f(0.023,0.055) if i<186 else f(0.018,0.032)
        var foot := bed.surface(q*bed.roots)
        shard.centre = foot+shard.axes.y*shard.width*shard.h*0.52
        bed.shadow(foot,shard.width*1.78)
        shard.tint.g = f(0.27,0.89)
        shard.emit(batch)

# Two contrasting habits within one Atypical roll. Both keep the paired
# roof facets and offset termination of celestine.
func _atypical() -> void:
    var needles := form==Form.NEEDLES
    var frame := _axes(hand*f(0.09,0.27),f(0.10,0.21),f(-0.25,0.25))
    _base(Vector3(0.88,0.42,0.58),frame,false)
    if needles:
        var tilt := f(-0.24,0.24)
        _plant(Vector2.ZERO,_axes(tilt,0.09,0.27),0.112,0.76,2.25)
        for i in rng.randi_range(22,31):
            var q := Vector2.from_angle(2.40*i)*sqrt(f(0.025,0.56))
            var length := f(1.41,2.1)*(1.0-0.49*q.length_squared())
            var axis := _axes(tilt+1.23*q.x,0.05+q.y*0.77,f(-1.06,1.05))
            _plant(q*0.64,axis,f(0.038,0.081),f(0.59,0.94),length)
        _fringe(26,Vector2(0,0.24),Vector2(0.77,0.52),0.099)
    else:
        var turn := f(0.12,0.34)
        _plant(Vector2(hand*0.09,0.07),_axes(hand*0.15,-0.13,hand*turn),0.91,f(0.19,0.28),1.46)
        for i in 5:
            var x := (1.0 if i%2 else -1.0)*f(0.32,0.73)
            var z := f(-0.52,-0.19) if i<3 else f(0.41,0.62)
            var r := f(0.37,0.62) if i<3 else f(0.22,0.34)
            var axis := _axes(x*f(0.56,1.21),z*0.58,hand*turn+f(-0.32,0.37))
            _plant(Vector2(x,z),axis,r,f(0.19,0.33),r*f(1.36,1.83))
        _fringe(15,Vector2(-hand*0.2,0.53),Vector2(0.62,0.29),0.090)

# Double-terminated twins, one penetrating the lower third of the other.
func _cross() -> void:
    var lean := f(0.36,0.96)
    var a := _axes(hand*lean,f(-0.18,0.17),-hand*f(0.15,0.47))
    var width := f(0.342,0.494)
    var hero := _put(Vector3.ZERO,a,width,f(0.48,0.86),2.39)
    if form==Form.FREE: return
    var centre := hero.point(Vector3(f(-0.18,0.19),-hero.h*f(0.069,0.33),-hero.t*0.48))
    var tilt := maxf(1.18-lean,f(0.37,0.92))
    var cross_axis := _axes(-hand*tilt,f(-0.23,0.25),f(-0.55,0.53))
    var offset := lerpf(-0.083,0.286,hero.tint.r)
    var twin := _put(centre+cross_axis.y*offset,cross_axis,width*f(0.70,0.91),f(0.58,0.89),f(2.03,2.43))
    for i in rng.randi_range(1,3):
        var parent := hero if rng.randf()<0.5 else twin
        var site := parent.point(Vector3(f(-0.74,0.71),parent.h*f(-0.47,0.34),parent.t*f(-0.36,0.78)))
        var joint := parent.axes*_axes(f(-0.23,0.28),f(-0.41,0.31),f(-0.29,0.25))
        _put(site,joint,f(0.092,0.187),f(0.41,0.77),f(0.57,1.17))
    # A short fringe diverges from one arm of the penetration twin.
    var side := -1.0 if f(0,1)<0.5 else 1.0
    var centre_y := f(-0.34,0.24)
    for i in rng.randi_range(2,4):
        var site := twin.point(Vector3(side*f(0.64,0.81),twin.h*(centre_y+f(-0.19,0.22)),twin.t*f(-0.24,0.48)))
        var joint := twin.axes*_axes(side*f(0.08,0.27),f(-0.33,0.31),f(-0.67,0.62))
        var length := f(0.53,1.04)
        _put(site+joint.y*length*0.18,joint,f(0.083,0.166),f(0.47,0.71),length)

# A loose radial rosette has three staggered whorls. All tablets share
# the central knot, with the youngest, steeper ones towards the viewer.
func _rose() -> void:
    var turn := f(-0.74,0.82)
    var count := rng.randi_range(8,12)
    var bias := f(0.61,1.08)
    var pitch := f(-0.24,0.04)
    for i in count:
        var a := turn+TAU*(i+f(-0.16,0.16))/count
        var b := _axes(a,pitch+f(-0.21,0.19),hand*bias+f(-0.29,0.32))
        var r := 0.336 if i==0 else f(0.243,0.354)
        var length := 1.52 if i==0 else f(1.09,1.54)
        _put(b.y*length*0.31,b,r,f(0.21,0.41),length)
    for i in count:
        var a := turn+TAU*(i+f(0.21,0.58))/count
        var b := _axes(a,f(0.27,0.62),hand*bias+f(-0.24,0.28))
        var length := f(0.93,1.29)
        _put(b.y*length*f(0.29,0.37),b,f(0.187,0.287),f(0.26,0.49),length)
    var inner := rng.randi_range(5,8)
    for i in inner:
        var a := turn+TAU*(i+f(-0.2,0.17))/inner
        var b := _axes(a,f(0.69,1.12),hand*bias+f(-0.29,0.31))
        var length := f(0.68,0.96)
        _put(b.y*length*0.37,b,f(0.135,0.221),f(0.28,0.56),length)
    for i in rng.randi_range(7,11):
        var b := _axes(f(-PI,PI),f(-1.44,-0.44),f(-0.66,0.66))
        _put(b.y*0.27,b,f(0.116,0.245),f(0.47,0.86),f(0.77,1.29))

func _wing_side() -> float:
    if form==Form.FAN:
        return 1.0 if cells[0].axes.x.dot(Prism.EYE)>0.0 else -1.0
    return hand if form==Form.CROSS else -hand

# A stack of separate, closely aligned wedges grows down one shoulder.
# Each new blade overlaps the last one and has its own termination.
func _pinions() -> void:
    var main := cells[0]
    var count := traits.randi_range(3,5)
    first_plume = cells.size()
    var side := _wing_side()
    var spacing := traits.randf_range(0.19,0.29)
    var fan := traits.randf_range(0.013,0.068)
    var layer := traits.randf_range(0.29,0.72)
    var step := traits.randf_range(0.32,0.46)
    var lift := traits.randf_range(-0.09,0.12)
    var out := 0.91
    if form==Form.FAN:
        lift += 0.17
        layer = 0.7+0.3*layer
        out = 0.81
    for i in count:
        var age := float(i+1)/count
        var r := (0.328-0.076*age)*main.width*traits.randf_range(0.89,1.13)
        var length := (traits.randf_range(0.75,0.87)-age*step)*main.h*main.width*2.0
        var shoulder := Vector3(side*out,main.h*(traits.randf_range(0.017,0.105)-age*0.207),
                main.t*(layer+0.12*age+traits.randf_range(-0.061,0.061)))
        var axes := main.axes*_axes(side*fan*(i+1),lift*age+traits.randf_range(-0.024,0.024),
                side*(traits.randf_range(-0.18,0.046)-0.17*age))
        _put(main.point(shoulder),axes,r,traits.randf_range(0.67,0.96),length)
        out += spacing*traits.randf_range(0.78,1.12)
