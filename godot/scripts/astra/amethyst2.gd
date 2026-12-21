## Amethyst growing on a broken vein or into a split nodule.
## Each stream belongs to one find. No mutable resources are shared by workers.
extends RefCounted

const TITLE := "Amethyst"
const Sites := preload("res://scripts/astra/amethyst2_sites.gd")
# Existing Astra calibration for amethyst. Keep raw mineral units separate.
const MINERAL_K := 2.57642645
const Arc := preload("res://scripts/astra/amethyst2_crescent.gd")
const Associate := preload("res://scripts/astra/amethyst2_associates.gd")
const Bed := preload("res://scripts/astra/amethyst2_bed.gd")
const Point := preload("res://scripts/astra/amethyst2_point.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const LifeSurvey := preload("res://scripts/astra/life_survey.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coral := preload("res://scripts/astra/common/coral.gd")
const Bubbles := preload("res://scripts/astra/common/bubbles.gd")
const Dendrite := preload("res://scripts/astra/common/dendrite.gd")
const IrisVeil := preload("res://scripts/astra/common/iris_veil.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
# New streams leave the reviewed amethyst card sets unchanged.
const FILM_STREAM := 182
const FREE_STREAM := 853
const SHARED := {
    "inkspots":{"tones":[Dendrite.Tone.SILVER,Dendrite.Tone.GOLD],
        "habits":[Dendrite.Habit.LACE],"scale":Vector2(2.02,0.70)},
    "tufts":{"forms":[Tufts.Form.PUFF,Tufts.Form.FAN],
        "tones":[Tufts.Tone.WHITE,Tufts.Tone.GOLD],"count":3,"radius":0.19},
    "enhydro":{"chance":0.25, "max_wear":0.93, "min_light":0.20, "grade":0.86, "height":0.54},
    "anomaly":{"chance":0.27, "tint":Vector3(0.79,0.65,1.0), "scale":1.21,
        "density":0.96, "cubic":false, "shift":0.57, "height":0.56},
    "phantom":{"chance":0.34, "height":0.64},
    "limonite":{"chance":0.10, "tint":Vector3(1.08,0.91,0.79), "density":0.89, "height":1.14},
    "druzy":{"chance":0.105, "scale":1.22, "density":0.066, "slope":-0.12,
        "front":0.19, "tint":Vector3(0.89,0.79,1.0), "bounce":0.36, "min_radius":0.119},
    "silver":{"chance":0.09, "scale":0.88, "clusters":3, "shine":0.91, "bounce":0.51}
}
const ENABLE_BARITE := false
const ENABLE_CALCITE := false
const LIMIT := 12
const EYE := Vector3(0,0.22,1)
# Order matches the optical branches of amethyst2.gdshader.
const ZONES := ["","phantom","fire_plume","ametrine","chevron","ink_needles","moon_tide","rose_suns","gilt_mica"]
const BADGES := {
    Dendrite.KEY:Dendrite.LABEL, IrisVeil.KEY:IrisVeil.LABEL, Tufts.KEY:Tufts.LABEL,
    "enhydro":"Enhydro", "anomaly":"Anomaly", "floater":"Floater",
    "zoned":"Zoned", "sprout":"Living druse", "bubbles":"Bubbles", "coral":"Coral",
    "limonite":"Limonite stains", "druzy":"Druzy coat", "silver":"Silver",
    "moon_tide":"Moon tide",
    "rose_suns":"Rose suns", "gilt_mica":"Gilt mica",
    "atypical":"Atypical habit", "scepter":"Scepter", "rutile":"Rutile",
    "calcite":"Calcite", "barite":"Barite",
    "crescent":"Crescent", "phantom":"Phantom", "fire_plume":"Fire plume", "ametrine":"Ametrine"
}

var recipe_v: Dictionary
var bed: Bed
var guest: Associate
var points: Array[Point] = []
var common: Array[String] = []
var inner_level := 0.0
var eclipse := -1.0
var grains := Batch.new()
var quartz := Batch.new()
var rng := RandomNumberGenerator.new()
var wear_rng := RandomNumberGenerator.new()
var hand: float
var pins := {}
var badges := {}
var grown := {}
var anchors := PackedVector4Array()
var frames := PackedVector4Array()
var shapes := PackedVector4Array()
var chips := PackedVector4Array()
var count := 0

static func _form(u: float, sd: int) -> String:
    if u<0.19: return "geode"
    if Atypical.choose(u,0.286,0.066,[1],0)==1: return "fork"
    if u>=0.565 and u<0.705: return "sceptre"
    if u>=0.80 and u<0.90: return "crescent"
    if Floater.occurs(sd ^ FREE_STREAM,0.15): return "floater"
    if u<0.41: return "fan"
    if u<0.565: return "bridge"
    return "spire"

# Only the predicted free fraction depends on the habit. The share roll
# itself has an independent stream. Calibrated by projecting the complete
# mesh onto the fracture plane or around the arc (amethyst2_check.gd).
static func _share(seed_v: int, form: String) -> Dictionary:
    if form=="floater": return {"kind":"none","open":0.0}
    var expected := Vector3(0.26,0.48,0.65)
    match form:
        "crescent": expected = Vector3(0.17,0.24,0.40)
        "geode": expected = Vector3(0.28,0.40,0.52)
        "sceptre": expected = Vector3(0.31,0.54,0.69)
        "fan","bridge": expected = Vector3(0.25,0.47,0.63)
    return RockShare.roll(seed_v ^ 0x7db39a15,expected)

const Planet := preload("res://scripts/astra/common/planet.gd")
var window: Planet.OpticalWindow

# Seed-only fantasy gene. Surface-dependent badges remain on the built root.
static func genes(seed_v: int) -> Dictionary:
    return Planet.genes(seed_v,"amethyst2")

static func rock_share(seed_v: int) -> Dictionary:
    var chooser := RandomNumberGenerator.new()
    chooser.seed = seed_v ^ 0x1572bd48
    return _share(seed_v,_form(chooser.randf(),seed_v))

static func recipe(seed_v: int, optical: Planet.OpticalWindow = null) -> Dictionary:
    if not optical: optical = Planet.OpticalWindow.new(genes(seed_v))
    var chooser := RandomNumberGenerator.new()
    chooser.seed = seed_v ^ 0x1572bd48
    var form := _form(chooser.randf(),seed_v)
    var mineral := chooser.randf()
    var host := "quartzite" if mineral<0.38 else ("basalt" if mineral<0.74 else "rhyolite")
    var inner := chooser.randf()
    var zone := ""
    if form!="geode" and (optical.allows() or (inner>=0.366 and inner<0.505)):
        if inner<0.206: zone = "phantom"
        elif inner<0.366: zone = "fire_plume"
        elif inner<0.505: zone = "ametrine"
        elif inner<0.595: zone = "chevron"
        elif inner<0.675: zone = "ink_needles"
        elif inner<0.745: zone = "moon_tide"
        elif inner<0.805: zone = "rose_suns"
        elif inner<0.850: zone = "gilt_mica"
    var stepped := chooser.randf()<0.235 and form in ["spire","bridge","sceptre"]
    var hue := chooser.randf()
    var shade := chooser.randf_range(0.87,1.29)
    var age := 0.038+0.79*pow(chooser.randf(),0.76)
    var share := _share(seed_v,form)
    var companion := ""
    if form!="floater" and (ENABLE_BARITE or ENABLE_CALCITE):
        var chance := chooser.randf()
        if form=="geode":
            if ENABLE_CALCITE and chance<0.293: companion = "calcite"
        elif ENABLE_BARITE and chance<{"compact":0.132,"medium":0.231,"wide":0.317}[share.kind]:
            companion = "barite"
    return {form = form, rock = host, zone = zone, stepped = stepped,
            hue = hue, shade = shade, age = age, share = share, companion = companion}

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._grow(seed_v,clampi(int(opts.get("integ",100)),0,100))

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _grow(seed_v: int, integ: int) -> Node3D:
    window = Planet.OpticalWindow.new(genes(seed_v))
    recipe_v = recipe(seed_v,window)
    rng.seed = seed_v ^ 0x22f96132
    wear_rng.seed = seed_v ^ 0x38d068e7
    hand = -1.0 if rng.randf()<0.5 else 1.0
    var geode: bool = recipe_v.form=="geode"
    var crescent: bool = recipe_v.form=="crescent"
    if recipe_v.form!="floater":
        if LifeSurvey.prefetch.is_valid(): LifeSurvey.prefetch.call(seed_v)
        if crescent:
            bed = Arc.new(seed_v,recipe_v.rock,recipe_v.share.kind,hand)
        else:
            bed = Bed.new(seed_v,recipe_v.rock,recipe_v.share.kind,geode)
        bed.prepare()
    match recipe_v.form:
        "floater":
            Floater.grow(rng,_floating_point,_f(2.05,2.56),_f(0.398,0.51),rng.randi_range(0,5))
            _pin("floater",points[0],0.13)
        "fork": _fork()
        "spire": _spire()
        "fan": _fan()
        "bridge": _bridge()
        "sceptre": _sceptre()
        "geode": _geode()
        "crescent":
            _crescent()
            badges.crescent = BADGES.crescent
    if recipe_v.zone!="":
        var focus := 0.57
        match recipe_v.zone:
            "phantom": focus = 0.70
            "ametrine": focus = 0.45
            "moon_tide","gilt_mica": focus = 0.50
        _pin(recipe_v.zone,points[0],focus)
    if recipe_v.stepped: _cathedral()
    if bed and not geode and not crescent: _footwall(seed_v)
    if bed and not crescent: _last_crop(seed_v)
    if recipe_v.companion!="":
        guest = Associate.new(seed_v,bed,points,recipe_v.companion)
        badges[recipe_v.companion] = BADGES[recipe_v.companion]
    _damage(seed_v,integ)
    var root := _shared(seed_v,integ)
    root.name = TITLE
    if bed:
        bed.build(root)
        Inclusions.iron(bed.material,SHARED.limonite if "limonite" in badges else {})
    var glass := _bake_points(root,seed_v)
    if guest: guest.finish(root)
    var solid := _label(glass,seed_v)
    var lead := points[0]
    var center := lead.foot+lead.axes.y*lead.radius*lead.high*0.55
    Planet.bind(root,seed_v,window.draw,badges,grown,glass,quartz,center,lead.radius)
    var ground: TriangleMesh
    if bed:
        _deposits(seed_v,root,solid)
        ground = Sites.publish(root,seed_v,bed.mesh,quartz,grains,guest.data if guest else null,points)
    else:
        LifeSurvey.publish(root,quartz.positions,[])
        Floater.publish(root)
    _mass(root)
    if bed:
        if badges.size()<5: _growth(root,seed_v,ground)
        bed.finish_profile(glass)
    root.set_meta("kind",("geode" if geode else "cluster") if bed else "none")
    root.set_meta("composition",recipe_v.form)
    root.set_meta("rock_kind",recipe_v.rock if bed else "none")
    if bed: root.set_meta("rock_mineral",recipe_v.rock)
    root.set_meta("rock_share",recipe_v.share)
    root.set_meta("astra_genes",Batch.card_badges(badges))
    root.set_meta("grown",grown)
    root.set_meta("glow",Color("514477").lerp(Color("764163"),recipe_v.hue))
    return root

func _mass(root: Node3D) -> void:
    var bounds := AABB()
    for child in root.get_children():
        if child is MeshInstance3D:
            var box: AABB = child.get_aabb()
            bounds = bounds.merge(box) if bounds.has_volume() else box
    var mineral := quartz.volume()
    if guest: mineral += guest.data.volume()
    root.set_meta("mass",{rock = bed.mesh.volume()*1.47 if bed else 0.0, min = mineral*MINERAL_K,
            span = bounds.get_longest_axis_size(), units = mineral})

# Preserve the optical recipe and the exact composition separately from badges.
const GENE_KEYS := {
    "chevron":"phantom", "ink_needles":"rutile", "sceptre":"scepter",
    "fork":Atypical.KEY
}

func _pin(look: String, gem: Point, fraction: float) -> void:
    var key: String = GENE_KEYS.get(look,look)
    pins[key] = [gem,fraction]
    badges[key] = BADGES[key]

# Intersect the actual projected specimen before putting down a label. A
# prism can hide part of a stepped growth, or an entire companion blade.
func _visible(solid: TriangleMesh, point: Vector3) -> bool:
    return solid.intersect_segment((point+EYE*0.00055)*16.0,(point+EYE*6.0)*16.0).is_empty()

func _nearest(solid: TriangleMesh, batch: Batch, first: int, end: int, aim: Vector3) -> Array:
    var best := INF
    var choice := []
    for i in range(first,end,3):
        var n := batch.normals[i]
        if n.dot(EYE)<0.035: continue
        var center := (batch.positions[i]+batch.positions[i+1]+batch.positions[i+2])/3.0
        var delta := center-aim
        var cost := delta.cross(EYE).length_squared()+0.027*delta.length_squared()+0.003*(1.0-n.dot(EYE))
        if cost<best and _visible(solid,center):
            best = cost
            choice = [center,n]
    return choice

func _label(glass: ShaderMaterial, sd: int) -> TriangleMesh:
    # Keep existing inclusions, including the green phantom, on their seeds.
    var extra := ""
    if window.allows() and badges.size()<5 and recipe_v.zone=="" and inner_level==0.0:
        var stream := RandomNumberGenerator.new()
        stream.seed = sd ^ 0x6a87309
        var roll := stream.randf()
        var chance := 0.21 if recipe_v.form=="geode" else 0.42
        if roll<chance: extra = Dendrite.KEY
        elif roll<2.0*chance: extra = IrisVeil.KEY
    if extra=="" and pins.is_empty() and not guest and not ("druzy" in common or "silver" in common or bed is Arc): return null
    var solid := TriangleMesh.new()
    var faces := quartz.positions.duplicate()
    if bed: faces.append_array(bed.mesh.positions)
    if guest: faces.append_array(guest.data.positions)
    solid.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*16.0)*faces)
    if extra!="": _inclusion(solid,glass,sd,extra)
    if bed is Arc:
        # Point at the upper horn of the cut, away from the lead inclusion.
        var shell := (bed as Arc).arc
        var horn := shell.profile(shell.first+0.36,PI*0.5)
        var rim := _nearest(solid,bed.mesh,0,bed.mesh.positions.size(),horn)
        if rim.is_empty(): rim = _nearest(solid,quartz,0,quartz.positions.size(),horn)
        if not rim.is_empty(): grown.crescent = [rim]
    for key in pins:
        var gem: Point = pins[key][0]
        var focus := gem.foot.lerp(gem.tip(),pins[key][1])
        if key=="enhydro": focus += water_offset
        var marker := gem.marker(quartz,focus,EYE.normalized())
        if marker.is_empty() or not _visible(solid,marker[0]):
            marker = _nearest(solid,quartz,gem.first_vertex,gem.last_vertex,focus)
        if marker.is_empty():
            marker = _nearest(solid,quartz,0,quartz.positions.size(),focus)
        if not marker.is_empty(): grown[key] = [marker]
    if guest:
        var marker := _nearest(solid,guest.data,0,guest.data.positions.size(),guest.focus)
        if not marker.is_empty():
            grown[recipe_v.companion] = [marker]
    return solid

# Rank the exposed window, not the length of a prism viewed end-on.
# Optical IDs can skip small crystals in the middle of a geode.
func _inclusion(solid: TriangleMesh, glass: ShaderMaterial, sd: int, key: String) -> void:
    var best := 0.0
    var host := -1
    var pin := []
    var eye := EYE.normalized()
    for gem in points:
        if gem.radius<0.124 or gem.purpose!="": continue
        var id := int(quartz.coords[gem.first_vertex].x)
        if id<0: continue
        var side := gem.axes.y.cross(eye).length()
        var area := gem.radius*gem.radius*minf(5.0,gem.high)*side
        if side<0.48 or area<=best: continue
        var marker := gem.marker(quartz,gem.foot.lerp(gem.tip(),0.53),eye)
        if marker.is_empty() or not _visible(solid,marker[0]): continue
        best = area
        host = id
        pin = marker
    if host<0: return
    badges[key] = BADGES[key]
    grown[key] = [pin]
    glass.set_shader_parameter("deposit_host",host)
    if key==Dendrite.KEY:
        Dendrite.bind(glass,sd,SHARED.inkspots)
    else:
        IrisVeil.bind(glass,&"layers",&"plume_growth")
        glass.set_shader_parameter("has_iris",true)

func _point(base: Vector3, direction: Vector3, r: float, length: float, both := false,
        roll := -100.0, tag := "") -> Point:
    var turn := _f(0,TAU) if roll < -90.0 else roll
    var gem := Point.new(base,direction,r,length,turn,recipe_v.age,wear_rng,both,tag)
    points.append(gem)
    return gem

func _root(x: float, z: float, dx: float, dz: float, r: float, length: float) -> Point:
    var p := bed.at(bed.on_ledge(Vector2(hand*x,z),0.041+r*0.19))
    var axis := Vector3(hand*dx,1.0,dz).normalized()
    var depth := minf(0.158,r*(0.66+0.16*absf(dx)))+0.024
    bed.contact(p,r*1.76+0.055,1.21)
    bed.contact(p+axis*length*0.17,r*2.35,0.44)
    return _point(p-depth*axis,axis,r,length+depth)

# A broad, oblique main prism. One lower, diverging generation grows out of
# the sheltered side. A small gap separates the two tips in the first view.
func _spire() -> void:
    var dx := _f(-0.41,-0.047)
    _root(_f(-0.13,0.046),_f(-0.149,-0.052),dx,_f(-0.18,0.12),_f(0.336,0.462),_f(1.43,1.96))
    _root(_f(0.239,0.405),_f(-0.14,0.13),_f(0.29,0.79),_f(-0.16,0.19),_f(0.178,0.275),_f(0.82,1.36))
    _root(-0.34,_f(-0.056,0.21),dx-_f(0.14,0.68),_f(0.04,0.34),_f(0.12,0.238),_f(0.48,1.0))
    if rng.randf()<0.65:
        _root(0.14,-0.255,_f(-0.05,0.31),-_f(0.186,0.443),_f(0.116,0.219),_f(0.77,1.41))
    _root(_f(-0.13,0.20),0.21,_f(-0.06,0.52),_f(0.28,0.68),_f(0.103,0.194),_f(0.4,0.76))

func _floating_point(base: Vector3, direction: Vector3, length: float, r: float,
        roll: float, both: bool) -> void:
    _point(base,direction,r,length,both,roll)

# Two diverging terminations share a thick lower prism. The second starts
# inside the first so that the split stays connected at every roll angle.
func _fork() -> void:
    var r := _f(0.29,0.38)
    var lead := _root(0.0,-0.05,_f(-0.51,-0.32),_f(-0.10,0.09),r,_f(1.71,2.03))
    var joint := lead.foot.lerp(lead.tip(),0.32)
    var fork := _point(joint,Vector3(hand*_f(0.58,0.94),1,_f(-0.11,0.14)),
        r*_f(0.77,0.97),lead.high*r*_f(0.64,0.83))
    _pin("fork",fork,0.78)
    _root(0.13,-0.18,0.21,-0.33,0.17,_f(0.48,0.76))
    _root(-0.23,0.09,-0.8,0.21,0.13,_f(0.37,0.62))

func _fan() -> void:
    var tilt := _f(-0.27,0.12)
    _root(-0.056,-0.085,tilt,_f(-0.14,0.04),_f(0.229,0.328),_f(1.39,1.76))
    var wing := rng.randi_range(2,4)
    for sign_x: float in [-1.0,1.0]:
        var number := wing if sign_x<0 else rng.randi_range(2,4)
        for i in number:
            var s := float(i+1)/number
            var angle := tilt+sign_x*(_f(0.82,1.10)*s+0.069)
            var length := _f(1.01,1.62)*(1.0-0.30*s)
            var r := _f(0.121,0.225)*(1.1-0.23*s)
            _root(sign_x*s*0.37,_f(-0.179,0.13),tan(angle),_f(-0.23,0.28),r,length)
    for i in rng.randi_range(2,4):
        _root(_f(-0.34,0.3),_f(0.1,0.26),_f(-0.91,0.83),_f(0.42,0.87),_f(0.10,0.165),_f(0.46,0.94))

# A later, doubly terminated crystal lies across two younger supports.
func _bridge() -> void:
    var axis := Vector3(hand,_f(0.38,0.80),_f(-0.34,0.13)).normalized()
    var center := Vector3(0,_f(0.61,0.74),_f(0.009,0.14))
    var half := _f(0.994,1.234)
    _point(center-axis*half,axis,_f(0.247,0.348),2.0*half,true)
    for s: float in [-1.0,1.0]:
        var target := center+axis*s*_f(0.28,0.49)
        var p := bed.at(Vector2(target.x*0.77,-0.028))
        var d := target-p
        var r := _f(0.163,0.252)
        _point(p-d.normalized()*0.13,d,r,d.length()+0.265)
        bed.contact(p,r*2.23,1.3)
    _root(-0.21,-0.20,_f(-0.46,-0.13),_f(-0.27,0.02),_f(0.20,0.29),_f(1.08,1.49))
    _root(0.19,-0.23,_f(-0.17,0.24),_f(-0.23,0.08),_f(0.12,0.205),_f(0.73,1.24))
    _root(0.43,0.13,_f(0.28,0.79),_f(0.12,0.42),_f(0.153,0.235),_f(0.49,0.82))

func _sceptre() -> void:
    var p := bed.at(Vector2(-0.084*hand,-0.031))
    var d := Vector3(hand*_f(-0.44,-0.056),1.0,_f(-0.11,0.15)).normalized()
    var rise := _f(0.69,1.045)
    var r := _f(0.293,0.427)
    var roll := _f(0,TAU)
    var head_axis := (d+Vector3(hand*0.078*(bed.flags.z-0.61),0,0.079*(bed.flags.y-0.36))).normalized()
    var head := _point(p+d*(rise-0.16),head_axis,r,r*_f(3.08,4.14),true,roll)
    _point(p-d*0.15,d,r*_f(0.45,0.61),rise+0.53,false,roll+_f(-0.09,0.09),"stem")
    bed.contact(p,r*1.19,1.33)
    _root(0.28,-0.117,_f(0.28,0.61),_f(-0.26,0.11),_f(0.156,0.264),_f(0.77,1.29))
    _root(0.25,0.109,_f(0.59,1.26),_f(0.14,0.47),_f(0.12,0.19),_f(0.40,0.87))
    _root(-0.352,-0.126,_f(-0.96,-0.39),_f(-0.11,0.23),_f(0.112,0.181),_f(0.45,0.95))
    _pin("sceptre",head,0.26)
    # A secondary bud at the junction, off the axis of the older stem.
    var side := head.axes.transposed()*Vector3(-hand,0.06,0.25)
    var a := atan2(side.z,side.x)
    var turn := _f(-0.15,0.41)
    for i in rng.randi_range(2,5):
        var offset := a+turn+_f(-0.56,0.86)
        var lateral := head.axes*Vector3(cos(offset),0,sin(offset))
        var anchor := p+d*(rise-_f(0.12,0.28))+r*lateral*_f(0.28,0.42)
        var bud := r*_f(0.19,0.36)
        _point(anchor,d+lateral*_f(0.26,0.71),bud,bud*_f(3.1,4.74),true,roll+_f(-0.14,0.14),"bud")

func _cathedral() -> void:
    var lead := points[0]
    var guide := Vector3(-hand,0.05,0.66)
    if recipe_v.form=="bridge":
        guide = Vector3(0,1.0,0.32)
    var offset := lead.axes.transposed()*guide
    var theta := atan2(offset.z,offset.x)
    var align := Basis(Quaternion(Vector3.UP,lead.axes.y)).transposed()*lead.axes
    var turn := atan2(align.z.x,align.z.z)
    var number := rng.randi_range(7,12)
    for i in number:
        var a := theta+_f(-0.72,0.95)
        var across := lead.axes*Vector3(cos(a),0,sin(a))
        var s := float(i)/number
        var radius := lead.radius*_f(0.199,0.426)
        var start := lead.foot.lerp(lead.tip(),0.16+0.086*s)+across*lead.radius*_f(0.754,0.934)
        var length := lead.high*lead.radius*(0.731-0.457*s)
        _point(start,lead.axes.y+across*_f(-0.01,0.111),radius,length,
            lead.double_tip,turn+_f(-0.065,0.065),"step")

# A field of young points, grouped into several local colonies. Only the
# matrix changes when a larger margin of stone is exposed around the vein.
func _footwall(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x4483ec21
    var phase := _f(0,TAU)
    var groups := rng.randi_range(5,9)
    for j in groups:
        var a := TAU*(j+_f(-0.28,0.28))/groups+phase
        var q := Vector2.from_angle(a)*Vector2(_f(0.42,0.628),_f(0.286,0.383))
        var height := _f(0.84,1.36)
        var gather := rng.randi_range(10,23)
        for i in gather:
            var offset := Vector2.from_angle(_f(0,TAU))*_f(0,0.204)
            var xz := (q+offset).clamp(Vector2(-0.704,-0.424),Vector2(0.704,0.424))
            var r := _f(0.025,0.065)
            if i<2: r = _f(0.071,0.132)
            if i==0 and j%2==0: r = _f(0.113,0.164)
            var d := Vector3(q.x*_f(0.41,1.29)+_f(-0.32,0.32),1.0,q.y*1.28+_f(-0.31,0.33))
            var p := bed.at(bed.on_ledge(xz,0.52*r+0.033))
            var length := r*_f(1.75,3.38)*height
            var depth := r*0.74+0.027
            bed.contact(p,r*2.19+0.011,1.12)
            _point(p-d.normalized()*depth,d,r,length+depth)

# In the open arc, long points rise from the lower horn into the gap.
# The shorter generation grows radially, right around the overhang.
func _arc_point(a: float, toward: float, d: Vector3, r: float, height: float,
        tag := "", outside := false) -> Point:
    var crescent := bed as Arc
    var shell := crescent.arc
    var p := shell.seam(a,toward) if outside else shell.seat(a,toward)
    p = crescent.seat(p,d)
    var depth := minf(0.168,0.82*r+0.013)
    bed.contact(p,2.1*r+0.014,1.08)
    return _point(p-d.normalized()*depth,d,r,height+depth,false,-100.0,tag)

func _crescent() -> void:
    var shell := (bed as Arc).arc
    var seat := 1.5*PI-_f(0.18,0.47)
    var d := Vector3(hand*_f(0.29,0.55),1.0,_f(0.09,0.28))
    _arc_point(seat,0.104,d,_f(0.283,0.37),_f(1.37,1.691))
    _arc_point(seat+0.53,-0.23,Vector3(hand*0.96,1,-0.28),_f(0.179,0.253),_f(0.85,1.31))
    _arc_point(seat-0.448,0.31,Vector3(-hand*0.138,1,0.61),_f(0.126,0.171),_f(0.43,0.81))
    var count_big := rng.randi_range(10,15)
    for i in count_big:
        var a := lerpf(shell.first+0.187,shell.last-0.19,(i+_f(0.08,0.92))/count_big)
        var toward := _f(-0.49,0.51)
        var axis := shell.inward(a)+Vector3(hand*0.26,_f(-0.36,0.31),toward+0.129)
        var r := _f(0.087,0.149)
        _arc_point(a,toward,axis,r,r*_f(2.35,3.8))
    var cover: float = {"compact":1.0,"medium":0.92,"wide":0.835}[recipe_v.share.kind]
    var young := rng.randi_range(412,558)
    for i in young:
        var a := _f(shell.first+0.063,shell.last-0.068)
        var toward := _f(-0.925,0.967)*cover
        var r := _f(0.028,0.084)*(1.0-0.27*absf(toward))*sqrt(cover)
        var axis := shell.inward(a)+Vector3(_f(-0.31,0.31),_f(-0.304,0.294),1.31*toward)
        _arc_point(a,toward,axis,r,r*_f(1.69,3.38),"edge" if absf(toward)>0.74 else "")
    # Outside the cut, little clusters follow the narrow purple vein in
    # the weathered rind. They are visible from the back and in silhouette.
    var patches := rng.randi_range(4,7)
    for j in patches:
        var centre := lerpf(shell.first+0.35,shell.last-0.39,(j+_f(0.11,0.89))/patches)
        for i in rng.randi_range(17,29):
            var a := centre+clampf(rng.randfn(0,0.096),-0.19,0.19)
            var turn := _f(-0.105,0.105)
            var axis := -shell.inward(a)+Vector3(_f(-0.46,0.46),_f(-0.39,0.39),_f(-0.36,0.36))
            var r := _f(0.023,0.059)
            _arc_point(a,turn,axis,r,r*_f(1.47,2.46),"",true)

# Scale about the actual implantation point if a deep notch in the rind
# would expose the flat foot on the back of a nodule. All local planes
# and the optical hull scale together, leaving the seed stream unchanged.
func _inward(p: Vector3, direction: Vector3, r: float, length: float, depth: float, edge := false) -> Point:
    var gem := _point(p-direction.normalized()*depth,direction,r,length+depth,false,
            _f(-PI,PI) if edge else -100.0,"edge" if edge else "")
    for attempt in 8:
        var fits := true
        var tip := 16.0*gem.tip()
        for v: Vector3 in Point.CORNERS:
            var corner := gem.foot+gem.axes*v*gem.radius
            if not bed.outer_wall.intersect_segment(tip,corner*16.0).is_empty():
                fits = false
                break
        if fits: break
        gem.radius *= 0.79
        gem.foot = p.lerp(gem.foot,0.79)
    bed.contact(p,2.2*gem.radius,0.77 if edge else 1.14)
    return gem

func _geode() -> void:
    # Larger terminations emerge on one shoulder of the bowl. The opposite
    # wall is short and densely packed, preserving a dark well in the middle.
    var start := PI*0.5+_f(-0.85,0.85)
    var count_big := rng.randi_range(5,9)
    for i in count_big:
        var a := start+_f(-0.81,0.81)
        var r := _f(0.075,0.133) if i else _f(0.162,0.216)
        var span := _f(0.49,0.751)*bed.mouth
        var p := bed.polar(a,span)
        var d := bed.basis*Vector3(-cos(a)+_f(-0.23,0.23),_f(0.48,1.06),-sin(a))
        var length := r*_f(2.39,3.44)
        var depth := 0.61*r
        _inward(p,d,r,length,depth)
    var total := roundi(515*bed.mouth*bed.size.x*bed.size.y)
    var phase := _f(-PI,PI)
    for i in total:
        var a := i*2.39996323+phase+_f(-0.052,0.052)
        var v := 0.954*sqrt((i+rng.randf())/total)
        var p := bed.polar(a,v*bed.mouth)
        var arc := 0.71+0.26*cos(4.0*a+phase)+0.29*sin(7.0*a-3.0*v)
        var size := _f(0.031,0.072)*(0.85+0.32*arc)
        size *= lerpf(0.82+0.17*bed.flags.w,1.084,smoothstep(0.12,0.75,v))
        size *= 1.0-0.31*smoothstep(0.812,0.964,v)
        var height := _f(1.54,2.91)*size*(1.0+0.21*arc)
        var rise := sqrt(maxf(0.03,1.0-v*v))
        var d := bed.basis*Vector3(-cos(a)*v+_f(-0.32,0.32),rise+_f(0.04,0.39),-sin(a)*v+_f(-0.34,0.34))
        var bury := 0.69*size+0.011
        _inward(p,d,size,height,bury)

# Final pulses of weakly coloured quartz. These follow a vein for a short
# distance, then die out in chips. A nodule instead has a discontinuous,
# pale transition from the agate into the ring of larger purple points.
func _last_crop(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x56434f09
    var clusters := rng.randi_range(4,8)
    if bed.geode:
        var start := _f(-PI,PI)
        var steps := rng.randi_range(483,625)
        for i in steps:
            var a := start+TAU*(i+rng.randf())/steps
            var scatter := 0.84+0.124*sin(5.0*a+bed.phase)+0.177*cos(9.0*a+start)
            if rng.randf()>scatter: continue
            var rim := _f(0.938,0.994)*bed.mouth
            var p := bed.polar(a,rim)
            var d := bed.basis*Vector3(-cos(a),_f(0.31,1.27),-sin(a)).normalized()
            var r := _f(0.013,0.034)
            var depth := r+0.023
            _inward(p,d,r,r*_f(1.51,2.77),depth,true)
        return
    var drift := _f(-PI,PI)
    for j in clusters:
        var a := drift+(j+_f(-0.24,0.24))*TAU/clusters
        var q := Vector2.from_angle(a)*Vector2(_f(0.56,0.71),_f(0.359,0.497))
        var direction := Vector2.from_angle(a+_f(0.47,2.57))
        var step := _f(0.014,0.046)
        var length := rng.randi_range(14,32)
        for i in length:
            var t := (float(i)+rng.randf())/length
            var along := direction*(t-0.5)*_f(0.25,0.69)
            var across := direction.orthogonal()*rng.randfn(0.0,0.058)
            var xz := bed.on_ledge(q+along+across,0.049)
            var p := bed.at(xz)
            var d := (bed.basis*Vector3(q.x+_f(-0.63,0.61),1.0,q.y+_f(-0.51,0.51))).normalized()
            var r := maxf(0.012,step*_f(0.49,1.349)*(1.0-0.57*absf(2.0*t-1.0)))
            var depth := 0.024+r*0.86
            bed.contact(p,r*2.39+0.014,0.97)
            _point(p-d*depth,d,r,depth+r*_f(1.32,2.69),false,_f(0,TAU),"edge")

# Impacts follow the original growth and use a separate stream. The lead
# retains its base, and the bridge keeps the span between its two supports.
func _damage(seed_v: int, integ: int) -> void:
    if integ>=88: return
    var stage := 1 if integ>=70 else (2 if integ>=50 else 3)
    var blows := RandomNumberGenerator.new()
    blows.seed = seed_v ^ 0x7d24f101
    var lead := points[0]
    var strike := Vector3(hand*0.62,0.12,1.0)
    lead.impact(stage,strike,recipe_v.form=="bridge")
    if stage==1: return
    for i in range(1,mini(points.size(),12)):
        var gem := points[i]
        if gem.purpose=="stem" or (recipe_v.form=="bridge" and i<3): continue
        if gem.radius<0.094 and i>=6: continue
        var strength := stage-1
        if stage==3 and (i<=3 or blows.randf()<0.45): strength = 3
        if i>3 and blows.randf()>0.54: continue
        gem.impact(strength,Vector3(blows.randf_range(-1,1),0.17,1))
    # A blow across a geode also tears out a patch of the small inner points.
    if stage==3 and bed and bed.geode:
        for i in range(points.size()-1,11,-1):
            if points[i].foot.distance_squared_to(lead.foot)<0.31*0.31:
                points.remove_at(i)

func _bake_points(root: Node3D, sd: int) -> ShaderMaterial:
    anchors.resize(LIMIT)
    frames.resize(LIMIT)
    shapes.resize(LIMIT)
    chips.resize(LIMIT*5)
    for prism in points:
        var id := -2 if prism.purpose=="edge" else -1
        if count<LIMIT and (prism.radius>=0.094 or count<6):
            id = count
            count += 1
            var p := prism.foot
            var q := prism.axes.get_rotation_quaternion().inverse()
            anchors[id] = Vector4(p.x,p.y,p.z,prism.radius)
            frames[id] = Vector4(q.x,q.y,q.z,q.w)
            shapes[id] = Vector4(-prism.high if prism.double_tip else prism.high,
                    prism.delay,prism.phase,prism.chips.size())
            for j in prism.chips.size(): chips[5*id+j] = prism.chips[j]
        prism.draw(quartz,id)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/amethyst2.gdshader")
    if bed:
        bed.bind(mat)
    else:
        mat.set_shader_parameter("free_crystal",true)
        mat.set_shader_parameter("fields",load(Bed.FIELDS))
    var bands := RandomNumberGenerator.new()
    bands.seed = sd ^ 0x6da458c3
    if badges.size()<5 and window.roll(bands)<0.144:
        _pin("zoned",points[0],0.47)
        mat.set_shader_parameter("zoned",true)
    root.set_meta("irid_area",0.0)
    if badges.size()<5: _coat(root,mat,sd)
    mat.set_shader_parameter("sceptre",recipe_v.form=="sceptre")
    mat.set_shader_parameter("green_ghost","phantom" in common)
    Inclusions.bind(mat,badges,hand,eclipse,SHARED)
    mat.set_shader_parameter("inner_level",inner_level)
    if root is Enhydro: root.seal(mat)
    mat.set_shader_parameter("anchors",anchors)
    mat.set_shader_parameter("frames",frames)
    mat.set_shader_parameter("shapes",shapes)
    mat.set_shader_parameter("chips",chips)
    mat.set_shader_parameter("total",count)
    mat.set_shader_parameter("hue",recipe_v.hue)
    mat.set_shader_parameter("quartz_density",recipe_v.shade)
    mat.set_shader_parameter("zone",ZONES.find(recipe_v.zone))
    if recipe_v.zone=="ink_needles": _bind_needles(mat)
    if recipe_v.zone=="fire_plume":
        mat.set_shader_parameter("plume_slant",points[0].age)
        mat.set_shader_parameter("plume_growth",load("res://assets/astra/quartz_growth.png"))
        mat.set_shader_parameter("layers",load("res://assets/astra/inclusions.png"))
    quartz.finish(root,"VioletQuartz",mat,"crystal")
    return mat

# Two sprays from opposite sides, described in the lead prism's coordinates.
func _bind_needles(mat: ShaderMaterial) -> void:
    var main := points[0]
    var stream := RandomNumberGenerator.new()
    stream.seed = int(main.phase*16777216.0)
    var side := main.axes.transposed()*Vector3.BACK
    side = Vector3(side.x+0.001,0,side.z).normalized()
    var u := Vector3.UP.cross(side)
    var roots := PackedVector4Array()
    var rods := PackedVector4Array()
    for i in 13:
        var sign_x := 1.0 if i<8 else -1.0
        var start := u*sign_x*stream.randf_range(0.21,0.44)+side*stream.randf_range(-0.43,0.36)
        start.y = main.high*stream.randf_range(0.19,0.35)
        var end := u*stream.randf_range(-0.78,0.78)+side*stream.randf_range(-0.51,0.48)
        end.y = main.high*stream.randf_range(0.62,0.93)
        var v := end-start
        roots.append(Vector4(start.x,start.y,start.z,stream.randf_range(0.010,0.037)))
        rods.append(Vector4(v.x,v.y,v.z,stream.randf()))
    mat.set_shader_parameter("needle_base",roots)
    mat.set_shader_parameter("needle_axis",rods)

var water_offset := Vector3.ZERO

# A separate stream leaves the accepted compositions and optical recipes intact.
static func shared_roll(seed_v: int, config: Dictionary, optical: Planet.OpticalWindow = null) -> Array[String]:
    if not optical: optical = Planet.OpticalWindow.new(genes(seed_v))
    var picks := RandomNumberGenerator.new()
    # Independent stream leaves the accepted fix 1 card set free of extra deposits.
    picks.seed = seed_v ^ 0x4ab26e77
    var clear: bool = config.zone=="" and config.form!="geode"
    # Keep the second draw for a green Phantom on otherwise clear prisms.
    var druzy := picks.randf()<SHARED.druzy.chance
    var green := optical.roll(picks)<SHARED.phantom.chance
    var style := SHARED.duplicate()
    style.erase("druzy")
    var draw := Inclusions.draw(picks,style,config.age,Vector3(1.32,2.77,0.5)*config.shade,clear,false,optical)
    if not clear: draw.erase("enhydro")
    if "enhydro" in draw: draw.erase("anomaly")
    if clear and green and not ("enhydro" in draw or "anomaly" in draw):
        draw.append("phantom")
    if config.form=="floater":
        draw.erase("limonite")
        draw.erase("silver")
    elif druzy: draw.append("druzy")
    return draw

func _shared(seed_v: int, integ: int) -> Node3D:
    common = shared_roll(seed_v,recipe_v,window)
    var lead := points[0]
    if "limonite" in common:
        # A low, forward-facing crystal rooted in the matrix, even on a bridge.
        var foot := lead
        var best := -INF
        for gem in points:
            if gem.double_tip or gem.purpose=="step": continue
            var weight := gem.foot.z+gem.radius*1.35+0.18*gem.foot.y
            if weight>best:
                best = weight
                foot = gem
        _pin("limonite",foot,0.42)
    for key in ["enhydro","anomaly","phantom"]:
        if key not in common: continue
        inner_level = lead.high*SHARED[key].height
        if integ<50: inner_level = lead.high*0.39
        _pin(key,lead,inner_level/lead.high)
        if key=="anomaly": eclipse = lead.phase
        if key=="enhydro":
            var water := Enhydro.new()
            var bounds: Array[Plane] = []
            for i in lead.polygons.size():
                var poly := lead.polygons[i]
                if poly.size()<3: continue
                var n := lead.normals[i]
                var limit := n.dot(poly[0]-Vector3.UP*inner_level)
                bounds.append(Plane(lead.axes*n,limit-0.014))
            water.shape(bounds,lead.radius,SHARED.enhydro.grade,recipe_v.hue,hand,lead.axes)
            water_offset = water.origin*lead.radius
            return water
    return Node3D.new()

func _deposits(seed_v: int, root: Node3D, solid: TriangleMesh) -> void:
    if not ("druzy" in common or "silver" in common): return
    var front := func(p: Vector3) -> bool: return _visible(solid,p)
    # The companion seat will be selected on the final, uncoated ground.
    var reserved := func(_p: Vector3, _r: float) -> bool: return false
    if "druzy" in common and badges.size()<5:
        var faces: Array[Facets] = []
        for gem in points:
            if gem.radius<SHARED.druzy.min_radius: continue
            var facets := Facets.new(gem.foot,gem.axes,gem.radius)
            for i in gem.first_chip:
                facets.add(gem.polygons[i],gem.normals[i])
            faces.append(facets)
        var windows := {}
        for key in grown: windows[key] = grown[key][0][0]
        if not faces.is_empty():
            var coat := Druzy.new(seed_v,grains,faces,windows,SHARED.druzy,reserved,front)
            if not coat.pin.is_empty():
                badges.druzy = BADGES.druzy
                grown.druzy = [coat.pin]
    if "silver" in common and badges.size()<5:
        var ore := Silver.new(seed_v,grains,SHARED.silver,bed.mesh,bed.basis,
                bed.thickness,bed.joint.x*0.14,bed.phase,reserved,front)
        if not ore.pin.is_empty():
            badges.silver = BADGES.silver
            grown.silver = [ore.pin]
    if grains.positions.is_empty(): return
    var cores := PackedVector4Array()
    for i in mini(10,points.size()):
        var gem := points[i]
        var p := gem.foot.lerp(gem.tip(),0.45)
        cores.append(Vector4(p.x,p.y,p.z,gem.radius))
    var mat := Grains.material(cores,Vector3(0.34,0.09,0.81),SHARED.druzy,SHARED.silver)
    mat.set_shader_parameter("strata",bed.basis.transposed())
    for key in ["phase","stone","relief"]:
        mat.set_shader_parameter(key,bed.material.get_shader_parameter(key))
    Inclusions.iron(mat,SHARED.limonite if "limonite" in badges else {})
    Grains.finish(root,grains,mat)

# Only the large optical bodies contribute to the price. Adapt the
# amethyst bevel flag (alpha) without changing the delay stored in blue.
func _coat(root: Node3D, mat: ShaderMaterial, sd: int) -> void:
    var film := Rainbow.new()
    var major := Batch.new()
    var bodies: Array[Point] = []
    for gem in points:
        var start := gem.first_vertex
        if quartz.coords[start].x<0: continue
        bodies.append(gem)
        var stop := gem.last_vertex
        major.positions.append_array(quartz.positions.slice(start,stop))
        major.normals.append_array(quartz.normals.slice(start,stop))
        major.coords.append_array(quartz.coords.slice(start,stop))
        for i in range(start,stop):
            var bevel := is_equal_approx(quartz.tints[i].a,0.38)
            major.tints.append(Color.BLUE if bevel else Color.BLACK)
    film.coat(sd ^ FILM_STREAM,major,0.18,0.045)
    if film.pin.is_empty(): return
    if not major.film.is_empty():
        quartz.film.resize(quartz.positions.size())
        var cursor := 0
        for gem in bodies:
            for i in range(gem.first_vertex,gem.last_vertex):
                quartz.film[i] = major.film[cursor]
                cursor += 1
    badges.irid = film.label()
    grown.irid = [film.pin]
    root.set_meta("irid_area",film.area)
    mat.set_shader_parameter("irid_area",film.area)

func _bud(root: Node3D, stream: RandomNumberGenerator, r: float, length: float) -> MeshInstance3D:
    var bud := Point.new(Vector3.ZERO,Vector3.UP,r,length*0.86,0,0.18,stream)
    var batch := Batch.new()
    bud.draw(batch,-1)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/amethyst2.gdshader")
    mat.set_shader_parameter("fields",load(Bed.FIELDS))
    mat.set_shader_parameter("free_crystal",true)
    mat.set_shader_parameter("quartz_density",1.14)
    mat.set_shader_parameter("hue",recipe_v.hue)
    if root.get_meta("irid_area")==1.0: mat.set_shader_parameter("irid_area",1.0)
    batch.finish(root,"VioletBud",mat)
    var body := root.get_child(-1) as MeshInstance3D
    body.material_override = mat
    body.set_meta("sprout_faces",batch.positions)
    return body

func _growth(root: Node3D, sd: int, ground: TriangleMesh) -> void:
    var pick := RandomNumberGenerator.new()
    pick.seed = sd ^ 0x29da4af
    var draw := pick.randf()
    var key := ""
    var marks := []
    if draw<0.052:
        key = "sprout"
        var pin := Sprout.grow(root,sd,_bud,0.155,Color("c69cff"))
        if not pin.is_empty(): marks.append(pin)
    elif draw<0.13:
        key = "coral"
        var pin := Coral.new().grow(root,sd,0.21,Color("ff976d"),3)
        if not pin.is_empty(): marks.append(pin)
    elif draw<0.21:
        key = "bubbles"
        marks = Bubbles.place(root,sd,root.get_meta("mass").span)
    elif draw<0.37:
        key = Tufts.KEY
        var tufts := Tufts.new()
        var pin := tufts.grow(root,sd,SHARED.tufts,Sites.pin.bind(ground),bed.contact)
        if not pin.is_empty():
            marks.append(pin)
            tufts.finish(root)
    if not marks.is_empty():
        badges[key] = BADGES[key]
        grown[key] = marks
