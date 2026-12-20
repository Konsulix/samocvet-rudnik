extends RefCounted

const TITLE := "Amethyst"
const Batch := preload("res://scripts/astra/batch.gd")
const Quartz := preload("res://scripts/astra/quartz.gd")
const Associates := preload("res://scripts/astra/associates.gd")
const Crescent := preload("res://scripts/astra/crescent.gd")
const Agate := preload("res://scripts/astra/agate.gd")
const Garden := preload("res://scripts/astra/garden.gd")

const Sites := preload("res://scripts/astra/amethyst_sites.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")
const Facets := preload("res://scripts/astra/common/facets.gd")
const Druzy := preload("res://scripts/astra/common/druzy.gd")
const Silver := preload("res://scripts/astra/common/silver.gd")
const Grains := preload("res://scripts/astra/common/grains.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const ENABLE_COMPANIONS := false
# Ratio of the game's mineral estimate to the sum of crystal volumes
# for sixteen alternating amethyst druses and single-crystal finds.
const MINERAL_K := 2.57642645
const SHARED := {
    "enhydro":{"chance":0.155, "max_wear":1.0, "min_light":0.2, "grade":0.87, "height":0.54},
    "anomaly":{"chance":0.136, "tint":Vector3(0.90,0.64,1.0), "scale":1.24,
        "density":0.98, "cubic":false, "shift":0.64},
    "chlorite":{"chance":0.119, "zone":0.397, "flakes":true, "height":0.435},
    "limonite":{"chance":0.125, "tint":Vector3(1.09,0.94,0.75), "density":0.88, "height":1.21},
    "druzy":{"chance":0.115, "scale":1.23, "density":0.062, "slope":-0.09,
        "front":0.18, "tint":Vector3(0.87,0.77,1.0), "bounce":0.38},
    "silver":{"chance":0.12, "scale":0.93, "clusters":4, "shine":0.89, "bounce":0.47}
}

enum Habit { FAN, TWINS, CATHEDRAL, SCEPTRE, CRESCENT }
enum Zone { VIOLET, AMETRINE, AURORA, PHANTOM, RUTILE }

var integ := 100
var spread := 1.0
var moon: Crescent
var carpet := Batch.new()
var facets: Array[Facets] = []
var leader_height: float
var common: Array[String] = []
var anomaly := -1.0
var associates: Associates
var companion := 1.0
var rng := RandomNumberGenerator.new()
var buds := RandomNumberGenerator.new()
var stone: Agate
var clear := Batch.new()
var glass := Batch.new()
var shards := Batch.new()
var genes := {}
var grown := {}
var habit := Habit.FAN
var zone := Zone.VIOLET
var grape := 0.5
var mirror := 1.0
# Capsules of the larger crystals for local contact shading.
var ends := PackedInt32Array()
var source := PackedVector3Array()
var spine := PackedVector3Array()
var radii := PackedFloat32Array()

static func rock_share(seed_v: int) -> Dictionary:
    return RockShare.roll(seed_v ^ 0x426dad93,Vector3(0.24,0.46,0.66))

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._make(seed_v,opts)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low, high)

func _badge(key: String, title: String, p: Vector3, n: Vector3) -> void:
    genes[key] = title
    grown[key] = [[p, n.normalized()]]

func _make(seed_v: int, opts: Dictionary) -> Node3D:
    integ = clampi(int(opts.get("integ",100)),0,100)
    var share := rock_share(seed_v)
    spread = 1.10 if share.kind=="compact" else (1.36 if share.kind=="medium" else 1.67)
    rng.seed = seed_v ^ 0x45ca3d25
    buds.seed = seed_v ^ 0x7d1b5472
    var a := rng.randf()
    if a < 0.16:
        habit = Habit.TWINS
    elif a < 0.33:
        habit = Habit.CATHEDRAL
    elif a < 0.44:
        habit = Habit.SCEPTRE
    elif a < 0.515:
        habit = Habit.CRESCENT
    a = rng.randf()
    if a < 0.14:
        zone = Zone.AMETRINE
    elif a < 0.24:
        zone = Zone.AURORA
    elif a < 0.38:
        zone = Zone.PHANTOM
    elif a < 0.42:
        zone = Zone.RUTILE
    grape = _f(0.0, 0.95)
    mirror = 1.0 if rng.randf() > 0.5 else -1.0
    associates = Associates.new(seed_v)
    companion = associates.rng.randf()
    var picks := RandomNumberGenerator.new()
    picks.seed = seed_v ^ 0x4ab26ef1
    var quartzite := picks.randf()<0.31 and habit!=Habit.CRESCENT
    common = Inclusions.draw(picks,SHARED,0.0,Vector3(1.5,2.38,0.56),zone==Zone.VIOLET)
    # A single focal inclusion leaves the earlier zoning and silk readable.
    if zone==Zone.RUTILE:
        common.erase("enhydro")
        common.erase("chlorite")
    if "enhydro" in common or "anomaly" in common: common.erase("chlorite")
    if "enhydro" in common: common.erase("anomaly")
    var root: Node3D = Enhydro.new() if "enhydro" in common else Node3D.new()
    root.name = TITLE
    root.set_meta("rock_share",share)
    root.set_meta("rock_kind","quartzite" if quartzite else "agate")
    var garden: Garden
    if habit == Habit.CRESCENT:
        _cavity(root)
    else:
        stone = Agate.new(rng, _f(1.11, 1.34))
        _spires()
        _contacts()
        if ENABLE_COMPANIONS and companion < 0.19:
            _badge("pyrite", "Pyrite", associates.pyrite(stone,mirror),Vector3(0,0.65,1))
        elif ENABLE_COMPANIONS and companion < 0.34:
            _badge("rosettes", "Snow roses", associates.rosettes(stone,mirror),Vector3(0,0.52,1))
        # Extend only the bed, after placing the original spires.
        stone.width *= spread
        stone.depth *= spread
        stone.make(root,rng,quartzite)
        garden = Garden.new(seed_v,stone,associates,source,spine,radii)
        garden.grow(root)
        if garden.id != "":
            _badge(garden.id,garden.label,garden.marker,garden.normal)
        if garden.with_moss and garden.id == "mushrooms":
            var cover := Garden.new(seed_v ^ 0x593a,stone,associates,source,spine,radii)
            cover.grow(root,garden.reserved)
            if cover.id=="moss":
                _badge(cover.id,cover.label,cover.marker,cover.normal)
        _druse(garden)
    associates.finish(root)
    while genes.size()+common.size()>5:
        common.remove_at(0 if common[0]!="enhydro" else 1)
    var bed := stone.batch if stone else moon.batch
    var host := stone.material if stone else moon.material
    var phase := stone.phase if stone else moon.phase
    _interior(root,picks)
    Inclusions.iron(host,SHARED.limonite if "limonite" in common else {})
    _surface(root,seed_v,bed,phase)
    var mask := PackedVector4Array()
    var axes := PackedVector4Array()
    for i in 12:
        if i < radii.size():
            var p := source[i]
            var d := spine[i]
            mask.push_back(Vector4(p.x,p.y,p.z,radii[i]))
            axes.push_back(Vector4(d.x,d.y,d.z,1.0/maxf(0.0001,d.length_squared())))
        else:
            mask.push_back(Vector4.ZERO)
            axes.push_back(Vector4.ZERO)
    if garden and garden.marble:
        garden.marble.set_shader_parameter("bases",mask)
        garden.marble.set_shader_parameter("axes",axes)
        garden.marble.set_shader_parameter("count",mini(12,radii.size()))
        garden.marble.set_shader_parameter("grape",grape)
        garden.marble.set_shader_parameter("zone",zone)
    var mat := _stone_material("amethyst")
    mat.set_shader_parameter("bases",mask)
    mat.set_shader_parameter("axes",axes)
    mat.set_shader_parameter("count",mini(12,radii.size()))
    mat.set_shader_parameter("geode",habit == Habit.CRESCENT)
    mat.set_shader_parameter("rock_map",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
    if stone:
        mat.set_shader_parameter("incline",stone.tilt)
        mat.set_shader_parameter("bed_size",Vector2(stone.width,stone.depth))
        mat.set_shader_parameter("quartzite",quartzite)
    mat.set_shader_parameter("phase",phase)
    mat.set_shader_parameter("chlorite_height",SHARED.chlorite.height)
    Inclusions.bind(mat,genes,mirror,anomaly,SHARED)
    if root is Enhydro:
        mat.set_shader_parameter("water_level",_water_level())
        root.seal(mat)
    var cuts := PackedVector4Array()
    cuts.resize(24)
    for i in mini(12,facets.size()):
        var gem := facets[i]
        for j in gem.planes.size()-gem.aged:
            var plane := gem.planes[gem.aged+j]
            var n := plane.normal
            cuts[i*2+j] = Vector4(n.x,n.y,n.z,plane.d)
    mat.set_shader_parameter("cuts",cuts)
    var opaque := _stone_material("shards")
    carpet.finish(root,"Druse",opaque,"druse")
    shards.finish(root,"Prisms",opaque,"crystal")
    glass.finish(root,"Quartz",mat,"crystal")
    clear.set_mass(root,bed,MINERAL_K,2.7)
    root.set_meta("astra_genes", genes)
    root.set_meta("grown", grown)
    root.set_meta("glow", Color("774acb").lerp(Color("ac418a"), grape * 0.72))
    return root

# Strike in the prism's own frame. Keep a sealed core in the leading
# prism and leave the shorter sceptre's collar attached to its stem.
func _breaks(frame: Basis, h: float, index: int, seed_r: float) -> Array[Plane]:
    var cuts: Array[Plane] = []
    if integ>=88 or (index>1 and (integ>=50 or seed_r<0.44)): return cuts
    var side := mirror if index==0 else -mirror
    var toward := frame.transposed()*Vector3(0.73*side,0.0,1.0)
    toward = toward.slide(Vector3.UP).normalized()
    var loss := (88-integ)/18.0
    var slope := 0.63
    var level := h-0.18-0.24*loss
    if integ<50:
        slope = 0.22+0.12*seed_r
        level = h*(0.56+0.135*integ/50.0 if index==0 else 0.35+0.26*seed_r)
        level = maxf(1.37,level)
    elif integ<70:
        level = h-minf(0.34*h,0.88+(70-integ)*0.024)
        slope = 0.86
    var n := Vector3.UP+toward*slope
    cuts.append(Plane(n.normalized(),level/n.length()))
    if integ<70:
        n = Vector3.UP+toward.rotated(Vector3.UP,side*1.94)*0.57
        cuts.append(Plane(n.normalized(),(level+0.15)/n.length()))
    return cuts

func _water_level() -> float:
    return leader_height*(0.397 if integ<50 else SHARED.enhydro.height)

func _interior(root: Node3D, picks: RandomNumberGenerator) -> void:
    var gem := facets[0]
    var axis := gem.frame.y
    var front := Vector3.BACK.slide(axis).normalized()
    var h := leader_height*gem.radius
    if root is Enhydro:
        var level := _water_level()
        var center := gem.center+axis*level*gem.radius
        var bounds: Array[Plane] = []
        for plane in gem.planes:
            var offset := plane.d-level*plane.normal.y
            if offset>0.04:
                bounds.append(Plane(gem.frame*plane.normal,offset-0.014))
        root.shape(bounds,gem.radius,SHARED.enhydro.grade,grape,mirror,gem.frame)
        var aim: Vector3 = center+root.origin*gem.radius
        var view := Vector3(0,0.21,1)
        var depth := INF
        for plane in bounds:
            if view.dot(plane.normal)>0.001:
                depth = minf(depth,-plane.distance_to(root.origin)/view.dot(plane.normal))
        _badge("enhydro","Enhydro",aim+view*depth*gem.radius,front)
    if "anomaly" in common:
        anomaly = picks.randf()
        _badge("anomaly","Eclipse",gem.center+axis*h*0.49+front*gem.radius*0.88,front)
    if "chlorite" in common:
        var rise: float = SHARED.chlorite.height*h
        _badge("chlorite","Chlorite",gem.center+axis*rise+front*gem.radius*0.88,front)
    if "limonite" in common:
        _badge("limonite","Limonite",source[0]+axis*gem.radius*0.91+front*gem.radius*0.88,front)

func _surface(root: Node3D, seed_v: int, bed: Batch, phase: float) -> void:
    var lip := stone.lip if stone else PackedVector3Array()
    var sites := Sites.new(seed_v,bed,lip,associates.seats,clear,carpet)
    var grains := Batch.new()
    if "druzy" in common:
        var windows := {}
        for key in grown: windows[key] = grown[key][0][0]
        var coat := Druzy.new(seed_v,grains,facets,windows,SHARED.druzy,sites.reserved,sites.front)
        if not coat.pin.is_empty(): _badge("druzy","Druzy",coat.pin[0],coat.pin[1])
    if "silver" in common:
        var thickness := stone.drop if stone else 0.68
        var strike := -stone.tilt if stone else -0.21
        var ore := Silver.new(seed_v,grains,SHARED.silver,bed,Basis.IDENTITY,thickness,
                strike,phase,sites.reserved,sites.front)
        if not ore.pin.is_empty(): _badge("silver","Silver",ore.pin[0],ore.pin[1])
    if not grains.positions.is_empty():
        var cores := PackedVector4Array()
        for i in mini(10,radii.size()):
            var p := source[i]+spine[i]*0.55
            cores.append(Vector4(p.x,p.y,p.z,radii[i]))
        var tint := Vector3(0.26+grape*0.29,0.09,0.79)
        var mat := Grains.material(cores,tint,SHARED.druzy,SHARED.silver)
        mat.set_shader_parameter("strata",Basis.IDENTITY)
        mat.set_shader_parameter("phase",phase)
        mat.set_shader_parameter("stone",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
        mat.set_shader_parameter("relief",load("res://assets/astra/inclusions.png"))
        Inclusions.iron(mat,SHARED.limonite if "limonite" in common else {})
        Grains.finish(root,grains,mat)
    sites.publish(root,grains)

func _stone_material(key: String) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/" + key + ".gdshader")
    mat.set_shader_parameter("veils",load("res://assets/astra/inclusions.png"))
    mat.set_shader_parameter("grape",grape)
    mat.set_shader_parameter("zone",zone)
    return mat

func _tint(kind := 0, depth := 0.93, light := 1.0) -> Color:
    return Color(rng.randf(), kind / 8.0, depth, light)

func _spire(site: Vector3, direction: Vector3, length: float, radius: float, leader := false) -> void:
    var shaft := direction.normalized()
    var buried := minf(0.31, radius * 0.67 + 0.027)
    var start := site - shaft * buried
    length += buried
    var roll := _f(0.0, TAU)
    var foot := start
    var h := length
    var mantle := habit == Habit.SCEPTRE and (leader or radius > 0.24 and length > 1.3)
    if mantle:
        Quartz.grow(clear, rng, start, shaft, length * 0.81, radius * 0.59, roll, _tint(1,0.89))
        h = minf(length * 0.68, radius * 3.65)
        foot = start + shaft * (length - h)
    var skin := _tint(2 if leader else 0, _f(0.84, 1.0))
    var gem := Facets.new(foot,Quartz.basis(shaft,roll),radius)
    var cuts := _breaks(gem.frame,h/radius,facets.size(),skin.r)
    var tip := Quartz.grow(clear,rng,foot,shaft,h,radius,roll,skin,true,mantle,gem,cuts)
    facets.append(gem)
    if leader: leader_height = h/radius
    if mantle:
        _collar(foot,shaft,radius,roll)
    if ENABLE_COMPANIONS and leader and companion >= 0.34 and companion < 0.45:
        var point := associates.spirit(clear,foot,shaft,h,radius,roll)
        _badge("spirit","Spirit",point,Vector3.BACK)
    ends.push_back(clear.positions.size())
    source.push_back(start)
    spine.push_back(tip - shaft * radius * (0.15 if not cuts.is_empty() else 0.82) - start)
    radii.push_back(radius)
    if leader:
        var front := Vector3.BACK.slide(shaft).normalized()
        var mark := foot + shaft * (h * (0.44 if integ<50 else 0.58)) + front * radius * 0.91
        match habit:
            Habit.TWINS: _badge("twins", "Twins", tip, shaft)
            Habit.CATHEDRAL: _badge("cathedral", "Cathedral", tip, shaft)
            Habit.SCEPTRE: _badge("sceptre", "Sceptre", foot + shaft * radius * 0.7 + front * radius * 0.9, front)
        match zone:
            Zone.AMETRINE: _badge("ametrine", "Ametrine", mark - shaft * h * 0.18, front)
            Zone.AURORA: _badge("aurora", "Aurora", mark + shaft * h * 0.26, front)
            Zone.PHANTOM: _badge("phantom", "Phantom", mark, front)
            Zone.RUTILE: _badge("rutile", "Sun silk", mark, front)

func _collar(foot: Vector3, shaft: Vector3, radius: float, roll: float) -> void:
    var frame := Quartz.basis(shaft,roll)
    var start := buds.randf_range(0, TAU)
    for i in buds.randi_range(3,5):
        var a := start + 0.77 * i
        var ray := frame.x * cos(a) + frame.z * sin(a)
        var r := radius * buds.randf_range(0.18,0.34)
        var site := foot + ray * 0.43 * radius - shaft * radius * buds.randf_range(0.32,0.85)
        var axis := (shaft + ray * buds.randf_range(0.35,0.62)).normalized()
        var tint := Color(buds.randf(),0,buds.randf_range(0.41,0.77),0.84)
        Quartz.grow(clear,buds,site,axis,radius * buds.randf_range(1.34,2.0),r,roll,tint)

# A crowd of slender neighbours fans out over a shallow arc. With more
# space the central prism grows wider, and the lateral shoots stay low.
func _fan(height: float, breadth: float) -> void:
    var density := _f(0.0,1.0)
    var incline := _f(-0.49,0.65)
    var opening := _f(0.48,1.02)
    var rise := _f(0.84,1.18) * lerpf(1.13,0.75,density)
    var wide := lerpf(1.31,0.55,density)
    var width := clampf(breadth * wide,0.207,0.58)
    # A rim of frost needs a broad shoulder above, and clear of, the side tips.
    var frosted := companion >= 0.34 and companion < 0.45
    if frosted:
        incline *= 0.47
        opening = 0.79 + opening*0.39
        rise = lerpf(1.05,1.14,density)
        density = lerpf(0.66,0.93,density)
    var center := mirror * incline
    var x := -center * 0.53
    var root := stone.point(x,_f(-0.2,0.04))
    var axis := Vector3(sin(center),cos(center),_f(-0.11,0.17))
    _spire(root,axis,height * rise,maxf(0.447,width) if frosted else width,true)
    var shoots := roundi(1.35 + 7.5*density)
    var slope := 0.19 * sin(stone.phase * 4.7)
    var left := clampi(roundi(shoots*(0.5+0.38*center)),1,maxi(1,shoots-1))
    for j in shoots:
        var sign_x := -1.0 if j < left else 1.0
        var k := j+1 if j < left else j-left+1
        var steps := left if j < left else shoots-left
        var u := (k+_f(-0.21,0.13))/steps
        var bearing := center + (sign_x*opening - 0.56*center)*u
        var stem := x + (sign_x*0.62 - x)*u
        var site := stone.point(stem,-0.188 + _f(-0.235,0.22) + 0.074*u)
        var dir := Vector3(sin(bearing),cos(bearing),_f(-0.38,0.16))
        var share := lerpf(0.38,1.04,smoothstep(0.0,0.76,density))
        var h := height*rise*share*_f(0.58,1.12)*(1.0-(0.22+sign_x*slope)*u)
        var r := minf(0.29*h,width*_f(0.58,0.97))
        if frosted:
            h *= 0.81
            r = minf(r,0.214)
        _spire(site,dir,h,r)
    # A shorter, receding growth keeps the group interesting from behind.
    var back := stone.point(_f(-0.2,0.19),-0.46)
    _spire(back,Vector3(_f(-0.45,0.45),1,-_f(0.44,0.89)),height*_f(0.35,0.67),width*0.61)

func _spires() -> void:
    var height := _f(1.91, 2.58)
    var breadth := _f(0.33, 0.52)
    var main := stone.point(-mirror * _f(0.10, 0.27), _f(-0.25, 0.04))
    var axis := Vector3(-mirror * _f(0.04, 0.37), 1.0, _f(-0.13, 0.15)).normalized()
    match habit:
        Habit.TWINS:
            var turn := _f(0.53, 0.74)
            axis = Vector3(-mirror * sin(turn), cos(turn), _f(-0.17, 0.06))
            _spire(stone.point(-0.034 * mirror, -0.07), axis, height * 0.91, breadth, true)
            _spire(stone.point(0.038 * mirror, 0.015), Vector3(mirror * cos(turn), sin(turn), 0.09),
                    height * _f(0.69,0.95), breadth * _f(0.77,1.08))
            _spire(stone.point(0.04, -0.43), Vector3(0.09,1,-0.33), height * 0.53, breadth * 0.60)
        Habit.CATHEDRAL:
            height *= 1.12
            breadth = _f(0.45,0.62)
            main = stone.point(0, -0.08)
            _spire(main, axis, height, breadth, true)
            for i in 7:
                var a := TAU * (i + _f(-0.15,0.15)) / 7.0
                var away := Vector3(cos(a),0,sin(a))
                var foot := main + away * breadth * _f(0.74,1.03)
                foot = stone.point(foot.x,foot.z)
                var extent := _f(0.45,0.85) - 0.22 * maxf(0,away.z)
                _spire(foot, axis + away * _f(0.015,0.14), extent * height, breadth * _f(0.34,0.63))
        # Rutile needs a clear view of one tall prism.
        Habit.FAN when zone != Zone.RUTILE:
            _fan(height,breadth)
        _:
            _spire(main, axis, height, breadth, true)
            _spire(stone.point(mirror * 0.29, -0.12), Vector3(mirror * _f(0.27,0.82), 1, _f(-0.22,0.26)),
                    height * _f(0.56,0.91), breadth * _f(0.66,1.03))
            _spire(stone.point(-0.48 * mirror, 0.03), Vector3(-mirror * _f(0.69,1.58), 1, 0.3),
                    height * _f(0.36,0.60), _f(0.18,0.29))
            _spire(stone.point(mirror * 0.14, -0.46), Vector3(mirror * _f(-0.2,0.3), 1, -0.5),
                    height * _f(0.39,0.72), breadth * 0.65)
    var count := rng.randi_range(5,9)
    for i in count:
        var a := (i + _f(-0.31,0.31)) * TAU / count
        var root := stone.rim(a, _f(0.31,0.60))
        var d := Vector3(cos(a),_f(0.80,1.69),sin(a))
        var size := _f(0.42, 0.98) * (1.0 - 0.23 * maxf(0,sin(a)))
        _spire(root, d, size, size * _f(0.16,0.31))

func _exposure(p: Vector3, n: Vector3, ignore: int = -1) -> float:
    var shade := 0.0
    for i in radii.size():
        if ignore == i:
            continue
        var v := p - source[i]
        var s := spine[i]
        var delta := s * clampf(s.dot(v) / s.length_squared(), 0.0, 1.0) - v
        var radius := radii[i]
        var width := 0.13 + radius * 0.75
        if delta.length_squared() > (radius + width) * (radius + width):
            continue
        var dist := delta.length()
        var falloff := 1.0 - smoothstep(radius * 0.72, radius + width, dist)
        var toward := maxf(0.0, n.dot(delta) / maxf(0.001,dist))
        shade += falloff * (0.84 + 1.75 * toward)
    return 0.22 + 0.78 / (1.0 + shade)

func _contacts() -> void:
    var owner := 0
    var colors := clear.tints
    for i in clear.positions.size():
        if i >= ends[owner]:
            owner += 1
        colors[i].a *= _exposure(clear.positions[i], clear.normals[i], owner)

    # Only the largest cells transmit light. Keep the opaque carpet and
    # secondary prisms in the depth buffer, with one surface for clear quartz.
    var start := 0
    var translucent := 0
    for i in ends.size():
        var last := ends[i]
        var target := shards
        if i == 0 or (radii[i] > 0.206 and spine[i].length() > 0.91 and translucent < 5):
            target = glass
            translucent += 1
            for j in range(start,last):
                clear.coords[j].x += 2.0*i
        target.positions.append_array(clear.positions.slice(start,last))
        target.normals.append_array(clear.normals.slice(start,last))
        target.tints.append_array(clear.tints.slice(start,last))
        target.coords.append_array(clear.coords.slice(start,last))
        target.optical.append_array(clear.optical.slice(4*start,4*last))
        target.rotations.append_array(clear.rotations.slice(4*start,4*last))
        start = last

func _cavity(parent: Node3D) -> void:
    moon = Crescent.new(rng, mirror)
    moon.margin = (spread-1.10)*0.82
    moon.make(parent,rng)
    _badge("crescent","Crescent",moon.profile(moon.first + 0.61,PI * 0.5),Vector3.BACK)
    var a := PI * 1.5 - _f(0.17,0.49)
    _spire(moon.seat(a,0.12),Vector3(mirror * _f(0.31,0.55),1,_f(0.12,0.23)),
            _f(1.36,1.67),_f(0.265,0.383),true)
    _spire(moon.seat(a + 0.52,-0.23),Vector3(mirror * 0.96,1,-0.32),_f(0.76,1.29),_f(0.175,0.247))
    _spire(moon.seat(a - 0.47,0.24),Vector3(-mirror * 0.1,1,0.61),_f(0.42,0.84),0.146)
    for i in 9:
        var angle := lerpf(moon.first+0.18,moon.last-0.18,(i+_f(0.03,0.97))/9.0)
        var toward := _f(-0.49,0.49)
        var axis := moon.inward(angle) + Vector3(mirror * 0.32,_f(-0.44,0.47),toward)
        var r := _f(0.079,0.148)
        _spire(moon.seat(angle,toward),axis,r * _f(2.4,4.0),r)
    _contacts()
    if ENABLE_COMPANIONS and companion < 0.34:
        var mark := moon.profile(5.36,PI * 0.59)
        if ENABLE_COMPANIONS and companion < 0.19:
            _badge("pyrite","Pyrite",associates.pyrite_on_rim(mark,mirror),Vector3.BACK)
        else:
            _badge("rosettes","Snow roses",associates.rose_on_rim(mark,mirror),Vector3.BACK)
    for i in 407:
        var angle := _f(moon.first+0.07,moon.last-0.08)
        var near := _f(-0.93,0.94)
        var site := moon.seat(angle,near)
        var r := _f(0.026,0.082) * (1.0 - 0.31 * absf(near))
        var d := (moon.inward(angle) + Vector3(_f(-0.32,0.32),_f(-0.31,0.31),near*1.35)).normalized()
        var tint := _tint(0,_f(0.4,0.99), _exposure(site + d * 1.53 * r,d) * _f(0.76,1))
        Quartz.grow(carpet,rng,site-d*0.99*r,d,r*_f(2.49,4.37),r,_f(0,TAU),tint,false)

    # Shallow crystal pockets interrupt the seam on the far side of the rind.
    for i in 5:
        var anchor := PI + (i - 2) * 0.61 + _f(-0.2,0.2)
        for j in rng.randi_range(16, 29):
            var angle := anchor + clampf(rng.randfn(0.0,0.084),-0.18,0.18)
            var site := moon.seam(angle,_f(-0.088,0.088))
            var r := _f(0.019,0.059)
            var d := (-moon.inward(angle) + Vector3(_f(-0.61,0.61),_f(-0.61,0.61),_f(-0.46,0.56))).normalized()
            Quartz.grow(carpet,rng,site-d*0.063,d,0.066+r*_f(1.47,2.4),r,_f(0,TAU),
                    _tint(0,_f(0.51,0.97),_f(0.66,0.94)),false)

func _druse(garden: Garden) -> void:
    var patches := rng.randi_range(4, 7)
    for i in patches:
        var sector := (i + rng.randf()) * TAU / patches
        var scale := _f(0.68,1.26)
        for j in rng.randi_range(17, 36):
            var a := sector + rng.randfn(0,0.32)
            var root := stone.surface(a, _f(0.51,0.91)/spread)
            if associates.crowded(root):
                continue
            var r := scale * _f(0.031,0.105)
            var axis := Vector3(cos(a) * _f(0,1.15),1,sin(a) * _f(0,1.15)).normalized()
            var length := _f(2.4,4.9) * r
            if garden.blocks(root,axis,length,r):
                continue
            Quartz.grow(carpet, rng, root - axis * (r + 0.055), axis, length + 0.066, r, _f(0,TAU),
                    _tint(0, _f(0.38,1.0), _f(0.76,0.98) * _exposure(root + axis * length * 0.6, axis)), false)
    for i in 230:
        var a := _f(0,TAU)
        var r := _f(0.018,0.055)
        var root := stone.surface(a, _f(0.60,0.94)/spread)
        if associates.crowded(root):
            continue
        var axis := Vector3(0.57 * cos(a),1,0.57 * sin(a)).normalized()
        if garden.blocks(root,axis,0.09+2.0*r,r):
            continue
        Quartz.grow(carpet, rng, root - axis * 0.076, axis, 0.09 + 2.0 * r, r, _f(0,TAU),
                _tint(1,0.92,_f(0.6,0.97) * _exposure(root, axis)), false)
