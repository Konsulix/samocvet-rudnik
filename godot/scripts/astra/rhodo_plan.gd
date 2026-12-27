## Independent rolls for the paragenesis, outline and degree of staining.
## A new chip on a given rhomb must not reroll the rest of the find.
extends RefCounted

enum Form { RHOMB, LEDGE, FANGS, LACE, ROSE, WINGS }
enum Record { NONE, SNOW, PLUME, HEART }

var form := Form.RHOMB
var zoning := Record.NONE
var hand := 1.0
var grade := 0.0
var quartz := false
var site_seed := 0
var crystal_seed := 0
var vein_seed := 0
var shape_seed := 0

func _init(number: int) -> void:
    var r := RandomNumberGenerator.new()
    r.seed = number ^ 0x7551426d
    var vote := r.randi_range(0,99)
    if vote<27: form = Form.RHOMB
    elif vote<48: form = Form.LEDGE
    elif vote<67: form = Form.FANGS
    elif vote<84: form = Form.LACE
    elif vote<93: form = Form.ROSE
    else: form = Form.WINGS
    var record := r.randi_range(0,99)
    if form<=Form.FANGS:
        if record<21: zoning = Record.SNOW
        elif record<35 and form!=Form.FANGS: zoning = Record.PLUME
        elif record>=35 and record<55: zoning = Record.HEART
    r.seed = number ^ 0x726f646f
    hand = -1.0 if r.randf()<0.5 else 1.0
    grade = r.randf()
    crystal_seed = r.randi()
    site_seed = r.randi()
    shape_seed = r.randi()
    r.seed = number ^ 0x64565f43
    vein_seed = r.randi()
    quartz = r.randf()<0.68
