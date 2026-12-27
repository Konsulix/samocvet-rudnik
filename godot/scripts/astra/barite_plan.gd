## Independent dice. Cosmetic variation never consumes a layout or gene roll.
extends RefCounted

enum Form { TABLET, CREST, ROSE, ANTIPODES, VEINS, SHEAF, FLOATER }
enum Rock { SANDSTONE, SLATE, LIMESTONE }
enum Zone { NONE, IRON, SILK }
enum Guest { NONE, VANADINITE, CHALCOPYRITE }
enum Hue { BLUE, HONEY, PEARL, PINK, TEAL }

const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const Odd := preload("res://scripts/astra/common/atypical.gd")
const Free := preload("res://scripts/astra/common/floater.gd")
const Share := preload("res://scripts/astra/common/rock_share.gd")
const COMPANIONS := false
const HABITS := ["barite_tablet","barite_crest","barite_rose","barite_antipodes","barite_veins",Odd.KEY,"floater"]
const COLORS := ["barite_blue","barite_honey","barite_pearl","barite_pink","barite_teal"]
const GUESTS := ["","barite_vanadinite","barite_chalcopyrite"]
const LABELS := {
    "druzy":"Druzy", "sprout":"Living druse",
    "irid":"Rainbow film", "phantom":"Phantom", "iris_veil":Iris.LABEL,
    "zoned":"Zoned", "atypical":Odd.LABEL, "floater":"Floater",
    "barite_vanadinite":"Vanadinite", "barite_chalcopyrite":"Chalcopyrite",
    "barite_rose":"Spar rose", "barite_antipodes":"Antipodes", "barite_veins":"Living veins",
    "barite_blue":"Cornflower", "barite_honey":"Wild honey", "barite_pearl":"Nacre",
    "barite_pink":"Tea rose", "barite_teal":"Glacial lake",
}
# Optical density per unit chord. Trace iron in the blue and smoky
# manganese in the rose absorb even their strongest transmitted channel.
const DYES := [
    Vector3(3.23,1.92,0.87), Vector3(0.47,1.66,4.63), Vector3(0.48,0.41,0.31),
    Vector3(0.18,3.45,2.24), Vector3(4.09,1.01,1.46)]
const GLOWS := [Color("354d70"),Color("87542e"),Color("55728d"),Color("964d5d"),Color("276962")]

var sd: int
var form: Form
var color: int
var rock: Rock
var zone := Zone.NONE
var guest := Guest.NONE
var dye: Vector3
var other: Vector3
var joint := Basis.IDENTITY
var glow: Color
var haze: float
var erosion: float
var phase: float
var mirror: float
var badges := {}
var band := Vector3.ZERO
var share: Dictionary


func dice(salt: int) -> RandomNumberGenerator:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ salt
    return r


func _init(seed_v: int) -> void:
    sd = seed_v
    var r := dice(0x10ba41e)
    var roll := r.randf()
    form = Form.CREST if roll>=0.39 and roll<0.73 else Form.TABLET
    if roll>=0.73 and roll<0.82:
        form = Form.ROSE
    form = Odd.choose(roll,0.82,0.068,[Form.SHEAF],form) as Form
    var wonders := dice(0x71a44ef)
    var rare := wonders.randf()
    if rare<0.027:
        form = Form.ANTIPODES
    elif rare>=0.16 and rare<0.184:
        form = Form.VEINS
    elif form in [Form.TABLET,Form.CREST] and Free.occurs(sd,0.091):
        form = Form.FLOATER
    if form in [Form.ROSE,Form.VEINS,Form.FLOATER]:
        share = {"kind":"none","open":0.0}
    else:
        share = Share.roll(sd ^ 0x9b37a5, Vector3(0.30,0.36,0.50))
    var tint := r.randf()
    color = Hue.PEARL
    if tint<0.19: color = Hue.BLUE
    elif tint>=0.27 and tint<0.44: color = Hue.HONEY
    elif tint>=0.69 and tint<0.855: color = Hue.PINK
    elif tint>=0.895: color = Hue.TEAL
    if form == Form.ANTIPODES:
        var pair := [Hue.BLUE,Hue.HONEY] if wonders.randf()<0.72 else [Hue.TEAL,Hue.PINK]
        var facing := wonders.randi_range(0,1)
        color = pair[facing]
        other = DYES[pair[1-facing]]*wonders.randf_range(1.05,1.45)
    if form == Form.VEINS:
        color = Hue.BLUE if tint<0.49 else (Hue.TEAL if tint<0.80 else Hue.PINK)
    dye = DYES[color]*Vector3(r.randf_range(0.89,1.15),r.randf_range(0.86,1.14),
        r.randf_range(0.85,1.17))*r.randf_range(0.82,1.37)
    glow = GLOWS[color]
    var host := dice(0x507bc).randf()
    match color:
        Hue.BLUE,Hue.TEAL: rock = Rock.SANDSTONE if host < 0.62 else Rock.LIMESTONE
        Hue.PEARL: rock = Rock.SLATE if host < 0.51 else Rock.SANDSTONE
        _: rock = Rock.SLATE if host < 0.68 else Rock.LIMESTONE
    haze = smoothstep(0.23,0.91,r.randf())
    if color == Hue.PEARL:
        haze = lerpf(0.05,0.97,smoothstep(0.08,0.71,r.randf()))
    erosion = 0.06+0.90*sqrt(r.randf())*r.randf_range(0.5,1.0)
    phase = r.randf()
    mirror = 1.0 if r.randf() < 0.5 else -1.0
    if form == Form.ANTIPODES:
        dye *= 1.21
        haze *= 0.73
        glow = glow.lerp(GLOWS[1 if color==0 else 0],0.33)
        joint = Basis(Vector3.BACK,mirror*wonders.randf_range(0.17,0.44)) \
            *Basis(Vector3.RIGHT,wonders.randf_range(-0.26,-0.062))
    if form == Form.VEINS:
        haze *= 0.13
        erosion *= 0.48
    if form not in [Form.ANTIPODES,Form.VEINS]:
        var layer := dice(0x392745).randf()
        if layer>=0.14 and layer<0.26:
            zone = Zone.IRON
        elif color!=Hue.PEARL and layer>=0.36 and layer<0.46:
            zone = Zone.SILK
    # The renderer and the landmark survey share the old growth front.
    if zone==Zone.IRON:
        band = Vector3(0.094+phase*0.10,0.205,0.157)
    elif zone==Zone.SILK:
        band = Vector3(0.49+phase*0.22,0.113,0.125)
        if form==Form.ROSE:
            band = Vector3(0.21+phase*0.13,0.147,0.143)
    if COMPANIONS and form in [Form.TABLET,Form.CREST]:
        var friend := dice(0x267d13).randf()
        if friend<0.19:
            guest = Guest.VANADINITE
        elif friend<0.32:
            guest = Guest.CHALCOPYRITE
    if form not in [Form.TABLET,Form.CREST]:
        badges[HABITS[form]] = LABELS[HABITS[form]]
    if color!=Hue.PEARL:
        badges[COLORS[color]] = LABELS[COLORS[color]]
    if zone!=Zone.NONE:
        badges["zoned"] = LABELS.zoned
    elif form in [Form.TABLET,Form.FLOATER]:
        # Only a wide, unobscured window carries one of these deposits.
        var inside := dice(0x7d4be12).randf()
        if inside<0.205:
            badges["phantom"] = LABELS.phantom
            haze *= 0.32
        elif inside<0.401:
            badges[Iris.KEY] = Iris.LABEL
            haze *= 0.27
    if form!=Form.VEINS and not badges.has(Iris.KEY) and dice(0x7f491ad).randf()<0.142:
        badges["irid"] = LABELS.irid
    var garden := dice(0x756bbb1).randf()
    if (garden<0.033 or garden>=0.968) and form in [Form.TABLET,Form.CREST,Form.SHEAF]:
        badges["sprout"] = LABELS.sprout
    elif garden>=0.033 and garden<0.195 and form!=Form.VEINS \
            and not badges.has("irid") and not badges.has("iris_veil") and not badges.has("phantom"):
        badges["druzy"] = LABELS.druzy
    if guest!=Guest.NONE:
        badges[GUESTS[guest]] = LABELS[GUESTS[guest]]
