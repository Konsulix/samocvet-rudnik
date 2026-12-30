extends "res://scripts/game/mineral/combo_effect.gd"

# A different lead-in and surface response, driven by the same model trace.
var gas:ColorRect
var kind:int
var trails=[]
var rods=[]
var pulse:float
var intake:float
var rise:float

func setup(lab)->void:
	super.setup(lab)
	gas=ColorRect.new()
	b.rect(gas,Rect2(Vector2.ZERO,b.BOARD),b.grid)
	b.grid.move_child(gas,heat.get_index())
	gas.material=ShaderMaterial.new()
	gas.material.shader=preload("res://scripts/game/mineral/pressure.gdshader")
	gas.material.set_shader_parameter("cells",Vector2(b.C,b.R))
	gas.hide()

func plan()->void:
	super.plan()
	kind=2 if pair=="bb" else (0 if not "b" in pair else 1)
	var extra=[.072,.066,.094][kind]
	ignition+=extra
	shatter+=extra
	end_time+=extra
	for cell in marks:marks[cell]+=extra
	for run in drill_runs:run.at+=extra
	# Replace the primary flashes together, keeping all chain reactions.
	for q in flashes.duplicate():
		q[1]+=extra
		if q[1]<ignition+.05 or (kind==2 and q[2]==2 and absf(q[1]-ignition-.076)<.001):
			flashes.erase(q)
	embers.clear()
	for i in [src,dst]:
		rods.append(b.pieces3d[i])
	rods.append_array(salvo)
	gas.material.set_shader_parameter("center",origin)
	gas.material.set_shader_parameter("kind",kind)
	var rand=RandomNumberGenerator.new()
	rand.seed=1274+dst+kind*41
	for j in [56,90,137][kind]:
		var radial=kind==2 or j%4==0
		var axis=Vector2.RIGHT.rotated(rand.randf()*TAU if radial else (j%4+(j/4)%4)*PI*.5)
		var offset=axis.orthogonal()*(rand.randi_range(-1,1)*.92 if kind==1 and not radial else 0.)
		var cone=.29 if radial else .126
		var dir=axis.rotated(rand.randf_range(-cone,cone))
		var v=rand.randf_range(5.1,20.8)*(1.23 if kind==2 or not radial else .8)
		var delay=rand.randf_range(.001,.069)+(.037 if kind==1 and not radial else 0.)
		var life=rand.randf_range(.154,.42)
		var width=rand.randf_range(.49,1.43)
		trails.append([origin+offset,dir*v,delay,life,width,j%5==1])

func spray(p:Vector2,delay:float,count:int,ray:Vector2)->void:
	pass

func make_chips(i:int,part:int)->void:
	var begin_at=chips.size()
	super.make_chips(i,part)
	var dir=point(i)-origin
	dir.y=-dir.y
	if kind!=2:
		if absf(dir.x)>absf(dir.y):dir.y*=.19
		else:dir.x*=.19
	var thrust=dir.normalized()*(1.55 if kind==2 else 1.28)
	for j in range(begin_at,chips.size()):
		var q=chips[j]
		q[2]=q[2]*.94+thrust
		q[3]*=1.14
		q[4]*=.83
		q[6]*=1.1

func seek(seconds:float)->void:
	var age=seconds-ignition
	intake=smoothstep(.103,.178,seconds)*(1.-smoothstep(.177,.235,seconds))
	rise=smoothstep(.173,ignition-.024,seconds)
	pulse=smoothstep(-.086,-.005,age)
	super.seek(seconds)
	gas.visible=age>-.207 and age<.552
	gas.material.set_shader_parameter("time",age)
	var recoil=0.
	if age>=0.:
		recoil=(1.-exp(-age*142.))*exp(-age*16.)
	var kick=[2.92,3.8,5.1][kind]*recoil
	var shift=Vector2(.59*sin(age*107.),cos(age*86.))*kick
	b.grid.position=b.ANCHOR-b.BOARD*b.grid.scale*.5+shift*b.grid.scale

func assemble()->void:
	var u=smoothstep(.003,.158,t)
	var lift=sin(PI*u)
	var fuse=smoothstep(ignition-.13,ignition-.012,t)
	# Compress once on contact. The final growth comes from the lift of the
	# whole stack, with the cylinder proportions and the rope spacing intact.
	var size0=1.+.096*lift-.13*intake+.51*rise+.072*pulse
	var rise_z=u*.41+rise*.57
	for j in 2:
		var i=[src,dst][j]
		var side=1. if j==0 else -1.
		var rot=bodies[i].basis
		var pos=bodies[i].origin.lerp(core,u)+Vector3(0.,.062*lift,rise_z+(.38*u+.20*lift if j==0 else 0.))
		var mag=size0
		if kind==2:
			var width=u*(.242-.091*intake+.096*rise)
			pos+=Vector3(side*width,side*width*.34,side*.046*rise)
			rot=Basis(Vector3.BACK,side*(.42*u+.32*rise))*rot
			mag+=.12*rise
		elif kind==1:
			mag*=1.-smoothstep(.155,.254,t)
			rot=rot.slerp(pose("h" if b.arrangement[i]!="b" else "b"),u)
		else:
			rot=rot.slerp(pose("h" if j==0 else "v"),smoothstep(.01,.17,t))
		position_actor(rods[j],pos,rot,mag if t<ignition else 0.)
	for j in salvo.size():
		var across=j<3
		var axis=Vector3.UP if across else Vector3.RIGHT
		var delta=j%3-1
		var spacing=.19+.26*rise+.49*pulse
		var direction=pose("h" if across else "v")
		var pos=core+axis*(delta*spacing)+Vector3.BACK*(rise_z+(.57 if across else 0.))
		var mag=smoothstep(.154,.251,t)*(1.+.42*rise-.24*pulse)
		position_actor(salvo[j],pos,direction,mag if t<ignition else 0.)
	for obj in rods:
		if not obj.visible:continue
		var fire=obj.get_meta("fire")
		for mat in fire.mats:mat.set_shader_parameter("ignition",.29*fuse+.27*pulse)

func light(i:int)->Vector3:
	var d=origin-point(i)
	var age=t-ignition
	var hit=t-marks.get(i,10.)
	var preheat=(.37*rise+.31*pulse)*exp(-d.length_squared()*.26)*smoothstep(-.18,-.034,age)*(1.-smoothstep(-.024,.09,age))
	var flash=.78*bell(hit/.045)+.49*bell(age/.057)*exp(-d.length_squared()*.136)
	return Vector3(d.x,-d.y,preheat+flash)

func stones()->void:
	super.stones()
	var age=t-ignition
	for i in skins:
		var d=point(i)-origin
		var r=d.length()
		var delay=r*.031
		var dir=Vector3(d.x,-d.y,0.).normalized()
		var strain=(.098*rise+.058*pulse-.026*intake)*exp(-r*r*.26)
		var response=age-delay
		var kick=.123*sin(53.*response)*exp(-response*15.) if response>0. else 0.
		var move=strain*(1.-smoothstep(.0,.092,age))+kick*exp(-r*.21)
		var gem=b.pieces[i]
		gem.position=b.spot(i)+dir*move+Vector3.BACK*absf(move)*.65
		gem.rotation+=Vector3(-dir.y,dir.x,0.)*move*.63
		var hit=t-marks.get(i,10.)
		skins[i].set_shader_parameter("fracture",smoothstep(-.064,-.004,hit)*.94)

func draw_floor()->void:
	if not present:return
	for q in chips:
		var obj=q[0]
		if obj.visible:
			var p=obj.position
			wash(floor_fx,Vector2(p.x+4.03,4.59-p.y),.37*obj.scale.x,Color(0,0,0,.68),dust)
	if t<ignition:wash(floor_fx,origin+Vector2(0.,.155),.91+rise*.62,Color(0,0,0,.87),dust)
	for p in flight_shadows:wash(floor_fx,p,.46,Color(0,0,0,.68),dust)

func draw_traces()->void:
	if not present:return
	var age=t-ignition
	if age<0.:
		wash(overlay,origin,.66+rise*.75,Color(1.,.51,.12,.093*rise+.179*pulse),soft_light)
		return
	for q in trails:
		var a=age-q[2]
		if a<0. or a>q[3]:continue
		var f=1.-a/q[3]
		var v=q[1]*exp(-a*5.2)
		var pos=q[0]+q[1]*(1.-exp(-a*5.2))/5.2+Vector2.DOWN*4.85*a*a
		var tail=pos-(v+Vector2.DOWN*9.7*a)*minf(.011,a)
		var col=Color(.99,.33,.06).lerp(Color(1.,.95,.72),f)
		if q[5]:
			var shade=f*.79*smoothstep(.038,.121,a)
			overlay.draw_line(lerp(tail,pos,.63)*b.TS,pos*b.TS,Color(.102,.073,.06,shade),q[4]*1.8,true)
		else:
			wash(overlay,pos,.11,Color(1.,.42,.09,.41*f*smoothstep(.024,.116,a)),soft_light)
			overlay.draw_line(tail*b.TS,pos*b.TS,Color(col,f*smoothstep(.017,.103,a)),maxf(.49,q[4]*f*1.6),true)

func clear()->void:
	if not present:return
	for i in skins:b.pieces[i].position=b.spot(i)
	gas.hide()
	rods.clear()
	trails.clear()
	super.clear()
