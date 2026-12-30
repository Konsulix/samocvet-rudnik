extends "res://scripts/game/mineral/bonus_blast.gd"

const BREAK=1.1
const WAVE_ORB=preload("res://scripts/game/mineral/orb_wave.gdshader")
var debris=preload("res://scripts/game/mineral/orb_debris.gd").new()
var style=0
var s=0.
var color_light:Color
var axis_pose:Basis
var lift=0.
var hoops=[]
var initial=[]


func setup(lab)->void:
	super.setup(lab)
	add_child(debris)
	heat.material.shader=WAVE_ORB

func plan()->void:
	for i in b.pieces:
		if b.pieces3d.has(i) or b.arrangement[i]!=b.arrangement[target]:continue
		var distance=origin.distance_to(point(i))
		mark(i,.447+.033*minf(6.,distance))
	end_time=1.64
	color_light=theme.lerp(Color.WHITE,.105)
	axis_pose=frame.basis.orthonormalized()
	debris.prepare(theme,marks if marks.size() else {start:0.},b,axis_pose)
	hoops=[head.find_child("OrbitInner*",true,false),head.find_child("OrbitOuter*",true,false)]
	initial=[hoops[0].basis.get_rotation_quaternion(),hoops[1].basis.get_rotation_quaternion()]

func seek(seconds:float)->void:
	s=seconds
	super.seek(seconds)
	heat.material.set_shader_parameter("time",s)
	heat.material.set_shader_parameter("tint",rgb(color_light))

func ring_pose(k:int,normal:Vector3)->Quaternion:
	var lock=smoothstep(.318,.435,s)
	var open=smoothstep(.49,.70,s)*(1.-smoothstep(.88,1.08,s))
	var axis=Vector3(.36,.88,.36).normalized() if k==0 else Vector3(.86,-.41,.29).normalized()
	var spin=(1. if k==0 else -1.)*(minf(s,.325)*minf(s,.325)*52.)
	var moving=Quaternion(axis,spin)*initial[k]
	var aligned=Quaternion(normal,debris.PLANE.normalized())
	var pose=moving.slerp(aligned,lock)
	return Quaternion(axis,open*(.76+.41*cos(16.*s)))*pose

func resonator()->void:
	var rising=smoothstep(.0,.285,s)
	var pulse=.5+.5*cos((s-.422)*35.)
	var last=smoothstep(.791,BREAK,s)
	var peak=bell((s-.438)/.046)
	var growth=1.+rising*.207+.052*pulse*rising+.097*peak-.096*bell((s-1.024)/.05)
	lift=.119*rising+.029*peak
	head.visible=s<BREAK
	b.under[start].visible=head.visible
	head.position=frame.origin+Vector3(0,lift,.41*rising)
	head.scale=Vector3.ONE*growth
	for k in 2:
		var normal=[b.INNER,b.OUTER][k].normalized()
		hoops[k].basis=Basis(ring_pose(k,normal))
		tint_mat.set_shader_parameter("inner_normal" if k==0 else "outer_normal",hoops[k].basis*normal)
	tint_mat.set_shader_parameter("flow",2.4*s)
	tint_mat.set_shader_parameter("resonance",rgb(theme)*smoothstep(.016,.229,s))
	tint_mat.set_shader_parameter("core_heat",rising*(.22+.41*pulse+.83*peak+last*1.35))
	debris.finale(s-BREAK,frame.origin+Vector3(0.,.119,.41),b.use_brass_fracture())

func stones()->void:
	var beat=.5+.5*cos((s-.422)*35.)
	var orb_light=smoothstep(.048,.26,s)*(1.-smoothstep(1.11,1.34,s))
	for i in skins:
		var gem=b.pieces[i]
		var material=skins[i]
		var left=marks.get(i,10.)-s
		var d=point(i)-origin
		var marked=marks.has(i)
		var pulse=smoothstep(.117,.334,s)*(.46+.54*beat) if marked else 0.
		var fracture=smoothstep(.286,.485,s) if marked else 0.
		var pressure=(1.-smoothstep(0.,.113,left)) if marked else 0.
		var kick=.026*pulse*(.46+.54*fracture)
		var ripple=bell((s-.428-d.length()/24.)/.031)
		var shine=exp(-d.length_squared()*.215)*orb_light*(.23+beat*.31+bell((s-1.1)/.065))
		gem.visible=left>0.
		b.under[i].visible=gem.visible
		gem.position=b.spot(i)+Vector3(cos(132.*s)*kick,sin(116.*s)*kick,pulse*.108)
		gem.rotation=Vector3(-d.y,d.x,0.)*ripple*.014+Vector3(.045,.054,.03)*pulse*sin(s*65.)
		gem.scale=Vector3.ONE*b.GEM_SCALE*(1.+pulse*.05+pressure*.036)
		if not gem.visible:continue
		material.set_shader_parameter("flash",Vector3(-d.x,d.y,0.))
		material.set_shader_parameter("movement",Vector4(0.,0.,.22*pulse+.18*ripple,2.*beat-1.))
		material.set_shader_parameter("fracture",fracture*(.53+.27*beat)+pressure*.41)
		material.set_shader_parameter("resonance",rgb(theme)*(.46*fracture+pressure*.58))
		material.set_shader_parameter("reflected_tint",rgb(color_light)*(shine+.25*ripple+.62*pulse))

func trajectory(q:Array,i:int,a:float)->Vector3:
	var d=b.spot(start)-q[1]
	var u=clampf(a/(.266+.018*minf(d.length(),6.)+.017*(i%4)),0.,1.)
	var side=Vector3(-d.y,d.x,0.).normalized()
	var curve=side*(.14+.057*d.length())*(1. if (i/4)%2==0 else -1.)
	var arc=Vector3(q[2].x,q[2].y,0.)*.095+curve+Vector3.BACK*(.6+.092*(i%4))
	return q[1]+(d+Vector3(0.,.119,.38))*pow(u,1.74)+arc*sin(u*PI)

func move_chips()->void:
	debris.stream(s,style==2)
	for i in chips.size():
		var q=chips[i]
		var obj=q[0]
		var a=s-q[5]
		var dur=.266+.018*minf(b.spot(start).distance_to(q[1]),6.)+.017*(i%4) if style==1 else q[6]*1.07
		obj.visible=a>=0. and a<dur and (style!=2 or a<.074)
		if not obj.visible:continue
		var u=a/dur
		var scale_piece=1.
		if style==1:
			obj.position=trajectory(q,i,a)
			scale_piece=(1.-.49*smoothstep(.0,.41,u))*(1.-smoothstep(.71,1.,u))
		else:
			var dist=a*(1.-u*.43)*1.79
			var z=q[3]*a*(1.-u)
			obj.position=q[1]+Vector3(q[2].x*dist,q[2].y*dist-2.85*a*a,z)
			scale_piece=1.-smoothstep(.13,1.,u)
			if style==2:scale_piece=1.-smoothstep(.0,.074,a)
		obj.scale=Vector3.ONE*b.GEM_SCALE*maxf(.001,scale_piece)
		obj.rotation=q[4]*a*1.38

func draw_traces()->void:
	if not present:return
	for i in marks:
		var age=s-marks[i]
		var p=point(i)
		if age>-.32 and age<.175:
			var flash=bell(age/.067)
			wash(overlay,p,.82,Color(color_light,.31*flash+.14*bell((age+.17)/.079)),soft_light)
			if age>0. and style==0:
				var u=age/.175
				overlay.draw_arc(p*b.TS,(.16+.68*u)*b.TS,.0,TAU,36,Color(color_light,.52*(1.-u)),1.12,true)
		if style==2 and age>0. and age<.44:
			for j in 7:
				var u=maxf(0.,age/.44-j*.052)
				var a=i*1.14+u*4.
				var loc=p+Vector2(.44*u*u+.16*cos(a)*sin(PI*u),-1.24*u+.09*sin(a))
				var f=sin(PI*u)*(1.-j/8.)*(1.-smoothstep(.30,.44,age))
				wash(overlay,loc,.41,Color(color_light,.32*f),soft_light)
				wash(overlay,loc,.135,Color(theme.lerp(Color.WHITE,.58),.37*f),soft_light)
	if style==1:
		for i in chips.size():
			var q=chips[i]
			if not q[0].visible:continue
			var a=s-q[5]
			if a<.07:continue
			var pt=q[0].position
			var tail=trajectory(q,i,a-.019)
			var pos=Vector2(pt.x+4.,4.5-pt.y)
			var prev=Vector2(tail.x+4.,4.5-tail.y)
			overlay.draw_line(prev*b.TS,pos*b.TS,Color(color_light,.34),.83,true)
			wash(overlay,pos,.27,Color(theme,.29),soft_light)
	for q in embers:
		var a=s-q[1]
		if q[1]<.1:a-=BREAK
		if a<0. or a>q[3]:continue
		var v:Vector2=q[2]
		var p=q[0]+v*a+Vector2.DOWN*3.*a*a
		var f=1.-a/q[3]
		wash(overlay,p,.093,Color(color_light,.5*f),soft_light)
		overlay.draw_line(p*b.TS,(p-v*.016*f)*b.TS,Color(theme.lerp(Color.WHITE,.65),f),1.2,true)

func clear()->void:
	if not present:return
	for i in skins:b.pieces[i].position=b.spot(i)
	debris.hide()
	hoops.clear()
	super.clear()
