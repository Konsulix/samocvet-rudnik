## Seeded ZnS. All random streams, hulls and resources belong to this build.
extends RefCounted

const TITLE := "Sphalerite"
const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const STONE := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const NAMES := ["Ruby blende","Wild honey","Fire opal","Black jack","Cleiophane"]
const COLOURS := ["ruby","honey","orange","black","green"]
const DYE := [Vector3(0.98,4.35,6.12),Vector3(0.56,1.53,4.63),
        Vector3(0.69,2.52,5.89),Vector3(2.93,6.1,7.63),Vector3(1.81,1.12,3.98)]
const GLOW := [Color("982e3d"),Color("aa6b2e"),Color("99412a"),Color("774446"),Color("637641")]
const FORMS := ["keystone","comb","pocket","burr","hourglass","harp"]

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
var hand: float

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
    var axis := Vector3(hand*_f(.08,.27),1.,_f(-.11,.22))
    var roll := hand*_f(.085,.56)
    var g := _grow(Vector3(.092*hand,.0,0),axis,roll,_f(.89,1.04),_f(1.12,1.39),_f(.77,1.0))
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
    var mid := Vector3(0.,.75,0.)
    var roll := _f(.17,.54)*hand
    var count := rng.randi_range(5,7)
    for i in count:
        var k := i-(count-1)*.5
        var aspect := _f(.32,.43)
        var size := (.87-.055*absf(k))*_f(.9,1.04)
        var spin := roll + (PI/3.0 if i%2 else 0.) + _f(-.043,.043)
        var origin := mid+axis*k*.236 + Vector3(0.,.047*sin(2.1*k),_f(-.031,.031))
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
    var axis := Vector3(.11*hand,.33,1.).normalized()
    var count := rng.randi_range(5,7)
    var turn := _f(.0,TAU)
    _grow(Vector3(0.,0.,.15),axis,turn,.785,.84,.66,.67)
    for i in count:
        var tip := TAU*float(i)/count + turn + _f(-.07,.07)
        var radial := Vector3(cos(tip),sin(tip),_f(-.32,.19)).normalized()
        var body := _grow(radial*.42,radial,_f(-.54,.56)+((i%2)*PI/3.),_f(.59,.805),
                          _f(1.14,1.52),_f(.68,1.))
        _grow(radial*.66+axis*.22,radial.lerp(axis,.47),_f(-.64,.64),
              body.scale*_f(.55,.89),1.26,.68)
    _grow(-axis*.32,-axis,turn+.84,.74,1.03,.39)

func _hourglass() -> void:
    var axis := Vector3(.094*hand,1.,-.095).normalized()
    var knot := Vector3(0.,1.02,0.)
    var roll := _f(.19,.52)*hand
    var lower := _grow(knot,axis,roll,.75,1.071,.91)
    lower.center-=axis*lower.reach(axis)*.86
    var upper := _grow(knot,-axis,roll+.19,.795,1.05,.94)
    upper.center+=axis*upper.reach(-axis)*.86
    _grow(Vector3(.52*hand,.153,.12),Vector3(.41*hand,1.,.04),roll+1.3,.32,.94,.49)

func _harp() -> void:
    _grow(Vector3(-.63*hand,.63,-.04),Vector3(-.32*hand,1.,-.15),.41*hand,.58,2.18,.79)
    _grow(Vector3(.63*hand,.495,.04),Vector3(.4*hand,1.,-.06),-.29*hand,.49,1.91,.73)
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

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/sphalerite.gdshader")
    mat.set_shader_parameter("skin",load("res://assets/astra/sphalerite_faces.png"))
    mat.set_shader_parameter("flux",load("res://assets/astra/sphalerite_flux.png"))
    mat.set_shader_parameter("stone",load(STONE))
    mat.set_shader_parameter("colour",colour)
    mat.set_shader_parameter("extinction",DYE[colour])
    var backdrop: Color = GLOW[colour].srgb_to_linear()
    mat.set_shader_parameter("backdrop",Vector3(backdrop.r,backdrop.g,backdrop.b)*.067)
    mat.set_shader_parameter("host",Vector3(host.r,host.g,host.b))
    mat.set_shader_parameter("bed",bed)
    mat.set_shader_parameter("phase",phase)
    _hulls(mat)
    return mat

func generate(seed_v: int) -> Node3D:
    rng.seed=seed_v ^ 0x4ab4e71
    var p := rng.randf()
    form=0 if p<.27 else 1 if p<.49 else 2 if p<.74 else 3 if p<.88 else 4 if p<.95 else 5
    p=rng.randf()
    colour=0 if p<.26 else 1 if p<.5 else 2 if p<.74 else 3 if p<.91 else 4
    weather=_f(.18,.84) if rng.randf()>.06 else .036
    phase=rng.randf()
    hand=-1. if rng.randf()<.5 else 1.
    match form:
        0: _keystone()
        1: _comb()
        2: _pocket()
        3: _burr()
        4: _hourglass()
        5: _harp()
    _badge("sph_"+COLOURS[colour],NAMES[colour],gems[0].pin())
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
