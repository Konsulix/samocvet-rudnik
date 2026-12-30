extends "res://scripts/main.gd"
# Level 5 after rock removal, reconstructed from the screenshot. The old
# prototype mapped ordinary 1s to red and ore-bearing 0s to red as well.
const SCREEN=["-312022-","02434414","03110232","44124031","12014312","10233413","40303440","33142313","-d42303-"]
const IRON=[16,29,34]
const GOLD=[1,43,47,50,61]
func capture_ore(key:String):
	if not args.has("frames"):return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args.frames).path_join(key+".png"))

func _ready():
	var play="save=field_ruby_try" in OS.get_cmdline_user_args()
	if not play and not "save=field_ore_30" in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	await super._ready()
	var occupied=args.has("check_find")
	play=play or occupied
	if not play:await get_tree().create_timer(1.7).timeout
	var lv=screen
	lv.busy=true
	var m=lv.model
	var view=lv.board
	m.rng.seed=1804
	var ore_p=m.ore_p
	m.ore_p={}
	if not play:m.colors=6
	for r in m.R:
		for c in m.C:
			var token=SCREEN[r][c]
			if token=="-":
				if not m.open(r,c):continue
				token="4" if r==0 and c==7 else "2"
			# Only the level 5 reconstruction needs its rocks and mud removed.
			if not play:
				m.ROCK[r][c]=0
				m.MUD[r][c]=0
			if not m.open(r,c):continue
			var g=m.new_gem(-1 if token=="d" else int(token))
			if token=="d":g.sp="drill"
			g.ore="iron" if (8*r+c) in IRON else ("ore" if (8*r+c) in GOLD else "")
			m.G[r][c]=g
	if not play:
		view.rebuild(m)
		await get_tree().create_timer(.25).timeout
		assert(m.find_groups().is_empty())
		for r in [2,3,4]:
			var g=m.G[r][2]
			var mesh=view.minerals.actors[g.id].body
			assert(g.t==(0 if r==4 else 1))
			assert(mesh.material_override.get_shader_parameter("paint")==BoardSprites.gem(g.t))
			assert(mesh.mesh.resource_name=="ruby_iron" if r==4 else mesh.mesh==view.minerals.kit.meshes[1])
		await capture_ore("reconstructed")
		print("ORE_SCREEN_OK")
	# Place the iron ruby one swipe to the right of two real rubies.
	# Never seed the demo move into a reserved cell.
	for pos in [Vector2i(2,2),Vector2i(3,2),Vector2i(4,2),Vector2i(4,3)]:
		assert(m.open(pos.x,pos.y))
	m.G[2][2]=m.new_gem(0)
	m.G[3][2]=m.new_gem(0)
	var ore=m.G[4][2]
	var other=m.G[4][3]
	m.G[4][2]=other
	m.G[4][3]=ore
	view.rebuild(m)
	await get_tree().create_timer(.22).timeout
	assert(m.find_groups().is_empty())
	for r in m.R:
		for c in m.C:
			if not m.open(r,c):assert(m.G[r][c]==null)
	await capture_ore("ruby_move")
	if occupied:
		assert(not m.find.is_empty())
		for cell in m.cells_of(m.find):
			assert(m.G[cell.x][cell.y]==null)
		await verify_find_clip(view,view.nodes[m.G[2][2].id],m.find)
		print("ORE_FIND_OK ",m.find.r,",",m.find.c," ",m.find.w,"x",m.find.h)
	if play and not occupied:
		m.ore_p=ore_p
		lv.busy=false
		print("RUBY_READY")
		return
	var start=m.mined.iron
	var ids=[m.G[2][2].id,m.G[3][2].id,ore.id]
	var action=m.swap(4,3,4,2)
	assert(action and not action.has("undone"))
	await view.animate_swap(ore.id,other.id)
	assert(m.find_groups().size()==1 and m.find_groups()[0].cells==[18,26,34])
	await get_tree().process_frame
	await capture_ore("ruby_line")
	await lv._resolve(action.events,action.swap_cells)
	await lv._flights_done()
	for id in ids:assert(not view.nodes.has(id))
	assert(m.find_groups().is_empty())
	assert(m.mined.iron==start+1)
	await get_tree().create_timer(.92).timeout
	await capture_ore("ruby_after")
	print("ORE_MATCH_OK iron +1")
	if occupied:
		for cell in m.cells_of(m.find):
			assert(m.G[cell.x][cell.y]==null)
		print("FIND_AFTER_CASCADE_OK")
		get_tree().quit()
		return
	# A plain stone, the iron version, and the local version of each cut.
	for r in m.R:
		for c in m.C:
			if not m.open(r,c):continue
			var id=(c+5)%6
			var g=m.new_gem(id)
			g.ore=["","iron","ore"][r%3]
			m.G[r][c]=g
	view.rebuild(m)
	await get_tree().create_timer(.25).timeout
	for i in 6:
		for row in [3,4,5]:
			var g=m.G[row][i+1]
			var mesh=view.minerals.actors[g.id].body
			assert(g.t==i)
			var key=BoardSprites.GEMS[i]+["","_iron","_ore"][row-3]
			if row>3:assert(mesh.mesh.resource_name==key)
			else:assert(mesh.mesh==view.minerals.kit.meshes[i])
			assert(mesh.material_override.get_shader_parameter("paint").resource_path.get_file()==BoardSprites.GEMS[i]+("_ore" if row==5 else "")+".png")
			assert(not view.nodes[g.id].ore_glow)
	await capture_ore("ore_set")
	var original=Save.d.area
	for area in Data.AREAS.size():
		Save.d.area=area
		var data=Data.ore(area)
		var g=m.new_gem(int(data.local))
		g.ore="ore"
		var n=view._spawn_node(g,6,0)
		var stone=view.minerals.spawn_gem(n,g.id)
		assert(stone.mesh.resource_name==BoardSprites.GEMS[g.t]+"_"+data.get("look","ore"))
		stone.queue_free()
		view.remove_node(g.id)
	Save.d.area=original
	print("ORE_PACK_OK areas ",Data.AREAS.size())
	get_tree().quit()

# Probe the rendered clip too. Simulate a falling ruby crossing the find;
# compare against the original pixels and verify the source really moved.
func verify_find_clip(view, moving, find):
	var target=view.cell_center(find.r,find.c)
	var origin=moving.position
	var vp=get_viewport()
	await RenderingServer.frame_post_draw
	var before=vp.get_texture().get_image()
	moving.position=target
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var after=vp.get_texture().get_image()
	moving.position=origin
	var transform=view.get_global_transform_with_canvas()
	var factor=Vector2(before.get_size())/vp.get_visible_rect().size
	var center=Vector2i((transform*target)*factor)
	var start=Vector2i((transform*origin)*factor)
	var changed=0
	var covered=0
	for x in range(-6,7):
		for y in range(-6,7):
			var p=center+Vector2i(x,y)
			var q=start+Vector2i(x,y)
			if absf(before.get_pixelv(p).r-after.get_pixelv(p).r)>.09:covered+=1
			if absf(before.get_pixelv(q).r-after.get_pixelv(q).r)>.09:changed+=1
	assert(changed>40 and covered<6)
	print("FIND_CLIP_OK source changed ",changed," covered ",covered)
	await get_tree().process_frame
