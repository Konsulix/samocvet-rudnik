## Real cards of Astra's finds, one window, one picture per card: godot --path godot --resolution 585x1266
## res://tests/astra_cards.tscn -- save=x quiet area=0 cards=garnet:12,fluorite:7 out=<folder> [old] [delay=2]
## (script:seed[:integ]; `old` — before the anomaly was thinned, Inclusions.thin)
extends "res://scripts/main.gd"

func _ready() -> void:
	super._ready()
	(load("res://scripts/astra/common/inclusions.gd") as GDScript).set("thin", not args.has("old"))
	(load("res://scripts/astra/skull.gd") as GDScript).set("classic", args.has("skull_old"))   # (24.12: every tooth and the jaw)
	await get_tree().process_frame
	if args.has("callouts"): Reveal.auto_callouts = args.callouts
	var folder := String(args.get("out", "user://cards"))
	DirAccess.make_dir_recursive_absolute(folder)
	await get_tree().create_timer(4.0).timeout   # (the loading screen)
	# guests=N [gseed=1]: N guests from the mines behind as the board gives them here (Guests; area=1…), the last a man's skull
	if args.has("guests"):
		seed(int(args.get("gseed", "1")))
		var dl := int(args.get("gdl", "3"))
		for i in int(args.guests):
			var g := MineGuests._settled(MineGuests.pick(Save.area(), 0.25 + dl * 0.35) if i < int(args.guests) - 1 else MineGuests.skull(Save.area(), 1.0), Save.area(), dl)
			g.integ = 100
			var news := MineGuests.news(g)
			Reveal.new().show_stone(g)
			await get_tree().create_timer(float(args.get("delay", "2.0"))).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("guest_%d.png" % i))
			var k := Reveal.kept_entry(g, {id = g.id, sid = g.sid, kind = g.kind, gi = g.gi, traits = g.traits, legend = false, g = g.g, value = g.value, tier = mini(int(g.tier), 3), area = Save.area(), dl = dl})
			print("GUEST ", g.sid, " ", g.get("beast", g.get("form", "")), " from ", g.guest, " news ", news, " value ", g.value, " page ", Stones.atlas_id(g), " same kept ", str(Spec.of_stone(k)) == str(Spec.of_stone(g)), " genes ", (Save.d.astra_g as Dictionary).get(str(int(g.id)), {}).keys(), " table ", MineGuests.genes_at(String(g.astra), int(g.astra_seed)))
			Ov.close(false)
			await get_tree().process_frame
		get_tree().quit()
		return
	for job: String in String(args.cards).split(","):
		var sc := job.get_slice(":", 0)
		var st := {id = int(job.get_slice(":", 1)), sid = str(Stones.ASTRA_OF.find_key(sc)), kind = "nugget" if sc in ["gold", "nativecu"] else "crystal", gi = 2, traits = [], legend = false,
			g = 300, tier = 1, dl = 1, area = Save.area(), integ = 100, test = true}
		# (skull:seed[:beast[:mineral]] — a bone skull as the game finds it; callouts=1: its callouts open; shoot=N: N pictures)
		if sc == "skull":
			st = (load("res://tests/astra_royal.gd") as GDScript).stone(int(job.get_slice(":", 1)), job.get_slice(":", 2) if job.get_slice_count(":") > 2 else "", job.get_slice(":", 3) if job.get_slice_count(":") > 3 else "")
			st.g = int(args.get("g", "700"))
			if job.get_slice_count(":") > 4: st.skin = job.get_slice(":", 4)   # (skull:seed:beast:mineral:skin)
		Stones.astra_mark(st)
		st.value = Stones.price(st, Save.area(), 1)
		# (script:seed:integ — dug out as the board does it; `flat`: its price without its condition, as before 22.12)
		if job.get_slice_count(":") > 2 and sc != "skull": Stones.dug(st, int(job.get_slice(":", 2)))
		if args.has("flat"): st.erase("worth_k")
		Save.d.astra_g = {}
		if args.has("callouts_at"): SpecCallouts.freeze = float(args.callouts_at)
		Reveal.new().show_stone(st)
		await get_tree().create_timer(float(args.get("delay", "2.0"))).timeout
		# (sprout=S: the living druse tapped, the picture S seconds later; 7: all of it out)
		if args.has("sprout"):
			for sv in get_tree().root.find_children("*", "SpecView", true, false): sv._sprout()
			await get_tree().create_timer(float(args.sprout)).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(job.replace(":", "_") + ".png"))
		for k in range(1, int(args.get("shoot", "1"))):
			# (turn=0.4: the stone turned so much more in each; callouts_at=0.4: the first with the callouts half drawn)
			SpecCallouts.freeze = 1.0
			for sv in get_tree().root.find_children("*", "SpecView", true, false):
				if is_instance_valid(sv.live): sv.live.rotation.y += float(args.get("turn", "0"))
			await get_tree().create_timer(0.9).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("%s_%d.png" % [job.replace(":", "_"), k]))
		# (the chips stand over the buttons, whatever the find had before it was built)
		var fl := get_tree().root.find_children("*", "HFlowContainer", true, false).filter(func(x: Control) -> bool: return x.is_visible_in_tree() and x.get_child_count() > 0)
		var sb := get_tree().root.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text.begins_with("Sell"))
		if fl.size() and sb.size() and (fl[-1] as Control).global_position.y > (sb[-1] as Control).global_position.y: print("CHIPS UNDER THE BUTTONS ", job)
		print("CARD ", job, " value ", st.value, " sell ", get_tree().root.find_children("*", "Button", true, false).map(func(x: Button) -> String: return x.text).filter(func(x: String) -> bool: return x.begins_with("Sell")), " chips ", Save.d.get("astra_g", {}).get(str(st.id)))
		Ov.close(false)
		await get_tree().process_frame
	get_tree().quit()
