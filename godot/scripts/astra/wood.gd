## Petrified wood for the Astra card. All positions, including callout sites,
## are in specimen space. Each build owns its generators and material state.
extends RefCounted

const TITLE := "Petrified Wood"
const Recipe := preload("res://scripts/astra/wood_recipe.gd")
const Timber := preload("res://scripts/astra/wood_timber.gd")
const Druse := preload("res://scripts/astra/wood_druse.gd")
const Ancestor := preload("res://scripts/astra/wood_ancestor.gd")
const Checks := preload("res://scripts/astra/wood_checks.gd")
const Oxide := preload("res://scripts/astra/wood_oxide.gd")
const Frost := preload("res://scripts/astra/wood_frost.gd")
const Reunion := preload("res://scripts/astra/wood_reunion.gd")
const Bloom := preload("res://scripts/astra/wood_bloom.gd")

# Pith, heartwood, jasper, warm edge, chalcedony, lace, card halo (sRGB).
const PIGMENTS := ["ink","heart","jasper","honey","chalcedony","ivory"]
const FOSSILS := [
    ["1e1220","541322","b33118","ef8224","4d7193","ffddb5","803732"],
    ["101724","1b294b","147187","65b6ad","c8641f","ffdfa3","185268"],
    ["261425","641d15","bc5215","fcb734","71435d","ffeac0","824b27"],
    ["160f20","411631","8b3351","c97641","286c68","ffdbb0","673355"],
]
const CORTEX := [
    ["Iron","362227","ba7951"],
    ["Ash","2b2026","b19b86"],
    ["Slate","191622","857776"],
]

var rng := RandomNumberGenerator.new()
var root := Node3D.new()
var pieces: Dictionary[Timber,MeshInstance3D] = {}
var plan: Recipe
var volume := 0.0
var mineral_mass := 0.0
var grown := {}
var fossil := 0
var rind_type := 0
var drift: Vector2
var habit: Vector3
var years: Vector4
var coil := 0.0
var pith := Vector2.ZERO
var dusk := Vector4.ZERO
var opalescent := false
var wonder := RandomNumberGenerator.new()

static func genes(seed_v: int) -> Dictionary:
    return Recipe.new(seed_v).badges

# The fossil is the whole specimen. As on a free quartz point, a separate
# host slab would hide the reverse face. No rock, no open rock or base tag.
static func rock_share(_seed_v: int) -> Dictionary:
    return {"kind":"none","open":0.0}

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return new()._grow(seed_v,opts)

func _gene(key: String, site: Array[Vector3]) -> void:
    if plan.badges.has(key):
        grown[key] = [site]

func _weigh(units: float, density: float) -> void:
    volume += units
    mineral_mass += units*density

func _finish(log: Timber, part_name: String) -> void:
    var node := MeshInstance3D.new()
    node.name = part_name
    log.damage = plan.damage
    log.silica = plan.silica
    if plan.pebble and part_name=="Heartwood":
        log.pocket = Vector2.from_angle(2.33+0.74*drift.y)*0.43
    log.prepare()
    node.material_override = material(log)
    pieces[log] = node
    root.add_child(node)
    if log.pocket!=Vector2.ZERO:
        _pebble(log)

func material(log: Timber) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/wood.gdshader")
    mat.set_shader_parameter("mineral",load("res://assets/astra/wood_mineral.png"))
    mat.set_shader_parameter("rind",load("res://assets/astra/wood_rind.png"))
    for i in PIGMENTS.size():
        mat.set_shader_parameter(PIGMENTS[i],Color(FOSSILS[fossil][i]))
    mat.set_shader_parameter("husk",Color(CORTEX[rind_type][1]))
    mat.set_shader_parameter("weathered",Color(CORTEX[rind_type][2]))
    var pattern := years
    var shade := habit
    var offset := drift
    var age := 1.0
    if log.buried>0.0:
        age = clampf(log.width*1.35,0.12,0.88)
        offset += Vector2(log.rng.randf(),log.rng.randf())
        pattern.x = log.rng.randf()
        pattern.y = (0.5+log.rng.randi_range(0,15))/16.0
        pattern.z *= 0.41+0.67*age
        pattern.w *= 0.57+0.39*age
        shade.y = log.rng.randf_range(-1.0,1.0)
    mat.set_shader_parameter("drift",offset)
    mat.set_shader_parameter("silica",plan.silica)
    mat.set_shader_parameter("timber_axes",log.axes)
    mat.set_shader_parameter("pocket",log.pocket)
    mat.set_shader_parameter("habit",shade)
    mat.set_shader_parameter("growth",pattern)
    mat.set_shader_parameter("maturity",age)
    mat.set_shader_parameter("eye",log.knot_site)
    mat.set_shader_parameter("cleavage",log.plane)
    mat.set_shader_parameter("aperture",log.hollow)
    pith = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.055,0.26)
    if coil!=0.0 or dusk.w>0.0:
        pith *= 0.62
    mat.set_shader_parameter("pith",pith)
    mat.set_shader_parameter("coil",coil)
    if log.buried==0.0:
        var checks := Checks.new().field(log.rng.seed^0x16948,pith,log.weather)
        mat.set_shader_parameter("checks",checks)
        if dusk.w>0.0:
            var ore := Oxide.new().field(log.rng.seed^0x351b02,dusk.x)
            mat.set_shader_parameter("oxide",ore)
            mat.set_shader_parameter("dusk",dusk)
        if opalescent:
            var band := 0.724 if log.hollow>0.0 else (0.66 if log.cleft>0.0 and log.knot_site.z==0.0 else 0.56)
            mat.set_shader_parameter("opal",band)
            mat.set_shader_parameter("packing",load("res://assets/astra/wood_order.png"))
            _gene("opal",log.opal_site(band,pith))
            mat.set_shader_parameter("opal_amount",plan.percent*0.01)
            mat.set_shader_parameter("fire_nm",Recipe.WAVELENGTH[plan.fire])
            mat.set_shader_parameter("opal_origin",log.opal_origin)
    elif plan.layout=="Twig" and log.snap<0.92:
        mat.set_shader_parameter("opal",0.58)
        mat.set_shader_parameter("opal_amount",plan.percent*0.008)
        mat.set_shader_parameter("fire_nm",Recipe.WAVELENGTH[plan.fire])
        mat.set_shader_parameter("packing",load("res://assets/astra/wood_order.png"))
    return mat

# The heartwood grew round a river pebble. Its exposed dome sits in a
# matching depression with a raised collar and displaced growth rings.
func _pebble(log: Timber) -> void:
    var seat := log.cut_site(log.pocket)
    var axis := (log.axes.z-log.axes.x*log.bias.x-log.axes.y*log.bias.y).normalized()
    var across := log.axes.x.slide(axis).normalized().rotated(axis,0.22+drift.x)
    var frame := Basis(across,axis.cross(across),axis)
    var geo := Geo.sphere(1.0,56,30)
    var front := 0
    var best := -INF
    var centre := seat[0]+axis*0.085
    for i in geo.v.size():
        var p := geo.v[i]
        p *= 1.0+0.121*log.noise.get_noise_3dv(p*1.53)+0.048*log.noise.get_noise_3dv(p*4.4)
        geo.v[i] = centre+frame*(p*Vector3(0.263,0.211,0.234))
        var score := p.z+0.19*geo.v[i].z
        if score>best:
            front = i
            best = score
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/wood_pebble.gdshader")
    mat.set_shader_parameter("mineral",load("res://assets/astra/wood_mineral.png"))
    mat.set_shader_parameter("frame",frame.transposed())
    mat.set_shader_parameter("centre",centre)
    mat.set_shader_parameter("offset",drift)
    var n := MeshInstance3D.new()
    n.name = "IngrownPebble"
    n.mesh = geo.to_mesh()
    n.material_override = mat
    root.add_child(n)
    _gene("pebble",[geo.v[front],geo.normals()[front]])
    _weigh(Timber.volume_of(geo.v,geo.idx),2.61)

func _bud(log: Timber, socket: int, reach: float, broken: float) -> Timber:
    var joint := log.sockets[socket]
    var radius := joint.z*log.width
    var seat := log.side_point(joint.y,joint.x)
    var out := log.outward(joint.y,joint.x)
    var axis := (out+log.axes.z*joint.w).normalized()
    var end := seat + axis*reach*radius
    var bud := Timber.new(rng.randi(),seat-axis*radius*1.23,end,radius*0.82)
    bud.steps = 96
    bud.flare = rng.randf_range(0.28,0.57)
    bud.apron = 0.33
    bud.buried = 1.48
    bud.heel = 1.14
    bud.polish = broken
    bud.snap = broken
    bud.aim_cut(rng.randf_range(0.12,0.41))
    bud.bend = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.06,0.28)
    bud.twist *= 1.4
    bud.split_count = rng.randi_range(1,3)
    return bud

func _mark_wood(log: Timber) -> void:
    if opalescent and log.cleft>0.0:
        _gene(Recipe.KEYS[fossil],log.split_site())
    else:
        var target := Vector2.from_angle(2.04 if opalescent else 1.03)*0.33
        _gene(Recipe.KEYS[fossil],log.cut_site(target))

func _winter(s: float) -> void:
    # Silica sealed the sap before the ice in the heart could thaw.
    var axis := Vector3(s*rng.randf_range(0.18,0.44),rng.randf_range(0.21,0.52),1.0).normalized()
    var disk := Timber.new(rng.randi(),Vector3.ZERO,axis*rng.randf_range(0.46,0.64),1.0)
    disk.steps = 264
    disk.burl = rng.randf_range(1.02,1.51)
    disk.squash = rng.randf_range(0.90,1.07)
    disk.flare *= 0.26
    disk.twist *= 0.27
    disk.hollow = rng.randf_range(0.63,0.68)
    disk.fluted = 0.84
    disk.drift = Vector2.from_angle(rng.randf()*TAU)*0.043
    disk.split_count = rng.randi_range(2,5)
    _finish(disk,"Heartwood")
    _gene(Recipe.KEYS[fossil],disk.rim_site(0.55,1.93))
    var frost := Frost.new()
    frost.attach(wonder.randi(),root,disk,Color(FOSSILS[fossil][3]))
    _gene("winter_sap",frost.pin)
    _weigh(frost.volume,2.52)

func _bloom(s: float) -> void:
    var axis := Vector3(s*rng.randf_range(0.39,0.74),rng.randf_range(0.41,0.82),1.0).normalized()
    var bole := Timber.new(rng.randi(),Vector3.ZERO,axis*rng.randf_range(1.13,1.69),1.0)
    bole.bend = Vector2(-s*0.13,rng.randf_range(-0.15,0.12))
    bole.aim_cut(rng.randf_range(0.11,0.22))
    bole.squash = rng.randf_range(0.87,1.05)
    bole.splinter = 0.66
    bole.spall()
    var theta := bole.toward(Vector3.BACK).angle()+s*rng.randf_range(-0.65,0.63)
    var out := bole.axes.x*cos(theta)+bole.axes.y*sin(theta)
    bole.socket(rng.randf_range(0.32,0.57),out,rng.randf_range(0.25,0.39),rng.randf_range(0.17,0.56))
    _finish(bole,"Heartwood")
    var crown := Bloom.new()
    crown.attach(wonder.randi(),root,bole,pith,pieces[bole].material_override)
    _weigh(crown.volume,2.58)
    if plan.stamens:
        var stamens := Druse.new()
        stamens.pollen(wonder.randi(),root,bole,pith*0.83,plan.damage)
        _weigh(stamens.volume,2.65)
    _gene("stone_bloom",crown.pin)
    _gene(Recipe.KEYS[fossil],crown.mineral_site())
    var bud := _bud(bole,0,rng.randf_range(0.99,1.69),0.06)
    _finish(bud,"Knot0")

func _round_or_bole(sign_x: float, slice: bool, spiral: bool) -> void:
    var length := rng.randf_range(1.48,2.38)
    var axis := Vector3(sign_x*rng.randf_range(0.38,0.82),rng.randf_range(0.61,1.05),rng.randf_range(0.56,0.88)).normalized()
    var sunset := plan.feature=="hidden_horizon"
    if sunset:
        length = rng.randf_range(1.05,1.56)
        axis = Vector3(sign_x*rng.randf_range(0.26,0.52),rng.randf_range(0.34,0.62),1.0).normalized()
    if slice:
        length = rng.randf_range(0.31,0.55)
        axis = Vector3(sign_x*rng.randf_range(0.27,0.5),rng.randf_range(0.25,0.66),1.0).normalized()
    var bole := Timber.new(rng.randi(),Vector3.ZERO,axis*length,1.0)
    bole.bend = Vector2(rng.randf_range(-0.22,0.22),rng.randf_range(-0.18,0.08))*minf(length,1.0)
    bole.bias = Vector2(sign_x*rng.randf_range(0.04,0.21),rng.randf_range(0.08,0.35))*minf(length,1.0)
    if slice:
        bole.burl = rng.randf_range(1.05,1.73)
        bole.steps = 264
        bole.flare *= 0.18
        bole.twist *= 0.23
        if spiral:
            coil = sign_x*bole.rng.randf_range(2.40,3.38)
            bole.burl *= 0.77
            bole.split_count = bole.rng.randi_range(2,5)
    else:
        bole.splinter = 0.56
        bole.spall()
        if sunset:
            bole.aim_cut(rng.randf_range(0.15,0.32))
            bole.squash = rng.randf_range(0.89,1.01)
            bole.split_count = rng.randi_range(1,4)
            var sun := (1.0 if drift.y<0.5 else -1.0)*rng.randf_range(0.091,0.204)
            dusk = Vector4(sun,rng.randf_range(0.139,0.211),rng.randf_range(0.115,0.168),length)
        var face := bole.toward(Vector3.BACK).angle()
        var theta := face+sign_x*rng.randf_range(-0.39,0.57)
        var out := bole.axes.x*cos(theta)+bole.axes.y*sin(theta)
        bole.socket(rng.randf_range(0.32,0.57),out,rng.randf_range(0.26,0.41),rng.randf_range(0.29,0.94))
        if rng.randf()<0.45:
            var other := theta-sign_x*rng.randf_range(1.24,2.21)
            bole.socket(rng.randf_range(0.18,0.56),bole.axes.x*cos(other)+bole.axes.y*sin(other),rng.randf_range(0.14,0.24),0.54)
    _finish(bole,"Heartwood")
    if sunset:
        var target := Vector2(dusk.x,dusk.y/1.09)+0.53*pith
        _gene("hidden_horizon",bole.cut_site(target))
        _gene(Recipe.KEYS[fossil],bole.cut_site(Vector2.from_angle(2.0)*0.762))
    else:
        _mark_wood(bole)
    if spiral:
        var a := TAU*signf(coil)*(absf(coil)*pow(0.52,0.76)+years.x)
        var target := Vector2.from_angle(a)*0.52+pith*0.73
        _gene("spiral",bole.cut_site(target))
    for i in bole.sockets.size():
        var bud := _bud(bole,i,rng.randf_range(0.48,1.52),0.08 if i==0 else 0.96)
        _finish(bud,"Knot%d"%i)

func _buttress(old: Timber, s: float, index: int) -> void:
    # Broken roots flare into the opaque wood at the foot of the fork.
    var r := old.width*rng.randf_range(0.27,0.48)
    var reach := rng.randf_range(1.37,2.44)*old.width
    var height := rng.randf_range(-0.36,0.18)
    var front := rng.randf_range(0.08,0.43)*(1.0 if index==0 else -0.78)
    var end := old.start+Vector3(s*reach,height,front)
    var heel := Timber.new(rng.randi(),old.centre(0.15),end,r)
    heel.steps = 76
    heel.flare = rng.randf_range(0.68,1.21)
    heel.apron = 0.41
    heel.heel = 1.48
    heel.buried = 2.26
    heel.split_count = rng.randi_range(1,3)
    heel.burl *= 1.13
    heel.twist *= 2.33
    heel.aim_cut(rng.randf_range(0.11,0.53))
    heel.crook(Vector3(s*rng.randf_range(-0.17,0.17),rng.randf_range(-0.28,0.24),0.05))
    heel.snap = rng.randf_range(0.58,1.05)
    _finish(heel,"Root%d"%index)

func _reunion(s: float) -> void:
    # Both cuts have room behind the pith for the returning layers. Let
    # the younger bough leave below the rip in the face of the old one.
    var gap := rng.randf_range(0.84,1.18)
    var foot := Vector3(s*rng.randf_range(-0.31,0.27),-1.99,-0.47)
    var tip := Vector3(s*gap,rng.randf_range(0.61,1.12),rng.randf_range(0.11,0.53))
    var old := Timber.new(rng.randi(),foot,tip,rng.randf_range(0.46,0.57))
    old.steps = 174
    old.apron = 0.17
    old.flare = rng.randf_range(0.21,0.46)
    old.crook(Vector3(s*rng.randf_range(-0.22,0.41),-0.08,-0.16))
    old.sweep = old.toward(Vector3(s,0.0,0.39))*rng.randf_range(-0.34,0.32)
    old.aim_cut(rng.randf_range(0.43,0.67))
    old.splinter = 0.79
    old.hew(Vector3(s*0.23,-0.21,1.0),rng.randf_range(0.23,0.42),false)
    old.spall()
    var width := old.width*rng.randf_range(0.86,1.10)
    var joint := rng.randf_range(0.24,0.35)
    old.socket(joint,Vector3(-s,0,0.11),width,0.72)
    if rng.randf()<0.57:
        old.socket(rng.randf_range(0.33,0.61),Vector3(s,0.0,0.41),old.width*0.44,0.71)
    _finish(old,"Heartwood")
    var pith_a := pith
    _gene(Recipe.KEYS[fossil],old.split_site())
    var seat := old.centre(joint-0.09)-old.outward(joint,old.plane.angle())*old.width*0.26
    var end := Vector3(-s*gap,rng.randf_range(-0.26,0.16),rng.randf_range(0.38,0.82))
    var young := Timber.new(rng.randi(),seat,end,width)
    young.steps = 156
    young.flare = rng.randf_range(0.23,0.43)
    young.heel = 1.34
    young.apron = 0.24
    young.buried = 1.23
    young.spall()
    young.aim_cut(rng.randf_range(0.43,0.70))
    young.crook(Vector3(-s*rng.randf_range(0.07,0.31),-rng.randf_range(0.06,0.34),-0.16))
    _finish(young,"Fork")
    var bridge := Reunion.new()
    bridge.attach(wonder.randi(),root,old,young,pith_a,pith,pieces[old].material_override)
    _gene("reunion",bridge.pin)
    _weigh(bridge.volume,2.58)
    if old.sockets.size()>1:
        _finish(_bud(old,1,rng.randf_range(1.20,2.38),0.43),"Spur")
    _buttress(old,s,0)
    if rng.randf()<0.52:
        _buttress(old,-s,1)

func _fork(s: float) -> void:
    var foot := Vector3(s*rng.randf_range(-0.63,0.36),-1.21,-0.56)
    var tip := Vector3(s*rng.randf_range(0.34,1.45),rng.randf_range(0.62,1.54),rng.randf_range(0.25,1.19))
    var old := Timber.new(rng.randi(),foot,tip,rng.randf_range(0.36,0.57))
    old.steps = 164
    old.flare = rng.randf_range(0.23,0.51)
    old.apron = rng.randf_range(0.08,0.31)
    old.twist *= 2.61
    old.crook(Vector3(-s*rng.randf_range(0.09,0.47),0.03,-0.11))
    old.sweep = old.toward(Vector3(s,0.0,0.26))*rng.randf_range(-0.27,0.30)
    old.aim_cut(rng.randf_range(0.38,0.69))
    old.splinter = 0.87
    old.hew(Vector3(s*rng.randf_range(-0.09,0.41),-0.24,1.0),rng.randf_range(0.23,0.49),false)
    old.spall()
    var joint := old.socket(rng.randf_range(0.24,0.57),Vector3(-s,0,0.27),old.width*rng.randf_range(0.53,1.07),0.72)
    if rng.randf()<0.68:
        old.socket(rng.randf_range(0.24,0.68),Vector3(s*1.35,0.0,rng.randf_range(0.08,0.82)),old.width*rng.randf_range(0.28,0.54),rng.randf_range(0.42,1.63))
    _finish(old,"Heartwood")
    _mark_wood(old)
    var fork := old.sockets[joint]
    # Attach the younger limb in the uncut half of the fork. Wider limbs
    # curve behind the exposed grain before they emerge from the collar.
    var join_t := maxf(0.12,fork.y-0.101)
    var back := -old.outward(join_t,old.plane.angle())
    var seat := old.centre(join_t)+back*old.width*(0.14+0.21*fork.z)
    var end := Vector3(-s*rng.randf_range(0.79,1.59),rng.randf_range(0.03,1.34),rng.randf_range(-0.10,0.94))
    end.y = maxf(end.y,seat.y+0.38)
    end.x = -s*maxf(absf(end.x),0.66-s*seat.x)
    var width := old.width*fork.z
    var other := Timber.new(rng.randi(),seat,end,width*0.81)
    other.steps = 140
    other.flare = rng.randf_range(0.27,0.69)
    other.apron = 0.31
    other.buried = 1.84
    other.heel = 1.78
    other.snap = other.rng.randf_range(0.085,0.81)
    other.spall()
    other.aim_cut(rng.randf_range(0.30,0.62))
    other.crook(Vector3(-s*rng.randf_range(0.06,0.40),rng.randf_range(-0.33,0.37),-0.06)+back*width*0.41)
    other.sweep = other.toward(Vector3.UP)*rng.randf_range(-0.15,0.21)
    if rng.randf()<0.46:
        other.socket(rng.randf_range(0.49,0.71),Vector3(-s,0,0.64),other.width*0.41,0.81)
    _finish(other,"Fork")
    if old.sockets.size()>1:
        _finish(_bud(old,1,rng.randf_range(0.64,3.54),0.71),"Spur")
    if not other.sockets.is_empty():
        _finish(_bud(other,0,rng.randf_range(0.76,3.36),0.81),"Snag")
    if rng.randf()<0.83:
        _buttress(old,s,0)
        if rng.randf()<0.52:
            _buttress(old,-s,1)

func _rift(s: float) -> void:
    var length := rng.randf_range(2.78,3.98)
    var axis := Vector3(s*rng.randf_range(0.18,0.84),1.0,rng.randf_range(0.28,0.58)).normalized()
    var split := Timber.new(rng.randi(),Vector3.ZERO,axis*length,1.0)
    split.aim_cut(rng.randf_range(0.32,0.64))
    split.flare = rng.randf_range(0.03,0.23)
    split.bend = Vector2(rng.randf_range(-0.15,0.15),rng.randf_range(-0.08,0.08))
    split.twist *= 0.63
    split.splinter = 0.94
    split.spall()
    split.hew(Vector3(s*rng.randf_range(0.14,0.72),-0.1,1.0),rng.randf_range(0.56,0.79),true)
    _finish(split,"Heartwood")
    _mark_wood(split)

func _vault(s: float, tree: bool) -> void:
    var axis := Vector3(s*rng.randf_range(0.29,0.68),rng.randf_range(0.42,0.77),1.0).normalized()
    var length := rng.randf_range(0.71,1.19)
    if tree:
        axis = Vector3(s*rng.randf_range(0.08,0.23),rng.randf_range(0.21,0.42),1.0).normalized()
        length = rng.randf_range(0.37,0.61)
    var roundel := Timber.new(rng.randi(),Vector3.ZERO,axis*length,1.0)
    roundel.steps = 256
    roundel.squash = rng.randf_range(0.90,1.12)
    roundel.hollow = rng.randf_range(0.55,0.62) if tree else rng.randf_range(0.36,0.49)
    roundel.fluted = 0.67 if tree else 1.24
    roundel.drift = Vector2.from_angle(rng.randf()*TAU)*(0.046 if tree else 0.105)
    roundel.burl = rng.randf_range(0.94,1.45)
    roundel.bias = -roundel.toward(Vector3.BACK)*(0.034 if tree else 0.16)
    roundel.flare *= 0.31 if tree else 0.69
    roundel.twist *= 0.24
    roundel.splinter = 0.19
    _finish(roundel,"Heartwood")
    _gene(Recipe.KEYS[fossil],roundel.rim_site(0.49,1.39))
    if tree:
        var living := Ancestor.new()
        living.attach(rng.randi(),root,roundel)
        _gene("ancestor",living.pin)
        _weigh(Timber.volume_of(living.vertices,living.indices),18.1)
    elif plan.companion!="":
        var guest := Druse.new()
        guest.attach(rng.randi(),root,roundel,plan.companion,plan.damage)
        _gene(plan.companion,guest.pin)
        _weigh(guest.volume,2.65)

# A slender naturally cleaved twig with a long opal window down the
# fibres. The layout itself has no badge, only its actual opal can earn one.
func _twig(s: float) -> void:
    var base := Vector3(-s*0.76,-1.62,-0.41)
    var tip := Vector3(s*rng.randf_range(0.24,0.96),1.39,0.83)
    var stem := Timber.new(rng.randi(),base,tip,rng.randf_range(0.39,0.51))
    stem.steps = 162
    stem.twist *= 1.47
    stem.flare = rng.randf_range(0.19,0.48)
    stem.bend = Vector2(s*rng.randf_range(0.36,0.72),-0.18)
    stem.sweep = Vector2(-s*0.27,0.13)
    stem.splinter = 0.89
    stem.aim_cut(rng.randf_range(0.39,0.65))
    stem.hew(Vector3(0.14*s,0.02,1.0),0.49,false)
    stem.socket(0.36,Vector3(-s,0.0,0.06),stem.width*0.49,1.09)
    stem.socket(0.67,Vector3(s,0.0,0.18),stem.width*0.41,1.56)
    _finish(stem,"Heartwood")
    _mark_wood(stem)
    for i in 2:
        var sprig := _bud(stem,i,rng.randf_range(3.43,5.46),0.12+0.48*i)
        sprig.bend *= 1.42
        _finish(sprig,"Shoot%d"%i)

func choose(sd: int, opts: Dictionary = {}) -> void:
    plan = Recipe.new(sd,opts)
    root.name = "PetrifiedWood"
    rng = plan.rng
    wonder = plan.wonder
    rind_type = plan.rind
    fossil = plan.fossil
    drift = plan.drift
    habit = plan.habit
    years = plan.years
    opalescent = plan.percent>0

func _grow(sd: int, opts: Dictionary) -> Node3D:
    choose(sd,opts)
    root.set_meta("rind",CORTEX[rind_type][0])
    root.set_meta("composition",plan.layout)
    root.set_meta("opal_percent",plan.percent)
    root.set_meta("opal_fire",Recipe.FIRES[plan.fire] if opalescent else "")
    root.set_meta("companion",plan.companion)
    root.set_meta("astra_palette",Recipe.LABELS[fossil])
    root.set_meta("astra_tint",Recipe.LABELS[fossil])
    root.set_meta("palette_key",Recipe.KEYS[fossil])
    root.set_meta("rock_share",rock_share(sd))
    root.set_meta("rock_kind","none")
    root.set_meta("kind","none")
    root.set_meta("wood_grade",plan.grade)
    var s := plan.sign_x
    match plan.feature:
        "winter_sap": _winter(s)
        "stone_bloom": _bloom(s)
        "reunion": _reunion(s)
        _:
            match plan.layout:
                "Geode","Grove": _vault(s,plan.layout=="Grove")
                "Rift": _rift(s)
                "Fork": _fork(s)
                "Twig": _twig(s)
                _: _round_or_bole(s,plan.layout=="Round",plan.feature=="spiral")
    # A branch needs the deformed surface of its parent to take root. Wait
    # until all the neighbours are known before baking the contact shadows.
    if pieces.size()>1:
        for source: Timber in pieces:
            var shade := source.occluders()
            for other: Timber in pieces:
                if other!=source:
                    other.shade_joint(shade)
    for part: Timber in pieces:
        pieces[part].mesh = part.mesh()
        _weigh(part.volume,lerpf(2.62,2.10,plan.percent*0.01))
    var bounds := AABB()
    for part: MeshInstance3D in root.get_children():
        var box := part.transform*part.mesh.get_aabb()
        bounds = bounds.merge(box) if bounds.has_volume() else box
    root.set_meta("mass",{rock=0.0,min=mineral_mass,units=volume,span=bounds.get_longest_axis_size()})
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("grown",grown)
    root.set_meta("glow",Color(FOSSILS[fossil].back()))
    return root
