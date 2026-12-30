extends Node
## The player's progress, kept in user://save.json. Same fields as the prototype's save.

signal changed

const PATH := "user://save.json"
## where this run keeps its progress: `-- save=NAME` plays on user://NAME.json instead (a fresh game, e.g. to walk
## through the start, leaves the real save alone)
var path := PATH
const LIFE_MS := 8 * 60 * 1000
const MAX_LIVES := 5
## the save's format; a save of another one is dropped
const VER := 2
## coins for each unit of a mine's own ore left over when the mine is done (a first guess)
const ORE_PRICE := 10

var d: Dictionary

func blank() -> Dictionary:
	var b := {
		ver = VER, level = 1, coins = 400, lives = 5, life_at = 0, area = 0,
		fe = 0, ore = 0, vein = [], rich = 0, au_v = 1, lseed = 1 + randi() % 999999, lrich = false, dwins = [],
		boss_tries = [0, 0, 0], boss_won = [false, false, false],
		built = [[], [], []], jstep = {}, boost = {pick = 2, bore_h = 2, bore_v = 2, pan = 2}, btold = ["pick"], pre = {rocket = 1, bomb = 1, orb = 0}, streak = 0,
		eq = {lift = 0, crush = 0, food = 0, vent = 0, lens = 0}, depth = [0, 0, 0], depth_sel = [0, 0, 0],
		# (14.11) what the game owes the player across a close: stones earned and not yet kept or sold (`owe`/`paid`),
		# the hoard of a boss beaten whose crystal was not picked (the mine's number), a level being played (left by a
		# close it counts as lost)
		owed = [], hoard_due = -1, in_level = false,
		jewels = [], seen = [], coll = [], sets = [], atlas = {}, area_back = -1, uid = 1000, lab = 0, mute = false, no_music = false,
		gem_style = "faceted", ore_look = "rendered", lock_style = "drawn", zone_style = "hewn",
		tut = [],
		# genes ever seen on a find (Awards.genes_of), and the find each first showed on (its niche on the awards
		# screen, the same summary as the atlas's best); gver 3 — the old finds read in
		genes = [], gfirst = {}, gver = 0,
		# the achievements (Awards): events counted as they happen, the ones noticed (toast given), the ones claimed,
		# rewards that are a thing to come (a series, a frame, a title), the last species found (Déjà vu)
		aw_ev = {}, aw_seen = [], aw_got = [], unlocks = [], aw_last = "", aw_sold = {}, aw_sig = [],
		# the highest tier each boss was beaten at (a replay from the atlas fights the next one)
		boss_tier = [],
		maiden_day = -100,   # the day the Fire Maiden last danced (once a week)
		# the mines: the furthest one reached, and what each mine left behind keeps till the player comes back to it
		# (its own ore, its veins, its wins by depth: open_mine)
		reached = 0, mines = {}, cabinet_events = [],
		# what grew on each stone whose card was built (Awards.saw_grown): id -> the growths' ids
		grown = {},
		# the profile (Profile): the frame, portrait and title worn (empty: the starter ones), and what earned was looked at
		prof = {}, prof_seen = [],
	}
	b.vein = fresh_veins(0)
	b.dwins = fresh_wins(0)
	_pad_areas(b)
	return b

## the lists kept per mine grow with the mines in the data (a save made before a mine was added gets its entries)
static func _pad_areas(x: Dictionary) -> void:
	var n := Data.AREAS.size()
	while x.built.size() < n: x.built.append([])
	while x.boss_tries.size() < n: x.boss_tries.append(0)
	while x.boss_won.size() < n: x.boss_won.append(false)
	while x.depth.size() < n: x.depth.append(0)
	while x.depth_sel.size() < n: x.depth_sel.append(0)

func _init() -> void:
	d = blank()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("save="): path = "user://%s.json" % a.substr(5)
	# (14.11) the save, else the one before it, else a write that was cut short: a save torn by the game being closed
	# mid-write must not start the game over
	# Which: the save if it reads; a whole side file (.tmp) is the newest — closed between its write and its rename;
	# the one before (.bak) only for a save that is there but torn. No save and no side file: a new game (a test save
	# deleted to start over must not come back from its .bak)
	var parsed = null
	var order := [path, path + ".tmp", path + ".bak"] if FileAccess.file_exists(path) else [path + ".tmp"]
	for p: String in order:
		if not FileAccess.file_exists(p): continue
		var got = JSON.parse_string(FileAccess.get_file_as_string(p))
		if got is Dictionary and got.has("coins"):
			parsed = got
			break
	if parsed != null:
		# a save from before ore replaced stars starts over: there are no players yet to keep it for
		if parsed is Dictionary and int(parsed.get("ver", 0)) == VER:
			for k in parsed:
				if d.has(k) and d[k] is Dictionary and parsed[k] is Dictionary:
					d[k].merge(parsed[k], true)
				else:
					d[k] = parsed[k]
			# (a save from before the 23.11 veins has no au_v: not the blank's)
			d.au_v = int(parsed.get("au_v", 0))
	# JSON brings numbers back as floats; the game counts in whole numbers
	for k in ["ver", "level", "coins", "lives", "life_at", "area", "fe", "ore", "rich", "lseed", "streak", "uid", "lab"]:
		d[k] = int(d[k])
	# the dynamite booster became the rock drill
	if d.boost.has("dyn"):
		d.boost.bore_h = int(d.boost.bore_h) + int(d.boost.dyn)
		d.boost.erase("dyn")
	for k in ["boost", "pre", "eq"]:
		for kk in d[k]:
			d[k][kk] = int(d[k][kk])
	for k in ["depth", "depth_sel"]:
		for i in d[k].size():
			d[k][i] = int(d[k][i])
	for i in d.dwins.size():
		d.dwins[i] = int(d.dwins[i])
	for i in d.boss_tries.size():
		d.boss_tries[i] = int(d.boss_tries[i])
	for v in d.vein:
		for i in v.size():
			v[i] = int(v[i])
	# the etched trait is gone (13.11: the damage of a careless dig shows instead): off the stones that had it
	for s: Dictionary in d.coll:
		if (s.get("traits", []) as Array).has("eroded"): (s.traits as Array).erase("eroded")
	for e: Dictionary in d.atlas.values():
		if e.has("best") and (e.best.get("traits", []) as Array).has("eroded"): (e.best.traits as Array).erase("eroded")
	_pad_areas(d)
	_mend_veins_23_11(d)
	# a mine that has grown deeper since the save was made: its new depths start with full veins
	var fv := fresh_veins(area())
	while d.vein.size() < fv.size(): d.vein.append(fv[d.vein.size()])
	while d.dwins.size() < fv.size(): d.dwins.append(0)
	# a boss fight replayed from the atlas switches the mine for the fight; closed during it, the game comes back here
	if int(d.area_back) >= 0:
		d.area = int(d.area_back)
		d.area_back = -1
	d.reached = maxi(int(d.reached), int(d.area))
	looks_to_board()

func _ready() -> void:
	# the atlas came after the collection: the stones already kept are its first entries
	# (here and not in _init: the achievements read the save by its global name, which is not there until this is made)
	if d.atlas.is_empty():
		for s in d.coll:
			note_find(s, int(s.get("area", 0)), int(s.get("dl", 0)))
	_mend_beasts()
	# (25.12) her figure in the sky: whoever has had the Fire Maiden's chase before it was written down whether she was caught
	if not d.has("sky_v"):
		d.sky_v = 1
		if int(d.get("maiden_day", -100)) >= 0 and int(d.aw_ev.get("maiden_caught", 0)) == 0: d.aw_ev["maiden_caught"] = 1
	_mend_tiers()
	_kintsugi_skulls()
	_astra_port()
	_astra_legends()
	_gene_table()
	_cove_labels(d)
	_renamed_awards()
	_gem_tints()
	# (23.11) the legendary finds priced before their effect's worth went with the furthest mine: once, each from its own
	if not d.get("leg_v", false):
		Stones.reprice_legends(-1, reached())
		d.leg_v = true
	# (23.11) has a legendary ever come to hand — one kept, or the atlas's best of a page (sold since)
	if not d.has("leg_any"):
		d.leg_any = (d.coll as Array).any(func(s: Dictionary) -> bool: return bool(s.get("legend", false))) 			or (d.atlas as Dictionary).values().any(func(e: Dictionary) -> bool: return bool((e.get("best", {}) as Dictionary).get("legend", false)))
	# the atlas' records by what the kept stones are worth now (mend_best)
	for aid: String in (d.atlas as Dictionary).keys(): mend_best(aid)

## (27.11) the kintsugi skull is the kintsugi legend now (SpecSkull.genes): one found before, as a plain coat, becomes
## legendary — its effect pinned, its tier and price as a legendary's. Once
func _kintsugi_skulls() -> void:
	if d.get("kin_skull", false): return
	d.kin_skull = true
	var n := 0
	for s: Dictionary in d.coll:
		if String(s.get("form", "")) != "skull" or String(s.get("skin", "")) != "kintsugi" or bool(s.get("legend", false)): continue
		s.legend = true
		s.fx = "kintsugi"
		s.tier = Stones.tier_of(String(s.sid), int(s.get("gi", 0)), true)
		s.value = Stones.price(s, int(s.get("area", 0)), int(s.get("dl", 0)))
		n += 1
	if n:
		print("save: ", n, " kintsugi skull(s) made legendary")
		persist()

## (21.12) Old Adit moved onto Astra's builders (Stones.astra_mark): the stones kept before, and the atlas's best of each
## page, are built by her now — each by its own seed, priced and weighed again the first time its card is built. Once
func _port_find(s: Dictionary) -> bool:
	# Old saves normally store only the seed. Capture its inclusion before
	# astra_mark replaces traits. A plant may also have an unused bug roll.
	var inclusion := {}
	var silkfall: bool = s.sid == "gypsum" and "sel_fall" in s.get("traits", [])
	if s.sid == "amber" and not s.has("astra") and s.get("form", "") != "skull":
		var old: Dictionary = s.get("fossil", s)
		if not old.has("sprig") and not old.has("bug"):
			old = SpecFlower.genes(int(s.id), "amber", s.get("traits", []), old)
		var key := "sprig" if old.has("sprig") else "bug"
		if old.has(key): inclusion[key] = old[key]
	if not Stones.astra_mark(s): return false
	if not inclusion.is_empty():
		if not s.has("fossil"): s.fossil = {}
		s.fossil.merge(inclusion)
	if silkfall: s.sel_fall = true
	return true

## (30.12) and the legendary finds kept, as each effect comes to Stones.ASTRA_LEGENDS: once an effect
func _astra_legends() -> void:
	if not d.has("astra_legends"): d.astra_legends = []
	var due := {}
	for fx: String in Stones.ASTRA_LEGENDS:
		if not fx in d.astra_legends:
			d.astra_legends.append(fx)
			due[fx] = true
	if due.is_empty(): return
	var n := 0
	var all: Array = (d.coll as Array) + (d.owed as Array)
	for e: Dictionary in (d.atlas as Dictionary).values():
		if e.has("best"): all.append(e.best)
	for s: Dictionary in all:
		if not bool(s.get("legend", false)) or s.has("astra") or not _port_find(s): continue
		n += 1
		for k: String in ["value0", "bolt_v"]: s.erase(k)   # (our lightning's swing: priced afresh by her stone)
	if n: print("save: ", n, " legendary find(s) moved onto Astra's stones")
	persist()

func _astra_port() -> void:
	# (22.12) by species, each once as it comes to AstraSpecies — and once more when her skull learns the mineral
	if not d.has("astra_ported"): d.astra_ported = ["quartz", "smoky", "amethyst", "fluorite", "garnet", "gold", "calcite", "pyrite",
		"alexandrite"] if d.get("astra_port", false) else []
	d.astra_port = true
	var due := {}
	for sid: String in AstraSpecies.LIST:
		for k: String in [sid, "skull:" + sid] if AstraSpecies.on_skull(sid) else [sid]:
			if not (d.astra_ported as Array).has(k):
				d.astra_ported.append(k)
				due[sid] = true
	if due.is_empty(): return
	if due.has("trilobite"): Awards.port_eyes(d)
	var n := 0
	for s: Dictionary in d.coll:
		if due.has(String(s.get("sid", ""))) and _port_find(s): n += 1
	for s: Dictionary in d.owed:
		if due.has(String(s.get("sid", ""))) and _port_find(s): n += 1
	for e: Dictionary in (d.atlas as Dictionary).values():
		if e.has("best") and due.has(String((e.best as Dictionary).get("sid", ""))) and _port_find(e.best as Dictionary): n += 1
	if n: print("save: ", n, " find(s) moved onto Astra's builders")
	persist()

## (22.12) the genes by group as the owner settled them (docs/astra-gene-matrix.md): gold's film is the Living tide, metals
## have no Anomaly, alexandrite no crust; a fluorite's coloured core is no Phantom (told only by the build: Awards.saw_astra,
## at its next card). The records of the stones known go by it; prices and awards stay. Once
const GENE_GONE := {gold = ["anomaly"], pyrite = ["anomaly"], alexandrite = ["crust"]}
func _gene_table() -> void:
	if d.get("gene_table", false): return
	d.gene_table = true
	var recs: Dictionary = d.get("astra_g", {})
	var known: Array = (d.coll as Array).duplicate()
	for e: Dictionary in d.atlas.values():
		if e.has("best"): known.append(e.best)
	known.append_array(d.get("gfirst", {}).values())
	for s: Dictionary in known:
		var k := str(int(s.get("id", 0)))
		if recs.has(k) and String(s.get("form", "")) != "skull": recs[k] = _by_table(String(s.sid), recs[k])
	for sid: String in d.get("seen_g", {}): d.seen_g[sid] = _by_table(sid, d.seen_g[sid])
	(d.get("seen_g", {}).get("fluorite", {}) as Dictionary).erase("phantom")

# Old cut stones can still draw their badges from astra_g. Keep the
# ammolite colour for Dragon's Palette before dropping the subtitle.
static func _cove_labels(save: Dictionary) -> void:
	if save.get("cove_labels", false): return
	for entry: Variant in save.get("astra_g", {}).values():
		if not entry is Dictionary: continue
		var rec: Dictionary = entry
		for key: String in ["ammolite","living_tide","atypical","druzy","phantom","twin"]:
			if not rec.get(key) is String: continue
			var label := String(rec[key])
			if not label.contains(" · "): continue
			if key == "ammolite" and String(rec.get("_fire","")).is_empty():
				var fire := label.get_slice(" · ",1).get_slice(" ",0).to_lower()
				if fire not in ["red","green","blue","violet"]: continue
				rec._fire = fire
			rec[key] = label.get_slice(" · ",0)
	save.cove_labels = true

## (22.12) an achievement renamed: what is kept by its name goes with it (claimed stays claimed)
const AWARD_NAMES := {"Matryoshka": "Hopper"}
func _renamed_awards() -> void:
	for was: String in AWARD_NAMES:
		for l: Array in [d.get("aw_got", []), d.get("aw_seen", [])]:
			if l.has(was): l[l.find(was)] = AWARD_NAMES[was]
		if (d.tut as Array).has("say:" + was) and not (d.tut as Array).has("say:" + AWARD_NAMES[was]): d.tut.append("say:" + AWARD_NAMES[was])

## (22.12, owner) gem colours that came off the wheel almost black, or red instead of orange: [species, her colour, what it
## was]. The gems cut before take the colour as it is now (AstraSpecies tints)
const GEM_WAS := [["garnet", "Wine", 0x7a1426], ["garnet", "Hessonite", 0xc8662a], ["garnet", "Spessartine", 0xe0661f],
	["smoky", "Smoky", 0x6e5a48], ["calcite", "Fig", 0x8a4a6a], ["alexandrite", "Blue-green", 0x1f8f8a]]
func _gem_tints() -> void:
	var known: Array = (d.coll as Array).duplicate()
	for e: Dictionary in d.atlas.values():
		if e.has("best"): known.append(e.best)
	for s: Dictionary in known:
		var g: Array = s.get("gem_col", [])
		if g.size() < 3: continue
		for w: Array in GEM_WAS:
			if String(s.get("sid", "")) != w[0]: continue
			var was := Color.hex((int(w[2]) << 8) | 0xff).srgb_to_linear()
			if absf(float(g[0]) - was.r) + absf(float(g[1]) - was.g) + absf(float(g[2]) - was.b) > 0.004: continue
			var now: Color = (AstraSpecies.tint(w[0], w[1]) as Color).srgb_to_linear()
			g[0] = snappedf(now.r, 0.001)
			g[1] = snappedf(now.g, 0.001)
			g[2] = snappedf(now.b, 0.001)
			break

func _by_table(sid: String, rec: Dictionary) -> Dictionary:
	var out := {}
	for k: String in rec:
		if k in (GENE_GONE.get(sid, []) as Array): continue
		if k == "irid" and sid == "gold": out["living_tide"] = "Living tide" if rec[k] is String else rec[k]
		else: out[k] = rec[k]
	return out

## (18.11) before the fix a beast's skull lost its genes on the way: the atlas kept it as a man's skull (no `beast`), and
## Keep put it into the inventory as a plain crystal (no `form` either) — its page then read "sold". The page's own name
## tells the beast: its best gets it back, and the kept stone with the same id gets the best's skull fields
## (23.12) a find's tier counts its genes now, and its species by its mine (Stones.tier_of, regrade): the finds of before, once
func _mend_tiers() -> void:
	if d.get("tier_v", 0) >= 2: return   # (2, 24.12: the genes' own, `gt`, for the card's frame)
	d.tier_v = 2
	for s: Dictionary in d.coll: Stones.regrade(s, Stones.known_genes(s))
	for aid: String in d.atlas:
		var best: Dictionary = (d.atlas[aid] as Dictionary).get("best", {})
		if best.has("sid"): Stones.regrade(best, Stones.known_genes(best))

func _mend_beasts() -> void:
	var mended := 0
	for aid: String in d.atlas:
		if not aid.begins_with("beast_"): continue
		var e: Dictionary = d.atlas[aid]
		if not e.has("best"): continue
		var b: Dictionary = e.best
		if b.has("beast"): continue
		b.beast = aid.trim_prefix("beast_")
		b.form = "skull"
		for s: Dictionary in d.coll:
			if int(s.id) != int(b.id) or s.has("beast"): continue
			for k in b:
				if not k in ["area", "dl"] and not s.has(k): s[k] = b[k]
			s.beast = b.beast
			s.form = "skull"
		mended += 1
	if mended:
		print("save: mended ", mended, " beast skull(s)")
		persist()

## the atlas remembers every species ever found, whatever became of the stone: sid -> {best = the most valuable
## find of it (enough to build it again), n = how many were found, max_g, max_v, legend = a legendary one was found}
func note_find(s: Dictionary, a: int, dl: int, celebrate := false) -> void:
	if bool(s.get("legend", false)):
		d.leg_lv = 0   # (the count to the next sure legendary starts again: Stones.LEGEND_EVERY)
		d.leg_any = true   # (the first one has come: from now on every LEGEND_EVERY, not LEGEND_FIRST)
	if s.has("first_of"): tell("first_find_%d" % int(s.first_of))
	if String(s.get("picked", "")) == "first_own": tell("first_own")
	# Awards: Déjà vu — the same species three times in a row (twice was everyday among Old Adit's quartz and calcite)
	d.aw_run = int(d.get("aw_run", 0)) + 1 if String(s.sid) == String(d.aw_last) else 1
	if int(d.aw_run) >= 3 and not d.aw_ev.has("twins"): d.aw_ev.twins = 1
	d.aw_last = String(s.sid)
	# the achievements' collections (docs/achievements.md): every gene this find shows
	var gs: Array = Awards.genes_of(s)
	Awards.note_pity(s, gs)   # (before its genes count as seen: did it bring a missing piece?)
	for t in gs:
		if not d.genes.has(t):
			d.genes.append(t)
			if String(t).begins_with("pair:"): d.aw_ev.pairs = int(d.aw_ev.get("pairs", 0)) + 1    # Awards: Matchmaker
		if not d.gfirst.has(t): d.gfirst[t] = Awards.summary(s, a, dl)
	# the achievements a find itself can bring (set straight in the save: this runs while the save loads too)
	var mk: Array = Awards.find_marks(s, gs)
	var sorted_g := gs.duplicate()
	sorted_g.sort()
	var sig := String(s.sid) + "|" + ",".join(sorted_g)
	if gs.size() >= 2 and (d.aw_sig as Array).has(sig): mk.append("twin_genes")
	elif gs.size() >= 2:
		d.aw_sig.append(sig)
		if d.aw_sig.size() > 500: d.aw_sig.pop_front()
	if d.aw_sold.has(String(s.sid)) and now_ms() - int(d.aw_sold[String(s.sid)]) <= 60000: mk.append("second")
	for m in mk:
		if not d.aw_ev.has(m): d.aw_ev[m] = 1
	var aid := Stones.atlas_id(s)
	# Only a real discovery, never restoring an old atlas or seeding a test save.
	if celebrate and not d.atlas.has(aid):
		var pool: Dictionary = Data.AREAS[a].pool
		if aid in pool and Atlas.found_in(a) + 1 == pool.size():
			queue_lanterns()
	var e: Dictionary = d.atlas.get(aid, {n = 0, max_g = 0, max_v = 0, legend = false})
	e.n = int(e.n) + 1
	e.max_g = maxi(int(e.max_g), int(s.g))
	e.max_v = maxi(int(e.max_v), int(s.value))
	e.legend = bool(e.legend) or bool(s.get("legend", false))
	if not e.has("best") or int(s.value) > int(e.best.value):
		e.best = _best_copy(s, a, dl)
	d.atlas[aid] = e

## the atlas' record of a species: the whole find (18.11: not a list of its fields — the list left out a skull's genes,
## and a wolf's skull went into the atlas as a man's)
static func _best_copy(s: Dictionary, a: int, dl: int) -> Dictionary:
	var b: Dictionary = s.duplicate(true)
	b.kind = s.get("kind", "crystal")
	b.traits = s.get("traits", [])
	b.legend = s.get("legend", false)
	b.area = a
	b.dl = dl
	return b

## the record goes by what the stones are worth now: a stone's price moves after it is found (weighed by its model at
## its first card, a lightning's swing, the cutter), and a record set by the price at finding stayed on a stone that
## a later one of the species had since passed. The kept stones of the species are looked over: the record takes
## its holder's present price, and a kept stone worth more takes the record. A record sold stays, unless a kept one
## passes it.
## (22.12) the find's price moved as its card was built (Stones.settle: an Astra stone is priced by what grew): the atlas
## wrote down the price at finding, and "Most valuable" stood below the Value beside it — a stone sold at once for good
func note_price(s: Dictionary) -> void:
	var e: Dictionary = d.atlas.get(Stones.atlas_id(s), {})
	if not e.has("best"): return
	e.max_v = maxi(int(e.max_v), int(s.value))
	if int(e.best.get("id", 0)) == int(s.get("id", -1)):
		e.best.value = s.value
		e.best.tier = s.get("tier", e.best.get("tier", 0))
		if s.has("gt"): e.best.gt = s.gt
	elif int(s.value) > int(e.best.value): e.best = _best_copy(s, int(s.get("area", area())), int(s.get("dl", 0)))

func mend_best(aid: String) -> void:
	var e: Dictionary = d.atlas.get(aid, {})
	if not e.has("best"): return
	var bid := int(e.best.get("id", 0))
	var top: Dictionary = {}
	var tv := int(e.best.value)
	for st: Dictionary in d.coll:
		if st.get("gulp", false) or Stones.atlas_id(st) != aid: continue
		if int(st.get("id", 0)) == bid and bid != 0: tv = int(st.value)
	e.best.value = tv
	e.max_v = maxi(int(e.get("max_v", 0)), tv)
	for st: Dictionary in d.coll:
		if st.get("gulp", false) or Stones.atlas_id(st) != aid: continue
		if int(st.get("id", 0)) != bid and int(st.value) > tv:
			top = st
			tv = int(st.value)
	if not top.is_empty():
		e.best = _best_copy(top, int(top.get("area", e.best.get("area", 0))), int(top.get("dl", 0)))
	e.max_v = maxi(int(e.get("max_v", 0)), tv)

## a stone leaves the inventory (sold): for every gene it shows, it becomes the one the awards remember — once no
## stone with the gene is kept, its niche shows the last one that went, grey (not an older one popping back)
func gone(s: Dictionary) -> void:
	if bool(s.get("legend", false)): Awards.once("sold_legend")
	if is_gift(s): Awards.once("sold_gift")
	d.aw_sold[String(s.sid)] = now_ms()
	for t in Awards.genes_of(s):
		d.gfirst[t] = Awards.summary(s, int(s.get("area", 0)), int(s.get("dl", 0)))

## the old man's gift (the prologue's pyrite, Stones.PICKED.gift): never a duplicate, sold only from its own card after he asks
static func is_gift(s: Dictionary) -> bool:
	return bool(s.get("gift", false)) or (int(s.get("id", 0)) in [164, int(Stones.PICKED.gift.seed)] and String(s.get("sid", "")) == "pyrite")

## the tutorial (docs/onboarding.md): has this tip been shown
func told(id: String) -> bool:
	return d.tut.has(id)

func tell(id: String) -> void:
	if not d.tut.has(id):
		d.tut.append(id)
		persist()

## the board's one look (BoardSprites.LOOK): the panel to pick it in a level is gone (26.11), and what an old save
## picked there is not read. The other set of stones (BoardSprites.PRIZE_GEMS, rough ones) is an award's prize
## (Mad Alchemist: the unlock PRIZE_UNLOCK); once won it is picked in the settings (Chrome.settings) and kept in gem_style
func looks_to_board() -> void:
	BoardSprites.gem_style = BoardSprites.LOOK.gem_style
	if has_prize_gems() and String(d.get("gem_style", "")) == BoardSprites.PRIZE_GEMS: BoardSprites.gem_style = BoardSprites.PRIZE_GEMS
	BoardSprites.ore_look = BoardSprites.LOOK.ore_look
	BoardSprites.lock_style = BoardSprites.LOOK.lock_style
	BoardSprites.zone_style = BoardSprites.LOOK.zone_style

## written whole to a side file first, then put in place, the one before kept as .bak: closed mid-write, the game
## loses at most the last change, never the save
func persist() -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
		var ga := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ga + ".bak")
			DirAccess.rename_absolute(ga, ga + ".bak")
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ga)
	changed.emit()

## a stone earned: kept in the save until it is kept or sold (Reveal), so a close on its card does not lose it
func owe(st: Dictionary) -> void:
	if st.is_empty(): return
	for o: Dictionary in d.owed:
		if int(o.get("id", -1)) == int(st.get("id", -2)): return
	d.owed.append(st.duplicate(true))

func paid(id) -> void:
	for i in range(d.owed.size() - 1, -1, -1):
		if int((d.owed[i] as Dictionary).get("id", -1)) == int(id): d.owed.remove_at(i)

func reset() -> void:
	d = blank()
	persist()

## as if the game were deleted and installed again: the save and its side files (.bak, .tmp) gone, the stones'
## pictures on disk (user://thumbs), the loading screen's "first launch of this build" stamp; then a blank save in
## memory, nothing written until the game writes it. The diagnostics log stays (it is how a playtest is read)
func wipe_all() -> void:
	for p: String in [path, path + ".bak", path + ".tmp", "user://boot_stamp.txt"]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var th := DirAccess.open("user://thumbs")
	if th:
		for f in th.get_files(): th.remove(f)
	d = blank()
	_pad_areas(d)
	looks_to_board()

## ids double as the seeds of finds: step by a random amount so every new game digs up different stones
## how many finds this mine has brought (Guests: its first are its own). A save from before 22.12: the stones of it kept
func finds_in(a: int) -> int:
	if not d.has("finds_in"): d.finds_in = {}
	var k := str(a)
	if not (d.finds_in as Dictionary).has(k):
		d.finds_in[k] = (d.coll as Array).filter(func(s: Dictionary) -> bool: return int(s.get("area", 0)) == a).size()
	return int(d.finds_in[k])

func count_find(a: int) -> void:
	var n := finds_in(a)   # (first: it makes the record)
	d.finds_in[str(a)] = n + 1

## her genes seen on this species so far, on any stone whose card was built: {gene: true} (Guests; Awards.saw_astra adds).
## A save from before 22.12: from the stones still known — the kept, the atlas's best, the first with each gene
func seen_genes(sid: String) -> Dictionary:
	if not d.has("seen_g"):
		d.seen_g = {}
		var known: Array = (d.coll as Array).duplicate()
		for e: Dictionary in d.atlas.values():
			if e.has("best"): known.append(e.best)
		known.append_array(d.gfirst.values())
		for s: Dictionary in known:
			var rec: Variant = (d.get("astra_g", {}) as Dictionary).get(str(int(s.get("id", 0))))
			if rec is Dictionary and String(s.get("form", "")) != "skull": note_genes(String(s.sid), rec)
	if not (d.seen_g as Dictionary).has(sid): d.seen_g[sid] = {}
	return d.seen_g[sid]

func note_genes(sid: String, rec: Dictionary) -> void:
	var seen := seen_genes(sid)
	for k: String in rec:
		if not k.begins_with("_"): seen["planet:" + String(rec[k]) if k == "planet" else k] = true

func next_uid() -> int:
	d.uid += 1 + randi() % 9973
	return d.uid

func now_ms() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)

func tick_lives() -> void:
	if d.lives >= MAX_LIVES:
		d.life_at = 0
		return
	var t := now_ms()
	if not d.life_at:
		d.life_at = t
	while d.lives < MAX_LIVES and t - d.life_at >= LIFE_MS:
		d.lives += 1
		d.life_at += LIFE_MS
	if d.lives >= MAX_LIVES:
		d.life_at = 0

func minutes_to_life() -> int:
	if d.lives >= MAX_LIVES:
		return 0
	return int(ceil((LIFE_MS - (now_ms() - d.life_at)) / 60000.0))

# The last atlas entry may itself earn an award. Keep consecutive
# reasons for the same lantern procession together.
func queue_lanterns() -> void:
	var events: Array = d.cabinet_events
	if events.is_empty() or events.back() != "lanterns":
		events.append("lanterns")

func area() -> int:
	return mini(d.area, Data.AREAS.size() - 1)

## 23.11: the mine's own ore in each depth's vein was raised to its job's cost ×1.4 (the jobs had gone up ×1.5 on 19.11
## and the veins had not - at Whalebone Cove 50 m the vein gave 55 at full rate for a 60 job). A save made before gets
## the difference poured into what is left, in the mine being dug and in those put by (d.mines)
const _AU_BEFORE_23_11 := [[51, 55, 58, 62, 65, 69], [51, 54, 56, 58, 60, 62, 64, 66, 69], [61, 65, 67, 70, 72, 74, 77, 79, 83],
	[70, 74, 77, 80, 83, 86, 89, 92, 96], [100, 104, 108, 112, 116, 120, 124, 128, 132], [100, 104, 108, 112, 116, 120, 124, 128, 132],
	[100, 104, 108, 112, 116, 120, 124, 128, 132], [100, 104, 108, 112, 116, 120, 124, 128, 132]]
func _mend_veins_23_11(sv: Dictionary) -> void:
	if int(sv.get("au_v", 0)) >= 1: return
	sv.au_v = 1
	var pour := func(a: int, vs: Array) -> void:
		if a < 0 or a >= _AU_BEFORE_23_11.size(): return
		var was: Array = _AU_BEFORE_23_11[a]
		var now := Data.depths(a)
		for i in mini(vs.size(), mini(was.size(), now.size())):
			var add := int(now[i].au) - int(was[i])
			if add > 0: vs[i][1] = int(vs[i][1]) + add
	pour.call(int(sv.area), sv.vein)
	for k: String in (sv.get("mines", {}) as Dictionary).keys():
		var m: Dictionary = sv.mines[k]
		if m.has("vein") and int(k) != int(sv.area): pour.call(int(k), m.vein)

## what is left in each depth's veins, [iron, the mine's own ore], full at the start of a mine
func fresh_veins(a: int) -> Array:
	var out := []
	for D in Data.depths(a):
		out.append([int(D.fe), int(D.au)])
	return out

## another mine, the next one or one already dug (the Mines tab): the one left keeps its ore, veins and wins for when
## the player comes back (d.mines); a mine come to for the first time starts with full veins. Ore left in a mine with
## every job built has nothing to buy there any more: it is sold (the coins returned)
var legend_gain := [0, 0]   # (open_mine: the legendary finds that grew in worth — Stones.tell_legends shows it)

func open_mine(a: int) -> int:
	var was := area()
	if a == was: return 0
	d.reached = reached()   # (the mine being left counts as reached: set straight by a test key, it may not be yet)
	var far0 := int(d.reached)
	var sold := 0
	var jobs: Array = Data.AREAS[was].get("tasks", [])
	if jobs.size() and jobs.all(func(t: Array) -> bool: return (d.built[was] as Array).has(t[0])):
		sold = roundi(int(d.ore) * ORE_PRICE * Data.mine_k(was))   # (its own mine's coin)
		d.coins += sold
		d.ore = 0
	d.mines[str(was)] = {ore = int(d.ore), vein = d.vein, dwins = d.dwins}
	var m: Dictionary = d.mines.get(str(a), {})
	d.mines.erase(str(a))
	d.area = a
	d.reached = maxi(int(d.reached), a)
	if int(d.reached) > far0:
		d.cabinet_events.append("mine")
		legend_gain = Stones.reprice_legends(far0, int(d.reached))
	d.ore = int(m.get("ore", 0))
	var fv := fresh_veins(a)
	var vs: Array = []
	for i in fv.size():
		var old: Array = (m.vein as Array)[i] if m.has("vein") and i < (m.vein as Array).size() else fv[i]
		vs.append([int(old[0]), int(old[1])])
	d.vein = vs
	var ws: Array = []
	for i in fv.size():
		ws.append(int((m.dwins as Array)[i]) if m.has("dwins") and i < (m.dwins as Array).size() else 0)
	d.dwins = ws
	d.rich = 0
	d.lrich = false
	return sold

## the next level's find is to be legendary for certain: as many levels won as Stones.LEGEND_EVERY with none (the
## hundredth win brings it; a level lost or with no find leaves it due for the next)
func legend_due() -> bool:
	return int(d.get("leg_lv", 0)) >= (Stones.LEGEND_EVERY if d.get("leg_any", false) else Stones.LEGEND_FIRST) - 1

## the mines the player can go to (the Mines tab): every one up to the furthest reached
func reached() -> int:
	return maxi(int(d.get("reached", 0)), area())

func fresh_wins(a: int) -> Array:
	var out := []
	for D in Data.depths(a): out.append(0)
	return out

## a level played to its end, won or not: the next one is a new one; now and then it is rich — about one in five or
## six, the chance growing with every plain level (none for the first three, certain by the eighth)
func level_played(won: bool, dl: int) -> void:
	if won and dl < d.dwins.size():
		d.dwins[dl] += 1
	if won: d.leg_lv = int(d.get("leg_lv", 0)) + 1
	if won: d.won_n = int(d.get("won_n", 0)) + 1   # (all wins ever: a kintsugi stone mends once in 100 wins, CardKintsugi)
	d.rich = 0 if d.lrich else d.rich + 1
	d.lrich = randf() < clampf((d.rich - 3) / 4.0, 0.0, 1.0)
	# the shape of the board just played: the next level takes another (LevelGen.make's `avoid`)
	if dl < Data.depths(area()).size(): d.lshape = String(LevelGen.current(dl).get("scheme", ""))
	d.lseed = 1 + randi() % 999999

func has_prize_gems() -> bool:
	return (d.unlocks as Array).has(BoardSprites.PRIZE_UNLOCK)

func has_jewel(rid: String) -> bool:
	for j in d.jewels:
		if j.rid == rid:
			return true
	return false

## brooch +5%, crown +10% to every coin earned
func coin_mul() -> float:
	return 1.0 + (0.05 if has_jewel("brooch") else 0.0) + (0.1 if has_jewel("crown") else 0.0)
