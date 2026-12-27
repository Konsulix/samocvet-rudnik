## Independent rolls for silhouette, colour, defects and associations.
## Geometry generation never changes what goes in the catalogue.
extends RefCounted

const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const Odd := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Share := preload("res://scripts/astra/common/rock_share.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
# Switch on only when the catalogue can identify both species.
const COMPANIONS := false
const COMPANION_NAMES := {"ol_spinel":"Wine spinel", "ol_enstatite":"Enstatite"}
enum Form { RIFT, SHEAF, BOMB, PALLASITE, FAULT, VOLUTE, SKELETON, FREE }
const FORMS := ["rift","sheaf","bomb","pallasite","fault","volute","skeleton","floater"]
const FORM_TAG := ["","","","ol_pallasite","stillfall","ol_volute",Odd.KEY,"floater"]
const PALETTE := ["olivine_sun","olivine_moss","olivine_citron","olivine_reed"]
const SHADE := ["Sun gold","Olive grove","Citron","Spring leaf"]
const LABEL := {
    "ol_pallasite":"Pallasite", "stillfall":"Stillfall", "ol_volute":"Endless whorl",
    Iris.KEY:Iris.LABEL, Dendrite.KEY:Dendrite.LABEL, "zoned":"Zoned",
    "hidden_horizon":"Hidden horizon", "ol_bloom":"Pressure bloom", "ol_tide":"Tidal glass",
    "druzy":"Druzy", "sprout":"Living druse",
    Odd.KEY:Odd.LABEL, "floater":"Floater", "phantom":"Phantom", "irid":"Rainbow film"
}
const DYE := [Vector3(1.76,0.88,5.51),Vector3(2.48,1.62,5.50),
        Vector3(1.25,0.92,6.21),Vector3(2.39,0.99,4.91)]
const GLOW := [Color("887734"),Color("73732c"),Color("96852c"),Color("5b8136")]

var sd: int
var badges := {}
var palette: int
var form := Form.RIFT
var hand: float
var wear: float
var tint: float
var host: int
var guest := ""
var heart := ""
var capped := false
var tide := false
var damage := 0
var gilded := false
var share := {"kind":"none","open":0.0}

func has_bed() -> bool:
    return form in [Form.RIFT,Form.SHEAF,Form.BOMB,Form.SKELETON]

func stream(salt: int) -> RandomNumberGenerator:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ salt
    return r

func _init(seed_v: int, opts := {}) -> void:
    sd=seed_v
    var condition := clampi(int(opts.get("integ",100)),0,100)
    damage=0 if condition>=88 else (1 if condition>=70 else (2 if condition>=50 else 3))
    var colors := stream(0xb10f1)
    var tone := colors.randf()
    palette=0 if tone<0.37 else (1 if tone<0.61 else (2 if tone<0.78 else 3))
    tint=colors.randf()
    wear=0.035+0.83*pow(stream(0xea44a).randf(),0.74)
    hand=-1.0 if stream(0x877ab).randf()<0.5 else 1.0
    var rock := stream(0xb415).randf()
    host=0 if rock<0.53 else (1 if rock<0.82 else 2)
    var u := stream(0x418ee).randf()
    # Keep both ends of the old meteorite roll. The middle returns
    # to ordinary nodules. Total 13% × (13% + 57%) = 9.10%.
    if u<0.25: form=Form.SHEAF
    elif u<0.69: form=Form.BOMB
    if u>=0.44 and u<0.57:
        var pull := stream(0x71da1).randf()
        tide=pull<0.13
        if tide or pull>=0.43: form=Form.PALLASITE
    elif u>=0.592 and u<0.609: form=Form.FAULT
    elif u>=0.64 and u<0.656: form=Form.VOLUTE
    form=Odd.choose(u,0.25,0.064,[Form.SKELETON],form) as Form
    # The five impossible finds are mutually exclusive. Two need
    # a large single opening in the mantle. Keep their streams independent.
    if form in [Form.RIFT,Form.SHEAF,Form.BOMB]:
        var inside := stream(0xacc267).randf()
        if inside<0.16: heart=Iris.KEY
        elif inside>=0.26 and inside<0.43: heart=Dendrite.KEY
        elif form==Form.RIFT and inside>=0.43 and inside<0.487: heart="hidden_horizon"
        capped=heart!="hidden_horizon" and stream(0x31fd4).randf()<0.22
        if form==Form.RIFT and inside>=0.58 and not capped and stream(0xb10a3).randf()<0.19:
            heart="ol_bloom"
        if heart.is_empty() and stream(0x52331).randf()<0.275: heart="phantom"
        gilded=heart not in ["hidden_horizon","ol_bloom"] and stream(0x68bb09).randf()<0.19
        if form!=Form.BOMB and heart not in ["hidden_horizon","ol_bloom"] and Floater.occurs(sd,0.15):
            form=Form.FREE
    if has_bed():
        share=Share.roll(sd ^ 0x311752,Vector3(0.26,0.39,0.54))
    var clear := heart not in ["hidden_horizon","ol_bloom"]
    var terrestrial := form in [Form.RIFT,Form.SHEAF]
    var growth := ""
    if clear and terrestrial and share.kind!="compact" and stream(0x374561).randf()<0.137:
        growth="sprout"
    elif clear and (terrestrial or form==Form.FREE) and stream(0x72233).randf()<0.205:
        growth="druzy"
    if COMPANIONS and form in [Form.RIFT,Form.SHEAF]:
        var guest_roll := stream(0x184236).randf()
        if guest_roll<0.275: guest="ol_spinel"
        elif guest_roll<0.47: guest="ol_enstatite"
    _badge(FORM_TAG[form])
    if tide: _badge("ol_tide")
    _badge(heart)
    if capped: _badge("zoned")
    if gilded: _badge("irid")
    _badge(growth)
    if not guest.is_empty(): badges[guest]=COMPANION_NAMES[guest]

func _badge(key: String) -> void:
    if not key.is_empty(): badges[key]=LABEL[key]
