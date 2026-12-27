## All visible selections come from this cheap plan. Condition never
## changes the layout, previous growth, or distribution of companions.
extends RefCounted

const Atypical = preload("res://scripts/astra/common/atypical.gd")
const Floater = preload("res://scripts/astra/common/floater.gd")
const Share = preload("res://scripts/astra/common/rock_share.gd")
const Dendrite = preload("res://scripts/astra/common/dendrite.gd")
const Iris = preload("res://scripts/astra/common/iris_veil.gd")
enum Form { RHOMB, LEDGE, FANGS, LACE, ROSE, WINGS, SADDLE, FREE }
enum Record { NONE, ZONED, DENDRITE, PHANTOM, IRIS }
const LAYOUT := ["Grand rhomb","High vein","Dogtooth","Rose lace","Stone rose",
        "Glass wings",Atypical.LABEL,"Floater"]
const KEYS := ["","","","rhodo_lace","rhodo_rose","rhodo_wings",Atypical.KEY,"floater"]
const TRACE := ["","zoned",Dendrite.KEY,"phantom",Iris.KEY]
const NAMES := ["","Zoned",Dendrite.LABEL,"Phantom",Iris.LABEL]

var form := Form.RHOMB
var zoning := Record.NONE
var hand := 1.0
var grade := 0.0
var quartz := false
var site_seed := 0
var crystal_seed := 0
var vein_seed := 0
var shape_seed := 0
var share: Dictionary
var badges := {}
var palette: String

func _init(number: int) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = number ^ 0x7551426d
    var vote := r.randi_range(0,99)
    var record := r.randi_range(0,99)
    if vote<27: form = Form.RHOMB
    elif vote<48: form = Form.LEDGE
    elif vote<67: form = Form.FANGS
    elif vote<74: form = Atypical.choose(vote*0.01,0.67,0.07,[Form.SADDLE],Form.RHOMB) as Form
    elif vote<83: form = Form.LACE
    elif vote<91: form = Form.ROSE
    elif vote==95 or vote==96: form = Form.WINGS
    else: form = r.randi_range(Form.RHOMB,Form.FANGS) as Form
    share = Share.roll(number ^ 0x364b8529,Vector3(0.40,0.49,0.60))
    if form<=Form.FANGS and Floater.occurs(number,0.079):
        form = Form.FREE
        share = {kind="none",open=0.0}
    if KEYS[form]!="": badges[KEYS[form]] = LAYOUT[form]
    if form<=Form.FANGS or form==Form.FREE:
        if record<17: zoning = Record.ZONED
        elif record>=21 and record<35 and form!=Form.FANGS: zoning = Record.DENDRITE
        elif record>=35 and record<55: zoning = Record.PHANTOM
        elif record>=58 and record<70 and form!=Form.FANGS: zoning = Record.IRIS
    if zoning!=Record.NONE: badges[TRACE[zoning]]=NAMES[zoning]
    r.seed = number ^ 0x726f646f
    hand = -1.0 if r.randf()<0.5 else 1.0
    grade = r.randf()
    palette = "rose" if grade<0.31 else ("raspberry" if grade<0.72 else "cherry")
    crystal_seed = r.randi()
    site_seed = r.randi()
    shape_seed = r.randi()
    r.seed = number ^ 0x64565f43
    vein_seed = r.randi()
    quartz = form!=Form.FREE and r.randf()<0.185
    if quartz: badges["rhodo_quartz"] = "Quartz"
    # Thin-film colour competes with the full-spectrum internal veil.
    r.seed = number ^ 0x7f491ad
    if form not in [Form.LACE,Form.WINGS,Form.ROSE] and zoning!=Record.IRIS and r.randf()<0.159:
        badges["irid"] = "Rainbow film"
    r.seed = number ^ 0x4ea2775d
    var late := r.randf()
    if form<=Form.FANGS and share.kind=="wide" and not quartz and (late<0.15 or late>=0.964):
        badges["sprout"] = "Living druse"
    elif (form<=Form.FANGS or form==Form.FREE) and late>=0.15 and late<0.301:
        badges["druzy"] = "Druzy"

static func damage(condition: int) -> int:
    if condition>=88: return 0
    if condition>=70: return 1
    if condition>=50: return 2
    return 3
