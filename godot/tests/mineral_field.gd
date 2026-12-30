extends "res://scripts/main.gd"
# Run with --fixed-fps 60 tests/mineral_field.tscn -- save=field_lab_28 quiet level=1
const FIELD="010414031234522421512103450231523014401114235402451210133241213120234125"
const CODES={"h":"rh","v":"rv","o":"orb","b":"bomb","d":"drill"}

func capture(key:String,dt:float)->void:
	if not args.has("frames"):return
	await get_tree().create_timer(dt).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args.frames).path_join(key+".png"))

func _ready()->void:
	if not "save=field_lab_28" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	await super._ready()
	await get_tree().create_timer(1.7).timeout
	var lv=screen
	var m=lv.model
	var view=lv.board
	lv.busy=true
	m.colors=6
	for code in ["db","hh","vb","bb","hd","dd","oh","ob","od","oo","h","v","b","d","o","chain","trio","color","rush"]:
		print("TEST_FIELD ",code)
		var pattern=FIELD
		pattern[35]="b" if code in ["chain","trio","rush"] else ("o" if code=="color" else code[0])
		if code.length()==2:pattern[36]=code[1]
		if code in ["chain","trio"]:pattern[36]="o"
		if code=="rush":pattern[0]="o"
		if code=="trio":
			pattern[27]="o"
			pattern[34]="d"
			pattern[43]="v"
		m.rng.seed=23197
		for r in m.R:
			for c in m.C:
				if not m.open(r,c):continue
				var ch=pattern[r*m.C+c]
				var g=m.new_gem(-1 if CODES.has(ch) else int(ch))
				g.sp=CODES.get(ch,"")
				if code=="h" and r==4 and c==5:g.ore="iron"
				m.G[r][c]=g
		view.rebuild(m)
		await get_tree().create_timer(.20).timeout
		if code=="h" and BoardSprites.ore_look_now()=="rendered":
			var ore=m.G[4][5]
			var tex=BoardSprites.gem(ore.t)
			assert(view.minerals.actors[ore.id].body.mesh.resource_name==BoardSprites.GEMS[ore.t]+"_iron")
			assert(view.minerals.actors[ore.id].body.material_override.get_shader_parameter("paint")==tex)
			get_tree().create_timer(.05).timeout.connect(func():
				var shot=view.minerals.shots[0]
				assert(shot.pieces[4*m.C+5].mesh.resource_name==BoardSprites.GEMS[ore.t]+"_iron")
				assert(shot.pieces[4*m.C+5].material_override.get_shader_parameter("paint")==tex))
		var events=[{t=0.,r=4,c=3,kind="fx"}]
		if code.length()==2 or code=="color":
			var first=m.G[4][3]
			var second=m.G[4][4]
			var action=m.swap(4,3,4,4)
			await view.animate_swap(first.id,second.id)
			events=action.events
		if code=="rush":
			Save.tell("swap")
			get_tree().create_timer(.3).timeout.connect(lv._tap_mid.bind(0,0))
		capture(code,{"db":.818,"chain":.84,"trio":.84,"o":.72,"color":.77,"dd":.51,"bb":.54}.get(code,.51))
		await lv._resolve(events,[])
		await lv._flights_done()
		assert(view.minerals.shots.is_empty())
		for r in m.R:
			for c in m.C:
				var g=m.G[r][c]
				if not g:continue
				assert(view.nodes.has(g.id))
				assert(view.nodes[g.id].position.distance_to(view.cell_center(r,c))<.5)
		view.sync()
		await get_tree().process_frame
	print("MINERAL_FIELD_OK")
	get_tree().quit()
