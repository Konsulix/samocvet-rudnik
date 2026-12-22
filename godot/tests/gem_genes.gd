## A rough stone, its gem without what it kept inside and with it (scripts/astra/gem_inside.gd), side by side (22.12).
## godot --path godot --resolution 585x1266 res://tests/gem_genes.tscn -- save=gg quiet stones=garnet:9,garnet:32 out=<folder>
##   [cut=brilliant] [px=640] [spin=N] [yaw=0.25] [pitch=0.12] [plain] [cards] [genes=horsetail]
## A picture row per stone: rough | gem now | gem with its genes → <out>/<script>_<seed>.png; spin=N: N frames of a full turn of the two
## gems → <out>/<script>_<seed>_spin_000.png…; cards: the real game cards (rough, now, with) → …_card_0/1/2.png;
## plain: only the gem without genes (for the pixel check: this one must never change); genes=… — forced on, whatever the stone grew
extends "res://scripts/main.gd"

func _ready() -> void:
	super._ready()
	await get_tree().create_timer(4.0).timeout   # (the loading screen)
	var folder := String(args.get("out", "user://gem_genes"))
	DirAccess.make_dir_recursive_absolute(folder)
	var px := int(args.get("px", "640"))
	var studio := SpecStudio.make(px)
	add_child(studio.vp)
	for job: String in String(args.stones).split(","):
		var sc := job.get_slice(":", 0)
		var sd := int(job.get_slice(":", 1))
		var st := {id = sd, sid = str(Stones.ASTRA_OF.find_key(sc)), kind = "crystal", gi = 2, traits = [], legend = false,
			g = 300, tier = 1, dl = 1, area = Save.area(), integ = 100, test = true}
		Stones.astra_mark(st)
		Save.d.astra_g = {}
		var raw := SpecimenBuilder.build(Spec.of_stone(st))
		Awards.saw_astra(st, raw)
		if args.has("genes"):
			for k: String in String(args.genes).split(","): Save.d.astra_g[str(sd)][k] = k.capitalize()
		st.value = Stones.price(st, Save.area(), 1)
		print("STONE ", job, " ", Save.d.astra_g[str(sd)])
		# wheel (with lapi_auto=1.0): this stone cut at the real wheel, a picture every 2 s, then its card
		if args.has("wheel"):
			raw.free()
			Save.d.coll.append(st)
			var done := [false]
			(func() -> void:
				await Lapidary.run(st)
				done[0] = true).call()
			var w := 0
			while not done[0] and w < 24:
				await get_tree().create_timer(2.0).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d_wheel_%02d.png" % [folder, sc, sd, w])
				w += 1
			print("WHEEL done ", done[0], " cut ", st.get("cut"), " value ", st.value, " kept ", Stones.gem_inner(st), " spec ", Spec.of_stone(st).get("gem_in"))
			continue
		var gem := cut_of(st, String(args.get("cut", "brilliant")))
		var now := gem.duplicate(true)
		now.erase("astra")   # (gem_inner is asked only for her stones: this is the gem as it was)
		var name := "%s/%s_%d" % [folder, sc, sd]
		var yaw := float(args.get("yaw", "0.25"))
		var pitch := float(args.get("pitch", "0.12"))
		if args.has("plain"):
			raw.free()
			# (the finished gem's glint swings with TIME: held, or no two pictures would match)
			var pg := SpecimenBuilder.build(Spec.of_stone(now))
			var pm := SpecGem.mat_of(pg)
			var held := Shader.new()
			held.code = pm.shader.code.replace("TIME", "1.0")
			pm.shader = held
			(await shot(studio, pg, yaw, pitch)).save_png(name + "_plain.png")
			continue
		# cost: the GPU's time for the gem as it was and with its genes, turn about (medians of 5 rounds × 24 frames)
		if args.has("cost"):
			raw.free()
			var gs: Array[SpecStudio] = []
			for d: Dictionary in [now, gem]:
				var sx := SpecStudio.make(px)
				add_child(sx.vp)
				sx.stage.add_child(SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(d))))
				sx.stage.get_child(-1).rotation = Vector3(pitch, yaw, 0.0)
				RenderingServer.viewport_set_measure_render_time(sx.vp.get_viewport_rid(), true)
				gs.append(sx)
			var ms: Array = [[], []]
			for k in 160:
				for q in 2: gs[q].vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
				if k >= 40:
					for q in 2: ms[q].append(RenderingServer.viewport_get_measured_render_time_gpu(gs[q].vp.get_viewport_rid()))
			for q in 2:
				ms[q].sort()
				gs[q].vp.queue_free()
			print("COST %s %s: %.2f -> %.2f ms, %+.0f%%" % [job, Stones.gem_inner(gem).keys(), ms[0][60], ms[1][60], (ms[1][60] / ms[0][60] - 1.0) * 100.0])
			continue
		var row := Image.create(px * 3, px, false, Image.FORMAT_RGBA8)
		var i := 0
		for r: Node3D in [raw, SpecimenBuilder.build(Spec.of_stone(now)), SpecimenBuilder.build(Spec.of_stone(gem))]:
			row.blit_rect(await shot(studio, r, yaw if i else 0.0, pitch if i else 0.0), Rect2i(0, 0, px, px), Vector2i(px * i, 0))
			i += 1
		row.save_png(name + ".png")
		var n := int(args.get("spin", "0"))
		for side in (2 if n else 0):
			var g := SpecimenBuilder.build(Spec.of_stone([now, gem][side]))
			for k in n:
				var im := await shot(studio, g if k == 0 else null, yaw + TAU * k / n, pitch + 0.16 * sin(TAU * k / n))
				im.save_png("%s_spin%d_%03d.png" % [name, side, k])
		studio.clear()
		if args.has("cards"):
			if args.has("callouts"): Reveal.auto_callouts = args.callouts
			var c := 0
			for s: Dictionary in [st, now, gem]:
				Reveal.new().show_stone(s)
				await get_tree().create_timer(2.6 if args.has("callouts") else 1.0).timeout
				# (face on, as it opens: the card's drift would have shown its side by now; turn=0.5: so far round)
				for sv in get_tree().root.find_children("*", "SpecView", true, false):
					if is_instance_valid(sv.live) and c: sv.live.rotation.y = float(args.get("turn", "0.2"))
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s_card_%d.png" % [name, c])
				Ov.close(false)
				await get_tree().process_frame
				c += 1
	get_tree().quit()

## the stone cut without a slip: every plane where the wheel would leave it in this very rough (Lapidary)
static func cut_of(st: Dictionary, cut: String) -> Dictionary:
	var out := st.duplicate(true)
	var planes: Array = GemCuts.make(cut).planes
	var f := GemCuts.fit(planes, Lapidary.rough_of(String(st.sid), int(st.id)), Lapidary.CENTRE)
	var fs := []
	for p: Vector4 in planes:
		var q := GemCuts.moved(p, f.basis, f.s, Lapidary.CENTRE)
		fs.append([snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001), 1])
	var b: Basis = f.basis
	var c := Stones.gem_colour(st).srgb_to_linear()
	out.merge({cut = cut, cq = 1.0, grade = "S", facets = fs, gem_col = [snappedf(c.r, 0.001), snappedf(c.g, 0.001), snappedf(c.b, 0.001), 0],
		cut_b = [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z], ct = 12.0}, true)
	return out

## root null: the one on the stage, turned further. The seat turns the find; the gem itself lies table to the viewer
func shot(studio: SpecStudio, root: Node3D, yaw: float, pitch: float) -> Image:
	if root:
		studio.clear()
		studio.stage.add_child(SpecStudio.seat(root))
	var p := studio.stage.get_child(-1) as Node3D
	p.rotation = Vector3(pitch, yaw, 0.0)
	for k in 3: await RenderingServer.frame_post_draw
	var im := studio.vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im
