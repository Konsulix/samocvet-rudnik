## A Cove ammonoid. Layout, colour, preservation and ornaments have
## independent streams, so a change of integrity cannot reroll the find.
extends RefCounted

const TITLE := "Ammonite"
const Whorl := preload("res://scripts/astra/ammonite_whorl.gd")
const Countercoil := preload("res://scripts/astra/ammonite_countercoil.gd")
const Marrow := preload("res://scripts/astra/ammonite_marrow.gd")
const Section := preload("res://scripts/astra/ammonite_section.gd")
const PastLives := preload("res://scripts/astra/ammonite_past_lives.gd")
const Bed := preload("res://scripts/astra/ammonite_bed.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
const TIDE := preload("res://assets/astra/ammonite_tide.png")
const PLATES := preload("res://assets/astra/ammonite_plates.png")
const SUTURE := preload("res://assets/astra/ammonite_suture.png")
const COAT := preload("res://shaders/astra/ammonite.gdshader")
const CUT := preload("res://shaders/astra/ammonite_section.gdshader")
const CANAL := preload("res://shaders/astra/ammonite_marrow.gdshader")
const MINERALS := ["honey_shell","blue_agate","fools_gold","ammolite","violet_agate"]
const NAMES := ["Honey stone","Blue lace","Pyritized","Ammolite","Violet agate"]
const HALOS := ["b26d37","346d94","9b743b","4c7478","61536c"]
const FIRES := ["red","green","blue","violet"]
const FORMS := ["whole","crozier","open","turreted"]
const RARE := ["","Crozier","Open coil","Turreted coil"]
const CUTS := ["sawn","window","mirror"]
const WET := {chance=0.19,max_wear=1.0,min_light=0.50}
const INCLUDE_CALCITE := true
const INCLUDE_JUVENILE := true

static func rock_share(sd: int) -> Dictionary:
    return RockShare.roll(sd ^ 0x7d450c,Vector3(0.24,0.40,0.56))

static func genes(seed_v: int) -> Dictionary:
    return roll(seed_v).genes

static func award_tags(seed_v: int, opts: Dictionary = {}) -> Array:
    var r:=roll(seed_v,opts)
    var tags: Array=[]
    if r.cover>0: tags.append("fire:"+r.fire)
    if r.dragon: tags.append("fx:dragonfire")
    return tags

static func roll(seed_v: int, opts: Dictionary = {}) -> Dictionary:
    var rng:=RandomNumberGenerator.new()
    rng.seed=seed_v ^ 0x611ca15
    var pick:=rng.randf()
    var tone:=rng.randf()
    var geode:=rng.randf()
    var ribs:=rng.randf()
    var habit:=Atypical.choose(pick,0.75,0.075,[1,2,3],0)
    var form: String=FORMS[habit]
    if pick>=0.25 and pick<0.31: form="mirror"
    if pick>=0.31 and pick<0.58: form="sawn"
    if pick>=0.58 and pick<0.75: form="window"
    if pick>=0.918: form="two_tides"
    rng.seed=seed_v ^ 0x339dc
    var wonder:=rng.randf()
    rng.seed=seed_v ^ 0x615be4
    var layout:=rng.randf()
    var amount:=rng.randf()
    var hue:=rng.randf()
    var seal:=rng.randf()
    var companions:=bool(opts.get("companions",true))
    var juvenile:=INCLUDE_JUVENILE and companions and bool(opts.get("juvenile",true))
    var calcite:=INCLUDE_CALCITE and companions and bool(opts.get("calcite",true))
    var counter:=pick<0.25 and ribs>=0.24 and wonder<0.13
    # The original Countercoil roll chooses the animal. Its preparation
    # is a separate draw, and the same animal can be studied in any cut.
    if counter:
        if layout>=0.49: form="sawn"
        if layout>=0.68: form="window"
        if layout>=0.80: form="mirror"
        if layout>=0.94: form="two_tides"
        if opts.get("layout","") in ["whole","sawn","window","mirror","two_tides"]:
            form=opts.layout
    if not juvenile and form=="two_tides": form="whole"
    var mineral:=0
    if tone>=0.34 and tone<0.60: mineral=1
    if tone>=0.60: mineral=2
    if tone>=0.81: mineral=3
    if not counter and ((form=="mirror" and layout<0.48) or (form in ["sawn","window"] and layout>0.915)):
        mineral=4
    var dragon:=String(opts.get("fx",""))=="dragonfire" or bool(opts.get("dragonfire",false))
    if dragon: mineral=3
    var fire:=FIRES[0] as String
    if hue>=0.45: fire="green"
    if hue>=0.75: fire="blue"
    if hue>=0.90: fire="violet"
    if opts.get("fire","") in FIRES: fire=opts.fire
    var cover:=roundi(3.0+94.0*pow(amount,2.2)) if mineral==3 else 0
    if dragon: cover=maxi(60,cover)
    var cut:=form in CUTS
    var horns:=ribs<0.24 and not cut and not counter
    var fern:=ribs>=0.24 and ribs<0.56 and mineral!=3 and not cut
    var past:=form=="sawn" and geode>=0.38 and wonder<0.15 and not counter
    var tide:=form in ["whole","crozier"] and not horns and not fern and not counter and wonder>=0.13 and wonder<0.27
    var spar:=calcite and geode<0.24 and form in ["sawn","window"] and not counter
    var wet:=not (counter or past or spar) and form in ["sawn","window"] and mineral!=3 and Enhydro.eligible(seal,WET,0.0,Vector3(0.31,0.23,0.25))
    var labels:={}
    if habit: labels[Atypical.KEY]=Atypical.LABEL+" · "+RARE[habit]
    if counter: labels.countercoil="Countercoil"
    if form=="two_tides": labels.two_tides="Two tides"
    if form=="mirror": labels.mirror="Mirror cut"
    if past: labels.phantom="Phantom · Past lives"
    if tide: labels.living_tide="Living tide · Sea marrow"
    if horns: labels.horns="Ram's horns"
    if spar: labels.druzy="Druzy · Dogtooth spar"
    if wet: labels.enhydro="Enhydro"
    if mineral==3: labels.ammolite="Ammolite · %s %d%%"%[fire.capitalize(),cover]
    elif mineral!=0: labels[MINERALS[mineral]]=NAMES[mineral]
    var integ:=clampi(int(opts.get("integ",100)),0,100)
    var stage:=0 if integ>=88 else (1 if integ>=70 else (2 if integ>=50 else 3))
    var rock:=1 if mineral==1 or (mineral==3 and rng.randf()<0.45) else 0
    return {form=form,mineral=mineral,fern=fern,horns=horns,spar=spar,rock=rock,genes=labels,
        counter=counter,wet=wet,past=past,tide=tide,stage=stage,share=rock_share(seed_v),
        cover=cover,fire=fire,dragon=dragon,mosaic=cut and mineral==3}

static func material(shader: Shader, body: Whorl, recipe: Dictionary) -> ShaderMaterial:
    var mat:=ShaderMaterial.new()
    mat.shader=shader
    mat.set_shader_parameter("tide",TIDE)
    mat.set_shader_parameter("plates",PLATES)
    mat.set_shader_parameter("offset",body.offset)
    mat.set_shader_parameter("wear",body.wear)
    mat.set_shader_parameter("mineral",recipe.mineral)
    if shader!=CANAL:
        mat.set_shader_parameter("fire_id",FIRES.find(recipe.fire))
        mat.set_shader_parameter("flow_k",1.0 if recipe.dragon else 0.0)
    if shader==COAT:
        mat.set_shader_parameter("sutured",body.lobed)
        mat.set_shader_parameter("counter",body is Countercoil)
        if body.lobed: mat.set_shader_parameter("suture",SUTURE)
    return mat

static func _slice(root: Node3D, slab: Section, recipe: Dictionary, frame: Transform3D, label: String) -> void:
    var cut:=material(CUT,slab,recipe)
    cut.set_shader_parameter("pose",frame)
    if recipe.wet: slab.seal(root,cut)
    slab.section.finish(root,label+"Septa",frame,cut)
    var back:=material(COAT,slab,recipe)
    back.set_shader_parameter("pose",frame)
    slab.shell.finish(root,label+"Whorls",frame,back)

static func build(seed_v: int, opts: Dictionary = {}) -> Node3D:
    var recipe:=roll(seed_v,opts)
    var root:=Node3D.new()
    root.name=TITLE
    var body: Whorl
    var mineral_v:=0.0
    var host:=0.0
    var guest:=0.0
    if recipe.form in CUTS:
        var slab: Section=PastLives.new(seed_v,recipe) if recipe.past else Section.new(seed_v,recipe)
        slab.saw(recipe)
        if recipe.mosaic:
            slab.marks.mineral=slab.section.paint(seed_v,recipe.cover,slab.pose,true)
        _slice(root,slab,recipe,slab.pose,"")
        if recipe.counter: _slice(root,slab,recipe,slab.pose*slab.across_join,"Opposite")
        if recipe.form=="mirror":
            _slice(root,slab,recipe,slab.twin,"Matching")
            if recipe.counter: _slice(root,slab,recipe,slab.twin*slab.across_join,"MatchingOpposite")
        if recipe.past:
            var ancestor:=slab as PastLives
            var fill:=material(COAT,slab,recipe)
            fill.set_shader_parameter("mineral",ancestor.replacement)
            fill.set_shader_parameter("pose",slab.pose)
            fill.set_shader_parameter("ancestral",true)
            ancestor.echoes.finish(root,"Ancestors",slab.pose,fill,"phantom")
            guest+=absf(ancestor.echoes.signed_volume())
        if recipe.spar: guest+=slab.spar_finish(root,seed_v,recipe)
        var copies: int=(2 if recipe.counter else 1)*(2 if recipe.form=="mirror" else 1)
        mineral_v=absf(slab.shell.signed_volume()+slab.section.signed_volume())*copies
        body=slab
    else:
        if recipe.form=="two_tides":
            var deposit:=Bed.new(seed_v,recipe)
            var stone:=ShaderMaterial.new()
            stone.shader=preload("res://shaders/astra/ammonite_bed.gdshader")
            stone.set_shader_parameter("tide",TIDE)
            deposit.finish(root,stone)
            host=deposit.stone.volume()*1.47
            var baby:=deposit.child
            var juvenile:=material(COAT,baby,recipe)
            if recipe.mineral==3: juvenile.set_shader_parameter("mineral",0)
            juvenile.set_shader_parameter("pose",baby.pose)
            baby.shell.finish(root,"Juvenile",baby.pose,juvenile,"two_tides")
            guest+=absf(baby.shell.signed_volume()*baby.pose.basis.determinant())
            body=deposit.large
        elif recipe.counter:
            body=Countercoil.new(seed_v,recipe)
            body.whole()
        elif recipe.tide:
            var cast:=Marrow.new(seed_v,recipe)
            cast.whole()
            var opal:=material(CANAL,cast,recipe)
            opal.set_shader_parameter("pose",cast.pose)
            opal.set_shader_parameter("plump",cast.plump)
            opal.set_shader_parameter("speed",cast.speed)
            cast.canal.finish(root,"Siphuncle",cast.pose,opal,"living_tide")
            guest+=absf(cast.canal.signed_volume())
            body=cast
        else:
            body=Whorl.new(seed_v,recipe)
            body.whole()
        if recipe.cover>0: body.marks.mineral=body.shell.paint(seed_v,recipe.cover,body.pose,false)
        var mantle:=material(COAT,body,recipe)
        mantle.set_shader_parameter("pose",body.pose)
        body.shell.finish(root,"Whorls",body.pose,mantle)
        mineral_v=absf(body.shell.signed_volume()*body.pose.basis.determinant())
    var grown:={}
    for key in recipe.genes:
        var spot: String="mineral" if key==MINERALS[recipe.mineral] else key
        grown[key]=[body.marks[spot]]
    var bounds:=AABB()
    for part in root.get_children():
        if part is MeshInstance3D:
            var box: AABB=part.transform*part.get_aabb()
            bounds=bounds.merge(box) if bounds.has_volume() else box
    var density:=3.86 if recipe.mineral==2 else 2.71
    root.set_meta("mass",{rock=host,min=mineral_v+guest,span=bounds.get_longest_axis_size(),
        units=host*2.7+mineral_v*density+guest*2.71})
    root.set_meta("rock_share",recipe.share if host>0 else {kind="loose",open=0.0})
    root.set_meta("astra_genes",recipe.genes)
    root.set_meta("grown",grown)
    root.set_meta("glow",Color(HALOS[recipe.mineral]))
    root.set_meta("composition",recipe.form)
    root.set_meta("palette",MINERALS[recipe.mineral])
    root.set_meta("astra_palette",NAMES[recipe.mineral])
    root.set_meta("integrity_stage",recipe.stage)
    root.set_meta("mosaic",recipe.mosaic)
    var coverage: float=(body as Section).section.coverage if recipe.mosaic else body.shell.coverage
    root.set_meta("nacre",coverage)
    root.set_meta("fire",recipe.fire if coverage>0 else "")
    root.set_meta("fire_tag","fire:"+recipe.fire if coverage>0 else "")
    root.set_meta("award_tags",award_tags(seed_v,opts))
    root.set_meta("fossil",{kind="ammonite",nacre=coverage,fire=recipe.fire,grow=exp(TAU*body.speed)})
    if recipe.dragon:
        root.set_meta("dim",true)
        root.set_meta("fx","dragonfire")
    return root
