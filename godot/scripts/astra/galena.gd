## Galena for the Astra card. All per-find state is local to this build.
extends RefCounted

const TITLE := "Galena"
const Surface := preload("res://scripts/astra/galena_mesh.gd")
const Bed := preload("res://scripts/astra/galena_bed.gd")
const Accretion := preload("res://scripts/astra/galena_accretion.gd")
const InfinityOre := preload("res://scripts/astra/galena_infinity.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Company := preload("res://scripts/astra/galena_company.gd")
const Sites := preload("res://scripts/astra/galena_sites.gd")
const Crystal := preload("res://scripts/astra/galena_crystal.gd")
const Habit := Crystal.Habit
const Layout := ["interlock","citadel","octahedra","hopper","infinity","tabular"]
const ENABLE_SPHALERITE := false
const MASS_K := 7.5
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Late := preload("res://scripts/astra/galena_late.gd")
const Ground := preload("res://scripts/astra/galena_ground.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")

var rng := RandomNumberGenerator.new()
var stones: Array[Crystal] = []
var metal := Surface.new()
var bed: Bed
var growth: Accretion
var company: Company
var guest: int
var contact_map: ImageTexture
var badges := {}
var pins := {}
var hidden: Array[String] = []
var centers := PackedVector4Array()
var spans := PackedVector4Array()
var spins := PackedVector4Array()
var tablets := PackedFloat32Array()
var floating := false
var broad_seam := false
var layout: int
var age: float
var temper: float
var blue: bool
var split: bool
var side: float

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    # Ordinary cards roll their own life after build. A requested test
    # pack uses the same bridge once, with its normal duplication guard.
    var kinds: Array = opts.get("astra_life",[])
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("astra_life="):
            kinds = Array(arg.trim_prefix("astra_life=").split(",",false))
    var bridge: GDScript
    if not kinds.is_empty():
        bridge = load("res://scripts/astra/our_life.gd")
        if bridge.get("kinds")!=kinds: bridge.set("kinds",kinds)
    var root := new()._make(seed_v,clampi(int(opts.get("integ",100)),0,100))
    if bridge: bridge.call("grow",root,seed_v)
    return root

# The same draw serves the inventory and the renderer. No meshes, shader
# resources, images or placement searches in the inventory path.
static func genes(seed_v: int) -> Dictionary:
    var plan := new()
    plan.roll_find(seed_v)
    return plan.badges

static func rock_share(seed_v: int) -> Dictionary:
    var plan := new()
    plan.roll_find(seed_v)
    return plan._share(seed_v)

func _share(seed_v: int) -> Dictionary:
    if floating: return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x45b7e11,Vector3(.19,.36,.52))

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
    var a := _tilt(_f(-8,24),-side*_f(14,43),side*_f(-9,33))
    var b := _tilt(_f(-21,22),side*_f(6,39),-side*_f(12,44))
    var r := _f(.443,.592)
    var second := minf(.443,r*_f(.55,1.03))
    var left := Vector3(-_f(.137,.307)*side,r*_f(.63,1.016),_f(-.109,.011))
    var right := Vector3(_f(.29,.446)*side,second*_f(.51,1.07),_f(-.074,.136))
    if broad_seam:
        # A long run of interpenetrating blocks along a bedding plane.
        # The axis changes only a little from one ledge to the next.
        a = _tilt(_f(8,24),side*_f(-34,-14),side*_f(19,38))
        var shoulder := Vector3(-.263*side,.386,-.125)
        _block(shoulder,a,r*.894,Habit.BLOCK,Vector3(1.13,.83,1.))
        for i in 3:
            var j := float(i)
            var p := Vector3((.132+.232*j)*side,.272-.076*j,.091+.058*j)
            _block(p,a*_tilt(_f(-12,10),_f(-16,18),4.),r*(.73-j*.16))
        _block(Vector3(-.516*side,.144,.316),b,.215)
        return
    _block(left,a,r)
    _block(right,b,second)
    if rng.randf()<.81:
        var spot := left.lerp(right,_f(.06,.91))
        var axis := a if rng.randf()<.68 else b
        _block(Vector3(spot.x,_f(.062,.211),_f(.343,.479)),axis*_tilt(3,-2,7),r*_f(.27,.53))
    _block(Vector3(_f(.08,.347)*side,.167,-.347),b,r*_f(.43,.71))
    if rng.randf()<.58:
        _block(Vector3(-.569*side,.097,.241),b,r*_f(.256,.464))

func _citadel() -> void:
    var axis := _tilt(_f(-4,14),side*_f(21,44),side*_f(-17,11))
    var r := _f(.275,.373)
    var foot := Vector3(.187*side,.116,-.146)
    var h := _f(.764,1.127)
    var apex := foot + axis.y*h
    if broad_seam:
        # A lower, double crest with a cross joint between the columns.
        var lower := _tilt(-8,-side*28,-side*_f(14,32))
        var other := Vector3(-.342*side,h*.683,.048)
        _block(apex-Vector3.UP*.13,axis,r*1.11)
        _block(foot+axis.y*h*.361,axis,r*1.32)
        _block(other,lower,r*1.126)
        _block(other-Vector3.UP*.393,lower,r*1.158)
        _block(Vector3(.284*side,.121,.291),axis,.276)
        _block(Vector3(-.024*side,.254,.326),axis,.183)
        return
    _block(apex,axis,r)
    _block(foot+axis.y*h*.486+Vector3(-.083*side,0,.048),axis*_tilt(2,-3,3),maxf(.342,r*1.16))
    _block(foot,axis*_tilt(-4,-2,2),.386)
    var run := _f(.215,.343)
    for i in 3:
        var p := Vector3((-run*(i+.14))*side,.077+h*(.525-.254*i),.151-.109*i)
        var a := axis * _tilt(_f(-5,5),_f(-9,7),_f(-5,5))
        _block(p,a,_f(.227,.315)-.032*i)
    _block(Vector3(.429*side,_f(.109,.246),.169),axis,r*.783)
    _block(Vector3(.117*side,.082,.395),axis,r*.586)

func _octahedra() -> void:
    var a := _tilt(_f(-21,18),side*_f(13,51),side*_f(-18,26))
    var r := _f(.536,.685)
    var p := Vector3(-_f(.098,.246)*side,r*_f(.668,.923),-.118)
    if broad_seam:
        var peak := _block(p,a,r*1.075,Habit.OCTA)
        peak.cut = _f(1.103,1.289)
        for i in 4:
            var k := i*1.511+_f(-.25,.25)
            var q := Vector3(cos(k)*.49,_f(.118,.237),sin(k)*.343)
            _block(q,a*_tilt(-9,6,_f(8,23)),r*_f(.24,.466),Habit.OCTA)
        return
    _block(p,a,r,Habit.OCTA)
    var b := a*_tilt(_f(-16,28),16,26)
    _block(Vector3(.368*side,_f(.212,.446),.085),b,r*_f(.579,.814),Habit.OCTA)
    _block(Vector3(-.495*side,.105,.159),a,r*_f(.267,.415))
    _block(Vector3(-.099*side,_f(.082,.186),.351),a*_tilt(10,-6,7),r*_f(.307,.496),Habit.OCTA)
    _block(Vector3(.262*side,.111,-.352),a,r*_f(.37,.566))
    if rng.randf()<.54: _block(p+Vector3(.32*side,r*.71,.045),b,r*.477,Habit.OCTA)

func _hoppers() -> void:
    var a := _tilt(_f(7,22),side*_f(13,37),side*_f(15,35))
    var b := _tilt(_f(6,23),-side*_f(12,33),-side*_f(3,25))
    var r := _f(.46,.538)
    var hero := _block(Vector3(.087*side,r*.93,-.083),a,r,Habit.WELL)
    var drift := hero.phase
    var second := Vector3(-(.436+.115*drift)*side,.11+.195*drift,.266-.217*drift)
    _block(second,b,r*_f(.43,.723),Habit.WELL)
    _block(Vector3((.537-.164*drift)*side,.102,.317-.14*drift),a if drift<.67 else b,r*_f(.24,.48))
    _block(Vector3(-.433*side,.139,-.226),a,r*_f(.37,.56))

func _infinity() -> void:
    var a := _tilt(_f(-4,14),side*_f(12,28),side*_f(10,32))
    var r := _f(.552,.63)
    var main := _block(Vector3(-.071*side,r*.868,-.068),a,r)
    main.cut = 3.0
    _block(Vector3(.502*side,.107,.194),a*_tilt(22,-8,-21),r*_f(.331,.478))
    _block(Vector3(-.481*side,.118,.296),a*_tilt(12,-12,7),r*_f(.287,.445))
    # A shoulder along one end of the broken wall. Use a separate
    # stream so the matrix and its shelves retain their original sizes.
    var flank := _tilt(11,side*27,-side*19)
    var shoulder := Crystal.new(Vector3(.361*side,.206,.389),flank,Vector3.ONE*r*.397,
        Habit.OCTA,age,rng.seed^0x37b0c)
    stones.append(shoulder)

# Two {111} faces grow very slowly. The resulting broad hexagonal
# tablets stand on edge, in subparallel intergrowths with cubic feet.
func _tablets() -> void:
    var normal := Vector3(side*_f(.49,.94),_f(.12,.47),_f(.37,.84)).normalized()
    var tilt := _f(-.51,.49)
    var r := _f(.427,.563)
    var step := Vector3(side*.95,0.,.26)
    var center := Vector3(-.129*side,r*.94,-.028)
    var count := rng.randi_range(3,5)
    var spread := _f(.195,.374)
    for i in count:
        var k := float(i+1)/2.
        if i%2==0: k = -float(i)*.5
        var n := normal.rotated(Vector3.UP,spread*k*side)
        var axis := Basis(n,tilt+_f(-.19,.17))*Basis(Quaternion(Vector3.ONE.normalized(),n))
        var p := center + step*(.28*k)
        p.y -= absf(k)*_f(.076,.179)
        var a := r if i==0 else r*_f(.76,.97)*(1.-absf(k)*.109)
        _block(p,axis,a,Habit.TABLE)
    var cube := _tilt(11,side*_f(-34,29),-side*_f(6,23))
    _block(Vector3(.193*side,.143,.286),cube,.261)
    _block(Vector3(-.412*side,.14,.196),cube*_tilt(5,16,-7),.192)

# A float grew free of the host rock. The smaller cubes start inside
# the first crystal and carry the same lattice orientation only locally.
func _free_body(foot: Vector3, axis: Vector3, length: float, r: float, roll: float, _both: bool) -> void:
    var main := stones.is_empty()
    var center := foot+axis*(length*.5 if main else minf(length*.38,r*.92))
    if main: roll = lerpf(.304,1.19,fposmod(roll,PI*.5)/(PI*.5))
    var frame := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,roll)
    var habit := Habit.BLOCK
    if layout==2: habit = Habit.OCTA
    if layout==3 and main: habit = Habit.WELL
    var scale_v := Vector3(1.,_f(.844,1.18),_f(.885,1.11))
    _block(center,frame,r,habit,scale_v)

# The low octahedra can stand apart from the summit. Sink their
# centres into the exact exposed shelf under each foot. An inscribed
# sphere still reaches the rock after the small wear cuts.
func _seat_octahedra() -> void:
    var support := TriangleMesh.new()
    support.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*48.)*bed.mesh.positions)
    for i in range(1,stones.size()):
        var c := stones[i]
        var p := c.origin
        var hit := support.intersect_ray(Vector3(p.x,2.,p.z)*48.,Vector3.DOWN)
        if not hit.is_empty():
            c.origin.y = minf(p.y,hit.position.y/48.+c.extent.y*.438)

func _register() -> void:
    tablets.resize(8)
    centers.resize(8)
    spans.resize(8)
    spins.resize(8)
    for i in mini(8,stones.size()):
        var c := stones[i]
        c.body = i
        tablets[i] = c.thickness
        centers[i] = Vector4(c.origin.x,c.origin.y,c.origin.z,c.cut)
        var h := c.extent
        spans[i] = Vector4(h.x,h.y,h.z,3.0/(h.x+h.y+h.z))
        var q := c.axes.get_rotation_quaternion()
        spins[i] = Vector4(q.x,q.y,q.z,q.w)

func _light(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("tablets",tablets)
    mat.set_shader_parameter("centers",centers)
    mat.set_shader_parameter("spans",spans)
    mat.set_shader_parameter("spins",spins)
    mat.set_shader_parameter("studio_map",load("res://assets/astra/galena_room.png"))
    if growth: mat.set_shader_parameter("roots",growth.roots)
    if company: mat.set_shader_parameter("guests",company.near)
    if floating or not bed: return
    mat.set_shader_parameter("ground_color",bed.tint())
    mat.set_shader_parameter("roof",contact_map)
    mat.set_shader_parameter("roof_scale",Bed.ROOF_SCALE)
    mat.set_shader_parameter("ground_amount",1.0)

func _backdrop(mat: ShaderMaterial) -> void:
    if bed:
        mat.set_shader_parameter("substrate",load("res://assets/textures/rock_04/rock_04_diff_1k.jpg"))
        mat.set_shader_parameter("strata",bed.strike)
        mat.set_shader_parameter("shift",bed.shift)
    mat.set_shader_parameter("slip",load("res://assets/astra/galena_slip.png"))

func material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/galena.gdshader")
    _light(mat)
    _backdrop(mat)
    if company: mat.set_shader_parameter("axes_to_tips",company.axes_to_tips)
    mat.set_shader_parameter("metal_tone",temper)
    mat.set_shader_parameter("has_split",split)
    mat.set_shader_parameter("perforated",layout==4)
    if split: mat.set_shader_parameter("clefts",stones[0].clefts)
    mat.set_shader_parameter("seed_shift",rng.randf())
    return mat

func roll_find(seed_v: int) -> void:
    rng.seed = seed_v ^ 0x4c79ac21
    var roll := rng.randf()
    if roll < .27: layout = 0
    elif roll < .51: layout = 1
    elif roll < .69: layout = 2
    elif roll < .85: layout = 3
    elif roll < .905: layout = 0
    elif roll < .93: layout = 4
    elif roll < .97: layout = 1
    else: layout = 2
    broad_seam = roll>=.85 and layout<3
    layout = Atypical.choose(roll,.124,.068,[5],layout)
    floating = layout<4 and Floater.occurs(seed_v,.089)
    blue = rng.randf() < .295
    temper = rng.randf()
    age = _f(.034,.12) if rng.randf()<.055 else _f(.26,.914)
    side = -1.0 if rng.randf()<.5 else 1.0
    var district := RandomNumberGenerator.new()
    district.seed = seed_v ^ 0x137ac1de
    var mineral := district.randf()
    guest = 2 if mineral>=.29 and mineral<.53 else 0
    if ENABLE_SPHALERITE and mineral<.29: guest = 1
    if floating: guest = 0
    split = layout<2 and district.randf()<.35

    badges = {}
    if layout==3: badges["hopper"] = "Hopper"
    if layout==4: badges["galena_infinity"] = "Infinity"
    if layout==5: badges[Atypical.KEY] = Atypical.LABEL
    if floating: badges["floater"] = "Floater"
    if blue: badges["irid"] = "Rainbow film"
    if guest>0: badges[Company.TYPES[guest]] = Company.LABELS[guest]
    if not floating:
        district.seed = seed_v ^ 0x10a812
        if layout!=4 and district.randf()<.126: badges["druzy"] = "Druzy"
        district.seed = seed_v ^ 0x957aea
        if district.randf()<.115 and _share(seed_v).kind=="wide" and badges.size()<5:
            badges["sprout"] = "Living druse"

func _make(seed_v: int, integ := 100) -> Node3D:
    roll_find(seed_v)
    if not floating and Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    var root := Node3D.new()
    root.name = TITLE
    if floating:
        Floater.grow(rng,_free_body,1.21,.622,rng.randi_range(0,4))
    else:
        match layout:
            0: _interlock()
            1: _citadel()
            2: _octahedra()
            3: _hoppers()
            4: _infinity()
            5: _tablets()
    var stage := 0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    if stage:
        # The leading edge takes the blow. More severe damage reaches
        # the adjoining crystals without rearranging the composition.
        for i in mini(stones.size(),stage+1):
            stones[i].damage = stage if i==0 else maxi(1,stage-i)
    var breadth := _f(.932,1.121)
    var dx := .0
    if layout == 1:
        breadth = _f(.887,1.047)
        dx = -.045*side
    if layout == 2: breadth = _f(.869,1.031)
    var share := _share(seed_v)
    var margin := Vector2(1.09,1.12)
    if share.kind=="compact": margin = Vector2(.958,.952)
    elif share.kind=="wide": margin = Vector2(1.223,1.31)
    if badges.has("sprout"): margin = Vector2(1.325,1.406)
    if not floating:
        bed = Bed.new(seed_v,breadth*margin.x,_f(.295,.435),_f(.674,.809)*margin.y,dx)
        if broad_seam and layout==2: _seat_octahedra()
    _register()
    var hero := stones[0]
    hero.split = split
    if split: hero.wear = maxf(.74,hero.wear)
    if layout==3: pins["hopper"] = [[hero.world(Vector3(.097,.616,.77)),hero.axes.z]]
    if layout==4: pins["galena_infinity"] = [[hero.world(Vector3(.131,.443,.972)),hero.axes.z]]
    if layout==5: pins[Atypical.KEY] = [[hero.origin,hero.axes*Vector3.ONE.normalized()]]
    if floating: pins["floater"] = [[hero.origin,hero.axes.z]]
    metal.sugar = badges.has("druzy")
    metal.fan = blue and layout!=4
    for c in stones:
        if layout == 4 and c == hero:
            InfinityOre.new().grow(seed_v,c,metal)
        else:
            c.grow(metal)
    var film := Rainbow.new()
    if blue:
        metal.oxidize(film,seed_v)
        pins["irid"] = [film.pin]
    growth = Accretion.new(seed_v,stones,metal,bed,age)
    growth.grow()
    company = Company.new(seed_v,guest,growth)
    if bed: contact_map = bed.contact_map(metal,company.mesh.positions)
    if guest>0:
        var clear: ShaderMaterial
        if guest==1:
            clear = ShaderMaterial.new()
            clear.shader = load("res://shaders/astra/galena_company.gdshader")
            _light(clear)
            _backdrop(clear)
        company.finish(root,clear)
        pins[Company.TYPES[guest]] = [[company.mark,company.normal]]
    var rock := PackedVector3Array()
    var late := Late.new()
    var nursery := []
    if bed:
        var gangue := ShaderMaterial.new()
        gangue.shader = load("res://shaders/astra/galena_bed.gdshader")
        _light(gangue)
        bed.finish(root,gangue)
        rock = bed.mesh.positions
        var parts := [metal.triangles(),rock]
        if guest: parts.append(company.mesh.positions)
        if metal.sugar:
            late.coat(root,seed_v,metal,bed,stones,pins,parts)
            if not late.dust.positions.is_empty(): parts.append(late.dust.positions)
        nursery = Ground.publish(root,metal,bed,parts,badges.has("sprout"))
    else:
        Floater.publish(root)
        Survey.publish(root,metal.triangles(),[])
    var mat := material()
    metal.finish(root,"Lead",mat,"crystal")
    var bounds := AABB()
    for item: MeshInstance3D in root.get_children(): bounds = bounds.merge(item.transform*item.get_aabb())
    var volume := metal.volume()
    var host := bed.mesh.volume()*1.47 if bed else 0.
    root.set_meta("mass",{rock=host,min=volume*MASS_K,
        units=volume,span=bounds.get_longest_axis_size()})
    root.set_meta("rock_share",share)
    root.set_meta("palette","lead")
    root.set_meta("astra_palette","Lead")
    root.set_meta("integ",integ)
    if not pins.is_empty():
        var sites := Sites.new(metal,company.mesh.positions,rock,bounds)
        sites.place(pins,hero)
        hidden = sites.misses
        if sites.full_film: film.area = 1.
    mat.set_shader_parameter("irid_area",film.area)
    root.set_meta("irid_area",film.area)
    if metal.sugar:
        if late.anchor.is_empty(): hidden.append("druzy")
        else: pins["druzy"] = [late.anchor]
    if badges.has("sprout"):
        var seat := late.garden(root,seed_v,temper,film.area,nursery)
        if seat.is_empty(): hidden.append("sprout")
        else: pins["sprout"] = [seat]
    root.set_meta("composition","floater" if floating else Layout[layout])
    root.set_meta("matrix",Bed.NAMES[bed.tone] if bed else "none")
    # Keep the mouths in view during the idle motion. The
    # player can still turn the specimen all the way around with a drag.
    root.set_meta("face",true)
    var angle := .0
    var sway := .411
    if layout==4:
        # A view straight down a shaft hides both side walls. Keep a
        # second face in view, allowing for the lean of this actual cube.
        var front := hero.axes.z
        var turn := .427-.112*smoothstep(.058,.367,absf(.242-front.y))
        angle = clampf(side*turn-atan2(front.x,front.z),-.218,.218)
        sway = .26
    root.set_meta("face_at",angle)
    root.set_meta("sway",sway)
    root.set_meta("astra_genes",badges)
    root.set_meta("grown",pins)
    root.set_meta("glow",Color("3c416c") if blue else Color("374e65"))
    return root
