## The only roll for both preview and build. Geometry draws resume on the
## original streams so thinning the wonders does not re-roll the timber.
extends RefCounted

const KEYS := ["red_jasper","blue_agate","honey_opal","plum_jasper"]
const LABELS := ["Red jasper","Blue agate","Honey opal","Plum jasper"]
const WONDERS := {"hidden_horizon":"Hidden horizon","spiral":"Endless year",
        "ancestor":"First spring","winter_sap":"Winter sap","stone_bloom":"Stone bloom"}
const HEARTS := ["quartz","amethyst","citrine"]
const FIRES := ["Red","Green","Blue","Violet"]
const WAVELENGTH := [636.0,533.0,471.0,426.0]
const ENABLE_QUARTZ := true
const ENABLE_AMETHYST := true
const ENABLE_CITRINE := true
const ENABLED := {"quartz":ENABLE_QUARTZ,"amethyst":ENABLE_AMETHYST,"citrine":ENABLE_CITRINE}

var rng := RandomNumberGenerator.new()
var wonder := RandomNumberGenerator.new()
var drift: Vector2
var habit: Vector3
var years: Vector4
var sign_x: float
var rind: int
var fossil: int
var damage: float
var grade: int
var silica: float
var percent := 0
var fire := -1
var layout: String
var feature := ""
var companion := ""
var companions: bool
var stamens: bool
var pebble := false
var badges := {}

func _init(sd: int, opts: Dictionary = {}) -> void:
    var integrity := clampi(int(opts.get("integ",100)),0,100)
    grade = 0 if integrity>=88 else (1 if integrity>=70 else (2 if integrity>=50 else 3))
    damage = [0.0,0.31,0.64,1.0][grade]
    rng.seed = sd
    var form := rng.randf()
    var hue := rng.randf()
    fossil = 0 if hue<0.39 else (1 if hue<0.62 else (2 if hue<0.86 else 3))
    drift = Vector2(rng.randf(),rng.randf())
    habit = Vector3(rng.randf_range(0.08,0.31),rng.randf_range(-1,1),rng.randf_range(-0.035,0.071))
    years = Vector4(rng.randf(),(0.5+rng.randi_range(0,15))/16.0,rng.randf_range(0.33,0.62),rng.randf_range(2.4,4.7))
    sign_x = -1.0 if rng.randf()<0.5 else 1.0
    var vein := RandomNumberGenerator.new()
    vein.seed = sd^0x4AFB153
    rind = vein.randi_range(0,2)
    var fire_roll := vein.randf()
    vein.seed = sd^0x3747
    var shape := vein.randf()
    vein.seed = sd^0x234567
    var gate := vein.randf()
    wonder.seed = sd^0x59454152
    var rarity := wonder.randf()
    companions = bool(opts.get("companions",true))
    stamens = companions and ENABLE_CITRINE and bool(opts.get("citrine",true))
    # No new roll can return Reunion. A caller restoring an archived record
    # may supply its actual badges. Loading a seed alone also remains safe.
    var saved: Dictionary = opts.get("astra_genes",{})
    if form<0.19:
        layout = "Round"
        if form<0.07 and rarity>=0.76:
            feature = "spiral"
        elif form>=0.07 and fire_roll>=0.23 and rarity<0.32 and shape>0.44:
            feature = "winter_sap"
    elif form<0.43:
        layout = "Bole"
        if drift.x<0.32 and rarity<0.22:
            feature = "hidden_horizon"
        elif drift.x>=0.32 and fire_roll>=0.23 and rarity<0.25 and gate>0.50:
            feature = "stone_bloom"
    elif form<0.61:
        layout = "Fork"
        if saved.has("reunion") and fire_roll>=0.23 and rarity<0.23:
            feature = "reunion"
    elif form<0.78:
        layout = "Twig" if shape>=0.70 else "Rift"
    elif form>=0.94 and form<0.959:
        layout = "Grove"
        feature = "ancestor"
    else:
        layout = "Geode"
        vein.seed = sd^0x90A7
        var gem := vein.randf()
        var guest := "quartz" if gem>=0.57 else ("amethyst" if gem>=0.21 else "citrine")
        if companions and ENABLED[guest] and opts.get(guest,true):
            companion = guest
    if feature.is_empty():
        if fire_roll<0.23 or layout=="Twig":
            vein.seed = sd^0xB44C
            percent = roundi(6.0+94.0*pow(vein.randf(),1.42))
            if layout=="Twig": percent = maxi(percent,roundi(35.0+50.0*gate))
            vein.seed = sd^0xF1AE
            var hue_roll := vein.randf()
            fire = 0 if hue_roll<0.25 else (1 if hue_roll<0.60 else (2 if hue_roll<0.85 else 3))
        vein.seed = sd^0x8EE
        pebble = layout in ["Round","Bole"] and vein.randf()<0.089
    vein.seed = sd^0x2e4acc3
    silica = clampf(vein.randf_range(0.26,0.92)+0.16*percent/100.0,0.0,1.0)
    if feature!="": badges[feature] = WONDERS.get(feature,"Reunion")
    if percent>0: badges.opal = "Opal fire %d%%" % percent
    if pebble: badges.pebble = "Ingrown pebble"
    if companion!="": badges[companion] = "With "+companion
    if fossil==1 or fossil==3: badges[KEYS[fossil]] = LABELS[fossil]
