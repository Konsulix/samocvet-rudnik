extends "res://scripts/game/mineral/resonance.gd"
# Keep the original attraction path, including the stagger of the four pieces.
# Fractions, offsets and arrivals are fixed per shot, so seeking is reversible.
var streams=[]
var glints=[]
var absorbed=0.
var surge=0.
var live_grains=0

func uses_grains()->bool:
	return b.mode==1

func plan()->void:
	super.plan()
	streams.clear()
	# At most a few hundred grains on a typical board, even for a common colour.
	var count=clampi(610/(maxi(1,marks.size())*4),4,13)
	debris.dust_field.multimesh.instance_count=marks.size()*4*count

func make_chips(i:int,part:int)->void:
	var first=chips.size()
	super.make_chips(i,part)
	seed_grains(i,first)

func seed_grains(i:int,first:int)->void:
	# A separate RNG keeps all velocities and spark seeds in B exactly unchanged.
	var random=RandomNumberGenerator.new()
	random.seed=1804+start*71+i
	for j in range(first,chips.size()):
		var q=chips[j]
		var dist=minf(b.spot(start).distance_to(q[1]),6.)
		var duration=.266+.018*dist+.017*(j%4)
		var onset=random.randf_range(.205,.31)
		var grains=[]
		for n in debris.dust_field.multimesh.instance_count/(marks.size()*4):
			var release=onset+random.randf_range(.0,.225)
			var arrival=random.randf_range(.889,1.005)
			var angle=random.randf()*TAU
			var offset=Vector3(cos(angle),sin(angle),random.randf_range(-.4,.4))
			var size=random.randf_range(.027,.071)
			grains.append([release,arrival,offset,random.randf_range(.065,.245),size,angle])
		streams.append([duration,onset,grains])

func resonator(grain_time:float=s)->void:
	super.resonator()
	absorbed=0.
	surge=0.
	if not uses_grains() or s>=BREAK:return
	var weight=0.
	for i in streams.size():
		var a=grain_time-chips[i][5]
		var stream=streams[i]
		for grain in stream[2]:
			var dt=a-stream[0]*grain[1]
			var mass=grain[4]*grain[4]
			absorbed+=mass*smoothstep(-.012,.013,dt)
			surge+=mass*bell(dt/.023)
			weight+=mass
	absorbed/=maxf(.0001,weight)
	surge=minf(1.,surge*5.3/maxf(.0001,weight))
	if absorbed>0.:
		var old=tint_mat.get_shader_parameter("core_heat")
		var charged=.49+1.62*absorbed+.47*surge
		tint_mat.set_shader_parameter("core_heat",lerpf(old,charged,smoothstep(.0,.12,absorbed)))

func move_chips()->void:
	style=1
	super.move_chips()
	glints.clear()
	live_grains=0
	if not uses_grains():return
	var group=debris.dust_field.multimesh
	debris.dust_field.visible=true
	for i in streams.size():
		var q=chips[i]
		var obj=q[0]
		var spec=streams[i]
		var dur=spec[0]
		var u=(s-q[5])/dur
		if u<spec[1] or u>1.006:continue
		var dissolved=smoothstep(spec[1],spec[1]+.252,u)
		if dissolved>=1.:obj.hide()
		elif obj.visible:obj.scale*=pow(1.-dissolved,.58)
		for grain in spec[2]:
			if u<grain[0] or u>=grain[1]:continue
			var v=(u-grain[0])/(grain[1]-grain[0])
			var along=lerpf(grain[0],1.,v)
			var pos=trajectory(q,i,along*dur)
			# Grain spray opens from the parent chip, then converges on the sphere.
			var jitter=grain[2]*(sin(v*PI)*grain[3]+.049*(1.-v))
			pos+=jitter+Vector3.BACK*(.083*sin(v*PI))
			var trail=pos-trajectory(q,i,maxf(.0,along-.025)*dur)-jitter
			var power=smoothstep(.0,.12,v)*(1.-smoothstep(.85,1.,v))
			var size=maxf(.0001,grain[4]*power)
			var direction=atan2(-trail.x,trail.y)
			var tr=debris.crystal(Vector3(.5,.4,.7).normalized(),grain[5]+v*5.,pos,size)
			tr.basis=Basis(Vector3.BACK,direction)*Basis.from_scale(Vector3(.8,1.19+v*.63,.86))*tr.basis
			group.set_instance_transform(live_grains,tr)
			live_grains+=1
			if grain[4]>.046:
				var p=Vector2(pos.x+4.,4.5-pos.y)
				glints.append([p,Vector2(trail.x,-trail.y),power,grain[4]])
	group.visible_instance_count=live_grains

func draw_traces()->void:
	super.draw_traces()
	if not present or not uses_grains():return
	var light=theme.lerp(Color.WHITE,.43)
	for g in glints:
		var glow=g[2]*clampf(g[3]*13.,.0,1.)
		wash(overlay,g[0],.133,Color(color_light,.33*glow),soft_light)
		var start_pt=g[0]*b.TS
		var tail=g[1].limit_length(.177)*b.TS
		overlay.draw_line(start_pt-tail,start_pt,Color(light,.54*glow),.83,true)
	if absorbed>0.:
		var center=origin-Vector2(0.,lift)
		wash(overlay,center,.84,Color(theme,.17*absorbed+.18*surge),soft_light)
		wash(overlay,center,.365,Color(light,.34*surge),soft_light)

func clear()->void:
	streams.clear()
	glints.clear()
	super.clear()
