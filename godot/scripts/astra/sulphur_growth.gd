## The layout is chosen independently from surface damage. Variants of
## one growth have their own bedding, axes and hierarchy of sizes.
extends RefCounted

const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const Bed := preload("res://scripts/astra/sulphur_bed.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const FILM_CHANCE := 0.17
const FULL_FILM := 0.055
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const COMPANIONS := false
const FREE_CHANCE := 0.076

enum Form { MONARCH, TWINS, VENT, COMB, COIL, STILLFALL, CATENA, POISE, DUCTILE, FLOATER, FROND }
enum Interior { CLEAR, PHANTOM, ZONED, IRIS }
enum Guest { NONE, CELESTINE, ARAGONITE }
const ID := ["monarch","twins","vent","comb","coil","stillfall","catena","poise","ductile","floater","frond"]
const LABEL := ["Monarch","Split peak","Fumarole","Sawtooth","Suncoil","Stillfall","Catena","Poise","Ductile","Floater",Atypical.LABEL]
const FORM_KEYS := ["","","","","sulphur_coil","stillfall","sulphur_catena","sulphur_poise",
        "sulphur_ductile","floater",Atypical.KEY]
const INTERIOR_KEYS := ["","phantom","zoned",Iris.KEY]
const INTERIOR_LABELS := ["","Phantom","Zoned",Iris.LABEL]
const SHADES := ["primrose","lemon","golden","honey"]
const PALETTE := ["Primrose","Lemon","Golden","Honey"]

var rng := RandomNumberGenerator.new()
var cut_rng := RandomNumberGenerator.new()
var bed: Bed
var share: Dictionary
var shade: int
var condition := 0
var crystals: Array[Habit] = []
var hero: Habit
var form: int
var palette: int
var interior: int
var guest: int
var hopper := false
var damage: float
var mist: float
var honey: float
var plump: float
var aspect: float
var flip: float
var glow: Color
var badges := {}
var anchors := {}
var order_seed: int
var stream := Vector3.ZERO
var turn_size := 0

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,FREE_CHANCE): return {kind="none",open=0.0}
    return RockShare.roll(seed_v ^ 0x69656c64,Vector3(0.27,0.44,0.61))

func _init(seed_v: int, integ := 100) -> void:
    order_seed = seed_v
    rng.seed = seed_v ^ 0x764de891
    cut_rng.seed = seed_v ^ 0x3871cab
    share = rock_share(seed_v)
    condition = 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var layout := rng.randf()
    form = Form.MONARCH if layout<0.27 else (Form.TWINS if layout<0.49 else (Form.VENT if layout<0.69 else Form.COMB))
    palette = rng.randi_range(0,2)
    flip = -1.0 if rng.randf()<0.5 else 1.0
    damage = pow(rng.randf(),0.53)*0.84
    # Most finds transmit the matrix. Only the last part of the range
    # retains dense sulphur vapour, in isolated pockets of the body.
    mist = 0.007+0.31*pow(rng.randf(),3.15)
    honey = pow(rng.randf(),1.69)*0.57
    plump = rng.randf_range(0.043,0.39)
    aspect = rng.randf_range(1.0,1.52)
    glow = [Color("866530"),Color("364859"),Color("683e48")][palette]
    var traits := RandomNumberGenerator.new()
    traits.seed = seed_v ^ 0x61d51bb
    interior = traits.rand_weighted(PackedFloat32Array([60,21,19]))
    var companion := traits.rand_weighted(PackedFloat32Array([56,24,20]))
    hopper = form in [Form.MONARCH,Form.TWINS] and traits.randf()<0.27
    # Retain subsets of the original wonders. Return unused intervals
    # to the four ordinary outcrops without changing the habit stream.
    var variants := RandomNumberGenerator.new()
    variants.seed = seed_v ^ 0x51b347
    var keep := variants.randf()
    var habit_roll := variants.randf()
    if share.kind=="none":
        form = Form.FLOATER
        hopper = false
    elif layout>=0.84:
        if layout>=0.98: form = Form.STILLFALL
        elif layout>=0.91 and layout<0.93: form = Form.COIL
        else: form = traits.rand_weighted(PackedFloat32Array([27,22,20,15]))
    elif not hopper:
        var wonders := RandomNumberGenerator.new()
        wonders.seed = seed_v ^ 0x73386372
        var roll := wonders.randi_range(0,99)
        if roll<15 and keep>=(0.24 if roll%3==0 else 0.5):
            form = Form.CATENA+roll%3
    if form<Form.COIL and not hopper:
        form = Atypical.choose(habit_roll,0.30,0.09,[Form.FROND],form)
    guest = companion if COMPANIONS and form!=Form.FLOATER else Guest.NONE
    var veil := variants.randf()
    var sugar := variants.randf()
    var sprout := variants.randf()
    if interior==Interior.CLEAR and veil<0.186 and form!=Form.COIL:
        interior = Interior.IRIS
    if interior!=Interior.CLEAR: mist *= 0.44
    if interior==Interior.PHANTOM:
        honey *= 0.46
        glow = glow.lerp(Color("70362a"),0.51)
    if interior==Interior.ZONED:
        honey *= 0.23
        glow = glow.lerp(Color("365573"),0.56)

    shade = 0 if honey<0.039 else (1 if honey<0.135 else (2 if honey<0.27 else 3))
    if FORM_KEYS[form]!="": badges[FORM_KEYS[form]] = LABEL[form]
    if hopper: badges["hopper"] = "Hopper"
    if interior!=Interior.CLEAR: badges[INTERIOR_KEYS[interior]] = INTERIOR_LABELS[interior]
    # Same first draw as Rainbow.coat. Only the percentage requires faces.
    var film := RandomNumberGenerator.new()
    film.seed = order_seed ^ 0x7f491ad
    if film.randf()<FILM_CHANCE: badges["irid"] = "Rainbow film"
    # Keep the moving and load-bearing constructions legible.
    if form<Form.COIL or form==Form.FROND or form==Form.FLOATER:
        if sugar>0.854: badges["druzy"] = "Druzy"
        if form!=Form.FLOATER and sprout<0.063: badges["sprout"] = "Living druse"
    if guest==Guest.CELESTINE: badges["sulphur_celestine"] = "Celestine"
    if guest==Guest.ARAGONITE: badges["sulphur_aragonite"] = "Aragonite"

func _r(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func grow() -> void:
    var direction := Vector3(0,0.88,1.0)
    match form:
        Form.MONARCH: _monarch()
        Form.TWINS: _twins()
        Form.VENT: _vent()
        Form.COMB: _comb()
        Form.COIL:
            _coil()
            direction = Vector3(0,0.4,1.0)
        Form.STILLFALL:
            _stillfall()
            direction = Vector3(0,0.17,1.0)
        Form.CATENA: _catena()
        Form.POISE: _poise(false)
        Form.DUCTILE: _ductile()
        Form.FLOATER: _floater()
        Form.FROND: _frond()
    _weather()
    var subject := hero
    var aim := direction+Vector3(flip*0.52,0.64,0)
    if form==Form.CATENA:
        subject = _outer_link(8,flip)
        aim = Vector3(0.61*flip,0.38,1)
    if form==Form.POISE: aim = hero.frame.y+Vector3.BACK*0.13
    if FORM_KEYS[form]!="":
        mark(FORM_KEYS[form],_point(subject,aim))
    if hopper:
        mark("hopper",_lip())
    if interior!=Interior.CLEAR:
        var target := hero
        if form==Form.TWINS: target = crystals[1]
        if form==Form.COIL: target = crystals[3]
        if form==Form.CATENA: target = _outer_link(0,-flip)
        if form==Form.VENT:
            for other in crystals:
                if other==hero: continue
                if target==hero or other.radius>target.radius: target = other
        var face := _point(target,Vector3(-0.15*flip,0.17,1.0))
        # A long exposed tooth reads more clearly with the strata
        # identified on the next parallel crystal down the slope.
        if form==Form.COMB:
            for j in [1,2,3]:
                var tooth := _point(crystals[j],Vector3(0,0.12,1.0))
                if _exposed(tooth[0]) and _space(tooth[0])>0.36:
                    face = tooth
                    break
        mark(INTERIOR_KEYS[interior],face)

func intensity(gem: Habit) -> float:
    if interior==Interior.CLEAR or interior==Interior.IRIS: return 0.0
    var strength := (0.25+0.69*smoothstep(0.073,0.31,gem.radius))*(0.62+0.38*gem.phase)
    if gem==hero or gem.radius>hero.radius*0.68: strength = 1.0
    return strength if interior==Interior.PHANTOM else -strength

func mark(key: String, site: Array) -> void:
    anchors[key] = [site]

# Find the nearest exposed point to a preferred face. The same convex
# half-spaces used for cutting also catch foreground occluders here.
func _exposed(p: Vector3) -> bool:
    var view := Vector3(0,0.2,1).normalized()
    var start := p+view*0.007
    for gem in crystals:
        if gem.blocks(start,view): return false
    if not bed: return true
    for i in 6:
        var test := start+view*(i*0.082)
        if bed.height(Vector2(test.x,test.z))>test.y+0.009: return false
    return true

func _space(p: Vector3) -> float:
    var dist := 0.41
    for k in anchors:
        var delta: Vector3 = p-anchors[k][0][0]
        dist = minf(dist,Vector2(delta.x,delta.y-0.2*delta.z).length())
    return dist

func _point(gem: Habit, direction: Vector3) -> Array:
    var preferred := gem.surface(direction)
    if _exposed(preferred[0]) and _space(preferred[0])>0.22: return preferred
    var place := preferred
    var score := -100.0
    for i in 36:
        var t := 2.4*i
        var v := direction+Vector3(cos(t),sin(t),0)*(0.47+0.082*i)
        var trial := gem.surface(v)
        var p: Vector3 = trial[0]
        if not _exposed(p): continue
        var grade := _space(p)*1.3-p.distance_to(preferred[0])
        if grade>score:
            place=trial
            score=grade
    return place

func _lip() -> Array:
    var pin := hero.hopper_lip()
    var window := hero.aperture
    var score := -1.0
    for i in 24:
        var t := TAU*(i+0.21)/24.0
        var radial := Vector2.from_angle(t)
        radial *= 1.04/(absf(radial.x)+absf(radial.y))
        var x := window.x+radial.x*window.z
        var y := window.y+radial.y*window.w
        var p := hero.point(Vector3(x,y,1.0/hero.stops.z))
        if not _exposed(p): continue
        var grade := _space(p)-radial.dot(hero.drift)*0.084
        if grade>score:
            pin = [p,hero.frame.z]
            score = grade
    return pin

func _rock(x: float, half_height: float, z: float, tilt: float, pitch: float, vent := 0.0) -> void:
    bed = Bed.new()
    var spread := 0.94 if share.kind=="compact" else (1.07 if share.kind=="medium" else 1.24)
    var breadth := 0.96 if share.kind=="compact" else (1.12 if share.kind=="medium" else 1.39)
    if form==Form.POISE or form==Form.COIL or form==Form.CATENA:
        spread = lerpf(1.0,spread,0.57)
    bed.setup(order_seed,Vector3(x*spread,half_height,z*breadth),Vector2(tilt*flip,pitch),palette,vent)

func _add(at: Vector3, r: float, axis: Vector3, yaw: float, elongation := 1.0) -> Habit:
    var dir := Vector3(axis.x*flip,axis.y,axis.z).normalized()
    var window := hopper and crystals.is_empty()
    if window:
        yaw = yaw*0.14+0.12
        dir = Vector3(dir.x,dir.y,minf(dir.z,-0.17)).normalized()
    var frame := Basis(Quaternion(Vector3.UP,dir))*Basis(Vector3.UP,yaw*flip)
    return cut(Vector3(at.x*flip,at.y,at.z),frame,r,elongation,window)

# Same optical hull on a host which supplies its own contact and axes.
func cut(center: Vector3, frame: Basis, r: float, elongation: float, window := false) -> Habit:
    var gem := Habit.new(center,frame,r)
    var rise := aspect*elongation*cut_rng.randf_range(0.92,1.09)
    var thick := cut_rng.randf_range(0.61,0.89)
    var waist := plump*cut_rng.randf_range(0.72,1.19)
    var end := (rise+waist)*cut_rng.randf_range(0.79,0.99)
    var width := cut_rng.randf_range(0.78,1.02)
    var front := thick*cut_rng.randf_range(0.63,0.99)
    var shoulder := cut_rng.randf_range(1.02,1.21)
    var bearing := form==Form.POISE and crystals.is_empty()
    if bearing:
        # A narrowly truncated pole gives the two crystals a real
        # contact patch, still only a few pixels wide on the card.
        shoulder = 1.046
        end = (rise+waist)*cut_rng.randf_range(0.90,0.933)
    if window:
        front = thick*(0.296+0.135*(width-0.78))
        shoulder = 1.055
    gem.shape(rise,waist,thick,end,width,front,shoulder)
    var torn := form==Form.DUCTILE and crystals.size()<2
    if torn:
        # Reserve the first optical scar for the wet fracture plane.
        var toward := flip if crystals.is_empty() else -flip
        gem.cuts.append(Vector3(toward/0.18,0,0))
    gem.haze = clampf(mist*cut_rng.randf_range(0.52,1.42),0.005,0.45)
    gem.honey = clampf(honey*cut_rng.randf_range(0.68,1.34),0,1)
    gem.finish(cut_rng,damage*0.43 if window or bearing or torn else damage)
    if window: gem.open_hopper()
    crystals.append(gem)
    return gem

func _plant(x: float, z: float, r: float, axis: Vector3, yaw: float,
        elongation := 1.0, embed := 0.49) -> Habit:
    var gem := _add(Vector3(x,0,z),r,axis,yaw,elongation)
    var xy := Vector2(gem.at.x,z)
    for k in 6:
        if bed.height(xy)> -2.0: break
        xy *= 0.88
    if r<0.16: xy = bed.on_sample(xy)
    gem.at = Vector3(xy.x,0,xy.y)
    var contact := gem.first_touch(bed)
    var floor_y := bed.height(xy)
    var rise := maxf(floor_y-0.18*r,contact-embed*r)
    if r<0.16: rise = clampf(rise,floor_y,floor_y+0.33*r)
    gem.at.y = maxf(rise,minf(gem.foot,contact-0.12*r))
    return gem

# A disordered run of younger crystals. The band leaves strips of bare
# host on either side, and takes its tilt from the local outcrop.
func _train(start: Vector2, end: Vector2, n: int, r: float, lean: float) -> void:
    var tangent := (end-start).normalized()
    var side := tangent.orthogonal()
    for i in n:
        var u := (float(i)+_r(0.09,0.91))/float(n)
        var xy := start.lerp(end,u)+side*_r(-0.109,0.109)
        var s := r*_r(0.4,1.1)*(0.65+0.35*sin(PI*u))
        var d := Vector3(lean+_r(-0.65,0.65),1,_r(-0.31,0.82))
        _plant(xy.x,xy.y,s,d,_r(0,TAU),_r(0.79,1.21),_r(0.36,0.77))

func _monarch() -> void:
    _rock(_r(0.9,1.09),_r(0.24,0.36),_r(0.59,0.77),_r(-0.26,0.12),_r(-0.28,-0.05))
    var lean := _r(0.12,0.59)
    var yaw := _r(-1.26,1.12)
    var r := _r(0.61,0.73)
    hero = _plant(_r(-0.26,-0.02),_r(-0.16,0.039),r,Vector3(-lean,1,_r(-0.25,0.16)),yaw,1.12,0.56)
    _plant(0.43,_r(-0.19,0.08),r*_r(0.46,0.69),Vector3(_r(0.26,1.02),1,0.051),yaw-0.68,1.03)
    if rng.randf()<0.63:
        _plant(-0.59,0.13,_r(0.19,0.34),Vector3(-0.81,1,0.49),yaw+1.23)
    _train(Vector2(-0.65,0.19),Vector2(0.77,0.36),rng.randi_range(6,11),_r(0.16,0.25),0.08)
    _train(Vector2(-0.59,-0.27),Vector2(0.64,-0.39),rng.randi_range(4,8),0.207,-0.27)

func _twins() -> void:
    _rock(_r(0.9,1.03),_r(0.22,0.34),_r(0.54,0.68),_r(-0.16,0.079),_r(-0.31,-0.14))
    plump *= 0.63
    aspect = _r(1.39,1.71)
    var yaw := _r(-0.91,0.53)
    var angle := _r(0.45,0.98)
    var r := _r(0.48,0.61)
    hero = _plant(-0.31,-0.085,r,Vector3(-angle,1,-0.13),yaw,1.07,0.41)
    _plant(0.26,0.09,r*_r(0.72,0.94),Vector3(_r(0.57,1.15),1,0.09),-yaw-0.1,1.0,0.34)
    if rng.randf()<0.54:
        _plant(-0.51,0.18,0.25,Vector3(-angle*1.6,1,0.52),yaw+0.14,1.1)
    _train(Vector2(-0.71,0.39),Vector2(0.64,0.16),rng.randi_range(7,11),0.232,-0.29)
    _train(Vector2(-0.56,-0.34),Vector2(0.72,-0.33),rng.randi_range(6,10),0.17,0.43)

func _vent() -> void:
    _rock(_r(0.98,1.12),_r(0.21,0.31),_r(0.69,0.81),_r(-0.21,0.14),_r(-0.33,-0.18),_r(0.77,1.04))
    plump = _r(0.21,0.44)
    aspect = _r(0.88,1.16)
    var n := rng.randi_range(13,20)
    var shift := _r(-0.66,-0.25)
    for i in n:
        var a := TAU*(i+_r(-0.29,0.29))/n+shift
        var q := Vector2(sin(a),-cos(a))
        var r := (1.0-0.34*q.y)*_r(0.112,0.255)
        if i==0: r = _r(0.375,0.491)
        if q.x>0.38 and q.y>0.15: r *= 0.47
        var d := Vector3(q.x*_r(0.26,0.97),1,q.y*_r(0.15,0.72)+0.24)
        var gem := _plant(_r(0.57,0.82)*q.x,_r(0.36,0.58)*q.y,r,d,_r(0,TAU),_r(0.81,1.24),_r(0.45,0.81))
        if i==0: hero = gem
    for i in 19:
        var a := TAU*i/19.0
        _plant(sin(a)*_r(0.28,0.52),-cos(a)*_r(0.26,0.38),_r(0.051,0.133),Vector3(-sin(a),1.2,cos(a)),_r(0,TAU),1.11,0.46)

func _comb() -> void:
    _rock(_r(0.81,0.99),_r(0.32,0.46),_r(0.51,0.68),_r(0.55,0.79),_r(-0.39,-0.26))
    plump = _r(0.14,0.31)
    aspect = _r(1.38,1.76)
    var run := rng.randi_range(6,9)
    var yaw := _r(-1.05,0.81)
    var axis := _r(-1.75,-1.15)
    for i in run:
        var fraction := float(i)/float(run-1)
        var x := 0.54-1.11*fraction
        var z := lerpf(-0.2,0.22,fraction)+_r(-0.051,0.074)
        var r := lerpf(0.419,0.14,fraction)*_r(0.81,1.07)
        var tooth := _plant(x,z,r,Vector3(axis+_r(-0.38,0.27),1,_r(0.11,0.39)),
                yaw+_r(-0.23,0.22),1.29,0.27)
        if i==0: hero = tooth
    _train(Vector2(-0.74,0.31),Vector2(0.67,0.18),rng.randi_range(9,15),0.195,axis*0.68)
    _train(Vector2(-0.58,-0.21),Vector2(0.39,-0.4),7,0.15,axis*0.42)

# A single seam that turns back through itself. Each new dipyramid
# overlaps the previous one, becomes smaller, and advances in depth.
func _coil() -> void:
    _rock(_r(0.72,0.86),_r(0.2,0.286),_r(0.44,0.61),_r(-0.17,0.12),-0.13)
    var turns := _r(1.31,1.63)
    var n := rng.randi_range(20,25)
    var phase := _r(-0.38,0.23)
    var yaw := _r(-1.06,0.93)
    var step := _r(0.46,0.87)
    var size := _r(0.69,0.81)
    var skew := 0.095*sin(order_seed*1.72)
    var lift := size*(1.0-skew)+0.052
    turn_size = n
    aspect = _r(1.0,1.36)
    plump = _r(0.08,0.2)
    for i in n:
        var t := float(i)/float(n-1)
        var a := phase+t*TAU*turns
        var radius := size*exp(-1.64*t)
        var radial := Vector3(sin(a),-cos(a),0)
        var tangent := Vector3(cos(a),sin(a),0)
        var stratum := radius*radial*Vector3(1.0+skew,1.0-skew,1)
        var at := Vector3(-0.11,lift,-0.12+0.36*t)+stratum
        at.z += radius*(0.14*cos(1.49*a+phase)+skew*radial.y)
        var dir := radial*step-tangent+Vector3.BACK*_r(0.14,0.44)
        var w := 0.404*radius*_r(0.93,1.16)+0.019
        var gem := _add(at,w,dir,yaw+_r(-0.25,0.24),1.05)
        if i==roundi(n*0.35): hero = gem
    # Shift the entire whorl when its first turn reaches a thin edge.
    # Moving individual teeth would open up the continuous seam.
    var lower := 0.0
    var contact := -8.0
    for i in 4:
        var tooth := crystals[i]
        contact = maxf(contact,tooth.first_touch(bed)-tooth.at.y)
        lower = maxf(lower,tooth.foot-tooth.at.y)
    var lift_by := minf(contact-0.034,lower)
    for tooth in crystals: tooth.at.y += lift_by
    _train(Vector2(-0.59,-0.09),Vector2(0.56,0.25),9,0.206,0.53)
    _train(Vector2(-0.29,0.24),Vector2(0.52,-0.25),7,0.115,-0.17)

# Positive w encodes distance along the spiral. At a load-bearing tip,
# negative w instead identifies a pressure source in crystal coordinates.
func path_frame(i: int) -> Vector4:
    if form==Form.POISE and i==0:
        var pole := hero.pole
        for plane in hero.cuts:
            if plane.y>0.0: pole = minf(pole,1.0/plane.y)
        return Vector4(0,pole,0,-1)
    if i>=turn_size: return Vector4.ZERO
    var first := maxi(i-1,0)
    var last := mini(i+1,turn_size-1)
    var d := crystals[last].at-crystals[first].at
    var delta := float(last-first)/float(turn_size-1)
    var grad := (d*crystals[i].frame)*(crystals[i].radius*delta/d.length_squared())
    return Vector4(grad.x,grad.y,grad.z,0.001+float(i)/float(turn_size-1))

func plume(t: float, angle: float, spread: float) -> Vector3:
    var arch := sin(t*PI)
    var w := (0.079+t*0.48)*spread
    var x := stream.x*(t-0.42)+stream.y*arch+w*cos(angle)
    return Vector3(x,0.32+t*stream.z,0.57*w*sin(angle)+0.09*arch)

# Offset the cut planes by the grain radius and project at three
# angles. This leaves a ribbon of air even during the card's sway.
func crosses_tip(pos: Vector3, margin: float) -> bool:
    for yaw in [0.0,-0.16,0.16]:
        var view := Vector3(yaw,0.2,1.0).normalized()
        if hero.blocks(pos-view*1.6,view,margin): return true
    return false

# A plume that falls upwards. A free doubly terminated crystal crowns
# a tapering trail of separate fragments over the broken vent.
func _stillfall() -> void:
    _rock(_r(0.71,0.86),_r(0.18,0.26),_r(0.43,0.59),0.084,-0.18,0.35)
    aspect = _r(1.0,1.34)
    plump = _r(0.049,0.21)
    var r := _r(0.439,0.54)
    var weather := RandomNumberGenerator.new()
    weather.seed = order_seed ^ 0x417bfba
    stream = Vector3(weather.randf_range(0.11,0.39),weather.randf_range(-0.231,0.18),weather.randf_range(0.64,0.81))
    var lift := stream.z+weather.randf_range(0.54,0.62)
    var lean := Vector3(weather.randf_range(-0.59,0.84),1,weather.randf_range(-0.19,0.21))
    hero = _add(Vector3(stream.x*0.66,lift,-0.041),r,lean,_r(-0.96,0.78),1.12)
    var start := weather.randf_range(-0.87,0.94)
    for i in 8:
        var t := (float(i)+_r(0.05,0.58))/8.0
        var a := _r(-0.32,0.42)+i*2.39+start
        var pos := plume(t,a,weather.randf_range(0.79,1.18))
        var axis := Vector3(_r(-0.8,0.82),1,_r(-0.42,0.61))
        var fragment := _add(pos,_r(0.044,0.089)*(0.77+t),axis,_r(0,TAU))
        # Keep a visible break between the tip and the falling shards
        # in the card projection, even for the longest double pyramid.
        for k in 8:
            if not crosses_tip(fragment.at,fragment.radius*0.94+0.013): break
            var side := 1.0 if fragment.at.x>=hero.at.x else -1.0
            fragment.at += Vector3(side*0.047,-0.023,0)
    _plant(-0.38,-0.039,0.207,Vector3(-0.72,1,-0.31),_r(0,TAU))
    _train(Vector2(-0.49,0.17),Vector2(0.53,0.08),11,0.154,0.26)
    _train(Vector2(-0.43,-0.21),Vector2(0.47,-0.26),6,0.128,-0.54)

# Two interlocked crowns of S8. The centres of the crowns and the
# intersections of their planes lie on the same oblique line. Alternating
# displacements out of each plane give the eight bonds their pucker.
func _catena() -> void:
    _rock(_r(0.81,0.97),_r(0.2,0.28),_r(0.61,0.73),_r(0.19,0.42),-0.09)
    var across := Vector3(1,_r(0.53,1.04),_r(0.06,0.44)).normalized()
    var up := Vector3(0,0.21,1).cross(across).normalized()
    var side := _r(0.54,0.82)
    var angle := _r(1.23,1.54)
    var large := _r(0.56,0.66)
    var small := large*_r(0.77,0.93)
    var span := (large+small)*_r(0.55,0.59)
    var start := Vector3(-0.046,0.56,-0.05)-across*span*0.5
    aspect = _r(1.71,1.98)
    plump = _r(0.083,0.21)
    damage *= 0.51
    for k in 2:
        var center := start+across*(k*span)
        var radius := small if k==0 else large
        var radial := up.rotated(across,side-k*angle)
        var normal := across.cross(radial)
        var z := _r(0.066,0.123)
        var turn := _r(-0.39,0.39)
        var yaw := _r(-1.06,1.06)
        var width := _r(0.94,1.16)
        var joints := PackedVector3Array()
        for i in 8:
            var a := i*TAU/8.0+turn+_r(-0.059,0.059)
            var peak := normal*z*(1.0 if i%2==0 else -1.0)
            joints.append(center+radius*(across*cos(a)+radial*sin(a)*width+peak))
        for i in 8:
            var edge := joints[i]-joints[i-1]
            var center_bond := joints[i-1].lerp(joints[i],0.5)
            var gem := _add(center_bond,1.0,edge,yaw+_r(-0.49,0.49),_r(0.91,1.22))
            # Both terminations enclose the shared joint, including
            # crystals whose tips were shortened by a secondary break.
            var limit := 0.0
            for q in gem.cuts: limit = maxf(limit,absf(q.y))
            gem.radius = edge.length()*limit*_r(0.65,0.79)
            gem.honey = _r(0.54,0.75) if k==0 else gem.honey*0.26
            if k==1 and (not hero or gem.at.y>hero.at.y): hero = gem
    var clearance := INF
    var feet: Array[Habit] = []
    for k in 2:
        var root := crystals[k*8]
        var nearest := INF
        for i in range(k*8,k*8+8):
            var gem := crystals[i]
            var height := gem.at.y-gem.first_touch(bed)
            if height<nearest:
                root = gem
                nearest = height
        feet.append(root)
        clearance = minf(clearance,nearest)
    for gem in crystals: gem.at.y += 0.026-clearance
    for root in feet:
        var surface := bed.on_sample(Vector2(root.at.x,root.at.z)*0.81)
        for i in 8:
            if bed.height(surface)> -2.0: break
            surface = bed.on_sample(surface*0.79)
        var base := Vector3(surface.x,bed.height(surface),surface.y)
        var axis := root.at-base
        axis.x *= flip
        var middle := base.lerp(root.at,0.45)
        middle.x *= flip
        var elongation := 0.87+0.28*smoothstep(0.29,0.61,axis.length())
        var spur := _add(middle,0.137,axis,_r(-1.4,1.4),elongation)
        spur.radius = maxf(spur.radius,0.74*axis.length()/spur.pole)
    aspect = 1.27
    _train(Vector2(-0.61,0.16),Vector2(0.61,0.29),10,0.157,0.25)
    _train(Vector2(-0.57,-0.24),Vector2(0.63,-0.17),7,0.144,-0.38)
    _buds(0,rng.randi_range(3,4),-1.0)
    _buds(8,rng.randi_range(1,2),1.0)

# Keep the callout thread outside the two crossings.
func _outer_link(first: int, side: float) -> Habit:
    var best := crystals[first]
    var direction := Vector3(side,0.67,-0.13)
    for i in range(first+1,first+8):
        if direction.dot(crystals[i].at-best.at)>0.0: best = crystals[i]
    return best

# Only the exposed shoulder of one bond on each crown has nucleated a
# second generation. Seat each bud just inside a real cleavage facet.
func _buds(first: int, link: int, side: float) -> void:
    var stem := crystals[first+link]
    var radial := (stem.at-crystals[first+(link+4)%8].at).normalized()
    var axis := stem.frame.y*side
    var tilt := _r(0.42,1.08)
    var yaw := _r(-1.1,1.1)
    var length := _r(0.55,0.84)
    for i in rng.randi_range(3,5):
        var angle := 2.4*i
        var dir := radial+axis*(tilt+0.29*sin(angle))+Vector3.BACK*_r(-0.11,0.32)
        var normal := radial+axis*(0.62*sin(angle))+stem.frame.z*(0.78*cos(angle))
        var at := stem.at.lerp(stem.surface(normal)[0],0.92)
        var r := stem.radius*length/(1.0+0.49*i)
        at.x *= flip
        dir.x *= flip
        var bud := _add(at,r,dir,yaw+_r(-0.51,0.51),1.34)
        bud.honey = stem.honey*_r(0.51,0.87)

# Two independent outcrops, each grown in its own local gravity.
# The entire weight of the inverted one rests on two fragile points.
func _poise(upper: bool) -> void:
    var s := _r(0.72,0.92) if upper else 1.0
    var slope := _r(-0.44,0.34) if upper else _r(-0.18,0.18)
    var pitch := _r(0.21,0.41) if upper else _r(-0.31,-0.11)
    _rock(s*_r(0.84,0.98),s*_r(0.19,0.27),s*_r(0.52,0.64),slope,pitch)
    aspect = _r(1.15,1.47)
    plump = _r(0.061,0.24)
    var yaw := _r(-1.28,1.27)
    var axis := Vector3(_r(0.08,0.48),1,_r(-0.26,0.071))
    var r := s*_r(0.356,0.46)
    hero = _plant(-s*_r(0.02,0.21),-0.052,r,axis,yaw,1.0,0.71 if upper else 0.63)
    for i in 2:
        var side := -1.0 if i==0 else 1.0
        var out := Vector3(side*_r(0.59,1.41),1,_r(-0.36,0.42))
        var z := _r(-0.19,0.11)
        _plant(s*side*_r(0.26,0.45),s*z,r*_r(0.38,0.65),out,yaw+side*0.68,0.93)
    _train(Vector2(-0.67,0.23)*s,Vector2(0.58,0.12)*s,8,0.185*s,0.31)
    _train(Vector2(-0.51,-0.23)*s,Vector2(0.57,-0.21)*s,6,0.142*s,-0.49)

func counterweight(lower: RefCounted) -> Transform3D:
    form = Form.POISE
    hopper = false
    interior = lower.interior
    palette = lower.palette
    share = lower.share
    condition = lower.condition
    _poise(true)
    _weather()
    var turn := Basis(Vector3.UP,_r(-0.46,0.46))*Basis(Vector3.RIGHT,PI)
    var tip: Vector3 = lower.hero.surface(lower.hero.frame.y)[0]
    var opposite: Vector3 = hero.surface(hero.frame.y)[0]
    return Transform3D(turn,tip-turn*opposite-Vector3.UP*0.027)

# The freshly exposed sides of the two rooted halves are still wet.
# Their oblique cut planes are the boundaries used by sulphur_melt.gd.
func _ductile() -> void:
    _rock(_r(1.0,1.12),_r(0.23,0.33),_r(0.57,0.71),_r(-0.15,0.12),-0.18)
    aspect = _r(1.34,1.54)
    plump = _r(0.12,0.28)
    var lean := _r(0.12,0.42)
    var reach := _r(0.486,0.593)
    var r := _r(0.55,0.636)
    hero = _plant(-reach,-0.076,r,Vector3(-lean,1,0),0,1.13,0.45)
    _plant(reach,0.028,r*_r(0.82,1.01),Vector3(_r(0.12,0.56),1,0),0,1.0,0.43)
    _plant(-0.69,0.19,0.216,Vector3(-0.84,1,0.36),_r(-1,1))
    _plant(0.64,0.23,0.172,Vector3(0.321,1,0.05),_r(-1,1))
    _train(Vector2(-0.78,0.29),Vector2(0.72,0.32),9,0.148,0.06)
    _train(Vector2(-0.63,-0.28),Vector2(0.81,-0.33),7,0.163,-0.39)

# The body grew at both ends in a pocket. Each child starts well
# inside the parent's shoulder, even on a thin rhombic section.
func _floater() -> void:
    aspect = _r(1.19,1.66)
    plump = _r(0.048,0.22)
    var radius := _r(0.62,0.76)
    Floater.grow(rng,_free_body,2.0*radius*aspect,radius,rng.randi_range(0,4))

func _free_body(foot: Vector3, axis: Vector3, length: float, radius: float, yaw: float, _both: bool) -> void:
    var center := foot+axis*(0.5*length)
    if not hero:
        hero = _add(center,radius,axis,yaw)
        return
    var raw := Vector3(foot.x*flip,foot.y,foot.z)
    var root: Vector3 = hero.surface(raw)[0]
    root.x *= flip
    root *= 0.79
    _add(root+axis*radius*0.49,radius,axis,yaw,clampf(length/(1.7*radius*aspect),0.94,1.57))

# Re-entrant fans of flattened sulphur blades, with their short ends
# embedded along a narrow spine. Opposing ranks advance half a step apart.
func _frond() -> void:
    _rock(_r(0.79,0.94),_r(0.23,0.31),_r(0.51,0.65),_r(-0.15,0.24),-0.18)
    var lean := _r(0.11,0.39)
    var yaw := _r(-0.27,0.27)
    aspect = 2.45
    plump = 0.085
    hero = _plant(0,-0.01,0.296,Vector3(lean,1,-0.07),yaw,1.18,0.74)
    var from := hero.at-hero.frame.y*hero.radius*hero.pole*0.72
    var length := 1.31*hero.radius*hero.pole
    var count := rng.randi_range(4,6)
    var angle := _r(0.60,0.96)
    aspect = 1.84
    plump = 0.19
    for side: float in [-1.0,1.0]:
        var spread := angle*_r(0.71,1.18)
        var span := _r(0.161,0.221)
        for i in count:
            var u := (float(i)+0.4+side*0.17)/float(count)
            var root := from+hero.frame.y*(length*u)
            var arc := spread*(1.34-0.61*u)+_r(-0.07,0.081)
            var axis := hero.frame*Vector3(side*sin(arc),cos(arc),_r(-0.29,0.34)).normalized()
            var r := span*(0.48+0.65*sin(PI*(u*0.91+0.11)))*_r(0.88,1.05)
            var at := root+axis*r*1.14
            at.x *= flip
            axis.x *= flip
            _add(at,r,axis,yaw+side*0.28+_r(-0.16,0.18),_r(1.08,1.42))
    _train(Vector2(-0.57,0.24),Vector2(0.59,0.15),10,0.184,0.54)
    _train(Vector2(-0.54,-0.22),Vector2(0.51,-0.19),6,0.154,-0.28)

# Damage is applied after seating. There is no new layout roll when
# the player recovers a more worn copy of exactly the same find.
func _weather() -> void:
    if condition==0: return
    for i in crystals.size():
        var gem := crystals[i]
        if gem!=hero and (gem.radius<0.121 or gem.phase>0.34*condition): continue
        var end := signf(gem.frame.y.y)
        var normal := Vector3.UP*gem.frame
        var preserve_axis := (form==Form.POISE and gem==hero) or (form==Form.CATENA and i<18)
        if preserve_axis:
            normal = Vector3(sin(TAU*gem.phase),0,cos(TAU*gem.phase))
        else:
            normal = normal.lerp(Vector3(0,end,0),0.54)
        var toward := Vector3.BACK*gem.frame
        normal += toward*(0.29+0.26*gem.phase)+Vector3.RIGHT*(gem.phase-0.5)*0.43
        if preserve_axis: normal.y *= 0.17
        var torn := form==Form.DUCTILE and i<2
        if torn:
            normal.x = -signf(gem.cuts[gem.plane_count].x)*0.86
            normal.y = 0.61
        var loss := 0.081 if condition==1 else (0.263 if condition==2 else 0.635)
        loss *= (0.61 if preserve_axis or torn or (hopper and gem==hero) else 1.0)
        gem.break_face(normal.normalized(),loss,condition)
        if hopper and gem==hero: gem.open_hopper()
