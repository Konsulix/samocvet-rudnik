extends Node
## The app: switches between screens (home, level, museum) and owns the HDR glow pass.
## Command-line extras after `--` for testing:  level=5  depth=2  shot=user://shot.png  after=3.5  autoplay=6

var screen: Node
var args := {}

## the game is closing (the level, a child, has already left the tree): free what outlives levels (Level.release_pool)
func _taps(spec: String, gap: float) -> void:
	for pt in spec.split(";"):
		await get_tree().create_timer(gap).timeout
		# (`x,y@S`: the finger held S s before it lets go — a press that straddles something coming up)
		if ">" in pt:
			await _finger_drag(pt)
			continue
		var hold := float(pt.get_slice("@", 1)) if "@" in pt else 0.0
		var xy: PackedStringArray = pt.get_slice("@", 0).split(",")
		for down in [true, false]:
			if not down and hold > 0.0: await get_tree().create_timer(hold).timeout
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = down
			ev.position = Vector2(float(xy[0]), float(xy[1]))
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await get_tree().process_frame

## `x,y>x2,y2[~S]`: a finger put down, dragged over ~0.3 s (or S s) and lifted — as touch events, like the phone
## sends them (the mouse is emulated from them by the engine)
func _finger_drag(pt: String) -> void:
	var secs := float(pt.get_slice("~", 1)) if pt.contains("~") else 0.0
	pt = pt.get_slice("~", 0)
	var a: PackedStringArray = pt.get_slice(">", 0).split(",")
	var b: PackedStringArray = pt.get_slice(">", 1).split(",")
	var p0 := Vector2(float(a[0]), float(a[1]))
	var p1 := Vector2(float(b[0]), float(b[1]))
	var t := InputEventScreenTouch.new()
	t.position = p0
	t.pressed = true
	Input.parse_input_event(t)
	await get_tree().process_frame
	var n := 18
	var last := p0
	for i in range(1, n + 1):
		var p := p0.lerp(p1, float(i) / n)
		var d := InputEventScreenDrag.new()
		d.position = p
		d.relative = p - last
		last = p
		Input.parse_input_event(d)
		if secs > 0.0: await get_tree().create_timer(secs / n).timeout
		else: await get_tree().process_frame
	var u := InputEventScreenTouch.new()
	u.position = p1
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().process_frame
	print("DRAG done: card open=%s" % Ov.is_open())

func _exit_tree() -> void:
	if args.has("diag"): print(Diag.text())
	Level.release_pool()
	MineView.release()
	Atlas.release()
	BoardMech.release()
	FxLayer.release()
	Keep.release()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("slow"): Diag.slow_ms = int(args.slow)
	if args.has("winsize"):
		# a test key (-- winsize=1320x2868): the window that size even past the screen (the OS caps it at start) - App Store
		# screenshots at the store's own size, not a small window scaled up
		var wh := String(args.winsize).split("x")
		get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	if args.has("bake_skulls"):
		# the skull bodies (human and beasts) shaded once and stored as .res: the phone skips the json and the smoothing
		print("baked %d skull bodies" % SpecSkull.bake())
		get_tree().quit()
		return
	if args.has("bake_shaders"):
		# the shaders written as text, as files for the export's shader baker (ShaderFiles); the iOS build runs this
		print("baked %d shaders into %s" % [ShaderFiles.bake(), ShaderFiles.DIR])
		get_tree().quit()
		return
	# the 2D glow pass: off, it showed nothing (no HDR 2D, so nothing passes its threshold) and cost a full-screen
	# blur every frame; `glow` turns it back on to compare
	if args.has("glow"): _setup_glow()
	if args.has("nomusic"): Sfx.no_music = true
	if args.has("uv"): Spec.force_uv = float(args.uv)
	# the tutorial: `tut` shows it from the start; test runs (shots, autoplay, sims) go without it
	# (`tut=swap,goals` starts as if those tips were already shown, to see the next ones; `quiet` - none, for recordings)
	if args.has("jump_point"):
		# the admin's point to come back to: `-- save=x jump_point=save|load` (then quits)
		if args.jump_point == "save": Jump.save_point()
		else: print("JUMP point loaded: ", Jump.load_point())
		print("JUMP point: area %d, level %d, inventory %d" % [Save.area(), int(Save.d.level), (Save.d.coll as Array).size()])
		get_tree().quit()
		return
	if args.has("first_legend"):
		# (26.11) the first sure legendary: `-- first_legend=N [area=A]` rolls it N times, prints what came (Stones.first_legend)
		var fa := int(args.get("area", "0"))
		var seen := {}
		for i in int(args.first_legend):
			var fd := i % 6
			var fs := Stones.first_legend(Stones.roll(Save.next_uid(), fa, 0.2 + fd * 0.35, fd, true), fa, 0.2 + fd * 0.35, fd)
			var key := "%s %s %s" % [fs.sid, fs.get("form", fs.kind), fs.get("fx", "-")]
			seen[key] = int(seen.get(key, 0)) + 1
		for k in seen: print("FIRSTLEG ", k, " x", seen[k])
		get_tree().quit()
		return
	if args.has("jump_wins"):
		# (26.11) the admin's «24 wins»: `-- save=j jump_wins=24` — Old Adit to that many wins, the next find the sure legendary
		var lw := Jump.career(1, int(args.get("jseed", "1")), int(args.jump_wins))
		Save.d.leg_any = false
		Save.d.leg_lv = Stones.LEGEND_FIRST - 1
		Save.persist()
		print("JUMPW levels %d, wins %d, level %d, leg_lv %d, due %s" % [int(lw.levels), int(lw.wins), int(Save.d.level), int(Save.d.leg_lv), str(Save.legend_due())])
		if args.has("jump_quit"):
			get_tree().quit()
			return
	if args.has("jump"):
		# (22.11) the admin's "Start at a mine" from the command line: `-- save=j jump=3 [jseed=1] [screen=home]`
		var lg := Jump.career(int(args.jump), int(args.get("jseed", "1")))
		print("JUMP ", JSON.stringify({levels = lg.levels, wins = lg.wins, kept = lg.kept, sold = lg.sold, ms = lg.ms, mines = lg.mines, claimed = lg.claimed}))
		print("JUMP state: area %d, level %d, coins %d, iron %d, ore %d, inventory %d, atlas %d, genes %d, awards %d" % [Save.area(), int(Save.d.level), int(Save.d.coins), int(Save.d.fe), int(Save.d.ore), (Save.d.coll as Array).size(), Save.d.atlas.size(), (Save.d.genes as Array).size(), (Save.d.aw_got as Array).size()])
		if args.has("jump_quit"):
			get_tree().quit()
			return
	if args.has("tut"): Save.d.tut = [] if args.tut == "1" else Array(String(args.tut).split(","))
	elif args.has("shot") or args.has("quiet") or args.has("autoplay") or args.keys().any(func(k): return String(k).begins_with("sim")):
		Coach.off = true
	if args.has("boot_seed"): Boot.seed_v = int(args.boot_seed)
	if args.has("notch"):
		var ins: PackedStringArray = String(args.notch).split(",")
		UI.fake_insets = Vector2(float(ins[0]), float(ins[1]) if ins.size() > 1 else 0.0)
	if args.has("rock"): BoardKit.force_rock = args.rock
	if args.has("gems"): BoardSprites.gem_style = "" if args.gems == "classic" else args.gems
	if args.has("ore_look"): BoardSprites.ore_look = args.ore_look
	if args.has("locks"): BoardSprites.lock_style = args.locks
	if args.has("zones"): BoardSprites.zone_style = args.zones
	if args.has("area"): Save.d.area = int(args.area)
	if args.has("rich"): Save.d.lrich = true
	if args.has("streak"): Save.d.streak = int(args.streak)
	if args.has("lseed"): Save.d.lseed = int(args.lseed)
	# feat=cart,dark: a generated level with exactly these works (LevelGen.FEATURES)
	if args.has("feat"): LevelGen.force_feats = Array(String(args.feat).split(","))
	if args.has("rough"):   # testing: the award's set of stones as won (and put on: `rough=on`)
		if not (Save.d.unlocks as Array).has(BoardSprites.PRIZE_UNLOCK): Save.d.unlocks.append(BoardSprites.PRIZE_UNLOCK)
		if String(args.rough) == "on": Save.d.gem_style = BoardSprites.PRIZE_GEMS
		Save.looks_to_board()
	if args.has("shape"): LevelGen.force_shape = String(args.shape)   # the board's shape (LevelGen.SHAPES): `shape=ell`
	if args.has("fe"): Save.d.fe = int(args.fe)
	if args.has("au"): Save.d.ore = int(args.au)
	if args.has("built"):
		Save.d.built[Save.area()] = Array(args.built.split(","))
		Save.d.depth[Save.area()] = int(args.get("open", "1"))
	if args.has("beaten"): Save.d.boss_won[Save.area()] = true   # the mine's boss beaten (its flags fly)
	if args.has("tiers"):   # tiers=3,2,1: how often each mine's boss is beaten (the Mines tab's sky)
		var ts: PackedStringArray = String(args.tiers).split(",")
		while (Save.d.boss_tier as Array).size() < ts.size(): Save.d.boss_tier.append(0)
		for i in ts.size():
			Save.d.boss_tier[i] = int(ts[i])
			Save.d.boss_won[i] = int(ts[i]) > 0
	if args.has("deep"): Save.d.depth[Save.area()] = int(args.deep)       # deep=N: dug to the mine's depth N (0 - the first), whatever the screen
	if args.has("tilt"): KitLantern.test_tilt = float(args.tilt)
	if args.has("sky_zoom"): MinesSky.test_zoom = float(args.sky_zoom)
	if args.has("sky_at"): MinesSky.test_look = Array(String(args.sky_at).split(","))   # sky_at=lon,lat: where the sky is turned to
	if args.has("frame"):   # frame=<id>: that portrait frame worn (its boss counted as beaten)
		for e: Dictionary in Profile.FRAMES:
			if String(e.id) == String(args.frame) and e.has("area"): Save.d.boss_won[int(e.area)] = true
		Profile._prof().frame = String(args.frame)
	if args.has("wins"):   # wins per depth, e.g. wins=3,2,0 (the drawn mine fills a depth with people after two)
		var ws: PackedStringArray = String(args.wins).split(",")
		for i in ws.size():
			while Save.d.dwins.size() <= i: Save.d.dwins.append(0)   # a new save is sized for the first mine
			Save.d.dwins[i] = int(ws[i])
	if args.has("steps"):  # job steps paid, e.g. steps=camp:2,chamber:1
		for kv in String(args.steps).split(","):
			var p: PackedStringArray = kv.split(":")
			Save.d.jstep["%d:%s" % [Save.area(), p[0]]] = int(p[1])
	if args.has("scroll"): Home.start_scroll = float(args.scroll)
	if args.has("rise"): Home.rise = true
	if args.has("dive"): Home.dive = float(args.dive)
	if args.has("card_h"): Reveal.info_h = float(args.card_h)
	if args.has("fly_big"): SpecButterfly.fly_big = float(args.fly_big)
	if args.has("fly_in"):
		var q := String(args.fly_in).split(",")
		SpecButterfly.fly_in = Vector3(float(q[0]), float(q[1]), float(q[2]))
	if args.has("chips"): Reveal.chips_max = int(args.chips)
	if args.has("gulp_test"): Reveal.gulp_test = true
	# (the lightning's leap out of a find into its card, CardBolt: the first S s after the stone is built, then every 3 s)
	if args.has("card_bolt"): CardBolt.test_at = float(args.card_bolt)
	# (the frost bloom's card, CardFrost: frost_period=S — its cycle S s long, starting at once)
	if args.has("frost_period"): CardFrost.test_period = float(args.frost_period)
	if args.has("frost_at"): CardFrost.test_at = float(args.frost_at)
	if args.has("summer_at"): CardFlies.test_summer = float(args.summer_at)
	if args.has("lava_every"): CardLava.test_every = float(args.lava_every)
	if args.has("kin_every"): CardKintsugi.test_every = float(args.kin_every)
	if args.has("kin_flip"): CardKintsugi.test_flip = float(args.kin_flip)
	if args.has("kin_back"): CardKintsugi.test_back = String(args.kin_back)
	if args.has("kin_mend"): CardKintsugi.test_mend = true
	if args.has("flies_every"): CardFlies.test_every = float(args.flies_every)
	if args.has("aurora_pal"): SpecPolar.test_pal = int(args.aurora_pal)
	if args.has("lev_tap"): CardLevitate.test_tap = float(args.lev_tap)
	if args.has("bloom_tap"): CardBloom.test_tap = float(args.bloom_tap)   # (a tap S s after the card; bloom_taps=N: N taps)
	if args.has("bloom_taps"): CardBloom.test_taps = int(args.bloom_taps)
	if args.has("bloom_push"): CardBloom.test_push = true
	if args.has("flies_spot"): CardFlies.test_spot = int(args.flies_spot)
	# (the hunt's ribbon in a state, for pictures: hunt=N fights won, +g the geode opened, +x just lost — hunt=3, hunt=4g, hunt=4gx)
	if args.has("hunt_step"):
		HuntRibbon.step = true
		HuntRibbon.test = {won = 0, geode = false, lost = false}
	if args.has("hunt"):
		var hv := String(args.hunt)
		HuntRibbon.test = {won = int(hv), geode = "g" in hv, lost = "x" in hv}
	if args.has("story_auto"): StoryScene.auto = true   # the home screen as after the prologue: up from the bottom to the guide
	if args.has("mine_event"):
		if args.mine_event == "maiden": MineView.force_maiden = true    # (comes with the next event, ~10-16 s)
		else: MineView.force_event = args.mine_event
	if args.has("mine_result"):   # mine_result=win|lose[,depth[,ore[,iron]]]: the home screen plays the level's reaction
		var r: PackedStringArray = String(args.mine_result).split(",")
		MineView.last_result = {area = Save.area(), won = r[0] == "win", k = int(r[1]) if r.size() > 1 else 0,
			ore = int(r[2]) if r.size() > 2 else 9, iron = int(r[3]) if r.size() > 3 else 8}
	if args.has("fill"):
		# test data: a museum full of stones, a few of them cut, and one jewel
		Save.d.coll = []
		for i in int(args.fill):
			var st := Stones.roll(5000 + i, i % 3, 0.6 + (i % 5) * 0.3, i % 3)
			if i % 4 == 0: st.cut = ["cab", "facet", "master"][i % 3]
			st.area = Save.area()
			st.dl = i % Data.depths(Save.area()).size()   # spread over the mine's depths: its pedestals show the best of each
			Save.d.coll.append(st)
			if args.has("favs") and i % int(args.favs) == 1: st.fav = true   # (favs=N: every N-th a favourite)
			if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
		Save.d.atlas = {}
		for st in Save.d.coll: Save.note_find(st, int(st.area), int(st.dl))
		Save.d.jewels = [{id = 77, rid = "crown", cols = ["#e0115f", "#0f52ba", "#50c878", "#e8f4ff", "#ffd700"], names = ["ruby", "sapphire"], value = 9000}]
		Save.d.coins = 5000
	if args.has("seal"):
		# test data: every kind of the current mine in the atlas — its page "sealed" (`-- save=x area=N seal screen=atlas`)
		var sa := Save.area()
		var want: Array = Data.AREAS[sa].pool.keys()
		var last := Data.depths(sa).size() - 1
		var s := 7000
		while want.size() and s < 27000:
			var dl := s % (last + 1)
			var st := Stones.roll(s, sa, 4.0, dl)
			s += 1
			if st.sid in want:
				want.erase(st.sid)
				st.area = sa
				st.dl = dl
				Save.note_find(st, sa, dl)
	if args.has("fossils"):
		# test data: ammonites in the collection (they are in no mine's pool yet): `-- screen=museum fossils=8`;
		# the ones a previous run left in the save are replaced, not added to
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return c.get("sid", "") != "ammonite")
		var seed_h := 30000
		for i in int(args.fossils):
			var sd := 9100 + i
			var tr := ["irid"] if i % 3 == 0 else []
			# every fourth a heteromorph (they are rare: look for a seed that grows one)
			if i % 4 == 3:
				while String(SpecFossil.genes(seed_h, "ammonite", tr).hetero) == "": seed_h += 1
				sd = seed_h
				seed_h += 1
			var st := Stones.roll(sd, 0, 1.2, 2)
			st.sid = "ammonite"
			st.kind = "fossil"
			st.traits = tr
			if i == 5: st.legend = true
			st.tier = Stones.tier_of(st.sid, int(st.gi), bool(st.legend))
			st.area = 0
			st.dl = i % 6
			Save.d.coll.append(st)
		if not "ammonite" in Save.d.seen: Save.d.seen.append("ammonite")
	if args.has("newfinds"):
		# test data: every kind of petrified wood, fulgurite, flower in quartz and amber (in no mine's pool yet):
		# `-- screen=museum newfinds`; a seed is looked up for each kind, old ones from a previous run are replaced
		var sids := ["petrified_wood", "fulgurite", "flower_quartz", "amber"]
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("sid", "") in sids)
		var want := [
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "slice" and float(g.opal) < 0.2],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "slice" and float(g.opal) >= 0.5],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "slice" and String(g.heart) != ""],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "log"],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "twig"],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "driftwood" and g.core == "opal"],
			["petrified_wood", func(g: Dictionary) -> bool: return g.show == "driftwood" and g.core == "crystal"],
			["fulgurite", func(g: Dictionary) -> bool: return int(g.glass) == 0],
			["fulgurite", func(g: Dictionary) -> bool: return int(g.glass) != 0]]
		for b in SpecFlower.SPRIGS.flower:
			want.append(["flower_quartz", func(g: Dictionary) -> bool: return g.sprig == b[0]])
		for c in ["wasp", "spider", "beetle", "cicada", "dragonfly", "moth", "mantis", "other"]:
			want.append(["amber", func(g: Dictionary) -> bool: return g.content == "insect" and g.insect == c])
		for c in ["flower", "fern"]:
			for e: Array in SpecFlower.SPRIGS[c]:
				want.append(["amber", func(g: Dictionary) -> bool: return g.get("sprig", "") == e[0]])
		var sd := 40000
		for i in want.size():
			var sid: String = want[i][0]
			var ok: Callable = want[i][1]
			while not ok.call(SpecFossil.genes(sd, sid, [])): sd += 1
			var st := Stones.roll(sd, 0, 1.2, 2)
			sd += 1
			st.sid = sid
			st.kind = "fossil"
			st.traits = []
			st.legend = false
			st.tier = Stones.tier_of(st.sid, int(st.gi), bool(st.get("legend", false)))
			st.area = 0
			st.dl = i % 6
			Save.d.coll.append(st)
			if not sid in Save.d.seen: Save.d.seen.append(sid)
	# (tests: the swallowed find given back as it was)
	if args.has("ungulp"):
		for st: Dictionary in Save.d.coll: st.erase("gulp")
	if args.has("seafloor"):
		# test data: a sea find on its slab for each swimmer and each small fish of the living sea floor (SpecReef), ammonites and trilobites
		# in turn: `-- save=<name> screen=stones seafloor`; old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("seafloor", false))
		var sd := 90000
		var i := 0
		for sw: String in SpecReef.group("swim") + SpecReef.group("fish"):
			var sid := "ammonite" if i % 2 == 0 else "trilobite"
			var st := {}
			while true:
				st = Stones.roll(sd, 2, 1.2, 2)
				st.sid = sid
				st.kind = "fossil"
				st.traits = []
				st.legend = false
				sd += 1
				var fg := SpecFossil.genes(int(st.id), sid, [])
				var rf: Dictionary = fg.get("reef", {})
				if fg.get("show", "") == "matrix" and (String(rf.get("swim", "")) == sw or String(rf.get("fish", "")) == sw): break
			st.tier = Stones.tier_of(st.sid, int(st.gi), false)
			st.area = 2
			st.dl = i % 6
			st.seafloor = true
			# (its card by itself: reveal=<id> sid=<sid> kind=fossil gi=<gi>)
			print("SEAFLOOR %s: reveal=%d sid=%s kind=fossil gi=%d" % [sw, int(st.id), sid, int(st.gi)])
			Save.d.coll.append(st)
			Save.note_find(st, 2, int(st.dl))
			i += 1
		Save.persist()
	if args.has("trilobites"):
		# test data: a trilobite of every kind and rarity in the collection: `-- screen=stones trilobites`;
		# a seed is looked up for each, old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return c.get("sid", "") != "trilobite")
		var want := []
		for gn in ["elrathia", "phacops", "asaphus", "dicranurus", "walliserops", "isotelus"]:
			want.append(func(g: Dictionary) -> bool: return g.genus == gn and int(g.oysters) == 0)
		want.append(func(g: Dictionary) -> bool: return g.show == "enrolled")
		want.append(func(g: Dictionary) -> bool: return g.show == "nodule")
		want.append(func(g: Dictionary) -> bool: return g.show == "mass")
		want.append(func(g: Dictionary) -> bool: return int(g.pal) == 6)
		want.append(func(g: Dictionary) -> bool: return int(g.pal) == 4 and g.show == "matrix")
		for n in [1, 2, 3]:
			want.append(func(g: Dictionary) -> bool: return int(g.oysters) == n)
		want.append(func(g: Dictionary) -> bool: return g.moult)
		want.append(func(g: Dictionary) -> bool: return g.bite)
		var sd := 70000
		var fxs := ["awaken"]
		for i in want.size() + fxs.size():
			var legend := i >= want.size()
			var st := {}
			while true:
				st = Stones.roll(sd, 2, 1.2, 2)
				st.sid = "trilobite"
				st.kind = "fossil"
				st.traits = []
				st.legend = legend
				sd += 1
				if legend:
					# the legendary ones: a seed for each living effect a trilobite can have
					if SpecGenome.of(Spec.of_stone(st)).fx == fxs[i - want.size()]: break
				elif (want[i] as Callable).call(SpecFossil.genes(int(st.id), "trilobite", [])): break
			st.tier = Stones.tier_of(st.sid, int(st.gi), legend)
			st.area = 2
			st.dl = i % 6
			Save.d.coll.append(st)
		if not "trilobite" in Save.d.seen: Save.d.seen.append("trilobite")
		# kept in the save, so a later run without the key still has them (and the atlas knows them)
		for st: Dictionary in Save.d.coll:
			if st.get("sid", "") == "trilobite": Save.note_find(st, 2, int(st.dl))
		Save.persist()
	if args.has("skulls"):
		# test data: skulls (SpecSkull, docs/skulls.md) with their genes mixed, `-- save=skulls screen=stones skulls[=N]`;
		# marked test, old ones from a previous run are replaced. Every few is pinned to show one gene clearly.
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return c.get("form", "") != "skull")
		var sps := ["amethyst", "venom", "morion", "cinnabar", "celestine", "smoky", "quartz", "fluorite"]
		var pins := [{}, {show = "rock"}, {moss = "cap", trees = 3}, {flies = 3}, {eyes = "both", crown = false}, {fangs = "all"},
			{milk = "wax", tone = "grave"}, {dmg = "broken"}, {show = "rock", rock_kind = "boulder"}, {tone = "ash"},
			{milk = "frost"}, {moss = "patches", flies = 2}, {show = "rock", rock_kind = "perched"}, {lie = "side", show = "rock"},
			{fangs = "some", eyes = "one"}, {}, {flies = 2, fly_kind = "bluebottle"}, {moss = "cap", show = "rock"}, {}, {flies = 3, fly_kind = "peacock"},
			{skin = "glass"}, {skin = "gold", crown = false, eyes = "none"}, {skin = "kintsugi", crown = false, eyes = "none"},
			{skin = "gilt", tone = "ash"}, {skin = "silver", crown = false, eyes = "both"}, {skin = "copper", show = "rock"}, {skin = "nacre"}, {skin = "nacre", flies = 2}, {moss = "cap", trees = 3, stream = true, tone = "ash", crown = false, eyes = "none"},
			{roots = true, crown = false, eyes = "none", moss = "none"}, {bloom = true, bloom_pal = 0, crown = true, moss = "none"}, {bloom = true, bloom_pal = 1, crown = true},
			{moss = "cap", trees = 3, tree_kind = "blossom"}, {moss = "cap", trees = 2, tree_kind = "autumn", show = "rock"}, {roots = true, tree_kind = "leaves", show = "rock", rock_kind = "slab"}]
		# skulls=water: only skulls with a stream from the eye (bone, nacre, gilt; on a rock, with moss, plain)
		if String(args.skulls) == "water":
			pins = [{}, {show = "rock"}, {moss = "cap"}, {skin = "nacre"}, {skin = "gilt"}, {crown = false, eyes = "none"},
				{show = "rock", rock_kind = "boulder"}, {lie = "side", show = "rock"}, {moss = "patches", trees = 2}, {tone = "ash", crown = false}]
			for k in pins.size():
				pins[k].stream = true
				pins[k].wine = k % 3 == 1   # (every third a scarlet spring)
		# skulls=new: the stone bones, the dressings and the skull's own legends (one each, bare enough to see them)
		if String(args.skulls) == "new":
			var nb := {moss = "none", trees = 0, flies = 0, stream = false, roots = false, pile = 0, coins = false, diadem = false, lantern = false, show = "loose"}
			pins = [{skin = "agate"}, {skin = "opal"}, {skin = "pyrite"}, {skin = "geode"}, {skin = "bone", coins = true},
				{skin = "bone", diadem = true, eyes = "both"}, 
				{skin = "bone", legend = true, fx = "yaga"}, {skin = "bone", legend = true, fx = "candle"}, {skin = "bone", legend = true, fx = "watching"},
				{skin = "bone", legend = true, fx = "deathless"}, {skin = "bone", legend = true, fx = "flutter"}, {skin = "bone", legend = true, fx = "fireflies"}]
			for k in pins.size():
				var pn: Dictionary = nb.duplicate()
				pn.merge(pins[k], true)
				pins[k] = pn
		# skulls=metal: cast in gold, copper and silver, two of each (one on a rock)
		if String(args.skulls) == "metal":
			pins = [{skin = "gold"}, {skin = "copper"}, {skin = "silver"}, {skin = "gold", show = "rock"}, {skin = "copper", show = "rock"}, {skin = "silver", show = "rock"}]
		# skulls=beasts: an animal's skull of every kind (SpecSkull.BEASTS), their genes as they fall
		if String(args.skulls) == "beasts":
			pins = []
			var skins := ["bone", "lapis", "bone", "feathers", "sugar", "bone", "rhodo", "gilt", "bone", "kintsugi", "nacre", "bone", "gold", "agate", "bone", "opal"]
			for k in SpecSkull.BEASTS.size(): pins.append({beast = SpecSkull.BEASTS[k], skin = skins[k % skins.size()]})
			# (the open-mouthed and the jawed ones with a druse in the maw)
			for pn: Dictionary in pins:
				if pn.beast in ["wolf", "alligator", "trex"]: pn.maw = true
		# skulls=feathers: feathered beasts, every bird's coat twice (magpie, starling, pheasant, peacock, owl)
		if String(args.skulls) == "feathers":
			pins = []
			var who := ["raven", "fox", "mouflon", "wolf", "hornbill", "deer", "lion", "spoonbill", "ram", "horse"]
			for k in who.size(): pins.append({beast = who[k], skin = "feathers", feather_pal = k % 5})
		# skulls=flies: a skull for every kind of butterfly, three on each
		if String(args.skulls) == "flies":
			pins = []
			for fk: String in SpecButterfly.KINDS: pins.append({flies = 3, fly_kind = fk, fly_mode = 0})
		# skulls=flock: the legend "butterfly cloud" — seven of a kind resting on the skull, all up at once, round it and
		# down again — one skull for each of a few kinds (no bouquet: they would sit hidden under the flowers)
		if String(args.skulls) == "flock":
			pins = []
			for fk: String in ["peacock", "monarch", "bluebottle", "apollo", "bluetiger", "swallowtail"]:
				pins.append({legend = true, fx = "flutter", fly_kind = fk, bloom = false, moss = "none", trees = 0})
		# skulls=fireflies: the legend "firefly swarm" on a few skulls (a man's and beasts')
		if String(args.skulls) == "fireflies":
			pins = [{legend = true, fx = "fireflies", bloom = false}, {legend = true, fx = "fireflies", beast = "fox"},
				{legend = true, fx = "fireflies", beast = "deer"}, {legend = true, fx = "fireflies", skin = "nacre"}]
		# skulls=monarchs: skulls with monarch butterflies (an animated model, SpecButterfly.MODELS), some sitting, some flying
		if String(args.skulls) == "monarchs":
			pins = []
			for b: String in ["", "fox", "wolf", "deer", "", "horse"]:
				var pn := {flies = 3, fly_kind = "monarch", fly_mode = 0}
				if b != "": pn.beast = b
				pins.append(pn)
		# skulls=legends: an animal's skull with each of its own legends (SpecBeastFx), and the ghost of several
		if String(args.skulls) == "legends":
			pins = []
			for pr: Array in [["deer", "blossom"], ["ram", "starry"], ["longhorn", "thunder"], ["fox", "foxfire"], ["wolf", "wolfmoon"],
				["bear", "breath"], ["raven", "phoenix"], ["raven", "raveneye"], ["trex", "lavaborn"], ["triceratops", "amberdrop"],
				["horse", "ghost"], ["fox", "ghost"], ["longhorn", "ghost"], ["trex", "ghost"]]:
				pins.append({beast = pr[0], legend = true, fx = pr[1]})
		var n := int(args.skulls) if String(args.skulls).is_valid_int() and int(args.skulls) > 1 else pins.size()
		for i in n:
			var st := Stones.roll(90000 + i * 13, 0, 1.2, i % 6)
			st.sid = sps[i % sps.size()]
			st.kind = "druse"
			st.traits = []
			st.legend = false
			st.form = "skull"
			st.test = true
			st.merge(pins[i % pins.size()], true)
			st.tier = Stones.tier_of(st.sid, int(st.gi), bool(st.get("legend", false)))
			st.area = 0
			st.dl = i % 6
			Save.d.coll.append(st)
		Save.persist()
	if args.has("shrooms"):
		# test data: a find with every kind of mushroom and every look of it (SpecFungi.KINDS; the honey fungus on its
		# driftwood): `-- save=shrooms screen=stones shrooms`; marked test, old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("shrooms", false))
		# (a lone crystal or a small pile on open rock: the mushrooms have room and are plain to see)
		var hosts := ["garnet", "quartz", "fluorite", "calcite", "amethyst"]
		var sd := 120000
		var made := 0
		for kind in SpecFungi.KINDS.size():
			for look in (SpecFungi.KINDS[kind].looks as Array).size():
				var st := {}
				while true:
					st = Stones.roll(sd, 0, 1.2, 2)
					sd += 1
					st.traits = []
					st.legend = false
					if kind == 4:
						st.sid = "petrified_wood"
						st.kind = "fossil"
						var wg := SpecFossil.genes(int(st.id), "petrified_wood", [])
						if String(wg.show) == "driftwood" and bool(wg.fungi): break
						continue
					st.sid = hosts[sd % hosts.size()]   # (a host that never grows them alone would hang the search)
					st.kind = "crystal"
					st.shroom = kind
					if SpecFungi.find_look(int(st.id), kind) != look: continue
					var gn := SpecGenome.of(Spec.of_stone(st))
					if "mushrooms" in (gn.accents as Array) and String(gn.form) in ["single", "pile"]: break
				st.tier = Stones.tier_of(st.sid, int(st.gi), false)
				st.area = 0
				st.dl = made % 6
				st.value = Stones.price(st, 0, int(st.dl))
				st.test = true
				st.shrooms = true
				Save.d.coll.append(st)
				if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
				Save.note_find(st, 0, int(st.dl))   # (the atlas and the achievements know them, as finds of a level)
				made += 1
		Save.persist()
	if args.has("legend_inv"):
		# test data: a stone for every legendary effect that leaves its card (lightning, frost, lava, butterflies, the
		# northern lights, levitation, kintsugi), and broken stones for the kintsugi one to mend: `-- save=legends
		# screen=stones legend_inv`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("legend_inv", false))
		var want := [["amethyst", "lightning", 0, ""], ["barite", "frost", 4, ""], ["amethyst", "lava", 0, ""], ["amethyst", "flutter", 0, "skull"],
			["barite", "borealis", 4, ""], ["amethyst", "levitate", 0, ""], ["amethyst", "kintsugi", 0, ""]]
		for w: Array in want:
			var st := Stones.roll(301, int(w[2]), 0.8, 1)
			st.sid = w[0]
			st.kind = "crystal"
			if String(w[3]) == "skull": st.form = "skull"
			st.legend = true
			st.fx = w[1]
			st.tier = 4
			st.integ = 100
			st.area = int(w[2])
			st.dl = 1
			st.id = Save.next_uid()
			st.value = Stones.price(st, int(w[2]), 1)
			st.test = true
			st.legend_inv = true
			Save.d.coll.append(st)
		var k := 0
		for sd in [4101, 4202, 4303]:
			var st := Stones.roll(sd, 0, 0.8, 1)
			st.legend = false
			st.erase("fx")
			for kk in ["form", "beast", "skin"]: st.erase(kk)
			st.integ = [30, 45, 62][k]
			st.tier = Stones.tier_of(st.sid, int(st.gi), false)
			st.area = 0
			st.dl = 1
			st.value = Stones.price(st, 0, 1)
			Stones.dug(st, int(st.integ))
			st.test = true
			st.legend_inv = true
			Save.d.coll.append(st)
			k += 1
		Save.persist()
	if args.has("cham_inv"):
		# test data: the chameleon legend, live on its twig and its skeleton on a skull (CardChameleon): `-- save=chams
		# screen=stones cham_inv`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("cham_inv", false))
		for skull in [false, true]:
			var st := Stones.roll(301, 0, 0.8, 1)
			st.sid = "amethyst"
			st.kind = "crystal"
			if skull: st.form = "skull"
			st.legend = true
			st.fx = "chameleon"
			st.tier = 4
			st.integ = 100
			st.area = 0
			st.dl = 1
			st.id = Save.next_uid()
			st.value = Stones.price(st, 0, 1)
			st.test = true
			st.cham_inv = true
			Save.d.coll.append(st)
		Save.persist()
	if args.has("candle_gust"): CardCandle.test_gust = float(args.candle_gust)
	if args.has("candle_relight"): CardCandle.test_relight = float(args.candle_relight)
	if args.has("candle_taps"): CardCandle.test_taps = float(args.candle_taps)
	if args.has("candle_burn"): CardCandle.test_burn = float(args.candle_burn)
	if args.has("candle_song"): CardCandle.test_song = float(args.candle_song)
	if args.has("astra_pack"):
		# (probe, 19.12) her slab size forced as she forced it for her sheets (fix 12): her rock_share.gd swapped for one
		# with a fixed roll — -- astra_pack=compact|medium|wide (art/astra/work/r12/<kind>.zip)
		var zp := ProjectSettings.globalize_path("res://").path_join("../art/astra/work/r12/%s.zip" % String(args.astra_pack)).simplify_path()
		print("ASTRA pack %s %s" % [zp, ProjectSettings.load_resource_pack(zp, true)])
	if args.has("astra_life"):
		# (probe, 19.12) our life layer on Astra's stones: astra_life=moss,fern,flowers,fungi,flies,lichen [astra_life_raw]
		var OL := load("res://scripts/astra/our_life.gd") as GDScript
		OL.set("kinds", Array(String(args.astra_life).split(",")))
		OL.set("forced", true)
		OL.set("raw", args.has("astra_life_raw"))
		OL.set("by_slab", args.has("astra_life_slab"))
	if args.has("astra_tags"):
		# (probe, 19.12) her meshes, their tags and boxes: -- astra_tags=fluorite:106
		var ar: Node3D = (load("res://scripts/astra/%s.gd" % String(args.astra_tags).get_slice(":", 0)) as GDScript).call("build", int(String(args.astra_tags).get_slice(":", 1)))
		for n in ar.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var bb: AABB = SpecUtil.rel_xform(mi, ar) * mi.mesh.get_aabb() if mi.mesh else AABB()
			print("TAG %s %s %s size %s" % [mi.get_path(), mi.get_meta_list(), [mi.get_meta("gene", ""), mi.get_meta("crystal", "")], bb.size])
		get_tree().quit()
		return
	if args.has("astra_spots"):
		# (probe, 19.12) her life_spots as the card sees them: -- astra_spots, prints SPOTS lines and quits
		var OL := load("res://scripts/astra/our_life.gd") as GDScript
		for sp: Array in [["fluorite", [106, 124, 258, 210, 36, 33, 9, 65, 3, 2, 14, 134, 242, 96, 48, 38, 181, 16, 26, 770, 121]], ["garnet", [1, 103, 88, 121, 67, 68, 133, 43, 157, 65, 11, 9, 13, 34, 4, 66, 22]]]:
			for sd: int in sp[1]:
				var ar: Node3D = (load("res://scripts/astra/%s.gd" % sp[0]) as GDScript).call("build", sd)
				print("%s %d %s" % [sp[0], sd, OL.call("spot_stats", ar)])
				ar.free()
		get_tree().quit()
		return
	if args.has("astra_weigh_her"):
		# (probe, 19.12) her meta "mass" only, the card's grams (÷span³) and the model's own (no span), with astra_pack=
		for sp: Array in [["fluorite", [106, 124, 258, 9, 65, 3, 14, 134]], ["garnet", [1, 103, 88, 121, 67, 133, 43, 4]]]:
			for sd: int in sp[1]:
				var ar: Node3D = (load("res://scripts/astra/%s.gd" % sp[0]) as GDScript).call("build", sd)
				var m: Dictionary = ar.get_meta("mass", {})
				var d := float(Stones.DENSITY.get(sp[0], 2.7))
				var u := float(m.rock) * Stones.ROCK_D + float(m.min) * d
				print("HER %s %d %s rock %.3f min %.3f span %.2f card %d g units %.3f" % [sp[0], sd, (ar.get_meta("rock_share", {}) as Dictionary).get("kind", "?"),
					float(m.rock), float(m.min), float(m.span), roundi(Stones.MASS_K * u / pow(float(m.span), 3.0) * (1.0 + Stones.DEPTH_G)), u])
				ar.free()
		get_tree().quit()
		return
	if args.has("astra_weigh"):
		# (probe, 19.12) her stones' weight against ours: -- astra_weigh, prints WEIGH lines and quits
		var OL := load("res://scripts/astra/our_life.gd") as GDScript
		for sp: Array in [["fluorite", [106, 124, 258, 9, 65, 3, 14, 134]], ["garnet", [1, 103, 88, 121, 67, 133, 43, 4]]]:
			for sd: int in sp[1]:
				var ar := SpecimenBuilder.build({astra = sp[0], seed = sd})
				print(OL.call("weigh_line", "astra %s %d" % [sp[0], sd], ar, sp[0]))
				print(OL.call("weigh_tagged", "astra %s %d" % [sp[0], sd], ar, sp[0]))
				print(OL.call("weigh_true", "astra %s %d" % [sp[0], sd], ar, sp[0]))
				ar.free()
			for sd in range(1, 9):
				var st := Stones.roll(sd, 0, 0.8, 1)
				st.sid = sp[0]
				st.kind = ["crystal", "druse"][sd % 2]
				st.traits = []
				st.legend = false
				st.erase("fx")
				var our := SpecimenBuilder.build(Spec.of_stone(st))
				print(OL.call("weigh_line", "ours %s %s %d" % [sp[0], st.kind, sd], our, sp[0]))
				print(OL.call("weigh_true", "ours %s %s %d" % [sp[0], st.kind, sd], our, sp[0]))
				our.free()
		get_tree().quit()
		return
	if args.has("plants_inv"):
		# (24.12) stones with ferns, flowers and mushrooms, as they fall: `-- save=plants screen=stones plants_inv[=seed]`
		Save.d.coll = []
		for k in Admin.PLANTS.size(): Admin.plants_add(String(Admin.PLANTS[k][0]), 8, (int(args.plants_inv) if String(args.plants_inv).is_valid_int() else 4100) + k * 1004)
	if args.has("astra_fx_inv"):
		# Astra's own legendary effects on her stones: `-- save=x screen=stones astra_fx_inv ui=open_n card=N`
		Save.d.coll = []
		for fx: String in Reveal.ASTRA_FX:
			Admin.a_fx = fx
			Admin._astra_fx(Admin.astra_add("amethyst2", "amethyst", [76]))
			Admin._astra_fx(Admin.astra_add("quartz", "quartz", [155]))
			Admin._astra_fx(Admin.astra_add("skull", "", [508]))
		Admin.a_fx = ""
	if args.has("bolt_inv"):
		# every colour of her lightning on one stone: `-- save=x screen=stones bolt_inv[=quartz:155] ui=open_n card=0..4`
		Save.d.coll = []
		var bsp := String(args.bolt_inv).split(":") if String(args.bolt_inv).contains(":") else PackedStringArray(["amethyst2", "76"])
		Admin.a_fx = "lightning"
		for bk: String in (load("res://scripts/astra/card_lightning.gd") as GDScript).get_script_constant_map().TONES:
			Admin.a_bolt = bk
			Admin._astra_fx(Admin.astra_add(bsp[0], bsp[0].trim_suffix("2"), [int(bsp[1])]))
		Admin.a_fx = ""
		Admin.a_bolt = ""
	if args.has("astra_inv"):
		# (astra experiment) Astra's finds in the inventory: `-- save=astra_inv screen=stones astra_inv`; old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.has("astra"))
		Admin.astra_add("own", "opal", [25, 9, 38, 20, 22, 93])
		Admin.astra_add("fluorite", "fluorite", [106, 124, 258, 210, 36, 33, 9, 65, 3, 2, 14, 134, 242, 96, 48, 38, 181, 16, 26, 770, 121])
		Admin.astra_add("garnet", "garnet", [121, 1, 67, 68, 133, 43, 157, 65, 11, 9, 13, 34, 4, 66, 22, 19, 79])
		Admin.astra_add("quartz", "quartz", [155, 80, 77, 212, 18, 19, 83, 176, 305, 44, 21, 15, 34, 14, 4, 49, 2, 195, 25, 149, 24, 9, 3, 5, 6])
		Admin.astra_add("quartz", "quartz", [155, 77], 85)
		Admin.astra_add("quartz", "quartz", [155, 77], 60)
		Admin.astra_add("quartz", "quartz", [155, 77], 35)
		Admin.astra_add("smoky", "smoky", [223, 161, 72, 58, 29, 3, 14, 74, 75, 48, 9, 24, 54, 6, 1, 2, 4, 5, 7, 8])
		Admin.astra_add("smoky", "smoky", [223, 29], 85)
		Admin.astra_add("smoky", "smoky", [223, 29], 60)
		Admin.astra_add("smoky", "smoky", [223, 29], 35)
		Admin.astra_add("gold", "gold", [245, 2, 125, 110, 30, 6, 106, 34, 113, 8, 11, 132, 186, 127, 33, 4, 88, 7, 2])
		Admin.astra_add("gold", "gold", [245, 30], 85)
		Admin.astra_add("gold", "gold", [245, 30], 60)
		Admin.astra_add("gold", "gold", [245, 30], 35)
		Admin.astra_add("alexandrite", "alexandrite", [176, 111, 34, 248, 6499, 2042, 4941, 1580, 11802, 1302, 188, 631, 18, 11, 85, 222, 8, 45, 10, 968, 33, 188, 1489, 301, 4, 27])
		Admin.astra_add("alexandrite", "alexandrite", [176, 85], 85)
		Admin.astra_add("alexandrite", "alexandrite", [176, 85], 60)
		Admin.astra_add("alexandrite", "alexandrite", [176, 85], 35)
		Admin.astra_add("calcite", "calcite", [89, 84, 32, 294, 1059, 631, 1919, 1521, 34, 1975, 42, 17, 213, 47, 1, 2, 3, 4, 5, 6])
		Admin.astra_add("calcite", "calcite", [89, 1059], 85)
		Admin.astra_add("calcite", "calcite", [89, 1059], 60)
		Admin.astra_add("calcite", "calcite", [89, 1059], 35)
		Admin.astra_add("pyrite", "pyrite", [133, 91, 85, 72, 1, 22, 15, 6, 3, 25, 27, 36, 10, 140, 9, 20, 13, 19, 40, 66, 52, 21, 14, 7, 2])
		Admin.astra_add("pyrite", "pyrite", [133, 1], 85)
		Admin.astra_add("pyrite", "pyrite", [133, 1], 60)
		Admin.astra_add("pyrite", "pyrite", [133, 1], 35)
		Admin.astra_add("amethyst2", "amethyst", [76, 33, 230, 15, 727, 7, 133, 17, 55, 156, 103, 29, 110, 143, 48, 593, 120, 14, 23, 149])
		Admin.astra_add("amethyst2", "amethyst", [76, 15], 85)
		Admin.astra_add("amethyst2", "amethyst", [76, 15], 60)
		Admin.astra_add("amethyst2", "amethyst", [76, 15], 35)
	if args.has("fx_inv"):
		# test data: a stone with this living effect in the inventory: `-- save=fx screen=stones fx_inv=jellyfish`; marked
		# test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("fx_inv", false))
		var fst := Stones.roll(301, 0, 0.8, 1)
		fst.sid = "amethyst"
		fst.kind = "crystal"
		fst.legend = true
		fst.fx = String(args.fx_inv)
		# (a fossil's legend wants its fossil: `fx_inv=dragonfire fx_sid=ammonite`)
		if args.has("fx_sid"):
			fst.sid = String(args.fx_sid)
			if String(Data.HABIT.get(fst.sid, "")) == "fossil": fst.kind = "fossil"
		# (its rare traits by hand, as the admin panel sets them — also ones its body will not grow: `fx_tr=twin,moss,phantom`)
		if args.has("fx_tr"): fst.traits = Array(String(args.fx_tr).split(","))
		# (a beast's legend wants its skull: `fx_inv=wolfmoon fx_beast=wolf`)
		if args.has("fx_beast"):
			fst.sid = "quartz"
			fst.kind = "druse"
			fst.form = "skull"
			fst.skin = "bone"
			fst.beast = String(args.fx_beast)
		# (a skull's own legend wants a human skull: `fx_inv=yaga fx_skull`)
		if args.has("fx_skull"):
			fst.sid = "pyrope"
			fst.kind = "crystal"
			fst.form = "skull"
			fst.skin = "bone"
		fst.tier = 4
		fst.integ = 100
		fst.area = 0
		fst.dl = 1
		fst.id = Save.next_uid()
		# (built as the game would: Astra's stone for a legend of hers; `fx_ours` - our old one)
		for ak: String in ["astra", "astra_seed", "astra_fx"]: fst.erase(ak)
		if not args.has("fx_ours"): Stones.astra_mark(fst)
		fst.value = Stones.price(fst, 0, 1)
		fst.test = true
		fst.fx_inv = true
		Save.d.coll.append(fst)
		Save.persist()
	if args.has("fx_list"):
		# test data: one find per listed legend, made as the admin makes them (`fx@beast` — that beast's skull):
		# `-- save=eyes screen=stones fx_list=watching,watching,raveneye@raven`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("fx_list", false))
		for fx_one: String in String(args.fx_list).split(","):
			var lst := Admin._find(1 + randi() % 999999, "", fx_one)
			if lst.is_empty(): continue
			lst.test = true
			lst.fx_list = true
			Save.d.coll.append(lst)
		Save.persist()
	if args.has("ferns"):
		# test data: N plain plant prints (sid fern) in the inventory, each its own seed: `-- save=ferns screen=stones
		# ferns=8`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("ferns_inv", false))
		for i in int(args.ferns):
			var fn := Stones.roll(4000 + i * 37, 4, 0.8, 2)
			fn.sid = "fern"
			fn.kind = "fossil"
			fn.legend = false
			fn.fx = ""
			fn.id = Save.next_uid()
			fn.value = Stones.price(fn, 4, 2)
			fn.test = true
			fn.ferns_inv = true
			Save.d.coll.append(fn)
		Save.persist()
	var pinv := ""
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("pairs_inv="): pinv = ar.get_slice("=", 1)
	if args.has("pairs_inv") or pinv != "":
		# (10.12) test data: two finds of each pair of legends (SpecLegend.PAIRS), made as the admin makes them, in the
		# inventory: `-- save=pairs screen=stones pairs_inv`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("pairs_inv", false))
		for pid: String in SpecLegend.PAIRS:
			if pinv != "" and not pid in pinv.split(","): continue   # (`pairs_inv=fireice,kinbolt`: only these)
			for k in 2:
				var pst := Admin._find(1 + randi() % 999999, "", pid)
				pst.id = Save.next_uid()
				pst.pairs_inv = true
				print("PAIRS_INV ", pid, " -> ", Admin.fx_of(pst), " ", Stones.name_of(pst), " ", pst.value)
				Save.d.coll.append(pst)
		Save.persist()
	if args.has("ff_inv"):
		# test data: a dozen finds with the swarm of fireflies, each another body (skulls of men and beasts, crystals,
		# metal, a geode, a fossil, obsidian), in the inventory, to look for bugs: `-- save=ffs screen=stones ff_inv
		# ui=open_n card=N`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("ff_inv", false))
		var fk: Array = [
			{sid = "pyrope", kind = "crystal", form = "skull", skin = "bone"},
			{sid = "quartz", kind = "druse", form = "skull", skin = "bone", beast = "wolf"},
			{sid = "quartz", kind = "druse", form = "skull", skin = "bone", beast = "horse"},
			{sid = "amethyst", kind = "druse"}, {sid = "quartz", kind = "crystal"}, {sid = "fluorite", kind = "crystal"},
			{sid = "pyrite", kind = "crystal"}, {sid = "nativecu", kind = "nugget"}, {sid = "amethyst", kind = "geode"},
			{sid = "petrified_wood", kind = "fossil"}, {sid = "obsidian", kind = "crystal"}, {sid = "malachite", kind = "crystal", integ = 35}]
		for i in fk.size():
			var q: Dictionary = fk[i]
			var fs := Stones.roll(900 + i * 41, 0, 0.8, 1)
			for k in q: fs[k] = q[k]
			if String(Data.HABIT.get(fs.sid, "")) == "fossil": fs.kind = "fossil"
			fs.legend = true
			fs.fx = "fireflies"
			fs.tier = 4
			if not q.has("integ"): fs.integ = 100
			fs.area = 0
			fs.dl = 1 + i % 6
			fs.id = Save.next_uid()
			fs.value = Stones.price(fs, 0, fs.dl)
			fs.test = true
			fs.ff_inv = true
			Save.d.coll.append(fs)
		Save.persist()
	if args.has("yaga_inv"):
		# test data: a dozen skulls with Yaga's fire, each another (skin, mineral, seed, condition), in the inventory, to
		# look for bugs: `-- save=yagas screen=stones yaga_inv ui=open_n card=N`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("yaga_inv", false))
		var kinds: Array = [["bone", "pyrope", 100], ["nacre", "amethyst", 100], ["gilt", "quartz", 70], ["gold", "emerald", 100],
			["silver", "fluorite", 40], ["copper", "smoky", 100], ["glass", "quartz", 100], ["agate", "pyrope", 100],
			["opal", "amethyst", 90], ["pyrite", "sulphur", 100], ["geode", "amethyst", 100], ["bone", "vivianite", 30]]
		for i in kinds.size():
			var k: Array = kinds[i]
			var ys := Stones.roll(700 + i * 37, 0, 0.8, 1)
			ys.sid = String(k[1])
			ys.kind = "crystal"
			ys.form = "skull"
			ys.skin = String(k[0])
			ys.legend = true
			ys.fx = "yaga"
			ys.tier = 4
			ys.integ = int(k[2])
			ys.area = 6
			ys.dl = 1 + i % 8
			ys.id = Save.next_uid()
			ys.value = Stones.price(ys, 6, ys.dl)
			ys.test = true
			ys.yaga_inv = true
			Save.d.coll.append(ys)
		Save.persist()
	if args.has("bloom_inv"):
		# test data: a crystal-bloom stone of every species that can be one (crystals standing on a rock), in the inventory:
		# `-- save=bloominv screen=stones bloom_inv`; prints who can not; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("bloom_inv", false))
		var got: Array = []
		var none: Array = []
		for ai in Data.AREAS.size():
			for bsid: String in (Data.AREAS[ai].pool as Dictionary).keys():
				if bsid in got or bsid in none: continue
				var made := false
				for sd in range(301, 341):
					# (only as the species really comes: its own kinds of find)
					for bke: Array in SpecLooks.kinds(bsid):
						var bk := String(bke[0])
						var bs := Stones.roll(sd, ai, 0.8, 1)
						bs.sid = bsid
						bs.kind = bk
						bs.legend = true
						bs.fx = "bloom"
						bs.erase("form")
						if String(SpecGenome.of(Spec.of_stone(bs)).fx) != "bloom": continue
						bs.tier = 4
						bs.integ = 100
						bs.area = ai
						bs.dl = 1
						bs.id = Save.next_uid()
						bs.value = Stones.price(bs, ai, 1)
						bs.test = true
						bs.bloom_inv = true
						Save.d.coll.append(bs)
						made = true
						break
					if made: break
				if made: got.append(bsid)
				else: none.append(bsid)
		print("BLOOM_INV with: ", got)
		print("BLOOM_INV can not: ", none)
		Save.persist()
	if args.has("kin_inv"):
		# test data: a kintsugi amethyst and four broken stones for it to mend (CardKintsugi): `-- save=kin screen=stones
		# kin_inv ui=open_n card=0 ui_after=2`; marked test, the old ones replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("kin_inv", false))
		var ks := Stones.roll(301, 0, 0.8, 1)
		ks.sid = "amethyst"
		ks.kind = "crystal"
		ks.legend = true
		ks.fx = "kintsugi"
		ks.tier = 4
		ks.integ = 100
		ks.area = 0
		ks.dl = 1
		Stones.astra_again(ks)
		ks.value = Stones.price(ks, 0, 1)
		ks.test = true
		ks.kin_inv = true
		Save.d.coll.append(ks)
		var k := 0
		for sd in [4101, 4202, 4303, 4404]:
			var st := Stones.roll(sd, 0, 0.8, 1)
			st.legend = false
			st.erase("fx")
			for kk in ["form", "beast", "skin"]: st.erase(kk)
			st.integ = [30, 45, 62, 76][k]
			st.tier = Stones.tier_of(st.sid, int(st.gi), false)
			st.area = 0
			st.dl = 1
			st.value = Stones.price(st, 0, 1)
			Stones.dug(st, int(st.integ))
			st.test = true
			st.kin_inv = true
			Save.d.coll.append(st)
			k += 1
		Save.persist()
	if args.has("lumps"):
		# test data: the lumps that are no crystals, hurt by a careless dig (RockKit.chip) — copper in vein quartz, a copper
		# nugget, malachite's lump and its sawn slab, each the same stone at integrity 100, 60 and 30:
		# `-- save=lumps screen=stones lumps`; marked test, old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("lumps", false))
		var want := [["nativecu", "vein"], ["nativecu", "vein"], ["nativecu", "nugget"], ["malachite", "botryoid"], ["malachite", "sawn"]]
		var sd := 170000
		var made := 0
		for w: Array in want:
			var base := {}
			for t in 4000:
				sd += 1
				var st := Stones.roll(sd, 1, 1.2, 2)
				st.sid = w[0]
				st.kind = "crystal"
				st.legend = false
				if String(SpecGenome.of(Spec.of_stone(st)).form) == String(w[1]):
					base = st
					break
			if base.is_empty(): continue
			for ig in [100, 60, 30]:
				var st: Dictionary = base.duplicate(true)
				st.integ = ig   # (the same id: the same stone, only hurt more — sell one and its twins may go with it, test only)
				st.tier = Stones.tier_of(st.sid, int(st.gi), false)
				st.area = 1
				st.dl = 2
				st.value = Stones.price(st, 1, 2)
				st.test = true
				st.lumps = true
				Save.d.coll.append(st)
				if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
				made += 1
		print("lumps: ", made, " finds")
		Save.persist()
	if args.has("hugs"):
		# test data: lone crystals half sunk in a side of their rock (SpecimenBuilder._hug_rock), a few of each species:
		# `-- save=hugs screen=stones hugs`; marked test, old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("hugs", false))
		var hosts := ["quartz", "amethyst", "smoky", "calcite", "garnet", "fluorite", "beryl", "aquamarine"]
		var sd := 160000
		var made := 0
		for h in hosts.size() * 2:
			var st := {}
			for t in 4000:
				sd += 1
				if Rng32.new((sd * 1812433253 + 97) % 4294967296).next() >= SpecimenBuilder.HUG_P: continue
				st = Stones.roll(sd, 0, 1.2, 2)
				st.sid = hosts[h % hosts.size()]
				st.kind = "crystal"
				st.legend = false
				if String(SpecGenome.of(Spec.of_stone(st)).form) == "single": break
				st = {}
			if st.is_empty(): continue
			st.tier = Stones.tier_of(st.sid, int(st.gi), false)
			st.area = 0
			st.dl = made % 6
			st.value = Stones.price(st, 0, int(st.dl))
			st.test = true
			st.hugs = true
			Save.d.coll.append(st)
			if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
			made += 1
		print("hugs: ", made, " finds")
		Save.persist()
	if args.has("tourmalines"):
		# test data: a tourmaline of every colour (SpecForms.TOURM), and a polished slice of each: `-- save=tm screen=stones tourmalines`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("tourmalines", false))
		var sd := 330000
		for form: String in ["pencils", "slice"]:
			for e: Array in SpecForms.TOURM:
				while String(SpecForms.tourm_of(sd)[0]) != String(e[0]): sd += 1
				var st := Stones.roll(sd, 0, 1.2, 2)
				st.sid = "tourmaline"
				st.kind = "crystal"
				st.form = form
				st.traits = []
				st.area = 0
				st.dl = 2
				st.integ = 100
				st.tourmalines = true
				st.test = true
				st.value = Stones.price(st, 0, 2)
				Save.d.coll.append(st)
				sd += 1
	if args.has("enhydros"):
		# test data: clear crystals with a water pocket (the "enhydro" trait), whole: `-- save=enh screen=stones enhydros`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("enhydros", false))
		var sd := 210000
		var made := 0
		while made < 10 and sd < 260000:
			sd += 1
			var st := Stones.roll(sd, 0, 1.2, 2)
			if not st.sid in ["quartz", "amethyst", "calcite", "fluorite"] or st.get("kind", "") != "crystal": continue
			var tr: Array = st.get("traits", [])
			# (as the game has them: not in a dark crystal, nor with a phantom)
			if "phantom" in tr or String(SpecGenome.of(st).lustre) == "dark": continue
			if not "enhydro" in tr: tr.append("enhydro")
			st.traits = tr
			st.area = 0
			st.dl = 2
			st.integ = 100
			st.enhydros = true
			st.test = true
			Save.d.coll.append(st)
			made += 1
		print("enhydros: ", made)
	if args.has("opals"):
		# test data: a dozen opals as Whalebone Cove gives them (boulder, black, jelly, pseudomorphs, geodes), whole:
		# `-- save=opals screen=stones opals`; marked test, old ones from a previous run are replaced
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("opals", false))
		var sd := 190000
		var made := 0
		var geodes := 0
		while made < 12 and sd < 400000:
			sd += 1
			var st := Stones.roll(sd, 2, 1.2, 8)
			if st.sid != "opal": continue
			# (geodes are rare — 0.6 to 5 — but are what is being looked at: four of them, the rest as they come)
			var geo := String(st.get("kind", "")) == "geode"
			if geo and geodes >= 4: continue
			if not geo and made - geodes >= 8: continue
			if geo:
				# (each rare side of an egg shown once — rolled they are a 20–25% chance — and one crazed by the dig)
				var extra: Array = [[], ["halves"], ["inner_light"], ["pocket"]][geodes]
				if extra.size(): st.accents = extra
				geodes += 1
			st.area = 2
			st.dl = 8
			# (the first egg and the first two others hurt by the dig: crazing, broken pieces)
			st.integ = 35 if (geo and geodes == 1) or (not geo and made - geodes < 2) else 100
			st.opals = true
			st.test = true
			Save.d.coll.append(st)
			made += 1
		print("opals: ", made, " geodes: ", geodes)
	# (17.12) test: an amethyst built all as Astra made it (her habit and zone too), its seed then her very find
	if args.has("astra_all"): SpecimenBuilder.astra_all = true
	if args.has("amethysts"):
		# test data (17.12, Astra's amethyst): 30 amethysts — druses, lone crystals and geodes, her habits and our layouts,
		# each with one of the genes her glass shows: `-- save=amt screen=stones amethysts`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("am_test", false))
		var kinds := ["druse", "druse", "crystal", "geode", "druse"]
		var genes := [[], ["twin"], ["scepter"], ["atypical"], ["floater"], ["anomaly"], ["inkspots"], ["clouds"], ["chlorite"],
			["enhydro"], ["druzy"], ["aurora"], ["phantom"], ["rutile"], ["zoned"]]
		for i in 30:
			var sd := 700001 + i * 37
			var st := Stones.roll(sd, 0, 0.8, 2)
			st.sid = "amethyst"
			st.kind = kinds[i % kinds.size()]
			st.traits = genes[i % genes.size()]
			st.integ = 100
			st.am_test = true
			st.test = true
			Save.d.coll.append(st)
		print("amethysts: 30")
	if args.has("quartzes"):
		# test data (17.12, rock crystal as a museum specimen — scripts/specimen/quartz_body.gd): 30 quartzes, every look
		# and the genes its body shows, a few with life and a legend: `-- save=qzt screen=stones quartzes`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("qz_test", false))
		var genes := [[], ["twin"], ["scepter"], ["atypical"], ["phantom"], ["chlorite"], ["rutile"], ["clouds"], ["inkspots"],
			["zoned"], ["aurora"], ["irid"], ["anomaly"], ["druzy"], ["limonite"], ["phantom", "rutile"], ["twin", "druzy"], [],
			["enhydro"], ["scepter", "chlorite"]]
		for i in 30:
			var sd := 920001 + i * 43
			var st := Stones.roll(sd, 0, 0.8, 2)
			st.sid = "quartz"
			st.kind = "druse" if i % 3 else "crystal"
			st.traits = genes[i % genes.size()]
			st.integ = 100
			st.legend = false
			st.erase("fx")
			for kk in ["form", "beast", "skin"]: st.erase(kk)
			if i == 21: st.accents = ["moss", "mushrooms"]
			if i == 22: st.accents = ["flowers", "lichen"]
			if i == 23: st.accents = ["fly_peacock"]
			if i == 24: st.assoc = "gold"
			st.qz_test = true
			st.test = true
			Save.d.coll.append(st)
		print("quartzes: 30")
	if args.has("fluorites"):
		# test data (17.12, fluorite as a museum specimen — scripts/specimen/fluorite.gd): 30 fluorites, every look
		# (its looks come of the seed) and the genes its body shows: `-- save=flt screen=stones fluorites`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("fl_test", false))
		var genes := [[], ["twin"], ["phantom"], ["zoned"], [], ["atypical"], ["druzy"], ["clouds"], ["chlorite"], ["inkspots"],
			["anomaly"], ["limonite"], ["twin", "phantom"], [], ["zoned", "druzy"]]
		for i in 30:
			var sd := 810001 + i * 41
			var st := Stones.roll(sd, 0, 0.8, 2)
			st.sid = "fluorite"
			st.kind = "druse" if i % 3 else "crystal"
			st.traits = genes[i % genes.size()]
			st.integ = 100
			st.fl_test = true
			st.test = true
			Save.d.coll.append(st)
		print("fluorites: 30")
	if args.has("calcites"):
		# test data (17.12, calcite as a museum specimen — scripts/specimen/calcite.gd): 30 calcites, every look (its
		# habit, its form, twin a butterfly, atypical an urchin) and the genes its body shows: `-- save=cal screen=stones calcites`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("ca_test", false))
		var genes := [[], ["twin"], ["phantom"], ["zoned"], [], ["atypical"], ["druzy"], ["clouds"], ["chlorite"], ["inkspots"],
			["anomaly"], ["limonite"], ["aurora"], ["irid"], ["twin", "phantom"]]
		for i in 30:
			var sd := 910001 + i * 43
			var st := Stones.roll(sd, 0, 0.8, 2)
			st.sid = "calcite"
			st.kind = "druse" if i % 3 else "crystal"
			st.traits = genes[i % genes.size()]
			st.integ = 100
			st.ca_test = true
			st.test = true
			Save.d.coll.append(st)
		print("calcites: 30")
	if args.has("pyrites"):
		# test data (17.12, pyrite as a museum specimen — scripts/specimen/pyrite.gd): 30 pyrites, every look (of the
		# seed and the layout) and the genes its body shows: `-- save=pyt screen=stones pyrites`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("py_test", false))
		var genes := [[], ["twin"], ["druzy"], ["irid"], [], ["atypical"], ["limonite"], ["aurora"], ["anomaly"], ["moss"],
			["twin", "irid"], [], ["druzy", "limonite"], ["silver"], ["goldfleck"]]
		for i in 30:
			var sd := 820001 + i * 43
			var st := Stones.roll(sd, 0, 0.8, 2)
			st.sid = "pyrite"
			st.kind = "druse" if i % 3 else "crystal"
			st.traits = genes[i % genes.size()]
			st.integ = 100
			st.erase("legend")
			st.erase("fx")
			st.erase("fx2")
			st.erase("pair")
			for k in ["form", "skin", "beast", "pseudo", "assoc", "cut"]: st.erase(k)
			if i == 29:   # one legendary: a cloud of butterflies round it
				st.legend = true
				st.tier = 4
				st.fx = "flutter"
			st.py_test = true
			st.test = true
			Save.d.coll.append(st)
		# and the old man's gift (Stones.PICKED.gift), as the prologue gives it
		var gift := Stones.picked("gift", 0, 0.8, 1)
		gift.py_test = true
		gift.test = true
		Save.d.coll.append(gift)
		print("pyrites: 30 and the gift")
	if args.has("crescents"):
		# test data: six amethyst geodes broken as a crescent (17.12, after Astra): `-- save=cres screen=stones crescents`
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("cres", false))
		var sd := 500
		var made := 0
		while made < 6 and sd < 20000:
			sd += 1
			if SpecGenome.geo_shape(sd, "amethyst") != "crescent": continue
			var st := Stones.roll(sd, 0, 0.8, 1)
			st.sid = "amethyst"
			st.kind = "geode"
			st.integ = 100
			st.cres = true
			st.test = true
			Save.d.coll.append(st)
			made += 1
		print("crescents: ", made)
	if args.has("flowers"):
		# test data: two finds with every kind of flower (SpecFlora.KINDS), on open rock: `-- save=flowers screen=stones
		# flowers`; marked test, old ones from a previous run are replaced (the kind is the stone's seed's: searched for)
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("flowers", false))
		var hosts := ["garnet", "quartz", "fluorite", "calcite", "amethyst"]
		var sd := 140000
		var made := 0
		for kind in SpecFlora.KINDS.size():
			for k in 2:
				var st := {}
				var tries := 0
				while tries < 20000:
					tries += 1
					sd += 1
					if SpecFlora.roll(sd) != kind: continue
					st = Stones.roll(sd, 0, 1.2, 2)
					st.traits = []
					st.legend = false
					st.sid = hosts[sd % hosts.size()]
					st.kind = "crystal"
					var gn := SpecGenome.of(Spec.of_stone(st))
					if "flowers" in (gn.accents as Array) and String(gn.form) in ["single", "pile"]: break
					st = {}
				if st.is_empty(): continue
				st.tier = Stones.tier_of(st.sid, int(st.gi), false)
				st.area = 0
				st.dl = made % 6
				st.value = Stones.price(st, 0, int(st.dl))
				st.test = true
				st.flowers = true
				Save.d.coll.append(st)
				if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
				made += 1
		print("flowers: ", made, " finds")
		Save.persist()
	if args.has("mine4"):
		# test data: Fire Horizon's finds, a few of each species as the mine rolls them: `-- screen=stones mine4`;
		# marked test (admin → Remove test finds), old ones from a previous run are replaced
		var want := {sulphur = 3, aragonite = 3, obsidian = 5, fulgurite = 2, olivine = 3, realgar = 3, hematite = 4, simetite = 2}
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not (c.get("test", false) and int(c.get("area", 0)) == 3))
		var sd := 81000
		while want.size():
			var st := Stones.roll(sd, 3, 1.2, sd % 6)
			sd += 1
			if not want.has(st.sid): continue
			want[st.sid] = int(want[st.sid]) - 1
			if int(want[st.sid]) <= 0: want.erase(st.sid)
			st.area = 3
			st.dl = sd % 6
			st.test = true
			Save.d.coll.append(st)
			if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
			Save.note_find(st, 3, int(st.dl))
		Save.persist()
	if args.has("tab"):
		Museum.start_tab = args.tab
	if args.has("aw_tab"):   # the awards' tab (screen=awards): tales, coll, mines, boss, mastery, secrets
		Awards.tab = args.aw_tab
	if args.has("aw_scroll"): Awards.start_scroll = int(args.aw_scroll)   # (its list scrolled down by N, for a shot)
	if args.has("atlas"):
		Atlas.start_area = int(args.atlas)
	if args.has("men"):   # N men's skulls of the mines behind, kept and in the atlas (`-- save=x area=2 men=3 screen=atlas atlas_page=8`)
		seed(int(args.get("gseed", "1")))
		for i in int(args.men):
			var ms := MineGuests._settled(MineGuests.skull(Save.area(), 1.0), Save.area(), 3)
			ms.merge({integ = 100, area = Save.area()}, true)
			if i > 0: Save.d.coll.append(ms)   # (the first one sold)
			Save.note_find(ms, Save.area(), 3)
	if args.has("atlas_page"): AtlasPages.start_page = int(args.atlas_page)
	if args.has("screen"):
		go(args.screen)
	elif args.has("hunt_next"):    # the hunt's next step as the card's button plays it: `-- save=x hunt_next [autoplay=N smart]`
		go("stones")
		hunt_next()
	elif args.has("gulp"):     # the plesiosaur's hunt for a swallowed find (Level.GULP): `-- gulp [autoplay=N smart]`
		play_hunt()
	elif args.has("maiden"):   # the Fire Maiden's chase (docs/fire-maiden.md): her card first, `go` - straight to the board
		_play_maiden(not args.has("go"))
	elif args.has("level"):
		var dl := int(args.get("depth", "0"))
		show_level(int(args.level), [], dl, LevelGen.current(dl) if args.has("gen") else {})
	else:
		_boot()
	if args.has("ui"):
		await get_tree().create_timer(float(args.get("ui_after", "0"))).timeout
		if screen.has_method("_" + args.ui): screen.call("_" + args.ui)
		# the end-of-level card and a toast, without playing (playtest 31.10)
		elif args.ui == "win_card": _win_card({n = Save.d.level, coins = 152, mined = {iron = 11, ore = 9}})
		elif args.ui == "replay_card":   # `-- save=x ui=replay_card [tier=2|3]`: the window after a boss is beaten again
			var rt := int(args.get("tier", "2"))
			_replay_card(Save.area(), rt - 1, rt, 72)
		elif args.ui == "hunt_card":   # the window after hunt level 4 (test save): `-- save=x ui=hunt_card`
			Save.d.hunt = {won = 3, geode = true, lost = false, clean = true}
			_hunt_lv = 3
			_hunt_level_done({won = true, coins = 1298})
		elif args.ui == "kit_toast": Ov.toast("Added to your cabinet")
	if args.has("tap"):
		# real taps at points of the screen (pt), ui_after s apart: `-- screen=museum tap=370,400` or `tap=200,300;180,700`;
		# with tap_bg they go on by themselves and the keys after (reveal=…) are not held up till they are done
		if args.has("tap_bg"): _taps(String(args.tap), float(args.get("ui_after", "1")))
		else: await _taps(String(args.tap), float(args.get("ui_after", "1")))
	if args.has("lens"): Save.d.eq.lens = int(args.lens)
	if args.has("alive"):
		# the admin's "All animations on" for the current mine: `-- screen=home area=1 alive`
		Admin._alive()
	if args.has("story_card"):
		# settings → Story so far, for a look: `-- screen=home tut=prologue,s_knock story_card`
		get_tree().create_timer(float(args.get("ui_after", "1"))).timeout.connect(Chrome.story_card)
	# the admin's "+16 beast skulls" at once (`-- save=x adm_beasts screen=stones`)
	# (with adm_count they count as found: the atlas's rows of bones fill)
	if args.has("adm_count"): Save.d.adm_count = true
	if args.has("adm_beasts"): Admin._beast_set()
	# (7.12) every living effect asked of the admin's finds, n of each: does the find carry the one asked for?
	# `-- save=x adm_fx_check=6 [adm_sid=pyrite] [area=N]` prints a line per effect and quits
	if args.has("adm_fx_check"):
		var n_each := maxi(1, int(args.adm_fx_check))
		for fx: String in SpecLegend.FX_N:
			if fx == "ghost": continue
			var hit := 0
			var seen_as := {}
			for k in n_each:
				var st := Admin._find(1 + randi() % 999999, String(args.get("adm_sid", "")), fx)
				var got := Admin.fx_of(st)
				if SpecLegend.one(got) == SpecLegend.one(fx): hit += 1
				var word := Admin._told(st)
				seen_as[word] = int(seen_as.get(word, 0)) + 1
			print("ADMFX %-11s %d/%d  %s" % [fx, hit, n_each, seen_as.keys().slice(0, 3)])
		get_tree().quit()
		return
	if args.has("admin"):
		# the tester's panel, for a look: `-- screen=home admin`
		# (admin=species|legend|traits: one of its lists; adm_scroll=N: the panel scrolled down; adm_add: the species
		# list in its add-at-a-tap way)
		if args.has("adm_scroll"): Admin._keep = int(args.adm_scroll)
		if args.has("adm_add"): Admin.add_now = true
		if args.has("adm_a_fx"): Admin.a_fx = String(args.adm_a_fx)   # (her legend ticked in the panel, for a shot)
		var what: Callable = {species = Admin.pick_species, legend = Admin.pick_legend, traits = Admin.pick_traits, astra = Admin.pick_astra}.get(String(args.admin), Admin.open)
		get_tree().create_timer(float(args.get("ui_after", "1"))).timeout.connect(what)
		# (adm_tap=x,y[;x,y]: taps on the panel once it is open, 0.8 s apart — the plain `tap` comes before it opens)
		if args.has("adm_tap"):
			var at := float(args.get("ui_after", "1"))
			for pt in String(args.adm_tap).split(";"):
				at += 0.8
				var xy: PackedStringArray = pt.split(",")
				get_tree().create_timer(at).timeout.connect(func():
					for down in [true, false]:
						var ev := InputEventMouseButton.new()
						ev.button_index = MOUSE_BUTTON_LEFT
						ev.pressed = down
						ev.position = Vector2(float(xy[0]), float(xy[1]))
						ev.global_position = ev.position
						Input.parse_input_event(ev)
						await get_tree().process_frame)
	if args.has("hoard"):
		# a look at the boss's reward: `-- screen=home hoard lens=2` (not awaited: the other keys go on)
		_hoard_demo()
	if args.has("find_seeds"):   # find_seeds=pyrite,400: the seeds whose stone (as `reveal` rolls it) is that species
		var fs := String(args.find_seeds).split(",")
		for sd in range(1, int(fs[1]) + 1):
			var st := Stones.roll(sd, Save.area(), 0.8, 1)
			if st.sid == fs[0]: print("seed ", sd, " tier ", st.tier, " value ", st.value, " traits ", st.get("traits", []))
		get_tree().quit()
		return
	if args.has("reveal"):
		var rsd := int(args.reveal)
		# cu=float|slab|slab+pair: the first seed from reveal= on whose native copper grows that way (SpecCopper)
		if args.has("cu"):
			for t in 20000:
				var cg: Dictionary = SpecGenome.of({seed = rsd, sid = "nativecu", kind = "nugget", gi = 2, traits = []}).get("cu", {})
				if String(cg.get("kind", "")) + ("+pair" if cg.get("pair", false) else "") == String(args.cu): break
				rsd += 1
			print("cu seed ", rsd)
		# gshape=crescent|half|…: the first seed from reveal= whose geode takes that shape (SpecGenome.geo_shape)
		if args.has("gshape"):
			for t in 2000:
				if SpecGenome.geo_shape(rsd, String(args.get("sid", "amethyst"))) == String(args.gshape): break
				rsd += 1
			print("gshape seed ", rsd)
		var st := Stones.roll(rsd, Save.area(), 0.8, 1)
		st.integ = 86
		if args.has("sid"): st.sid = args.sid
		if args.has("kind"): st.kind = args.kind
		if args.has("gi"): st.gi = int(args.gi)
		if args.has("shroom"): st.shroom = int(args.shroom)
		if args.has("traits"): st.traits = Array(args.traits.split(","))
		if args.has("acc"): st.accents = Array(String(args.acc).split(","))
		if args.has("flora"): st.flora = int(args.flora)
		if args.get("form", "") != "skull":
			if args.has("flies"): st.flies = int(args.flies)
			if args.has("fly_kind"): st.fly_kind = args.fly_kind
			if args.has("fly_mode"): st.fly_mode = int(args.fly_mode)
		# a skull and its genes: form=skull skin=gold moss=cap ...
		if args.get("form", "") == "skull":
			st.form = "skull"
			for k in ["skin", "moss", "eyes", "milk", "tone", "show", "rock_kind", "dmg", "fangs", "tree_kind", "beast", "horn", "fly_kind"]:
				if args.has(k): st[k] = args[k]
			for k in ["trees", "flies", "bloom_pal"]:
				if args.has(k): st[k] = int(args[k])
			for k in ["stream", "roots", "bloom", "crown", "maw", "jaw"]:
				if args.has(k): st[k] = args[k] == "1"
		if args.has("legend"):
			st.legend = true
			st.tier = 4
			if args.legend != "1": st.fx = args.legend
		# open the callouts as soon as the stone is built: `callouts` (all) or `callouts=<gene id>` (that one picked)
		# (astra experiment) astra=<name>: the stone is built by res://scripts/astra/<name>.gd, seed = reveal=
		if args.has("astra"):
			st.astra = String(args.astra)
			st.traits = []
			st.legend = false
			st.erase("fx")
			st.integ = 100
			var asc := load("res://scripts/astra/%s.gd" % st.astra) as GDScript
			st.name_as = String(asc.get_script_constant_map().get("TITLE", st.astra.capitalize()))
		if args.has("callouts"): Reveal.auto_callouts = args.callouts
		if args.has("callouts_at"): SpecCallouts.freeze = float(args.callouts_at)
		if args.has("crack"): GeodeOpen.run([st])
		else: Reveal.new().show_stone(st)
	if args.has("geodes"):   # geodes=N [tiers=0,2,4] [auto] [short]: the opening of N geodes (GeodeOpen), `auto` plays it through
		# geo_clash=S: S s on, another window opens over it and closes 1.5 s later (27.11: the depth window, opening by
		# itself, closed the stone's card under a geode — the game locked)
		if args.has("geo_clash"):
			get_tree().create_timer(float(args.geo_clash)).timeout.connect(func() -> void:
				var v := Ov.card(300)
				v.add_child(Ov.text("Another window"))
				print("CLASH opened")
				get_tree().create_timer(1.5).timeout.connect(func() -> void:
					Ov.close()
					print("CLASH closed")))
		GeodeOpen.auto = args.has("auto")
		GeodeOpen.three_d = not args.has("geo2d")
		var opts := {short = true, title = "Your find"} if args.has("short") else {}
		var tiers := Array(String(args.get("tiers", "")).split(",", false))
		var list := []
		for i in int(args.geodes):
			var st := Stones.roll(Save.next_uid(), Save.area(), 0.6, 1)
			if i < tiers.size():
				st.tier = int(tiers[i])
				if st.tier >= 4: st.legend = true
			list.append(st)
		get_tree().create_timer(0.6).timeout.connect(func(): GeodeOpen.run(list, opts))
	if args.has("story"):   # story=poloz_after [story_at=N]: a story scene over the screen, N lines on (StoryScene.SCENES)
		get_tree().create_timer(0.8).timeout.connect(func():
			var s := StoryScene.play(self, args.story)
			for i in int(args.get("story_at", "0")): s.call_deferred("_next"))
	if args.has("taps"):   # taps=S1,S2,...: a tap at the middle of the screen at those seconds, as a finger would
		for t in args.taps.split(","):
			get_tree().create_timer(float(t)).timeout.connect(func():
				var at := get_viewport().get_visible_rect().size / 2
				for down in [true, false]:
					var e := InputEventScreenTouch.new()
					e.position = at
					e.pressed = down
					Input.parse_input_event(e)
				print("tap ", t))
	if args.has("text_tour"):
		await get_tree().create_timer(2.0).timeout
		TextAudit.tour(self, String(args.text_tour))
	if args.has("shot"):
		_take_shot()
	if args.has("enter"):
		# enter=SECONDS: open the current level from the home screen after a while, as a tap on Play would
		await get_tree().create_timer(float(args.enter)).timeout
		print("enter level")
		show_level(Save.d.level, [], 0, LevelGen.current(0))
	if args.has("sim_min"):
		print(SimEconomy.minerals(int(args.sim_min)))
		get_tree().quit()
		return
	if args.has("sim_hunt"):
		# sim_hunt=N [smart] [sloppy=P] [hunt_only=i] [sim_seed=S]: the hunt's five levels, N boards each
		print(SimEconomy.hunt_report(int(args.sim_hunt)))
	if args.has("sim_gulp"):
		# sim_gulp=N [smart] [sloppy=P]: the plesiosaur's hunt played N times
		print(SimEconomy.gulp_report(int(args.sim_gulp)))
		get_tree().quit()
		return
	if args.has("sim_maiden"):
		# sim_maiden=N [moves=M] [smart]: the Fire Maiden's chase played N times (tests/sim_economy.gd)
		print(SimEconomy.maiden_report(int(args.sim_maiden), int(args.get("moves", "-1"))))
		get_tree().quit()
		return
	if args.has("sim_boss"):
		# sim_boss=N: the first mine's boss fought N times by the autoplayer (tests/sim_economy.gd)
		print(SimEconomy.boss_report(int(args.get("area", 0)), int(args.sim_boss)))
		get_tree().quit()
	if args.has("sim_gen"):
		# sim_gen=N: N generated levels per depth played inside the board model: wins, moves, ore (tests/sim_economy.gd)
		print(SimEconomy.gen_report(int(args.sim_gen), int(args.get("area", 0))))
		get_tree().quit()
	if args.has("sim"):
		# sim=N: N levels per depth played inside the board model, stones broken per colour (tests/sim_economy.gd)
		print(SimEconomy.report(int(args.sim)))
		get_tree().quit()
		return
	if args.has("bake_boot"):
		# the loading screen's stone as a flipbook: one full turn in FRAMES pictures, a sheet of 8 per row,
		# so the loading screen shows it without any 3D (nothing to compile while it is up)
		var studio := SpecStudio.make(Boot.CELL, Viewport.MSAA_4X, true)
		add_child(studio.vp)
		studio.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var stone: Dictionary = Boot.STONE.duplicate()
		stone.id = Boot.seed_v
		stone.astra_seed = Boot.seed_v
		var piv: Node3D = await studio.show_async(Spec.of_stone(stone))
		await get_tree().create_timer(1.0).timeout
		var sheet := Image.create(Boot.CELL * 8, Boot.CELL * ceili(Boot.FRAMES / 8.0), false, Image.FORMAT_RGBA8)
		for i in Boot.FRAMES:
			piv.rotation = Vector3(0.12, Boot.yaw_at(i), 0)
			for k in 2:
				studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
				await RenderingServer.frame_post_draw
			var img := studio.vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(0, 0, Boot.CELL, Boot.CELL), Vector2i((i % 8) * Boot.CELL, (i / 8) * Boot.CELL))
		sheet.save_png(ProjectSettings.globalize_path(Boot.SHEET))
		print("baked boot flipbook")
		get_tree().quit()
	if args.has("bake_thumbs"):
		# render every machine's picture once and save it into the project (Spec.BAKED)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/thumbs"))
		var ids := ["hammer", "rig", "tbm", "deep"]
		for e in Data.EQUIP: ids.append(e.id)
		# bake_thumbs=lens,vent: only those
		if String(args.bake_thumbs) != "1":
			ids = Array(String(args.bake_thumbs).split(","))
		for id in ids:
			var got := [null]
			Spec.thumb({machine = id, bake = true}, func(t: Texture2D): got[0] = t)
			while got[0] == null: await get_tree().process_frame
			(got[0] as Texture2D).get_image().save_png(ProjectSettings.globalize_path(Spec.BAKED % id))
			print("baked ", id)
		get_tree().quit()
	if args.has("stress"):
		# stress=N: build N random finds one after another and print the diagnostics log
		await get_tree().create_timer(2.0).timeout
		for i in int(args.stress):
			var st := Stones.roll(randi() % 1000000, randi() % Data.AREAS.size(), randf() * 2.0, randi() % 4)
			if randf() < 0.3: st.legend = true
			var p := await SpecStudio.build_async(Spec.of_stone(st))
			if p: p.free()
		print(Diag.text())
		get_tree().quit()
	if args.has("hitch"):
		_hitch(float(args.hitch))
	if args.has("perf"):
		_perf(int(args.perf))

func _setup_glow() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(4, 0.3)
	we.environment = env
	add_child(we)

func _swap(n: Node) -> void:
	if screen: screen.queue_free()
	screen = n
	add_child(n)
	# achievements done since the last screen: a toast each time one is noticed (not over a board)
	if not n is Level and Reveal.chips_max == 0: Awards.check.call_deferred()   # no award toast over a showcase card
	if Reveal.chips_max > 0 and n is CanvasItem: (n as CanvasItem).visible = false   # the showcase: the card alone, its glow whole
	Diag.where = n.get_script().get_global_name() if n.get_script() else String(n.name)
	# a boss fight has started its own theme while mounting
	if n is Level and (n as Level).model.boss_on(): return
	Sfx.music("level" if n is Level else "home", n is Cabinet3D)

## the loading screen over everything; the home screen appears under it as it fades
func _boot() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var b := Boot.new()
	if args.has("boot_seed"): b.set_meta("hold", true)
	layer.add_child(b)
	b.done.connect(func():
		show_home()
		_settle())
	b.tree_exited.connect(layer.queue_free)

## (14.11) what a close left behind, settled at the start: a level left by closing the game is lost (a life, the
## streak); a beaten boss's hoard whose crystal was not picked comes again; stones earned and never kept or sold open
## again. Each of these lived only on its screen and was lost with it
func _settle() -> void:
	if Coach.off: return
	if bool(Save.d.in_level):
		Save.d.in_level = false
		Save.tick_lives()
		Save.d.streak = 0
		Save.d.lives = maxi(0, Save.d.lives - 1)
		if not Save.d.life_at: Save.d.life_at = Save.now_ms()
		Save.persist()
		Ov.toast("The level you left counts as a loss: −1 life")
	if int(Save.d.hoard_due) < 0 and Save.d.owed.is_empty(): return
	await get_tree().create_timer(1.2).timeout
	var ha := int(Save.d.hoard_due)
	if ha >= 0 and ha < Data.AREAS.size() and Data.AREAS[ha].has("boss"):
		var hs := await Hoard.pick(ha)
		Save.d.hoard_due = -1
		Save.owe(hs)
		Save.persist()
		Ov.close(false)
	elif ha >= 0:
		Save.d.hoard_due = -1
		Save.persist()
	if Save.d.owed.size():
		await GeodeOpen.run((Save.d.owed as Array).duplicate(true), {title = "Left unopened", short = (Save.d.owed as Array).size() == 1})

func show_home() -> void:
	# a newcomer does not start on the empty mine: the prologue's cave-in first (docs/onboarding.md)
	if _prologue_due():
		show_level(0, [], 0, Level.PROLOGUE)
		return
	var h := Home.new()
	_swap(h)
	h.play.connect(func(n: int, pre: Array, dl: int): show_level(n, pre, dl, LevelGen.current(dl)))
	h.go.connect(go)

## back to a mine already dug, or on to the furthest one (the Mines tab): its own ore, veins and depths come back
func _go_mine(a: int) -> void:
	var sold := Save.open_mine(a)
	Save.persist()
	show_home()
	Ov.toast("Back in %s" % Data.AREAS[a].n + (" · leftover ore sold for %s" % UI.coins(sold) if sold else ""))
	Stones.tell_legends(self)

## the Cabinet tab: a room to turn round in (`weather=rain|moon|storm` - that night)
func open_cabinet(preview: String = "") -> void:
	var room := Cabinet3D.new()
	room.weather = preview if not preview.is_empty() else String(args.get("weather",""))
	_swap(room)
	room.go.connect(go)

func go(id: String) -> void:
	match id:
		"map":
			# (24.12: the night sky, a constellation for each mine reached, or the list of banners, as the player chose;
			# `mines_old`: the list anyway)
			if not args.has("mines_old") and not bool(Save.d.get("mines_list", false)):
				var sky := MinesSky.new()
				_swap(sky)
				sky.go.connect(go)
				sky.pick.connect(_go_mine)
				sky.view.connect(_mines_view)
				sky.replay.connect(func(a: int) -> void:
					_replay_from = "map"
					_replay_boss(a))
				return
			var mn := Mines.new()
			_swap(mn)
			mn.go.connect(go)
			mn.pick.connect(_go_mine)
			mn.view.connect(_mines_view)
		"home": show_home()
		"atlas":
			var at := Atlas.new()
			_swap(at)
			at.go.connect(go)
			at.replay.connect(_replay_boss)
		"museum": open_cabinet()
		"stones":
			var m := Museum.new()
			_swap(m)
			m.go.connect(go)
		"maiden": _play_maiden()
		"hunt": play_hunt()
		"awards":
			var aw := Awards.new()
			_swap(aw)
			aw.go.connect(go)

func show_level(n: int, pre: Array, dl: int, level: Dictionary = {}) -> void:
	var lv := Level.new()
	_swap(lv)
	lv.finished.connect(_on_level_finished)
	# (14.11) a level being played: left by closing the game it counts as lost, a life and the streak, as the Leave
	# button does — not a free retry (the prologue and the Fire Maiden's chase cost no life either way)
	if level != Level.PROLOGUE and not level.get("maiden", false) and not level.get("gulp", false) and not level.has("hunt_lv") and not Coach.off:
		Save.d.in_level = true
		Save.persist()
	lv.start(n, pre, dl, level)
	if args.has("specials"):
		# for a look: one of each special on the second row
		var row := 1
		for k in ["rh", "rv", "bomb", "drill", "orb"].size():
			var g: BoardModel.Gem = lv.model.G[row][k + 1]
			if g:
				g.sp = ["rh", "rv", "bomb", "drill", "orb"][k]
				g.t = -1
		lv.board.rebuild(lv.model)
	if args.has("strike"):
		# for a look: a booster (`booster=pick|bore_h|bore_v|pan`, the pickaxe if none) on cell r,c a moment after the board has settled
		await get_tree().create_timer(1.5).timeout
		var rc := String(args.strike).split(",")
		lv.booster = String(args.get("booster", "pick"))
		lv.busy = false
		if lv.booster == "pan": lv._use_pan()
		else: lv._use_booster(int(rc[0]), int(rc[1]))
	if args.has("lab"):
		_lab(lv, String(args.lab))
	if args.has("autoplay"):
		_autoplay(lv, int(args.autoplay))
	if args.has("finale"):
		# for a look: the level won as it stands - the specials left go off, then the moves left (`specials` puts some)
		await get_tree().create_timer(1.5).timeout
		lv.busy = true
		lv.model.over = true
		await lv._finale()
		print("finale done, coins ", lv.model.coins_won, ", specials left ",
			lv.model.G.reduce(func(n: int, row: Array) -> int: return n + row.filter(func(g) -> bool: return g != null and g.sp != "").size(), 0))
	if args.has("win"):
		# jump to the end of the level: the find dug out, a geode stone waiting
		await get_tree().create_timer(1.5).timeout
		if not lv.model.find.is_empty():
			lv.model.find.done = true
			lv.model.find.integ = 92
		lv.model.bonus.append(Stones.roll(Save.next_uid(), Save.area(), 0.6, 0))
		lv.model.over = true
		lv._win()

func _hoard_demo() -> void:
	await get_tree().create_timer(float(args.get("ui_after", "1"))).timeout
	var hs := await Hoard.pick(Save.area())
	Reveal.new().show_stone(hs)

## a beaten boss fought again from the atlas: the fight is that mine's (its board, frame, music), so the mine is
## switched for it and switched back after (Save.d.area_back brings it back if the game closes mid-fight)
var _replay := -1
var _replay_tier := 1
var _replay_from := "atlas"   # the screen the fight was asked for on: back to it after
func _replay_boss(a: int) -> void:
	Save.tick_lives()
	if Save.d.lives <= 0:
		Ov.toast("No lives: next in %d min" % Save.minutes_to_life())
		return
	_replay = a
	_replay_tier = mini(Awards.TIERS, Awards.tier_of(a) + 1)
	Save.d.area_back = Save.d.area
	Save.d.area = a
	Save.persist()
	show_level(Save.d.level, [], Data.depths(a).size(), LevelGen.boss_fight(a, _replay_tier))
	if _replay_tier > 1:
		# (27.11: and he tells less of what is coming — II: no cells outlined, III: not even when)
		Ov.toast("%s %s: more health, fewer moves, %s" % [Awards.TIER_N[_replay_tier], Data.AREAS[a].boss.n, "no warnings where he strikes" if _replay_tier == 2 else "no warnings where or when"])

## the Mines tab's other look (the sky / the list), kept
func _mines_view() -> void:
	Save.d.mines_list = not bool(Save.d.get("mines_list", false))
	Save.persist()
	go("map")

## the prologue plays once, for a new game in the first mine (`prologue` shows it anyway; test runs go without it)
func _prologue_due() -> bool:
	if args.has("prologue") and not Save.told("prologue"): return true
	if Coach.off or Save.told("prologue") or Save.area() != 0 or int(Save.d.level) > 1: return false
	for w in Save.d.dwins:
		if int(w) > 0: return false
	return true

## the Fire Maiden's chase (Level.MAIDEN, docs/fire-maiden.md): in Old Adit's gold whatever mine you are in (the mine
## is switched for the chase, as for a boss replayed), no life spent; once a week
var _maiden_back := -1
func _play_maiden(card := true) -> void:
	# her card first: who she is and how to catch her
	if card: await _maiden_intro()
	if not _maiden_go: return
	_maiden_back = Save.d.area
	Save.d.area_back = Save.d.area
	Save.d.area = 0
	Save.d.maiden_day = int(Time.get_unix_time_from_system() / 86400.0)
	Save.persist()
	show_level(Save.d.level, [], 0, Level.MAIDEN)

var _maiden_go := true
func _maiden_intro() -> void:
	_maiden_go = false
	MaidenCard.show(["She leaps out of the prospectors' fire and dances. Wherever she lands, the stone turns to gold."],
		"",
		[["Dance!", "green", func():
			_maiden_go = true
			Ov.close()], ["Not now", "dark", func(): Ov.close()]])
	await Ov.closed

## the plesiosaur's hunt (Level.GULP): the fight for the find he swallowed; its light is the find's own colour
func play_hunt() -> void:
	var def: Dictionary = Level.GULP.duplicate(true)
	for st: Dictionary in Save.d.coll:
		if st.get("gulp", false): def.glow = Data.rarity_color(int(st.get("tier", 1))).lerp(Color.WHITE, 0.35)
	if args.has("gulp_stage"): def.gulp_cfg = {stage0 = int(args.gulp_stage)}      # a test key: the board it starts on (0..2)
	if args.has("gk"):
		# gk=kelp_every:0/1/1,moves:30: the rules' numbers tried without touching the code (as in sim_gulp)
		var gcfg: Dictionary = def.get("gulp_cfg", {})
		for kv in String(args.gk).split(","):
			var v := kv.get_slice(":", 1)
			gcfg[kv.get_slice(":", 0)] = Array(v.split("/")).map(func(x: String) -> float: return float(x)) if "/" in v else float(v)
		def.gulp_cfg = gcfg
	if args.has("gulp_at"): def.gulp_cfg = (def.get("gulp_cfg", {}) as Dictionary).merged({start = float(args.gulp_at)})    # a test key: where the lump starts (0 mouth .. 1 belly)
	show_level(Save.d.level, [], 0, def)

## The hunt (HuntRibbon: three levels, a geode - a reward and the save point, two levels, the plesiosaur): the card's
## button plays what comes next. Save.d.hunt = {won: fights won 0..5, geode: opened, lost: the last one lost}
var _hunt_lv := -1
func hunt_next() -> void:
	var hs := HuntRibbon.state()
	if not Save.d.has("hunt"): Save.d.hunt = {won = 0, geode = false, lost = false, clean = true}
	Save.d.hunt.lost = false
	if HuntRibbon.at_geode(hs):
		await _hunt_geode()
		return
	if int(hs.won) >= HuntRibbon.FIGHTS - 1:
		play_hunt()
		return
	Save.tick_lives()
	if Save.d.lives <= 0:
		Ov.toast("No lives: next in %d min" % Save.minutes_to_life())
		return
	_hunt_lv = int(hs.won)
	# the cove's boards whatever mine you are in (switched back after, as for a boss replayed)
	if int(Save.d.area_back) < 0: Save.d.area_back = Save.d.area
	Save.d.area = 2
	Save.persist()
	var H: Dictionary = LevelGen.HUNT[_hunt_lv]
	show_level(Save.d.level, [], int(H.dl), LevelGen.hunt_level(_hunt_lv, randi()))

## halfway: a geode washed up (a deep cove's luck) - and the save point
func _hunt_geode() -> void:
	var st := Stones.roll(Save.next_uid(), 2, 2.2, Data.depths(2).size() - 1)
	Save.owe(st)
	Save.d.hunt.geode = true
	Save.persist()
	await GeodeOpen.run([st], {title = "Washed up on the hunt", short = true})
	Ov.panel("A save point", "Lose from here on and the hunt picks up at this geode, not from the start.", [
		["Hunt on", "green", func():
			Ov.close()
			hunt_next()],
		["Later", "dark", func():
			Ov.close()
			go("stones")]])

## a hunt level over: a step along the ribbon, or back to the start (or to the geode, once it is opened)
func _hunt_level_done(res: Dictionary) -> void:
	var i := _hunt_lv
	_hunt_lv = -1
	if int(Save.d.area_back) >= 0:
		Save.d.area = int(Save.d.area_back)
		Save.d.area_back = -1
	if not Save.d.has("hunt"): Save.d.hunt = {won = 0, geode = false, lost = false, clean = true}
	if res.won:
		Save.d.hunt.won = maxi(int(Save.d.hunt.won), i + 1)
		Save.d.hunt.lost = false
	else:
		Save.d.hunt.lost = true
		Save.d.hunt.clean = false        # (Never Let Go: the whole hunt without a loss)
		Save.d.hunt.won = 3 if bool(Save.d.hunt.get("geode", false)) else 0
	Save.persist()
	if res.won:
		if not (res.get("stone", {}) as Dictionary).is_empty(): await GeodeOpen.run([res.stone], {title = "Your find", short = true})
		await GeodeOpen.run(res.get("bonus", []))
	var hs := HuntRibbon.state()
	var later := ["Later", "dark", func():
		Ov.close()
		go("stones")]
	var go_on := func():
		Ov.close()
		hunt_next()
	var coins := int(res.get("coins", 0)) if res.won else 0
	if not res.won:
		_hunt_card("It slipped away", HuntRibbon.line_text(hs), 0, ["Hunt again", "green", go_on], later)
	elif HuntRibbon.at_geode(hs):
		_hunt_card("Halfway", "Something washed up in his wake: a geode, and a save point.", coins, ["Open the geode", "gold", go_on], later)
	elif int(hs.won) >= HuntRibbon.FIGHTS - 1:
		_hunt_card("He is close", "The water stirs: the plesiosaur himself.", coins, ["Face the plesiosaur", "ruby", go_on], later)
	else:
		_hunt_card("On his trail", "The water still ripples where he went.", coins, ["Hunt on", "green", go_on], later)

## the window after a hunt level: where the hunt stands on its own ribbon (the one on the swallowed find's card),
## a line, the coins as a badge, and the way on
func _hunt_card(title: String, line: String, coins: int, on: Array, later: Array) -> void:
	var v := Ov.card()
	v.add_child(UI.title(title, 22))
	v.add_child(HuntRibbon.new())
	v.add_child(Ov.text(line, 14))
	if coins > 0:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(_res_chip("coin", coins))
		v.add_child(h)
	v.add_child(Ov.btn(on[0], on[1], on[2]))
	v.add_child(Ov.btn(later[0], later[1], later[2]))

## the plesiosaur beaten: the find back, his mark on it, coins and a geode of the cove's best luck
const HUNT_COINS := 1200
## won: the find is the player's again (its card as any stone's, and his mark on it); lost: it stays his, to be hunted again
func _hunt_done(res: Dictionary) -> void:
	var back := {}
	var coins := 0
	if not res.won and Save.d.has("hunt"):
		# back to the save point (the geode opened) or to the start
		Save.d.hunt.lost = true
		Save.d.hunt.clean = false
		Save.d.hunt.won = 3 if bool(Save.d.hunt.get("geode", false)) else 0
		Save.persist()
	if res.won:
		for st: Dictionary in Save.d.coll:
			if st.get("gulp", false):
				st.erase("gulp")
				st.gulped = true      # (it has been in his belly: a mark for later - its own trait, an award)
				back = st
		# the hunt's one award: all six fights in a row, not one lost
		if bool((Save.d.get("hunt", {}) as Dictionary).get("clean", true)): Awards.once("hunt_clean")
		Save.d.erase("hunt")
		coins = HUNT_COINS * Data.mine_k(2)
		Save.d.coins += coins
		var st := Stones.roll(Save.next_uid(), 2, 3.0, Data.depths(2).size() - 1)
		Save.owe(st)
		Save.persist()
		Sfx.play("coin")
		await GeodeOpen.run([st], {title = "From the plesiosaur's belly", short = true})
	if res.won:
		Ov.panel("He gave it back!", (("Your %s is yours again - a little wet." % Stones.name_of(back)) if not back.is_empty() else "The plesiosaur coughed it up and went under.") + " +%s coins." % UI.fmt(coins), [
			["To the stones", "green", func():
				Ov.close()
				go("stones")]])
	else:
		Ov.panel("It went down", "The light went out in his belly. He is still out there - and so is your find.", [
			["Hunt again", "green", func():
				Ov.close()
				hunt_next()],
			["Later", "dark", func():
				Ov.close()
				go("stones")]])

func _maiden_done(res: Dictionary) -> void:
	Save.d.area = int(Save.d.area_back)
	Save.d.area_back = -1
	Save.d.coins += int(res.coins)
	Save.owe(res.stone)
	if int(res.caught) > 0: Awards.once("maiden_caught")      # (her figure in the Mines sky)
	Save.persist()
	if not (res.stone as Dictionary).is_empty():
		await GeodeOpen.run([res.stone], {title = "Where she danced", short = true})
	var all := int(res.caught) >= BoardModel.MAIDEN_CATCH
	var got := HBoxContainer.new()
	got.alignment = BoxContainer.ALIGNMENT_CENTER
	got.add_child(_res_chip("coin", int(res.coins)))
	MaidenCard.show(["Caught all five times! She left her gold where she danced." if all else
		"Caught %d of %d times. She ran off laughing - but the gold is yours." % [int(res.caught), BoardModel.MAIDEN_CATCH]],
		"%d gold stones broken. She'll dance again in a week." % int(res.gold),
		[["Continue", "green", func(): Ov.close()]], got)
	await Ov.closed
	go("awards")

func _on_level_finished(res: Dictionary) -> void:
	Save.d.in_level = false
	if res.get("gulp", false):
		_hunt_done(res)
		return
	if _hunt_lv >= 0:
		await _hunt_level_done(res)
		return
	if res.get("maiden", false):
		await _maiden_done(res)
		return
	if res.get("prologue", false):
		# dug out: the camera rises through the mine to the one with the lantern (Home.rise)
		Save.tell("prologue")
		# (lost - hardly possible with its moves - the mine opens plainly)
		Home.rise = res.won
		show_home()
		return
	if _replay >= 0:
		await _replay_done(res)
		return
	Save.level_played(res.won, int(res.get("depth", 0)))
	if not res.get("boss", false):
		var mined: Dictionary = res.get("mined", {})
		MineView.last_result = {area = Save.area(), won = res.won, k = int(res.get("depth", 0)), iron = int(mined.get("iron", 0)), ore = int(mined.get("ore", 0))}
	if res.get("boss", false) and not res.won:
		Save.d.boss_tries[Save.area()] += 1
	if res.won and res.get("boss", false): Save.d.hoard_due = Save.area()   # (closed before a crystal is picked, the hoard comes again)
	Save.persist()
	if res.won:
		if res.get("boss", false):
			# the boss's hoard: nine geodes, one to keep
			var hs := await Hoard.pick(Save.area())
			Save.d.hoard_due = -1
			Save.owe(hs)
			Save.persist()
			Ov.close(false)
			await GeodeOpen.run([hs], {title = "From the hoard of %s" % String(Data.AREAS[Save.area()].boss.n), short = true})
		if not res.stone.is_empty():
			# the find dug out on the board: the same opening as a geode's, one tap
			await GeodeOpen.run([res.stone], {title = "Your find", short = true})
		await GeodeOpen.run(res.bonus)
		await _win_card(res)
		# a boss beaten for the first time: its portrait frame (Profile)
		if res.get("boss", false): await ProfileCard.award_frame(Save.area())
	show_home()

func _replay_done(res: Dictionary) -> void:
	var a := _replay
	_replay = -1
	Save.d.area = int(Save.d.area_back)
	Save.d.area_back = -1
	# (a replay pays coins only: what its board freed is not shown, so not owed either)
	Save.paid((res.get("stone", {}) as Dictionary).get("id", -1))
	for b: Dictionary in res.get("bonus", []): Save.paid(b.get("id", -1))
	Save.persist()
	if res.won:
		var bt: Array = Save.d.boss_tier
		while bt.size() <= a: bt.append(0)
		var was := Awards.tier_of(a)
		bt[a] = maxi(int(bt[a]), _replay_tier)
		Save.persist()
		await _replay_card(a, was, _replay_tier, int(res.coins))
	Atlas.start_area = -1
	var back := _replay_from
	_replay_from = "atlas"
	go(back)

## (25.12, the user) after a boss is beaten again: its medallion as in the window before the fight, the ruby just won
## dropping into its socket — the rubies say which of the three it was. was: the rubies before this fight
func _replay_card(a: int, was: int, tier: int, coins: int) -> void:
	var v := Ov.card(300)
	v.add_theme_constant_override("separation", 10)
	var md := BossMedal.new(a)
	md.shown = mini(was, Awards.TIERS)
	md.custom_minimum_size = Vector2(158, 164)
	md.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(md)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.add_child(UI.title(String(Data.AREAS[a].boss.n), UI.NAME))
	var won := tier > was
	tv.add_child(Ov.text("Bows to you at last" if tier >= Awards.TIERS and won else "Beaten again", UI.TEXT, Kit.DIM))
	v.add_child(tv)
	v.add_child(Kit.rule(180))
	var got := HBoxContainer.new()
	got.alignment = BoxContainer.ALIGNMENT_CENTER
	got.add_child(_res_chip("coin", coins))
	v.add_child(got)
	v.add_child(Ov.btn("Continue", "green", func(): Ov.close()))
	if won:
		get_tree().create_timer(0.55).timeout.connect(func() -> void:
			if is_instance_valid(md): md.land())
	await Ov.closed

## the end-of-level card: coins, iron and ore as the kit's badges, the win streak with the specials it gives
func _win_card(res: Dictionary) -> void:
	var v := Ov.card()
	v.add_child(UI.title("Level %d complete!" % res.n, 22))
	if res.get("boss", false):
		var WB: Dictionary = Data.AREAS[Save.area()].boss
		v.add_child(Ov.text(String(WB.get("after", "%s is beaten. The way to the next mine is open." % WB.n))))
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 18)
	line.add_child(_res_chip("coin", int(res.coins)))
	var mined: Dictionary = res.get("mined", {})
	if int(mined.get("iron", 0)): line.add_child(_res_chip("iron", int(mined.iron)))
	if int(mined.get("ore", 0)): line.add_child(_res_chip("ore", int(mined.ore)))
	v.add_child(line)
	if Save.d.streak >= 1:
		v.add_child(Kit.rule(200))
		v.add_child(streak_row(Save.d.streak))
	else:
		v.add_child(Ov.text("Iron sinks the shaft deeper, %s fits out the mine." % String(Data.ore(Save.area()).n).to_lower()))
	var go := Ov.btn("Continue", "green", func(): Ov.close())
	v.add_child(go)
	await Ov.closed

## "+N" after a resource's badge, as in the top bar
static func _res_chip(kind: String, n: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var ic := Kit.res_icon(kind, 30)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	h.add_child(Kit.label("+" + UI.fmt(n), 20, UI.figure, Kit.AMBER))
	return h

## the win streak in one short line: the count, then the specials the next level starts with as the board draws
## them; before the first gift, how many wins are left for it
static func streak_row(streak: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var t := Kit.label("Win streak %d" % streak, 17, UI.display, Kit.AMBER)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var free := Data.streak_free(streak)
	var sps := []
	var say := ""
	if free.is_empty():
		var left := int(Data.STREAK_AT.rocket) - streak
		say = "%s more and the level starts with" % ("1 win" if left == 1 else "%d wins" % left)
		sps = ["rh"]
	else:
		say = "The next level starts with"
		for p in Data.PRE:
			if p.id in free: sps.append(String(p.sp[0]))
	h.add_child(Kit.label(say, 13, UI.body, Kit.CREAM))
	for sp: String in sps:
		var ic := UI.icon(34, func(ci: Control): BoardSprites.draw(ci, BoardSprites.tex(sp), Vector2(17, 17), 34))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ic)
	return v

## hitch=SECONDS: watch every frame for that long, log the slow ones (wall time and script time), then quit
func _hitch(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var n := 0
	var sum := 0.0
	var worst := 0.0
	var slow := 0
	var proc_sum := 0.0
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var pr := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		n += 1
		sum += ms
		proc_sum += pr
		worst = maxf(worst, ms)
		if ms > 20.0:
			slow += 1
			print("hitch at %.2f s: frame %.1f ms, script %.1f ms, objects %d, draws %d" % [(Time.get_ticks_msec() - t0) / 1000.0, ms, pr,
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("hitch summary: %d frames, avg %.1f ms, script avg %.2f ms, worst %.1f ms, slow %d, objects %d, nodes %d" % [n, sum / n, proc_sum / n, worst, slow,
		Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()

## lab=<what>: a special set off in the middle of the board a moment after it settles, to film it frame by frame
## (`shot=... frames=N every=S`): rh, rv, bomb, drill, orb (a single special), or two side by side swapped together:
## rh+rv, bomb+rh, bomb+bomb, orb+bomb, orb+orb, drill+bomb...
func _lab(lv: Level, what: String) -> void:
	await get_tree().create_timer(1.6).timeout
	while lv.busy: await get_tree().create_timer(0.05).timeout
	var r := lv.model.R / 2
	var c := lv.model.C / 2 - 1
	var sps := what.split("+")
	for i in sps.size():
		var g: BoardModel.Gem = lv.model.G[r][c + i]
		if g == null: return
		g.sp = sps[i]
		g.t = -1
		g.ore = ""
		lv.board.convert_gem(g.id, g.sp)
	await get_tree().create_timer(0.5).timeout
	if sps.size() == 1: lv._on_tap(r, c)
	else: lv._on_swipe(r, c, r, c + 1)

## plays a few moves by itself, for screenshots of a level in motion
func _autoplay(lv: Level, turns: int) -> void:
	await get_tree().create_timer(1.2).timeout
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in turns:
		while lv.busy: await get_tree().create_timer(0.1).timeout
		if lv.model.over: return
		# `smart`: the moves the smart autoplayer would make (tests/sim_economy.gd), to see a level played for its goals
		var mv: Array = SimEconomy._choose_smart(lv.model, rng) if args.has("smart") else lv.model.find_move()
		if mv.is_empty(): return
		if mv[0] == mv[2] and mv[1] == mv[3]: lv._on_tap(mv[0], mv[1])
		else: lv._on_swipe(mv[0], mv[1], mv[2], mv[3])
		await get_tree().create_timer(0.3).timeout

## perf=N: open N reveals in a row and log every frame slower than 20 ms (hitches while a specimen loads)
func _perf(n: int) -> void:
	await get_tree().create_timer(2.0).timeout
	var worst := 0.0
	for i in n:
		Reveal.new().show_stone(Stones.roll(100 + i * 7, Save.area(), 0.8, 1))
		var t0 := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		while Time.get_ticks_msec() - t0 < 1500:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			worst = maxf(worst, ms)
			if ms > 20.0: print("perf hitch: stone %d at +%d ms: %.1f ms" % [i, Time.get_ticks_msec() - t0, ms])
		Ov.close()
	print("perf worst frame: %.1f ms" % worst)
	get_tree().quit()

## `shot=user://x.png after=S`; with `frames=N every=S` a strip of N shots (x_0.png, x_1.png...) to see a motion
func _take_shot() -> void:
	await get_tree().create_timer(float(args.get("after", "3"))).timeout
	if args.has("text_audit"): TextAudit.run(get_tree().root, String(args.text_audit) == "all")
	var n := int(args.get("frames", "1"))
	for i in n:
		if i > 0: await get_tree().create_timer(float(args.get("every", "0.1")), true, false, true).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path: String = args.shot if n == 1 else String(args.shot).get_basename() + "_%d.png" % i
		img.save_png(path)
		print("shot saved: ", ProjectSettings.globalize_path(path))
	get_tree().quit()
