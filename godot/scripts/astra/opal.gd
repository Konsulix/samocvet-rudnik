## Precious opal, Whale Cove. No tree access or GPU readback in build.
extends RefCounted

const TITLE := "Precious Opal"
const Nodule := preload("res://scripts/astra/opal_nodule.gd")
const Bloom := preload("res://scripts/astra/opal_bloom.gd")
const Rock := preload("res://scripts/astra/opal_rock.gd")
const Seam := preload("res://scripts/astra/opal_seam.gd")
const Fossils := preload("res://scripts/astra/opal_fossils.gd")
const Geode := preload("res://scripts/astra/opal_geode.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const FOSSILS := ["Shark tooth","Sea urchin","Scallop","Belemnite"]
const Shell := preload("res://scripts/astra/opal_shell.gd")
const Surf := preload("res://scripts/astra/opal_surf.gd")
const Thunder := preload("res://scripts/astra/opal_thunder.gd")
const BODIES := ["Black opal","Milk opal","Honey opal","Water opal"]
const BODY_KEYS := ["opal_black","opal_milk","opal_honey","opal_water"]
const PLAYS := ["Broad flash","Harlequin","Ribbon fire"]
const PLAY_KEYS := ["opal_flash","opal_harlequin","opal_ribbon"]
const HALO := ["335571","554655","47344b","345862"]

static var opal_shader := load("res://shaders/astra/opal_light.gdshader") as Shader
static var abyss_shader := load("res://shaders/astra/opal_abyss.gdshader") as Shader
static var bloom_shader := load("res://shaders/astra/opal_bloom.gdshader") as Shader
static var thunder_shader := load("res://shaders/astra/opal_thunder.gdshader") as Shader
static var vein_shader := load("res://shaders/astra/opal_vein.gdshader") as Shader
static var foam_shader := load("res://shaders/astra/opal_spray.gdshader") as Shader
static var domains := load("res://assets/astra/opal_mosaic.png") as Texture2D
static var tiles := load("res://assets/astra/opal_tiles.png") as Texture2D
static var silt := load("res://assets/astra/opal_silt.png") as Texture2D

static func traits(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x106af357
    var c := rng.randf()
    var body := 0 if c<0.44 else (1 if c<0.7 else (2 if c<0.88 else 3))
    var d := rng.randf()
    var play := 0 if d<0.63 else (1 if d<0.84 else 2)
    var u := rng.randf()
    # Reuse the old single roll. The two edges of the rose interval keep
    # both the early milk rose and the late black rose, without seed overrides.
    var form := "nobby" if u<0.205 else ("nut" if u<0.465 else "seam")
    var fossil := -1
    if u>=0.700 and u<0.788:
        fossil=clampi(floori((u-0.700)/0.022),0,3)
        form="shell" if fossil==2 else "cast"
    elif u>=0.788 and u<0.876:
        form="geode" if u<0.832 else "pair"
    elif u>=0.876:
        form="nobby" if u<0.940 else "nut"
    if u>=0.015 and u<0.0315: form="abyss"
    if (u>=0.285 and u<0.294) or (u>=0.312 and u<0.320): form="bloom"
    if u>=0.526 and u<0.545: form="thunder"
    if u>=0.887 and u<0.903: form="surf"
    if u>=0.950 and u<0.965:
        form="eclipse"
        body=0
    var badges := {}
    # Black, broad flash and the host layouts are ordinary. Keep their
    # palette and pattern for the renderer and for opal grown on skulls.
    if body!=0: badges[BODY_KEYS[body]]=BODIES[body]
    if play!=0: badges[PLAY_KEYS[play]]=PLAYS[play]
    var bed := rng.randi_range(0,2)
    if fossil>=0: badges["pseudo"]="Pseudomorph"
    if form in ["geode","pair"]: badges["druzy"]="Druzy"
    if form=="surf": badges["opal_surf"]="Fossil surf"
    if form=="eclipse": badges["hidden_horizon"]="Hidden horizon"
    if form=="abyss": badges["opal_abyss"]="Bottomless"
    if form=="bloom": badges["opal_bloom"]="Fracture rose"
    if form=="thunder": badges["opal_thunder"]="Fossil bolt"
    return {body=body,play=play,shape=form,roll=u,rock=bed,badges=badges,fossil=fossil}

static func rock_share(seed_v: int) -> Dictionary:
    var form: String=traits(seed_v).shape
    if form in ["nobby","abyss","shell","cast"]: return {kind="none",open=0.0}
    var expected := Vector3(0.23,0.42,0.60)
    if form in ["geode","pair"]: expected=Vector3(0.16,0.26,0.37)
    elif form=="seam": expected=Vector3(0.34,0.51,0.66)
    return RockShare.roll(seed_v ^ 0x65326a,expected)

static func genes(seed_v: int) -> Dictionary:
    return traits(seed_v).badges

static func enamel(plan: Dictionary, rng: RandomNumberGenerator) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    match plan.shape:
        "seam": mat.shader=vein_shader
        "abyss": mat.shader=abyss_shader
        "bloom": mat.shader=bloom_shader
        "thunder": mat.shader=thunder_shader
        _: mat.shader=opal_shader
    mat.set_shader_parameter("mosaic",tiles if plan.play==1 else domains)
    mat.set_shader_parameter("silt",silt)
    mat.set_shader_parameter("body",plan.body)
    mat.set_shader_parameter("pattern",plan.play)
    mat.set_shader_parameter("salt",Vector4(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    mat.set_shader_parameter("slope",rng.randf_range(-0.88,0.88))
    mat.set_shader_parameter("grain",rng.randf_range(0.82,1.27))
    return mat

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    root.set_meta("opal_seed",seed_v)
    var plan := traits(seed_v)
    root.set_meta("integ",clampi(int(opts.get("integ",100)),0,100))
    root.set_meta("palette",BODY_KEYS[plan.body])
    root.set_meta("astra_tint",BODIES[plan.body])
    root.set_meta("rock_share",rock_share(seed_v))
    root.set_meta("astra_genes",plan.badges)
    root.set_meta("composition",plan.shape)
    root.set_meta("astra_palette",BODIES[plan.body])
    root.set_meta("glow",Color(HALO[plan.body]))
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.62)
    var rng := RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x711afb25
    var mat := enamel(plan,rng)
    var targets := {}
    if plan.shape=="nut":
        nut(root,seed_v,plan,targets,rng,mat)
    elif plan.shape=="seam":
        var band := Seam.new(seed_v)
        var sites := band.grow(root,seed_v,plan.rock,mat)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
    elif plan.fossil>=0:
        root.set_meta("opal_cast",FOSSILS[plan.fossil])
        var sites: Dictionary
        if plan.shape=="shell":
            sites=Shell.new(seed_v).grow(root,mat)
        else:
            sites=Fossils.new(seed_v).grow(root,mat,plan.fossil)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
        targets["pseudo"]=[sites.shell]
    elif plan.shape in ["geode","pair"]:
        var cavity := Geode.new(seed_v)
        var sites := cavity.grow(root,plan,mat)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
        targets["druzy"]=[sites.druzy]
    elif plan.shape=="surf":
        var sea := Surf.new(seed_v)
        var foam := ShaderMaterial.new()
        foam.shader=foam_shader
        foam.set_shader_parameter("silt",silt)
        foam.set_shader_parameter("tint",Vector3(0.094,0.41,0.51) if plan.body!=2 else Vector3(0.57,0.24,0.09))
        var sites := sea.grow(root,seed_v,plan.rock,mat,foam)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
        targets["opal_surf"]=[sites.surf]
    elif plan.shape=="eclipse":
        eclipse(root,seed_v,plan,targets,rng,mat)
    elif plan.shape=="thunder":
        var strike := Thunder.new(seed_v)
        var sites := strike.grow(root,seed_v,plan.rock,mat)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
        targets["opal_thunder"]=[sites.bolt]
    elif plan.shape=="bloom":
        var flower := Bloom.new(seed_v)
        var sites := flower.grow(root,seed_v,plan.rock,mat)
        targets[BODY_KEYS[plan.body]]=[sites.body]
        targets[PLAY_KEYS[plan.play]]=[sites.flash]
        targets["opal_bloom"]=[sites.bloom]
    elif plan.shape=="abyss":
        abyss(root,plan,targets,rng,mat)
    else:
        free_stone(root,plan,targets,rng,mat)
    # Even on a nearly upright specimen, the preferred rocking direction of
    # the plates has a horizontal component in the frame used by the card.
    var bounds := AABB()
    var host := 0.0
    var glass_volume := 0.0
    for piece: MeshInstance3D in root.get_children():
        var extent: AABB=piece.transform*piece.get_aabb()
        bounds=bounds.merge(extent) if bounds.has_volume() else extent
        var volume: float=piece.get_meta("opal_volume",0.0)
        if piece.has_meta("base"):
            var vein: float=piece.get_meta("opal_fill",0.0)
            host+=volume-vein
            glass_volume+=vein
        else:
            glass_volume+=volume
        var glass := piece.mesh.surface_get_material(0) as ShaderMaterial
        if glass.shader!=mat.shader: continue
        var across := piece.basis.inverse()*Vector3.RIGHT
        glass.set_shader_parameter("roll_axis",Vector3.RIGHT.lerp(across.normalized(),0.74).normalized())
    # Split the closed seam into host and glass at its actual horizons.
    var mineral := 1.47*glass_volume
    host*=1.47
    root.set_meta("mass",{rock=host,min=mineral,span=bounds.get_longest_axis_size(),units=host*2.7+mineral*2.1})
    targets.erase(BODY_KEYS[0])
    targets.erase(PLAY_KEYS[0])
    root.set_meta("grown",targets)
    return root

static func free_stone(root: Node3D, plan: Dictionary, targets: Dictionary, rng: RandomNumberGenerator, mat: ShaderMaterial) -> void:
    var hero := Nodule.new()
    var dims := Vector3(1,rng.randf_range(0.63,1.01),rng.randf_range(0.39,0.77))
    var angle := rng.randf_range(-1.4,1.4)
    var frame := Transform3D(Basis(Vector3.BACK,angle),Vector3.ZERO)
    hero.make(rng,dims,72,sqrt(rng.randf()))
    hero.mount(root,mat,frame)
    targets[BODY_KEYS[plan.body]]=[hero.site(Vector3(-0.5,-0.27,0.83))]
    targets[PLAY_KEYS[plan.play]]=[hero.site(Vector3(0.41,0.27,0.85))]

# Two broken windows cut into the same, unfinished infill. Both faces
# open inwards onto successively smaller casts of the first cavity.
static func abyss(root: Node3D, plan: Dictionary, targets: Dictionary, rng: RandomNumberGenerator, mat: ShaderMaterial) -> void:
    var hero := Nodule.new()
    var dims := Vector3(rng.randf_range(0.77,1.00),1.05,rng.randf_range(0.49,0.68))
    var frame := Transform3D(Basis(Vector3.BACK,rng.randf_range(-1.3,1.3)),Vector3.ZERO)
    var faces := PackedVector4Array()
    var off := rng.randf_range(-0.67,0.67)
    for i in 8:
        var a := off+(i+rng.randf_range(-0.28,0.28))*TAU/8
        faces.append(Vector4(cos(a),sin(a),rng.randf_range(-0.22,0.22),rng.randf_range(0.72,1.03)))
    faces.append(Vector4(rng.randf_range(-0.087,0.087),rng.randf_range(-0.059,0.052),1,0.69))
    faces.append(Vector4(-0.09,0.084,-1,0.68))
    faces.append(Vector4(cos(off),sin(off),0.65,1.016))
    faces.append(Vector4(-sin(off),cos(off),-0.64,1.01))
    hero.make(rng,dims,80,rng.randf_range(0.22,0.64),true,faces)
    hero.mount(root,mat,frame)
    targets[BODY_KEYS[plan.body]]=[hero.site(Vector3(-0.59,-0.28,0.69))]
    targets[PLAY_KEYS[plan.play]]=[hero.site(Vector3(0.4,0.48,0.71))]
    var salt: Vector4=mat.get_shader_parameter("salt")
    var mouth := Vector2(salt.x-0.5,salt.y-0.5)*0.18
    var lean := Vector2(salt.z-0.5,salt.w-0.5)*0.47
    var waist := Vector3((mouth.x+lean.x)*dims.x,(mouth.y+lean.y)*dims.y,0)
    mat.set_shader_parameter("opening",mouth)
    mat.set_shader_parameter("drift",lean)
    targets["opal_abyss"]=[hero.window_site(waist)]

static func nut(root: Node3D, sd: int, plan: Dictionary, targets: Dictionary, rng: RandomNumberGenerator, mat: ShaderMaterial) -> void:
    var rock := Rock.new(sd,plan.rock)
    var h := rng.randf_range(0.71,0.93)
    var depth := rng.randf_range(0.35,0.56)
    var angle := rng.randf_range(-1.11,1.11)
    var frame := Transform3D(Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,rng.randf_range(-0.33,0.11)),Vector3.ZERO)
    var hero := Nodule.new()
    var w := rng.randf_range(0.84,1.02)
    var dims := Vector3(w,h*rng.randf_range(0.79,1.05),rng.randf_range(0.37,0.53))
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var pos := Vector3(-side*rng.randf_range(0.037,0.16),rng.randf_range(-0.10,0.11),depth*0.84-dims.z*rng.randf_range(0.36,0.55))
    var local := Transform3D(Basis(Vector3.BACK,rng.randf_range(-0.35,0.35)),pos)
    hero.make(rng,dims,64,sqrt(rng.randf())*0.86)
    var margin := Rock.margin(root)
    rock.block(Vector3(margin,h*margin,depth),82)
    rock.socket(local,dims,side)
    rock.profile()
    rock.beneath(mat,local)
    hero.mount(root,mat,frame*local)
    rock.touch(local,hero.axes,hero.cuts)
    targets[BODY_KEYS[plan.body]]=[hero.site(Vector3(-0.44,-0.15,0.84))]
    targets[PLAY_KEYS[plan.play]]=[hero.site(Vector3(0.18,0.37,0.85))]
    var attempts := rng.randi_range(1,3)
    for i in attempts:
        var a := rng.randf_range(-0.88,-0.39)+i*0.49
        var xy := Vector2(side*0.743*cos(a),h*0.88*sin(a))
        var level := rock.chart.front(xy)
        if level<0.10: continue
        var extra := Nodule.new()
        var r := rng.randf_range(0.13,0.24)/(1.0+0.43*i)
        var off := Vector3(xy.x,xy.y,level-0.20*r)
        var pivot := Transform3D(Basis(Vector3.BACK,1.3+side*a).scaled(Vector3.ONE*r),off)
        extra.make(rng,Vector3(1,rng.randf_range(0.47,0.72),0.51),24,0.71)
        var lacquer := enamel(plan,rng)
        rock.beneath(lacquer,pivot)
        extra.mount(root,lacquer,frame*pivot)
        rock.touch(pivot,extra.axes,extra.cuts)
    rock.mount(root,frame)

static func eclipse(root: Node3D, sd: int, plan: Dictionary, targets: Dictionary, rng: RandomNumberGenerator, mat: ShaderMaterial) -> void:
    var frame := Transform3D(Basis(Vector3.BACK,rng.randf_range(-0.39,0.39)),Vector3.ZERO)
    var hero := Nodule.new()
    var dims := Vector3(rng.randf_range(0.726,0.921),1.1,rng.randf_range(0.543,0.674))
    hero.make(rng,dims,76,rng.randf_range(0.19,0.77),true)
    var rock := Rock.new(sd,plan.rock)
    var rise := rng.randf_range(-0.41,0.41)
    rock.block(Vector3(rng.randf_range(0.736,0.883),0.371,0.632),58,Vector3(0.037,-0.648,-0.049))
    for i in rock.skin.points.size():
        var p := rock.skin.points[i]
        p.y+=p.x*(rise+p.x*0.198)
        rock.skin.points[i]=p
    rock.skin.smooth()
    rock.profile()
    rock.touch(Transform3D.IDENTITY,dims,hero.cuts)
    rock.mount(root,frame)
    rock.beneath(mat,Transform3D.IDENTITY)
    # Two distinct spheres, each clear of the walls and the other body.
    var r := rng.randf_range(0.148,0.177)
    var x := rng.randf_range(-0.081,0.083)
    var y := rng.randf_range(0.026,0.149)
    var sun := Vector4(x,y,-1.126*r,r)
    var moon := Vector4(x+rng.randf_range(-0.016,0.033),y+rng.randf_range(0.009,0.047),1.126*r,1.011*r)
    mat.set_shader_parameter("sun",sun)
    mat.set_shader_parameter("moon",moon)
    hero.mount(root,mat,frame)
    root.set_meta("glow",Color("51405a"))
    targets[BODY_KEYS[plan.body]]=[hero.site(Vector3(-0.53,0.204,0.78))]
    targets[PLAY_KEYS[plan.play]]=[hero.site(Vector3(0.36,0.486,0.71))]
    targets["hidden_horizon"]=[hero.site(Vector3(x/dims.x,y/dims.y,0.794))]
