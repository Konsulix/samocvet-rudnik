extends "res://scripts/game/mineral/bonus_blast.gd"

const SP={"rh":"h","rv":"v","bomb":"b","drill":"d","orb":"o"}
var gyro=preload("res://scripts/game/mineral/resonance_rings.gd").new()
var events:Array
var src:int
var dst:int
var pair:String
var ignition:float
var shatter:float
var lead:int
var actors=[]
var drill_runs=[]
var conversions={}
var flashes=[]
var flight_shadows=[]
var salvo=[]
var bodies={}
var wave_pool:Array[ColorRect]=[]
var core:Vector3
var other:int
var double_orb:bool
var resonance:bool
var live_count=0

func setup(lab)->void:
	super.setup(lab)
	add_child(gyro)
	gyro.b=b
	gyro.add_child(gyro.cuts)
	gyro.add_child(gyro.debris)
	gyro.debris.hide()
	wave_pool.append(heat)

func combine(a:int,z:int,trace:Array)->void:
	events=trace
	src=a
	dst=z
	pair=b.arrangement[a]+b.arrangement[z]
	resonance="o" in pair
	double_orb=pair=="oo"
	lead=a if pair[0]=="o" else z
	other=z if lead==a else a
	var aim=0
	for e in events:
		if e.type=="convert":
			aim=e.slot
			break
	begin(lead,aim)

func pose(ch:String)->Basis:
	var basis0=b.cards3d[b.TYPES.find(ch)%4].basis.orthonormalized()
	return Basis(Vector3.BACK,PI/2.)*basis0 if ch=="v" else basis0

func actor(ch:String)->Node3D:
	var k=b.TYPES.find(ch)%4
	var node=b.instance_bonus(b.root3d,k)
	b.set_ratio(node,k)
	if node.has_meta("fire"):b.sparks.append(node.get_meta("fire"))
	node.basis=pose(ch)
	node.hide()
	actors.append(node)
	return node

func flash(at:Vector2,when:float,mode:int,power:float,reach:=1.)->void:
	flashes.append([at,when,mode,power,reach])

func plan()->void:
	origin=point(dst)
	code="o" if resonance else "b"
	core=b.spot(dst)
	for i in [src,dst]:bodies[i]=b.pieces3d[i].transform
	ignition=.245
	if "b" in pair:ignition=.32
	if "d" in pair:ignition=.31
	if resonance:ignition=.62 if double_orb else .455
	shatter=ignition if double_orb else ignition+.37
	if double_orb:theme=Color("#d4f5ff")
	if resonance:
		gyro.hoops=[head.find_child("OrbitInner*",true,false),head.find_child("OrbitOuter*",true,false)]
		gyro.initial=[gyro.hoops[0].basis.get_rotation_quaternion(),gyro.hoops[1].basis.get_rotation_quaternion()]
		gyro.debris.prepare(theme,{dst:0.},b,frame.basis.orthonormalized())
		gyro.debris.stream(0.,false)
		end_time=shatter+.445
	if not resonance and "b" in pair and ("h" in pair or "v" in pair):
		for j in 6:salvo.append(actor("h" if j<3 else "v"))
	# Time offsets affect the anticipation only. The interval between every
	# pair of hits is supplied by BoardModel, including secondary activations.
	var offset=ignition-.060
	for e in events:
		var at=e.t*.001+offset
		var cell=e.get("r",0)*b.C+e.get("c",0)
		var center=Vector2(e.get("c",0)+.5,e.get("r",0)+.5)
		match e.type:
			"clear":
				if cell!=src and cell!=dst and b.under.has(cell):mark(cell,at)
			"convert":
				var i=e.slot
				conversions[i]={"node":actor(SP[e.sp]),"when":at,"ch":SP[e.sp]}
				shatter=maxf(shatter,at+.096)
			"rocket":
				flash(center,at,0 if e.sp=="rh" else 1,.5 if resonance else (.62 if salvo.size() else .98))
			"boom":
				if e.rad==6:
					flash(center,at,3,1.05,1.96)
				else:
					flash(center,at,2,.44 if resonance else (1.02 if e.rad==4 else .9),1.52 if e.rad==4 else (.55 if e.rad==1 else 1.))
			"orb":flash(center,at,3,.87)
			"drill":
				var to=e.tr*b.C+e.tc
				var carrier=""
				if not resonance and "d" in pair and pair!="dd" and cell==dst:carrier=pair.replace("d","")
				var obj=actor("d")
				drill_runs.append({"at":at,"cell":cell,"to":to,"node":obj,"blade":obj.find_child("Helix*",true,false),
					"payload":actor(carrier) if carrier!="" else null,"kind":carrier})
				flash(center,at,4,.45)
				flash(point(to),at+.42,4,.86)
				super.spray(point(to),at+.42,9 if resonance else 25,Vector2.ZERO)
				end_time=maxf(end_time,at+.79)
	for i in conversions:
		var item=conversions[i]
		item.until=marks.get(i,shatter)
		for event in events:
			if event.type in ["rocket","boom"] and event.r*b.C+event.c==i:
				item.until=event.t*.001+offset
				break
		if item.ch=="d":
			for run in drill_runs:
				if run.cell==i:item.until=run.at
		end_time=maxf(end_time,item.until+.31)
	if resonance:end_time=maxf(end_time,shatter+.445)
	if pair=="bb":flash(origin,ignition+.076,2,.33,1.55)
	if not resonance:super.spray(origin,ignition,84 if pair=="bb" else 38,Vector2.ZERO)

func make_chips(i:int,part:int)->void:
	if conversions.has(i) and marks[i]>=conversions[i].when:return
	var first=chips.size()
	super.make_chips(i,part)
	if marks.size()>25:
		for j in range(first,chips.size()):
			chips[j][2]*=.62
			chips[j][3]*=.73
			chips[j][6]*=.79

func spray(p:Vector2,delay:float,count:int,ray:Vector2)->void:
	if delay>0.:
		super.spray(p,delay,2 if resonance else (4 if marks.size()>25 else 7),ray)

func light(i:int)->Vector3:
	var d=origin-point(i)
	var power=(.53 if marks.size()>25 else .77)*bell((t-marks.get(i,10.))/.055)
	if resonance:power*=.28
	else:power+=.48*exp(-d.length_squared()*.167)*bell((t-ignition)/.103)
	return Vector3(d.x,-d.y,power)

func position_actor(obj:Node3D,where:Vector3,orient:Basis,factor:float)->void:
	obj.visible=factor>.005
	if obj.visible:obj.transform=Transform3D(orient.scaled(Vector3.ONE*factor),where)

func assemble()->void:
	var u=smoothstep(.008,.165,t)
	var lift=sin(PI*u)
	var fuse=smoothstep(ignition-.092,ignition,t)
	for i in [src,dst]:
		var obj=b.pieces3d[i]
		var ch=b.arrangement[i]
		var side=1. if i==src else -1.
		var pos=bodies[i].origin.lerp(core,u)+Vector3(0.,.068*lift,.43*u+.29*lift if i==src else .14*u)
		var rot=bodies[i].basis
		var mag=1.+.092*lift+.094*fuse
		if pair=="bb":
			pos+=Vector3(side*.265,-side*.091,0.)*u*(1.-fuse*.54)
			rot=Basis(Vector3.BACK,side*.44*u)*rot
			mag+=u*.19-.15*bell((t-ignition+.052)/.036)
		elif not salvo.is_empty():
			mag*=1.-smoothstep(.15,.239,t)
		elif "d" in pair:
			if pair=="dd":
				pos+=Vector3(side*.32,.23,.1)*u
				mag-=.4*u
			elif ch!="d":
				pos+=Vector3(0.,.162,.72)*u
				rot=rot.slerp(pose("h" if ch=="v" else ch),u)
				mag-=.38*u
			else:
				obj.find_child("Helix*",true,false).rotation.y=phase0+t*t*71.
		else:
			rot=rot.slerp(pose("h" if i==src else "v"),smoothstep(.012,.205,t))
		position_actor(obj,pos,rot,mag if t<ignition else 0.)
		if obj.has_meta("fire"):
			for mat in obj.get_meta("fire").mats:mat.set_shader_parameter("ignition",fuse)
	var spread=smoothstep(.146,ignition,t)
	for j in salvo.size():
		var ch="h" if j<3 else "v"
		var axis=Vector3.UP if j<3 else Vector3.RIGHT
		var at=core+axis*(j%3-1)*spread*.95+Vector3.BACK*(.41 if j<3 else .68)
		position_actor(salvo[j],at,pose(ch),.94*smoothstep(.157,.244,t) if t<ignition+.04 else 0.)

func orbit_pair()->void:
	var merge=smoothstep(.0,.214,t)
	var charge=smoothstep(.09,ignition,t)
	var peak=bell((t-ignition)/.046)
	var finish=smoothstep(ignition,shatter,t) if not double_orb else 0.
	var shift=Vector3(0.,.119,.46)*merge
	var scale0=1.+(.52 if double_orb else .22)*merge+peak*.115-.18*finish
	position_actor(head,bodies[lead].origin.lerp(core,merge)+shift,frame.basis,scale0 if t<shatter else 0.)
	var obj=b.pieces3d[other]
	var other_pos=bodies[other].origin.lerp(core,merge)
	if double_orb:
		var twist=Basis(Vector3.BACK,PI*.48*merge)
		position_actor(obj,other_pos+shift-Vector3.BACK*.06*merge,twist*bodies[other].basis,1.+.24*merge if t<shatter else 0.)
		obj.find_child("Mineral*",true,false).visible=t<.18
	else:
		var pull=smoothstep(.045,.293,t)
		var path=bodies[other].origin.lerp(core,pull)+Vector3(0.,.21*sin(pull*PI),.77*sin(pull*PI))
		position_actor(obj,path,Basis(Vector3.BACK,-1.23*pull)*bodies[other].basis,1.-pull)
	gyro.s=gyro.LOCK_TIME*minf(1.,t/ignition)+(gyro.BREAK-gyro.LOCK_TIME)*finish
	for k in 2:
		var normal=[b.INNER,b.OUTER][k].normalized()
		var basis0=Basis(gyro.ring_pose(k,normal))
		gyro.hoops[k].basis=basis0
		if double_orb:
			var band=obj.find_child("OrbitInner*" if k==0 else "OrbitOuter*",true,false)
			band.basis=Basis(Vector3.UP,-TAU*charge)*basis0
		tint_mat.set_shader_parameter("inner_normal" if k==0 else "outer_normal",basis0*normal)
	tint_mat.set_shader_parameter("flow",2.4*t)
	tint_mat.set_shader_parameter("resonance",rgb(theme)*smoothstep(.05,.24,t))
	tint_mat.set_shader_parameter("core_heat",charge*(.48+.97*peak+finish*.89))
	gyro.debris.finale(t-shatter,core+shift,true)

func flights()->void:
	flight_shadows.clear()
	for j in drill_runs.size():
		var run=drill_runs[j]
		var age=t-run.at
		var trio=pair=="dd" and run.cell==dst
		var show_from=.14 if trio and j==2 else (ignition if trio else run.at)
		run.node.hide()
		if run.payload:run.payload.hide()
		if t<show_from or age>.56:continue
		var u=smoothstep(.028,.42,age)
		var arc=sin(PI*u)
		var path=b.spot(run.to)-b.spot(run.cell)
		var dir=path.normalized()
		var launch=smoothstep(0.,.11,age)
		var rot=pose("d").get_rotation_quaternion().slerp(Quaternion(Vector3.DOWN,dir),launch)
		rot=rot.slerp(Quaternion(Vector3.DOWN,Vector3.FORWARD),smoothstep(.275,.415,age))
		var fan=Vector3.ZERO
		if trio:
			fan=[Vector3(.32,.23,0.),Vector3(-.32,.23,0.),Vector3(0.,-.32,0.)][j]*(1.-u)
		var shadow=b.spot(run.cell)+path*u+fan
		var at=shadow+Vector3(0.,.46*arc,.36+arc*.95+.31*launch)
		var mag=(1.+.179*arc)*(1.-smoothstep(.419,.552,age))
		if trio:mag*=(.69+.22*launch)*(smoothstep(.14,.237,t) if j==2 else 1.)
		elif resonance:mag*=.88
		position_actor(run.node,at,Basis(rot),mag)
		run.blade.rotation.y=phase0+6.82+age*34.+age*age*49.
		flight_shadows.append(Vector2(shadow.x+4.,4.5-shadow.y))
		if run.payload:
			var mount=Basis(rot)*Vector3(0.,.235,.02)+Vector3.BACK*.59
			var orientation=pose("h" if run.kind=="v" else run.kind)
			position_actor(run.payload,at+mount,Basis(rot)*orientation,.72*mag*(1.-smoothstep(.352,.43,age)))

func stones()->void:
	super.stones()
	if not resonance:return
	for i in skins:
		if double_orb:
			var pulse=bell((t-ignition+.16-.018*origin.distance_to(point(i)))/.109)
			skins[i].set_shader_parameter("reflected_tint",rgb(PALETTE[stone(i)])*pulse*.91)
		elif conversions.has(i):
			var item=conversions[i]
			var age=t-item.when
			var wake=smoothstep(-.17,.0,age)
			var show=age<.0 and t<marks.get(i,10.)
			b.pieces[i].visible=show
			if show:
				skins[i].set_shader_parameter("fracture",wake)
				skins[i].set_shader_parameter("resonance",rgb(theme)*wake)
				b.pieces[i].rotation.z=.06*wake*sin(age*107.)
				b.pieces[i].scale*=1.-.33*smoothstep(-.049,0.,age)
			var size0=(.59+.42*smoothstep(.0,.076,age)+.11*bell((age-.078)/.044))
			var active=age>=0. and t<item.until and item.when<=marks.get(i,10.)
			position_actor(item.node,b.spot(i)+Vector3.BACK*.09,pose(item.ch),size0 if active else 0.)
			b.under[i].visible=show or active

func waves()->void:
	live_count=0
	for q in flashes:
		var age=t-q[1]
		if age<0. or age>(.47 if q[2]<2 or q[2]==3 else .29):continue
		if wave_pool.size()==live_count:
			var rect=ColorRect.new()
			b.rect(rect,Rect2(Vector2.ZERO,b.BOARD),b.grid)
			b.grid.move_child(rect,overlay.get_parent().get_index())
			rect.material=ShaderMaterial.new()
			rect.material.shader=WAVE
			rect.material.set_shader_parameter("cells",Vector2(b.C,b.R))
			wave_pool.append(rect)
		var wave=wave_pool[live_count]
		live_count+=1
		wave.show()
		var mat=wave.material
		mat.set_shader_parameter("source",q[0])
		mat.set_shader_parameter("time",age)
		mat.set_shader_parameter("mode",q[2])
		mat.set_shader_parameter("power",q[3])
		mat.set_shader_parameter("reach",q[4])
		mat.set_shader_parameter("tint",rgb(theme))
	for j in range(live_count,wave_pool.size()):wave_pool[j].hide()

func seek(seconds:float)->void:
	t=seconds
	b.sim_time=fuse_clock+t
	if b.ticking:
		b.orbit_time=orb_time+t*gyro.IDLE_RATE
		b.apply_orbits()
	if b.spinning:
		b.drill_phase=phase0+t*TAU/b.DRILL_SECONDS
		b.apply_drill()
	var impact=t-ignition
	if "d" in pair and not resonance:impact-=.42
	var kick=3.15 if pair=="bb" else (1.1 if resonance else 1.77)
	var offset=Vector2(sin(impact*105.),-sin(impact*82.))*kick*exp(-impact*19.) if impact>=0. else Vector2.ZERO
	b.grid.position=b.ANCHOR-b.BOARD*b.grid.scale*.5+offset*b.grid.scale
	stones()
	if resonance:orbit_pair()
	else:assemble()
	b.under[src].visible=t<.106
	b.under[dst].visible=t<(shatter if resonance else ignition)
	flights()
	b.update_fire()
	for i in b.halos:b.halos[i].visible=b.burning and b.pieces3d[i].visible
	move_chips()
	waves()
	floor_fx.queue_redraw()
	overlay.queue_redraw()
	b.refresh_render()

func draw_floor()->void:
	if not present:return
	super.draw_floor()
	for p in flight_shadows:wash(floor_fx,p,.46,Color(0,0,0,.68),dust)

func draw_traces()->void:
	if not present:return
	super.draw_traces()
	for run in drill_runs:
		var age=t-run.at
		if age<.035 or age>.46:continue
		var pulse=smoothstep(.035,.145,age)*(1.-smoothstep(.36,.46,age))
		var p=point(run.to)
		wash(overlay,p,.62,Color(1.,.72,.24,.21*pulse),soft_light)
		for j in 4:
			var angle=j*PI*.5+age*1.6
			overlay.draw_arc(p*b.TS,b.TS*(.54-.25*age),angle,angle+.93,14,Color(1.,.79,.44,pulse*.92),1.25,true)
	var power=bell((t-ignition+.011)/.049)
	wash(overlay,origin,1.21,Color(theme,power*.61),soft_light)
	if not resonance:return
	for i in conversions:
		var age=t-conversions[i].when
		if absf(age)<.17:
			wash(overlay,point(i),.83,Color(theme,.71*bell(age/.057)),soft_light)
			if age>0.:
				overlay.draw_arc(b.pixel(i),(.29+age*1.6)*b.TS,0.,TAU,32,Color(theme.lerp(Color.WHITE,.43),.81*exp(-age*18.)),1.18,true)
	if double_orb:
		var age=t-ignition
		if age<0.:
			overlay.draw_rect(Rect2(Vector2.ZERO,b.BOARD),Color(.018,.034,.067,.22*smoothstep(.09,.54,t)))
			wash(overlay,origin,1.64,Color(theme,.52*smoothstep(.21,.62,t)),soft_light)
		elif age<.32:
			for j in 6:
				overlay.draw_arc(origin*b.TS,(.36+age*31.-j*.047)*b.TS,0.,TAU,132,Color(PALETTE[j].lerp(Color.WHITE,.54),.63*exp(-age*9.)),1.57,true)

func clear()->void:
	if not present:return
	super.clear()
	for obj in actors:
		if obj.has_meta("fire"):b.sparks.erase(obj.get_meta("fire"))
		obj.hide()
		obj.queue_free()
	for wave in wave_pool:wave.hide()
	gyro.debris.hide()
	gyro.hoops.clear()
	for list in [actors,flashes,flight_shadows,conversions,salvo,bodies,drill_runs]:list.clear()
