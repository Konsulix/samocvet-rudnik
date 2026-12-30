extends "res://scripts/game/mineral/combo_effect.gd"

const RESPONSE=preload("res://scripts/game/mineral/balance_wave.gdshader")
const LIMIT=24
var packet=PackedVector4Array()
var triple=false
var tethers=[]
var contacts=[]
var source_of={}
var breath=0.
var fan_positions=[Vector3(.32,.23,0.),Vector3(-.32,.23,0.),Vector3(0.,-.32,0.)]

func setup(lab)->void:
	super.setup(lab)
	packet.resize(LIMIT)
	heat.material.shader=RESPONSE

func plan()->void:
	super.plan()
	triple=pair=="dd"
	heat.material.set_shader_parameter("dual",double_orb)
	heat.material.set_shader_parameter("resonant",resonance)
	# Locate the source of each impulse using the arrival times supplied by
	# the model. A carried charge has a second centre at the landing site.
	for i in marks:
		var best=100.
		var at=origin
		for q in flashes:
			var d=point(i)-q[0]
			var dt=marks[i]-q[1]
			if dt<-.002:continue
			var cost=0.
			match q[2]:
				0:cost=absf(dt-.032*absf(d.x))+absf(d.y)
				1:cost=absf(dt-.032*absf(d.y))+absf(d.x)
				2:cost=absf(dt-.04*maxf(absf(d.x),absf(d.y)))
				3:cost=absf(dt-.025*(absf(d.x)+absf(d.y)))
				4:cost=absf(dt-(.02 if q[3]<.6 else 0.))+maxf(0.,d.length()-1.)*.39
			if cost<best:
				best=cost
				at=q[0]
		source_of[i]=at
	var rng=RandomNumberGenerator.new()
	rng.seed=1234+src
	for i in conversions:
		var item=conversions[i]
		if item.ch=="d":item.blade=item.node.find_child("Helix*",true,false)
		# A handful of chips turn inward, tracing the change in material.
		for j in 7:
			var angle=j*TAU/7.+rng.randf_range(-.21,.21)
			tethers.append([point(i),item.when+rng.randf_range(-.012,.013),angle,rng.randf_range(.33,.56)])
	for run in drill_runs:
		for j in (7 if resonance else 18):
			var angle=TAU*(j+rng.randf())/(7. if resonance else 18.)
			contacts.append([point(run.to),run.at+.42+rng.randf_range(0.,.043),Vector2.RIGHT.rotated(angle)*rng.randf_range(3.,10.),rng.randf_range(.089,.223)])

func make_chips(i:int,part:int)->void:
	var k=chips.size()
	super.make_chips(i,part)
	var dir=(point(i)-source_of[i]).normalized()*Vector2(1.,-1.)
	var old=(point(i)-origin).normalized()*Vector2(1.,-1.)
	for n in range(k,chips.size()):
		var q=chips[n]
		if not resonance:q[2]-=old*(1.414 if marks.size()>25 else 2.28)
		q[2]+=dir*(1.4 if double_orb else (1.13 if resonance else 2.48))
		q[3]*=1.27 if resonance else 1.07
		q[4]*=.83
		if double_orb:
			q[6]*=1.16
			q[4]*=1.27

func waves()->void:
	var n=0
	for q in flashes:
		if q[2]==3:continue
		var age=t-q[1]
		if age<0. or age>=.392:continue
		var kind=q[2]
		if kind==4 and q[3]>.6:kind=5
		# Only the payload delivered by the original drill gets the rolling plume.
		# A bomb caught later in the chain keeps the ordinary response.
		if kind==2 and pair in ["bd","db"]:
			for run in drill_runs:
				if run.kind=="b" and q[0]==point(run.to) and is_equal_approx(q[1],run.at+.43):
					kind=6
					break
		packet[n]=Vector4(q[0].x,q[0].y,age,float(kind))
		n+=1
		if n==LIMIT:break
	heat.visible=n>0 or (resonance and t<shatter+.32)
	if not heat.visible:return
	heat.material.set_shader_parameter("hits",packet)
	heat.material.set_shader_parameter("count",n)
	heat.material.set_shader_parameter("time",t-ignition)
	heat.material.set_shader_parameter("collapse",t-shatter)

func assemble()->void:
	# Lock the load to the head before lift-off, without changing its orientation.
	var u=smoothstep(.008,.165,t)
	var lift=sin(PI*u)
	var lock=bell((t-.155)/.037)
	var rise=smoothstep(.167,.284,t)
	var mag=1.+.093*lift-.124*lock+.24*rise
	var wind=smoothstep(.146,ignition,t)
	for j in 2:
		var i=[src,dst][j]
		var obj=b.pieces3d[i]
		var ch=b.arrangement[i]
		var rot=bodies[i].basis
		var pos=bodies[i].origin.lerp(core,u)+Vector3(0.,.066*lift,.36*u+(.26 if j==0 else .03)*lift)
		var size=mag
		if triple:
			pos+=fan_positions[j]*u*(1.-.24*lock+.17*rise)
			size=mag*(1.-.33*u)
		if ch=="d":
			obj.find_child("Helix*",true,false).rotation.y=phase0+t*t*95.
		else:
			var mount=pose("d")*Vector3(0.,.235,.02)+Vector3.BACK*.59
			pos+=mount*u
			rot=rot.slerp(pose("d")*pose("h" if ch=="v" else ch),u)
			size*=1.-.29*u
			for mat in obj.get_meta("fire").mats:mat.set_shader_parameter("ignition",wind*.18)
		position_actor(obj,pos,rot,size if t<ignition else 0.)

func flights()->void:
	super.flights()
	var n=0
	for j in drill_runs.size():
		var run=drill_runs[j]
		if not run.node.visible:continue
		var a=t-run.at
		var u=smoothstep(.028,.42,a)
		var path=b.spot(run.to)-b.spot(run.cell)
		var sideways=Vector3(-path.y,path.x,0.).normalized()
		var launch=smoothstep(.0,.11,a)
		var bending=0.
		var boost=1.
		var push=Vector3.ZERO
		if triple and run.cell==dst:
			bending=[.37,-.43,.19][j]
			boost=1.21-.21*launch
			push=fan_positions[j]*.17*(1.-launch)
			if j==2 and t<ignition:push*=smoothstep(.143,ignition,t)
		elif resonance:
			bending=.32 if j%2==0 else -.32
			boost=1.27-.32*launch
		elif run.payload:
			boost=1.23-.23*launch
		var bend=sin(u*PI)*bending
		var dip=smoothstep(.355,.424,a)
		var drill_in=smoothstep(.418,.512,a)
		var load=bell((a-.361)/.044)
		var motion=sideways*bend+push+Vector3.BACK*(.43*load-.41*dip)
		var size=boost*(1.+load*.131-.16*drill_in)
		run.node.position+=motion
		run.node.scale*=size
		run.blade.rotation.y=phase0+9.13+maxf(.0,a)*46.+maxf(.0,a)*maxf(.0,a)*67.
		if run.payload and run.payload.visible:
			var offset=run.payload.position-(run.node.position-motion)
			run.payload.position+=motion+offset*(size-1.)
			run.payload.scale*=size
			for mat in run.payload.get_meta("fire").mats:
				mat.set_shader_parameter("ignition",.19+.23*smoothstep(.25,.39,a))
		if n<flight_shadows.size():
			flight_shadows[n]+=Vector2(motion.x,-motion.y)
		n+=1

func orbit_pair()->void:
	super.orbit_pair()
	var age=t-ignition
	var compress=bell((t-.196)/.051)
	var load=smoothstep(.204,ignition-.042,t)
	var release=smoothstep(-.037,.134,age)
	var tension=1.-.14*compress+.214*load-.205*release
	var swell=bell((t-shatter+.078)/.065)
	head.scale*=tension+.084*swell
	if double_orb:
		var other_orb=b.pieces3d[other]
		other_orb.scale*=tension+.28*smoothstep(.16,.42,t)-.17*smoothstep(.43,.62,t)
		# Counter-rotating bands meet in a common plane at the flash.
		var twist=sin(PI*smoothstep(.12,ignition,t))
		for k in 2:
			var band=other_orb.find_child("OrbitInner*" if k==0 else "OrbitOuter*",true,false)
			band.basis=Basis(Vector3.RIGHT if k==0 else Vector3.UP,twist*(1.16 if k==0 else -1.16))*band.basis
		var mix_t=smoothstep(.2,.59,t)
		var opal=Vector3(.13,.41,.62).lerp(Vector3(1.,.87,.67),mix_t)
		tint_mat.set_shader_parameter("resonance",opal*minf(1.,t/.25))
	else:
		var payload=b.pieces3d[other]
		payload.scale*=1.+.38*bell((t-.133)/.06)
		if b.arrangement[other]=="d":
			payload.find_child("Helix*",true,false).rotation.y=phase0+81.*t*t
	tint_mat.set_shader_parameter("core_heat",load*(.24+.84*bell(age/.047)+.71*swell))

func light(i:int)->Vector3:
	var d=source_of.get(i,origin)-point(i)
	var power=.61*bell((t-marks.get(i,10.))/.049)
	if resonance:power*=.41
	else:power+=.49*exp(-d.length_squared()*.32)*bell((t-ignition)/.095)
	return Vector3(d.x,-d.y,power)

func stones()->void:
	super.stones()
	var age=t-ignition
	for i in skins:
		var d=point(i)-origin
		var r=d.length()
		var norm=Vector3(d.x,-d.y,0.).normalized()
		var gem=b.pieces[i]
		var m=skins[i]
		var hit=t-marks.get(i,10.)
		var strain=(.138 if resonance else .093)*breath*exp(-r*r*.247)
		var push=-strain if resonance else strain
		var z=0.
		if double_orb:
			var col=rgb(PALETTE[stone(i)])
			var wave=bell((age+.155-r*.022)/.082)
			var crack=smoothstep(-.104,-.006,hit)
			m.set_shader_parameter("reflected_tint",col*(wave*.61+crack*.27))
			m.set_shader_parameter("resonance",col*crack*.54)
			m.set_shader_parameter("fracture",crack*.94)
			push+=.071*wave+.082*crack
			z+=wave*.16
			gem.scale*=1.+.06*wave
		elif conversions.has(i):
			var item=conversions[i]
			var delta=t-item.when
			var wind=smoothstep(-.171,-.037,delta)
			m.set_shader_parameter("reflected_tint",rgb(theme)*wind*.64)
			z+=wind*.18
			push-=wind*.061
			gem.scale*=1.+.19*wind
			if item.node.visible:
				var wait=item.until-t
				var swell=1.-smoothstep(.021,.135,wait)
				var lift=bell((delta-.062)/.063)
				item.node.position+=Vector3.BACK*(.19*lift+.131*swell)
				item.node.scale*=1.+.13*swell+.068*lift
				if item.ch in ["h","v"]:
					# The cylinder straightens into its own firing axis.
					item.node.rotate_object_local(Vector3.BACK,.29*(1.-smoothstep(0.,.109,delta)))
				elif item.ch=="b":
					item.node.rotate_object_local(Vector3.BACK,-.186*lift)
					item.node.position.y+=.083*lift
				if item.ch=="d":
					item.node.rotation.z=.19*lift
					item.node.position.y+=.097*lift
					item.blade.rotation.y=phase0+9.13-5.*(1.-swell)
				elif item.node.has_meta("fire"):
					for mat in item.node.get_meta("fire").mats:mat.set_shader_parameter("ignition",.27*swell)
		else:
			var pre=bell((hit+.017)/.045)
			z+=pre*.091
			var shock=age-r*.036
			if shock>0.:push+=.096*sin(54.*shock)*exp(-shock*17.-r*.14)
			if resonance:
				m.set_shader_parameter("fracture",smoothstep(-.061,0.,hit)*.78)
				m.set_shader_parameter("resonance",Vector3.ZERO)
				m.set_shader_parameter("reflected_tint",rgb(theme)*.19*bell((age-r*.053)/.061))
		gem.position=b.spot(i)+norm*push+Vector3.BACK*z
		gem.rotation+=Vector3(-norm.y,norm.x,0.)*(push*.75+z*.44)

func kick(age:float)->Vector2:
	if age<=0.:return Vector2.ZERO
	return Vector2(.64*sin(105.*age),cos(89.*age))*exp(-age*18.)*(1.-exp(-age*127.))

func seek(seconds:float)->void:
	var age=seconds-ignition
	breath=smoothstep(-.192,-.033,age)*(1.-smoothstep(-.021,.096,age))
	super.seek(seconds)
	var shift=kick(age)*(3.22 if double_orb else (1.51 if resonance else 2.26))
	if resonance and not double_orb:shift+=kick(t-shatter)*1.12
	if not resonance:
		for run in drill_runs:
			shift+=kick(t-run.at-.42)*(2.06 if triple else (3.51 if run.kind=="b" else 2.87))
	b.grid.position=b.ANCHOR-b.BOARD*b.grid.scale*.5+shift.limit_length(3.)*b.grid.scale

func draw_floor()->void:
	if not present:return
	for q in chips:
		var obj=q[0]
		if obj.visible:
			var p=obj.position
			wash(floor_fx,Vector2(p.x+4.03,4.59-p.y),.37*obj.scale.x,Color(0,0,0,.68),dust)
	for p in flight_shadows:wash(floor_fx,p,.52,Color(0,0,0,.75),dust)
	if t<ignition:
		wash(floor_fx,origin+Vector2(0.,.144),.73+breath*.61,Color(0,0,0,.92),dust)
	for run in drill_runs:
		var age=t-run.at-.42
		if age>=0. and age<.31:
			wash(floor_fx,point(run.to),.61,Color(.02,.012,.008,.91*(1.-smoothstep(.067,.31,age))),dust)

func draw_traces()->void:
	if not present:return
	for run in drill_runs:
		var age=t-run.at
		if age<.063 or age>.421:continue
		var strength=smoothstep(.063,.192,age)*(1.-smoothstep(.333,.421,age))
		var p=point(run.to)
		var radius=.51-.17*smoothstep(.187,.42,age)
		var opacity=.53 if resonance else .85
		wash(overlay,p,.55,Color(1.,.68,.22,.21*strength),soft_light)
		for j in 3:
			var angle=j*TAU/3.+age*2.7
			overlay.draw_arc(p*b.TS,b.TS*radius,angle,angle+1.16,17,Color(.99,.74,.39,strength*opacity),1.24,true)
	for q in contacts:
		var a=t-q[1]
		if a<0. or a>q[3]:continue
		var v=q[2]*exp(-a*7.)
		var p=q[0]+(q[2]-v)/7.+Vector2.DOWN*6.5*a*a
		var f=1.-a/q[3]
		overlay.draw_line(p*b.TS,(p-v*.016)*b.TS,Color(1.,.48+.38*f,.17+.36*f,f),.48+f,true)
	if not resonance:return
	for q in tethers:
		var dt=t-q[1]
		if dt<-.094 or dt>.085:continue
		var f=smoothstep(-.094,.085,dt)
		var p=q[0]+Vector2.RIGHT.rotated(q[2]+f*1.52)*q[3]*(1.-f)
		wash(overlay,p,.105,Color(theme.lerp(Color.WHITE,.54),sin(PI*f)*.91),soft_light)
	for i in conversions:
		var dt=t-conversions[i].when
		if absf(dt)<.085:wash(overlay,point(i),.73,Color(theme,.61*bell(dt/.038)),soft_light)

func clear()->void:
	if not present:return
	for i in skins:b.pieces[i].position=b.spot(i)
	tethers.clear()
	source_of.clear()
	contacts.clear()
	super.clear()
