## Seeded ZnS. Random streams, hulls and material instances belong to this build.
extends RefCounted

const TITLE := "Sphalerite"
const Batch := preload("res://scripts/astra/batch.gd")
const Grain := preload("res://scripts/astra/sphalerite_grain.gd")
const Host := preload("res://scripts/astra/sphalerite_host.gd")
const Harp := preload("res://scripts/astra/sphalerite_harp.gd")
const Growth := preload("res://scripts/astra/sphalerite_growth.gd")
const Associate := preload("res://scripts/astra/sphalerite_associate.gd")
const Sites := preload("res://scripts/astra/sphalerite_sites.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")
const Rainbow := preload("res://scripts/astra/common/rainbow.gd")
const Iris := preload("res://scripts/astra/common/iris_veil.gd")
const Life := preload("res://scripts/astra/sphalerite_life.gd")
const Deposits := preload("res://scripts/astra/sphalerite_deposits.gd")
const STONE := "res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"
const MARBLE := "res://assets/textures/marble_rock_03/marble_rock_03_diff_1k.jpg"

const NAMES := ["Ruby blende","","","Black jack","Cleiophane"]
const COLOURS := ["ruby","honey","orange","black","green"]
const DYE := [Vector3(1.18,5.34,6.93),Vector3(0.82,2.08,6.71),
        Vector3(0.89,3.48,7.19),Vector3(4.09,7.8,9.33),Vector3(2.07,1.10,4.52)]
const GLOW := [Color("982e3d"),Color("aa6b2e"),Color("99412a"),Color("774446"),Color("637641")]
const FORMS := ["keystone","comb","pocket","burr","hourglass","harp","calyx","floater"]
const FORM_KEYS := ["","","","","sph_hourglass","sph_harp",Atypical.KEY,"floater"]
const HABITS := ["","","","","Rising sand","Fault harp",Atypical.LABEL,"Floater"]

var rng := RandomNumberGenerator.new()
var layout := RandomNumberGenerator.new()
var root: Node3D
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
var share: Dictionary
var palette: String
var condition := 100
var inclusion := ""
var film: Rainbow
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
var bud_roots := PackedVector4Array()

# Closing a card drops its last material. Keep just the immutable programs
# alive for ResourceLoader's cache, without loading anything on a gene roll.
static var _programs: Dictionary[String,Shader] = {}
static var _program_lock := Mutex.new()

static func _program(path: String) -> Shader:
    var shader: Shader=load(path)
    _program_lock.lock()
    _programs[path]=shader
    _program_lock.unlock()
    return shader

static func build(seed_v: int, opts := {}) -> Node3D:
    var specimen := new()
    specimen.condition=clampi(int(opts.get("integ",100)),0,100)
    return specimen.generate(seed_v)

static func genes(seed_v: int) -> Dictionary:
    var specimen := new()
    specimen.roll(seed_v)
    return specimen.labels

static func _form(seed_v: int, p: float) -> int:
    # Preserve the old signature intervals at their upper ends. Give
    # the rest back to ordinary finds, with one shared odd habit.
    if p>=.979: return 5
    if p>=.925 and p<.95: return 4
    var ordinary := 0 if p<.27 or p>=.95 else 1 if p<.49 else 2 if p<.74 or p>=.92 else 3
    var choice := Atypical.choose(p,.855,.065,[6],ordinary)
    if choice!=6 and Floater.occurs(seed_v,.08): return 7
    return choice

static func _share(seed_v: int, shape: int) -> Dictionary:
    if shape==7: return {"kind":"none","open":0.0}
    return RockShare.roll(seed_v ^ 0x597c26,Vector3(.16,.29,.45))

static func rock_share(seed_v: int) -> Dictionary:
    var stream := RandomNumberGenerator.new()
    stream.seed=seed_v ^ 0x4ab4e71
    return _share(seed_v,_form(seed_v,stream.randf()))

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _p(low: float, high: float) -> float:
    return layout.randf_range(low,high)

func _badge(key: String, caption: String, pin: Array) -> void:
    labels[key]=caption
    pins[key]=[] if pin.is_empty() else [pin]

func _grow(p: Vector3, axis: Vector3, spin: float, size: float,
        elongation: float, polarity: float, tone := -1.0) -> Grain:
    var g := Grain.new(rng.randi(),p,Grain.orient(axis,spin),size,elongation,polarity,
            weather,_f(.24,.81) if tone<0. else tone)
    gems.append(g)
    return g

func _keystone() -> void:
    var axis := Vector3(hand*_f(-.071,.526),1.,_f(-.396,.31))
    var roll := hand*_f(.273,1.31)
    var g := _grow(Vector3(_p(-.058,.173)*hand,0.,_p(-.135,.035)),
            axis,roll,_f(.868,1.074),_f(.973,1.443),_f(.476,.984))
    g.center.y=g.support(Vector3.DOWN)*.65
    var satellite := _grow(Vector3(-_p(.51,.793)*hand,.18,_p(-.21,.273)),
            Vector3(-_p(.19,.935)*hand,1.,_p(-.18,.19)),roll-.83,
            _f(.278,.616),_f(.824,1.33),_f(.33,.79))
    satellite.center.y=satellite.support(Vector3.DOWN)*.61
    if rng.randf()<.76:
        _grow(Vector3(.59*hand,.16,.29),Vector3(.51*hand,.87,.2),roll+1.81,
                _p(.204,.461),_p(.71,1.291),_p(.18,.66))
    _grow(Vector3(-.41*hand,.15,.55),Vector3(-.23,.81,.41),roll+.42,_p(.129,.353),1.1,.69)

func _comb() -> void:
    # Thin, repeated (111) contact twins advancing up an inclined axis.
    var axis := Vector3(_p(.43,.92)*hand,.74,_f(-.28,.14)).normalized()
    var mid := Vector3(0.,.71,_p(-.129,.032))
    var roll := _f(.06,.778)*hand
    var count := rng.randi_range(4,8)
    var spread := _p(-.153,.184)
    var spacing := 1.24/(count-.44)
    var taper := _p(-.065,.093)
    for i in count:
        var k := i-(count-1)*.5
        var aspect := _f(.397,.613)*clampf(spacing/.211,.78,1.1)
        var size := maxf(.51,.935-.069*absf(k)-taper*k)*_f(.858,1.048)
        var spin := roll + (PI/3.0 if i%2 else 0.) + _f(-.09,.09)
        var origin := mid+axis*k*spacing + Vector3(0.,.052*sin(2.1*k),_f(-.081,.081))
        var axis_i := axis.rotated(Vector3.BACK,spread*k*.47)
        _grow(origin,axis_i,spin,size,aspect,_f(.41,.82),_f(.23,.72))
    _grow(Vector3(.501*hand,.21,.012),Vector3(.54*hand,.87,.2),roll,_p(.451,.59),1.09,.53)
    _grow(Vector3(.389*hand,.125,.381),Vector3(.44*hand,.45,.6),roll+.31,_p(.191,.33),.94,.58)

func _pocket() -> void:
    var ridge := _p(-1.,1.)
    var big := Vector3(-_p(.127,.407)*hand,.57,_p(-.226,.017))
    var roll := _f(-.63,.66)
    _grow(big,Vector3(-.32*hand,1.,_p(-.37,.22)),roll,.792+ridge*.096,1.18+ridge*.223,_p(.29,.69))
    _grow(Vector3(_p(.29,.56)*hand,.44,-.17),Vector3(_p(.14,.838)*hand,.94,-.09),
            roll+1.23,.64-ridge*.16,_p(.98,1.37),_p(.44,.82))
    _grow(Vector3(_p(.046,.239)*hand,.332,.35),Vector3(.33*hand,.55,.47),roll-.71,
            _p(.344,.605),.93,.35)
    _grow(Vector3(-.79*hand,.19,.037),Vector3(-.81*hand,.79,.026),roll+.67,_p(.312,.514),.99,.47)
    _grow(Vector3(.84*hand,.23,.20),Vector3(.84*hand,.73,.11),roll-.26,_p(.217,.441),1.06,.76)
    _grow(Vector3(-.42*hand,.23,.486),Vector3(-.72*hand,.5,.56),roll+.24,_p(.222,.423),.89,.34)
    for i in layout.randi_range(3,8):
        var a := _f(-1.28,1.28)
        _grow(Vector3(1.015*sin(a),.094,.668*cos(a)),Vector3(sin(a),.95,cos(a)),_f(0.,6.),
              _f(.164,.262),_f(.83,1.12),_f(.19,.79))

func _burr() -> void:
    # A compact clump. Partial penetration twins are concentrated on
    # one shoulder, leaving two large uninterrupted triangular faces.
    var axis := Vector3(-_p(.21,1.14)*hand,.91,_f(-.53,.39)).normalized()
    var other := Vector3(.59*hand,_p(-.21,.66),.76).normalized()
    var roll := _f(.14,1.19)*hand
    _grow(Vector3(-.11*hand,.09,.04),axis,roll,_p(.945,1.126),_p(.92,1.42),_p(.33,.79),.51)
    _grow(Vector3(.24*hand,-.23,-.01),-axis,roll+PI/3.,_p(.83,1.05),_p(.99,1.27),_p(.37,.842))
    _grow(Vector3(.46*hand,.27,.12),other,roll+.19,_p(.48,.853),1.12,.62)
    _grow(Vector3(-.56*hand,-.27,.33),other,roll-1.42,_p(.31,.706),1.02,.58)
    for i in rng.randi_range(4,8):
        var k := _f(-.83,.81)
        var p := Vector3((.47+.28*k)*hand,.18-.68*k,_f(.25,.55))
        _grow(p,other.lerp(axis,_f(-.15,.66)),roll+_f(-.79,.74),_f(.19,.42),_f(.67,1.18),_f(.24,.83))

func _hourglass() -> void:
    spindle=Vector3(_f(.013,.207)*hand,1.,_f(-.154,.083)).normalized()
    throat=Vector3(0.,1.02,0.)
    var roll := _f(.043,.567)*hand
    var lower := _grow(throat,spindle,roll,_f(.746,.935),_f(.906,1.192),.856)
    lower.center-=spindle*lower.reach(spindle)*.86
    var attitude := Basis(Quaternion(Vector3.UP,spindle))*Basis(Vector3.BACK,PI)
    var upper := Grain.new(rng.randi(),throat,attitude*Grain.orient(Vector3.UP,roll+.092),
            _f(.687,.884),_f(.848,1.212),_f(.813,.96),weather,_f(.36,.67))
    upper.center+=spindle*upper.reach(-spindle)*.86
    gems.append(upper)
    _grow(Vector3(.53*hand,.153,_p(-.117,.181)),Vector3(.41*hand,1.,.04),
            roll+1.3,_p(.189,.381),.94,.49)

func _harp() -> void:
    var gap := _p(.614,.747)
    _grow(Vector3(-gap*hand,.68,-.079),Vector3(-_f(.226,.491)*hand,1.,_p(-.25,.04)),
            _f(.147,.674)*hand,_p(.52,.642),_f(1.99,2.42),_f(.61,.84))
    _grow(Vector3(gap*hand,.477,.027),Vector3(_f(.154,.47)*hand,1.,-.06),
            -_f(.144,.607)*hand,_p(.436,.554),_f(1.51,2.06),_f(.621,.883))
    _grow(Vector3(-.94*hand,.28,.09),Vector3(-.77*hand,.94,.02),1.23,_p(.242,.493),1.26,.55)
    _grow(Vector3(.923*hand,.19,.03),Vector3(.68*hand,.94,.132),-.79,_p(.289,.424),1.19,.66)

# Open calyx of splayed contact twins. Their thin [111] axes point
# across the rim. A low common foot leaves a shadowed hollow in front.
func _calyx() -> void:
    var stem := Vector3(hand*_p(-.34,.4),1.,_p(.51,1.05)).normalized()
    var side := stem.cross(Vector3.BACK).normalized()
    var base := Vector3(0.,.32,-.17)
    var spin := _p(-.31,.42)
    _grow(base,stem,spin,.836,.83,.47)
    var count := layout.randi_range(7,10)
    var loop := _p(.47,.615)
    for i in count:
        var azimuth := spin+TAU*(i+_p(-.11,.11))/count
        var across := side.rotated(stem,azimuth)
        var axis := (across-stem*_p(.26,.65)).normalized()
        var high := .47-.24*across.z+_p(-.135,.098)
        var center := base+stem*high+across*(loop+_p(-.084,.071))
        var facing := Grain.orient(axis,0.)*Grain.SIDE
        var roll := facing.signed_angle_to(axis.cross(stem),axis)-PI*.5+_f(-.36,.32)
        _grow(center,axis,roll,_f(.545,.797),_p(.262,.451),_p(.61,.95))
    _grow(base+Vector3(.67*hand,-.088,.36),Vector3(.46*hand,.73,.4),spin,.397,.91,.73)

func _free_grain(foot: Vector3, axis: Vector3, length: float, radius: float,
        roll: float, _double_ended: bool) -> void:
    var center := foot+axis*(length*.5)
    var aspect := clampf(length/(2.*radius),.71,1.84)
    _grow(center,axis,roll,radius*1.21,aspect,_f(.19,.62))

func _floater() -> void:
    Floater.grow(layout,_free_grain,_p(1.947,2.52),_p(.716,.955),layout.randi_range(0,4))

func _hulls(mat: ShaderMaterial) -> void:
    var origins := PackedVector4Array()
    var frames := PackedVector4Array()
    var plus := PackedVector4Array()
    var minus := PackedVector4Array()
    var habits := PackedVector4Array()
    var cuts := PackedVector4Array()
    var breaks := PackedVector4Array()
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
        if condition<88:
            breaks.append(gem.fracture)
            breaks.append(gem.flake)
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
    if condition<88:
        breaks.resize(48)
        mat.set_shader_parameter("damaged",true)
        mat.set_shader_parameter("breaks",breaks)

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
    var anchor: Grain
    for i in range(start,end):
        var other := gems[i]
        var delta := other.center-g.center
        if delta.length_squared()<.00001: return
        var d := delta.normalized()
        var need := delta.length()-.89*(g.reach(d)+other.reach(-d))
        if need<=0.:
            anchor=other
            shift=Vector3.ZERO
            break
        if need<best:
            best=need
            shift=d*need
            anchor=other
    g.center+=shift
    if condition<88 and anchor:
        var ray := g.center.direction_to(anchor.center)
        var r := g.reach(ray)
        var contact := g.center.lerp(anchor.center,r/(r+anchor.reach(-ray)))
        g.joints.append(g.local(contact))
        anchor.joints.append(anchor.local(contact))

func _seat() -> void:
    if form==3 or form==6 or form==7:
        for i in range(1,gems.size()): _join(gems[i],0,i)
        if rock:
            var delta := INF
            for g in gems:
                delta=minf(delta,g.center.y-_base_level(g))
            for g in gems: g.center.y-=delta+.09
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
            if form==5 and i<2:
                # The two tilted walls need broader roots than a short
                # tetrahedron resting on the same roof.
                g.center.y-=.284*g.scale

func _matrix(seed_v: int) -> void:
    if form==7:
        _seat()
        return
    var stream := RandomNumberGenerator.new()
    stream.seed=seed_v ^ 0x6ab5417
    host=Host.COLOURS[rock_kind].srgb_to_linear()
    var sizes := [Vector2(1.154,.912),Vector2(1.043,.849),Vector2(1.319,.992),
            Vector2(1.135,.895),Vector2(.97,.84),Vector2(1.39,.87),Vector2(1.22,1.)]
    bed=sizes[form]*Vector2(stream.randf_range(.961,1.081),stream.randf_range(.89,1.09))
    if share.kind=="wide": bed*=Vector2(1.19,1.32)
    elif share.kind=="compact": bed*=Vector2(.94,.926)
    var height := stream.randf_range(.51,.814)
    rock=Host.new(stream.randi(),rock_kind,bed,height)
    _seat()

func _finish_rock() -> void:
    if not rock: return
    surface=rock.texture_map()
    var mat := ShaderMaterial.new()
    mat.shader=_program("res://shaders/astra/sphalerite_host.gdshader")
    _ground(mat)
    rock.mesh.finish(root,"Gangue",mat,"base")
    root.set_meta("matrix",rock_kind)
    if guest:
        var accessory := ShaderMaterial.new()
        accessory.shader=_program("res://shaders/astra/sphalerite_associate.gdshader")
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
        pins["zoned"]=[target.pin()]
    if with_ribs:
        growth.terraces(gems)
        layer_count=growth.layers
        pins["hopper"]=[growth.pin]
    if form==4:
        growth.shoulder(gems[1],Vector3(-hand,.69,.19),.76,_f(.127,.219),rng.randi_range(10,17))
        if rng.randf()<.69:
            growth.shoulder(gems[1],Vector3(hand,.68,-.08),.71,.105,9)
    elif form==5:
        growth.strings(harp.sockets,hand)
        var ridge := Vector3(-hand,.05,.13)
        growth.shoulder(gems[0],ridge,.89,_f(.116,.194),rng.randi_range(9,19))
        growth.shoulder(gems[1],Vector3(hand,.18,.27),.69,_f(.12,.17),11)
    elif form==3 or (form!=7 and rng.randf()<.56):
        growth.shoulder(gems[0],Vector3(-hand,.14,.41),_f(.46,.93),_f(.081,.201),rng.randi_range(6,15))
    if with_spar or with_lead:
        guest=Associate.new()
        guest.build(seed_v,rock,gems,with_lead)
        growth.avoid=guest.foot
        pins[Associate.GALENA_KEY if with_lead else Associate.SPAR_KEY]=[guest.pin]
    if condition<88 and form!=5:
        # Form all growth (including Hopper) before the loss. Do not
        # re-roll the position of a satellite when a corner breaks.
        if form==4:
            for i in 2: gems[i].joints.append(gems[i].local(throat))
        for g in gems: g.damage(condition,1.)
        for i in range(growth.young.size()-1,-1,-1):
            var p := growth.young[i].center
            if not gems.any(func(g: Grain)->bool: return g.gap(p)<.0005):
                growth.young.remove_at(i)
    # A short list of the largest buds rooted directly on a facet. The
    # grains on the host have their own shadows baked into the height map.
    var heavy := growth.young.duplicate()
    heavy.sort_custom(func(a: Grain,b: Grain)->bool: return a.scale>b.scale)
    for i in mini(8,heavy.size()):
        var g: Grain=heavy[i]
        var p := g.center
        bud_roots.append(Vector4(p.x,p.y,p.z,g.scale*1.27))
    bud_roots.resize(8)
    if rock: growth.pockets(rock,gems)
    buds=growth.young

func _material() -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=_program("res://shaders/astra/sphalerite.gdshader")
    mat.set_shader_parameter("skin",load("res://assets/astra/sphalerite_faces.png"))
    mat.set_shader_parameter("flux",load("res://assets/astra/sphalerite_flux.png"))
    mat.set_shader_parameter("colour",colour)
    mat.set_shader_parameter("extinction",DYE[colour])
    mat.set_shader_parameter("rising",form==4)
    mat.set_shader_parameter("banded",with_bands)
    mat.set_shader_parameter("bud_roots",bud_roots)
    mat.set_shader_parameter("section",bands)
    if film: mat.set_shader_parameter("irid_area",film.area)
    if inclusion==Iris.KEY: Iris.bind(mat,&"veil_clouds",&"veil_scratches")
    if form==4:
        mat.set_shader_parameter("throat",throat)
        mat.set_shader_parameter("spindle",spindle)
        var low := spindle.dot(throat-gems[0].center)+gems[0].reach(-spindle)
        var high := spindle.dot(gems[1].center-throat)+gems[1].reach(spindle)
        mat.set_shader_parameter("chambers",Vector2(low,high))
    var backdrop: Color = GLOW[colour].srgb_to_linear()
    mat.set_shader_parameter("backdrop",Vector3(backdrop.r,backdrop.g,backdrop.b)*.067)
    _ground(mat)
    return mat

# The fan centre is vertex zero of every flat triangle. Exclude the
# normal roll at the edges from the partial coating, and keep the tiny
# buds' UV2 growth parameters outside the shared film batch.
func _coat(seed_v: int, batch: Batch) -> void:
    film=Rainbow.new()
    var paint := batch.tints.duplicate()
    var last := Vector3.INF
    var buried := false
    var camera := Vector3(0.,2.05,7.17)
    for i in range(0,batch.positions.size(),9):
        batch.tints[i].b=1.
        batch.tints[i+3].b=1.
        var mid := batch.positions[i+6]
        if mid!=last:
            last=mid
            buried=false
            var sight := mid.direction_to(camera)
            if batch.normals[i+6].dot(Grain.EYE)>.0:
                # Do not let a buried twin or the original face below
                # a Hopper step win the common module's lead patch.
                var owner := gems[int(batch.coords[i+6].x)]
                for g in gems:
                    if g!=owner and g.occludes(mid,sight):
                        buried=true
                        break
                if not buried:
                    for g in buds:
                        if g.occludes(mid,sight):
                            buried=true
                            break
        if buried: batch.tints[i+6].b=1.
    film.coat(seed_v,batch,1.,.064)
    batch.tints=paint
    root.set_meta("irid_area",film.area)
    _badge("irid",film.label(),film.pin)

func roll(seed_v: int) -> void:
    rng.seed=seed_v ^ 0x4ab4e71
    var p := rng.randf()
    form=_form(seed_v,p)
    share=_share(seed_v,form)
    p=rng.randf()
    colour=0 if p<.26 else 1 if p<.5 else 2 if p<.74 else 3 if p<.91 else 4
    weather=_f(.18,.84) if rng.randf()>.06 else .036
    phase=rng.randf()
    hand=-1. if rng.randf()<.5 else 1.
    var traits := RandomNumberGenerator.new()
    traits.seed=seed_v ^ 0x37b90a21
    var chance := traits.randf()
    rock_kind=0 if chance<.41 else 1 if chance<.74 else 2
    var association := Associate.choose(traits.randf()) if form!=7 else ""
    with_spar=association==Associate.SPAR_KEY
    with_lead=association==Associate.GALENA_KEY
    with_bands=(form<4 or form==7) and traits.randf()<.19
    with_ribs=form<4 and traits.randf()<.15
    labels.clear()
    pins.clear()
    palette="sph_"+COLOURS[colour]
    if not NAMES[colour].is_empty(): _badge(palette,NAMES[colour],[])
    if form>=4: _badge(FORM_KEYS[form],HABITS[form],[])
    if with_bands: _badge("zoned","Zoned",[])
    if with_ribs: _badge("hopper","Hopper",[])
    if with_lead or with_spar: _badge(association,"Galena" if with_lead else "Saddle spar",[])
    inclusion=""
    if form!=4 and form!=5:
        # A broad window is needed for either internal growth record.
        # Thin calyx petals and the stepped faces have their own detail.
        traits.seed=seed_v ^ 0x4ca193
        var interior := traits.randf()
        if not with_ribs and form!=6 and labels.size()<5:
            if interior<.136:
                inclusion="phantom"
                _badge(inclusion,"Phantom",[])
            elif interior<.252:
                inclusion=Iris.KEY
                _badge(inclusion,Iris.LABEL,[])
        traits.seed=seed_v ^ 0x7f491ad
        if traits.randf()<.122 and labels.size()<5: _badge("irid","Rainbow film",[])
        traits.seed=seed_v ^ 0x18ad911c
        var growth := traits.randf()
        if form<4 and share.kind=="wide" and growth<.065 and labels.size()<5:
            _badge("sprout","Living druse",[])
        elif growth>.876 and labels.size()<5 and not with_ribs:
            _badge("druzy","Druzy",[])

func generate(seed_v: int) -> Node3D:
    root=Node3D.new()
    roll(seed_v)
    layout.seed=seed_v ^ 0x580635d
    match form:
        0: _keystone()
        1: _comb()
        2: _pocket()
        3: _burr()
        4: _hourglass()
        5: _harp()
        6: _calyx()
        7: _floater()
    _matrix(seed_v)
    var focal := gems[0].pin()
    if form==5:
        # Cut before locating sockets so the wire still terminates
        # inside the two remaining walls on damaged specimens.
        for g in gems: g.damage(condition,.73)
        harp=Harp.new()
        harp.build(seed_v ^ 0x7aff39,root,gems[0],gems[1])
        focal=harp.pin
    elif form==4 or form==6:
        focal=gems[1].pin()
    var tint_grain := gems[0] if form>=4 else gems[1]
    if labels.has(palette): pins[palette]=[tint_grain.pin()]
    if form>=4: pins[FORM_KEYS[form]]=[focal]
    _secondary(seed_v)
    _finish_rock()
    var batch := Batch.new()
    for i in gems.size():
        gems[i].emit(batch,i)
    if labels.has("irid"): _coat(seed_v,batch)
    for g in buds:
        g.emit(batch,24,true)
    var mat := _material()
    batch.finish(root,"Blende",mat,"crystal")
    var sites := Sites.new(gems,buds,rock,root)
    sites.resolve(pins,palette,FORM_KEYS[form],layer_count,bands,guest)
    if not inclusion.is_empty():
        var focus := sites.window(pins,inclusion)
        mat.set_shader_parameter("phantom_id" if inclusion=="phantom" else "veil_id",focus)
    var deposits: Deposits
    if labels.has("druzy"):
        deposits=Deposits.new()
        pins["druzy"]=[deposits.deposit(root,seed_v,gems,batch,pins,sites.camera,GLOW[colour])]
    var bounds := AABB()
    for child: MeshInstance3D in root.get_children():
        var box := child.get_aabb()
        bounds=bounds.merge(box) if bounds.has_volume() else box
    # Game volume conventions: closed, oriented shells before display
    # scaling. Count ZnS and gangue separately, never the metal or guest.
    var volume := batch.volume()
    root.set_meta("mass",{rock=rock.mesh.volume()*1.47 if rock else 0.,min=volume*4.06,
            units=volume,span=bounds.get_longest_axis_size()})
    root.set_meta("rock_share",share)
    root.set_meta("palette",palette)
    if not rock: Floater.publish(root)
    var survey := Life.new(rock)
    if rock:
        survey.crystals(gems)
        survey.crystals(buds)
        if guest: survey.obstacle(guest.mesh.positions)
        if harp: survey.obstacle(harp.threads.positions)
    if deposits: survey.obstacle(deposits.dust.positions,72*8)
    survey.publish(root,batch.positions)
    if labels.has("sprout"):
        deposits=Deposits.new()
        pins["sprout"]=[deposits.grow(root,seed_v,DYE[colour],GLOW[colour])]
    root.name=TITLE
    root.set_meta("astra_genes",labels)
    root.set_meta("grown",pins)
    root.set_meta("glow",GLOW[colour])
    root.set_meta("composition",FORMS[form])
    return root
