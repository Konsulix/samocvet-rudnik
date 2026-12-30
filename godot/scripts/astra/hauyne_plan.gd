## A roll fixes the independent streams. Adding a satellite to the vein
## cannot change the type of rock, optics, or the accessory mineral.
extends RefCounted

enum Form { VENT, SADDLE, VEIN, CHIMNEY, CALDERA, RAIN, HOPPER, FREE }
enum Heart { BLUE, ZONED, PHANTOM }
enum Guest { NONE, SANIDINE, MICA }

const FORMS := ["Vent","Saddle","Fault","Chimney","Caldera","Vent","Hopper","Floater"]
const AURAS := [Color("334f89"),Color("236684"),Color("4a6093")]

const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const ENABLE_COMPANIONS := false

var share: Dictionary
const COAT_CHANCE := 0.12
var film := false
var iris := false
var sprout := false
var broad := false
var form := Form.VENT
var heart := Heart.BLUE
var guest := Guest.NONE
var eroded := false
var overgrown := false
var palette: int
var hand: float
var opacity: float
var color_shift: float
var purity: float
var cut: float
var scale: Vector3
var axes: Basis
var cleft := Vector2.ZERO

func _init(sd: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x58ab13
    var composition := rng.randf()
    if composition<0.024:
        form = Form.RAIN
    elif composition<0.12:
        # Ordinary vent, in the old broad-face pose.
        broad = true
    elif composition<0.32:
        form = Form.SADDLE
    elif composition<0.55:
        form = Form.VEIN
    elif composition<0.68:
        form = Form.CHIMNEY
    elif composition<0.76:
        form = Form.CALDERA
    form = Atypical.choose(composition,0.793,0.069,[Form.HOPPER],form) as Form
    if not broad and form!=Form.RAIN and form!=Form.HOPPER and Floater.occurs(sd,0.058):
        form = Form.FREE
    var rock := rng.randf()
    palette = 0 if rock<0.42 else (1 if rock<0.76 else 2)
    var inclusion := rng.randf()
    if not broad and form not in [Form.RAIN,Form.HOPPER]:
        if inclusion<0.19:
            heart = Heart.ZONED
        elif inclusion<0.33:
            heart = Heart.PHANTOM
        eroded = rng.randf()<0.22 and form!=Form.FREE
    if not broad and form!=Form.RAIN:
        var effect := RandomNumberGenerator.new()
        effect.seed = sd ^ 0x379ccc
        iris = form!=Form.HOPPER and heart!=Heart.PHANTOM and effect.randf()<0.135
        # Same first draw as Rainbow.coat. Only the exact percentage
        # needs the finished face areas.
        effect.seed = sd ^ 0x7f491ad
        film = not iris and effect.randf()<COAT_CHANCE
    var accessory := rng.randf()
    if ENABLE_COMPANIONS and form!=Form.FREE and accessory<0.34:
        guest = Guest.SANIDINE
    elif ENABLE_COMPANIONS and form!=Form.FREE and accessory<0.62:
        guest = Guest.MICA
    hand = -1.0 if rng.randf()<0.5 else 1.0
    opacity = rng.randf_range(0.76,1.32)
    color_shift = rng.randf_range(-0.33,0.46)
    purity = 0.21+0.78*pow(rng.randf(),1.42)
    cut = rng.randf_range(1.015,1.265)
    var pitch := rng.randf_range(0.08,0.32)
    var yaw := rng.randf_range(-0.26,0.26)
    var roll := rng.randf_range(0.06,0.35)*hand
    match form:
        Form.FREE:
            share = {kind="none",open=0.0}
            return
        Form.HOPPER:
            scale = Vector3(1.0,0.47,0.76)
        Form.VENT:
            scale = Vector3(0.91,0.47,0.67) if broad else Vector3(0.995,0.48,0.74)
        Form.SADDLE:
            scale = Vector3(0.83,0.47,0.62)
            roll *= -1.1
        Form.VEIN:
            scale = Vector3(1.16,0.45,0.62)
            roll = rng.randf_range(0.30,0.70)*hand
            pitch = rng.randf_range(0.33,0.55)
            cleft = Vector2(0.21,0.32*hand)
        Form.CHIMNEY:
            scale = Vector3(0.51,0.97,0.58)
            pitch = rng.randf_range(-0.06,0.16)
            roll = rng.randf_range(0.16,0.46)*hand
        Form.CALDERA:
            scale = Vector3(1.05,0.66,0.86)
            pitch = rng.randf_range(0.57,0.85)
            roll = rng.randf_range(0.16,0.44)*hand
            cleft = Vector2(0.47,0.0)
        Form.RAIN:
            scale = Vector3(0.96,0.43,0.64)
    scale *= Vector3(rng.randf_range(0.92,1.1),rng.randf_range(0.81,1.21),rng.randf_range(0.91,1.15))
    # Mean exposed vertical columns on the first 200 finds. The same
    # footprint test is used below by the planting survey.
    share = RockShare.roll(sd ^ 0x2fee84,Vector3(0.22,0.30,0.38))
    if share.kind=="wide" and not broad and form in [Form.VENT,Form.SADDLE,Form.VEIN,Form.CALDERA]:
        var young := RandomNumberGenerator.new()
        young.seed = sd ^ 0xaefd5b
        var pulse := young.randf()
        # About 5% of all finds, as in the other species (a common gene).
        sprout = pulse>=0.745 and pulse<0.935
    if share.kind=="wide":
        scale *= Vector3(1.24,1.0,1.23)
        # A vent or a saddle otherwise hides the entire near shelf behind
        # its lead grain. Leave room for the stems at the front of the card.
        if sprout and form in [Form.VENT,Form.SADDLE]:
            scale *= Vector3(1.10,1.0,1.26)
    elif share.kind=="compact":
        scale *= Vector3(0.883,1.0,0.87)
    axes = Basis.from_euler(Vector3(pitch,yaw,roll))
    if form in [Form.VENT,Form.SADDLE,Form.CHIMNEY] and not broad:
        overgrown = rng.randf()<0.28


func badges() -> Dictionary:
    var out := {}
    if form==Form.HOPPER: out[Atypical.KEY] = Atypical.LABEL
    if form==Form.FREE: out.floater = "Floater"
    if form==Form.RAIN: out.hauyne_rain = "Upward rain"
    if heart==Heart.ZONED: out.zoned = "Zoned"
    if heart==Heart.PHANTOM: out.phantom = "Phantom"
    if iris: out[Iris.KEY] = Iris.LABEL
    if film: out.irid = "Rainbow film"
    if overgrown: out.druzy = "Druzy"
    if sprout: out.sprout = "Living druse"
    if guest==Guest.SANIDINE: out.hauyne_sanidine = "Sanidine"
    if guest==Guest.MICA: out.hauyne_mica = "Phlogopite"
    return out
