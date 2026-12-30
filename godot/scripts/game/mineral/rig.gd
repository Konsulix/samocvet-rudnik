extends Node3D
# A shared orthographic world. One unit per cell, x right and y up.
const DIR="res://assets/board/mineral/"
const FILES=["Dynamite","Charge","Resonator","Drill"]
const TYPES="hbodv"
const CODE={"rh":"h","bomb":"b","orb":"o","drill":"d","rv":"v"}
const MAT=["Paper","Ink","Cord","Hemp","Brass","Bronze","Steel","Iron","Azurite","Ember"]
const BASIS_COLORS=["cf3824","ffe0aa","946034","d5954d","e39e46","8d4a19","c4c0bb","5d5550","127795","ffda80"]
const SKIN=preload("bonus_finish_v2.gdshader")
const LIT=preload("bonus_lit.gdshader")
const WICK=preload("bonus_wick.gdshader")
const CRACK=preload("split_lines.gdshader")
const ShotBase=preload("bonus_blast.gd")
const INNER=Vector3(.704,.634,.326)
const OUTER=Vector3(-.481,.832,.276)
const DRILL_SECONDS=12.
const GEM_SCALE=.96
const burning=true
const ticking=true
const spinning=true
const badge=false
const TS=46.
const SHADOW_OFFSET=Vector2(0,2.4)
var R:int
var C:int
var BOARD:Vector2
var ANCHOR:Vector2
var grid:Control
var root3d:Node3D
var board_view:Control
var kit
var cut_lib
var stone_skins=[]
var cards3d=[]
var skin_bank={}
var sim_time=0.
var drill_phase=0.
var orbit_time=0.
var sparks=[]
var halos={}
var under={}
var ids:Array[int]=[]
var pieces={}
var pieces3d={}
var orbiters=[]
var blades=[]
var base_pose={}
var shadow
var glow_texture
var arrangement=""
var mode=1

func use_smooth_rings()->bool:return true
func use_brass_fracture()->bool:return true
func refresh_render()->void:pass

func soft(a:Color,b:Color)->GradientTexture2D:
	var texture:=GradientTexture2D.new()
	texture.width=160
	texture.height=160
	texture.gradient=Gradient.new()
	texture.gradient.colors=PackedColorArray([a,b])
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(1,.5)
	return texture

func rect(node:Control,r:Rect2,parent:Node=self)->void:
	parent.add_child(node)
	node.position=r.position
	node.size=r.size
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE

func spot(i:int)->Vector3:
	return Vector3(posmod(i,C)-3.5,4.-floorf(i/float(C)),0.)

func pixel(i:int)->Vector2:
	return Vector2(i%C+.5,i/C+.5)*TS

func configure(rows:int,cols:int)->void:
	R=rows
	C=cols
	BOARD=Vector2(C,R)*TS
	ANCHOR=BOARD*.5
	root3d=self
	ids.resize(R*C)

func materials()->void:
	shadow=soft(Color(0,0,0,.62),Color(0,0,0,0))
	shadow.gradient.add_point(.48,Color(0,0,0,.45))
	shadow.gradient.add_point(.79,Color(0,0,0,.16))
	glow_texture=soft(Color(1.,.75,.28,.96),Color(1.,.27,.032,0.))
	glow_texture.gradient.add_point(.28,Color(1.,.52,.092,.48))
	glow_texture.gradient.add_point(.66,Color(1.,.275,.044,.094))
	for k in 6:
		var col=ShotBase.PALETTE[k]
		var mat=ShaderMaterial.new()
		mat.shader=CRACK
		mat.set_shader_parameter("paint",kit.originals[k])
		mat.set_shader_parameter("body",Vector3(col.r,col.g,col.b))
		stone_skins.append(mat)
	for k in MAT.size():
		var mat=ShaderMaterial.new()
		mat.shader=SKIN
		mat.set_shader_parameter("kind",k)
		var c=Color(BASIS_COLORS[k]).srgb_to_linear()
		var tint=Vector3(c.r,c.g,c.b)
		if k==0:tint=Vector3(.548,.024,.012)
		if k==1:tint=Vector3(.77,.561,.293)
		if k==3:tint=Vector3(.55,.29,.095)
		mat.set_shader_parameter("pigment",tint)
		mat.set_shader_parameter("bundle_x",0.)
		skin_bank[MAT[k]]=mat
	for k in 4:
		var basis0=Basis.from_euler(Vector3([.06,.397,0.,.094][k],[-.27,-.11,0.,.08][k],0.))
		if k==1:basis0=Basis(Vector3.BACK,-PI/4.)*basis0
		cards3d.append(Transform3D(basis0,Vector3.ZERO))

func pose(ch:String)->Basis:
	var facing=cards3d[TYPES.find(ch)%4].basis
	return Basis(Vector3.BACK,PI/2.)*facing if ch=="v" else facing

func instance_bonus(parent:Node3D,k:int)->Node3D:
	var pivot=Node3D.new()
	parent.add_child(pivot)
	var asset=load(DIR+FILES[k]+".scn").instantiate()
	pivot.add_child(asset)
	asset.scale=Vector3.ONE*[.321,.293,.421,.423][k]
	asset.position=Vector3(-.063,-.005,0.) if k==0 else Vector3(0.,-.018 if k==1 else 0.,0.)
	asset.set_meta("base",asset.transform)
	for part in asset.find_children("*","MeshInstance3D",true,false):
		for n in part.mesh.get_surface_count():
			var key=part.mesh.surface_get_material(n).resource_name
			var skin=skin_bank["Paper" if key=="Scarlet" else key]
			if k==1 and key in ["Ink","Scarlet"]:
				skin=skin.duplicate()
				skin.set_shader_parameter("bundle_x",part.get_parent().position.x)
				if key=="Scarlet":skin.set_shader_parameter("pigment",Vector3(.88,.036,.014))
			part.set_surface_override_material(n,skin)
	if k==2:orbiters.append([asset.find_child("OrbitInner*",true,false),asset.find_child("OrbitOuter*",true,false)])
	if k==3:blades.append(asset.find_child("Helix*",true,false))
	if k>1:return pivot
	var ember=asset.find_child("Spark*",true,false)
	var shine=MeshInstance3D.new()
	shine.mesh=QuadMesh.new()
	ember.add_child(shine)
	var mat=ShaderMaterial.new()
	mat.shader=WICK
	mat.set_shader_parameter("small",1. if parent==root3d else 0.)
	mat.set_shader_parameter("power",1.15 if k==1 else 1.)
	shine.material_override=mat
	shine.mesh.size=Vector2.ONE*(1.68 if parent==root3d else 1.53)
	var lights=[]
	var clips=[]
	for part in asset.find_children("*","MeshInstance3D",true,false):
		if part==shine:continue
		if part.name.begins_with("Clasp"):
			clips.append(part)
			part.visible=badge
		for n in part.mesh.get_surface_count():
			var source=part.get_active_material(n)
			var inst=ShaderMaterial.new()
			inst.shader=LIT
			for key in ["kind","pigment","bundle_x"]:
				inst.set_shader_parameter(key,source.get_shader_parameter(key))
			inst.set_shader_parameter("clasp",badge)
			part.set_surface_override_material(n,inst)
			lights.append(inst)
	pivot.set_meta("fire",{"anchor":ember,"glow":shine,"mats":lights,"clips":clips,"bundle":k==1,"slot":-1})
	return pivot

func size_ratio(k:int)->float:return [.94*.94,.94,1.06,1.][k]

func set_ratio(pivot:Node3D,k:int)->void:
	var model=pivot.get_child(0)
	var base:Transform3D=model.get_meta("base")
	# Preserve the independent pivots of the two rings and the wick attachment.
	model.transform=base.scaled(Vector3.ONE*size_ratio(k))

func apply_orbits()->void:
	var inner=Basis((INNER+Vector3(-.22,.21,.012)).normalized(),TAU*orbit_time/14.)
	var outer=Basis((OUTER+Vector3(-.265,-.15,.016)).normalized(),-TAU*orbit_time/19.)
	for pair0 in orbiters:
		if not is_instance_valid(pair0[0]):continue
		pair0[0].basis=inner
		pair0[1].basis=outer
	var stone=skin_bank.Azurite
	stone.set_shader_parameter("inner_normal",inner*INNER)
	stone.set_shader_parameter("outer_normal",outer*OUTER)
	stone.set_shader_parameter("flow",TAU*orbit_time/19.)

func apply_drill()->void:
	for blade in blades:
		if is_instance_valid(blade):blade.rotation.y=drill_phase

func update_fire()->void:
	if sparks.is_empty():return
	for data in sparks:
		var ember:Node3D=data.anchor
		var cell_id:int=data.slot
		var on_board=cell_id>=0
		var strong:bool=data.bundle
		var dt=sim_time+(.71 if strong else 0.)+(.14*cell_id if on_board else 0.)
		var pulse=.905+.124*sin(18.9*dt)+.104*sin(32.3*dt+sin(dt*6.2))+.067*sin(54.*dt)
		var fire_power=pulse*(1.29 if strong else 1.) if burning else 0.
		var camera=ember.get_viewport().get_camera_3d()
		if camera==null:continue
		var coord=camera.global_transform.affine_inverse()*ember.global_position
		var span=ember.global_basis.x.length()
		ember.visible=burning
		data.glow.visible=burning
		data.glow.material_override.set_shader_parameter("seconds",dt)
		data.glow.material_override.set_shader_parameter("flicker",pulse)
		for surface in data.mats:
			surface.set_shader_parameter("sun",0.)
			surface.set_shader_parameter("ember_view",coord)
			surface.set_shader_parameter("span",span)
			surface.set_shader_parameter("watt",fire_power)
		if on_board:
			var halo=halos[cell_id]
			halo.visible=burning and ember.get_parent().is_visible_in_tree()
			halo.size=Vector2.ONE*TS*(1.12 if strong else .91)
			halo.position=Vector2(coord.x+C*.5,R*.5-coord.y)*TS-halo.size*.5
			halo.modulate.a=.41*fire_power
	refresh_render()

func texture_node(parent:Control,tex:Texture2D)->TextureRect:
	var img=TextureRect.new()
	img.texture=tex
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect(img,Rect2(Vector2.ZERO,Vector2.ONE*TS),parent)
	return img

func spawn_gem(n,key:int)->Node3D:
	var mesh=spawn(n.t,n.sp,key)
	if n.sp=="" and n.ore_kind()!="" and BoardSprites.ore_look_now()=="rendered":
		var iron=n.ore_kind()=="iron"
		var key_name=BoardSprites.GEMS[n.t]+"_"+BoardSprites._ore_look(n.t,n.ore_kind())
		var mat=stone_skins[n.t].duplicate()
		mesh.mesh=kit.inclusion(key_name)
		if iron:
			mat.set_shader_parameter("deposit",1)
		else:
			mat.set_shader_parameter("deposit",2)
			mat.set_shader_parameter("paint",BoardSprites.gem_ore(n.t,"ore"))
			mat.set_shader_parameter("veins",BoardSprites.gem_ore_glow(n.t,"ore"))
			mat.set_shader_parameter("ore_hot",BoardSprites.ore_hot())
		mat.set_shader_parameter("phase",fposmod(n.id*.618034,1.)*61.7)
		mesh.material_override=mat
	return mesh

func spawn(type:int,sp:String,key:int)->Node3D:
	var node
	if sp!="":
		var ch=CODE[sp]
		var k=TYPES.find(ch)%4
		node=instance_bonus(self,k)
		set_ratio(node,k)
		node.basis=pose(ch)
		if node.has_meta("fire"):
			var fire=node.get_meta("fire")
			fire.slot=key
			sparks.append(fire)
			halos[key]=texture_node(grid,glow_texture)
	else:
		node=MeshInstance3D.new()
		add_child(node)
		# The main game's Gem.t, HUD and kit share BoardSprites.GEMS order.
		var k=type
		node.mesh=kit.meshes[k]
		node.material_override=stone_skins[k]
		node.scale=Vector3.ONE*GEM_SCALE
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade=texture_node(grid,shadow)
	grid.move_child(shade,0)
	under[key]=shade
	if sp=="":
		# Base the contact shadow on the cut, independent of any ore on top.
		var span=kit.meshes[type].get_aabb().size*GEM_SCALE
		shade.size=TS*Vector2(span.x+.15,span.y+.12)
	else:
		shade.size=TS*Vector2(.87,.82)
		if sp=="rh":shade.size*=Vector2(1.05,.48)
		if sp=="rv":shade.size*=Vector2(.5,1.05)
		if sp=="drill":shade.size*=Vector2(.68,.94)
	shade.pivot_offset=shade.size*.5
	return node
