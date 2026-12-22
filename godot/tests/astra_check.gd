## (22.12) One command for a species of Astra's: does it keep to the genes agreed (docs/astra-gene-matrix.md)?
##   godot --headless --path godot res://tests/astra_check.tscn -- save=x sp=quartz [group=clear|opaque|metal] [n=200] [from=1]
## prints what is wrong (nothing: "CHECK quartz: OK") and the shares; then the sheet "every common gene on this species":
##   godot --path godot --resolution 300x300 res://tests/astra_check.tscn -- save=x sp=quartz sheet out=<file.png>
## A species not in the game yet is taken by its script's name (scripts/astra/<sp>.gd); its group is then to be given.
extends Node
const Scene := preload("res://tests/astra_scene.gd")

const GROUP := {quartz = "clear", smoky = "clear", amethyst2 = "clear", fluorite = "clear", garnet = "clear", calcite = "clear", alexandrite = "clear",
	emerald = "clear", aquamarine = "clear", cuprite = "opaque", malachite = "opaque", azurite = "opaque", chrysocolla = "opaque", gold = "metal", pyrite = "metal", nativecu = "metal"}
## the common genes: key → [the player's name, the module's file it must be made with ("" — none yet: its own is right)]
const COMMON := {irid = ["Rainbow film", "rainbow.gdshaderinc"], anomaly = ["Anomaly", "eclipse.gdshaderinc"], zoned = ["Zoned", "zoned.gdshaderinc"],
	phantom = ["Phantom", "phantom.gdshaderinc"], chlorite = ["Chlorite garden", ""], enhydro = ["Enhydro", "enhydro.gdshaderinc"], iris_veil = ["Iris veil", "iris_veil.gdshaderinc"],
	inkspots = ["Dendrite", "dendrite.gdshaderinc"], rutile = ["Rutile", "rutile.gdshaderinc"], fire_plume = ["Fire plume", ""], druzy = ["Druzy", "druzy.gd"],
	silver = ["Silver", "silver.gd"], coral = ["Coral", "coral.gd"], bubbles = ["Bubbles", "bubbles.gd"], sprout = ["Living druse", "sprout.gd"], tufts = ["Tufts", "tufts.gd"],
	floater = ["Floater", ""], atypical = ["Atypical habit", "atypical.gd"], crust = ["Crystal crust", ""], twin = ["Twin", ""], scepter = ["Scepter", ""],
	living_tide = ["Living tide", ""], keepers_loom = ["Keeper's loom", ""], malachite_mirage = ["Malachite mirage", ""], hidden_horizon = ["Hidden horizon", ""],
	trapiche = ["Trapiche star", ""]}
const INSIDE := ["phantom", "chlorite", "enhydro", "iris_veil", "inkspots", "planet", "anomaly", "rutile", "fire_plume"]
const NEVER := {clear = ["crust", "living_tide"], opaque = INSIDE, metal = INSIDE + ["twin", "scepter"]}
## agreed exceptions: [species, gene]
const ALLOWED := [["chrysocolla", "inkspots"],                         # (it lets light through)
	["nativecu", "twin"]]                                                # (a real spinel twin, seen outside; accepted by the owner at the Copper Mountain review, by 22.12)
const OWN := [["smoky", "rutile"], ["amethyst2", "rutile"], ["alexandrite", "rutile"], ["smoky", "iris_veil"], ["alexandrite", "iris_veil"], ["fluorite", "iris_veil"],
	["alexandrite", "phantom"],                                          # (looks of their own the owner has accepted)
	["nativecu", "zoned"]]                                               # (its own colour zones on the metal; accepted by the owner at the Copper Mountain review, by 22.12)
const GONE := ["limonite"]                                             # (grows, but is no gene)
## one crystal holds one of these; a planet nothing else inside it (so it is in every species accepted)
const ONE := ["rutile", "iris_veil", "inkspots", "fire_plume", "planet"]
const NOT_PLANET := ["phantom", "chlorite", "enhydro", "anomaly", "zoned"]

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var sp := String(a.get("sp", "quartz"))
	if a.has("sheet"): await _sheet(sp, String(a.get("out", "user://check_%s.png" % sp)))
	else: _check(sp, String(a.get("group", GROUP.get(sp, "clear"))), int(a.get("from", 1)), int(a.get("n", 200)))
	get_tree().quit()

func _check(sp: String, group: String, from: int, n: int) -> void:
	var A := load("res://scripts/astra/%s.gd" % sp) as GDScript
	var sid: Variant = Stones.ASTRA_OF.find_key(sp)
	var count := {}
	var seeds := {}
	var names := {}
	var bad := {}    # what is wrong → the seeds
	var slow := 0
	var t0 := Time.get_ticks_msec()
	for sd in range(from, from + n):
		var t := Time.get_ticks_msec()
		var r: Node3D = A.call("build", sd)
		slow = maxi(slow, Time.get_ticks_msec() - t)
		var g: Dictionary = r.get_meta("astra_genes", {})
		var grown: Dictionary = r.get_meta("grown", {})
		var has: Array = []
		for k0 in g:
			var k := String(k0)
			if sid != null and Stones.astra_plain(String(sid), k): continue   # (the game takes these off: Stones.astra_strip)
			if k in GONE: _bad(bad, "%s is no gene" % k, sd)
			has.append(k)
			count[k] = int(count.get(k, 0)) + 1
			seeds.get_or_add(k, []).append(sd)
			names[k] = String(g[k0])
			if (grown.get(k0, []) as Array).is_empty(): _bad(bad, "%s: a badge with no callout" % k, sd)
			if k in (NEVER[group] as Array) and not [sp, k] in ALLOWED: _bad(bad, "%s is not for the group %s" % [k, group], sd)
			if COMMON.has(k) and not String(g[k0]).begins_with(String(COMMON[k][0])): _bad(bad, "%s is named \"%s\", not \"%s\"" % [k, g[k0], COMMON[k][0]], sd)
		if Scene.drawn(r) != has.has("anomaly"): _bad(bad, "anomaly: the scene and the badge differ", sd)
		var one := has.filter(func(k: String) -> bool: return k in ONE)
		if one.size() > 1: _bad(bad, "two in one crystal: " + " + ".join(one), sd)
		if has.has("planet"):
			for k: String in has:
				if k in NOT_PLANET: _bad(bad, "two in one crystal: planet + " + k, sd)
		for m: String in ["mass", "rock_share"]:
			if not r.has_meta(m): _bad(bad, "no meta " + m, sd)
		if sd < from + 6:   # the same seed, the same stone
			var r2: Node3D = A.call("build", sd)
			if str(r2.get_meta("astra_genes")) != str(g) or str(r2.get_meta("mass")) != str(r.get_meta("mass")): _bad(bad, "a second build differs", sd)
			r2.free()
		r.free()
	var share := func(k: String) -> float: return float(count.get(k, 0)) / n
	# (by a sample: wrong only where chance cannot explain it)
	if _low(share.call("anomaly"), n) > 0.05: bad["anomaly %.1f %%, over 5 %%" % (100.0 * float(share.call("anomaly")))] = []
	if n >= 80 and (_low(share.call("atypical"), n) > 0.075 or _high(share.call("atypical"), n) < 0.045): bad["atypical %.1f %%, not about 6 %%" % (100.0 * float(share.call("atypical")))] = []
	if slow > 1500: bad["the slowest build %d ms" % slow] = []
	var files := {}
	_files("res://scripts/astra/%s.gd" % sp, files)
	for k: String in count:
		if COMMON.has(k) and String(COMMON[k][1]) != "" and not [sp, k] in OWN and not files.keys().any(func(f: String) -> bool: return f.ends_with("/common/" + String(COMMON[k][1]))):
			bad["%s is not made with common/%s" % [k, COMMON[k][1]]] = []
	print("CHECK %s (%s), seeds %d–%d, %d s: %s" % [sp, group, from, from + n - 1, (Time.get_ticks_msec() - t0) / 1000, "OK" if bad.is_empty() else "%d WRONG" % bad.size()])
	for b: String in bad: print("  WRONG %s%s" % [b, "" if (bad[b] as Array).is_empty() else " — %d stones, seeds %s" % [bad[b].size(), str((bad[b] as Array).slice(0, 6))]])
	var ks := count.keys()
	ks.sort_custom(func(x: String, y: String) -> bool: return int(count[x]) > int(count[y]))
	print("  common: ", ", ".join(ks.filter(func(k: String) -> bool: return COMMON.has(k) or k == "planet").map(func(k: String) -> String: return "%s %.0f%%" % [k, 100.0 * float(share.call(k))])))
	print("  its own: ", ", ".join(ks.filter(func(k: String) -> bool: return not COMMON.has(k) and k != "planet").map(func(k: String) -> String: return "%s %.0f%%" % [k, 100.0 * float(share.call(k))])))
	print("  slowest build %d ms" % slow)
	var f := FileAccess.open("user://check_%s.json" % sp, FileAccess.WRITE)
	f.store_string(JSON.stringify({seeds = seeds, names = names}))

static func _bad(bad: Dictionary, what: String, sd: int) -> void:
	(bad.get_or_add(what, []) as Array).append(sd)

static func _low(p: float, n: int) -> float: return p - 2.0 * sqrt(p * (1.0 - p) / n)
static func _high(p: float, n: int) -> float: return p + 2.0 * sqrt(maxf(p, 0.01) * (1.0 - p) / n)

## every script and shader the builder is made of
static func _files(path: String, out: Dictionary) -> void:
	if out.has(path) or not FileAccess.file_exists(path): return
	out[path] = true
	if not path.get_extension() in ["gd", "gdshader", "gdshaderinc"]: return
	for m in RegEx.create_from_string("res://[\\w/]+\\.(gd|gdshader|gdshaderinc)\\b").search_all(FileAccess.get_file_as_string(path)): _files(m.get_string(), out)

## the sheet: a stone for each common gene it has (the one with the fewest others), close on where the gene is
func _sheet(sp: String, to: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://check_%s.json" % sp))
	var ks: Array = COMMON.keys().filter(func(k: String) -> bool: return d.seeds.has(k))
	if d.seeds.has("planet"): ks.append("planet")
	const W := 300
	var cols := 6
	var page := SubViewport.new()
	page.size = Vector2i(cols * W, ceili(float(ks.size()) / cols) * (W + 30) + 34)
	page.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(page)
	var bg := ColorRect.new()
	bg.color = Color("#141418")
	bg.size = page.size
	page.add_child(bg)
	_say(page, "%s: every common gene" % sp, Vector2(8, 4), 20)
	var st := SpecStudio.make(W * 2)
	add_child(st.vp)
	var of := {}
	for k: String in d.seeds:
		for sd in d.seeds[k]: of[int(sd)] = int(of.get(int(sd), 0)) + 1
	for i in ks.size():
		var k: String = ks[i]
		var l: Array = d.seeds[k]
		l.sort_custom(func(x: float, y: float) -> bool: return int(of[int(x)]) < int(of[int(y)]))
		var sd := int(l[0])
		var root := SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, astra = sp, astra_seed = sd, integ = 100}))
		st.clear()
		var p := SpecStudio.seat(root)
		st.stage.add_child(p)
		var pin: Array = (root.get_meta("grown", {}) as Dictionary).get(k, [])
		var at := p.transform * root.transform * (pin[0][0] as Vector3) if pin.size() else Vector3.ZERO
		st.cam.fov = 22
		st.cam.look_at_from_position(Vector3(0, 0.3, 6.6), at * 0.6)
		for j in 3: await RenderingServer.frame_post_draw
		var pic := TextureRect.new()
		pic.texture = ImageTexture.create_from_image(st.vp.get_texture().get_image())
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.position = Vector2(i % cols * W, i / cols * (W + 30) + 60)
		pic.size = Vector2(W - 6, W - 6)
		page.add_child(pic)
		_say(page, "%s · %d" % [(root.get_meta("astra_genes") as Dictionary).get(k, d.names[k]), sd], pic.position + Vector2(6, -25), 15)
	for j in 3: await RenderingServer.frame_post_draw
	page.get_texture().get_image().save_png(to)
	print("SHEET ", to)

func _say(page: Node, t: String, at: Vector2, px: int) -> void:
	var l := Label.new()
	l.text = t
	l.position = at
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color("#f0dcaa"))
	page.add_child(l)
