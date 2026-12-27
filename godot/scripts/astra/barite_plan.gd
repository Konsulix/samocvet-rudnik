## Independent dice for habit, chemistry, surface and arrangement.
extends RefCounted

enum Form { TABLET, CREST, ROSE, ANTIPODES, LOOM, QUILL }
enum Rock { SANDSTONE, SLATE, LIMESTONE }
enum Zone { NONE, IRON, SILK }
enum Guest { NONE, VANADINITE, CHALCOPYRITE }

const HABITS := ["barite_tablet","barite_crest","barite_rose","barite_antipodes","barite_loom","barite_quill"]
const COLORS := ["barite_blue","barite_honey","barite_pearl","barite_pink","barite_teal"]
const STRATA := ["","barite_iron","barite_silk"]
const GUESTS := ["","barite_vanadinite","barite_chalcopyrite"]
const LABELS := {
    "barite_iron":"Iron crown", "barite_silk":"Silk belt",
    "barite_vanadinite":"Vanadinite", "barite_chalcopyrite":"Chalcopyrite",
    "barite_tablet":"High table", "barite_crest":"Cockscomb", "barite_rose":"Spar rose",
    "barite_antipodes":"Antipodes", "barite_loom":"Stone loom", "barite_quill":"Living quill",
    "barite_blue":"Cornflower", "barite_honey":"Wild honey", "barite_pearl":"Nacre",
    "barite_pink":"Tea rose", "barite_teal":"Glacial lake",
}
# Optical density per unit chord. The gain and the balance of the
# weaker absorbers drift independently from deposit to deposit.
const DYES := [
    Vector3(5.3,2.14,0.22), Vector3(0.13,1.95,6.70), Vector3(0.48,0.41,0.31),
    Vector3(0.25,3.54,2.39), Vector3(7.7,1.24,1.73)]
const GLOWS := [Color("335caa"),Color("aa5b2a"),Color("55728d"),Color("a84c65"),Color("148b8a")]

var sd: int
var form: Form
var color: int
var rock: Rock
var zone := Zone.NONE
var guest := Guest.NONE
var dye: Vector3
var other: Vector3
var joint := Basis.IDENTITY
var quill: Vector4
var glow: Color
var haze: float
var erosion: float
var phase: float
var mirror: float
var badges := {}
var band := Vector3.ZERO


func dice(salt: int) -> RandomNumberGenerator:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ salt
    return r


func _init(seed_v: int) -> void:
    sd = seed_v
    var r := dice(0x10ba41e)
    var roll := r.randf()
    form = Form.TABLET if roll < 0.39 else (Form.CREST if roll < 0.73 else Form.ROSE)
    var wonders := dice(0x71a44ef)
    var rare := wonders.randf()
    if rare<0.09:
        form = Form.ANTIPODES
    elif rare<0.16:
        form = Form.LOOM
    elif rare<0.21:
        form = Form.QUILL
    var tint := r.randf()
    color = 0 if tint < 0.27 else (1 if tint < 0.53 else (2 if tint < 0.73 else (3 if tint < 0.90 else 4)))
    if form == Form.ANTIPODES:
        var pair := [0,1] if wonders.randf()<0.72 else [4,3]
        var facing := wonders.randi_range(0,1)
        color = pair[facing]
        other = DYES[pair[1-facing]]*wonders.randf_range(1.05,1.45)
    if form == Form.QUILL:
        color = 0 if tint<0.49 else (4 if tint<0.80 else 3)
    dye = DYES[color]*Vector3(r.randf_range(0.85,1.18),r.randf_range(0.78,1.18),
        r.randf_range(0.80,1.20))*r.randf_range(0.83,1.35)
    glow = GLOWS[color]
    var host := dice(0x507bc).randf()
    match color:
        0,4: rock = Rock.SANDSTONE if host < 0.62 else Rock.LIMESTONE
        2: rock = Rock.SLATE if host < 0.51 else Rock.SANDSTONE
        _: rock = Rock.SLATE if host < 0.68 else Rock.LIMESTONE
    haze = r.randf_range(0.04,0.87)
    if color == 2:
        haze = r.randf_range(0.55,0.97)
    erosion = 0.06+0.90*sqrt(r.randf())*r.randf_range(0.5,1.0)
    phase = r.randf()
    mirror = 1.0 if r.randf() < 0.5 else -1.0
    if form == Form.ANTIPODES:
        dye *= 1.21
        haze *= 0.73
        glow = glow.lerp(GLOWS[1 if color==0 else 0],0.33)
        joint = Basis(Vector3.BACK,mirror*wonders.randf_range(0.17,0.44)) \
            *Basis(Vector3.RIGHT,wonders.randf_range(-0.26,-0.062))
    if form == Form.QUILL:
        haze *= 0.19
        erosion *= 0.48
        quill = Vector4(mirror,wonders.randf_range(0.51,0.87),wonders.randf_range(-0.15,0.15),
            wonders.randi_range(0,1))
    if form in [Form.TABLET,Form.CREST,Form.ROSE]:
        var layer := dice(0x392745).randf()
        if layer<0.24:
            zone = Zone.IRON
        elif color!=2 and layer<0.42:
            zone = Zone.SILK
    # The renderer and the landmark survey use the same old growth
    # front. Only the outer ends of the rose petals are exposed.
    if zone==Zone.IRON:
        band = Vector3(0.076+phase*0.10,0.205,0.157)
    elif zone==Zone.SILK:
        band = Vector3(0.49+phase*0.22,0.113,0.125)
        if form==Form.ROSE:
            band = Vector3(0.21+phase*0.13,0.147,0.143)
    if form in [Form.TABLET,Form.CREST,Form.LOOM]:
        var friend := dice(0x267d13).randf()
        if friend<0.19:
            guest = Guest.VANADINITE
        elif friend<0.32:
            guest = Guest.CHALCOPYRITE
    for key in [HABITS[form],COLORS[color],STRATA[zone],GUESTS[guest]]:
        if not key.is_empty():
            badges[key] = LABELS[key]
