## Copper Mountain malachite. The roll never inspects any geometry and is
## shared by the catalog and the worker building the reward.
extends RefCounted

const TITLE := "Malachite"
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Outcrop := preload("res://scripts/astra/common/outcrop.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Field := preload("res://scripts/astra/gold_field.gd")
const Bed := preload("res://scripts/astra/malachite_bed.gd")
const Growth := preload("res://scripts/astra/malachite_growth.gd")
const Sites := preload("res://scripts/astra/malachite_sites.gd")
const Surface := preload("res://scripts/astra/malachite_surface.gd")
const Chalice := preload("res://scripts/astra/malachite_chalice.gd")
const Accessory := preload("res://scripts/astra/malachite_accessory.gd")
const ENABLE_AZURITE := true
const ENABLE_CHRYSOCOLLA := true
const RIND := preload("res://assets/astra/malachite_rind.png")
const RIBBON := preload("res://assets/astra/malachite_ribbon.png")

static var surface_shader: Shader = load("res://shaders/astra/malachite.gdshader")

static func rock_share(seed_v: int) -> Dictionary:
    # Exposed surface estimates from a vertical survey of seeds 1–2000.
    return RockShare.roll(seed_v ^ 0x7d49212,Vector3(0.381,0.494,0.621))

static func roll(seed_v: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x612cad
    var u := rng.randf()
    var form := "crust"
    if u<0.155: form="eyes"
    elif u<0.255: form="bull"
    elif u<0.335: form="river"
    elif u>=0.53 and u<0.666: form="spires"
    elif u>=0.666: form="orb"
    if u>=0.853 and u<0.92: form="cast"
    if u>=0.92: form="cup"
    if Atypical.choose(u,0.791,0.062,[1],0)==1: form="pipes"
    var chips := {}
    if form=="pipes": chips[Atypical.KEY]=Atypical.LABEL
    if form=="cup": chips.malachite_chalice="Danila's cup"
    if form=="cast": chips.malachite_after_azurite="Azurite cast"
    var magic := RandomNumberGenerator.new()
    magic.seed=seed_v ^ 0x735bac2
    var event := magic.randf()
    var tale := 0
    if event<0.124:
        tale=2
        chips.malachite_seam="Casket seam"
    elif event<0.249:
        tale=3
        chips.malachite_counterflow="Counterflow"
    elif event<0.444 and form in ["eyes","bull","river","orb"]:
        tale=1
        chips.malachite_gaze="Mistress's gaze"
    var hue := rng.randf()
    var palette := 0
    if hue<0.13:
        palette=1
        chips.malachite_birch="Birch silk"
    elif hue<0.27:
        palette=2
        chips.malachite_peacock="Peacock green"
    var fibres := rng.randf()<0.17
    var rust := rng.randf()<0.15
    var guest := ""
    var pair := rng.randf()
    if ENABLE_AZURITE and pair<0.25: guest="azurite"
    elif ENABLE_CHRYSOCOLLA and pair>=0.25 and pair<0.39: guest="chrysocolla"
    if not guest.is_empty(): chips[guest]=guest.capitalize()
    if fibres and chips.size()<5: chips[Tufts.KEY]=Tufts.LABEL
    if rust and chips.size()<5: chips.limonite="Limonite stains"
    return {form=form,palette=palette,chips=chips,guest=guest,tale=tale}

static func genes(seed_v: int) -> Dictionary:
    return roll(seed_v).chips

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    return Outcrop.build(seed_v,opts,_make)

static func _severity(integrity: int) -> float:
    if integrity>=88: return 0.0
    if integrity>=70: return lerpf(0.12,0.23,(87-integrity)/17.0)
    if integrity>=50: return lerpf(0.38,0.59,(69-integrity)/19.0)
    return lerpf(0.76,1.0,(49-integrity)/49.0)

static func _material(sd: int, recipe: Dictionary, injury: float, field: Field) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader=surface_shader
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x42c971e1
    var eyes := 1
    if recipe.form=="river": eyes=0
    if recipe.form=="eyes": eyes=rng.randi_range(5,9)
    var centers := PackedVector4Array()
    for i in eyes:
        var a := rng.randf_range(-0.49,0.49)+2.399963*i
        var p := Vector2.from_angle(a)*rng.randf_range(0.29,0.79)
        var r := rng.randf_range(0.056,0.23)
        if i==0:
            p=Vector2(rng.randf_range(-0.24,0.22),rng.randf_range(-0.12,0.26))
            r=rng.randf_range(0.17,0.36)
        centers.append(Vector4(p.x,p.y,r,rng.randf_range(-0.28,0.24)))
    centers.resize(9)
    mat.set_shader_parameter("ribbon",RIBBON)
    mat.set_shader_parameter("rind",RIND)
    mat.set_shader_parameter("bulbs",centers)
    mat.set_shader_parameter("eyes",eyes)
    mat.set_shader_parameter("phase",rng.randf_range(-2.0,2.0))
    mat.set_shader_parameter("scale_b",rng.randf_range(0.52,0.85))
    mat.set_shader_parameter("patina",rng.randf_range(0.15,1.22))
    mat.set_shader_parameter("warmth",rng.randf_range(0.0,1.0))
    mat.set_shader_parameter("palette",recipe.palette)
    mat.set_shader_parameter("injury",injury)
    if field: field.bind(mat)
    return mat

static func _make(sd: int, opts: Dictionary, extra := 0.0) -> Node3D:
    var recipe := roll(sd)
    var share := rock_share(sd)
    var injury := _severity(clampi(int(opts.get("integ",100)),0,100))
    # On a compact block the overhanging cut and a blue pocket share
    # almost the whole ledge. Leave the same room as for a fan of silk,
    # even before the game decides which plants to grow.
    var cut: bool = recipe.form in ["eyes","bull","river"]
    var tight: bool = share.kind=="compact" and cut and not recipe.guest.is_empty()
    var apron := 0.26 if tight or recipe.chips.has(Tufts.KEY) else 0.055
    if recipe.form=="cup": apron+=0.12
    if not recipe.guest.is_empty(): apron+=0.12
    var bed := Bed.new(sd,share.kind,apron+extra)
    var growth := Growth.new(sd,bed,injury)
    match recipe.form:
        "orb": growth.orb()
        "crust": growth.crust()
        "cup": Chalice.new(growth)
        "cast": Accessory.new(sd,growth,true).casts(growth)
        "spires","pipes": growth.spires(recipe.form=="pipes")
        _: growth.sawn()
    var body := growth.shell
    var sites := Sites.new(bed,body)
    # A rare overhang can shade the last suitable ledge. Leave a longer
    # edge of the same block, then pin every solid to that new surface.
    if sites.rows.size()<12 and extra==0.0: return _make(sd,opts,0.64)
    var guest := Surface.new()
    var pocket: Accessory
    var guest_mark := []
    if not recipe.guest.is_empty():
        pocket=Accessory.new(sd,growth,false)
        var at := sites.pocket(sd,growth.hand,body,recipe.form)
        if recipe.guest=="azurite": pocket.azurite(at,growth.hand)
        else: pocket.chrysocolla(at,growth.hand)
        guest=pocket.target
        var below := -0.057 if recipe.guest=="azurite" else -0.012
        guest_mark=sites.guest_pin(body,guest,pocket.focus,below)
        sites.guest_anchor=guest_mark[0]
        sites.exclude_guest(guest)
        if sites.rows.size()<12 and extra==0.0: return _make(sd,opts,0.64)
    var root := Node3D.new()
    root.name=TITLE
    sites.publish(root,body,guest)
    var grown := {}
    var marker := Vector3.ZERO
    for key in recipe.chips:
        if key==Tufts.KEY:
            grown[key]=[sites.tufts(root,sd)]
        elif key==recipe.guest:
            grown[key]=[guest_mark]
        elif key=="limonite":
            var ledge := sites.foreground(-growth.hand)
            bed.rust_at=ledge[0]
            grown[key]=[[ledge[0],ledge[1]]]
        elif key=="malachite_gaze":
            grown[key]=[sites.anchor(body,growth.focus,Vector2.ZERO)]
        elif key=="malachite_seam" or key=="malachite_counterflow":
            var center := growth.focus
            if recipe.form in ["cup","cast","pipes","spires"]: center.y*=0.61
            if recipe.form=="cup": center.y+=0.18
            if recipe.form=="crust": center.y*=0.69
            var point := sites.anchor(body,center,Vector2(-0.09,0.013))
            marker=point[0]
            grown[key]=[point]
        elif key in ["malachite_peacock","malachite_birch"]:
            var color_at := growth.focus
            var offset := Vector2(growth.hand*0.32,0.22)
            if recipe.form in ["cast","pipes","spires"]:
                color_at.x*=0.69
                color_at.y*=0.76
                offset=Vector2(growth.hand*0.10,0.026)
            elif recipe.form=="cup":
                color_at.x=growth.hand*0.39
                color_at.y*=0.57
                offset=Vector2(0,0.06)
            elif recipe.form=="crust":
                offset=Vector2(growth.hand*0.19,0.052)
            grown[key]=[sites.anchor(body,color_at,offset)]
        else:
            grown[key]=[sites.anchor(body,growth.focus,Vector2(0,-0.047))]
    var field := Field.new(body.faces,bed.shell.faces,guest.faces)
    bed.shell.finish(root,"Matrix",bed.material(field,recipe.chips.has("limonite"),sites.shades),true)
    var material := _material(sd,recipe,injury,field)
    material.set_shader_parameter("tale",recipe.tale)
    material.set_shader_parameter("origin_mark",marker)
    body.finish(root,"Malachite",material)
    if pocket: pocket.finish(root,recipe.guest,field)
    var bounds := AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB = part.get_aabb()
            bounds=box if not bounds.has_volume() else bounds.merge(box)
    sites.protect(root,body,guest,bounds.get_longest_axis_size())
    var units := body.volume+guest.volume
    root.set_meta("mass",{rock=bed.shell.volume*1.47,min=units,units=units,span=bounds.get_longest_axis_size()})
    root.set_meta("rock_share",share)
    root.set_meta("rock_mineral",Bed.KINDS[bed.kind])
    root.set_meta("composition",recipe.form)
    root.set_meta("astra_genes",recipe.chips)
    root.set_meta("grown",grown)
    root.set_meta("glow",Color(0.096,0.243,0.183))
    root.set_meta("face",true)
    root.set_meta("face_at",0.0)
    root.set_meta("sway",0.53)
    return root

static func companion_piece(seed_v: int, size: float) -> Node3D:
    var root := Node3D.new()
    root.name=TITLE
    var growth := Growth.new(seed_v,null,0.0)
    growth.kidney(Vector3.ZERO,0.56,1.42,24,7)
    for i in 6:
        var v := Vector2.from_angle(i*TAU/6.0)*growth.f(0.43,0.64)
        growth.kidney(Vector3(v.x,0,v.y),growth.f(0.18,0.34),growth.f(0.78,1.27),13,2)
    # "size" is the free radius in the host's tangent plane. Include
    # every daughter bud in the footprint, with room for rounding.
    var radius := 0.0
    for outline in growth.shell.outlines:
        for p in outline: radius=maxf(radius,p.length_squared())
    var factor := 0.985*maxf(0.00001,size)/sqrt(radius)
    growth.shell.finish(root,"Malachite",_material(seed_v,roll(seed_v),0.0,null),false,factor)
    return root
