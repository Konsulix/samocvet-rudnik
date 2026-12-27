## A seeded manganese carbonate pocket. Built entirely on the calling thread.
extends RefCounted

const TITLE := "Rhodochrosite"
const Plan = preload("res://scripts/astra/rhodo_plan.gd")
const Bed = preload("res://scripts/astra/rhodo_bed.gd")
const Petals = preload("res://scripts/astra/rhodo_petals.gd")
const Lace = preload("res://scripts/astra/rhodo_lace.gd")
const Crystals = preload("res://scripts/astra/rhodo_crystals.gd")

const Late = preload("res://scripts/astra/rhodo_growth.gd")
const Sites = preload("res://scripts/astra/rhodo_sites.gd")
const Life = preload("res://scripts/astra/life_survey.gd")
const Rainbow = preload("res://scripts/astra/common/rainbow.gd")
const Floater = preload("res://scripts/astra/common/floater.gd")
const Gangue = preload("res://scripts/astra/rhodo_gangue.gd")

var plan: Plan
var rng := RandomNumberGenerator.new()
var bed := Bed.new()
var crystals := Crystals.new()
var druse := Gangue.new()
var sites: Sites
var late := Late.new()
var slice: Lace
var plates: Petals
var root := Node3D.new()
var damage := 0
var grown := {}
var grade := 0.0
var hand := 1.0

static func genes(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).badges

static func rock_share(seed_v: int) -> Dictionary:
    return Plan.new(seed_v).share

static func build(seed_v: int, opts := {}) -> Node3D:
    return new().grow(seed_v,opts)

func grow(seed_v: int, opts := {}) -> Node3D:
    plan = Plan.new(seed_v)
    if plan.form!=Plan.Form.FREE and Life.prefetch.is_valid(): Life.prefetch.call(seed_v)
    damage = Plan.damage(int(opts.get("integ",100)))
    root.name = TITLE
    hand = plan.hand
    grade = plan.grade
    rng.seed = plan.shape_seed
    crystals.start(plan.crystal_seed,grade)
    crystals.record = plan.zoning
    crystals.damage = damage
    crystals.coat = plan.badges.has("druzy")
    var width := rng.randf_range(0.99,1.13)
    var depth := rng.randf_range(0.64,0.83)
    var thick := rng.randf_range(0.55,0.73)
    var tilt := hand*rng.randf_range(-0.15,0.16)
    if plan.form==Plan.Form.LEDGE:
        width *= 0.96
        thick *= 1.27
        tilt = hand*rng.randf_range(0.26,0.46)
    elif plan.form==Plan.Form.FANGS:
        width *= 0.97
        thick *= 0.95
    elif plan.form==Plan.Form.LACE:
        width *= 0.96
        tilt *= 0.54
    elif plan.form==Plan.Form.ROSE:
        width *= 0.965
        thick *= 0.91
        tilt *= 0.68
    elif plan.form==Plan.Form.WINGS:
        width *= 0.94
        thick *= 0.87
        tilt *= 0.68
    if plan.form!=Plan.Form.FREE:
        if plan.share.kind=="wide":
            width *= 1.17
            depth *= 1.28
        elif plan.share.kind=="compact":
            width *= 0.943
            depth *= 0.957
        else:
            width *= 1.044
            depth *= 1.09
        bed.create(plan.site_seed,width,depth,thick,tilt)
    match plan.form:
        Plan.Form.LEDGE: ledge()
        Plan.Form.FANGS: fangs()
        Plan.Form.LACE: polished()
        Plan.Form.ROSE: bloom()
        Plan.Form.WINGS: pinions()
        Plan.Form.FREE: free_growth()
        Plan.Form.SADDLE: saddle()
        _: cabinet()
    var signature: String = Plan.KEYS[plan.form]
    if not signature.is_empty():
        if slice: grown[signature] = [[slice.anchor,slice.normal]]
        elif plates: grown[signature] = [[plates.anchor,plates.normal]]
        else: grown[signature] = [[crystals.anchors[0],crystals.normals[0]]]
    if plan.zoning!=Plan.Record.NONE:
        var id: String = Plan.TRACE[plan.zoning]
        grown[id] = [[crystals.record_point,crystals.record_normal]]
    if plan.badges.has("irid"):
        var film := Rainbow.new()
        film.coat(seed_v,crystals.glass,1.0,0.041)
        root.set_meta("irid_area",film.area)
        grown["irid"] = [film.pin]
    var solids := []
    if crystals.coat:
        var deposit := late.frost(seed_v,crystals,bed,grown)
        grown["druzy"] = [deposit]
        solids.append(late.grains.positions)
    if plan.form==Plan.Form.FREE:
        Floater.publish(root)
        Life.publish(root,crystals.glass.positions,[bed.ore.positions]+solids)
    else:
        bed.chart.stamp(crystals.glass,3)
        sites = Sites.new()
        sites.survey(bed,crystals.glass,slice,plates,crystals.coat)
        druse.grow(plan.vein_seed,bed,plan.quartz,-hand,sites)
        if not druse.grains.positions.is_empty(): solids.append(druse.grains.positions)
        if slice: solids.append(slice.rock.positions)
        if plates: solids.append(plates.layers.positions)
        if druse.young:
            solids.append(druse.young.batch.positions)
            grown["rhodo_quartz"] = [druse.pin]
        sites.publish_rock(root,crystals.glass,solids)
        druse.reserve(root,sites)
        sites.finish(root)
    var atlas := bed.chart.texture()
    if plan.form!=Plan.Form.FREE:
        bed.finish(root,atlas)
        druse.finish(root,atlas)
    crystals.finish(root,bed,atlas)
    if slice: slice.finish(root,atlas,grade)
    if plates: plates.finish(root,atlas,grade)
    if crystals.coat: late.finish(root,bed,grade)
    weigh()
    if plan.badges.has("sprout"):
        grown["sprout"] = [late.live(root,seed_v,sites,bed,atlas,grade)]
    root.set_meta("rock_share",plan.share)
    root.set_meta("palette",plan.palette)
    root.set_meta("astra_palette",plan.palette.capitalize())
    root.set_meta("composition",Plan.LAYOUT[plan.form])
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",grown)
    var tint := [Color("58335a"),Color("354975"),Color("763554")]
    var glow: Color = tint[bed.kind].lerp(Color("87435f"),0.36*grade)
    if plan.form==Plan.Form.LACE: glow = Color("6b394b")
    if plan.form==Plan.Form.ROSE: glow = Color("4c3359")
    if plan.form==Plan.Form.WINGS: glow = Color("2c4d69")
    root.set_meta("glow",glow)
    return root

# Sum signed tetrahedra of closed deposits before any card effects.
# Unscaled mineral and rock volumes are kept separate for valuation.
func weigh() -> void:
    var spar := crystals.glass.volume()+druse.grains.volume()+late.grains.volume()
    if slice: spar += slice.rock.volume()
    if plates: spar += plates.layers.volume()
    var quartz := druse.young.batch.volume() if druse.young else 0.0
    var host := bed.ore.volume()
    var bounds := AABB()
    for part: MeshInstance3D in root.get_children():
        var box := part.transform*part.get_aabb()
        bounds = bounds.merge(box) if bounds.has_volume() else box
    root.set_meta("mass",{rock=host*1.47,min=spar*0.85+quartz,span=bounds.get_longest_axis_size(),
            units=host*1.47*2.7+spar*0.85*3.7+quartz*2.65})

# A carbonate saddle. Successive thin tablets split along two directions
# of the same inclined spine, each exposing a lip beyond the previous one.
func saddle() -> void:
    var angle := hand*rng.randf_range(0.27,0.51)
    var basis := Basis.from_euler(Vector3(-0.19,hand*0.36,angle))
    var size := rng.randf_range(0.477,0.569)
    var seat := Vector3.ZERO
    seat.y = bed.bed_at(0,0)+0.138
    var count := rng.randi_range(8,10)
    for k in count:
        var i := count-1-k
        var t := float(i)/(count-1.0)
        var sweep := 2.0*t-1.0
        var tilt := Vector3(0.32*sweep,hand*(t-0.31)*1.48,-angle*sweep*0.68)
        var aspect := Vector3(1.0,0.223+0.022*cos(t*PI),0.84+0.13*sweep)
        var hull := crystals.rhomb(0.145,aspect)
        var p := Vector3(0.163*hand*sweep*sweep,0.125*i,-0.047*cos(t*PI))
        var breadth := size*(0.88+0.12*cos(5.1*t))*rng.randf_range(0.86,1.122)
        p.z += rng.randf_range(-0.071,0.073)
        crystals.add(hull,seat+basis*p,basis*Basis.from_euler(tilt),breadth)
    # The common spine grows through the centres of the opposed tabs;
    # even the thinnest pair can no longer end up tip to tip in air.
    var rise := 0.125*(count-1)
    var spine := crystals.rhomb(0.036,Vector3(1.0,(rise+0.48)/0.38,0.79))
    crystals.damage = 0
    crystals.add(spine,seat+basis*Vector3(0.062*hand,0.5*rise-0.108,-0.021),basis,0.19)
    crystals.damage = damage
    for i in 3:
        var x := hand*(0.26+0.164*i)
        planted(x,0.21,0.159-0.023*i,Vector3(-0.29,0.53,0.32),Vector3.ONE,0.48)

func free_growth() -> void:
    var breadth := rng.randf_range(0.417,0.539)
    Floater.grow(rng,free_body,1.94,breadth,rng.randi_range(1,4))

func free_body(foot: Vector3, axis: Vector3, length_v: float, radius: float,
        roll: float, _two_ends: bool) -> void:
    var orient := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    var aspect := Vector3(1.0,length_v/(2.0*radius),0.86)
    var h := crystals.rhomb(0.136,aspect)
    crystals.add(h,foot+axis*length_v*0.5,orient,radius)

func planted(x: float, z: float, size: float, rotation: Vector3, aspect: Vector3, sink: float) -> int:
    var h := crystals.rhomb(rng.randf_range(0.122,0.16),aspect)
    var frame := Basis.from_euler(rotation)
    h.intersect()
    var extent: float = h.support(frame.transposed()*Vector3.DOWN)
    var y := maxf(bed.strike*x-0.18,bed.bed_at(x,z))+extent*(1.0-sink)*size
    return crystals.add(h,Vector3(x,y,z),frame,size)

func cabinet() -> void:
    var x := -hand*rng.randf_range(0.13,0.24)
    var angle := Vector3(rng.randf_range(-0.47,0.26),hand*rng.randf_range(-0.91,-0.12),
            hand*rng.randf_range(-0.85,-0.31))
    planted(x,-0.069,rng.randf_range(0.485,0.567),angle,
            Vector3(1.0,rng.randf_range(0.94,1.11),rng.randf_range(0.78,1.04)),0.45)
    var x2 := hand*rng.randf_range(0.41,0.57)
    planted(x2,0.17,rng.randf_range(0.218,0.344),Vector3(-0.48,hand*0.65,hand*0.37),
            Vector3(1.0,1.0,0.93),0.50)
    for i in rng.randi_range(2,5):
        var px := x2+rng.randf_range(-0.41,0.31)
        var pz := rng.randf_range(0.25,0.47)
        if bed.bed_at(px,pz)< -0.29: continue
        planted(px,pz,rng.randf_range(0.074,0.171),
                Vector3(rng.randf_range(-0.26,0.4),rng.randf(),rng.randf()),Vector3.ONE,0.56)

func pinions() -> void:
    plates = Petals.new(rng.randi(),true)
    plates.damage = damage
    plates.wings(hand)
    bed.chart.stamp(plates.layers,3)
    var center := Vector3(rng.randf_range(-0.34,0.197),hand*rng.randf_range(0.29,0.64),hand*rng.randf_range(0.407,0.821))
    planted(0,0.065,rng.randf_range(0.351,0.413),center,Vector3(0.91,1.083,0.862),0.404)
    for i in 4:
        var x := (1.0 if i%2==0 else -1.0)*rng.randf_range(0.28,0.57)
        var z := rng.randf_range(0.17,0.34)
        planted(x,z,rng.randf_range(0.118,0.201),Vector3(-0.23,x,-0.72),Vector3.ONE,0.54)

func bloom() -> void:
    plates = Petals.new(rng.randi())
    plates.damage = damage
    plates.rose(rng.randf_range(0.857,1.009),hand)
    bed.chart.stamp(plates.layers,3)
    planted(0,-0.13,0.349,Vector3(-0.25,0.62,hand*0.39),Vector3.ONE,0.48)
    for i in 3:
        var px := hand*(0.39+0.125*i)
        planted(px,rng.randf_range(0.18,0.33),rng.randf_range(0.11,0.205),
                Vector3(-0.19,rng.randf(),-0.64*hand),Vector3.ONE,0.51)

func polished() -> void:
    slice = Lace.new()
    slice.damage = damage
    slice.build(rng.randi(),hand,bed)
    # Transparent daughter crystals cluster against the cloudy cut.
    var x := hand*rng.randf_range(0.39,0.61)
    var z := rng.randf_range(0.25,0.39)
    planted(x,z,rng.randf_range(0.19,0.278),Vector3(-0.15,hand*0.52,0.64),Vector3.ONE,0.42)
    for i in rng.randi_range(2,5):
        var px := x+rng.randf_range(-0.31,0.28)
        var pz := z+rng.randf_range(-0.17,0.18)
        if bed.bed_at(px,pz)< -0.21: continue
        planted(px,pz,rng.randf_range(0.083,0.146),
                Vector3(-0.39,rng.randf(),-hand*0.65),Vector3.ONE,0.56)

# An inclined fissure exposing a staircase of intergrown rhombs. Most
# inherit a common lattice, a cross-cutting vein sits on the low side.
func ledge() -> void:
    var fall := rng.randf_range(0.17,0.63)
    var azimuth := rng.randf_range(0.25,0.71)
    var pitch := rng.randf_range(-0.38,0.18)
    var sizes := [rng.randf_range(0.354,0.461),rng.randf_range(0.263,0.39),
            rng.randf_range(0.189,0.314),rng.randf_range(0.139,0.242)]
    for i in 4:
        var x := hand*(0.368-0.339*i+rng.randf_range(-0.086,0.079))
        var z := -0.142+0.073*i+rng.randf_range(-0.107,0.103)
        var s := float(sizes[i])
        var angle := Vector3(pitch+rng.randf_range(-0.238,0.234),
                hand*(azimuth+rng.randf_range(-0.234,0.27)),hand*(fall+rng.randf_range(-0.19,0.17)))
        planted(x,z,s,angle,Vector3(1.0,rng.randf_range(0.95,1.31),0.88-0.043*i),0.402+0.038*i)
    var counter := Vector3(-0.33,hand*rng.randf_range(-0.68,-0.23),-hand*rng.randf_range(0.43,0.75))
    for k in rng.randi_range(2,4):
        var x := hand*(0.33-k*0.215+rng.randf_range(-0.04,0.093))
        var z := rng.randf_range(0.26,0.46)
        if bed.bed_at(x,z)< -0.31: continue
        planted(x,z,rng.randf_range(0.12,0.213),counter,Vector3.ONE,0.47)
        counter.z += rng.randf_range(-0.26,0.25)
        counter.y += 0.143*hand

func lance(point: Vector3, axis: Vector3, height: float, half_width: float) -> int:
    var h := height/(2.0*half_width)
    var hull := crystals.tooth(h,rng.randf_range(0.73,1.04),rng.randf_range(0.206,0.418))
    var frame := Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis(Vector3.UP,rng.randf()*TAU)
    var intercept := bed.bed_at(point.x,point.z)
    point.y = maxf(intercept,bed.strike*point.x-0.13)
    var center := point+axis.normalized()*(0.5*height-minf(0.21,0.29*height))
    return crystals.add(hull,center,frame,half_width)

func fangs() -> void:
    var rake := rng.randf_range(0.077,0.26)
    var focus := Vector3(hand*rng.randf_range(-0.17,0.04),0,-0.093)
    var height := rng.randf_range(1.46,1.84)
    lance(focus,Vector3(hand*rake,1,-0.035),height,rng.randf_range(0.272,0.357))
    for i in 4:
        var side := hand if i%2==0 else -hand
        var outward := rng.randf_range(0.39,0.68)+(0.55 if i>=2 else 0.0)
        var length_v := height*rng.randf_range(0.678,0.87)*(0.72 if i>=2 else 1.0)
        var az := rng.randf_range(-0.22,0.16) if i<2 else rng.randf_range(0.05,0.38)
        var site := focus+Vector3(side*(0.14+0.035*i),0,az)
        var direction := Vector3(side*outward,1,az*1.29)
        lance(site,direction,length_v,length_v*rng.randf_range(0.13,0.214))
    for i in rng.randi_range(4,8):
        var side := rng.randf_range(-0.48,0.52)
        var p := Vector3(side,0,rng.randf_range(0.12,0.38))
        var axis := Vector3(side*1.59+rng.randf_range(-0.18,0.16),1,rng.randf_range(0.13,0.76))
        var length_v := rng.randf_range(0.34,0.96)
        lance(p,axis,length_v,length_v*rng.randf_range(0.13,0.198))
