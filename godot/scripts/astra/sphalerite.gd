## Seeded ZnS. All random streams, hulls and resources belong to this build.
extends RefCounted

const TITLE := "Sphalerite"
const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Harp := preload("res://scripts/astra/sphalerite_harp.gd")
const Growth := preload("res://scripts/astra/sphalerite_growth.gd")
const Associate := preload("res://scripts/astra/sphalerite_associate.gd")
const STONE := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const MARBLE := "res://assets/textures/marble_rock_03/marble_rock_03_diff_1k.jpg"
const NAMES := ["Ruby blende","Wild honey","Resin fire","Black jack","Cleiophane"]
const COLOURS := ["ruby","honey","orange","black","green"]
const DYE := [Vector3(1.18,5.34,6.93),Vector3(0.82,2.08,6.71),
        Vector3(0.89,3.48,7.19),Vector3(4.09,7.8,9.33),Vector3(2.26,1.25,4.86)]
const GLOW := [Color("982e3d"),Color("aa6b2e"),Color("99412a"),Color("774446"),Color("637641")]
const FORMS := ["keystone","comb","pocket","burr","hourglass","harp"]
const HABITS := ["Tetrahedron","Comb twin","Ore pocket","Intergrowth","Rising sand","Fault harp"]

var rng := RandomNumberGenerator.new()
var root := Node3D.new()
var gems: Array[Grain] = []
var buds: Array[Grain] = []
var labels := {}
var pins := {}
var phase: float
var form: int
var colour: int
var weather: float
var bed := Vector2.ZERO
var host := Color("958777").srgb_to_linear()
var rock: Host
var surface: Texture2D
var hand: float
var rock_kind: int
var with_spar: bool
var with_lead: bool
var with_bands: bool
var with_ribs: bool
var throat: Vector3
var spindle: Vector3
var harp: Harp
var bands: Vector4
var layer_count := 0
var guest: Associate

static func build(seed_v: int) -> Node3D:
    return new().generate(seed_v)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _badge(key: String, caption: String, pin: Array) -> void:
    labels[key]=caption
    pins[key]=[pin]

func _grow(p: Vector3, axis: Vector3, spin: float, size: float,
        elongation: float, polarity: float, tone := -1.0, small := false) -> Grain:
    var g := Grain.new(rng.randi(),p,Grain.orient(axis,spin),size,elongation,polarity,
            weather,_f(.24,.81) if tone<0. else tone,small)
    if small: buds.append(g)
    else: gems.append(g)
    return g

func _keystone() -> void:
    var axis := Vector3(hand*_f(.08,.32),1.,_f(-.31,.27))
    var roll := hand*_f(.42,1.05)
    var g := _grow(Vector3(.092*hand,.0,0),axis,roll,_f(.89,1.04),_f(1.11,1.36),_f(.64,.97))
    g.center.y=g.support(Vector3.DOWN)*.77
    var satellite := _grow(Vector3(-.69*hand,.18,.12),Vector3(-.6*hand,1.,.04),roll-.83,
                           _f(.39,.57),_f(.97,1.27),_f(.38,.72))
    satellite.center.y=satellite.support(Vector3.DOWN)*.67
    if rng.randf()<.76:
        _grow(Vector3(.59*hand,.16,.29),Vector3(.51*hand,.87,.2),roll+1.81,.34,1.03,.31)
    _grow(Vector3(-.41*hand,.15,.55),Vector3(-.23,.81,.41),roll+.42,.245,1.1,.69)

func _comb() -> void:
    # Thin, repeated (111) contact twins advancing up an inclined axis.
    var axis := Vector3(.69*hand,.71,_f(-.19,.07)).normalized()
    var mid := Vector3(0.,.66,0.)
    var roll := _f(.17,.54)*hand
    var count := rng.randi_range(5,7)
    for i in count:
        var k := i-(count-1)*.5
        var aspect := _f(.43,.64)
        var size := (.927-.079*absf(k))*_f(.83,1.085)
        var spin := roll + (PI/3.0 if i%2 else 0.) + _f(-.09,.09)
        var origin := mid+axis*k*.208 + Vector3(0.,.061*sin(2.1*k),_f(-.091,.091))
        _grow(origin,axis,spin,size,aspect,_f(.48,.79),_f(.23,.72))
    _grow(Vector3(.56*hand,.23,.09),Vector3(.54*hand,.87,.2),roll,.41,1.03,.53)
    _grow(Vector3(.48*hand,.125,.36),Vector3(.44*hand,.45,.6),roll+.31,.25,.94,.58)

func _pocket() -> void:
    var big := Vector3(-.31*hand,.57,-.091)
    var roll := _f(-.63,.66)
    _grow(big,Vector3(-.32*hand,1.,.051),roll,.789,1.24,.42)
    _grow(Vector3(.38*hand,.44,-.17),Vector3(.66*hand,.94,-.09),roll+1.23,.649,1.06,.63)
    _grow(Vector3(.17*hand,.332,.35),Vector3(.33*hand,.55,.47),roll-.71,.516,.93,.35)
    _grow(Vector3(-.79*hand,.19,.037),Vector3(-.81*hand,.79,.026),roll+.67,.46,.99,.47)
    _grow(Vector3(.84*hand,.23,.20),Vector3(.84*hand,.73,.11),roll-.26,.378,1.06,.76)
    _grow(Vector3(-.42*hand,.23,.486),Vector3(-.72*hand,.5,.56),roll+.24,.392,.89,.34)
    for i in 5:
        var a := _f(-1.28,1.28)
        _grow(Vector3(1.015*sin(a),.094,.668*cos(a)),Vector3(sin(a),.95,cos(a)),_f(0.,6.),
              _f(.164,.262),_f(.83,1.12),_f(.19,.79))

func _burr() -> void:
    # A matrix-free clump. Partial penetration twins are concentrated on
    # one shoulder, leaving two large uninterrupted triangular faces.
    var axis := Vector3(-.57*hand,.91,_f(-.29,.17)).normalized()
    var other := Vector3(.59*hand,.35,.76).normalized()
    var roll := _f(.24,.87)*hand
    _grow(Vector3(-.11*hand,.09,.04),axis,roll,1.09,1.3,.51,.51)
    _grow(Vector3(.24*hand,-.23,-.01),-axis,roll+PI/3.,1.02,1.19,.66)
    _grow(Vector3(.46*hand,.27,.12),other,roll+.19,.68,1.12,.62)
    _grow(Vector3(-.56*hand,-.27,.33),other,roll-1.42,.51,1.02,.58)
    for i in rng.randi_range(4,8):
        var k := _f(-.83,.81)
        var p := Vector3((.47+.28*k)*hand,.18-.68*k,_f(.25,.55))
        _grow(p,other.lerp(axis,_f(-.15,.66)),roll+_f(-.79,.74),_f(.19,.42),_f(.67,1.18),_f(.24,.83))

func _hourglass() -> void:
    spindle=Vector3(_f(.045,.147)*hand,1.,_f(-.13,.061)).normalized()
    throat=Vector3(0.,1.02,0.)
    var roll := _f(.104,.451)*hand
    var lower := _grow(throat,spindle,roll,_f(.779,.87),_f(.99,1.152),.856)
    lower.center-=spindle*lower.reach(spindle)*.86
    var attitude := Basis(Quaternion(Vector3.UP,spindle))*Basis(Vector3.BACK,PI)
    var upper := Grain.new(rng.randi(),throat,attitude*Grain.orient(Vector3.UP,roll+.092),
            _f(.74,.845),_f(.91,1.158),_f(.84,.96),weather,_f(.36,.67))
    upper.center+=spindle*upper.reach(-spindle)*.86
    gems.append(upper)
    _grow(Vector3(.53*hand,.153,.12),Vector3(.41*hand,1.,.04),roll+1.3,.317,.94,.49)

func _harp() -> void:
    _grow(Vector3(-.63*hand,.63,-.04),Vector3(-_f(.29,.446)*hand,1.,-.15),
            _f(.219,.563)*hand,.57,_f(2.07,2.33),_f(.61,.84))
    _grow(Vector3(.63*hand,.477,.04),Vector3(_f(.19,.424)*hand,1.,-.06),
            -_f(.24,.56)*hand,.49,_f(1.59,1.99),_f(.671,.87))
    _grow(Vector3(-.94*hand,.28,.09),Vector3(-.77*hand,.94,.02),1.23,.399,1.26,.55)
    _grow(Vector3(.923*hand,.19,.03),Vector3(.68*hand,.94,.132),-.79,.34,1.19,.66)

func _hulls(mat: ShaderMaterial) -> void:
    var origins := PackedVector4Array()
    var frames := PackedVector4Array()
    var plus := PackedVector4Array()
    var minus := PackedVector4Array()
    var habits := PackedVector4Array()
    var cuts := PackedVector4Array()
    for gem in gems:
        var p := gem.center
        origins.append(Vector4(p.x,p.y,p.z,gem.scale))
        var q := gem.frame.get_rotation_quaternion()
        frames.append(Vector4(q.x,q.y,q.z,q.w))
        plus.append(gem.positive)
        minus.append(gem.negative)
        habits.append(Vector4(gem.stretch,gem.limit,gem.wear,gem.tone))
        cuts.append(gem.cut)
        cuts.append(gem.second)
    origins.resize(24)
    frames.resize(24)
    plus.resize(24)
    minus.resize(24)
    habits.resize(24)
    cuts.resize(48)
    mat.set_shader_parameter("origins",origins)
    mat.set_shader_parameter("frames",frames)
    mat.set_shader_parameter("plus_t",plus)
    mat.set_shader_parameter("minus_t",minus)
    mat.set_shader_parameter("habits",habits)
    mat.set_shader_parameter("cuts",cuts)

func _ground(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("stone",load(STONE))
    mat.set_shader_parameter("marble",load(MARBLE))
    mat.set_shader_parameter("host",Vector3(host.r,host.g,host.b))
    mat.set_shader_parameter("bed",bed)
    mat.set_shader_parameter("phase",phase)
    if rock:
        mat.set_shader_parameter("ground",surface)
        mat.set_shader_parameter("rock_type",rock.kind)
        mat.set_shader_parameter("dip",rock.split)
    _hulls(mat)

func _base_level(g: Grain) -> float:
    # Seat a point strictly inside a crystal on a covered texel of the
    # actual roof. A marginal, corner-only contact is too easy to miss.
    var low := rock.footing(Vector2(g.center.x,g.center.z)).y + .76*g.reach(Vector3.DOWN)
    for poly in g.crystal.faces:
        for v in poly:
            var delta := g.frame*g.deform(v)*g.scale*.72
            if delta.y>=0.: continue
            var point := g.center+delta
            var site := rock.footing(Vector2(point.x,point.z))
            if site.y>-.36: low=maxf(low,site.y-delta.y)
    return low-.018

func _join(g: Grain, start: int, end: int) -> void:
    var best := INF
    var shift := Vector3.ZERO
    for i in range(start,end):
        var other := gems[i]
        var delta := other.center-g.center
        if delta.length_squared()<.00001: return
        var d := delta.normalized()
        var need := delta.length()-.89*(g.reach(d)+other.reach(-d))
        if need<=0.: return
        if need<best:
            best=need
            shift=d*need
    g.center+=shift

func _seat() -> void:
    if form==3:
        for i in range(1,gems.size()): _join(gems[i],0,i)
        return
    if form==1:
        # The succession of twins must descend together.
        var offset := minf(0.,_base_level(gems[0])-gems[0].center.y)
        for i in range(gems.size()-2):
            gems[i].center.y+=offset
            if i>0: _join(gems[i],i-1,i)
    elif form==4:
        var change := _base_level(gems[0])-gems[0].center.y
        gems[0].center.y+=change
        gems[1].center.y+=change
        throat.y+=change
    for i in gems.size():
        if (form==1 and i<gems.size()-2) or (form==4 and i<2): continue
        var g := gems[i]
        var y := _base_level(g)
        if y<-.10:
            if i>0: _join(g,0,i)
        else:
            g.center.y=minf(g.center.y,y)

func _matrix(seed_v: int) -> void:
    if form==3:
        _seat()
        return
    var stream := RandomNumberGenerator.new()
    stream.seed=seed_v ^ 0x6ab5417
    host=Host.COLOURS[rock_kind].srgb_to_linear()
    var sizes := [Vector2(1.154,.912),Vector2(1.043,.849),Vector2(1.319,.992),
            Vector2.ZERO,Vector2(.97,.84),Vector2(1.39,.87)]
    bed=sizes[form]*Vector2(stream.randf_range(.961,1.081),stream.randf_range(.89,1.09))
    var height := stream.randf_range(.51,.814)
    rock=Host.new(stream.randi(),rock_kind,bed,height)
    _seat()

func _finish_rock() -> void:
    if not rock: return
    surface=rock.texture_map()
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/sphalerite_host.gdshader")
    _ground(mat)
    rock.mesh.finish(root,"Gangue",mat,"base")
    root.set_meta("matrix",rock_kind)
    if guest:
        var accessory := ShaderMaterial.new()
        accessory.shader=load("res://shaders/astra/sphalerite_associate.gdshader")
        accessory.set_shader_parameter("skin",load("res://assets/astra/sphalerite_faces.png"))
        _ground(accessory)
        guest.finish(root,accessory)

func _secondary(seed_v: int) -> void:
    var growth := Growth.new(seed_v)
    if with_bands:
        var target := gems[0] if form!=1 else gems[2]
        var dip := Vector3(hand*_f(-.51,.49),1.,_f(-.07,.43)).normalized()
        var cut := target.center + Grain.EYE*target.reach(Grain.EYE)*.47
        bands=Vector4(dip.x,dip.y,dip.z,dip.dot(cut))
        _badge("sph_iron","Iron bands",target.pin())
    if with_ribs:
        growth.terraces(gems)
        layer_count=growth.layers
        _badge("sph_steps","Terraces",growth.pin)
    if form==4:
        growth.shoulder(gems[1],Vector3(-hand,.69,.19),.76,_f(.127,.219),rng.randi_range(10,17))
        if rng.randf()<.69:
            growth.shoulder(gems[1],Vector3(hand,.68,-.08),.71,.105,9)
    elif form==5:
        growth.strings(harp.sockets,hand)
        var ridge := Vector3(-hand,.05,.13)
        growth.shoulder(gems[0],ridge,.89,_f(.116,.194),rng.randi_range(9,19))
        growth.shoulder(gems[1],Vector3(hand,.18,.27),.69,_f(.12,.17),11)
    elif form==3 or rng.randf()<.56:
        growth.shoulder(gems[0],Vector3(-hand,.14,.41),_f(.46,.93),_f(.081,.201),rng.randi_range(6,15))
    if with_spar or with_lead:
        guest=Associate.new()
        guest.build(seed_v,rock,gems,with_lead)
        growth.avoid=guest.foot
        _badge("sph_galena" if with_lead else "sph_dolomite",
                "Galena" if with_lead else "Saddle spar",guest.pin)
    if rock: growth.pockets(rock,gems)
    buds=growth.young

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/sphalerite.gdshader")
    mat.set_shader_parameter("skin",load("res://assets/astra/sphalerite_faces.png"))
    mat.set_shader_parameter("flux",load("res://assets/astra/sphalerite_flux.png"))
    mat.set_shader_parameter("colour",colour)
    mat.set_shader_parameter("extinction",DYE[colour])
    mat.set_shader_parameter("rising",form==4)
    mat.set_shader_parameter("banded",with_bands)
    mat.set_shader_parameter("section",bands)
    if form==4:
        mat.set_shader_parameter("throat",throat)
        mat.set_shader_parameter("spindle",spindle)
    var backdrop: Color = GLOW[colour].srgb_to_linear()
    mat.set_shader_parameter("backdrop",Vector3(backdrop.r,backdrop.g,backdrop.b)*.067)
    _ground(mat)
    return mat

func roll(seed_v: int) -> void:
    rng.seed=seed_v ^ 0x4ab4e71
    var p := rng.randf()
    form=0 if p<.27 else 1 if p<.49 else 2 if p<.74 else 3 if p<.88 else 4 if p<.95 else 5
    p=rng.randf()
    colour=0 if p<.26 else 1 if p<.5 else 2 if p<.74 else 3 if p<.91 else 4
    weather=_f(.18,.84) if rng.randf()>.06 else .036
    phase=rng.randf()
    hand=-1. if rng.randf()<.5 else 1.
    var traits := RandomNumberGenerator.new()
    traits.seed=seed_v ^ 0x37b90a21
    var chance := traits.randf()
    rock_kind=0 if chance<.41 else 1 if chance<.74 else 2
    var guest := traits.randf()
    with_spar=form!=3 and guest<.36
    with_lead=form!=3 and guest>=.36 and guest<.62
    with_bands=form<4 and traits.randf()<.24
    with_ribs=form<4 and traits.randf()<.34

func generate(seed_v: int) -> Node3D:
    roll(seed_v)
    match form:
        0: _keystone()
        1: _comb()
        2: _pocket()
        3: _burr()
        4: _hourglass()
        5: _harp()
    _matrix(seed_v)
    var focal := gems[0].pin()
    if form==5:
        harp=Harp.new()
        harp.build(seed_v ^ 0x7aff39,root,gems[0],gems[1])
        focal=harp.pin
    elif form==4:
        focal=gems[1].pin()
    elif form==1:
        focal=gems[2].pin()
    var tint_grain := gems[0] if form>=4 else gems[1]
    _badge("sph_"+COLOURS[colour],NAMES[colour],tint_grain.pin())
    _badge("sph_"+FORMS[form],HABITS[form],focal)
    _secondary(seed_v)
    _finish_rock()
    var batch := Batch.new()
    for i in gems.size():
        gems[i].emit(batch,i)
    for g in buds:
        g.emit(batch,24,true)
    batch.finish(root,"Blende",_material(),"crystal")
    root.name=TITLE
    root.set_meta("astra_genes",labels)
    root.set_meta("grown",pins)
    root.set_meta("glow",GLOW[colour])
    root.set_meta("composition",FORMS[form])
    return root
