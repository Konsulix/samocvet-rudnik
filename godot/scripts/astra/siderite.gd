## Siderite, iron carbonate. The builder owns all mutable state, including
## its random streams. Can be run concurrently off the scene-tree thread.
extends RefCounted

const TITLE := "Siderite"
const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/siderite_habit.gd")
const Host := preload("res://scripts/astra/siderite_host.gd")
const Fold := preload("res://scripts/astra/siderite_fold.gd")
const Guest := preload("res://scripts/astra/siderite_guest.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Sites := preload("res://scripts/astra/siderite_sites.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Frost := preload("res://scripts/astra/siderite_druzy.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const ENABLE_MARCASITE := false
const FORMS := {
    rose=["siderite_rose","Iron rose"], septaria=["septaria","Septaria"],
    mobius=["mobius","Moebius"], weave=["siderite_loom","Stone loom"],
    sheaf=[Atypical.KEY,Atypical.LABEL], floater=["floater","Floater"]
}
const GUESTS := [[],["quartz","Milky quartz"],["marcasite","Marcasite"]]
const DEPOSITS := ["","irid","phantom",Rutile.KEY,"zoned"]
const LABELS := ["","Rainbow film","Phantom",Rutile.LABEL,"Zoned"]
const STEPS := preload("res://assets/astra/siderite_steps.png")
const SILT := preload("res://assets/astra/siderite_silt.png")

var rng := RandomNumberGenerator.new()
var cutter := RandomNumberGenerator.new()
var bodies := Batch.new()
var starts := PackedInt32Array()
var crystals: Array[Habit] = []
var sites := {}
var labels_by_id := {}
var film_area := 0.
var damage := 0
var iron: float
var rough: float
var phase: float
var oxide: float
var richness: float
var hand: float
var rock: Host
var large: int
var composition: String
var palette: String
var anchor: Vector3
var inclination: Vector2
var outcrop: Vector3
var fold_pin := []
var share: Dictionary

# Independent stream. The shape and colour do not change if another
# fracture or a few more tiny crystals are needed in a later pass.
static func recipe(seed_v: int) -> Dictionary:
    var pick := RandomNumberGenerator.new()
    pick.seed = seed_v ^ 0x5ca7ed03
    var kind := pick.randf()
    var shade := pick.randf()
    var form := "saddles"
    if Floater.occurs(seed_v,.077): form = "floater"
    elif Atypical.choose(kind,.302,.072,[1],0)==1: form = "sheaf"
    elif kind>=.425 and kind<.515: form = "rose"
    elif kind>=.725 and kind<.818: form = "septaria"
    elif kind>=.907 and kind<.936: form = "mobius"
    elif kind>=.958 and kind<.991: form = "weave"
    elif (kind>=.52 and kind<.72) or (kind>=.82 and kind<.90) or kind>=.94: form = "comb"
    var hue := "honey"
    if shade>=.85: hue = "coffee"
    elif shade>=.64: hue = "bronze"
    elif shade>=.26: hue = "chestnut"
    var deposit_roll := pick.randf()
    var mineral := 0
    if deposit_roll>=.052 and deposit_roll<.18: mineral=1
    elif deposit_roll>=.226 and deposit_roll<.35: mineral=2
    elif deposit_roll>=.414 and deposit_roll<.61 and form in ["saddles","septaria","floater"]: mineral=3
    elif deposit_roll>=.804 and deposit_roll<.93: mineral=4
    var neighbour := pick.randf()
    var other := 0
    if form!="floater":
        if neighbour<.244: other=1
        elif ENABLE_MARCASITE and neighbour<.402: other=2
    var scatter := pick.randf()
    var late := ""
    if scatter>=.024 and scatter<.128 and form not in ["mobius","weave"]:
        late = "druzy"
    elif scatter>=.702 and scatter<.783 and form in ["saddles","comb","rose","sheaf"]:
        if rock_share(seed_v).kind!="compact": late="sprout"
    return {shape=form, color=hue, deposit=mineral, guest=other, growth=late}

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,.077): return {kind="none",open=0.}
    return RockShare.roll(seed_v ^ 0x77ca8b,Vector3(.22,.43,.65))

# No geometry, shader, scene or dependent random draws. Construction
# only supplies the anchors for this same list, in the same order.
static func genes(seed_v: int) -> Dictionary:
    return _labels(recipe(seed_v))

static func _labels(choice: Dictionary) -> Dictionary:
    var labels := {}
    if FORMS.has(choice.shape):
        var form: Array = FORMS[choice.shape]
        labels[form[0]] = form[1]
    if choice.color in ["honey","coffee"]:
        labels[choice.color] = String(choice.color).capitalize()
    if choice.deposit: labels[DEPOSITS[choice.deposit]] = LABELS[choice.deposit]
    if choice.guest: labels[GUESTS[choice.guest][0]] = GUESTS[choice.guest][1]
    if choice.growth=="druzy": labels.druzy="Druzy"
    elif choice.growth=="sprout": labels.sprout="Living druse"
    return labels

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var integ := clampi(int(opts.get("integ",100)),0,100)
    # The card rolls its own life after build. A requested test pack
    # may also run the same bridge directly, once autoloads are ready.
    var kinds: Array = opts.get("astra_life",[])
    var bridge: GDScript
    if not kinds.is_empty():
        bridge = load("res://scripts/astra/our_life.gd")
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
    var builder := new()
    builder.damage = 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var root := builder._make(seed_v)
    if bridge: bridge.call("grow",root,seed_v,kinds)
    return root

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

static func _tilt(pitch: float, yaw: float, roll: float) -> Basis:
    return (Basis(Vector3.BACK,deg_to_rad(roll))*Basis(Vector3.UP,deg_to_rad(yaw))
            *Basis(Vector3.RIGHT,deg_to_rad(-pitch)))

func _grow(at: Vector3, axes: Basis, size: Vector3, bend: float, shade: float,
        detail: int) -> Habit:
    var body := Habit.new(cutter,at,axes,size,bend,iron+shade,rough+cutter.randf_range(-.12,.14),detail)
    if damage and detail>=5:
        var stage := damage
        if composition in ["sheaf","rose","comb"]:
            if at.y<.46: stage=0
            elif body.salt<.38: stage=maxi(0,stage-1)
        elif not crystals.is_empty(): stage=maxi(0,stage-1)
        if stage: body.fracture(stage)
    crystals.append(body)
    starts.append(bodies.positions.size())
    body.emit(bodies,cutter,minf(222.,crystals.size())/255.)
    return body

func _badge(id: String, title: String, pin: Array) -> void:
    assert(labels_by_id[id]==title)
    sites[id] = [pin]

func _margin() -> Vector3:
    match share.kind:
        "compact": return Vector3(.932,.862,.936)
        "wide": return Vector3(1.195,1.076,1.293)
    return Vector3(1.045,1.,1.074)

# A free saddle has a second termination where the rock would have
# been, and small rhombs on its high flanks. Keep both faces exposed.
func _floater() -> void:
    var h := _f(.87,1.07)
    var axes := _tilt(_f(-12.,24.),hand*_f(9.,37.),hand*_f(17.,62.))
    var lead := _grow(Vector3.ZERO,axes,Vector3(h*_f(.758,1.042),h,h*_f(.219,.343)),
            _f(.19,.331)*h,.0,11)
    large=1
    _badge("floater","Floater",lead.pin(Vector2(-.612,.308)))
    if rng.randf()<.77: _offsets(lead,hand)
    if rng.randf()<.53: _offsets(lead,-hand)

# A pinched, double-ended sheaf. Blades splay from opposite ends of
# the same narrow seam, with the waist supported by an old saddle.
func _sheaf() -> void:
    var face := _tilt(_f(8.,24.),hand*_f(6.,23.),hand*_f(27.,62.))
    anchor = Vector3(.0,_f(.545,.669),-.04)
    var scale_v := _f(.877,1.082)
    var bud := _grow(anchor,face*_tilt(3.,-18.,7.),
            Vector3(.188,.297,.178)*scale_v,.041,-.137,6)
    _badge(Atypical.KEY,Atypical.LABEL,bud.pin(Vector2(.11,-.14)))
    _grow(Vector3(.0,.207,-.208),_tilt(29.,hand*23.,-hand*21.),
            Vector3(.337,.546,.191),-.086,.14,5)
    for sign_v: float in [1.,-1.]:
        var spokes := rng.randi_range(7,11)
        var opening := _f(24.,43.)
        var reach := scale_v*_f(.439,.556)
        var wheel := face*Basis(Vector3.BACK,PI if sign_v<.0 else .0)
        for i in spokes:
            var u := 2.*i/(spokes-1.)-1.
            var h := reach*(1.-.19*u*u)*_f(.83,1.16)
            var spin := wheel*_tilt(_f(-13.,17.),27.*u+_f(-12.,12.),opening*u+_f(-4.,4.))
            var root := anchor+spin.y*h*.77+spin.z*_f(-.079,.07)
            var dim := Vector3(h*_f(.208,.391),h,h*_f(.106,.195))
            _grow(root,spin,dim,h*_f(.089,.206),u*.124+_f(-.041,.079),5)
    outcrop = Vector3(_f(.704,.894),_f(.263,.362),_f(.498,.638))
    inclination = Vector2(_f(-.087,.093),_f(-.187,-.065))

func _saddles(plume: bool) -> void:
    var rise := _f(.68,.94)
    var width := rise*_f(.676,1.01)
    var first := _tilt(_f(8,29),hand*_f(11,37),hand*_f(3,27))
    if plume:
        rise = maxf(rise,.772)
        width = maxf(width,rise*.813)
    _grow(Vector3(-.121*hand,rise*.71,-.046),first,
            Vector3(width,rise,_f(.17,.31)),rise*_f(.216,.398),.0,9)
    var h := rise*_f(.49,.84)
    var second := _tilt(_f(14,53),-hand*_f(8,46),-hand*_f(17,58))
    var spacing := _f(.324,.505)
    if plume:
        h = minf(h,rise*.562)
        spacing = maxf(spacing,.437)
    _grow(Vector3(spacing*hand,h*.54,.124),second,
            Vector3(h*_f(.69,.94),h,h*_f(.245,.51)),-h*_f(.115,.281),-.092,7)
    var third := _tilt(_f(26,52),hand*_f(7,31),hand*_f(38,69))
    _grow(Vector3(-.421*hand,.216,.247),third,
            Vector3(.34,.43,.132)*_f(.67,1.19),.07,.116,6)
    if rng.randf()<.71:
        _grow(Vector3(.32*hand,.29,-.235),_tilt(9,-41*hand,-19*hand),
                Vector3(.384,.527,.174)*_f(.79,1.27),-.104,.146,5)
    outcrop = Vector3(_f(.94,1.11),_f(.37,.55),_f(.63,.78))
    inclination = Vector2(_f(-.12,.11),_f(-.22,-.07))

# Opposing saddles share a throat. The outer and inner whorls have
# different pitches and their own irregular angular spacings.
func _rose() -> void:
    var tilt := _f(17.,44.)
    var face := _tilt(tilt,hand*_f(4.,24.),_f(-19.,19.))
    anchor = Vector3(-.064*hand,_f(.44,.596),-.035)
    var start := _f(.0,TAU)
    var radius := _f(.77,.938)
    var petals := rng.randi_range(7,11)
    var opening := _f(3.,16.)
    for level in 2:
        var amount := petals if level==0 else rng.randi_range(4,7)
        var spread := radius if level==0 else radius*_f(.52,.67)
        for i in amount:
            var phi := start+(i+_f(-.165,.165)+.39*level)*TAU/amount
            var lift := opening+_f(-10.,12.)+level*21.
            var wheel := face*Basis(Vector3.BACK,phi)
            var spin := wheel*_tilt(-lift,_f(-25.,24.),_f(-8.,8.))
            var length_v := spread*_f(.426,.634)
            var breadth := spread*_f(.27,.44)*(1.+.17*level)
            var at := anchor+spin.y*length_v*.86+face.z*(.158*level+_f(-.046,.048))
            var size := Vector3(breadth,length_v,spread*_f(.067,.141))
            _grow(at,spin,size,length_v*_f(.15,.43),_f(-.106,.094)+.074*level,5)
    var bud := _grow(anchor+face.z*.342,face*_tilt(9.,-21.,hand*28.),
            Vector3(.171,.211,.106),.041,-.137,5)
    _badge("siderite_rose","Iron rose",bud.pin(Vector2(.11,-.14)))
    # A thick old heart behind the outward facing blades seats the
    # rosette in the wall and keeps the rear view a separate cluster.
    _grow(Vector3(.0,anchor.y*.63,-.173),face*_tilt(34.,14.,21.),
            Vector3(.472,.559,.259),-.101,.163,5)
    _grow(Vector3(-.269*hand,.24,-.26),_tilt(-18.,29.,49.*hand),
            Vector3(.32,.43,.123),-.066,.07,4)
    outcrop = Vector3(_f(.738,.919),_f(.284,.476),_f(.551,.693))
    inclination = Vector2(hand*_f(-.067,.168),_f(-.24,-.08))

# A sloping comb along a vein. Three heights, broad ends on some
# lamellae, and shorter irregular blades rising across the main rank.
func _comb() -> void:
    var crest := rng.randi_range(5,8)
    var spread := _f(23.,41.)
    var rake := _f(6.,21.)*hand
    var sweep := _f(-15.,12.)
    var height := _f(.707,.946)
    var widths := _f(.19,.328)
    var ridge := _f(-.4,.4)
    for i in crest:
        var u := 2.*i/(crest-1.)-1.
        var rise := height*_f(.79,1.112)*maxf(.46,1.-.347*absf(ridge-u))
        var breadth := rise*(widths+_f(-.031,.083))
        var spin := _tilt(sweep+_f(-7.,14.),_f(-24.,23.)+u*13.,rake-u*spread+_f(-5.,5.))
        var start := Vector3(.35*u,.018+hand*u*.043,_f(-.24,.088))
        var at := start+spin.y*rise*.79
        _grow(at,spin,Vector3(breadth,rise,rise*_f(.086,.202)),
                _f(-.123,.164)*rise,_f(-.088,.107),6)
    for i in rng.randi_range(5,9):
        var u := _f(-1.,1.)
        var spin := _tilt(_f(15.,56.),_f(-42.,37.),-hand*_f(8.,31.)-u*24.)
        var h := height*_f(.24,.583)
        var at := Vector3(.5*u,.02,_f(.051,.239))+spin.y*h*.573
        _grow(at,spin,Vector3(h*_f(.284,.604),h,h*_f(.145,.26)),
                h*_f(.115,.296),_f(-.16,.116),4)
    outcrop = Vector3(_f(.92,1.119),_f(.301,.495),_f(.54,.71))
    inclination = Vector2(hand*_f(.01,.152),_f(-.22,-.02))

func _bed_comb() -> void:
    # A thin, inclined blade at the front can clear a deep seam.
    # Keep every blade that already enters the wall where it grew.
    for j in large:
        var body := crystals[j]
        var first := starts[j]
        var stop := starts[j+1] if j+1<large else bodies.positions.size()
        var bottom := INF
        var gap := INF
        for i in range(first,stop):
            var p := bodies.positions[i]
            if p.y>=bottom: continue
            var hit := rock.sample_at(p.x,p.z)
            if hit.is_empty(): continue
            bottom = p.y
            gap = minf(gap,p.y-hit.position.y)
            if gap<-.003: break
        if gap==INF or gap<-.003: continue
        var move := Vector3.DOWN*(gap+.017)
        body.center += move
        for i in range(first,stop): bodies.positions[i] += move

func _nodule(seed_v: int) -> void:
    var frame := _tilt(-_f(48.,78.),hand*_f(7.,32.),_f(-49.,51.))
    var width := _f(.962,1.298)
    var length_v := _f(.703,.916)
    if phase>.76:
        var old := width
        width = length_v
        length_v = old
    outcrop = Vector3(width,_f(.564,.826),length_v)*_margin()
    rock = Host.new(seed_v,outcrop,Vector2.ZERO,frame)
    var palm := frame*Basis(Vector3.RIGHT,-PI*.5)
    var axis := Vector2.from_angle(_f(-.68,.68))*hand
    if width<length_v: axis=axis.orthogonal()
    var target := -axis*_f(.203,.47)+axis.orthogonal()*_f(-.156,.116)
    var at := target
    for spot in rock.section.junctions:
        if spot.distance_to(target)<at.distance_to(target) or at==target: at=spot
    var face := rock.sample_at(at.x,at.y)
    var garden: Vector3 = frame*face.position
    var spine := palm*_tilt(_f(-11.,22.),-hand*_f(5.,29.),hand*_f(3.,29.))
    var radius := _f(.368,.486)
    if labels_by_id.has(Rutile.KEY): radius=maxf(radius,.441)
    _grow(garden+frame.y*.106,spine,Vector3(radius*.846,radius,.167),.094,-.119,8)
    # A second pocket (sometimes a third) grows on a different exposed
    # fracture. Score the actual junctions, including on narrow slivers.
    var pockets := PackedVector2Array([at])
    var count := 3 if rng.randf()<.562 else 2
    for i in range(1,count):
        var aim := axis*_f(.37,.663) if i==1 else axis.orthogonal()*_f(.32,.54)
        var place := at
        var high := -INF
        for loc in rock.section.junctions:
            var space := INF
            for other in pockets: space=minf(space,loc.distance_to(other))
            var merit := minf(.78,space)*1.46-.49*loc.distance_to(aim)-.31*loc.length()
            if merit>high:
                place=loc
                high=merit
        pockets.append(place)
    for i in count:
        var spot := pockets[i]
        var h := radius*(_f(.668,.865) if i==1 else _f(.451,.719))
        var roll := _f(-68.,69.)
        var lean := _f(11.,62.)
        for j in rng.randi_range(2,5):
            var phi := rng.randf()*TAU
            var offset := Vector2.from_angle(phi)*(_f(.08,.174) if j>0 else .0)
            if i==0: offset=axis.rotated(_f(-.79,.79))*(-radius*.69)+offset*.51
            var seat := rock.sample_at(spot.x+offset.x,spot.y+offset.y)
            if seat.is_empty(): continue
            var frame_v := palm*_tilt(lean+_f(-26.,16.),_f(-39.,42.),roll+_f(-39.,45.))
            var r := h if j==0 else h*_f(.361,.779)
            var pos: Vector3 = frame*seat.position+frame.y*r*(.212 if i>0 else .084)
            _grow(pos,frame_v,Vector3(_f(.546,.92)*r,r,.384*r),r*_f(-.24,.32),
                    _f(-.113,.103),5 if j==0 else 4)
    large = crystals.size()
    # Point out the exposed honey seam away from the crown. Leave the
    # crown itself available for the inclusion or weathering marker.
    var joint := [garden,frame.y]
    var best := -INF
    for loc in rock.section.junctions:
        if loc.distance_to(at)<.32: continue
        if rng.randf()<.58:
            var hit := rock.sample_at(loc.x,loc.y)
            if hit.is_empty(): continue
            var p: Vector3 = frame*hit.position
            var normal: Vector3 = frame*hit.normal
            var gap := 1.
            for body in crystals:
                gap = minf(gap,Vector2(p.x-body.center.x,p.y-body.center.y).length()-body.size.y)
            var score := .42*p.y+.24*normal.z+minf(.414,gap)-.52*absf(loc.length()-.526)
            if score>best:
                best = score
                joint = [p,normal]
            continue
        var radius_v := _f(.044,.144)
        for i in rng.randi_range(4,11):
            var xz := loc+Vector2.from_angle(rng.randf()*TAU)*_f(.0,radius_v*.91)
            var seat := rock.sample_at(xz.x,xz.y)
            if seat.is_empty(): continue
            var h := radius_v if i==0 else radius_v*_f(.093,.63)
            var frame_v := palm*_tilt(_f(-61.,64.),_f(-41.,42.),_f(-88.,87.))
            var root: Vector3 = frame*seat.position+frame.y*h*.057
            _grow(root,frame_v,Vector3(.79*h,h,.33*h),.24*h,_f(-.34,-.096),3 if h>.085 else 1)
    _badge("septaria","Septaria",joint)

func _folds() -> void:
    var growth := Fold.new(bodies,rng,iron,rough,hand)
    growth.damage=damage
    if composition=="mobius":
        growth.mobius(_tilt(_f(18.,39.),hand*_f(9.,24.),hand*_f(-27.,27.)))
        _badge("mobius","Moebius",growth.pin)
    else:
        growth.weave(_tilt(_f(-11.,22.),hand*_f(8.,28.),hand*_f(-19.,22.)))
        _badge("siderite_loom","Stone loom",growth.pin)
    fold_pin = growth.coating_pin()
    # Separate islands of old saddles root the return and the crossing
    # blades. Keep the centre of the loop entirely open.
    for sign_v: float in [-1.,1.]:
        var mid := _f(.302,.482)*sign_v
        var azimuth := sign_v*_f(24.,63.)
        var count := rng.randi_range(2,5)
        var leader := _f(.212,.364)
        for i in count:
            var h := leader*_f(.728,1.123)
            var at := Vector3(mid+_f(-.128,.128),h*.454,_f(-.182,.246))
            var spin := _tilt(_f(7.,52.),_f(-46.,52.),-azimuth+_f(-12.,13.))
            _grow(at,spin,Vector3(h*_f(.52,.92),h,h*_f(.231,.418)),h*_f(.11,.23),
                    _f(-.046,.164),4 if i<2 else 3)
            leader *= .826
    for flank in growth.flanks:
        var h := _f(.084,.219) if composition=="mobius" else _f(.062,.156)
        var at := flank.origin
        var spin := flank.basis*_tilt(_f(-8.,8.),_f(-16.,23.),_f(-12.,9.))
        _grow(at,spin,Vector3(.58*h,h,.286*h),h*_f(.087,.227),_f(-.167,.135),3)
    outcrop = Vector3(_f(.838,.996),_f(.274,.402),_f(.48,.639))
    if composition=="mobius": outcrop.z += .112
    inclination = Vector2(_f(-.152,.156),_f(-.214,-.068))

# Small intergrowths inherit a parent orientation and then diverge by
# a few degrees. The bases start inside the old cleavage.
func _offsets(parent: Habit, side: float) -> void:
    var how_many := rng.randi_range(2,5)
    var run := _f(-.44,.15)
    var scale_v := _f(.134,.276)
    var lean := _f(-22.,29.)
    for j in how_many:
        var q := Vector3(_f(.764,.94),run-.122*j,_f(.33,.86))
        if side<.0: q=Vector3(q.y,q.x,q.z)
        var child := parent.axes*_tilt(_f(-12.,9.),lean+_f(-7.,6.),_f(-11.,12.))
        var length_v := parent.size.y*scale_v*_f(.84,1.18)
        var size := Vector3(length_v*_f(.69,1.07),length_v,length_v*_f(.18,.38))
        _grow(parent.point(parent.inside(q)),child,size,-.22*length_v,.06-.047*j,3)
        scale_v *= .845

# Patchy late growth on the exposed ledges. Shallow chips, small
# satellites and granular seams each have a different size range.
func _apron() -> void:
    var wells := rng.randi_range(8,13)
    var phi := _f(-PI,PI)
    for i in wells:
        var direction := Vector2.from_angle(phi+(i+_f(-.29,.29))*TAU/wells)
        var aim := direction*Vector2(rock.radii.x,rock.radii.z)*_f(.511,.754)
        if labels_by_id.has("sprout") and direction.y>.046: continue
        var h := _f(.073,.151)
        var roll := _f(-27.,31.)-direction.x*26.
        var hue := _f(-.213,.097)
        var tilt := _f(2.,33.)
        var yaw := _f(-57.,56.)
        var fan := _f(25.,69.)
        var size := rng.randi_range(11,21)
        var large_count := rng.randi_range(3,6)
        var strand := Vector2.from_angle(_f(-PI,PI))
        var wide := _f(.38,.866)
        for j in size:
            var old := j<large_count
            var drift := 2.*j/(large_count-1.)-1. if old else _f(-1.59,1.59)
            var line := strand*drift*wide+strand.orthogonal()*_f(-.46,.46)
            var xz := aim+h*line
            var hit := rock.sample_at(xz.x,xz.y)
            if hit.is_empty() or hit.normal.y<.48: continue
            var r := h*_f(.597,1.198)*(1.-.19*absf(drift)) if old else h*_f(.096,.434)
            var dim := Vector3(r*_f(.574,.967),r,r*_f(.193,.42))
            var foot: Vector3 = hit.position-hit.normal*_f(.015,.153)*r
            var frame := _tilt(tilt+_f(-17.,23.),yaw+_f(-33.,31.),roll+fan*drift+_f(-11.,11.))
            var grade := 3 if r>.116 else (2 if r>.064 else 1)
            _grow(foot,frame,dim,_f(-.24,.32)*r,hue+_f(-.102,.095),grade)

func _fan(mat: ShaderMaterial, body: Habit) -> void:
    var height := 2.*body.size.y/(.72*body.size.x)
    var sd := int(phase*16777216.)
    Rutile.bind(mat,sd,Basis.IDENTITY,height,hand,{thick=1.94,tilt=1.12,width=.94})
    var hair: PackedVector4Array = mat.get_shader_parameter("needles")
    var stems: PackedVector4Array = mat.get_shader_parameter("stems")
    var bows: PackedVector4Array = mat.get_shader_parameter("bends")
    var thickness := body.size.z/(.72*body.size.x)
    var joint := -hand*(.136+.183*phase)
    for i in Rutile.N:
        var a := hair[i]
        var b := stems[i]
        # A dense origin in an old iron seam, with most of the second
        # sheaf turned toward the open side of the rhomb.
        var sway := float(i)/26.-.52
        var target := (a.y+b.y)/height
        var x := hand*(sway*1.77+.087)+.174*(a.x+b.x)
        var spread := clampf(target*.69+.264,.451,.877)-.187*absf(x)
        spread = minf(spread,.953-.373*absf(x))
        var z := clampf(a.z+b.z,-.757,.71)*thickness
        a.x = .113*a.x+joint
        a.y = .121*a.y+height*.252
        a.z *= thickness
        if i in [0,6,12]:
            var u := i/6.
            a = Vector4(joint+hand*(u-1.)*.013,height*(.273+.003*u),(.183+.042*u)*thickness,.008+.002*body.salt)
            x = hand*(-.437+.449*u+.138*phase)
            spread = .787-.147*absf(u-1.)+.031*phase+.046*u
            z = thickness*(.36+.107*u)
            bows[i] = Vector4.ZERO
            b.w = -1.
        else:
            bows[i] = Vector4(bows[i].x*.58,bows[i].y*.58,bows[i].z*thickness,bows[i].w)
        hair[i] = a
        stems[i] = Vector4(x-a.x,height*spread-a.y,z-a.z,b.w)
    mat.set_shader_parameter("needles",hair)
    mat.set_shader_parameter("stems",stems)
    mat.set_shader_parameter("bends",bows)
    mat.set_shader_parameter("rutile_shade",Vector3(.012,.006,.003))
    mat.set_shader_parameter("rutile_lit",Vector3(.482,.233,.052))
    mat.set_shader_parameter("rutile_line",Vector3(.42,.23,.069))
    mat.set_shader_parameter("rutile_flash",Vector3(.92,.67,.316))

func _decorate(mat: ShaderMaterial, deposit: int) -> void:
    if deposit==0: return
    var index := 0
    if composition in ["comb","rose","sheaf"]:
        var best := -INF
        for i in large:
            var group := crystals[i]
            var q := group.point(group.inside(Vector3(.24,-.154,1.)))
            var value := .673*group.size.y+q.z+.39*q.y+.215*group.axes.z.z
            if composition=="rose":
                var bud: Vector3 = sites.siderite_rose[0][0]
                value += minf(.47,Vector2(q.x-bud.x,q.y-bud.y).length())
            if value>best:
                index = i
                best = value
    mat.set_shader_parameter("deposit",deposit)
    mat.set_shader_parameter("focal",index)
    var uv := Vector2(.24,-.154)
    if deposit==1:
        var area := .284+.291*phase
        mat.set_shader_parameter("irid_area",area)
        film_area = area
        uv = Vector2(.48,.073)
    elif deposit==2:
        var salt := crystals[index].salt
        uv = Vector2(.537+.106*salt-.141*(salt-.43),.259)
    elif deposit==3:
        _fan(mat,crystals[index])
        uv = Vector2(.087-.113*hand,.087+.113*hand)
    var pin := crystals[index].pin(uv)
    if not fold_pin.is_empty(): pin=fold_pin
    _badge(DEPOSITS[deposit],LABELS[deposit],pin)

# Also usable on another host, without constructing the specimen or its bed.
func prepare(seed_v: int) -> Dictionary:
    rng.seed = seed_v ^ 0x7f31ab57
    cutter.seed = seed_v ^ 0x16916d45
    phase = _f(0,1)
    hand = -1.0 if rng.randf()<.5 else 1.0
    var choice := recipe(seed_v)
    labels_by_id = _labels(choice)
    composition = choice.shape
    palette = choice.color
    match palette:
        "honey":
            iron = _f(.064,.186)
            oxide = _f(.02,.292)
        "chestnut":
            iron = _f(.27,.51)
            oxide = _f(.42,.93)
        "bronze":
            iron = _f(.48,.702)
            oxide = _f(.0,.22)
        "coffee":
            iron = _f(.72,.925)
            oxide = _f(.056,.41)
    rough = _f(.128,.757)
    richness = _f(.941,1.26)
    return choice

func _make(seed_v: int) -> Node3D:
    var specimen := Node3D.new()
    specimen.name = TITLE
    share = rock_share(seed_v)
    if share.kind!="none" and Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    var choice := prepare(seed_v)
    match composition:
        "floater": _floater()
        "sheaf": _sheaf()
        "comb": _comb()
        "rose": _rose()
        "septaria": _nodule(seed_v)
        "weave", "mobius": _folds()
        _: _saddles(choice.deposit==3)
    if not rock and composition!="floater":
        rock = Host.new(seed_v,outcrop*_margin(),inclination)
        large = crystals.size()
        if composition=="comb": _bed_comb()
        if composition=="saddles":
            _offsets(crystals[0],hand)
            if rng.randf()<.73: _offsets(crystals[1],-hand)
        _apron()
    var mat := material(choice.deposit)
    mat.set_shader_parameter("looped",composition=="mobius")
    if palette in ["honey","coffee"]:
        var index := 1 if composition in ["rose","comb","sheaf"] else 0
        var pin := crystals[index].pin(Vector2(-.397,-.301))
        if not fold_pin.is_empty() and not choice.deposit: pin = fold_pin
        _badge(palette,palette.capitalize(),pin)
    var guest: Guest
    if choice.guest:
        guest = Guest.new(seed_v,choice.guest,rock,bodies)
        if guest.metal:
            _badge("marcasite","Marcasite",guest.pin)
        else:
            _badge("quartz","Milky quartz",guest.pin)
    if rock:
        rock.finish(specimen,bodies,mat,guest.mesh if guest else null)
    else:
        Floater.publish(specimen)
        specimen.set_meta("siderite_host","none")
        mat.set_shader_parameter("bed_span",0.)
    bodies.finish(specimen,"Saddles",mat,"crystal")
    if guest: guest.finish(specimen,SILT)
    var frost := PackedVector3Array()
    var other := guest.mesh.positions if guest else PackedVector3Array()
    if choice.growth=="druzy":
        var druse := Frost.new()
        var cover := rock.blocks.positions if rock else PackedVector3Array()
        if guest:
            cover=cover.duplicate()
            cover.append_array(other)
        druse.grow(seed_v,bodies,crystals.slice(0,large),sites,cover)
        druse.finish(specimen,phase,Vector3(.961,.627-.17*oxide,.211))
        frost=druse.coat.positions
        _badge("druzy","Druzy",druse.pin)
    _weigh(specimen,guest)
    Sites.new().publish(specimen,rock,bodies,starts,other,frost,composition=="mobius")
    if choice.growth=="sprout":
        var width: float = specimen.get_meta("mass").span
        var pin := Sprout.grow(specimen,seed_v,_bud,.047*width,Color(.86,.442,.119))
        _badge("sprout","Living druse",pin)
    if film_area>0.: specimen.set_meta("irid_area",film_area)
    specimen.set_meta("rock_share",share)
    specimen.set_meta("astra_genes",labels_by_id)
    specimen.set_meta("grown",sites)
    specimen.set_meta("composition",composition)
    specimen.set_meta("siderite_palette",palette)
    specimen.set_meta("palette",palette)
    specimen.set_meta("astra_palette",palette.capitalize())
    var backdrops := [Color("365472"),Color("563447"),Color("305657")]
    specimen.set_meta("glow",backdrops[rock.family] if rock else Color("374968"))
    return specimen

# These are small, newly deposited saddles with the same faces and
# ray as their parent. The bridge owns their poses and wake sequence.
func _bud(root: Node3D, stream: RandomNumberGenerator, r: float, length_v: float) -> MeshInstance3D:
    var batch := Batch.new()
    var h := length_v*.435
    var tilt := _tilt(stream.randf_range(-6.,11.),stream.randf_range(-28.,28.),stream.randf_range(-9.,9.))
    var body := Habit.new(stream,Vector3.UP*h*.912,tilt,Vector3(.897*r,h,.499*r),
            h*.156,iron*.716,.184,5)
    body.emit(batch,stream,1./255.)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/siderite.gdshader")
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("silt",SILT)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("red",oxide)
    mat.set_shader_parameter("bed_span",.0)
    mat.set_shader_parameter("bud_veil",.0)
    batch.finish(root,"New saddle",mat)
    var bud := root.get_child(-1) as MeshInstance3D
    bud.material_override=mat
    bud.set_meta("sprout_faces",batch.positions)
    return bud

func _weigh(specimen: Node3D, guest: Guest) -> void:
    var box := AABB()
    for part in specimen.get_children():
        if part is MeshInstance3D:
            var bounds: AABB = part.transform*part.get_aabb()
            box = box.merge(bounds) if box.has_volume() else bounds
    var siderite := bodies.volume()
    var wall := rock.blocks.volume() if rock else .0
    var other := guest.mesh.volume() if guest else .0
    var density := 4.89 if guest and guest.metal else 2.65
    specimen.set_meta("mass",{rock=wall*1.47,min=siderite*3.96+other*density,
            units=siderite+other,span=box.get_longest_axis_size()})

func material(deposit := 0) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/siderite.gdshader")
    mat.set_shader_parameter("steps",STEPS)
    mat.set_shader_parameter("silt",SILT)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("richness",richness)
    mat.set_shader_parameter("red",oxide)
    _decorate(mat,deposit)
    var frames := PackedVector4Array()
    frames.resize(32)
    var amount := mini(8,large)
    for i in amount: crystals[i].pack_frame(frames,i)
    mat.set_shader_parameter("frames",frames)
    mat.set_shader_parameter("count",amount)
    return mat
