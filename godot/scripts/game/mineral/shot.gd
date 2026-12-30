extends "rig.gd"
# One visual transaction follows a copy of the real BoardModel events.
# The same board can run several overlapping transactions. Only cleared
# stones are handed over to the effect, leaving other columns interactive.
var tray
var game
var pair=Vector2i(-1,-1)
var effect
var sphere
var solo
var relay=preload("play_relay.gd").new()
var step_data={paired=false,merge={},born={},slot=-1,trace=[]}
var elapsed=0.
var delay=0.
var first_hit=0.
var rate=1.
var sounds=[]
var cursor=0
var shade_layer:Control
var marks_layer:Control
var shine
var taken={}

func setup(host,list:Array,merges:Dictionary,turn:int)->void:
	tray=host
	game=host.game
	configure(host.R,host.C)
	kit=host.kit
	cut_lib=host.cut_lib
	shadow=host.shadow
	glow_texture=host.glow_texture
	stone_skins=host.stone_skins
	cards3d=host.cards3d
	skin_bank=host.skin_bank
	orbit_time=host.orbit_time
	drill_phase=host.drill_phase
	sim_time=host.sim_time
	grid=Control.new()
	rect(grid,Rect2(Vector2.ZERO,BOARD),host.overlays)
	var copy=BackBufferCopy.new()
	copy.rect=Rect2(Vector2.ZERO,BOARD)
	grid.add_child(copy)
	board_view=Control.new()
	rect(board_view,Rect2(Vector2.ZERO,BOARD),grid)
	rate=host.RATES[mini(turn,3)]
	add_child(relay)
	relay.b=self
	shade_layer=Control.new()
	rect(shade_layer,Rect2(Vector2.ZERO,BOARD),host.grid)
	host.grid.move_child(shade_layer,0)
	var by_id={}
	var combo={}
	var special_count=0
	var early=INF
	var source=-1
	arrangement="0".repeat(C*R)
	for e in list:
		if e.type=="combo":combo=e
		if e.type=="clear":
			var i=e.r*C+e.c
			by_id[e.id]=i
			var n=host.board.nodes.get(e.id)
			if not n or not CODE.has(n.sp):continue
			if e.t<early:
				source=i
				early=e.t
			special_count+=1
	if not combo.is_empty():
		pair.y=combo.r*C+combo.c
		for e in list:
			if e.type=="clear" and e.t==combo.t and e.sp!="" and by_id[e.id]!=pair.y:
				pair.x=by_id[e.id]
				break
		step_data.paired=pair.x>=0
	for e in list:
		if e.type=="convert":
			if not by_id.has(e.id):continue
			var event=e.duplicate()
			event.slot=by_id[e.id]
			step_data.trace.append(event)
			continue
		step_data.trace.append(e)
		if e.type!="clear" or merges.has(e.id):continue
		var cell=by_id[e.id]
		var n=host.board.nodes.get(e.id)
		if not n or n.item!="" or (n.t<0 and not CODE.has(n.sp)):continue
		if step_data.paired and cell in [pair.x,pair.y]:
			cell=pair.x if cell==pair.y else pair.y
		var p=spawn_gem(n,cell)
		p.position=spot(cell)
		under[cell].reparent(shade_layer,false)
		under[cell].position=pixel(cell)+SHADOW_OFFSET-under[cell].size*.5
		base_pose[cell]=p.basis
		taken[e.id]=true
		n.hide()
		if n.sp!="":
			pieces3d[cell]=p
			arrangement[cell]=CODE[n.sp]
		else:
			pieces[cell]=p
			ids[cell]=n.t
			arrangement[cell]=str(n.t)
	apply_orbits()
	apply_drill()
	var trace=step_data.trace
	if step_data.paired:
		var key=arrangement[pair.x]+arrangement[pair.y]
		if "d" in key or "o" in key:
			effect=preload("balance_effect.gd").new()
		else:effect=preload("pressure_effect.gd").new()
		effect.setup(self)
		if not "d" in key and not "o" in key:effect.gas.material.set_shader_parameter("restraint",1.)
		effect.combine(pair.x,pair.y,trace)
		delay=effect.ignition-.06
	else:
		first_hit=early*.001
		step_data.slot=source
		var kind=arrangement[source]
		var aim=-1
		var simple=special_count==1 and early==0.
		for e in trace:
			if e.type in ["zap","drill"] and aim<0:aim=e.tr*C+e.tc
			if e.type in ["bore","keg_boom"] or (e.type=="clear" and e.sp=="" and e.t==0):simple=false
		if simple and kind=="o" and aim>=0 and pieces.has(aim):
			sphere=preload("resonance_rings.gd").new()
			effect=sphere
			effect.setup(self)
			effect.begin(source,aim)
			delay=.395
		elif simple and kind!="o" and (kind!="d" or aim>=0):
			solo=ShotBase.new()
			effect=solo
			effect.setup(self)
			effect.begin(source,aim)
			delay=.03
		else:
			effect=preload("play_chain.gd").new()
			effect.setup(self)
			effect.activate(source,trace)
			delay=effect.ignition-.06
	relay.prepare(delay)
	marks_layer=Control.new()
	rect(marks_layer,Rect2(Vector2.ZERO,BOARD),grid)
	shine=soft(Color.WHITE,Color(1.,1.,1.,0.))
	marks_layer.draw.connect(draw_marks)
	sounds=host.audio_plan.plan(self,delay,relay.hits)
	advance(0.)

func draw_marks()->void:
	relay.draw_marks(marks_layer,shine,elapsed)

func advance(dt:float)->bool:
	elapsed+=dt*rate
	effect.seek(minf(effect.end_time,elapsed))
	relay.sample_at(elapsed)
	while cursor<sounds.size() and sounds[cursor][0]<=elapsed:
		var s=sounds[cursor]
		tray.play_sound(s[1],s[2],s[3])
		cursor+=1
	# Shake the effect meshes and their canvas overlays together.
	position=Vector3(grid.position.x,-grid.position.y,0.)/TS
	marks_layer.queue_redraw()
	return elapsed>=effect.end_time
