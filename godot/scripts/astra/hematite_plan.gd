## One immutable roll. Geometry and lighting have independent random streams.
extends RefCounted

const RockShare := preload("res://scripts/astra/common/rock_share.gd")

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")

enum Form { ROSE, TABLES, PLUME, KIDNEY, ASCENT, PULSE, FIELD, FALSE_MIRROR, HOPPER, FREE }
const NAMES := ["Iron rose", "Specular iron", "Blade fan", "Kidney ore",
        "Rising ore", "Blood pulse", "Iron field", "False mirror", Atypical.LABEL, "Floater"]
const KEYS := ["hematite_rose", "", "", "", "hematite_ascent", "hematite_pulse",
        "hematite_field", "hematite_false_mirror", Atypical.KEY, "floater"]
const ROCKS := ["Ochre breccia", "Green schist", "Rose jasper"]
# Enable only once the game has a siderite species for the companion.
const SIDERITE_ENABLED := false

var rock := {}
var form: Form
var hand: float
var surface: float
var shade: float
var phase: float
var host: int
var peacock: bool
var sanguine: bool
var siderite: bool
var druzy: bool
var sprout: bool
var badges := {}

func _init(sd: int) -> void:
    var dice := RandomNumberGenerator.new()
    dice.seed = sd ^ 0x37a4d28e
    var u := dice.randf()
    # Return freed intervals to ordinary habits. Keep established seeds
    # in the three main bands, including their handedness and film.
    if u<0.10: form = Form.TABLES
    elif u<0.16: form = Form.PLUME
    elif u<0.205: form = Form.KIDNEY
    elif u<0.30: form = Form.ROSE
    elif u<0.52: form = Form.TABLES
    elif u<0.70: form = Form.PLUME
    elif u<0.86: form = Form.KIDNEY
    elif u<0.92: form = Form.TABLES
    elif u<0.985: form = Form.PLUME
    else: form = Form.ASCENT
    hand = -1.0 if dice.randf()<0.5 else 1.0
    surface = sqrt(dice.randf())
    shade = dice.randf()
    phase = dice.randf()
    host = dice.randi_range(0,2)
    peacock = dice.randf() < (0.345 if form==Form.PLUME else 0.11)
    sanguine = dice.randf() < 0.27
    var spare := dice.randf()
    # Keep the original wonder intervals in the 86-way draw. Narrow
    # their ranges so late growth also fits within the shared ceiling.
    if u<0.86:
        match dice.randi_range(1,86):
            78, 79, 80 when u>=0.40:
                form = Form.PULSE
                peacock = dice.randf()<0.11
            81, 82 when u<0.66:
                form = Form.FIELD
                peacock = dice.randf()<0.26
                host = dice.randi_range(0,2)
                sanguine = dice.randf()<0.27
                spare = dice.randf()
            84, 86 when u<0.71:
                form = Form.FALSE_MIRROR
                peacock = false
    if form in [Form.TABLES,Form.PLUME]:
        form = Atypical.choose(u,0.008,0.070,[Form.HOPPER],form) as Form
        if form!=Form.HOPPER and Floater.occurs(sd,0.139): form = Form.FREE
    if form in [Form.KIDNEY,Form.PULSE,Form.FALSE_MIRROR,Form.FREE]: host = -1
    if host<0:
        rock = {kind="none",open=0.0}
    else:
        # Mean exposed area of the three support sizes, measured by
        # hematite_ground.gd on the first 2,000 finds before planting.
        rock = RockShare.roll(sd^0x71254da3,Vector3(0.14,0.29,0.46))
    if form in [Form.KIDNEY,Form.PULSE,Form.FALSE_MIRROR,Form.ASCENT]: sanguine = false
    siderite = SIDERITE_ENABLED and host>=0 and spare<0.26
    var late := RandomNumberGenerator.new()
    late.seed = sd^0x547241b5
    druzy = form in [Form.TABLES,Form.PLUME,Form.ROSE,Form.FREE] and late.randf()<0.206
    # Give the first burst a clear shoulder, away from moving ore and
    # field lines. Keep this roll independent of the coating.
    late.seed = sd^0x716ec093
    sprout = rock.kind=="wide" and form in [Form.TABLES,Form.PLUME,Form.ROSE,Form.HOPPER] and late.randf()<0.19
    if not KEYS[form].is_empty(): badges[KEYS[form]] = NAMES[form]
    if peacock: badges["irid"] = "Rainbow film"
    if sanguine: badges["hematite_red"] = "Blood mica"
    if druzy: badges["druzy"] = "Druzy"
    if sprout: badges["sprout"] = "Living druse"
    if siderite: badges["hematite_spar"] = "Siderite"
