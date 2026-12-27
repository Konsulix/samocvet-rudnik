## Broken volcanic glass. All dimensions below are in specimen space.
extends RefCounted

const TITLE := "Obsidian"
const Shell := preload("res://scripts/astra/obsidian_shell.gd")
const Layout := preload("res://scripts/astra/obsidian_layout.gd")
const Tuff := preload("res://scripts/astra/obsidian_tuff.gd")
const Fall := preload("res://scripts/astra/obsidian_fall.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Sites := preload("res://scripts/astra/obsidian_sites.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")
const Sprout := preload("res://scripts/astra/common/sprout.gd")
const Coat := preload("res://scripts/astra/obsidian_druzy.gd")
const N_CUTS := 21
const DENSITY := 2.40

enum Body { PITCH, MAHOGANY, SNOW, GOLD, RAINBOW, MOON, BACKFLOW, ORACLE, ECHO, FALL }
const VARIETIES := ["","obsidian_mahogany","obsidian_snow","obsidian_sheen",
    "irid","hidden_horizon","obsidian_backflow","obsidian_oracle","obsidian_echo",
    "obsidian_fall"]
const NAMES := ["","Mahogany","Snowflake","Gold sheen","Rainbow film","Hidden horizon","Backflow",
    "Oracle","Aftershock","Glassfall"]
const GLOW := [Color("405064"),Color("68483e"),Color("475d74"),Color("675236"),
    Color("374c62"),Color("365276"),Color("694032"),Color("645038"),Color("325569"),Color("625243")]

var _rng := RandomNumberGenerator.new()
var _glass := Shell.new()
var _centers := PackedVector4Array()
var _sizes := PackedVector4Array()
var _turns := PackedVector4Array()
var _curls := PackedVector4Array()
var _patina: float
var _bed := Tuff.new()
var _body: int = Body.PITCH
var _fall: Fall
var _level := 0
var _impact := RandomNumberGenerator.new()

# Give each impossible effect three places in every 200 finds. Rank
# compatible pieces by distance to a point inside their former roll band.
# This preserves old colours and avoids competing independent 1.5% rolls.
const SPROUT := -1
const CENTRES := {Body.MOON:0.036,Body.BACKFLOW:0.195,Body.ORACLE:0.932,
    Body.ECHO:0.879,Body.FALL:0.817,SPROUT:0.081}
const BATCH := 200
static var _lock := Mutex.new()
static var _first := 0
static var _wonders := {}

static func _deal(first: int) -> Dictionary:
    var ranks := {}
    for kind in CENTRES: ranks[kind]=[]
    var rng := RandomNumberGenerator.new()
    for i in BATCH:
        var sd := first+i
        rng.seed=sd ^ 0x7CAC56A
        var u := rng.randf()
        if u>=0.235 and u<0.79: continue
        var form := Layout.choose(sd)
        var broad := form==Layout.Form.FLAKE or form==Layout.Form.FLOW
        if broad or form==Layout.Form.CLEFT:
            ranks[Body.ECHO].append(Vector2(absf(u-CENTRES[Body.ECHO]),i))
        if broad:
            ranks[Body.MOON].append(Vector2(absf(u-CENTRES[Body.MOON]),i))
            ranks[Body.ORACLE].append(Vector2(absf(u-CENTRES[Body.ORACLE]),i))
        if form in [Layout.Form.CLEFT,Layout.Form.FLOW]:
            ranks[Body.FALL].append(Vector2(absf(u-CENTRES[Body.FALL]),i))
        if broad or form in [Layout.Form.CLEFT,Layout.Form.FAN]:
            ranks[Body.BACKFLOW].append(Vector2(absf(u-CENTRES[Body.BACKFLOW]),i))
        if form in [Layout.Form.CLEFT,Layout.Form.FAN,Layout.Form.BLISTER]:
            ranks[SPROUT].append(Vector2(absf(u-CENTRES[SPROUT]),i))
    var result := {}
    for kind in ranks:
        ranks[kind].sort()
        var left := 3
        for pair: Vector2 in ranks[kind]:
            var sd := first+int(pair.y)
            if result.has(sd): continue
            result[sd]=kind
            left-=1
            if not left: break
    return result

static func _roll(seed_v: int) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x7CAC56A
    var u := rng.randf()
    if u>=0.235 and u<0.79:
        if u<0.385: return Body.MAHOGANY
        if u<0.525: return Body.SNOW
        if u<0.665: return Body.GOLD
        return Body.RAINBOW
    var first := seed_v-posmod(seed_v-1,BATCH)
    _lock.lock()
    if first!=_first:
        _wonders=_deal(first)
        _first=first
    var result := int(_wonders.get(seed_v,Body.PITCH))
    _lock.unlock()
    return result

static func variety(seed_v: int) -> int:
    return maxi(Body.PITCH,_roll(seed_v))

static func genes(seed_v: int) -> Dictionary:
    var labels := {}
    match Layout.choose(seed_v):
        Layout.Form.BLISTER: labels[Layout.Atypical.KEY]=Layout.Atypical.LABEL
        Layout.Form.FLOAT: labels["floater"]="Floater"
        Layout.Form.TEARS: labels["obsidian_tears"]="Apache tears"
        Layout.Form.ROSE: labels["obsidian_rose"]="Night rose"
    var kind := _roll(seed_v)
    if kind>Body.PITCH: labels[VARIETIES[kind]]=NAMES[kind]
    # A common gene, about 5% of all finds: the slice dealt with the wonders and a stream of its own.
    var young := RandomNumberGenerator.new()
    young.seed=seed_v ^ 0x3C1D77B
    var ledge := Layout.choose(seed_v) in [Layout.Form.CLEFT,Layout.Form.FAN,Layout.Form.BLISTER]
    if kind==SPROUT or (ledge and kind>=Body.PITCH and kind<=Body.RAINBOW and young.randf()<0.092): labels["sprout"]="Living druse"
    if kind>=Body.PITCH and kind<=Body.RAINBOW and Coat.occurs(seed_v): labels["druzy"]="Druzy"
    return labels

static func rock_share(seed_v: int) -> Dictionary:
    if Layout.choose(seed_v) in [Layout.Form.FLAKE,Layout.Form.FLOAT]: return {kind="none",open=0.0}
    # This stream leaves the original twelve gallery footprints at medium.
    # Mean exposed area measured on a 28 x 28 grid over finds 1..300.
    return RockShare.roll(seed_v ^ 0x70753B,Vector3(0.42,0.45,0.54))

static func build(seed_v: int, opts := {}) -> Node3D:
    return new()._make(seed_v,clampi(int(opts.get("integ",100)),0,100))

func _f(low: float, high: float) -> float:
    return _rng.randf_range(low,high)

func _flake(at: Vector3, pose: Basis, size: Vector3, steps: int, shape: int) -> void:
    var id := _centers.size()
    var q := pose.get_rotation_quaternion()
    _centers.append(Vector4(at.x,at.y,at.z,_f(0,80)))
    _turns.append(Vector4(q.x,q.y,q.z,q.w))
    var density := _f(0.86,1.3)*clampf(pow(0.36/size.z,0.65),0.84,2.7)
    if shape==Layout.Shape.NODULE: density*=-1.24
    elif shape==Layout.Shape.PETAL: density*=2.02
    _sizes.append(Vector4(size.x,size.y,size.z,density))
    var wear := 0.016+0.031*_patina
    var scars := roundi(steps*(0.62+0.87*_patina))
    _glass.curl=Vector4.ZERO
    if shape==Layout.Shape.BASIN:
        _basin()
        scars=roundi(0.65*steps)
        wear=0.011
    elif shape==Layout.Shape.NODULE:
        # A rounded residual skin with a few new scars where perlite spalled.
        _glass.cut(Vector3.BACK,1.0,1.0)
        var spot := _f(0,TAU)
        _glass.cut(Vector3(cos(spot)*0.81,sin(spot)*0.81,1.0),_f(0.61,0.88),_f(-0.88,-0.29))
        for i in N_CUTS-2:
            var a := spot+2.39996*i
            var axis := Vector3(cos(a),sin(a),_f(-1.3,1.18))
            var reach := _f(0.67,0.88) if i<3 else _f(0.86,1.11)
            _glass.cut(axis,reach,_f(-1.2,0.41))
        _glass.curl=Vector4(_f(-0.16,0.24),_f(-0.19,0.18),0.12,_f(-0.17,0.17))
        wear=0.062
        scars=roundi(0.5*steps)
    elif shape==Layout.Shape.PETAL:
        _petal()
        _glass.curl=Vector4(_f(1.23,1.96),_f(-0.32,-0.11),_f(-0.29,0.25),_f(-0.18,0.21))
        scars=roundi(steps*0.38)
        wear*=0.69
    else:
        _break(shape)
        if shape==Layout.Shape.SPINDLE:
            _glass.curl=Vector4(_f(-0.33,0.64),_f(-0.52,0.49),_f(-0.47,0.38),_f(-0.29,0.33))
        elif shape==Layout.Shape.SLICE:
            _glass.curl=Vector4(_f(-0.67,0.88),_f(-0.54,0.46),_f(-0.37,0.56),_f(-0.41,0.39))
        elif shape==Layout.Shape.KNIFE:
            _glass.curl=Vector4(_f(-0.44,0.66),_f(-0.43,0.37),_f(-0.29,0.26),_f(-0.33,0.31))
    _curls.append(_glass.curl)
    _glass.chip(_rng,scars,wear)
    if _level>0:
        var damage := _level
        var tilt := _impact.randf_range(0.24,0.82)*(-1 if _impact.randf()<0.5 else 1)
        if _body==Body.FALL:
            # Keep the pool and its load-bearing upright. Break the
            # projecting end, leaving enough roof for the plumb line.
            if id<2: damage=0
            if id==2: tilt*=0.28
        elif id>0 and _impact.randf()>0.19*_level:
            damage=0
        _glass.fracture(Vector3(sin(tilt),cos(tilt),0),damage,N_CUTS)
    _glass.shell(id,at,pose,size,steps)
    assert(_glass.cuts.size()==(N_CUTS+(3 if _level else 0))*(id+1))

func _basin() -> void:
    # Glass lapped smooth on top, freshly broken below the meniscus.
    _glass.cut(Vector3.BACK,0.78,0.0)
    _glass.cut(Vector3(_f(-0.15,0.15),0.11,-1),0.93,0.03)
    var start := _f(0.0,TAU)
    for i in N_CUTS-2:
        var a := start+2.39996*i
        var dip := _f(-0.42,0.27) if i<9 else _f(0.32,0.85)
        _glass.cut(Vector3(cos(a),sin(a),dip),_f(0.88,1.08),_f(-0.6,0.17))

func _petal() -> void:
    _glass.cut(Vector3(_f(-0.11,0.13),0.17,1),_f(0.52,0.74),_f(-0.71,-0.14))
    _glass.cut(Vector3(0,0.08,-1),0.67,0.21)
    _glass.cut(Vector3(_f(-0.21,0.14),1,0),_f(0.86,1.06),_f(0.24,0.59))
    _glass.cut(Vector3(0,-1,0),1.0,0.1)
    for s in [-1,1]:
        _glass.cut(Vector3(s,-0.76,0),_f(0.63,0.79),0.27)
        _glass.cut(Vector3(s,0.18,_f(-0.25,0.25)),_f(0.87,1.09),0.26)
        _glass.cut(Vector3(s*0.69,0.77,_f(-0.23,0.42)),_f(0.9,1.05),0.37)
    for i in N_CUTS-10:
        var a := _f(-0.48,PI+0.58)
        var dip := _f(0.37,1.5)*(-1 if i%3==2 else 1)
        _glass.cut(Vector3(cos(a),sin(a),dip),_f(0.78,1.06),_f(-2.01,-0.41))

func _break(shape: int) -> void:
    var tilt := Vector3(_f(-0.18,0.18),_f(-0.22,0.18),1)
    _glass.cut(tilt,_f(0.61,0.82),_f(-0.92,-0.27))
    _glass.cut(Vector3(_f(-0.33,0.23),_f(-0.26,0.21),-1),_f(0.66,0.9),_f(-0.56,0.41))
    # An uneven girdle left by the parent block. Cuts at the edge have
    # their own rake, so the two faces need not have the same silhouette.
    var start := _f(0,TAU)
    var waist := _rng.randi_range(6,8)
    if shape==Layout.Shape.SPINDLE:
        for s in [-1,1]:
            for side in [-1,1]:
                _glass.cut(Vector3(side,s*_f(0.73,1.14),_f(-0.26,0.23)),_f(0.63,0.79),_f(-0.34,0.15))
            _glass.cut(Vector3(_f(-0.26,0.21),s,_f(-0.3,0.39)),_f(0.85,1.06),_f(-0.28,0.36))
        waist=6
    elif shape==Layout.Shape.SLICE:
        # A diagonal second blow sheared off the point.
        var hand := -1.0 if _rng.randf()<0.5 else 1.0
        _glass.cut(Vector3(hand,_f(0.64,1.18),_f(-0.33,0.16)),_f(0.61,0.84),_f(-0.61,-0.13))
        _glass.cut(Vector3(-hand,_f(-0.16,0.33),_f(-0.31,0.43)),_f(0.72,0.99),_f(-0.38,0.18))
        _glass.cut(Vector3(-hand*_f(0.12,0.53),1,_f(-0.46,0.58)),_f(0.63,0.93),_f(-0.83,-0.26))
        for side in [-1,1]:
            _glass.cut(Vector3(side,-0.57,_f(-0.19,0.32)),_f(0.62,0.94),_f(-0.21,0.21))
        _glass.cut(Vector3(0,-1,_f(-0.18,0.18)),0.96,0.04)
        waist=6
    elif shape==Layout.Shape.KNIFE:
        # Two unequal flanks meeting at the high end of a long flake.
        for sign_x in [-1.0,1.0]:
            var slope := _f(0.51,1.21)
            _glass.cut(Vector3(sign_x,slope,_f(-0.23,0.18)),_f(0.61,0.79),_f(-0.55,-0.11))
            _glass.cut(Vector3(sign_x,-0.41,_f(-0.4,0.32)),_f(0.81,1.06),_f(-0.1,0.31))
        _glass.cut(Vector3(_f(-0.4,0.4),-1,0),0.91,0.22)
        _glass.cut(Vector3(_f(-0.62,0.63),1,_f(-0.61,0.71)),_f(0.91,1.32),-0.18)
        waist=6
    else:
        for i in waist:
            var a := start+TAU*(i+_f(-0.23,0.23))/waist
            _glass.cut(Vector3(cos(a),sin(a),_f(-0.38,0.38)),_f(0.77,1.08),_f(-0.36,0.32))
    # Successive percussion scars eat into the rim from both sides.
    var total := N_CUTS-waist-2
    for i in total:
        var a := start+i*2.39996+_f(-0.48,0.48)
        var side := -1.0 if i%3==2 else 1.0
        var dip := _f(0.39,1.42)
        var axis := Vector3(cos(a),sin(a),side*dip)
        var radius := _f(0.76,1.065)
        _glass.cut(axis,radius,_f(-2.44,-0.44))

func _contacts(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("neighbors",_centers.size())
    mat.set_shader_parameter("cores",_centers)
    mat.set_shader_parameter("spans",_sizes)
    mat.set_shader_parameter("spins",_turns)
    mat.set_shader_parameter("curls",_curls)
    if not _bed.mesh.cuts.is_empty(): _bed.contact(mat)

func _material(bud := false) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    if bud:
        mat.shader=load("res://shaders/astra/obsidian_sprout.gdshader")
    elif _fall:
        mat.shader=load("res://shaders/astra/obsidian_basin.gdshader")
        _fall.bind(mat)
    elif _body in [Body.ORACLE,Body.ECHO]:
        mat.shader=load("res://shaders/astra/obsidian_wonders.gdshader")
    else:
        mat.shader=load("res://shaders/astra/obsidian.gdshader")
    mat.set_shader_parameter("cuts",_glass.cuts)
    mat.set_shader_parameter("fractures",3 if _level else 0)
    _contacts(mat)
    mat.set_shader_parameter("melt",load("res://assets/astra/obsidian_melt.png"))
    mat.set_shader_parameter("patina",_patina)
    mat.set_shader_parameter("variety",_body)
    if _body==Body.RAINBOW: mat.set_shader_parameter("irid_area",1.0)
    if _body==Body.ECHO:
        mat.set_shader_parameter("deposits",load("res://assets/astra/obsidian_hackle.png"))
    elif _body not in [Body.PITCH,Body.MOON,Body.FALL]:
        mat.set_shader_parameter("deposits",load("res://assets/astra/obsidian_deposits.png"))
    return mat

# The shared animation grows each body along local +Y. Use the same
# knapping and glass as a full blade, at the resolution of a small spall.
static func _bud(root: Node3D, rng: RandomNumberGenerator, radius: float, length: float) -> MeshInstance3D:
    var bud=new()
    bud._rng.seed=rng.randi()
    bud._patina=rng.randf_range(0.05,0.27)
    var size := Vector3(radius*0.83,length*0.657,radius*0.54)
    bud._flake(Vector3.UP*length*0.47,Basis.IDENTITY,size,8,Layout.Shape.KNIFE)
    bud._glass.measure()
    var mat: ShaderMaterial=bud._material(true)
    var part: MeshInstance3D=bud._glass.finish(root,"Vitrified",mat,"crystal")
    part.material_override=mat
    part.set_meta("sprout_faces",bud._glass.faces)
    return part

func _echo_pin(part: Dictionary) -> Array:
    # Undo the rotation in aftershock(). Aim a little inside the struck
    # edge, where the main branches meet even between passing fronts.
    var phase := _centers[0].w
    var axes: Vector3=part.size
    var angle := 0.71*minf(1.0,axes.x/axes.y)*sin(2.18*phase)
    if axes.x>1.17*axes.y: angle+=1.57*signf(sin(1.47*phase))
    var origin := Vector2(-0.23*sin(phase*2.7),-0.67-0.087*cos(phase*1.09))
    var branch := (origin+Vector2(0,0.26)).rotated(-angle)
    var target: Vector3=part.at+part.pose*(axes*Vector3(branch.x,branch.y,0.31))
    var pin := _glass.pin(target)
    if not _bed.mesh.cuts.is_empty():
        # A high tuff ledge can hide the heel of a blade. Trace back
        # from the card camera and follow the fracture up if necessary.
        var sight := Vector3(0.06,0.12,1.0).normalized()
        var point: Vector3=pin[0]
        var hit := _bed.mesh.surface().intersect_ray(point+3.0*sight,-sight)
        if not hit.is_empty() and sight.dot(hit.position-point)>0.0:
            pin=_glass.pin(part.at+part.pose.y*axes.y*0.15)
    return pin

func _weigh(root: Node3D) -> void:
    var units := _glass.volume
    if _fall: units+=_fall.volume()
    var box: AABB=root.get_node("Glass").get_aabb()
    if root.has_node("Matrix"): box=box.merge(root.get_node("Matrix").get_aabb())
    if root.has_node("Pitch"): box=box.merge(root.get_node("Pitch").get_aabb())
    if root.has_node("Druzy"): box=box.merge(root.get_node("Druzy").get_aabb())
    root.set_meta("mass",{span=box.size[box.size.max_axis_index()],units=units,
        min=units*DENSITY,rock=_bed.mesh.volume*1.47})

func _make(seed_v: int, integrity: int) -> Node3D:
    if Survey.prefetch.is_valid(): Survey.prefetch.call(seed_v)
    _rng.seed=seed_v ^ 0x5EBC7A5
    _impact.seed=seed_v ^ 0x47A2DC
    _level=int(integrity<88)+int(integrity<70)+int(integrity<50)
    var root := Node3D.new()
    root.name=TITLE
    _body=variety(seed_v)
    var layout := Layout.new(seed_v,_body==Body.FALL)
    var share := rock_share(seed_v)
    root.set_meta("rock_share",share)
    if not layout.bed.is_empty():
        # Only the footprint of the tuff varies. Its ledges still follow
        # the same joints and the glass meets the same fracture plane.
        if share.kind=="wide": layout.bed.size*=Vector3(1.13,1.0,1.22)
        elif share.kind=="compact": layout.bed.size*=Vector3(0.924,1.0,0.91)
        _bed.build(seed_v,layout.bed)
        if layout.form==Layout.Form.TEARS: _bed.enclose(layout.glass)
        if _bed.mesh.faces.is_empty(): _bed.mesh.measure()
    _patina=pow(_rng.randf(),0.55)
    for spec in layout.glass:
        if layout.form==Layout.Form.FLOAT and not _centers.is_empty():
            spec.at=_glass.nearest(spec.at)
        if layout.form==Layout.Form.BLISTER and spec.shape==Layout.Shape.KNIFE:
            spec.at=_glass.nearest(spec.at)
        _flake(spec.at,spec.pose,spec.size,spec.steps,spec.shape)
    _glass.measure()
    if not layout.bed.is_empty():
        var rock := _bed.material()
        _contacts(rock)
        rock.set_shader_parameter("embers",_body==Body.BACKFLOW)
        _bed.mesh.finish(root,"Matrix",rock,"base")
    if _body==Body.FALL:
        _fall=Fall.new(seed_v,_glass.surface(),layout.glass)
    _glass.finish(root,"Glass",_material(),"crystal")
    if _fall:
        var pitch := ShaderMaterial.new()
        pitch.shader=load("res://shaders/astra/obsidian_drop.gdshader")
        _contacts(pitch)
        pitch.set_shader_parameter("melt",load("res://assets/astra/obsidian_melt.png"))
        _fall.finish(root,pitch)
    if layout.bed.is_empty(): Layout.Floater.publish(root)
    var obstacles := []
    if _fall: obstacles.append(_fall.faces())
    var sites := Sites.new()
    var labels := genes(seed_v)
    if _body==Body.RAINBOW: root.set_meta("irid_area",1.0)
    root.set_meta("color_key",VARIETIES[_body] if _body in [Body.MAHOGANY,Body.SNOW,Body.GOLD] else "pitch")
    root.set_meta("composition","glassfall" if _body==Body.FALL else Layout.FORMS[layout.form])
    var marks := {}
    for gene in labels:
        var target: Vector3=layout.glass[0].at
        match gene:
            "sprout": continue
            "druzy":
                var coat := Coat.new()
                var patch := coat.grow(root,seed_v,_glass,_bed,target,marks)
                if not patch.is_empty():
                    marks[gene]=[patch]
                    obstacles.append(coat.grains.positions)
                continue
            "atypical": target=layout.glass[-1].at
            "floater": target+=layout.glass[0].pose.y*layout.glass[0].size.y*0.68
            "obsidian_tears": target=layout.glass[1].at
            "obsidian_rose": target=layout.glass[8].at
            "hidden_horizon": target+=Vector3.UP*0.19
            "obsidian_oracle": target+=Vector3.UP*0.09
            "obsidian_echo":
                marks[gene]=[_echo_pin(layout.glass[0])]
                continue
            "obsidian_fall":
                if not _fall.vents.is_empty():
                    var vent := _fall.vents[0]
                    target=Vector3(vent.x,vent.y,vent.z)
            _:
                if layout.form==Layout.Form.FAN: target=layout.glass[-2].at
                elif layout.form==Layout.Form.ROSE: target=layout.glass[6].at
                else: target+=layout.glass[0].pose.y*layout.glass[0].size.y*0.15
        marks[gene]=[_glass.pin(target)]
    _weigh(root)
    sites.publish(root,_glass,_bed.mesh,obstacles,labels.has("sprout"))
    if labels.has("sprout"):
        var span: float=root.get_meta("mass").span
        var tint := Color(0.98,0.415,0.145) if _bed.kind!=1 else Color(0.53,0.73,0.94)
        var seat := Sprout.grow(root,seed_v,_bud,span*0.045,tint)
        if not seat.is_empty():
            marks["sprout"]=[seat]
            sites.fit_buds(root)
    root.set_meta("astra_genes",labels)
    root.set_meta("grown",marks)
    if not layout.bed.is_empty(): root.set_meta("matrix",_bed.kind)
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.4)
    var glow: Color=GLOW[_body]
    if _body==Body.ORACLE:
        var cool := smoothstep(-0.51,0.36,sin(_centers[0].w*0.63))
        glow=glow.lerp(Color("385767"),cool)
    elif _body==Body.FALL:
        var silver := smoothstep(0.04,0.87,sin(_centers[2].w*0.766))
        glow=glow.lerp(Color("465974"),silver)
    root.set_meta("glow",glow)
    return root
