## King and Prince of Astra's skulls (22.12). godot --path godot res://tests/astra_royal.tscn -- save=x
##   forms=,wolf,trex out=<folder> [per=2] [px=300]   pictures (a window): skulls of each crystal form, on the card's angle (first beast "" — a man's)
##   crowns=,wolf out=<folder>                         the two crown forms in each of the nine minerals
##   admin                                              (--headless) what the admin's seeds give; a record from before 22.12 read again, the price kept
##   count [n=100] [from=1]                            (--headless) builds n men's and n beasts' skulls: the shares, names, callouts, prices
extends Node

const Skull := preload("res://scripts/astra/skull.gd")

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	if a.has("forms"): await _forms(a)
	if a.has("count"): _count(a)
	if a.has("admin"): _admin()
	if a.has("crowns"): await _crowns(a)
	get_tree().quit()

## the minerals her skull can grow
static func _on_skulls() -> Array:
	return Stones.ASTRA_OF.keys().filter(func(k: String) -> bool: return AstraSpecies.on_skull(k))

static func stone(sd: int, beast: String, mineral := "") -> Dictionary:
	var sid := mineral if mineral != "" else String(_on_skulls()[sd % _on_skulls().size()])
	var st := {id = sd, sid = sid, kind = "druse", gi = 2, traits = [], legend = false, g = 1200, tier = 1, dl = 1, area = 0, integ = 100, form = "skull", skin = "bone", test = true}
	if beast != "": st.beast = beast
	Stones.astra_mark(st)
	return st

## the built skulls themselves: the badge against what stands on them, the callout's branches, the price without and with it
func _count(a: Dictionary) -> void:
	var n := int(a.get("n", 60))
	var whos: Array = String(a.get("who", ",wolf,trex,alligator,other")).split(",")
	for who: String in whos:
		var got := {king = 0, prince = 0}
		var price := {king = [], prince = [], plain = []}
		var bad: Array = []
		for i in n:
			var sd := int(a.get("from", "1")) + i
			var beast := who
			if who == "other": beast = String(Admin.skull_others()[sd % Admin.skull_others().size()])
			var st := stone(sd, beast)
			var root := SpecimenBuilder.build(Spec.of_stone(st))
			var an: Dictionary = root.get_meta("astra_genes")
			var gr: Dictionary = root.get_meta("grown")
			var parts: Array = []
			for mi: Node in root.find_children("*", "MeshInstance3D", true, false): parts.append(String(mi.name))
			var royal: String = Skull.rank(sd, {beast = beast, mineral = Stones.ASTRA_OF[st.sid]})
			var fk: Array = (root.get_meta("grown_forks", {}) as Dictionary).get(royal, [])
			var is_king := an.has("king")
			var is_prince := an.has("prince")
			if (royal == "king") != is_king or (royal == "prince") != is_prince: bad.append("%d badge" % sd)
			if royal != "" and (fk.size() != (3 if is_king else 2) or not gr.has(royal) or an.has("maw") or gr.has("maw")): bad.append("%d callout" % sd)
			for i1 in fk.size():
				for i2 in i1:
					if (fk[i1][0][0] as Vector3).distance_to(fk[i2][0][0]) < 0.08: bad.append("%d dots together" % sd)
			if royal != "" and (gr.mineral[0][0] as Vector3).distance_to(fk[0][0][0]) < 0.05: bad.append("%d the crown on the mineral's dot" % sd)
			if royal != "" and an.values().size() != gr.size(): bad.append("%d marks" % sd)
			# (a man's teeth of crystal take the place of his own)
			if is_king and who == "" and parts.any(func(x: String) -> bool: return x.begins_with("teeth")): bad.append("%d his own teeth" % sd)
			Save.d.astra_g = {}
			Awards.saw_astra(st, root)
			if (bool(root.get_meta("skull_genes").maw)) != Awards.genes_of(st).has("acc:sk_maw"): bad.append("%d bite down not counted" % sd)
			if royal != "": got[royal] += 1
			price[royal if royal != "" else "plain"].append(Stones.price(st, 0, 1))
			root.free()
		var mean := func(x: Array) -> String: return "-" if x.is_empty() else "%d (%d-%d)" % [x.reduce(func(p: int, q: int) -> int: return p + q) / x.size(), x.min(), x.max()]
		print("ROYAL %s: built %d, King %d (%.1f%%), Prince %d (%.1f%%); price plain %s, Prince %s, King %s; bad %s" % [who if who != "" else "man", n, got.king, 100.0 * got.king / n, got.prince, 100.0 * got.prince / n, mean.call(price.plain), mean.call(price.prince), mean.call(price.king), str(bad)])

func _admin() -> void:
	var bad: Array = []
	var n := 0
	for e: Array in Admin.ASTRA_SP:
		if String(e[0]).get_slice("@", 0) != "skull": continue
		for gene: String in ["king", "prince", "maw"]:
			var seeds := Admin.astra_seeds(String(e[0]), [gene])
			for i in mini(2, seeds.size()):
				Save.d.coll = []
				Admin.astra_add(String(e[0]), "", [seeds[randi() % seeds.size()]])
				var st: Dictionary = Save.d.coll[0]
				var root := SpecimenBuilder.build(Spec.of_stone(st))
				n += 1
				if not (root.get_meta("astra_genes") as Dictionary).has(gene): bad.append([e[0], gene, st.astra_seed, st.sid])
				# (kept before: "Bite down" and no King)
				Save.d.astra_g = {str(int(st.id)): {mineral = "x", maw = "Bite down", _maw = true, _seen = 3}}
				var was := int(st.value)
				var fresh := Awards.saw_astra(st, root)
				var rec: Dictionary = Save.d.astra_g[str(int(st.id))]
				if fresh or not rec.has(gene) or int(st.value) != was or (gene != "maw" and rec.has("maw")): bad.append(["old record", e[0], gene, rec])
				root.free()
	Save.d.coll = []
	Admin.astra_add("skull@wolf", "", [])
	if Save.d.coll.size() != 6: bad.append("+6")
	print("ADMIN skulls %d, bad %s" % [n, str(bad)])

func _crowns(a: Dictionary) -> void:
	var folder := String(a.get("out", "user://royal"))
	DirAccess.make_dir_recursive_absolute(folder)
	var st := SpecStudio.make(int(a.get("px", "220")))
	add_child(st.vp)
	st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	for beast: String in String(a.crowns).split(","):
		for sd: int in [11, 8]:   # (twins, halo)
			for mineral: String in _on_skulls():
				var root := SpecimenBuilder.build(Spec.of_stone(stone(sd, beast, mineral)))
				st.clear()
				st.stage.add_child(SpecStudio.seat(root))
				for i in 3:
					st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
					await RenderingServer.frame_post_draw
				st.vp.get_texture().get_image().save_png(folder.path_join("%s_%d_%s.png" % [beast if beast != "" else "man", sd, mineral]))
	st.clear()

func _forms(a: Dictionary) -> void:
	var folder := String(a.get("out", "user://royal"))
	DirAccess.make_dir_recursive_absolute(folder)
	var st := SpecStudio.make(int(a.get("px", "300")))
	add_child(st.vp)
	st.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await get_tree().process_frame
	for beast: String in String(a.forms).split(","):
		var got := {}
		var sd := int(a.get("from", "1"))
		while sd < 2000:
			sd += 1
			var lay := {}
			Skull._roll(sd, {beast = beast}, lay)
			var k := int(got.get(lay.form, 0))
			if k >= int(a.get("per", "2")): 
				if got.size() == 4 and got.values().min() >= int(a.get("per", "2")): break
				continue
			got[lay.form] = k + 1
			var root := SpecimenBuilder.build(Spec.of_stone(stone(sd, beast)))
			st.clear()
			st.stage.add_child(SpecStudio.seat(root))
			for i in 3:
				st.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			st.vp.get_texture().get_image().save_png(folder.path_join("%s_%s_%d.png" % [beast if beast != "" else "man", lay.form, k]))
			print("FORM ", beast, " ", lay.form, " ", sd)
	st.clear()
