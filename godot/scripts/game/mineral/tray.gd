extends "rig.gd"
# Level owns every rule and GemNode owns the screen position. This mirror only
# renders that state and samples motions. Separate shots can coexist mid-turn.
const SPLIT=preload("split_stone.gd")
const RATES=[1.,1.12,1.17,1.23]
const BANK=preload("play_audio_b.gd")
var audio_plan=BANK.new()
var column=preload("max_fall.gd").new()
var turn_index=0
var board
var overlays:Control
var game
var actors={}
var samples={}
var voices=[]
var fragments=[]
var shots=[]
var motion={}
var shared_models=[]
var next_voice=0
var pressed_id=-1
var drag=Vector2.ZERO
# The board, rock impacts and objective sounds meet on Master. With no
# pre-gain, only their loudest simultaneous peaks need attenuation.
var peak_guard:=AudioEffectHardLimiter.new()

func _exit_tree()->void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==peak_guard:
			AudioServer.remove_bus_effect(0,i)
			break

func setup_vp(view:TextureRect,w:float,density:float)->Node3D:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i((view.size*density).round())
	viewport.transparent_bg=true
	viewport.use_hdr_2d=true
	viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_4X
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	board.add_child(viewport)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=w
	cam.position=Vector3(C*.5-4.,4.5-R*.5,12.)
	viewport.add_child(cam)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#dce8ff")
	env.ambient_light_energy=.42
	cam.environment=env
	view.texture=viewport.get_texture()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/game/mineral/resolve.gdshader")
	view.material=mat
	viewport.add_child(self)
	return self

func mount(host)->void:
	board=host
	game=host.model
	configure(board.R,board.C)
	kit=preload("kit.gd").new()
	cut_lib=SPLIT.new()
	cut_lib.cols=C
	cut_lib.prepare(kit,ShotBase.PALETTE)
	materials()
	grid=Control.new()
	rect(grid,Rect2(Vector2.ONE*board.PAD,BOARD),board.gem_clip)
	board.gem_clip.move_child(grid,0)
	grid.scale=Vector2.ONE*board.TS/TS
	# Screen-reading blasts must run after the stone clip has composited.
	overlays=Control.new()
	rect(overlays,Rect2(grid.position,BOARD),board)
	overlays.scale=grid.scale
	board.move_child(overlays,board.gem_clip.get_index()+1)
	board_view=TextureRect.new()
	board_view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect(board_view,Rect2(Vector2.ZERO,BOARD),grid)
	setup_vp(board_view,float(C),1.75)
	add_child(cut_lib)
	column.cols=C
	column.rows=R
	for key in FILES:shared_models.append(load(DIR+key+".scn"))
	for key in BANK.BANK:samples[key]=load(DIR+key+".res")
	for j in 16:
		var player=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	peak_guard.pre_gain_db=0.
	peak_guard.ceiling_db=-1.5
	AudioServer.add_bus_effect(0,peak_guard)
	process_priority=5

func play_sound(key:String,db:float,pitch:=1.)->void:
	if Save.d.get("mute",false):return
	var player
	for j in voices.size():
		player=voices[next_voice]
		next_voice=(next_voice+1)%voices.size()
		if not player.playing:break
	player.stream=samples[key]
	player.volume_db=db
	player.pitch_scale=pitch
	player.play()

func forget(id:int)->void:
	if not actors.has(id):return
	var body=actors[id].body
	if body.has_meta("fire"):
		sparks.erase(body.get_meta("fire"))
		halos[id].queue_free()
		halos.erase(id)
	under[id].queue_free()
	under.erase(id)
	body.queue_free()
	actors.erase(id)
	motion.erase(id)

func follow(n)->void:
	if n.item=="nug" or n.sp=="" and n.t<0:
		forget(n.id)
		return
	var id=n.id
	if actors.has(id) and (actors[id].sp!=n.sp or actors[id].t!=n.t or actors[id].ore!=n.ore):forget(id)
	if not actors.has(id):
		var body=spawn_gem(n,id)
		actors[id]={owner_node=n,body=body,sp=n.sp,t=n.t,ore=n.ore,basis=body.basis}
	var item=actors[id]
	var mesh=item.body
	mesh.visible=n.visible and n.modulate.a>.035 and n.self_modulate.a>.035
	under[id].visible=mesh.visible
	if not mesh.visible:return
	var p=(n.position-Vector2.ONE*board.PAD)/board.TS
	var v=motion.get(id,Vector4.ZERO)
	var held=id==pressed_id
	if held:
		p+=drag*.68
		v=Vector4(.09+drag.y*.39,-.12+drag.x*.39,.04,.32)
	var rot=Basis.from_euler(Vector3(v.x,v.y,v.z-n.rotation))
	mesh.position=Vector3(p.x-4.,4.5-p.y,v.w)
	mesh.basis=(rot*item.basis).scaled(Vector3(n.scale.x,n.scale.y,n.scale.x)*(1.063 if held else 1.))
	if n.sp=="":mesh.transparency=clampf(1.-n.modulate.a*n.self_modulate.a,0.,1.)
	under[id].scale=Vector2(minf(1.,n.scale.x),minf(1.,n.scale.y))
	under[id].self_modulate.a=n.modulate.a*n.self_modulate.a
	under[id].position=p*TS+SHADOW_OFFSET-under[id].size*.5

func _process(dt:float)->void:
	if not is_instance_valid(board):return
	pressed_id=-1
	drag=Vector2.ZERO
	if not board._down.is_empty() and not board._down.moved:
		var at=board._down.cell
		var g=game.gem_at(at.x,at.y)
		if g and g.alive() and not game.LOCK[at.x][at.y] and not motion.has(g.id):
			pressed_id=g.id
			drag=board._down.get("drag",Vector2.ZERO)
	sim_time+=dt
	orbit_time+=dt*1.25
	drill_phase+=dt*TAU/DRILL_SECONDS
	for id in actors.keys():
		if not board.nodes.has(id):
			var retiring=actors[id].owner_node
			if is_instance_valid(retiring) and not retiring.is_queued_for_deletion():follow(retiring)
			else:forget(id)
	for n in board.nodes.values():follow(n)
	for j in range(orbiters.size()-1,-1,-1):
		if not is_instance_valid(orbiters[j][0]):orbiters.remove_at(j)
	for j in range(blades.size()-1,-1,-1):
		if not is_instance_valid(blades[j]):blades.remove_at(j)
	apply_orbits()
	apply_drill()
	update_fire()
	for p in fragments:
		if p.bits.is_empty():continue
		p.set_meta("age",p.get_meta("age")+dt)
		p.simulate(p.get_meta("age"))
	for shot in shots.duplicate():
		if shot.advance(dt):
			shots.erase(shot)
			shot.grid.queue_free()
			shot.shade_layer.queue_free()
			shot.queue_free()

func merge_into(n,target:Vector2)->void:
	var id=n.id
	var start=n.position
	var tw=n.create_tween()
	tw.tween_method(func(t):
		var u=smoothstep(.022,.196,t)
		n.position=start.lerp(target,u)
		n.scale=Vector2.ONE*(1.-.86*u)
		motion[id]=Vector4(0.,0.,0.,.41*sin(PI*u)),0.,.198,.198/RATES[mini(turn_index,3)])
	tw.tween_callback(n.queue_free)

func fracture(n,cell:int)->void:
	if n.sp!="" or n.t<0 or n.item!="":return
	var burst=null
	for pool in fragments:
		if pool.bits.is_empty():
			burst=pool
			break
	if not burst:
		burst=SPLIT.new()
		add_child(burst)
		burst.cols=C
		burst.cuts=cut_lib.cuts
		burst.planes=cut_lib.planes
		fragments.append(burst)
	var k=n.t
	ids[cell]=k
	var one:Array[int]=[cell]
	burst.burst(one,ids,Vector2.ZERO,false,cell*17+n.id,minf(1.,.4+.2*turn_index))
	burst.set_meta("age",0.)
	if not actors.has(n.id):return
	var obj=actors[n.id].body
	var mat=obj.material_override.duplicate()
	obj.material_override=mat
	var index=cut_lib.pattern(cell,k)
	mat.set_shader_parameter("cut_a",cut_lib.planes[index][0])
	mat.set_shader_parameter("cut_b",cut_lib.planes[index][1])
	var tw=n.create_tween()
	tw.tween_method(func(u):
		mat.set_shader_parameter("fracture",u)
		mat.set_shader_parameter("movement",Vector4(0.,0.,.46*u,.2))
		n.scale=Vector2.ONE*(1.+.024*sin(u*PI)),0.,1.,SPLIT.DELAY)
	tw.tween_callback(n.hide)

func exchange(a,b,back:bool)->void:
	var aid=a.id
	var bid=b.id
	var held=drag if a.id==pressed_id else Vector2.ZERO
	var start=a.position
	var finish=b.position
	var axis=(finish-start)/board.TS
	var side=Vector2(-axis.y,axis.x)
	if not Rect2(Vector2.ONE*board.PAD,BOARD*board.TS/TS).has_point(finish+side*board.TS):side=-side
	for pass_id in (2 if back else 1):
		var tw=board.create_tween()
		tw.tween_method(func(u):
			var one=board.nodes.get(aid)
			var two=board.nodes.get(bid)
			if not one or not two:return
			var x=1.-u if pass_id else u
			var wave=sin(PI*x)
			var bend=sin(PI*smoothstep(.05,.95,x))
			var u0=smoothstep(.0,.81,x)+.044*sin(PI*smoothstep(.63,1.,x))
			one.position=start.lerp(finish,u0)
			if not pass_id:one.position+=held*board.TS*.68*(1.-u0)
			two.position=finish.lerp(start,smoothstep(.14,.94,x))+side*board.TS*.365*bend
			one.scale=Vector2.ONE*(1.+.045*wave)
			two.scale=Vector2.ONE*(1.-.057*wave)
			motion[aid]=Vector4(axis.y*.23*sin(TAU*x),axis.x*.23*sin(TAU*x),0.,.63*wave)
			motion[bid]=Vector4(side.y*.51*bend,side.x*.51*bend,-.296*bend,-.21*wave),0.,1.,(.219 if pass_id else .261)/1.13)
		await tw.finished
	motion.erase(aid)
	motion.erase(bid)

func fall_angle(body)->Vector3:
	var cap=minf(1.32,.79*body.drops)
	var limit=body.spin.length()*cap*.65*.25
	var height=clampf((body.drops-1.)/4.,0.,1.)
	var peak=lerpf(minf(limit,deg_to_rad(2.)),clampf(limit,deg_to_rad(15.),deg_to_rad(19.5)),height)
	var progress=clampf(1.+body.pos/body.drops,0.,1.)
	var bank=smoothstep(0.,.86,progress) if body.first<0. else body.bank/cap
	var impact=(body.roll-body.spin*body.bank)*.65*.60
	var strength=impact.length()
	if strength>deg_to_rad(7.):
		impact*=(deg_to_rad(7.)+deg_to_rad(4.)*tanh((strength-deg_to_rad(7.))/deg_to_rad(4.)))/strength
	var angle=Basis(body.spin.normalized(),peak*bank).get_euler()+impact
	var rot=Quaternion.from_euler(angle)
	return Quaternion.IDENTITY.slerp(rot,deg_to_rad(20.)/rot.get_angle()).get_euler() if rot.get_angle()>deg_to_rad(20.) else angle


func collapse(_spawned:Array)->void:
	var gaps={}
	var starts={}
	var moving={}
	for r in R:
		for c in C:
			var g=game.G[r][c]
			if not g:continue
			var n=board.nodes.get(g.id)
			if not n:
				n=board._spawn_node(g,r,c)
				n.position=board.cell_center(g.spawn_y,c)
			var dest=board.cell_center(r,c)
			if n.position.distance_to(dest)<.5:continue
			var i=r*C+c
			moving[i]=n
			starts[i]=n.position
			ids[i]=g.t if n.sp=="" and g.t>=0 else 2
			gaps[i]=maxi(1,roundi((dest.y-n.position.y)/board.TS))
	if gaps.is_empty():return
	column.reset(gaps,ids)
	audio_plan.start_fall()
	var age=0.
	var landed=0.
	var count=0
	var rate=RATES[mini(turn_index,3)]
	while landed<.09 and age<column.total_time+.05:
		await get_tree().process_frame
		var dt=minf(.055,get_process_delta_time())
		age+=dt*(1.232*rate if landed==0. else 1.+.55*smoothstep(.025,.12,landed))
		column.advance(age)
		var hit=true
		for i in moving:
			var n=moving[i]
			if not is_instance_valid(n):continue
			var body=column.bodies[i]
			if body.first<0.:hit=false
			var a=fall_angle(body)
			var dest=board.cell_center(i/C,i%C)
			n.position=dest.lerp(starts[i],-body.pos/body.drops*(1. if body.first<0. else .52))
			n.position.x+=board.TS*body.side*.13
			motion[n.id]=Vector4(a.x,a.y,a.z,.029*body.jumped)
		if column.contacts.size()>count:
			audio_plan.contacts(self,count)
			count=column.contacts.size()
		if hit:landed+=dt
	for i in moving:
		var n=moving[i]
		if not is_instance_valid(n):continue
		n.position=board.cell_center(i/C,i%C)
		motion.erase(n.id)

func present(list:Array,merges:Dictionary,turn:int):
	var start=false
	for e in list:
		if e.type=="clear" and not merges.has(e.id):
			var n=board.nodes.get(e.id)
			if n and CODE.has(n.sp):start=true
	if not start:return null
	var shot=preload("shot.gd").new()
	add_child(shot)
	shots.append(shot)
	shot.setup(self,list,merges,turn)
	return shot
