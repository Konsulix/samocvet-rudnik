class_name SimEconomy
extends RefCounted
## Plays levels to the end inside the board model, no graphics, and counts what was broken:
## stones of each colour per level, wins, moves used. The numbers behind the ore economy
## (how many red stones a win yields, so how dense ore must be). Run with the main key sim=N.
## The player: fires a special when it has one (70%), otherwise a random legal swap — a weak player, the one the
## ore economy and LevelGen.WORK were tuned on. With `-- smart`: one that looks a move ahead for its goals (_choose_smart).

## the specials a win streak puts on the board at the start (`-- streak=N`: as after N wins in a row, Data.streak_free):
## the living player mostly plays with them, so the levels are tuned with them (playtest 31.10)
## (23.12, tests/arc_levels) gifts >= 0: the streak's gifts by this number instead of the key; over > 0: the level is played
## this many times its moves (a win then is `used` <= `given`; its finale has the moves really left)
static var gifts := -1
static var over := 0.0

static func streak_pre() -> Array:
	var out := []
	if gifts >= 0:
		for id in Data.streak_free(gifts):
			for p in Data.PRE:
				if p.id == id: out.append_array(p.sp)
		return out
	for a in OS.get_cmdline_user_args():
		if a.begins_with("streak="):
			for id in Data.streak_free(int(a.substr(7))):
				for p in Data.PRE:
					if p.id == id: out.append_array(p.sp)
	return out

## the longest cascade of the last level played (steps of one move, as Level counts them for Avalanche)
static var cascade_max := 0

## the stone flower over a report's fights: opened, grew its second ring, bloomed
static var flw := {open = 0, second = 0, bloom = 0}
static func play(n: int, dl: int, seed_v: int, level: Dictionary = {}, area := 0) -> Dictionary:
	var m := BoardModel.new()
	m.rng.seed = seed_v
	m.setup(n, streak_pre(), dl, Save.d.eq, area, true, level)
	var goal0 := _goals_left(m)
	var given := m.moves
	if over > 0.0: m.moves = ceili(given * over)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7 + 1
	var broken := [0, 0, 0, 0, 0, 0]
	var used := 0
	var won := false
	var guard := 0
	var smart := OS.get_cmdline_user_args().has("smart")
	cascade_max = 0
	# `sloppy=P`: the smart player makes a random legal move instead with chance P (nearer a living one, who misses moves)
	var sloppy := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sloppy="): sloppy = float(a.substr(7))
	while not m.over and guard < 400:
		guard += 1
		var first := []
		var sw := []
		var mv := _choose_smart(m, rng) if smart and rng.randf() >= sloppy else _choose(m, rng)
		if mv.is_empty():
			m.shuffle()
			continue
		if mv[0] == mv[2] and mv[1] == mv[3]:
			first = [{t = 0.0, r = mv[0], c = mv[1], kind = "fx"}]
		else:
			var res = m.swap(mv[0], mv[1], mv[2], mv[3])
			if res == null or res.get("undone", false):
				continue
			first = res.events
			sw = res.swap_cells
		m.use_move()
		used += 1
		var steps := _resolve(m, first, sw, broken)
		if steps > int(cascade_max): cascade_max = steps
		m.maiden_after()
		if not m.gulp.is_empty():
			# the plesiosaur's hunt: the knock, his bite (the board falls in), the slip; lost with the lump in his belly
			var ga := m.gulp_after()
			if not (ga.get("bite", {}) as Dictionary).is_empty():
				m.collapse()
				_resolve(m, [], [], broken)
				m.dead_cells = []
			if bool(ga.get("won", false)):
				won = true
				break
			if bool(ga.get("lost", false)): break
			if not m.has_moves(): m.shuffle()
			continue
		if m.goals_done():
			won = true
			break
		if m.boss_stage_clear():
			m.next_stage()
			continue
		m.gas_spread()
		m.nodule_grow()
		if not m.kelp.is_empty(): m.kelp_turn()
		if not m.boss_on() and not m.tide.is_empty():
			m.tide_turn()
			if not m.has_moves(): m.shuffle()
		if not m.belts.is_empty() and not m.belt_turn().turned.is_empty():
			_resolve(m, [], [], broken)
			if m.goals_done():
				won = true
				break
		if m.scale_on():
			# Shubin: the canary sings (a note) or not; asleep - won; his act; the gas too heavy - the bird falls
			m.song_turn()
			if m.goals_done():
				won = true
				break
			var gas_b := m.gas_count()
			var st := m.boss_turn()
			if not st.get("removed", []).is_empty():
				m.collapse()
				_resolve(m, [], [], broken)
			if OS.get_cmdline_user_args().has("trace"):
				print("  move %d: gas %d -> %d after %s, notes %d, tilt %.0f, bird %s" % [used, gas_b, m.gas_count(),
					String(st.get("act", "-")), int(m.boss.song.notes), m.scale_tilt(), "quiet" if m.canary_quiet() else "sings"])
			if m.scale_lost():
				m.over = true
				break
			if not m.has_moves(): m.shuffle()
			if m.moves <= 0: break
			continue
		if m.boss_on():
			# the sea's own move (the Kraken): the maelstrom's ring turns and swallows a blue or a special, what it lines up goes
			var sea := m.sea_turn()
			if not sea.turned.is_empty():
				if not sea.sucked.is_empty(): m.collapse()
				_resolve(m, [], [], broken)
				if m.boss_stage_clear():
					m.next_stage()
					continue
			# the forge's own move (Brontes): the thunderbolt charges or strikes
			var ft := m.forge_turn()
			if not ft.bolt.is_empty(): _resolve(m, [], [], broken)
			# the stone flower's own (the Mistress): it unfolds, blooms
			var fw := m.flower_turn()
			if not fw.is_empty():
				if fw.has("bloom"): flw.bloom += 1
				if int(fw.get("grow", 0)) == 1: flw.open += 1
				if int(fw.get("grow", 0)) == 2: flw.second += 1
			var bt := m.boss_turn()
			if not bt.get("blast", []).is_empty():
				_resolve(m, bt.blast.map(func(q: Vector2i) -> Dictionary: return {t = 0.0, r = q.x, c = q.y, kind = "fx"}), [], broken)
			if m.boss_stage_clear():
				m.next_stage()
				continue
			if not bt.get("drag", []).is_empty():
				m.collapse()
				_resolve(m, [], [], broken)
			if bt.get("act", "") == "lizards":
				# the raid: the marked greens go, the holes fill with anything but green, what that matches goes
				for p: Vector2i in bt.cells: m.G[p.x][p.y] = null
				m.collapse()
				m.skip_colour = -1
				_resolve(m, [], [], broken)
			if not m.has_moves(): m.shuffle()
		if m.moves <= 0:
			break
	# the win's finale as Level._finale plays it (the specials left go off, then the moves left turn into dynamite): it
	# mines ore too, and a level won with moves to spare brings more of it (`mined_play` - before it; `no_finale` skips)
	var mined_play: Dictionary = m.mined.duplicate()
	if over > 0.0: m.moves = maxi(0, given - used)
	var left_moves := maxi(0, m.moves)
	if won and not m.boss_on() and not OS.get_cmdline_user_args().has("no_finale"):
		m.colors = maxi(m.colors, 6)
		m.finale = true
		for round_ in 4:
			var ev := []
			for r in m.R:
				for c in m.C:
					var g: BoardModel.Gem = m.G[r][c]
					if g and g.sp != "" and g.alive() and not m.LOCK[r][c]:
						ev.append({t = ev.size() * 150.0, r = r, c = c, kind = "fx"})
			if ev.is_empty(): break
			_resolve(m, ev, [], broken)
		if m.moves > 0:
			var picks := m.finale_picks()
			var ev := []
			for i in picks.size():
				ev.append({t = i * 120.0, r = picks[i].x, c = picks[i].y, kind = "fx"})
			_resolve(m, ev, [], broken)
	return {given = given, won = won, used = used, broken = broken, colors = m.colors, mined = m.mined.duplicate(), mined_play = mined_play, left_moves = left_moves, moves = used + left_moves,
		caught = int(m.maiden.get("caught", 0)), coins_won = m.coins_won,
		sold = (int((m.find.get("stone", {}) as Dictionary).get("value", 0)) if not m.find.is_empty() and bool(m.find.get("done", false)) else 0) + m.bonus.reduce(func(acc: int, st: Dictionary) -> int: return acc + int(st.get("value", 0)), 0),
		goal0 = goal0, left = _goals_left(m),
		# (22.11, tests/jump_calib) the find and the geodes: was there one, was it dug out, how whole; geodes on the board, opened
		find_on = not m.find.is_empty(), find_done = not m.find.is_empty() and bool(m.find.get("done", false)),
		find_integ = int(m.find.get("integ", 100)), geos = m.geos.size(), geos_open = m.bonus.size(),
		stage = int(m.boss.get("stage", 0)), hp = m.boss_hp() if m.boss_on() else 0,
		tilt = m.scale_tilt() if m.scale_on() else 0.0, fell = m.scale_lost()}

static func _choose(m: BoardModel, rng: RandomNumberGenerator) -> Array:
	var specials := []
	var swaps := []
	for r in m.R:
		for c in m.C:
			var g: BoardModel.Gem = m.G[r][c]
			if g == null or not m.open(r, c) or m.LOCK[r][c]: continue
			if g.sp != "": specials.append([r, c, r, c])
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				if m._try_swap_matches(r, c, r + d.x, c + d.y):
					swaps.append([r, c, r + d.x, c + d.y])
	if specials.size() and (swaps.is_empty() or rng.randf() < 0.7):
		return specials[rng.randi_range(0, specials.size() - 1)]
	if swaps.is_empty():
		return []
	return swaps[rng.randi_range(0, swaps.size() - 1)]

## what the goals still want, all counted together (a near miss: a loss with little of it left)
static func _goals_left(m: BoardModel) -> int:
	var n := 0
	for g in m.goals: n += maxi(0, int(g.left))
	return n

## the smart player (`-- smart`): tries every move on a copy of the board and keeps the one that does the most for the
## level's goals (_worth), as a player who looks at what the level asks for would. It doesn't see the stones about
## to fall in: each copy throws its own dice
static func _choose_smart(m: BoardModel, rng: RandomNumberGenerator) -> Array:
	var list := Sim.moves_list(m)
	if list.is_empty(): return []
	var best: Array = list[0]
	var best_v := -INF
	for mv in list:
		var t := _clone(m, rng.randi())
		t.fx = []
		if not Sim.play(t, mv): continue
		var v := _worth(t) + rng.randf() * 0.3
		if v > best_v:
			best_v = v
			best = mv
	return best

## how good a board is for the level: what its goals still want (less is better, a hit at a time), specials in hand,
## nuggets on their way down, gas not spreading
static func _worth(m: BoardModel) -> float:
	if m.goals_done(): return 1e6
	var v := 0.0
	if not m.gulp.is_empty():
		# the hunt: what the move knocks the lump back by; a harpoon at the mouth wins; a special under his bite
		var kp := m.gulp_push()
		v += float(kp.push) * 12.0
		if int(m.gulp.at) - int(kp.push) < 0: v += 500.0
		# (rock on the neck ahead of the lump bars its way: break it)
		var gtr: Array = m.gulp.track
		for gi in range(maxi(0, int(m.gulp.at) - 4), mini(gtr.size(), int(m.gulp.at) + 2)):
			var gp: Vector2i = gtr[gi]
			v -= float(m.ROCK[gp.x][gp.y]) * 7.0
		for p: Vector2i in m.gulp.bite.cells:
			var bg: BoardModel.Gem = m.G[p.x][p.y]
			if bg and bg.sp != "": v += 25.0
	for g in m.goals:
		var w := 1.0
		match String(g.k):
			"nug": w = 8.0
			"geo", "find": w = 6.0
			"boss": w = 3.0 if m.scale_on() else 0.08
			"gas": w = 1.5
			"pot": w = 10.0     # its metal spills onto the metal goal: break it all the same
			"maiden": w = 10.0
		v -= float(g.left) * w
	# the big blocks: every hit counts, not only the last one
	for b in m.geos:
		if not b.done: v -= float(b.hp) * 0.8
	# a cart: every stone of its colour that goes in counts, not only the last; a keg to set off: every fuse
	for ct in m.carts:
		if not ct.done: v -= float(ct.left) * 0.5
	# stones of a cart's colour already lying round it: a player brings them there on purpose
	if not m.carts.is_empty():
		for r in m.R:
			for c in m.C:
				if m._cart_beside(r, c, m.col(r, c)) >= 0: v += 0.15
	var kegs_goal := m.goal_index("keg") >= 0
	if not m.find.is_empty() and not m.find.done: v -= float(m.find.hp) * 0.8
	for r in m.R:
		for c in m.C:
			var g: BoardModel.Gem = m.G[r][c]
			if g == null: continue
			if g.sp != "": v += 2.5 if g.sp in ["bomb", "orb"] else 1.8
			if g.item == "nug": v += 3.0 * r / float(m.R)
			if m.GAS[r][c]: v -= 0.3
			if m.LOCK[r][c] == 3: v -= 0.6
			if m.LOCK[r][c] == 4: v -= 0.5      # thick ice: each layer is a hit (the goal counts only the last)
			if m.LOCK[r][c] == 6: v -= 0.25     # molten metal
			if kegs_goal and m.KEG[r][c]: v -= float(m.KEG[r][c]) * 0.4
	# the Fire Maiden: gold broken is the prize, and stones that could line up next to her are worth a little
	if not m.maiden.is_empty():
		v += float(m.mined.ore) * 0.6
	# Shubin: gas in the canary's ring silences it (no note this move)
	if m.scale_on():
		for p: Vector2i in m.cage_ring():
			if m.GAS[p.x][p.y]: v -= 4.0
	# Fire Horizon: a crucible's first knock counts (it takes two); Brontes: a charged thunderbolt is near
	for r in m.R:
		for c in m.C:
			if m.POT[r][c] == 2: v -= 0.6
	if m.boss_on() and not m.bolt.is_empty(): v -= float(m.bolt.ch) * 0.8
	# the stone flower: every petal left is worth more the fewer moves there are to take it (its bloom undoes a turn or two)
	if m.boss_on() and not m.flower.is_empty() and int(m.flower.st) > 0:
		v -= float((m.flower.petals as Array).size()) * (3.2 if int(m.flower.st) == 2 else 1.8)
	return v

## the board as it is between moves, to try a move on: every field, the stones copied, its own dice
static var _mp: Array[StringName] = []    # (the fields' names, asked once: asking every stone every time was most of the bot's time)
static var _gp: Array[StringName] = []
static func _fields(o: Object) -> Array[StringName]:
	var out: Array[StringName] = []
	for p in o.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE: out.append(StringName(p.name))
	return out

static func _clone(m: BoardModel, seed_v: int) -> BoardModel:
	var t := BoardModel.new()
	if _mp.is_empty(): _mp = _fields(m)
	var gems := m.G
	for p in _mp:
		if p == &"G":      # (its stones are copied one by one below)
			var rows := []
			for row: Array in gems: rows.append(row.duplicate())
			t.G = rows
			continue
		var v = m.get(p)
		if v is Array or v is Dictionary: v = v.duplicate(true)
		t.set(p, v)
	t.rng = RandomNumberGenerator.new()
	t.rng.seed = seed_v
	for r in t.R:
		var row: Array = t.G[r]
		for c in t.C:
			var g: BoardModel.Gem = m.G[r][c]
			if g == null: continue
			var k := BoardModel.Gem.new(g.id, g.t)
			if _gp.is_empty(): _gp = _fields(g)
			for p in _gp: k.set(p, g.get(p))
			row[c] = k
	return t

## the level's turn, without the show: blasts, removals, specials, falls, nuggets, until the board is still
static func _resolve(m: BoardModel, first: Array, sw: Array, broken: Array) -> int:
	var guard := 0
	while guard < 60:
		guard += 1
		var groups := m.find_groups()
		var ev := first
		first = []
		if groups.is_empty() and ev.is_empty():
			break
		var created := m.groups_to_blast(groups, sw, ev)
		m.fx = []
		m.run_blast(ev)
		for r in m.R:
			for c in m.C:
				var g: BoardModel.Gem = m.G[r][c]
				if g and not g.alive() and g.t >= 0 and g.t < broken.size():
					broken[g.t] += 1
		m.remove_dead()
		m.place_specials(created)
		m.collapse()
		while not m.collect_nuggets().is_empty():
			m.collapse()
		sw = []
	if not m.over and not m.has_moves():
		m.shuffle()
	return guard - 1

## many levels at every depth: averages per level and per win
static func report(per_depth: int) -> String:
	var lines := PackedStringArray(["depth | levels | win% | moves used | stones/level by colour (0..4) | all | per win: colour 0 | per win: iron, own ore"])
	for dl in Data.depths(0).size():
		var wins := 0
		var used := 0
		var tot := [0, 0, 0, 0, 0, 0]
		var c0_win := 0
		var ore_win := [0, 0]
		for i in per_depth:
			var n := 1 + (i % 40)
			var r := play(n, dl, 1000 + dl * 100000 + i)
			used += int(r.used)
			for k in 6: tot[k] += int(r.broken[k])
			if r.won:
				wins += 1
				c0_win += int(r.broken[0])
				ore_win[0] += int(r.mined.iron)
				ore_win[1] += int(r.mined.ore)
		var per := []
		var all := 0
		for k in 5:
			per.append("%.0f" % (tot[k] / float(per_depth)))
			all += tot[k]
		lines.append("%d | %d | %.0f | %.1f | %s | %.0f | %.1f | %.1f, %.1f" % [dl, per_depth, 100.0 * wins / per_depth, used / float(per_depth),
			" ".join(per), all / float(per_depth), c0_win / maxf(1.0, wins), ore_win[0] / maxf(1.0, wins), ore_win[1] / maxf(1.0, wins)])
	return "\n".join(lines)

## the Fire Maiden's chase (Level.MAIDEN) played N times: catches (0..5), gold broken, coins, moves left when all caught
## the plesiosaur's hunt played N times: won, the moves it took, where the lump stood when lost
## the plesiosaur hunt's five levels (LevelGen.HUNT), n boards each: how often won, moves left
static func hunt_report(n: int) -> String:
	var out := "hunt levels, %d each" % n
	var base := 7100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sim_seed="): base += int(a.substr(9)) * 1000
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("hunt_only="): only = int(a.substr(10))
	for lv in LevelGen.HUNT.size():
		if only >= 0 and lv != only: continue
		var won := 0
		var left := 0
		var mv := 0
		for i in n:
			var def := LevelGen.hunt_level(lv, base + lv * 101 + i * 13)
			mv += int(def.moves)
			var r := play(1, int(LevelGen.HUNT[lv].dl), base + i * 7, def, 2)
			if r.won:
				won += 1
				left += int(r.get("left_moves", 0))
		out += " | L%d %.0f%% (moves %.0f, left %.1f)" % [lv + 1, 100.0 * won / n, float(mv) / n, float(left) / maxf(1.0, won)]
	return out

static func gulp_report(n: int) -> String:
	var won := 0
	var used := 0
	var all_used := 0
	for i in n:
		var def: Dictionary = Level.GULP.duplicate(true)
		# `gk=push_max:2,harpoon:1,slide:1/1/0.75`: the rules' numbers tried without touching the code
		for a in OS.get_cmdline_user_args():
			if not a.begins_with("gk="): continue
			var cfg := {}
			for kv in a.substr(3).split(","):
				var k := kv.get_slice(":", 0)
				var v := kv.get_slice(":", 1)
				cfg[k] = Array(v.split("/")).map(func(x: String) -> float: return float(x)) if "/" in v else float(v)
			def.gulp_cfg = cfg
		var base := 5200
		for a in OS.get_cmdline_user_args():
			if a.begins_with("sim_seed="): base += int(a.substr(9)) * 1000      # (another batch of boards)
		var r := play(1, 0, base + i * 13, def, 2)
		all_used += int(r.used)
		if r.won:
			won += 1
			used += int(r.used)
	return "hunt %s, %d runs | won %.0f%% | moves when won %.1f | moves a run %.1f" % [JSON.stringify(BoardModel.GULP), n, 100.0 * won / n, float(used) / maxf(1.0, won), float(all_used) / n]

static func maiden_report(n: int, moves := -1) -> String:
	var def: Dictionary = Level.MAIDEN.duplicate()
	if moves > 0: def.moves = moves
	var hist := [0, 0, 0, 0, 0, 0]
	var gold := 0
	var left := 0
	var alls := 0
	for i in n:
		var r := play(1, 0, 4100 + i * 17, def, 0)
		hist[clampi(int(r.caught), 0, 5)] += 1
		gold += int(r.mined.ore)
		if r.won:
			alls += 1
			left += int(r.moves) - int(r.used)
	return "maiden moves %d, %d runs | caught 0..5: %s | all five %.0f%% | gold %.1f (coins %.0f) | moves left when all %.1f" % [
		int(def.moves), n, str(hist), 100.0 * alls / n, float(gold) / n, float(gold) / n * Level.MAIDEN_COIN, float(left) / maxf(1.0, alls)]

## the boss fight of mine `area` played N times by the autoplayer, at full health and at each 5% step lower
## (one more lost fight each): wins, the board it got to, the health left
static func boss_report(area: int, n: int) -> String:
	var B: Dictionary = Data.AREAS[area].boss
	for x in OS.get_cmdline_user_args():     # fk=moves:2,dmg:60 - the stone flower's numbers to try
		if String(x).begins_with("fk="):
			for kv in String(x).substr(3).split(","): 
				var vs := Array(String(kv.get_slice(":", 1)).split("/")).map(func(q: String) -> float: return float(q))
				B.act.flower[kv.get_slice(":", 0)] = vs if vs.size() > 1 else vs[0]
		if String(x).begins_with("flv="): B.stages[2].every = int(String(x).substr(4))
	if B.has("scale"):
		# Shubin: no health - how often the song wins, the bird falls, the moves run out; moves used; the tilt at the end
		var won := 0
		var fell := 0
		var used := 0
		var tilt := 0.0
		for i in n:
			var r := play(1, Data.depths(area).size(), 900 + i * 13, BoardModel.boss_level(B, 0, int(B.hp)), area)
			if r.won:
				won += 1
				used += int(r.used)
			elif r.fell: fell += 1
			tilt += float(r.tilt)
		return "%s scale %s: won %.0f%% | fell %.0f%% | out of moves %.0f%% | moves used when won %.1f | tilt at the end %.1f" % [
			B.n, JSON.stringify(B.scale), 100.0 * won / n, 100.0 * fell / n, 100.0 * (n - won - fell) / n, used / maxf(1.0, won), tilt / n]
	var lines := PackedStringArray(["%s: hp %d, moves %d (+%d a board) | lost before | win%% | boards reached | hp left when lost | moves used when won" % [B.n, int(B.hp), int(B.moves), int(B.stage_moves)]])
	# (sim_first: the first try only — what the health is tuned on; sim_hp=N: another health to try)
	var first := OS.get_cmdline_user_args().has("sim_first")
	var seed0 := 900   # (sim_seed=N: other fights, to run several processes side by side)
	var base_hp := int(B.hp)
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("sim_hp="): base_hp = int(String(x).get_slice("=", 1))
		if String(x).begins_with("sim_seed="): seed0 = int(String(x).get_slice("=", 1))
	for tries in ([0] if first else [0, 2, 4, 6]):
		var n_st := maxi(1, (B.stages as Array).size())
		var hp := roundi(base_hp * maxf(0.7, 1.0 - 0.05 * tries) / float(n_st)) * n_st
		var wins := 0
		var reach := []
		reach.resize(n_st)
		reach.fill(0)
		var hp_left := 0
		var used := 0
		for i in n:
			var r := play(1, Data.depths(area).size(), seed0 + i * 13 + tries, BoardModel.boss_level(B, 0, hp), area)
			reach[int(r.stage)] += 1
			if r.won:
				wins += 1
				used += int(r.used)
			else:
				hp_left += int(r.hp)
		lines.append("hp %d | %d | %.0f | %s | %.0f | %.1f" % [hp, tries, 100.0 * wins / n, "/".join(reach.map(func(x: int) -> String: return str(x))),
			hp_left / maxf(1.0, n - wins), used / maxf(1.0, wins)])
	if flw.open: lines.append("FLOWER opened %d: cleared at once %d, on the second ring %d, bloomed %d (a fight %.1f / %.1f)" % [
		flw.open, flw.open - flw.second, flw.second - flw.bloom, flw.bloom, float(flw.open) / n, float(flw.bloom) / n])
	return "\n".join(lines)

## generated levels (LevelGen) at every depth of the first mine: how often the autoplayer wins, the moves given and
## used, ore per win. The moves formula in LevelGen is tuned on this.
static func gen_report(per_depth: int, area := 0) -> String:
	var lines := PackedStringArray(["depth | levels | win% | moves given | moves used | per win: iron, own ore | intro win%"])
	# sim_depth=D: only that depth (to run the depths side by side in several processes)
	var only := -1
	for x in OS.get_cmdline_user_args():
		if String(x).begins_with("sim_depth="): only = int(String(x).get_slice("=", 1))
	for dl in Data.depths(area).size():
		if only >= 0 and dl != only: continue
		var wins := 0
		var given := 0
		var used := 0
		var ore := [0, 0]
		var iw := 0
		var ii := 0
		for i in per_depth:
			# the levels' beats in turn (LevelGen.BEAT), so each is measured
			var beat: String = ["easy", "normal", "hard", "super"][i % 4]
			var def := LevelGen.make(area, dl, 5000 + dl * 1000 + i, false, 1 + i % 4 if i else 0, beat)
			# sim_free: moves without end, so `used` is what the level really needs (for fitting LevelGen.WORK)
			var given0 := int(def.moves)
			if OS.get_cmdline_user_args().has("sim_free"): def.moves = 120
			var r := play(1 + i % 20, dl, 77 + dl * 1000 + i, def, area)
			given += int(def.moves)
			if OS.get_cmdline_user_args().has("sim_rows"):
				print("ROW ", JSON.stringify({dl = dl, beat = def.get("beat", ""), left = r.left, ore = [int(r.mined.iron), int(r.mined.ore)], ore_play = [int(r.mined_play.iron), int(r.mined_play.ore)], spare = r.left_moves, rich = def.get("rich", false), goal0 = r.goal0, moves = def.moves, given = given0, feats = def.get("feats", []), count = def.count, won = r.won, used = r.used, scheme = def.get("scheme", ""), cells = String(def.map).replace("|", "").length() - String(def.map).count("#")}))
			used += int(r.used)
			if def.intro:
				ii += 1
				if r.won: iw += 1
			if r.won:
				wins += 1
				ore[0] += int(r.mined.iron)
				ore[1] += int(r.mined.ore)
		lines.append("%d | %d | %.0f | %.1f | %.1f | %.1f, %.1f | %s" % [dl, per_depth, 100.0 * wins / per_depth, given / float(per_depth),
			used / float(per_depth), ore[0] / maxf(1.0, wins), ore[1] / maxf(1.0, wins), ("%d/%d" % [iw, ii]) if ii else "-"])
	return "\n".join(lines)

## what minerals bring in: how often a level has a sealed find and geodes, and what those stones sell for.
## Only builds levels (no play), so it is quick.
static func minerals(per_depth: int) -> String:
	var lines := PackedStringArray(["depth | find in level % | find value avg / median / max | geodes per level | geode stone avg"])
	for dl in 4:
		var finds := []
		var geodes := 0
		var gvals := []
		for i in per_depth:
			var m := BoardModel.new()
			m.rng.seed = 5000 + dl * 100000 + i
			m.setup(1 + (i % 40), [], dl, Save.d.eq, 0)
			if not m.find.is_empty(): finds.append(int(m.find.stone.value))
			geodes += m.geos.size()
			for k in m.geos.size():
				gvals.append(int(Stones.roll(Save.next_uid(), 0, 0.5 + dl * 0.35, dl).value))
		finds.sort()
		var avg := 0.0
		for v in finds: avg += v
		avg /= maxf(1.0, finds.size())
		var gavg := 0.0
		for v in gvals: gavg += v
		gavg /= maxf(1.0, gvals.size())
		lines.append("%d | %.0f | %.0f / %d / %d | %.2f | %.0f" % [dl, 100.0 * finds.size() / per_depth, avg,
			finds[finds.size() / 2] if finds.size() else 0, finds[-1] if finds.size() else 0, geodes / float(per_depth), gavg])
	return "\n".join(lines)
