extends Node3D
# A seekable, isolated activation. All event times are relative to ignition.
const CUT=preload("res://scripts/game/mineral/split_stone.gd")
const WAVE=preload("res://scripts/game/mineral/bonus_wave.gdshader")
const PALETTE=[Color("#d33721"),Color("#3b73da"),Color("#218651"),Color("#f9ba4e"),Color("#aa59d5"),Color("#cabaa1")]
var b
var cuts=CUT.new()
var heat:ColorRect
var floor_fx:Control
var overlay:Control
var soft_light:Texture2D
var dust:Texture2D
var t=0.
var end_time=.9
var start=-1
var target=-1
var code=""
var origin:Vector2
var theme:Color
var marks={}
var chips=[]
var embers=[]
var skins={}
var seed_rng=RandomNumberGenerator.new()
var phase0=0.
var orb_time=0.
var fuse_clock=0.
var socket:Node3D
var wick_base:Vector3
var drill_shadow:Vector2
var tint_mat:ShaderMaterial
var head:Node3D
var frame:Transform3D
var ember_data={}
var present=false

func layer(behind:bool)->Control:
	var mask=Control.new()
	b.rect(mask,Rect2(Vector2.ZERO,b.BOARD),b.grid)
	mask.clip_contents=true
	if behind:b.grid.move_child(mask,b.board_view.get_index())
	var canvas=Control.new()
	b.rect(canvas,Rect2(Vector2.ZERO,b.BOARD),mask)
	return canvas

func setup(lab)->void:
	b=lab
	b.root3d.add_child(self)
	add_child(cuts)
	cuts.cuts=b.cut_lib.cuts
	cuts.planes=b.cut_lib.planes
	cuts.cols=b.C
	floor_fx=layer(true)
	floor_fx.draw.connect(draw_floor)
	heat=ColorRect.new()
	b.rect(heat,Rect2(Vector2.ZERO,b.BOARD),b.grid)
	heat.material=ShaderMaterial.new()
	heat.material.shader=WAVE
	heat.hide()
	overlay=layer(false)
	overlay.draw.connect(draw_traces)
	soft_light=b.soft(Color.WHITE,Color(1.,1.,1.,0.))
	soft_light.gradient.add_point(.22,Color(1.,1.,1.,.51))
	soft_light.gradient.add_point(.54,Color(1.,1.,1.,.12))
	dust=b.soft(Color.WHITE,Color(1.,1.,1.,0.))

func point(i:int)->Vector2:
	return b.pixel(i)/b.TS

func stone(i:int)->int:
	return b.ids[i] if i>=0 else 0

func mark(i:int,when:float)->void:
	marks[i]=when
	end_time=maxf(end_time,when+.54)

func plan()->void:
	var n=0
	for i in b.pieces:
		if i==start:continue
		var d=point(i)-origin
		match code:
			"h","v":
				if (code=="h" and d.y==0.) or (code=="v" and d.x==0.):mark(i,d.length()*.032)
			"b":
				var ring=maxf(absf(d.x),absf(d.y))
				if ring<=2.:mark(i,ring*.04)
			"d":
				if d.length_squared()==1.:mark(i,.020)
				elif i==target:mark(i,.420)
			"o":
				if not b.pieces3d.has(i) and b.arrangement[i]==b.arrangement[target]:
					mark(i,.15+.028*n)
					n+=1

func begin(index:int,aim:int)->void:
	start=index
	target=aim
	origin=point(index)
	code=b.arrangement[index]
	theme=PALETTE[stone(aim)] if code=="o" else Color("#ffb24c")
	end_time=.69
	seed_rng.seed=9237+start*31+target
	phase0=b.drill_phase
	orb_time=b.orbit_time
	fuse_clock=b.sim_time
	head=b.pieces3d[start]
	frame=head.transform
	ember_data=head.get_meta("fire") if head.has_meta("fire") else {}
	if not ember_data.is_empty():
		socket=ember_data.anchor.get_parent()
		if socket.name.begins_with("EndCenter"):wick_base=socket.scale
		else:socket=null
	if code=="o":
		var ball=head.find_child("Mineral*",true,false)
		tint_mat=ball.get_active_material(0).duplicate()
		ball.set_surface_override_material(0,tint_mat)
	plan()
	for i in b.pieces:
		if b.pieces3d.has(i):continue
		var k=stone(i)
		var m=b.pieces[i].material_override.duplicate()
		m.set_shader_parameter("body",rgb(PALETTE[k]))
		var part=cuts.pattern(i,k)
		m.set_shader_parameter("cut_a",cuts.planes[part][0])
		m.set_shader_parameter("cut_b",cuts.planes[part][1])
		skins[i]=m
		b.pieces[i].material_override=m
		if marks.has(i):make_chips(i,part)
	for i in marks:
		spray(point(i),marks[i],9 if code!="o" else 4,(point(i)-origin).normalized())
	spray(origin,0.,65 if code=="b" else 24,Vector2.ZERO)
	if code=="d":spray(point(target),.42,36,Vector2.ZERO)
	heat.material.set_shader_parameter("cells",Vector2(b.C,b.R))
	heat.material.set_shader_parameter("source",origin)
	heat.material.set_shader_parameter("mode",["h","v","b","o","d"].find(code))
	heat.material.set_shader_parameter("tint",rgb(theme))
	heat.show()
	present=true
	seek(0.)

func rgb(col:Color)->Vector3:
	return Vector3(col.r,col.g,col.b)

func spray(p:Vector2,delay:float,count:int,ray:Vector2)->void:
	for j in count:
		var v=Vector2.RIGHT.rotated(seed_rng.randf()*TAU)*seed_rng.randf_range(1.3,7.)
		if code in ["h","v"]:v=v*.66+ray*3.8
		elif code=="o":v*=.55
		elif code=="b":v=v*1.35+ray*1.9
		embers.append([p,delay+seed_rng.randf_range(0.,.042),v,seed_rng.randf_range(.105,.32),seed_rng.randf_range(.55,1.22)])

func make_chips(i:int,part:int)->void:
	var ray=(point(i)-origin).normalized()*Vector2(1,-1)
	if code=="o" or (code=="d" and i==target):ray=Vector2.ZERO
	for f in cuts.cuts[part]:
		if cuts.pool.size()==chips.size():
			var mesh_node=MeshInstance3D.new()
			cuts.add_child(mesh_node)
			cuts.pool.append(mesh_node)
		var node=cuts.pool[chips.size()]
		node.mesh=f.mesh
		node.hide()
		var p:Vector3=f.offset
		var mass=seed_rng.randf_range(.78,1.17)/sqrt(f.mass)
		var dir=Vector2(p.x,p.y).normalized().rotated(seed_rng.randf_range(-.21,.21))
		var vel=dir*mass*(1.72 if code=="o" else 2.45)+ray*(2.95 if code in ["h","v"] else 2.28)
		var lift=seed_rng.randf_range(2.4,3.55)*mass+(1.68 if code=="b" else .42)
		var omega=Vector3(-dir.y,dir.x,seed_rng.randf_range(-.7,.7))*mass*6.9
		chips.append([node,b.spot(i)+p*b.GEM_SCALE,vel,lift,omega,marks[i],seed_rng.randf_range(.29,.415),i])

func move_chips()->void:
	for q in chips:
		var node:MeshInstance3D=q[0]
		var a:float=t-q[5]
		node.visible=a>=0. and a<q[6]
		if not node.visible:continue
		var flight=minf(a,q[3]/18.)
		var after=a-flight
		var z=flight*(q[3]-18.*flight)+maxf(0.,after*(q[3]*.27-18.*after))
		var s=flight+.034*(1.-exp(-after*25.))
		var pos:Vector3=q[1]+Vector3(q[2].x*s,q[2].y*s-5.3*s*s+z*.16,z)
		var alive=1.-smoothstep(q[6]*.32,q[6],a)
		node.position=pos
		node.rotation=q[4]*s
		node.scale=Vector3.ONE*b.GEM_SCALE*maxf(.001,alive*(1.+z*.16))

func light(i:int)->Vector3:
	var d=point(i)-origin
	var v=-d
	var power=0.
	if code in ["h","v"]:
		var axis=Vector2.RIGHT if code=="h" else Vector2.DOWN
		var center=axis*signf(d.dot(axis))*maxf(0.,t/.032)
		v=center-d
		power=.84*exp(-v.length_squared()*.69)*smoothstep(-.07,0.,t)
	elif code=="b":
		power=1.28*exp(-d.length_squared()*.093)*smoothstep(-.09,.025,t)*(1.-smoothstep(.056,.25,t))
	elif code=="d":
		if t>.2:v=point(target)-point(i)
		power=.73*exp(-v.length_squared()*.57)*exp(-absf(t-(.42 if t>.2 else 0.))*17.)
	return Vector3(v.x,-v.y,power)

func stones()->void:
	for i in skins:
		var gem=b.pieces[i]
		var m=skins[i]
		var a=t-marks.get(i,10.)
		gem.visible=a<0.
		b.under[i].visible=gem.visible
		if not gem.visible:continue
		var flash=light(i)
		var pulse=smoothstep(-.15 if code=="o" else -.042,0.,a)
		var tilt=flash.z*.075
		gem.rotation=Vector3(flash.y,-flash.x,0.)*tilt
		gem.scale=Vector3.ONE*b.GEM_SCALE*(1.+pulse*.045)
		m.set_shader_parameter("flash",flash)
		m.set_shader_parameter("movement",Vector4(0.,0.,tilt*2.7+pulse*.29,.44-pulse))
		m.set_shader_parameter("fracture",pulse*(.9 if code=="o" else .6))
		if code=="o":m.set_shader_parameter("resonance",rgb(theme)*pulse)
	for i in marks:
		if not b.pieces3d.has(i):continue
		var show=t<marks[i]
		b.pieces3d[i].visible=show
		b.under[i].visible=show
		if b.halos.has(i):b.halos[i].visible=show and b.burning

func dynamite()->void:
	var burn=smoothstep(-.098,0.,t)
	head.visible=t<0.
	b.under[start].visible=t<0.
	head.scale=Vector3.ONE*(1.+burn*.059)
	b.halos[start].visible=t<0.
	ember_data.anchor.visible=true
	ember_data.glow.visible=true
	ember_data.glow.material_override.set_shader_parameter("flicker",1.+burn*2.9)
	if socket:ember_data.glow.scale=Vector3.ONE/(1.-.91*burn)
	for mat in ember_data.mats:mat.set_shader_parameter("ignition",burn)

func drill()->void:
	var p=point(target)
	var d=p-origin
	var u=smoothstep(.04,.42,t)
	var arc=sin(PI*u)
	var dig=smoothstep(.421,.565,t)
	var turn_in=smoothstep(-.07,.086,t)
	var direction=Vector3(d.x,-d.y,0.).normalized()
	var forward=Quaternion(Vector3.DOWN,direction)
	var into=Quaternion(Vector3.DOWN,Vector3.FORWARD)
	var rot=frame.basis.get_rotation_quaternion().slerp(forward,turn_in).slerp(into,smoothstep(.29,.416,t))
	var pos=origin.lerp(p,u)+Vector2(0.,-.46*arc)
	var z=.1+arc*.92+.46*turn_in
	head.visible=t<.565
	head.transform=Transform3D(Basis(rot).scaled(Vector3.ONE*maxf(.001,(1.+.21*arc)*(1.-dig))),Vector3(pos.x-4.,4.5-pos.y,z))
	head.find_child("Helix*",true,false).rotation.y=phase0+maxf(0.,t+.1)*29.+maxf(0.,t)*t*47.
	drill_shadow=origin.lerp(p,u)
	b.under[start].visible=false

func resonator()->void:
	var last=end_time-.54
	var collapse=smoothstep(last-.04,last+.13,t)
	head.visible=collapse<1.
	b.under[start].visible=head.visible
	var u=smoothstep(-.098,.041,t)
	var clock=orb_time+maxf(0.,t+.1)*6.7
	var axes=[b.INNER,b.OUTER]
	for k in 2:
		var node=head.find_child("OrbitInner*" if k==0 else "OrbitOuter*",true,false)
		var normal=axes[k]
		var axis=(normal+([Vector3(-.22,.21,.012),Vector3(-.265,-.15,.016)][k])).normalized()
		var a=Quaternion(axis,TAU*clock/(14. if k==0 else -19.))
		var align=Quaternion(normal.normalized(),Vector3(.32,.43,.84).normalized())
		node.basis=Basis(a.slerp(align,u*(1.-smoothstep(.02,last,t))))
		tint_mat.set_shader_parameter("inner_normal" if k==0 else "outer_normal",node.basis*normal)
	tint_mat.set_shader_parameter("resonance",rgb(theme)*u)
	head.scale=Vector3.ONE*maxf(.001,(1.+.114*u)*(1.-collapse))

func seek(seconds:float)->void:
	t=seconds-.1
	# Sample even the idle motions from the same clock when scrubbing backwards.
	b.sim_time=fuse_clock+seconds
	if b.ticking:
		b.orbit_time=orb_time+seconds
		b.apply_orbits()
	if b.spinning:
		b.drill_phase=phase0+seconds*TAU/b.DRILL_SECONDS
		b.apply_drill()
	var impact=t-.42 if code=="d" else t
	var kick=2.7 if code=="b" else (1.22 if code=="d" else (.54 if code!="o" else 0.))
	var shift=Vector2(sin(impact*105.),-sin(impact*82.))*kick*exp(-maxf(0.,impact)*19.) if impact>=0. else Vector2.ZERO
	b.grid.position=b.ANCHOR-b.BOARD*b.grid.scale*.5+shift*b.grid.scale
	heat.material.set_shader_parameter("time",t)
	if not ember_data.is_empty() and socket:socket.scale=wick_base*(1.-.91*smoothstep(-.098,0.,t))
	b.update_fire()
	match code:
		"h","v","b":dynamite()
		"d":drill()
		"o":resonator()
	stones()
	move_chips()
	floor_fx.queue_redraw()
	overlay.queue_redraw()
	b.refresh_render()

func wash(layer:Control,p:Vector2,r:float,c:Color,tex:Texture2D)->void:
	layer.draw_texture_rect(tex,Rect2((p-Vector2.ONE*r)*b.TS,Vector2.ONE*r*2.*b.TS),false,c)

func draw_floor()->void:
	if not present:return
	for q in chips:
		var obj=q[0]
		if obj.visible:
			var p=obj.position
			wash(floor_fx,Vector2(p.x+4.03,4.59-p.y),.37*obj.scale.x,Color(0,0,0,.68),dust)
	if code=="d" and head.visible:wash(floor_fx,drill_shadow,.46,Color(0,0,0,.7),dust)
	for i in marks:
		var a=t-marks[i]
		if a>=0. and a<.29:
			wash(floor_fx,point(i),.86,Color(theme,.46*exp(-a*13.)),soft_light)

func draw_traces()->void:
	if not present:return
	if code=="o":
		for i in marks:
			var u=t-marks[i]
			if u>-.15 and u<.1:
				var p=point(i)
				wash(overlay,p,.7,Color(theme,.52*bell(u/.08)),soft_light)
		wash(overlay,origin,.76,Color(theme,.88*bell((t-end_time+.48)/.048)),soft_light)
	elif code=="d":
		var a=t-.42
		var at=point(target)
		if a>-.35 and a<.07:
			var pulse=smoothstep(-.35,-.19,a)*(1.-smoothstep(-.052,.07,a))
			wash(overlay,at,.59,Color(1.,.78,.44,.21*pulse),soft_light)
			for j in 4:
				var angle=PI*.5*j+.32+a*1.35
				overlay.draw_arc(at*b.TS,b.TS*(.425-a*.18),angle,angle+.87,16,Color(1.,.8,.46,pulse*.93),1.25,true)
		if a>0. and a<.23:
			wash(overlay,at,.68,Color(1.,.92,.68,.51*exp(-a*16.)),soft_light)
			overlay.draw_arc(at*b.TS,b.TS*(.21+a*2.1),0.,TAU,48,Color(1.,.73,.26,.9*exp(-a*19.)),1.2,true)
	else:
		if t<0.:wash(overlay,origin,.89,Color(1.,.6,.15,.57*smoothstep(-.1,0.,t)),soft_light)
	for q in embers:
		var a:float=t-q[1]
		if a<0. or a>q[3]:continue
		var v:Vector2=q[2]
		var p:Vector2=q[0]+v*a+Vector2.DOWN*6.*a*a
		var f=(1.-a/q[3])
		var w=q[4]*f
		var color=theme.lerp(Color.WHITE,f*.62)
		if code!="o" and int(q[4]*100)%4==0:
			wash(overlay,p,.08+.29*(1.-f),Color(.61,.51,.4,.32*f),dust)
		else:
			wash(overlay,p,.103,Color(theme,.44*w),soft_light)
			overlay.draw_line(p*b.TS,(p-(v+Vector2.DOWN*12.*a)*.015*f)*b.TS,Color(color,f),maxf(.48,w*1.26),true)

func bell(x:float)->float:
	return exp(-x*x)

func clear()->void:
	if not present:return
	present=false
	b.grid.position=b.ANCHOR-b.BOARD*b.grid.scale*.5
	socket=null
	for i in skins:
		b.pieces[i].rotation=Vector3.ZERO
	for shade in b.under.values():shade.show()
	for q in chips:q[0].hide()
	chips.clear()
	embers.clear()
	marks.clear()
	skins.clear()
	ember_data={}
	head=null
	tint_mat=null
	heat.hide()
	floor_fx.queue_redraw()
	overlay.queue_redraw()
