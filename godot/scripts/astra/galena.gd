## Galena for the Astra card. All per-find state is local to this build.
extends RefCounted

const TITLE := "Galena"
const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Bed := preload("res://scripts/astra/galena_bed.gd")
const Accretion := preload("res://scripts/astra/galena_accretion.gd")
const InfinityOre := preload("res://scripts/astra/galena_infinity.gd")
const Wing := preload("res://scripts/astra/galena_wing.gd")
const Company := preload("res://scripts/astra/galena_company.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const Habit := Crystal.Habit
const Layout := ["interlock","citadel","octahedra","hoppers","infinity","leadwing"]
const Labels := ["Intergrowth","Citadel","Octahedra","Hoppers","Infinity","Leadwing"]

var rng := RandomNumberGenerator.new()
var stones: Array[Crystal] = []
var metal := Surface.new()
var bed: Bed
var growth: Accretion
var company: Company
var guest: int
var contact_map: ImageTexture
var genes := {}
var pins := {}
var centers := PackedVector4Array()
var spans := PackedVector4Array()
var spins := PackedVector4Array()
var layout: int
var age: float
var temper: float
var blue: bool
var side: float

static func build(seed_v: int) -> Node3D:
    return new()._make(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _tilt(x: float, y: float, z: float) -> Basis:
    return Basis.from_euler(Vector3(x,y,z) * (PI/180.0),EULER_ORDER_ZXY)

func _block(p: Vector3, b: Basis, r: float, habit := Habit.BLOCK, scale := Vector3.ONE) -> Crystal:
    var weather := age+_f(-0.15,0.16)
    var c := Crystal.new(p,b,scale*r,habit,weather,rng.randi())
    stones.append(c)
    return c

func _interlock() -> void:
    var a := _tilt(_f(8,21),-side*_f(19,38),side*_f(9,24))
    var b := _tilt(_f(-19,12),side*_f(9,35),-side*_f(14,32))
    var r := _f(.427,.546)
    _block(Vector3(-.235*side,r*.82,-.055),a,r)
    _block(Vector3(.382*side,_f(.16,.33),.13),b,r*_f(.61,.86))
    _block(Vector3(-.24*side,.125,.402),a*_tilt(3,-2,7),r*_f(.34,.55))
    _block(Vector3(.268*side,.21,-.37),b,r*_f(.48,.72))
    if rng.randf()<.65:
        _block(Vector3(-.57*side,.136,.214),b,r*_f(.30,.43))

func _citadel() -> void:
    var axis := _tilt(_f(3,14),side*_f(21,38),side*_f(4,17))
    var r := _f(.32,.435)
    var foot := Vector3(.18*side,.15,-.14)
    var h := _f(.41,.61)
    _block(foot + axis.y*h,axis,r)
    _block(foot,axis*_tilt(0,-3,2),r*1.03)
    var run := _f(.29,.47)
    for i in 3:
        var p := Vector3((.025-run*(i+.1))*side,_f(.38,.47)-i*.157,.12-.134*i)
        var a := axis * _tilt(_f(-4.5,4.5),_f(-5,5),_f(-4,4))
        _block(p,a,r*_f(.59,.86))
    _block(Vector3(.516*side,.21,.17),axis,r*.68)
    _block(Vector3(.21*side,.105,.39),axis,r*.51)

func _octahedra() -> void:
    var a := _tilt(_f(-17,10),side*_f(13,42),side*_f(8,26))
    var r := _f(.529,.668)
    _block(Vector3(-.181*side,r*.72,-.09),a,r,Habit.OCTA)
    _block(Vector3(.384*side,.242,.085),a*_tilt(_f(-16,28),16,26),r*_f(.54,.77),Habit.OCTA)
    _block(Vector3(-.567*side,.12,.143),a,r*.406)
    _block(Vector3(-.082*side,.144,.386),a*_tilt(10,-6,7),r*.41,Habit.OCTA)
    _block(Vector3(.332*side,.162,-.39),a,r*_f(.42,.64))

func _hoppers() -> void:
    var a := _tilt(_f(7,22),side*_f(13,37),side*_f(15,35))
    var b := _tilt(_f(6,23),-side*_f(12,33),-side*_f(3,25))
    var r := _f(.46,.538)
    _block(Vector3(.087*side,r*.93,-.083),a,r,Habit.WELL)
    _block(Vector3(-.49*side,.139,.148),b,r*_f(.49,.73),Habit.WELL)
    _block(Vector3(.433*side,.165,.25),a,r*_f(.39,.55))
    _block(Vector3(-.433*side,.139,-.226),a,r*_f(.37,.56))

func _infinity() -> void:
    var a := _tilt(_f(-1,15),side*_f(16,31),side*_f(10,32))
    var r := _f(.552,.63)
    var main := _block(Vector3(-.071*side,r*.868,-.068),a,r)
    main.cut = 3.0
    _block(Vector3(.517*side,.08,.189),a*_tilt(22,-8,-21),r*_f(.294,.411))
    _block(Vector3(-.487*side,.071,.282),a*_tilt(12,-12,7),r*_f(.24,.374))

func _shoulder() -> void:
    var a := _tilt(_f(7,21),-side*_f(19,38),side*_f(12,21))
    var r := _f(.363,.432)
    _block(Vector3(-.276*side,r*.71,.045),a,r)
    _block(Vector3(.242*side,.171,-.08),a*_tilt(-8,9,24),r*.728)
    _block(Vector3(-.07*side,.116,.371),a,r*.48)

func _register() -> void:
    centers.resize(8)
    spans.resize(8)
    spins.resize(8)
    for i in mini(8,stones.size()):
        var c := stones[i]
        c.body = i
        centers[i] = Vector4(c.origin.x,c.origin.y,c.origin.z,c.cut)
        var h := c.extent
        spans[i] = Vector4(h.x,h.y,h.z,3.0/(h.x+h.y+h.z))
        var q := c.axes.get_rotation_quaternion()
        spins[i] = Vector4(q.x,q.y,q.z,q.w)

func _light(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("spans",spans)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("studio_map",load("res://assets/astra/galena_room.png"))
    mat.set_shader_parameter("ground_color",bed.tint())
    mat.set_shader_parameter("roots",growth.roots)
    mat.set_shader_parameter("guests",company.near)
    mat.set_shader_parameter("roof",contact_map)
    mat.set_shader_parameter("ground_amount",1.0)

func _tag(id: String, label: String, p: Vector3, n: Vector3) -> void:
    genes[id] = label
    pins[id] = [[p,n]]

func roll_find(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x4c79ac21
    var roll := rng.randf()
    if roll < .27: layout = 0
    elif roll < .51: layout = 1
    elif roll < .69: layout = 2
    elif roll < .85: layout = 3
    elif roll < .93: layout = 4
    else: layout = 5
    blue = rng.randf() < .235
    temper = rng.randf()
    age = _f(.034,.12) if rng.randf()<.055 else _f(.26,.914)
    side = -1.0 if rng.randf()<.5 else 1.0
    var district := RandomNumberGenerator.new()
    district.seed = seed_v ^ 0x137ac1de
    var mineral := district.randf()
    guest = 1 if mineral<.29 else (2 if mineral<.53 else 0)

func _make(seed_v: int) -> Node3D:
    roll_find(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    match layout:
        0: _interlock()
        1: _citadel()
        2: _octahedra()
        3: _hoppers()
        4: _infinity()
        5: _shoulder()
    _register()
    var hero := stones[0]
    _tag("galena_"+Layout[layout],Labels[layout],hero.world(Vector3(.1,.2,1.0)),hero.axes.z)
    if blue: _tag("galena_indigo","Indigo",hero.world(Vector3(-.52,.62,1.0)),hero.axes.z)
    for c in stones:
        if layout == 4 and c == hero:
            InfinityOre.new().grow(seed_v,c,metal)
        else:
            c.grow(metal)
    var breadth := _f(.932,1.121)
    var dx := .0
    if layout == 5:
        breadth = .88
        dx = -.118*side
        var wing := Wing.new()
        wing.grow(seed_v,hero.origin+Vector3(0,.086,-.171),side,metal,age)
        _tag("galena_leadwing","Leadwing",wing.mark,wing.mark_normal)
    if layout == 1:
        breadth = 1.155
        dx = -.153*side
    bed = Bed.new(seed_v,breadth,_f(.295,.435),_f(.674,.809),dx)
    growth = Accretion.new(seed_v,stones,metal,bed,age)
    growth.grow()
    company = Company.new(seed_v,guest,growth)
    contact_map = bed.contact_map(metal,company.mesh.positions)
    if guest>0:
        var clear := ShaderMaterial.new()
        clear.shader = load("res://shaders/astra/galena_company.gdshader")
        _light(clear)
        clear.set_shader_parameter("slip",load("res://assets/astra/galena_slip.png"))
        clear.set_shader_parameter("substrate",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
        company.finish(root,clear)
        _tag(Company.TYPES[guest],Company.LABELS[guest],company.mark,company.normal)
    var gangue := ShaderMaterial.new()
    gangue.shader = load("res://shaders/astra/galena_bed.gdshader")
    _light(gangue)
    bed.finish(root,gangue)
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/galena.gdshader")
    _light(mat)
    mat.set_shader_parameter("slip",load("res://assets/astra/galena_slip.png"))
    mat.set_shader_parameter("metal_tone",temper)
    mat.set_shader_parameter("bloom_extent",1.0 if blue else 0.0)
    mat.set_shader_parameter("seed_shift",rng.randf())
    metal.finish(root,"Lead",mat,"crystal")
    root.set_meta("composition",Layout[layout])
    root.set_meta("matrix",Bed.NAMES[bed.tone])
    # Keep the mouths and the fan in view during the idle motion. The
    # player can still turn the specimen all the way around with a drag.
    root.set_meta("face",true)
    root.set_meta("face_at",-.063*side if layout==4 else .0)
    root.set_meta("sway",.324 if layout>=4 else .411)
    root.set_meta("astra_genes",genes)
    root.set_meta("grown",pins)
    root.set_meta("glow",Color("3c416c") if blue else Color("374e65"))
    return root
