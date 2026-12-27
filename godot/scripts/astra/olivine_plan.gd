## Independent rolls for silhouette, colour, defects and associations.
## Geometry generation never changes what goes in the catalogue.
extends RefCounted

enum Form { RIFT, SHEAF, BOMB, PALLASITE, FAULT, VOLUTE, TWIN }
const FORMS := ["rift","sheaf","bomb","pallasite","fault","volute","twin"]
const FORM_TAG := ["ol_rift","ol_fan","ol_bomb","ol_pallasite","ol_stillfall","ol_volute","ol_twin"]
const PALETTE := ["olivine_sun","olivine_moss","olivine_citron","olivine_reed"]
const LABEL := {
    "olivine_sun":"Sun gold", "olivine_moss":"Olive grove",
    "olivine_citron":"Citron", "olivine_reed":"Spring leaf",
    "ol_rift":"Mantle rift", "ol_fan":"Crystal fan", "ol_bomb":"Lava bomb",
    "ol_pallasite":"Pallasite", "ol_stillfall":"Stillfall", "ol_volute":"Endless whorl",
    "ol_lily":"Lily pads", "ol_honey":"Honey cap", "ol_fern":"Iron fern",
    "ol_dawn":"Buried dawn", "ol_spinel":"Wine spinel", "ol_enstatite":"Enstatite",
    "ol_bloom":"Pressure bloom", "ol_twin":"Double sight", "ol_tide":"Tidal glass"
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

func stream(salt: int) -> RandomNumberGenerator:
    var r := RandomNumberGenerator.new()
    r.seed = sd ^ salt
    return r

func _init(seed_v: int) -> void:
    sd=seed_v
    var colors := stream(0xb10f1)
    var tone := colors.randf()
    palette=0 if tone<0.37 else (1 if tone<0.61 else (2 if tone<0.78 else 3))
    tint=colors.randf()
    wear=0.035+0.83*pow(stream(0xea44a).randf(),0.74)
    hand=-1.0 if stream(0x877ab).randf()<0.5 else 1.0
    var rock := stream(0xb415).randf()
    host=0 if rock<0.53 else (1 if rock<0.82 else 2)
    var u := stream(0x418ee).randf()
    if u<0.25: form=Form.SHEAF
    elif u<0.44: form=Form.BOMB
    elif u<0.57: form=Form.PALLASITE
    elif u<0.64: form=Form.FAULT
    elif u<0.69: form=Form.VOLUTE
    if form in [Form.RIFT,Form.SHEAF,Form.BOMB]:
        var inside := stream(0xacc267).randf()
        if inside<0.26: heart="ol_lily"
        elif inside<0.43: heart="ol_fern"
        elif form==Form.RIFT and inside<0.58: heart="ol_dawn"
        capped=heart!="ol_dawn" and stream(0x31fd4).randf()<0.22
        # A flower of conchoidal fractures needs an open, unzoned window.
        if form==Form.RIFT and heart.is_empty() and not capped and stream(0xb10a3).randf()<0.28:
            heart="ol_bloom"
    if form in [Form.RIFT,Form.SHEAF]:
        var guest_roll := stream(0x184236).randf()
        if guest_roll<0.275: guest="ol_spinel"
        elif guest_roll<0.47: guest="ol_enstatite"
    if form==Form.SHEAF and heart.is_empty() and not capped and guest.is_empty():
        if stream(0xd0c71).randf()<0.47: form=Form.TWIN
    _badge(FORM_TAG[form])
    if form==Form.PALLASITE and stream(0x71da1).randf()<0.22:
        tide=true
        _badge("ol_tide")
    _badge(heart)
    if capped: _badge("ol_honey")
    _badge(guest)
    _badge(PALETTE[palette])

func _badge(key: String) -> void:
    if not key.is_empty(): badges[key]=LABEL[key]
