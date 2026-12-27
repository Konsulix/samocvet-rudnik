## One immutable roll. Geometry and lighting have independent random streams.
extends RefCounted

enum Form { ROSE, TABLES, PLUME, KIDNEY, ORBIT, ASCENT, PULSE, FIELD, FALSE_MIRROR }
const NAMES := ["Iron rose", "Specular iron", "Blade fan", "Kidney ore", "Still orbit",
        "Rising ore", "Blood pulse", "Iron field", "False mirror"]
const KEYS := ["hematite_rose", "hematite_mirror", "hematite_plume", "hematite_kidney",
        "hematite_orbit", "hematite_ascent", "hematite_pulse", "hematite_field", "hematite_false_mirror"]
const ROCKS := ["Ochre breccia", "Green schist", "Rose jasper"]

var form: Form
var hand: float
var surface: float
var shade: float
var phase: float
var host: int
var peacock: bool
var sanguine: bool
var siderite: bool
var badges := {}

func _init(sd: int) -> void:
    var dice := RandomNumberGenerator.new()
    dice.seed = sd ^ 0x37a4d28e
    var u := dice.randf()
    if u < 0.30:
        form = Form.ROSE
    elif u < 0.52:
        form = Form.TABLES
    elif u < 0.70:
        form = Form.PLUME
    elif u < 0.86:
        form = Form.KIDNEY
    elif u < 0.94:
        form = Form.ORBIT
    else:
        form = Form.ASCENT
    hand = -1.0 if dice.randf() < 0.5 else 1.0
    surface = sqrt(dice.randf())
    shade = dice.randf()
    phase = dice.randf()
    host = dice.randi_range(0, 2)
    if form == Form.KIDNEY or form == Form.ORBIT:
        host = -1
    peacock = dice.randf() < (0.50 if form == Form.PLUME else 0.16)
    sanguine = dice.randf() < 0.27 and form != Form.KIDNEY and form != Form.ASCENT
    siderite = dice.randf() < 0.26 and host >= 0
    # Draw only after every original decision. Keep both old wonders intact.
    # The natural habits occupy 86% of all seeds, so 3 slots here are 3% overall.
    if form <= Form.KIDNEY:
        var lot := dice.randi_range(1,86)
        if lot >= 78 and lot <= 80:
            form = Form.PULSE
            host = -1
            peacock = dice.randf() < 0.16
            sanguine = false
            siderite = false
        elif lot >= 81 and lot <= 83:
            form = Form.FIELD
            peacock = dice.randf() < 0.38
            host = dice.randi_range(0,2)
            sanguine = dice.randf() < 0.27
            siderite = dice.randf() < 0.26
        elif lot >= 84:
            form = Form.FALSE_MIRROR
            host = -1
            peacock = false
            sanguine = false
            siderite = false
    badges[KEYS[form]] = NAMES[form]
    if peacock:
        badges["hematite_peacock"] = "Peacock film"
    if sanguine:
        badges["hematite_red"] = "Blood mica"
    if siderite:
        badges["hematite_spar"] = "Siderite"
