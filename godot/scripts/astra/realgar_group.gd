## Composition is decided before any mesh or material is created.
extends RefCounted

const Habit := preload("res://scripts/astra/realgar_habit.gd")

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")

enum Form { THRONE, TWINS, COMB, ROSE, WREATH, STILLFALL, CAGE, TIDE, FEATHER, FREE }
const FORM := ["throne", "scissors", "comb", "rosette", "realgar_wreath", "stillfall",
        "realgar_cage", "realgar_tide", Atypical.KEY, "floater"]
const FORM_NAME := ["Throne", "Scissor twin", "Comb", "Rosette", "Cinder wreath", "Stillfall",
        "First bond", "One blood", Atypical.LABEL, "Floater"]
# Retain the yellow books for a future companion species. Until then
# this interval produces no companion, leaving the calcite roll alone.
const ORPIMENT_ENABLED := false
const TONE := ["poppy", "carmine", "persimmon"]
const TONE_NAME := ["Poppy red", "Carmine", "Persimmon"]
const LIGHT := [Color("c13b21"), Color("a92744"), Color("db5b19")]
const GUEST := ["", "orpiment", "calcite"]
const GUEST_NAME := ["", "Orpiment", "Calcite"]
const MARK := ["", "realgar_sunburn", "phantom", "zoned"]
const MARK_NAME := ["", "Sun dust", "Phantom", "Zoned"]

var share: Dictionary
var sd: int
var rng := RandomNumberGenerator.new()
var facets := RandomNumberGenerator.new()
var shape: int
var palette: int
var matrix: int
var guest: int
var mark: int
var wear: float
var condition: int
var heat: float
var hand: float
var lattice: Vector3
var spread: Vector3
var dip: Vector2
var bodies: Array[Habit] = []
var hero := 0
var major := 0
var rooted := 0
var sections := 0
var phantom_section := 0
var shards := PackedInt32Array()
var focus := 0.7
var tide := 0.0
var badges := {}
var pins := {}

func r(a: float, b: float) -> float:
    return rng.randf_range(a, b)

func _init(seed_v: int, make_bodies := true, integ := 100, recipe_only := false) -> void:
    sd = seed_v
    rng.seed = hash([sd, "Realgar"])
    var layout := rng.randf()
    var t := rng.randf()
    palette = 0 if t < 0.45 else (1 if t < 0.68 else 2)
    t = rng.randf()
    matrix = 0 if t < 0.44 else (1 if t < 0.76 else 2)
    t = rng.randf()
    guest = (1 if ORPIMENT_ENABLED else 0) if t < 0.30 else (2 if t < 0.54 else 0)
    t = rng.randf()
    mark = 1 if t < 0.20 else (2 if t < 0.42 else 0)

    # Narrow the old rare intervals from within. No new rare outcome
    # takes a discarded wonder's place. Excess goes to the ordinary mix.
    var wonders := RandomNumberGenerator.new()
    wonders.seed = hash([sd,"pararealgar"])
    var draw := wonders.randf()
    var roll := layout if layout < 0.82 else wonders.randf()*0.82
    shape = Form.THRONE if roll < 0.24 else (Form.TWINS if roll < 0.44 else (
            Form.COMB if roll < 0.63 else Form.ROSE))
    if layout >= 0.904 and layout < 0.92:
        shape = Form.WREATH
    elif layout >= 0.981:
        shape = Form.STILLFALL
    elif layout < 0.82:
        if draw >= 0.027 and draw < 0.05:
            shape = Form.CAGE
        elif draw >= 0.112 and draw < 0.131:
            shape = Form.TIDE
        elif (draw<0.05 or draw>=0.10) and Floater.occurs(sd,0.101):
            shape = Form.FREE
            guest = 0
    shape = Atypical.choose(layout,0.82,0.06,[Form.FEATHER],shape)
    if shape==Form.FREE:
        share = {kind="none",open=0.0}
    else:
        share = RockShare.roll(sd ^ 0x542a18,Vector3(0.36,0.51,0.61))
    # Keep the more legible deposits apart, especially in the liquid.
    if shape==Form.TIDE:
        mark = 0
    elif t>=0.42 and t<0.56:
        mark = 3
    if shape >= Form.WREATH:
        badges[FORM[shape]] = FORM_NAME[shape]
    # A common gene, about 5% of all finds: the old slice and a stream of its own.
    var young := RandomNumberGenerator.new()
    young.seed = hash([sd,"realgar:young"])
    if layout>=0.88 and layout<0.897 or (shape<=Form.ROSE and young.randf()<0.045):
        badges["sprout"] = "Living druse"
    if guest:
        badges[GUEST[guest]] = GUEST_NAME[guest]
    if mark:
        badges[MARK[mark]] = MARK_NAME[mark]
    var late := RandomNumberGenerator.new()
    late.seed = sd ^ 0x7f491ad
    if late.randf()<0.185 and not shape in [Form.TIDE,Form.STILLFALL] and mark!=1:
        badges["irid"] = "Rainbow film"
    late.seed = hash([sd,"realgar:secondary"])
    if late.randf()<0.12 and not shape in [Form.STILLFALL,Form.TIDE] and badges.size()<5:
        badges["druzy"] = "Druzy"
    if not make_bodies:
        return
    facets.seed = hash([sd, "As4S4"])
    hand = -1.0 if rng.randf() < 0.5 else 1.0
    # Natural etching is present even on a complete prism. Keep every
    # layout draw identical across the four card conditions.
    condition = 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    wear = [0.09,0.34,0.57,0.83][condition] + 0.15*rng.randf()
    heat = [0.57, 0.116, 0.872][palette] + r(-0.086, 0.076)
    lattice = Vector3(hand*r(0.13, 0.47), r(-0.08, 0.35), hand*r(0.08, 0.25))
    dip = Vector2(r(-0.24, 0.24), r(-0.28, 0.06))
    if recipe_only: return
    match shape:
        Form.THRONE: _throne()
        Form.TWINS: _scissors()
        Form.COMB: _comb()
        Form.ROSE: _rosette()
        Form.WREATH: _wreath()
        Form.STILLFALL: _stillfall()
        Form.CAGE: _cage()
        Form.TIDE: _one_blood()
        Form.FEATHER: _feather()
        Form.FREE: Floater.grow(rng,_loose,r(1.86,2.38),r(0.34,0.49),rng.randi_range(5,11))
    major = bodies.size()
    if condition>0:
        _fracture()
    _terraces()
    rooted = bodies.size()
    if shape==Form.FREE: return
    # Grow the shelf out from under the cluster, leaving each original
    # root on the same centre line. The front and rear gain more space.
    if share.kind=="wide":
        spread *= Vector3(1.26,1.08,1.55)
    elif share.kind=="medium":
        spread *= Vector3(1.12,1.01,1.24)
    if badges.has("sprout"):
        spread.z *= 1.24
        spread.x *= 1.09
    _sprouts()

# Keep both ends of a load-bearing strut. At lower integrity the
# projecting heads fail first, then the shoulders and their terraces.
func _fracture() -> void:
    var fault := RandomNumberGenerator.new()
    fault.seed = hash([sd,"realgar:fracture"])
    for i in major:
        var body := bodies[i]
        if i in shards or (sections>0 and i<sections-1): continue
        var support := (shape==Form.WREATH and body.radius>0.11) or (shape==Form.CAGE and i<10)
        var exposed := i==hero or i<2 or fault.randf()<0.66
        var cut := condition if exposed else maxi(0,condition-1)
        if support: cut = mini(2,cut)
        # A spared crystal must not change the fault of the next one.
        var loss := fault.randf_range(0.25,0.52)
        var swing := fault.randf_range(-0.74,0.74)
        if cut==0: continue
        if shape==Form.CAGE or shape==Form.STILLFALL: loss *= 0.71
        if shape==Form.TIDE: loss *= 0.72
        if shape==Form.FREE or shape==Form.FEATHER:
            if i==0: cut = mini(2,cut)
            loss *= 0.66
        body.break_tip(cut,loss,swing,support)

func seat(x: float, z: float) -> Vector3:
    return Vector3(x, dip.dot(Vector2(x, z)), z)

func _place(pos: Vector3, basis: Basis, size: float, tall: float, thick: float,
        head := 1.0) -> Habit:
    var prism := Habit.new(pos, basis, size, tall, thick)
    prism.grow(facets, lattice, wear, heat, head)
    bodies.append(prism)
    return prism

func _foot(x: float, z: float, lean: float, pitch: float, turn: float,
        size: float, tall: float, thick: float, head := 1.0) -> Habit:
    var axis := Vector3(sin(lean)*cos(pitch), cos(lean)*cos(pitch), sin(pitch))
    var pos := seat(x, z) - axis * (size * 0.47) - Vector3.UP * 0.096
    return _place(pos, Habit.frame(axis, turn), size, tall + size*0.47 + 0.096, thick, head)

# A free-grown specimen has two oblique terminations. The common
# axis generator also roots short satellite teeth along its waist.
func _loose(p: Vector3, axis: Vector3, length_v: float, size: float, turn: float,
        double_ended: bool) -> void:
    if not bodies.is_empty():
        # Keep the satellites subordinate to the two free ends.
        length_v = minf(length_v,size*4.87)
    var body := _place(p,Habit.frame(axis,turn),size,length_v,r(0.65,0.93),r(1.03,1.42))
    if double_ended:
        var u := Vector3(1,0,body.lines.z)
        var v := Vector3(body.lines.x,1,body.lines.y)
        var k := r(0.58,1.02)
        var normal := -u-k*v
        body.planes[15] = Plane(normal.normalized(),r(0.19,0.43)/normal.length())
        body.cut(u-v*r(0.69,1.16),r(0.22,0.61))

# A skeletal feather. Paired, stepped blades follow a single oblique
# backbone, with secondary barbs restricted to the older, longer ranks.
func _feather() -> void:
    spread = Vector3(r(0.68,0.89),r(0.42,0.56),r(0.49,0.65))
    var lean := -hand*r(0.13,0.49)
    var spine := _foot(0.16*hand,-0.05,lean,r(-0.15,0.02),r(-0.26,0.26),
            r(0.122,0.17),r(1.81,2.32),r(0.54,0.86))
    var pairs := rng.randi_range(7,11)
    var az := r(-0.24,0.24)
    var opening := r(0.49,0.84)
    var longest := r(0.73,1.04)
    for i in pairs:
        var t := i/float(pairs)
        for hand_v: float in [-1,1]:
            if i>0 and rng.randf()<0.11: continue
            var height := 0.13+0.78*t+hand_v*0.022
            var foot := spine.spot(Vector3(hand_v*0.41,spine.high*height,r(-0.15,0.15)))
            var splay := hand_v*(opening+r(-0.086,0.094)+0.29*(1.0-t))
            var side := spine.axes.x.rotated(spine.axes.y,az+0.35*t+0.14*sin(6.7*t))
            var direction := (spine.axes.y*cos(splay)+side*sin(splay)).normalized()
            var length_v := longest*(0.39+0.63*sin((t*0.91+0.06)*PI))*r(0.84,1.15)
            var width := length_v*r(0.085,0.141)
            var blade := _place(foot,Habit.frame(direction,r(-0.41,0.23)),width,length_v,
                    r(0.42,0.78),r(0.89,1.39))
            if length_v<0.62 or rng.randf()<0.22: continue
            for j in rng.randi_range(2,4):
                var u := 0.27+0.091*j
                var start := blade.spot(Vector3(hand_v*0.31,blade.high*u,0))
                var fork := direction.rotated(blade.axes.z,-hand_v*r(0.3,0.68))
                _place(start,Habit.frame(fork,az),width*r(0.29,0.53),
                        length_v*r(0.18,0.39),r(0.48,0.86))
    focus = 0.64

func _throne() -> void:
    spread = Vector3(r(0.86, 1.02), r(0.52, 0.76), r(0.59, 0.75))
    var tilt := hand * r(0.086, 0.48)
    var turn := -hand * r(0.29, 0.78)
    var size := r(0.37, 0.51)
    var tall := r(1.34, 1.83)
    var lead := _foot(-0.1*hand, -0.03, tilt, r(-0.17, 0.05), turn,
            size, tall, r(0.62, 1.01), r(0.93, 1.4))
    # Stagger the parasitic shoulders. One has already reached
    # the head, the others end much lower on the side of the prism.
    for i in rng.randi_range(2, 4):
        var angle := hand * (1.84 + i * 2.45 + r(-0.28, 0.28))
        var offset := lead.axes * Vector3(cos(angle), 0, sin(angle)*lead.depth)
        var side := r(0.31, 0.64)
        var h := tall * (r(0.63, 0.93) if i == 0 else r(0.27, 0.62))
        _place(lead.origin + size*offset*r(0.79, 1.03), lead.axes.rotated(
                lead.axes.z, r(-0.15, 0.12)), size*side, h+size*0.58, r(0.58, 0.95))
    _foot(-0.42*hand, 0.11, -hand*r(0.48, 0.86), 0.12, -turn,
            size*r(0.32, 0.55), tall*r(0.26, 0.51), 0.82)
    # Along the rear arris larger offshoots break the rectangular
    # profile of a particularly broad host.
    if lead.depth > 0.79 or size>0.422:
        var arm := hand*0.43
        _foot(arm,-0.145,tilt+hand*0.237,-0.22,turn*0.72,size*0.48,tall*0.57,0.71)

func _scissors() -> void:
    spread = Vector3(r(0.86, 1.18), r(0.55, 0.82), r(0.66, 0.84))
    var tilt := r(0.44, 0.82)
    var tall := r(1.65, 2.02)
    var a := r(0.241, 0.345)
    var b := r(0.18, 0.32)
    _foot(-hand*0.32, -0.16, hand*tilt, r(-0.04, 0.16), -hand*r(0.3, 0.72),
            a, tall, r(0.54, 0.89))
    _foot(hand*0.32, 0.14, -hand*(r(1.37, 1.84)-tilt), r(-0.03, 0.17), hand*r(0.14, 0.54),
            b, tall*r(0.76, 0.95), r(0.47, 0.78))
    _foot(-hand*0.53, -0.23, hand*(tilt-0.18), -0.1, -hand*0.54, a*0.55, tall*r(0.48, 0.81), 0.85)
    _foot(hand*0.39, 0.12, hand*r(0.86, 1.2), r(0.1, 0.31), -hand*0.24, b*0.62, tall*r(0.28, 0.46), 0.81)
    if rng.randf() < 0.62:
        _foot(0.0, -0.28, -hand*r(0.04, 0.27), -0.28, 0.26, a*0.66, tall*0.52, 0.62)
    focus = 0.81

func _comb() -> void:
    spread = Vector3(r(1.18, 1.42), r(0.61, 0.89), r(0.54, 0.73))
    dip.x = -hand*r(0.15, 0.35)
    var tilt := hand*r(0.39, 0.92)
    var turn := hand*r(-0.83, -0.24)
    var count := rng.randi_range(5, 8)
    var tip := rng.randi_range(1, count - 2)
    var tall := r(1.26, 1.65)
    hero = tip
    var spacing := 1.54 * spread.x / (count - 1.0)
    for i in count:
        var u := float(i)/(count-1.0)
        var x := hand*spread.x*lerpf(-0.81, 0.73, u)
        var z := 0.12*sin(5.2*u) + r(-0.09, 0.04)
        var scale := 1.0 if i == tip else r(0.52, 0.96) - absf(i-tip)*0.041
        var size := spacing * r(0.48, 0.76)
        _foot(x, z, tilt+hand*(u-0.5)*0.32, r(-0.23, 0.02), turn+r(-0.17, 0.23),
                size, maxf(0.38, tall*scale), r(0.61, 0.96))
        if i >= 1 and rng.randf() < 0.59:
            _foot(x, z+size*0.74, tilt+hand*r(-0.18, 0.22), r(0.12, 0.4), turn,
                    size*0.57, tall*scale*0.62, 0.81)
            if i < tip:
                hero += 1
    focus = 0.82

func _rosette() -> void:
    # Vary the opening of the cup and the plane in which it unfolds.
    # A shallow basin, a side-facing shell and an upturned sheaf
    # are continuous changes of the same radial growth.
    var aperture := r(0.0, 1.0)
    var step := r(-0.49, 0.41)
    var sweep := hand*r(0.08, 0.47)
    var rise := r(0.04, 0.36)
    spread = Vector3(r(0.83,1.08)+0.13*aperture, r(0.47, 0.72), r(0.64, 0.83))
    if guest:
        spread.z += 0.096
    dip.x *= 0.78
    dip.y -= 0.045
    var count := rng.randi_range(7, 12)
    var offset := r(-0.17, 0.16)
    var turn := r(0.19, 0.8)*hand
    var len := r(1.09, 1.43)
    var core := lerpf(1.29,0.64,aperture)
    _foot(offset,-0.17,sweep*0.68,r(-0.31,0.04),turn,r(0.215,0.336),len*core,r(0.53,0.79))
    var largest := len*core
    for i in count:
        var a := TAU*i/count + step+r(-0.092,0.092)
        var toward := sin(a)
        var side := cos(a)
        var d := r(0.17, 0.31)
        var spread_angle := r(0.32, 0.71)+0.52*aperture
        spread_angle += rise*toward+side*sweep*0.49
        spread_angle = clampf(spread_angle,0.25,1.34)
        var axis := Vector3(sin(spread_angle)*side, cos(spread_angle), sin(spread_angle)*toward)
        axis = axis.rotated(Vector3.BACK,-sweep*0.56)
        var x := Vector3(toward,0,-side).rotated(Vector3.BACK,-sweep*0.56)
        var base := Basis(x,axis,x.cross(axis)).rotated(axis,step*0.63+r(-0.32,0.36))
        var point := seat(offset*0.4+d*side,d*toward-0.09)-axis*0.237-Vector3.UP*0.032
        var front := maxf(0.0,toward)
        var tall := len*r(0.61,1.0)*(1.02-0.27*toward+0.12*side*hand)
        # Leave a bank for a companion without thinning the rear fan.
        if guest:
            tall *= 1.0-0.31*front
        var broad := r(0.169,0.311)+aperture*0.064
        if tall*axis.y > largest:
            largest = tall*axis.y
            hero = bodies.size()
        _place(point,base,broad,tall+0.238,r(0.31,0.69),r(0.88,1.42))
    for i in rng.randi_range(3, 6):
        var a := i*1.52+step
        _foot(0.21*cos(a),0.073+0.17*sin(a),sweep+0.36*cos(a),0.22+0.42*sin(a),
                a*1.1,r(0.119,0.237),len*r(0.27,0.64),0.64)

func _wreath() -> void:
    spread = Vector3(r(0.76, 1.02), r(0.39, 0.57), r(0.46, 0.66))
    var count := rng.randi_range(12, 16)
    var rx := r(0.646, 0.891)
    var ry := r(0.736, 0.919)
    var swing := r(0.26, 0.51)*hand
    var anchor := Vector3(0, ry-0.058, 0)
    var step := TAU / count
    var bulge := r(1.47, 2.27)
    var best := 0.0
    for i in count:
        var a := (i+r(-0.13, 0.13))*step
        var radial := Vector3(hand*sin(a), -cos(a), 0)
        var axis := Vector3(hand*rx*cos(a), ry*sin(a), swing*cos(2*a)).normalized()
        var center := anchor+Vector3(rx*radial.x, ry*radial.y, swing*0.5*sin(2*a))
        var weight := pow(0.5+0.5*cos(a-bulge), 3.0)
        var size := r(0.111, 0.204)+0.123*weight
        var len := step*ry*r(1.52, 2.19)+size*0.53
        if size > best:
            best = size
            hero = bodies.size()
        _place(center-axis*len*0.5, Habit.frame(axis, -0.36*hand+r(-0.23, 0.22)),
                size, len, r(0.82, 1.29))
        if i > 0 and i < count-1 and rng.randf() < 0.34+0.58*weight:
            var lance := (axis + radial*r(0.41, 1.39) + Vector3.BACK*r(-0.45, 0.55)).normalized()
            _place(center+radial*size*0.42-axis*0.16, Habit.frame(lance, r(-0.6, 0.52)),
                    size*r(0.42, 0.73), minf(len*r(0.51, 0.97),size*3.59), 0.87)
    # A spray of secondary growths follows the heavy side of
    # the loop into depth. Leave the opposite rim narrow and bare.
    var knuckle := bodies[hero]
    var outer := (knuckle.spot(Vector3.UP*knuckle.high*0.5)-anchor).normalized()
    for j in rng.randi_range(3, 6):
        var u := r(0.04,0.84)
        var z := Vector3.BACK*r(-0.98, 0.92)
        var ray := (knuckle.axes.y*(0.62+u)+outer*r(0.13,0.91)+z).normalized()
        var root := knuckle.spot(Vector3.UP*knuckle.high*u)+knuckle.radius*(0.53*outer+z*0.69)
        var size := knuckle.radius*r(0.22,0.52)
        _place(root,Habit.frame(ray,r(-0.76,0.54)),size,size*r(2.8,5.08),r(0.54,0.89))
    focus = 0.54

func _stillfall() -> void:
    spread = Vector3(r(0.73, 1.02), r(0.48, 0.62), r(0.55, 0.74))
    var lean := hand*r(0.21, 0.59)
    var y := Vector3(sin(lean), cos(lean), r(-0.19, -0.046)).normalized()
    var frame := Habit.frame(y, -hand*r(0.33, 0.65))
    var pos := seat(-0.38*hand, 0) - y*0.26
    var size := r(0.38, 0.52)
    var count := rng.randi_range(4, 5)
    sections = count
    var gap := r(0.116, 0.183)
    var twist := hand*r(0.042, 0.16)
    var thick := r(0.61, 0.86)
    var shear := r(0.06, 0.13)
    var fault := RandomNumberGenerator.new()
    fault.seed = hash([sd,"slip"])
    var normal := y
    var previous := Vector3.ZERO
    var cuts := PackedVector3Array()
    for i in count:
        var t := i/(count-1.0)
        var height := r(0.127, 0.26)
        if i == 0:
            height = r(0.68, 0.82)
        elif i == count - 1:
            height = r(0.49, 0.72)
        var origin := pos+frame.x*(shear*sin(t*4.4))
        var direction := frame.rotated(y, twist*i)
        if i > 0:
            var width := gap*fault.randf_range(0.71,1.26)
            origin += y*((width-normal.dot(origin-previous))/normal.dot(y))
            cuts.append(origin.lerp(previous,0.5))
        var section := Habit.new(origin,direction,size*(1.0-0.13*t),height,thick)
        var slant := lattice+Vector3(fault.randf_range(-0.104,0.104),fault.randf_range(-0.061,0.061),0.0)
        section.grow(facets,slant,wear,heat,1.0 if i==count-1 else 0.29)
        if i>0:
            section.planes[5] = Plane(section.axes.transposed()*(-normal),0.0)
        normal = section.axes*section.planes[4].normal
        previous = origin+y*height
        bodies.append(section)
        section.heat = clampf(heat+0.41*sin(PI*t), 0.0, 1.0)
        pos = previous+y*gap-frame.x*(shear*sin(t*4.4))
    hero = count-1
    var full := 0.0
    for i in count:
        full += bodies[i].radius*bodies[i].high
    var offset := 0.0
    for i in count:
        var part := bodies[i]
        part.intact = Vector2(offset,full)/part.radius
        if offset < full*0.682:
            phantom_section = i
        offset += part.high*part.radius
    for i in 3:
        var x := hand*(-0.41+0.29*i)
        _foot(x, 0.2, lean-hand*r(-0.31, 0.42), r(0.37, 0.71), -lean,
                size*r(0.21, 0.42), r(0.26, 0.48), 0.76)
    # Chips freed from the rough lip are caught in the same instant.
    # The palm-sized fragments above still define the silhouette.
    for i in cuts.size():
        var parent := bodies[i]
        var sign_x := -1.0 if fault.randf()<0.5 else 1.0
        for j in fault.randi_range(1,4):
            var x := sign_x*fault.randf_range(0.76,1.11)
            var z := thick*fault.randf_range(0.53,1.21)
            var chip := cuts[i]+parent.axes*Vector3(x,-x*parent.lines.x-z*parent.lines.y,z)*parent.radius
            var axis := (parent.axes.x*sign_x+parent.axes.y*fault.randf_range(-0.72,0.72)
                    +parent.axes.z*fault.randf_range(-0.58,0.85)).normalized()
            var rad := size*fault.randf_range(0.029,0.078)
            shards.append(bodies.size())
            _place(chip,Habit.frame(axis,fault.randf_range(-1.3,1.3)),rad,
                    rad*fault.randf_range(1.57,2.77),fault.randf_range(0.44,1.06))
    focus = 0.45

# A single As4S4 cage at the scale of a druse. The two As-As pairs
# run across one another at different depths. Each S bridges one
# atom of each pair. The ten edges grow on through their junctions.
func _cage() -> void:
    spread = Vector3(r(0.78,1.08),r(0.40,0.61),r(0.57,0.74))
    dip *= 0.46
    var across := r(0.46,0.61)
    var rise := r(0.59,0.84)
    var corner := r(0.76,0.94)
    var turn := r(0.28,1.31)
    var pitch := r(0.89,1.4) if rng.randf()<0.56 else r(-0.13,0.54)
    var frame := Basis(Vector3.UP,turn*hand).rotated(Vector3.RIGHT,pitch)
    frame = frame.rotated(Vector3.BACK,hand*r(0.14,0.84))
    var shear := r(-0.36,0.36)
    var scale := Vector3(r(0.93,1.13),r(0.91,1.16),r(0.79,1.06))
    var knot := PackedVector3Array()
    for sign_x: float in [-1,1]:
        knot.append(Vector3(sign_x*across,rise,0))
    for sign_z: float in [-1,1]:
        knot.append(Vector3(0,-rise,sign_z*across))
    for i in 4:
        knot.append(Vector3(corner*(-1 if i<2 else 1),r(-0.084,0.084),
                corner*(-1 if i%2==0 else 1)))
    var drift := RandomNumberGenerator.new()
    drift.seed = hash([sd,"cage strain"])
    var floor_id := 0
    for i in knot.size():
        var p := frame*knot[i]
        p.x += shear*p.y
        p += Vector3(drift.randf_range(-0.11,0.11),drift.randf_range(-0.11,0.11),
                drift.randf_range(-0.14,0.14))
        knot[i] = p*scale
        if knot[i].y < knot[floor_id].y:
            floor_id = i
    var low := knot[floor_id]
    var offset := seat(-0.68*low.x,-0.86*low.z)-Vector3.UP*(low.y+0.013)
    for i in knot.size():
        knot[i] += offset
    var stout := r(0.129,0.171)
    for i in 2:
        var a := knot[i*2]
        var b := knot[i*2+1]
        _bond(a,b,stout*r(1.15,1.52),r(1.21,2.14),r(1.28,2.22),false)
    for i in 4:
        var arm := knot[4+i]
        for j in 2:
            var inner := knot[(i>>1) if j==0 else (2+i%2)]
            var size := stout*r(0.61,1.14)
            _bond(inner,arm,size,r(0.86,1.76),r(1.32,2.39),true)
    hero = 0 if knot[0].z+knot[1].z > knot[2].z+knot[3].z else 1
    focus = 0.57
    # A bloom of secondary growth follows one end of the cage. A few
    # weaker terminations at the other nodes leave the apertures open.
    var richest := 4
    for i in range(5,8):
        if knot[i].y+0.21*knot[i].z > knot[richest].y+0.21*knot[richest].z:
            richest = i
    for k in 9:
        var i := richest if k == 0 else k - 1
        if i == floor_id or (k>0 and i == richest):
            continue
        var rich := i == richest
        var outward := (knot[i]-offset).normalized()
        var spine := bodies[2+(i-4)*2+rng.randi_range(0,1)] if i>=4 else bodies[i>>1]
        var prong := spine.axes.y*(-1 if i<4 and i%2==0 else 1)
        var line := (outward+prong*r(0.19,1.8)+Vector3.UP*r(0.08,0.91)).normalized()
        var fan := Habit.frame(line,r(-1.18,1.18))
        var count := rng.randi_range(7,11) if rich else rng.randi_range(2,5)
        var head := stout*(r(1.11,1.55) if rich else r(0.52,1.08))
        for j in count:
            var a := TAU*j/count
            var side := cos(a)*fan.x+sin(a)*fan.z
            var f := 0.0 if j==0 else r(0.35,1.0)
            var y := (line+side*f*r(0.25,1.07)).normalized()
            var size := head*(1.0-f*0.62)
            var pos := knot[i]+side*f*head*0.63-y*size*0.86
            var len := size*(r(2.84,4.76) if rich else r(2.26,3.54))
            var gem := _place(pos,Habit.frame(y,r(-0.71,0.79)),size,len,r(0.53,0.93))
            gem.heat = clampf(gem.heat+(0.22 if i>=4 else -0.084),0.0,1.0)
    # Uneven books run partway along the ten struts. Root each
    # plate inside the prism that gave rise to it.
    for i in 10:
        var host := bodies[i]
        var p := host.spot(Vector3.UP*host.high*0.5)
        var direction := (p-offset).slide(host.axes.y).normalized()
        var s := r(0.1,0.36)
        var arc := r(-0.3,0.31)
        var turn_plate := host.axes.rotated(host.axes.y,r(-0.43,0.43))
        for j in rng.randi_range(2,4):
            var side := direction.rotated(host.axes.y,arc+0.46*j)
            var foot := host.spot(Vector3.UP*host.high*s)+side*host.radius*0.62
            var size := host.radius*r(0.42,0.86)
            var plate := turn_plate.rotated(host.axes.y.cross(side),r(0.01,0.21))
            _place(foot,plate,size,host.radius*host.high*r(0.32,0.76),r(0.44,0.88))

func _bond(a: Vector3, b: Vector3, size: float, start: float, end: float, bridge: bool) -> void:
    var y := (b-a).normalized()
    var prism := _place(a-y*(start*size),Habit.frame(y,r(-0.79,0.79)),size,
            a.distance_to(b)+(start+end)*size,r(0.64,1.11),r(1.12,1.74))
    prism.heat = clampf(prism.heat+(0.17 if bridge else -0.22),0.0,1.0)

# One liquid pigment pressure across several completely separate
# chambers. Place the outer heads above the same specimen-space datum.
func _one_blood() -> void:
    spread = Vector3(r(0.93,1.19),r(0.45,0.65),r(0.62,0.81))
    dip *= 0.63
    var len := r(1.57,2.01)
    tide = len*r(0.36,0.49)
    var lean := r(0.13,0.64)
    var main := _foot(-0.40*hand,-0.127,hand*lean,r(-0.19,0.16),-hand*r(0.18,0.53),
            r(0.356,0.49),len,r(0.61,0.97),r(0.87,1.41))
    focus = (tide-main.origin.y)/(main.axes.y.y*main.radius*main.high)
    var fork := rng.randf()<0.43
    for side: float in [-1,1]:
        var tilt := r(0.28,0.54)+side*lean*0.64
        var x := hand*side*r(0.33,0.62)
        var z := 0.126+side*r(-0.063,0.179)
        var height := tide+r(0.33,0.72)
        var rad := r(0.206,0.333)
        if fork and side<0.0:
            x = hand*r(0.12,0.34)
            tilt = r(0.45,0.73)
            z = r(0.19,0.33)
            rad = r(0.258,0.345)
        if fork and side>0.0:
            height *= 0.54
        var arm := _foot(x,z,tilt*side*hand,r(-0.13,0.17),-side*hand*r(0.17,0.71),
                rad,(height-seat(x,z).y)/cos(tilt),r(0.54,0.84))
        var behind := arm.origin-arm.axes.z*rad*0.67+arm.axes.x*rad*side*hand*0.6
        _place(behind,arm.axes.rotated(arm.axes.z,r(-0.24,0.19)),rad*r(0.33,0.79),
                rad*arm.high*r(0.44,0.91),0.84)
    _foot(hand*r(0.06,0.31),-0.35,hand*r(-0.02,0.51),-0.26,hand*r(0.16,0.68),
            r(0.163,0.267),tide+r(0.18,0.77),r(0.53,0.84))
    for i in rng.randi_range(2,4):
        var x := r(-0.54,0.55)
        _foot(x,r(0.18,0.34),x+r(-0.19,0.27),r(0.14,0.48),r(-1,1),
                r(0.103,0.213),tide*r(0.29,0.68),r(0.53,0.93))

# Thin parallel overgrowths share the parent's lattice. They advance
# along the prism rather than fanning out from the matrix. Each new
# lamella hides part of the one before it but leaves its step exposed.
func _terraces() -> void:
    var pattern := RandomNumberGenerator.new()
    pattern.seed = hash([sd,"lamellae"])
    var density := pattern.randf_range(0.33, 0.79)
    var cut := RandomNumberGenerator.new()
    cut.seed = hash([sd,"steps"])
    for i in major:
        var host := bodies[i]
        if shape==Form.FEATHER: continue
        if shape == Form.CAGE and i>=10:
            continue
        if host.radius < 0.136 or host.high < 2.19:
            continue
        if shape == Form.STILLFALL and i != 0:
            continue
        if i != hero and pattern.randf() > density:
            continue
        var patches := 2 if host.radius>0.26 and pattern.randf()<0.83 else 1
        var where := -1.0 if pattern.randf()<0.5 else 1.0
        for side in patches:
            var broad := side == 0 and pattern.randf() < 0.41 and shape != Form.WREATH and shape != Form.TIDE
            var spin := 0.0 if broad else PI*0.5*where
            var frame := host.axes.rotated(host.axes.y, spin)
            var inward := host.depth if broad else 1.0
            var width := 1.0 if broad else host.depth
            var bias := pattern.randf_range(0.46,0.7)*width*where
            var start := pattern.randf_range(0.011,0.17)
            if shape==Form.FREE: start += 0.19
            var top := pattern.randf_range(0.48,0.86)
            if shape == Form.STILLFALL:
                top = 0.56
            var turn := pattern.randf_range(-0.038,0.048)
            var step := pattern.randf_range(0.13,0.27)*minf(1.0,width+0.21)
            var count := pattern.randi_range(2, 5)
            for j in count:
                var weight := j/float(count)
                var w := step * (1.0-0.44*weight)
                var along := lerpf(bias,bias*0.31,weight)
                var edge := inward*(0.882+0.076*weight)
                var x := along if broad else where*edge
                var z := edge if broad else -where*along
                x -= z*host.lines.z
                var center := Vector3(x,start*host.high,z)
                var len := (top-start)*host.high*(1.0-0.49*weight)
                var tile := Habit.new(host.spot(center),frame.rotated(frame.z,turn),
                        host.radius*w, host.radius*maxf(2.1*w,len), pattern.randf_range(0.38,0.89))
                tile.grow(cut,host.lines,wear,host.heat,pattern.randf_range(0.48,1.18))
                bodies.append(tile)
            where = -where

func _sprouts() -> void:
    # Small, discontinuous fans at the foot of the druse.
    var groups := rng.randi_range(2, 4)
    for i in groups:
        var a := PI * (i + r(0.03, 0.92)) / groups
        var x := spread.x * cos(a) * r(0.58, 0.84)
        var z := spread.z * sin(a) * r(0.51, 0.78)
        var tilt := cos(a)*0.59+r(-0.47, 0.23)
        var turn := r(-1.3, 1.22)
        var height := r(0.14, 0.398)
        for j in rng.randi_range(3, 7):
            var h := height * (1.0 if j == 0 else r(0.31, 0.87))
            _foot(x+r(-0.13, 0.13), z+r(-0.08, 0.08), tilt+r(-0.37, 0.33), r(-0.05, 0.68),
                    turn+r(-0.41, 0.42), h*r(0.18, 0.36), h, r(0.46, 0.89))
