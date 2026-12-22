## Azurite of Copper Mountain. The roll is pure, including the two
## collector forms. Condition only cuts away material after the roll.
extends RefCounted

const TITLE := "Azurite"
const INCLUDE_MALACHITE := true
const Blades := preload("res://scripts/astra/azurite_blades.gd")
const Clusters := preload("res://scripts/astra/azurite_clusters.gd")
const Malachite := preload("res://scripts/astra/azurite_malachite.gd")
const Spring := preload("res://scripts/astra/azurite_spring.gd")
const Sites := preload("res://scripts/astra/azurite_sites.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")

enum Habit { LODE, SHEAF, BOOKS, ROSES, POCKET, FORK, SUN, SPINDLE }
const HABITS := ["lode","sheaf","books","rosettes","pocket","fork","sun","spindle"]
const SHARED := {
    "limonite":{"chance":0.144,"tint":Vector3(0.82,0.75,0.61),"density":0.88,"height":1.12},
    "druzy":{"chance":0.149,"scale":1.0,"density":-0.066,"slope":-0.14,"front":0.10,
        "tint":Vector3(0.89,1.14,1.51),"bounce":0.34}
}

static func rock_share(seed_v: int) -> Dictionary:
    return RockShare.roll(seed_v ^ 0x41c05b3,Vector3(0.34,0.52,0.64))

static func habit(seed_v: int) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x67a184e
    var u := rng.randf()
    if u<0.223: return Habit.LODE
    if u<0.395: return Habit.SHEAF
    if u<0.535: return Habit.BOOKS
    if u<0.692: return Habit.ROSES
    if u<0.795: return Habit.POCKET
    if u<0.94: return Atypical.choose(u,0.795,0.065,[Habit.FORK],Habit.SUN)
    return Habit.SPINDLE

# One key on the pair, exactly the companion species id used by Awards.
# "irid" gets its measured percentage only once we know the face areas.
static func genes(seed_v: int) -> Dictionary:
    return _roll(seed_v).genes

# Thin existing finds on separate streams. Unchanged features still use
# the original draw order and five-slot cutoff, including retired slots.
static func _keep(stream: int, chance: float) -> bool:
    var rng := RandomNumberGenerator.new()
    rng.seed=stream
    return rng.randf()<chance

static func _roll(seed_v: int) -> Dictionary:
    var out := {}
    var form := habit(seed_v)
    match form:
        Habit.SUN: out["azurite_sun"]="Azurite sun"
        Habit.SPINDLE: out["azurite_spindle"]="Mistress' spindle"
        Habit.FORK: out[Atypical.KEY]=Atypical.LABEL
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x72aef65
    var ink := rng.randf()
    var palette := "azurite_ink" if ink<0.144 else ("azurite_petrol" if ink<0.285 else "azurite")
    var pair := rng.randf()<0.302
    var weave := rng.randf()
    var hour := rng.randf()<0.154
    var slots := out.size()+int(ink<0.285)+int(pair)+int(hour and form!=Habit.SUN)
    if weave<0.188 and form in [Habit.LODE,Habit.SHEAF,Habit.BOOKS,Habit.FORK]: slots+=1
    if INCLUDE_MALACHITE and pair and _keep(seed_v ^ 0x527c94,0.48):
        out["malachite"]="Malachite"
    if hour and form!=Habit.SUN and _keep(seed_v ^ 0x1465b3,0.58):
        out["hidden_horizon"]="Hidden horizon"
    if slots<5 and rng.randf()<0.119:
        out["azurite_spring"]="Indigo spring"
        slots+=1
    if slots<5 and rng.randf()<0.167:
        out["irid"]="Rainbow film"
        slots+=1
    if slots<5 and not hour and rng.randf()<0.18:
        out["zoned"]="Zoned"
        slots+=1
    var limonite := false
    rng.seed = seed_v ^ 0x312f56
    for key in Inclusions.draw(rng,SHARED,0.0,Vector3.ZERO,false):
        if slots>=5: break
        if key=="limonite": limonite=true
        elif not form in [Habit.SUN,Habit.ROSES,Habit.SPINDLE]:
            out[key]="Druzy coat"
            slots+=1
    return {genes=out,palette=palette,limonite=limonite}

# Local +Y is the host normal. The lower ends cross y=0, so that a guest
# placed on a measured slot has a buried heel, even on a sloping host.
static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name = TITLE
    var stream := RandomNumberGenerator.new()
    stream.seed = seed_v ^ 0x594e73e
    var pack := Blades.new(seed_v,{},100)
    var sign_x := -1.0 if stream.randf()<0.5 else 1.0
    var radius := maxf(size,0.001)
    var leaders := stream.randi_range(5,9)
    var spread := stream.randf_range(0.25,0.64)
    var turn_v := stream.randf_range(-PI,PI)
    var cant := stream.randf_range(-0.15,0.29)
    for i in leaders:
        var a := i*2.39+turn_v
        var t := float(i)/float(leaders-1)
        var offset := Vector3(cos(a)*sign_x,0.0,sin(a))*sqrt(t)
        var start := offset*0.39-Vector3.UP*0.16
        var lean := offset*spread+Vector3(sign_x*cant*(1.0-t),1.0,-0.076)
        var frame := Basis(Quaternion(Vector3.UP,lean.normalized()))*Basis(Vector3.UP,stream.randf_range(-0.74,0.74))
        var h := (1.53-0.97*sqrt(t))*stream.randf_range(0.78,1.15)
        var w := (0.289-0.158*t)*stream.randf_range(0.82,1.13)
        pack.tablet(start*radius,frame,h*radius,w*radius,w*radius*stream.randf_range(0.34,0.64))
    for i in 31:
        var dir := Vector2.from_angle(stream.randf_range(-PI,PI))*stream.randf_range(0.28,0.63)
        var base := Vector3(dir.x,-0.089,dir.y)*radius
        var turn := Basis.from_euler(Vector3(dir.y,stream.randf_range(-PI,PI),-dir.x))
        var w := radius*stream.randf_range(0.044,0.119)
        pack.grain(base,turn,radius*stream.randf_range(0.15,0.45),w,w*stream.randf_range(0.37,0.79))
    var mat := pack.material(Vector3.UP,{}, {})
    mat.set_shader_parameter("unit_size",radius)
    pack.mesh.finish(root,TITLE,mat,"crystal")
    root.set_meta("companion_faces",pack.mesh.positions)
    return root

var gems: Blades
var group: Clusters
var labels: Dictionary
var grown := {}
var sites: Sites

static func build(seed_v: int, opts := {}) -> Node3D:
    return new()._make(seed_v,clampi(int(opts.get("integ",100)),0,100))

func _make(sd: int, integrity: int) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    var roll := _roll(sd)
    labels=roll.genes
    var share := rock_share(sd)
    if Survey.prefetch.is_valid(): Survey.prefetch.call(sd)
    gems=Blades.new(sd,labels,integrity,roll.palette)
    group=Clusters.new(sd,HABITS[habit(sd)],share,gems)
    var bed := group.bed
    var oxide: Dictionary = SHARED.limonite if roll.limonite else {}
    group.velvet(sd)
    sites=Sites.new(bed,gems.mesh)
    if labels.has("malachite"):
        var green := Malachite.new(sd,sites,group.shape=="sun",gems.cut)
        sites.include(green.mesh)
        var seat := sites.deposit_pin(green.mesh,green.focus)
        if not seat.is_empty(): grown["malachite"]=[seat]
        green.finish(root)
    if labels.has("irid"):
        _coat(sd)
        labels["irid"]=gems.film.label()
    for key: String in labels:
        if key in ["azurite_spring","druzy","malachite"]: continue
        var pin := sites.badge(0,gems.bodies[-1].end,key,grown,gems.film.area>0.999)
        if not pin.is_empty(): grown[key]=[pin]
    if labels.has("druzy"): _druzy(root,sd)
    var mat := gems.material(group.frame.y,labels,oxide)
    if grown.has("hidden_horizon"):
        mat.set_shader_parameter("blue_hour",true)
        mat.set_shader_parameter("horizon",grown.hidden_horizon[0][0])
    if labels.has("azurite_spring"):
        var vein := Spring.new(sd,sites)
        if not vein.pin.is_empty(): grown["azurite_spring"]=[vein.pin]
        bed.spring=vein.chart
    bed.finish(root,oxide)
    gems.mesh.finish(root,TITLE,mat,"crystal")
    gems.mesh.set_mass(root,bed.mesh,0.78,3.8)
    var bounds := gems.intact_bounds
    for point in bed.mesh.positions: bounds=bounds.expand(point)
    var mass: Dictionary = root.get_meta("mass")
    mass.span=bounds.get_longest_axis_size()
    sites.publish(root,sd,gems.bodies[-1].end)
    root.set_meta("composition",group.shape)
    root.set_meta("rock_share",share)
    root.set_meta("irid_area",gems.film.area)
    root.set_meta("astra_genes",labels)
    root.set_meta("grown",grown)
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.36 if group.shape=="sun" else 0.59)
    root.set_meta("palette",roll.palette)
    root.set_meta("limonite",roll.limonite)
    root.set_meta("glow",Color("194653") if roll.palette=="azurite_petrol" else Color("273863"))
    return root

func _coat(sd: int) -> void:
    # The common module measures full growth faces. Late grains do
    # not carry a film. A coating hidden within an intergrowth can
    # instead nucleate on a different set of faces of the same stone.
    var before := Batch.new()
    var end := gems.bodies[-1].end
    before.positions=gems.mesh.positions.slice(0,end)
    before.normals=gems.mesh.normals.slice(0,end)
    before.coords=gems.mesh.coords.slice(0,end)
    before.tints=gems.mesh.tints.slice(0,end)
    # A sun's exposed lamellae are much narrower than a tablet face.
    # A few long glints suffice, with the remaining rays still blue.
    var target := 0.036 if group.bed.sun else 0.094
    var best := -1.0
    for pass_id in (3 if group.bed.sun else 5):
        var film := Blades.Rainbow.new()
        before.film=PackedVector2Array()
        film.coat(sd+pass_id*524309,before,1.0,0.043 if not pass_id else 0.0)
        var score := 1.0 if film.area>0.999 else sites.visible_film(before,target)
        if score>best:
            best=score
            gems.film=film
            gems.mesh.film=before.film
        if best>=target: break
    if not gems.mesh.film.is_empty(): gems.mesh.film.resize(gems.mesh.positions.size())

func _buried(p: Vector3, r: float) -> bool:
    return p.dot(group.frame.y)<0.036+r*0.68

func _druzy(root: Node3D, sd: int) -> void:
    var crust := Batch.new()
    var faces: Array[Facets] = []
    var centers := PackedVector4Array()
    for gem in gems.bodies:
        faces.append(gem.facets)
        var c := gem.center
        centers.append(Vector4(c.x,c.y,c.z,gem.size.x))
    var clear := {}
    for key in grown: clear[key]=grown[key][0][0]
    var sugar := Druzy.new(sd,crust,faces,clear,SHARED.druzy,_buried,sites.visible)
    if sugar.pin.is_empty(): return
    sites.include(crust)
    var pin := sites.deposit_pin(crust,sugar.pin[0])
    grown["druzy"]=[sugar.pin if pin.is_empty() else pin]
    var mat := Grains.material(centers,gems.rim,SHARED.druzy,{shine=0.0,bounce=0.0})
    mat.set_shader_parameter("strata",group.frame.transposed())
    mat.set_shader_parameter("phase",group.bed.phase)
    mat.set_shader_parameter("stone",Clusters.Matrix.STONE)
    mat.set_shader_parameter("relief",Clusters.Matrix.GRIT)
    Grains.finish(root,crust,mat)
