## Native copper, Copper Mountain. The inexpensive part of a find is the
## single source of truth for both the catalogue and the 3-D composition.
extends RefCounted

const TITLE := "Native Copper"
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

const ENABLE_CUPRITE := true
const ENABLE_CALCITE := true
const ENABLE_QUARTZ := true
const DEPOSITS := {
    "limonite":{"chance":0.133,"tint":Vector3(1.13,0.84,0.61),"density":1.12,"height":1.2},
    "druzy":{"chance":0.124,"scale":1.47,"density":0.34,"slope":-0.32,"front":0.10,
        "tint":Vector3(0.94,1.12,1.23),"bounce":0.21},
    "silver":{"chance":0.13,"scale":0.99,"clusters":3,"shine":0.97,"bounce":0.29}
}
enum Habit { TREE, WIRE, LEAF, OCTAHEDRA, SPINEL, FRAME, FOLIO, LOOP, PEBBLE }
const LAYOUT := ["tree","wire","sheet","octahedra","spinel","skeleton","folio","mobius","float"]
const NAMES := {
    "nativecu_folio":"Keweenaw folio", "nativecu_mobius":"Mistress' loop",
    "nativecu_bloom":"Lake verdigris", "nativecu_liver":"Copper liver",
    "nativecu_tide":"Tide of ages", "nativecu_forge":"Forge pulse",
    "nativecu_mirage":"Malachite mirage",
    "cuprite":"Cuprite", "calcite":"Calcite", "quartz":"Quartz",
    "silver":"Silver", "druzy":"Druzy coat", "limonite":"Limonite stains",
    "floater":"Floater", "twin":"Twin", Atypical.KEY:Atypical.LABEL,
}

static func _roll(sd: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = (sd*7919) ^ 0x3e1804fd
    var u := rng.randf()
    var habit: int
    if Floater.occurs(sd,0.133): habit = Habit.PEBBLE
    elif u<0.279: habit = Habit.TREE
    elif u<0.416: habit = Habit.WIRE
    elif u<0.581: habit = Habit.LEAF
    elif u<0.674: habit = Habit.OCTAHEDRA
    elif u<0.753: habit = Habit.SPINEL
    elif u<0.852: habit = Habit.FOLIO
    else: habit = Atypical.choose(u,0.852,0.075,[Habit.FRAME],Habit.LOOP)
    var form := ""
    match habit:
        Habit.PEBBLE: form = "floater"
        Habit.FRAME: form = Atypical.KEY
        Habit.SPINEL: form = "twin"
        Habit.FOLIO: form = "nativecu_folio"
        Habit.LOOP: form = "nativecu_mobius"
    var loose := habit==Habit.PEBBLE
    var window := loose and rng.randf()<0.71
    var palette := rng.randi_range(0,2)

    # Disable a companion without transferring its probability to another.
    rng.seed = sd ^ 0x00c5a1c7
    var guest := ""
    var guest_roll := rng.randf()
    if not loose:
        if guest_roll<0.244:
            if ENABLE_CUPRITE: guest="cuprite"
        elif guest_roll<0.404:
            if ENABLE_CALCITE: guest="calcite"
        elif guest_roll<0.517 and ENABLE_QUARTZ:
            guest="quartz"

    rng.seed = sd ^ 0x1ba9cfa7
    var oxide := rng.randf()
    var variety := "nativecu_bloom" if oxide<0.216 else ("nativecu_liver" if oxide<0.339 else "")
    var magic := ""
    var incident := rng.randf()
    var broad := habit in [Habit.FOLIO,Habit.SPINEL,Habit.LEAF,Habit.OCTAHEDRA] or window
    if incident<0.161 and variety.is_empty():
        magic = "nativecu_tide"
    elif incident>=0.161 and incident<0.36 and habit in [Habit.TREE,Habit.WIRE,Habit.FRAME,Habit.LOOP]:
        magic = "nativecu_forge"
    elif incident>=0.36 and incident<0.576 and broad:
        magic = "nativecu_mirage"
    var film := 0.0
    if rng.randf()<0.229 and magic!="nativecu_mirage" and magic!="nativecu_tide":
        film = 1.0 if rng.randf()<0.047 else rng.randi_range(8,63)*0.01
    var badges := {}
    for key: String in [form,variety,magic,guest]:
        if not key.is_empty(): badges[key]=NAMES[key]
    if film>0.0:
        var rainbow := Rainbow.new()
        rainbow.area = film
        badges.irid = rainbow.label()
    var late := ""
    if not loose and badges.size()<5:
        rng.seed = sd ^ 0x3ae3dc6f
        var options := Inclusions.draw(rng,DEPOSITS,0.0,Vector3.ZERO,false)
        if not options.is_empty():
            late = options.front()
            badges[late] = NAMES[late]
    return {habit=habit,window=window,form=form,palette=palette,guest=guest,
        variety=variety,magic=magic,late=late,film=film,badges=badges}

static func genes(seed_v: int) -> Dictionary:
    return _roll(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.133): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x6442ec9,Vector3(0.34,0.54,0.7))
