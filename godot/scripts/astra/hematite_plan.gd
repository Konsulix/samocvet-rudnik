## One immutable roll. Geometry and lighting have independent random streams.
extends RefCounted

enum Form { ROSE, TABLES, PLUME, KIDNEY, ORBIT, ASCENT }
const NAMES := ["Iron rose", "Specular iron", "Blade fan", "Kidney ore", "Still orbit", "Rising ore"]
const KEYS := ["hematite_rose", "hematite_mirror", "hematite_plume", "hematite_kidney",
        "hematite_orbit", "hematite_ascent"]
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
    badges[KEYS[form]] = NAMES[form]
    if peacock:
        badges["hematite_peacock"] = "Peacock film"
    if sanguine:
        badges["hematite_red"] = "Blood mica"
    if siderite:
        badges["hematite_spar"] = "Siderite"
