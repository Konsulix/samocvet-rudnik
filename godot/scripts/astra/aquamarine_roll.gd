## The catalogue and the worker make the very same draw. No surfaces,
## textures or wear decisions are needed to identify a find.
extends RefCounted

const Loom := preload("res://scripts/astra/common/loom.gd")
const Rutile := preload("res://scripts/astra/common/rutile.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")

const WITH_MUSCOVITE := false
const WITH_SCHORL := true
# Reserved for the future species adapter. Do not generate a substitute.
const WITH_SMOKY := false
const FREE_CHANCE := 0.125
const FILM_CHANCE := 0.043

enum Form { SOLITAIRE, PAIR, FAN, BANK, TRAVERSE, TABLE, WELL, FREE }
const LAYOUT := ["solitaire","pair","fan","bank","traverse","table","tidal_well","floater"]
enum Water { SHOAL, GLACIER, LAGOON, SANTA_MARIA }
const COLOURS := ["aquamarine_shoal","aquamarine_glacier","aquamarine_lagoon","aquamarine_santa_maria"]
const NAMES := ["Shoal blue","Glacier blue","Lagoon beryl","Santa Maria"]
# Absorbance per optical unit, in linear RGB. Intensity varies within each lot.
const DYE := [Vector3(2.52,0.72,0.185),Vector3(1.74,0.41,0.145),
        Vector3(3.21,0.54,0.63),Vector3(3.53,1.27,0.33)]
const GLOW := [Color("326f89"),Color("597586"),Color("2d756b"),Color("305580")]

enum Inside { CLEAR, PHANTOM, RUTILE, IRIS, TREE, WATER, LOOM, TIDE, MANTLE }
const DEPOSITS := ["","phantom",Rutile.KEY,IrisVeil.KEY,Dendrite.KEY,"enhydro",
        Loom.KEY,"aquamarine_inland_tide","aquamarine_mantle"]
const LABELS := ["","Phantom",Rutile.LABEL,IrisVeil.LABEL,Dendrite.LABEL,"Enhydro",
        Loom.LABEL,"Inland tide","Mistress' mantle"]
const WELL := "aquamarine_tidal_well"
const MICA := "aquamarine_muscovite"
const SCHORL := "tourmaline"

var badges := {}
var form: int
var water: int
var deposit := Inside.CLEAR
var palette: String
var fluted: bool
var mica_site := false
var share: Dictionary
var matrix: int
var hand: float
var dye: Vector3
var phase: float
var purity: float
var erosion: float

static func stream(sd: int, salt: int) -> RandomNumberGenerator:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ salt
    return rng

static func rock_share(sd: int) -> Dictionary:
    if Floater.occurs(sd,FREE_CHANCE): return {"kind":"none","open":0.0}
    return RockShare.roll(sd ^ 0x28b39d6a,Vector3(0.24,0.46,0.66))

func _init(sd: int) -> void:
    share = rock_share(sd)
    var rng := stream(sd,0x128762a5)
    var a := rng.randf()
    form = Form.SOLITAIRE
    if share.kind=="none":
        form = Form.FREE
        badges.floater = "Floater"
    elif a<0.078:
        form = Atypical.choose(a,0.0,0.078,[Form.TABLE],Form.SOLITAIRE)
        badges[Atypical.KEY] = Atypical.LABEL
    elif a<0.157:
        form = Form.WELL
        badges[WELL] = "Tidal well"
    elif a<0.410: form = Form.SOLITAIRE
    elif a<0.581: form = Form.PAIR
    elif a<0.738: form = Form.FAN
    elif a<0.865: form = Form.BANK
    else: form = Form.TRAVERSE
    hand = -1.0 if rng.randf()<0.5 else 1.0
    matrix = rng.randi_range(0,2)

    rng = stream(sd,0x4abde23)
    a = rng.randf()
    water = Water.SHOAL
    if a<0.15: water = Water.SANTA_MARIA
    elif a<0.38: water = Water.LAGOON
    elif a<0.60: water = Water.GLACIER
    palette = COLOURS[water]
    dye = DYE[water]*rng.randf_range(0.84,1.17)
    phase = rng.randf()
    purity = pow(rng.randf(),1.42)
    erosion = rng.randf_range(0.05,0.85)

    rng = stream(sd,0x51c317ae)
    # One uninterrupted window in the principal prism. A well is hollow
    # and a table is seen through its base, so neither carries this deposit.
    a = rng.randf()
    if form not in [Form.TABLE,Form.WELL]:
        if a<0.090: deposit = Inside.LOOM
        elif a<0.176: deposit = Inside.TIDE
        elif a<0.261: deposit = Inside.MANTLE
        elif a<0.367: deposit = Inside.PHANTOM
        elif a<0.476: deposit = Inside.RUTILE
        elif a<0.554: deposit = Inside.IRIS
        elif a<0.645: deposit = Inside.TREE
        elif a<0.735: deposit = Inside.WATER
    if deposit!=Inside.CLEAR:
        badges[DEPOSITS[deposit]] = LABELS[deposit]
        purity = maxf(0.51,purity)
    if rng.randf()<0.17 and deposit!=Inside.TIDE:
        badges.zoned = "Zoned"
    fluted = rng.randf()<0.138
    # Keep the original five-slot draw for film and schorl, including
    # slots formerly occupied by the colour, etching and mica.
    var slots := badges.size()+1+int(fluted)
    # Same first roll as common/rainbow.gd. The actual percentage comes
    # from the tessellated, possibly chipped faces in build().
    if slots<5 and stream(sd,0x7f491ad).randf()<FILM_CHANCE:
        badges.irid = "Rainbow film"
        slots+=1

    rng = stream(sd,0x543ccb62)
    if form!=Form.FREE:
        mica_site = rng.randf()<0.245 and slots<5
        var dark := rng.randf()<0.23
        if WITH_MUSCOVITE and mica_site: badges[MICA] = "Muscovite"
        if slots+int(mica_site)<5 and WITH_SCHORL and dark: badges[SCHORL] = "Schorl"
