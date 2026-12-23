extends Node
## (23.12) The first arc played through by three players, from the first level to the brother's fight: `sell` sells every
## find, `keep` keeps every one, `coll` keeps what is new, rare or a record and sells his duplicates when a drill waits.
## The boards are not played here: a level is drawn from the smart bot's real ones (tests/arc_levels: rows file) of the same
## mine, depth, beat and streak gifts. The finds are rolled as the game rolls them (board_model setup, copied: roll), an Astra stone's
## genes by the table of known seeds (MineGuests), its price as when built (WF: tests/arc_prices, built against table).
##   godot --headless --path godot res://tests/arc_career.tscn -- save=x rows=<file> who=sell|keep|coll seed=1 [runs=1]
##     [slop=0.3: the careless bot's rows] [cut=1.9: clear finds are cut before they are sold, × this] [to=5]
##     [tune=<json>: numbers to try — price, pay, ore, drill: [a,b,c,d,e] × per mine; k: {normal,easy,hard,super} × the moves]
var A := {}
var rows := {}            # "a|beat|gifts" -> rows
var rng := RandomNumberGenerator.new()
var who := "sell"
var cut := 1.0
var T := {}
var WF := {}              # sid -> built price / table price
var SKF := 1.0            # an Astra skull: built / rolled
var L := {}               # the mine's ledger
var BOSS := [0.7, 0.7, 0.7, 0.7, 0.7]

func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		A[kv[0]] = kv[1] if kv.size() > 1 else "1"
	who = String(A.get("who", "sell"))
	cut = float(A.get("cut", 1.0))
	if A.has("tune"): T = JSON.parse_string(FileAccess.get_file_as_string(String(A.tune)))
	var sl := float(A.get("slop", 0))
	var f := FileAccess.open(String(A.rows), FileAccess.READ)
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("WF "):
			WF = JSON.parse_string(l.substr(3))
			SKF = float(WF.get("skull", 1.0))
		if l.begins_with("BOSS "): BOSS = JSON.parse_string(l.substr(5))
		if not l.begins_with("ROW "): continue
		var r: Dictionary = JSON.parse_string(l.substr(4))
		if absf(float(r.sl) - sl) > 0.01: continue
		var k := "%d|%s|%d" % [int(r.a), String(r.b), int(r.gi)]
		if not rows.has(k): rows[k] = []
		(rows[k] as Array).append(r)
	for run in int(A.get("runs", 1)):
		_career(int(A.get("seed", 1)) + run)
	get_tree().quit()

func _tune(k: String, a: int) -> float:
	return float((T[k] as Array)[a]) if T.has(k) else 1.0

func _earn(src: String, v: float) -> void:
	var c := roundi(v)
	Save.d.coins += c
	L["in_" + src] = int(L.get("in_" + src, 0)) + c

func _career(sd: int) -> void:
	rng.seed = sd
	seed(sd)
	Save.d = Save.blank()
	Coach.off = false
	for id in ["prologue", "g_hello_0", "swap", "goals"]: Save.tell(id)
	L = {}
	var gift := Stones.picked("gift", 0, 0.8, 1)
	gift.gift = true
	_known(gift, 0, 1)
	Save.note_find(gift, 0, 0)
	Save.d.coll.append(gift)
	Save.tell("gift_got")
	for a in int(A.get("to", 5)):
		if a > 0:
			L = {}
			var c0 := int(Save.d.coins)
			Save.open_mine(a)
			L.in_oresale = int(Save.d.coins) - c0
		L.merge({who = who, seed = sd, a = a, levels = 0, wins = 0, moves = 0, start = int(Save.d.coins), wait = {ore = 0, iron = 0, coins = 0}, beats = {}, tries = [], digs = [], per = {}})
		if a > 0: Save.tell("g_hello_%d" % a)
		_mine(a)
		print("ARC ", JSON.stringify(L))

func _mine(a: int) -> void:
	var tasks: Array = Data.AREAS[a].tasks
	var depths: Array = Data.depths(a)
	var last := depths.size() - 1
	var tries := 0
	while int(L.levels) < 1200:
		_spend(a)
		var dl := int(Save.d.depth[a])
		if tasks.all(func(t: Array) -> bool: return (Save.d.built[a] as Array).has(t[0])) and dl >= last: break
		var why := "ore"
		if String(tasks[dl][0]) in Save.d.built[a] and dl < last:
			why = "iron" if Save.d.fe < int((depths[dl + 1] as Dictionary).drill[0]) else "coins"
		L.wait[why] += 1
		tries += 1
		if _level(a, dl):
			(L.tries as Array).append(tries)
			tries = 0
	L.end = int(Save.d.coins)
	L.fe_end = int(Save.d.fe)
	L.ore_end = int(Save.d.ore)
	L.bag = (Save.d.coll as Array).reduce(func(s: int, st: Dictionary) -> int: return s + int(st.value), 0)
	L.bag_n = (Save.d.coll as Array).size()
	Jump._story(a)
	# the boss: fights till he falls, then the best of three from his hoard
	var fights := 1
	while rng.randf() > float(BOSS[a]) and fights < 12: fights += 1
	L.fights = fights
	Save.d.boss_tries[a] = fights - 1
	Save.d.boss_won[a] = true
	while (Save.d.boss_tier as Array).size() <= a: Save.d.boss_tier.append(0)
	Save.d.boss_tier[a] = 1
	_earn("boss", 80 * Data.depth_pay(last) * Data.mine_k(a))
	Save.d.level += 1
	var best := {}
	for k in 3:
		var s := Stones.roll(Save.next_uid(), a, [0.6, 1.2, 2.2][k], depths.size())
		if best.is_empty() or int(s.value) > int(best.value): best = s
	_take(best, a, last, "hoard")
	Awards.check(true)
	_claim(a)

func _spend(a: int) -> void:
	var tasks: Array = Data.AREAS[a].tasks
	var depths: Array = Data.depths(a)
	while true:
		var dl := int(Save.d.depth[a])
		var tid := String(tasks[dl][0])
		if not tid in Save.d.built[a]:
			var price := MineView.step_cost(a, tid, int(tasks[dl][2]))
			if Save.d.ore < price: return
			Save.d.ore -= price
			var done := MineView.job_step(a, tid) + 1
			if done < MineView.job_steps(a):
				Save.d.jstep["%d:%s" % [a, tid]] = done
			else:
				Save.d.jstep.erase("%d:%s" % [a, tid])
				Save.d.built[a].append(tid)
				var ch: Dictionary = Data.CHEST[dl] if dl < Data.CHEST.size() else {coins = 100}
				if ch.get("coins", 0): _earn("chest", Data.priced(int(ch.coins), a))
			continue
		if dl >= depths.size() - 1: return
		var D: Dictionary = depths[dl + 1]
		var cn := roundi(Data.drill_coins(a, int(D.drill[1])) * _tune("drill", a))
		if Save.d.fe < int(D.drill[0]): return
		if Save.d.coins < cn and who == "coll":
			for st: Dictionary in Museum.dupes():
				_earn("dupes", _sell_v(st))
				Save.gone(st)
				Save.d.aw_sold[String(st.sid)] = Save.now_ms() - 3600000
				Save.d.coll.erase(st)
		if Save.d.coins < cn: return
		Save.d.fe -= int(D.drill[0])
		Save.d.coins -= cn
		L.out_drill = int(L.get("out_drill", 0)) + cn
		Save.d.depth[a] = dl + 1
		Save.d.depth_sel[a] = dl + 1
		(L.digs as Array).append([int(D.m), int(L.wins), cn, int(Save.d.coins)])

func _sell_v(st: Dictionary) -> float:
	return float(st.value) * (cut if cut != 1.0 and Lapidary.can_cut(st) else 1.0)

func _gifts() -> int:
	var s := int(Save.d.streak)
	return 10 if s >= 10 else 6 if s >= 6 else 3 if s >= 3 else 0

func _level(a: int, dl: int) -> bool:
	Save.d.depth_sel[a] = dl
	var beat := LevelGen.beat_of(int(Save.d.level))
	var pool: Array = rows.get("%d|%s|%d" % [a, beat, _gifts()], rows["%d|%s|0" % [a, beat]])
	var near: Array = []
	for w in [1, 2, 4, 9]:
		near = pool.filter(func(r: Dictionary) -> bool: return absi(int(r.dl) - dl) <= w)
		if near.size() >= 15: break
	var r: Dictionary = near[rng.randi() % near.size()]
	var given := int(r.g)
	if T.has("k"): given = roundi(given * float((T.k as Dictionary).get(beat, 1.0)))
	var won := int(r.w) == 1 and int(r.u) <= given
	L.levels += 1
	L.moves += mini(int(r.u), given)
	var bs: Array = L.beats.get(beat, [0, 0])
	L.beats[beat] = [bs[0] + 1, bs[1] + int(won)]
	if not won:
		Save.d.streak = 0
		Save.level_played(false, dl)
		return false
	L.wins += 1
	_earn("pay", (20 + int(r.c)) * Data.depth_pay(dl) * float(Level.HARD_PAY.get(beat, 1.0)) * Data.mine_k(a) * _tune("pay", a))
	var got := [0, 0]
	for i in 2:
		var mined := roundi(int([r.fe, r.ore][i]) * (_tune("ore", a) if i == 1 else 1.0))
		var room := maxi(0, int(Save.d.vein[dl][i]) - BoardModel.vein_floor(Level.vein_stock(dl, i)))
		var full := mini(mined, room)
		got[i] = full + (mined - full) / 3
		Save.d.vein[dl][i] = Level.vein_after(dl, i, mined)
	Save.d.fe += got[0]
	Save.d.ore += got[1]
	var pd: Array = L.per.get(str(dl), [0, 0, 0, 0])
	var c0 := int(Save.d.coins)
	var hard := beat in ["hard", "super"]
	if int(r.fd):
		var st := _roll(a, dl, (0.6 if hard else 0.2) + dl * 0.35, true)
		st.worth_k = float(Stones.condition(int(r.q))[2])
		st.integ = int(r.q)
		st.value = maxi(1, roundi(int(st.value) * float(st.worth_k)))
		_take(st, a, dl, "finds")
	for g in int(r.gd): _take(_roll(a, dl, 0.5 + dl * 0.35, false), a, dl, "finds")
	Save.d.level += 1
	Save.d.streak += 1
	Save.level_played(true, dl)
	L.per[str(dl)] = [pd[0] + 1, pd[1] + got[0], pd[2] + got[1], pd[3] + int(Save.d.coins) - c0]
	Awards.check(true)
	_claim(a)
	return true

## a find as the board (or a geode) rolls it — BoardModel.setup's lines; then priced as built
func _roll(a: int, dl: int, luck: float, board: bool) -> Dictionary:
	var due := board and Save.legend_due()
	var st := Stones.roll(Save.next_uid(), a, luck, dl, due)
	if a == 0 and BoardModel.first_own_due(): st = Stones.picked("first_own", a, luck, dl)
	if due and st.get("legend", false) and not Save.d.get("leg_any", false): st = Stones.first_legend(st, a, luck, dl)
	st = MineGuests.instead(st, a, luck, dl)
	if board and not st.has("guest") and Save.told("s_sister_meet"): st = Awards.pity_roll(st, a, luck, dl)
	_known(st, a, dl)
	return st

func _known(st: Dictionary, a: int, dl: int) -> void:
	st.area = a
	if st.has("astra"):
		if String(st.astra) == "skull": st.value = roundi(int(st.value) * SKF)
		else:
			MineGuests._known_seed(st)
			var rec := {}
			for k: String in MineGuests.genes_at(String(st.astra), int(st.astra_seed)):
				if k.begins_with("planet:"): rec.planet = k.substr(7)
				else: rec[k] = k
			if not Save.d.has("astra_g"): Save.d.astra_g = {}
			Save.d.astra_g[str(int(st.id))] = rec
			Save.note_genes(String(st.sid), rec)
			st.value = roundi(Stones.price(st, a, dl) * float(WF.get(String(st.sid), 1.0)))
	else: st.value = roundi(int(st.value) * float(WF.get(String(st.sid), 1.0)))
	st.value = maxi(1, roundi(int(st.value) * _tune("price", a)))

func _take(st: Dictionary, a: int, dl: int, src: String) -> void:
	if src in ["hoard", "award"]: _known(st, a, dl)
	var leg := bool(st.get("legend", false))
	L.finds = int(L.get("finds", 0)) + 1
	var tag := "leg" if leg else "guest" if st.has("guest") else "own"
	L["n_" + tag] = int(L.get("n_" + tag, 0)) + 1
	L["v_" + tag] = int(L.get("v_" + tag, 0)) + int(st.value)
	if Lapidary.can_cut(st): L.v_clear = int(L.get("v_clear", 0)) + int(st.value)
	var aid := Stones.atlas_id(st)
	var fresh: bool = leg or not Save.d.atlas.has(aid) or int(st.get("tier", 0)) >= 3
	for g in Awards.genes_of(st):
		if not (Save.d.genes as Array).has(g): fresh = true
	if Save.d.atlas.has(aid) and int(st.value) > int((Save.d.atlas[aid] as Dictionary).get("max_v", 0)): fresh = true
	Save.count_find(a)
	Save.note_find(st, a, dl)
	if a == 0 and String(st.sid) != "pyrite" and not Save.told("s_sister_meet"):
		Save.tell("s_sister_meet")
		Save.tell("c_atlas")
	if who == "keep" or (who == "coll" and fresh): Save.d.coll.append(st)
	else:
		_earn("legend" if leg else src, _sell_v(st))
		Save.gone(st)
		Save.d.aw_sold[String(st.sid)] = Save.now_ms() - 3600000

func _claim(a: int) -> void:
	for k in 4:
		var any := false
		for e: Dictionary in Awards.LIST:
			if Awards._state(e) != "ready": continue
			any = true
			var gv := Awards.give_of(e)
			Save.d.aw_got.append(String(e.n))
			_earn("awards", int(gv.get("coins", 0)))
			L.n_aw = int(L.get("n_aw", 0)) + 1
			if gv.has("geode"):
				var dl := int(Save.d.depth[a])
				_take(Stones.roll(Save.next_uid(), a, [0.6, 1.2, 2.2][clampi(int(gv.geode), 0, 2)], dl), a, dl, "award")
		if not any: break
		Awards.check(true)
