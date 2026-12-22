## A sample's catalogue entry is independent of geometry, wear and the life pass.
## Keep each decision on its own stream so a disabled guest moves no crystals.
extends RefCounted

const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Loom := preload("res://scripts/astra/common/loom.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")

enum Form { PILLAR, REEF, SHEAF, SLANT, SECTION, CROSS, PAIR, SCEPTER, FREE }
const LAYOUT := ["pillar","reef","sheaf","slant","section","cross","pair","scepter","floater"]
const FORM_KEY := ["","","","","",Atypical.KEY,"","scepter","floater"]
const PALETTE := ["emerald_taiga","emerald_fir","emerald_meadow","emerald_velvet"]
const MATRIX := ["mica_schist","phlogopite_schist","calcite_shale"]
# Indices are also used by the optical shader. One clear window per leading beryl.
const INTERIOR := ["","trapiche",Loom.KEY,"emerald_tide","hidden_horizon",
        "phantom",Dendrite.KEY,Iris.KEY,Rutile.KEY,"enhydro","anomaly"]
const LABEL := {
    "emerald_taiga":"Taiga green", "emerald_fir":"Blue fir",
    "emerald_meadow":"Chrome meadow", "emerald_velvet":"Velvet chrome",
    "trapiche":"Trapiche star",
    Loom.KEY:Loom.LABEL, "emerald_tide":"Stone tide", "hidden_horizon":"Hidden horizon",
    "emerald_mica":"Mica books", "calcite":"Calcite", "pyrite":"Pyrite",
    "atypical":Atypical.LABEL, "scepter":"Scepter", "floater":"Floater",
    "phantom":"Phantom", "inkspots":Dendrite.LABEL, "iris_veil":Iris.LABEL,
    Rutile.KEY:Rutile.LABEL, "enhydro":"Enhydro", "anomaly":"Anomaly", "zoned":"Zoned",
    "irid":"Rainbow film", "druzy":"Druzy coat",
    "silver":"Silver", "sprout":"Living druse", "coral":"Coral", "bubbles":"Bubbles",
    "tufts":Tufts.LABEL
}

var sd: int
var badges := {}
var share: Dictionary
var matrix: int
var form: int
var palette: int
var heart := 0
var guest := ""
var deposit := ""
var hand: float
var wear: float
var tint: float

static func stream(seed_v: int, salt: int) -> RandomNumberGenerator:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ salt
    return rng

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.062): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x3644ef1,Vector3(0.24,0.46,0.65))

func _add(key: String) -> void:
    if not key.is_empty() and badges.size()<5: badges[key]=LABEL[key]

func _init(seed_v: int, guests: Dictionary) -> void:
    sd=seed_v
    share=rock_share(sd)
    var color := stream(sd,0x597c461)
    var k := color.randf()
    palette=0 if k<0.44 else (1 if k<0.68 else (2 if k<0.87 else 3))
    tint=color.randf()
    wear=0.052+0.78*pow(color.randf(),0.74)
    hand=-1.0 if color.randf()<0.5 else 1.0
    var u := stream(sd,0x17a7639).randf()
    matrix=0 if u<0.32 else (1 if u<0.51 else 2)
    var roll := stream(sd,0x33891e).randf()
    form=Form.PILLAR
    # Only the retired scroll interval gets a fresh layout draw.
    var retired: bool= roll<0.078 and share.kind!="none"
    if retired:
        form=stream(sd,0x6acd74).randi_range(Form.PILLAR,Form.SLANT)
    elif roll<0.170: form=Form.PAIR
    elif roll<0.242: form=Form.SCEPTER
    elif roll<0.415: form=Form.REEF
    elif roll<0.580: form=Form.SHEAF
    elif roll<0.735: form=Form.SLANT
    elif roll<0.815: form=Form.SECTION
    form=Atypical.choose(roll,0.815,0.071,[Form.CROSS],form)
    if share.kind=="none": form=Form.FREE
    var inside := stream(sd,0x2d83627).randf()
    for stop: float in [0.059,0.159,0.244,0.316,0.436,0.524,0.600,0.679,0.745,0.799]:
        heart+=1
        if inside<stop: break
    if inside>=0.799: heart=0
    # Reserve the original slots before thinning inclusions and removing
    # chips. Otherwise the five-chip cap would reroll irid and zoned.
    var slots := 1+int(roll<0.242 or form in [Form.CROSS,Form.FREE])+int(heart!=0)
    # A transverse slice deserves a full view of its sectors. Conversely,
    # keep the broad prism wall clear for the other optical inclusions.
    if heart==1:
        if retired or form in [Form.CROSS,Form.PAIR,Form.SCEPTER,Form.FREE]:
            heart=2
        else: form=Form.SECTION
    elif form==Form.SECTION and heart: form=Form.PILLAR
    elif not heart and (form==Form.SECTION or retired) and stream(sd,0x934ae2).randf()<0.73:
        form=Form.SECTION
        heart=1
    if heart==2 and stream(sd,0x71be23).randf()>=0.67: heart=0
    if heart==10 and stream(sd,0x430eb).randf()>=0.70: heart=0
    _add(FORM_KEY[form])
    _add(INTERIOR[heart])
    if form!=Form.FREE:
        var g := stream(sd,0x2b47410).randf()
        if matrix<2 and g<0.405: guest="emerald_mica"
        elif matrix==2 and g<0.285: guest="calcite"
        elif matrix==2 and g<0.548: guest="pyrite"
        slots+=int(not guest.is_empty())
        if not guests.get(guest,false): guest=""
        _add(guest)
        # One outcrop for the host, separate from the inclusion window.
        var outcrop := stream(sd,0x29da781).randf()
        if outcrop<0.052: deposit="sprout"
        elif outcrop<0.13: deposit="coral"
        elif outcrop<0.21: deposit="bubbles"
        elif outcrop<0.338: deposit=Tufts.KEY
        elif outcrop<0.429: deposit="silver"
        elif outcrop<0.514: deposit="druzy"
        elif outcrop<0.605: deposit="limonite"
        slots+=int(not deposit.is_empty())
        if deposit!="limonite": _add(deposit)
    if slots<5 and stream(sd,0x7f491ad).randf()<0.188:
        _add("irid")
        slots+=1
    if slots<5 and stream(sd,0x4a2d390).randf()<0.195: _add("zoned")
