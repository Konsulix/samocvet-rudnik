## Native copper, Copper Mountain. The inexpensive part of a find is the
## single source of truth for both the catalogue and the 3-D composition.
extends RefCounted

const TITLE := "Native Copper"
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

const ENABLE_CUPRITE := true
const ENABLE_CALCITE := true
const ENABLE_QUARTZ := true
const DEPOSITS := {
    "limonite":{"chance":0.133,"tint":Vector3(0.76,0.67,0.67),"density":1.02,"height":1.2},
    "druzy":{"chance":0.124,"scale":1.23,"density":0.26,"slope":-0.38,"front":0.10,
        "reach":Vector3(0.47,0.19,0.34),"spacing":0.56,
        "tint":Vector3(1.97,1.92,1.75),"bounce":0.36},
    "silver":{"chance":0.13,"scale":0.99,"clusters":3,"shine":0.97,"bounce":0.29}
}
enum Habit { TREE, WIRE, LEAF, OCTAHEDRA, SPINEL, FRAME, FOLIO, LOOP, PEBBLE }
const LAYOUT := ["tree","wire","sheet","octahedra","spinel","skeleton","folio","mobius","float"]
const PALETTES := {"":"Copper","lake_verdigris":"Lake verdigris","oxblood_copper":"Oxblood copper"}
const NAMES := {
    "cu_bookends":"Bookend pair", "nativecu_mobius":"Mistress' loop",
    "living_tide":"Living tide", "nativecu_forge":"Forge pulse",
    "malachite_mirage":"Malachite mirage",
    "cuprite":"Cuprite", "calcite":"Calcite", "quartz":"Quartz",
    "silver":"Silver", "druzy":"Druzy coat", "zoned":"Zoned",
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
        Habit.FOLIO: form = "cu_bookends"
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
    var variety := "lake_verdigris" if oxide<0.216 else ("oxblood_copper" if oxide<0.339 else "")
    var magic := ""
    var incident := rng.randf()
    var mirror := habit==Habit.FOLIO or window
    if incident<0.161 and variety.is_empty():
        magic = "living_tide"
    elif incident>=0.161 and incident<0.36 and habit in [Habit.TREE,Habit.WIRE,Habit.FRAME,Habit.LOOP]:
        magic = "nativecu_forge"
    elif incident>=0.36 and incident<0.619 and mirror:
        magic = "malachite_mirage"
    var film := 0.0
    if rng.randf()<0.229 and magic!="malachite_mirage" and magic!="living_tide":
        film = 1.0 if rng.randf()<0.047 else rng.randi_range(8,63)*0.01
    # Preserve the old five-slot gate for late growth, even if a colour
    # no longer has a chip or the companion below is thinned out.
    var full := form!="" and variety!="" and magic!="" and guest!="" and film>0.0
    if guest!="":
        rng.seed = sd ^ 0x7d90ef13
        if rng.randf()>=0.74: guest=""
    var badges := {}
    for key: String in [form,magic,guest]:
        if not key.is_empty(): badges[key]=NAMES[key]
    if film>0.0: badges["zoned"]=NAMES.zoned
    var late := ""
    if not loose and not full:
        rng.seed = sd ^ 0x3ae3dc6f
        var options := Inclusions.draw(rng,DEPOSITS,0.0,Vector3.ZERO,false)
        if not options.is_empty():
            late = options.front()
            if late!="limonite": badges[late] = NAMES[late]
    return {habit=habit,window=window,form=form,palette=palette,guest=guest,
        variety=variety,magic=magic,late=late,film=film,badges=badges}

static func genes(seed_v: int) -> Dictionary:
    return _roll(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    if Floater.occurs(seed_v,0.133): return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x6442ec9,Vector3(0.475,0.611,0.719))

const Ore := preload("res://scripts/astra/nativecu_ore.gd")
const Growth := preload("res://scripts/astra/nativecu_growth.gd")
const Cut := preload("res://scripts/astra/nativecu_cut.gd")
const Leaf := preload("res://scripts/astra/nativecu_leaf.gd")
const Bed := preload("res://scripts/astra/nativecu_bed.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Sites := preload("res://scripts/astra/nativecu_sites.gd")
const Guest := preload("res://scripts/astra/nativecu_guest.gd")
const Deposit := preload("res://scripts/astra/nativecu_deposit.gd")

static func build(seed_v: int,opts := {}) -> Node3D:
    if Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    var integ := clampi(int(opts.get("integ",100)),0,100)
    var pick := _roll(seed_v)
    var habit: int = pick.habit
    var share := rock_share(seed_v)
    var root := Node3D.new()
    root.name=TITLE
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.51)
    root.set_meta("rock_share",share)
    root.set_meta("composition","window" if pick.window else LAYOUT[habit])
    root.set_meta("glow",[Color("503543"),Color("28494e"),Color("4a394a")][pick.palette])
    var bed: Bed
    if habit!=Habit.PEBBLE:
        var margin := 0.0
        if habit in [Habit.FRAME,Habit.SPINEL,Habit.OCTAHEDRA]:
            margin=0.242 if share.kind=="compact" else (0.117 if share.kind=="medium" else 0.042)
        if habit in [Habit.FOLIO,Habit.LEAF] and share.kind=="compact": margin=0.094
        bed=Bed.new(seed_v,share,pick.palette,habit==Habit.FOLIO,habit==Habit.LEAF,integ,margin)
    var metal := Ore.new(seed_v)
    var growth := Growth.new(seed_v,metal,bed,bed==null)
    match habit:
        Habit.TREE: growth.tree()
        Habit.WIRE: growth.wire()
        Habit.SPINEL, Habit.OCTAHEDRA: growth.crystals(habit==Habit.SPINEL)
        Habit.FRAME: growth.skeleton()
        Habit.FOLIO: Cut.new(seed_v,metal).pair(growth)
        Habit.PEBBLE: Cut.new(seed_v,metal).nugget(pick.window)
        Habit.LEAF: Leaf.new(seed_v,growth).sheets()
        Habit.LOOP: Leaf.new(seed_v,growth).loop()
    if bed: growth.seam()
    metal.wear(integ,growth.hand,bed==null)
    var sites := Sites.new(seed_v,bed,metal)
    var guest := Guest.new(seed_v,sites,pick.guest,growth.hand)
    var layer := Deposit.new(seed_v,sites,pick.late,DEPOSITS,growth.hand)
    if integ<88:
        var rub := sites.mark(metal.focus.lerp(metal.tip,0.22),sites.ore)
        if not rub.is_empty(): metal.abrasion=rub[0]
        sites.used.clear()
    var marks := sites.labels(pick,guest.pin,layer.pin)
    var rock := bed.rock.positions if bed else PackedVector3Array()
    var field := Field.new(metal.positions,rock,guest.gems.positions+layer.grains.positions)
    if bed:
        sites.life(root,guest.gems,layer.grains)
        bed.finish(root,field,DEPOSITS.limonite if pick.late=="limonite" else {})
    else:
        Floater.publish(root)
        Survey.publish(root,metal.positions,[])
    var drop: Vector3 = marks.zoned[0][0] if marks.has("zoned") else metal.focus
    metal.upload(root,field,pick,drop,integ)
    if guest.piece: guest.piece.finish(root,NAMES[pick.guest])
    layer.finish(root)
    # The card divides volume by span cubed. Keep the unstruck metal
    # in the scale reference so compressing a tip cannot enlarge the find.
    var bounds := metal.intact
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.transform*part.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    # Sum the signed tetrahedra within each separate closed batch.
    # Express the accessory volume as copper before the card applies
    # its common density and size calibration for the nugget category.
    var host := bed.rock.volume() if bed else 0.0
    var accessory_density: float = {"cuprite":6.1,"calcite":2.71,"quartz":2.65}.get(pick.guest,0.0)
    var mineral := metal.volume()+guest.gems.volume()*accessory_density/8.9
    mineral+=layer.grains.volume()*(10.49 if pick.late=="silver" else 2.65)/8.9
    root.set_meta("mass",{rock=host,min=mineral,span=bounds.get_longest_axis_size(),units=host*2.7+mineral*8.9})
    root.set_meta("palette",pick.variety if pick.variety!="" else "copper")
    root.set_meta("astra_palette",PALETTES[pick.variety])
    root.set_meta("astra_genes",pick.badges)
    root.set_meta("grown",marks)
    var prices := {}
    for key: String in pick.badges:
        if key in ["cu_bookends","nativecu_mobius","nativecu_forge"]: prices[key]=0.8
    root.set_meta("astra_points",prices)
    root.set_meta("astra_prices",prices)
    return root

# A piece for other species. Its longest dimension is size and the foot
# of the first wire is the origin. No rock, life, card or price metadata.
static func companion_piece(seed_v: int,size: float) -> Node3D:
    var root := Node3D.new()
    root.name="Copper sprig"
    var bud := Ore.new(seed_v)
    Growth.new(seed_v,bud,null,true).tree()
    var bounds := AABB(Vector3.ZERO,Vector3.ZERO)
    for p in bud.positions: bounds=bounds.expand(p)
    var scale_v := size/maxf(bounds.get_longest_axis_size(),0.001)
    var field := Field.new(bud.positions,PackedVector3Array(),PackedVector3Array())
    bud.upload(root,field,{magic="",variety="",film=0.0},Vector3.ZERO,100)
    root.get_child(0).scale=Vector3.ONE*scale_v
    root.set_meta("companion_faces",bud.positions)
    return root
