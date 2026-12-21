## Shared deposits in the order they form. The late quartz and native
## silver occupy surface area before anything can take root there.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Cluster := preload("res://scripts/astra/emerald_cluster.gd")
const Sites := preload("res://scripts/astra/emerald_sites.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Tufts := Recipe.Tufts

const SUGAR := {"scale":1.12,"density":-0.037,"slope":-0.033,"front":0.04,
        "tint":Vector3(0.78,1.0,0.89),"bounce":0.51}
const METAL := {"scale":0.86,"clusters":3,"shine":0.83,"bounce":0.47}
const FIBRE := {"forms":[Tufts.Form.FAN,Tufts.Form.NEEDLES,Tufts.Form.PUFF],
        "tones":[Tufts.Tone.GOLD,Tufts.Tone.WHITE,Tufts.Tone.RUST,Tufts.Tone.DARK],
        "radius":0.203,"count":3}

static func coat(root: Node3D,group: Cluster,sites: Sites,grown: Dictionary) -> Batch:
    var plan := group.plan
    var bed := group.bed
    var grains := Batch.new()
    var centres := PackedVector4Array()
    var surfaces: Array[Facets]=[]
    var key := plan.deposit
    if key=="limonite":
        var base := group.bodies[1 if plan.form==Recipe.Form.SCEPTER else 0]
        grown[key]=[base.pin(Vector3.DOWN*(base.half*0.57))]
    if key not in ["druzy","silver"]: return grains
    for gem in group.bodies:
        var c := gem.center
        centres.append(Vector4(c.x,c.y,c.z,gem.radius))
        surfaces.append(gem.coat)
    var pin := []
    if key=="druzy":
        var heart: String=Recipe.INTERIOR[plan.heart]
        var windows := {}
        if heart!="": windows[heart]=grown[heart][0][0]
        var dust := Druzy.new(plan.sd,grains,surfaces,windows,SUGAR,sites.occupied,sites.visible)
        if dust.durable<35 or dust.pin.is_empty():
            # A sloping prism can lose every upward face in a single blow.
            # Survey the old lateral faces too, protecting the same window.
            var low := SUGAR.duplicate()
            low.slope=-0.76
            low.front=0.075
            var spare := Batch.new()
            var flank := Druzy.new(plan.sd,spare,surfaces,windows,low,sites.occupied,sites.visible)
            if not flank.pin.is_empty() and (dust.pin.is_empty() or flank.durable>dust.durable):
                grains=spare
                dust=flank
        pin=dust.pin
    else:
        var ore := Silver.new(plan.sd,grains,METAL,bed.slab,bed.frame,bed.span.y,bed.slope,
                bed.phase,sites.occupied,sites.visible)
        pin=ore.pin
    var mat := Grains.material(centres,Vector3(0.047,0.43,0.18),SUGAR,METAL)
    Grains.finish(root,grains,mat)
    grown[key]=[pin]
    return grains

static func fibres(root: Node3D,group: Cluster,grown: Dictionary) -> void:
    if group.plan.deposit!=Tufts.KEY: return
    var tuft := Tufts.new()
    var bed := group.bed
    var pin := tuft.grow(root,group.plan.sd,FIBRE,bed.pin,bed.shadow)
    tuft.finish(root)
    grown[Tufts.KEY]=[pin]

static func late(root: Node3D,plan: Recipe,grown: Dictionary,make_body: Callable) -> void:
    var width: float=root.get_meta("mass").span
    match plan.deposit:
        "sprout":
            var pin := Outcrop.Sprout.grow(root,plan.sd,make_body,0.154,Color("79edbb"))
            grown.sprout=[pin]
        "coral":
            var pin := Outcrop.Coral.new().grow(root,plan.sd,0.215,Color("d56850"),3)
            grown.coral=[pin]
        "bubbles":
            grown.bubbles=Outcrop.Bubbles.place(root,plan.sd,width)
