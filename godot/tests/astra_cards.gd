## Real cards of Astra's finds, one window, one picture per card: godot --path godot --resolution 585x1266
## res://tests/astra_cards.tscn -- save=x quiet area=0 cards=garnet:12,fluorite:7 out=<folder> [old] [delay=2]
## (script:seed; `old` — before the anomaly was thinned, Inclusions.thin)
extends "res://scripts/main.gd"

func _ready() -> void:
	super._ready()
	(load("res://scripts/astra/common/inclusions.gd") as GDScript).set("thin", not args.has("old"))
	await get_tree().process_frame
	var folder := String(args.get("out", "user://cards"))
	DirAccess.make_dir_recursive_absolute(folder)
	await get_tree().create_timer(4.0).timeout   # (the loading screen)
	for job: String in String(args.cards).split(","):
		var sc := job.get_slice(":", 0)
		var st := {id = int(job.get_slice(":", 1)), sid = String(Stones.ASTRA_OF.find_key(sc)), kind = "nugget" if sc == "gold" else "crystal", gi = 2, traits = [], legend = false,
			g = 300, tier = 1, dl = 1, area = 0, integ = 100, test = true}
		Stones.astra_mark(st)
		st.value = Stones.price(st, 0, 1)
		Save.d.astra_g = {}
		Reveal.new().show_stone(st)
		await get_tree().create_timer(float(args.get("delay", "2.0"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder.path_join(job.replace(":", "_") + ".png"))
		print("CARD ", job, " value ", st.value, " chips ", Save.d.get("astra_g", {}).get(str(st.id)))
		Ov.close(false)
		await get_tree().process_frame
	get_tree().quit()
