class_name BoardModel
extends RefCounted
## The match-3 board as pure data and rules, with no drawing.
## A move is resolved as one time-ordered blast; everything the view needs to show is appended to `fx`
## as {t (ms after the blast starts), type, ...}. The view plays those; the model is already in its final state.

## the board's size: from the level's map (rows x the longest row), at most MAX_R x MAX_C; 9 x 8 without a map
var R := 9
var C := 8
const MAX_R := 11
const MAX_C := 9
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const QUAD := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]

class Gem:
	var id: int
	var t: int = -1            # colour, -1 for specials and items
	var sp: String = ""        # "", rh, rv, bomb, drill, orb
	var item: String = ""      # "", nug
	var ore: String = ""       # "", iron (the common ore), ore (the mine's own): one unit when it breaks
	var die_t: float = -1.0    # blast time it was destroyed at, -1 while alive
	var merge := Vector2i(-1, -1)   # cell it slides into when it melts into a new special
	var carry: String = ""     # a drill carrying another special to its target
	var spawn_y: float = 0.0   # where a freshly dropped stone starts, in rows (negative = above)
	var convert_t: float = -1.0
	var convert_sp: String = ""
	func _init(i: int, colour: int) -> void:
		id = i
		t = colour
	func alive() -> bool:
		return die_t < 0.0

var rng := RandomNumberGenerator.new()
var uid := 1
var G := []
var ROCK := []
var ROCK_MAX := []   # how hard each rock started: a granite (2) stays granite, cracked, once hit
var MUD := []
var GAS := []
## LOCK 7: a blot of the Kraken's ink on the cove's levels (Royal Match's Roof Tile, docs/obstacles.md): the stone under it
## is hidden and held - it can't be moved or matched, and only a special or a booster washes the ink off
var LOCK := []      # 1: timber, 2: malachite crust (Copper Mountain: cracks off from a match beside it too), 3: a tentacle's grip,
                    # 4/5: ice (Proval: a stone frozen in, thick then cracked; a hit or a match beside it takes a layer)
                    # 6: molten metal (Fire Horizon, Royal Match's Honey): the stone under it can't be moved or
                    # matched; a match beside it or any hit clears it (Brontes' hammer and bolt pour it too)
var NOD := []       # a malachite nodule's layers, 0 = none (Copper Mountain): cut off, it gives its layers as ore
var NOD_T := []     # moves until it grows its next layer
var CAGE := []      # the canary's cage on Shubin's board (2x2, "Q" on the map: its top left): a wall nothing falls through
## the canary's cage: {r, c} (its top left)
var cage := {}
var FLW := []       # the cells of the Mistress' stone flower (2x2, "F" on her board's map: its top left)
## her stone flower: {r, c, st (0 a bud, 1 the inner ring out, 2 the outer), left (moves to the next step), petals (the
## names still on)} - flower_turn()
var flower := {}
## the Kraken (Whalebone Cove): ink hides stones, still playable (moves left before it thins away); the tide floods the
## bottom rows (moves left: its stones can't move, match or be hit); SEA: 1 the maelstrom's water in the middle of its
## ring (3x3, "O" on the map: its top left), 2 his eye (2x2, "E")
var INK := []
var TIDE := []
var SEA := []
## his tentacles: [{id, cells: from the rim to the tip}], their stones gripped (LOCK 3); a hit cuts one there, a match
## beside its tip cuts the tip; left on the board, each drags the stone at its tip into the deep when he acts, and heals him
var tentacles := []
## the cove's own tide (its levels, not the fight): every `every` moves the sea floods the bottom `rows` rows for `moves`
## moves - nothing there moves, matches or is hit - then ebbs; `wait` - moves till the next flood (1: it rises now)
var tide := {}
## the plesiosaur hunt's levels: kelp grips stones (LOCK 2, the crust's rule: a match beside it tears it off, goal
## "crust") and spreads - every `every` moves it grips `n` more stones, beside the kelp there first. {every, n, wait}
var kelp := {}
## a level against the clock (the hunt's hourglass): seconds left; 0 - a level of moves
var timed := 0.0

## kelp, not malachite, is what LOCK 2 is on this board (the hunt and its levels)
func kelp_on() -> bool:
	return not gulp.is_empty() or not kelp.is_empty()
var _tid := 0
## the maelstrom's ring round its water, clockwise: its stones go round a cell after every move
var ring := []
## his eye on the last board: {r, c, shut (moves it stays shut after a hit)}
var eye := {}
## Fire Horizon (docs/obstacles.md): POT a crucible (Royal Match's Honey Pot) - a blocker, 2 knocks (a match beside it
## or a hit, once a blast): broken, it spills molten metal (LOCK 6) over the plain stones round it. TUBE: a billet (Royal
## Match's Metal Tube) - a bar of blocker cells (index into tubes, -1 none) fixed by its base to the board's edge; only
## specials and boosters touch it, each blast melting the cell at its free tip, so it shrinks towards its base; the
## last cell gone, it is gone. In Brontes' fight a broken
## crucible and each cell melted off a billet hurt him. ANV: his anvil (2x2, "A" on the map: its top left), the
## thunderbolt on it
var POT := []
var TUBE := []
var tubes := []      # {cells: [Vector2i] from the base at the edge to the tip, vert}
var ANV := []
## the thunderbolt he forges on his anvil: {r, c, ch (its charge), cols (where it will strike, set the move before), daze
## (moves he stays dazed: hits hurt twice)}; it charges every move nobody struck the anvil, each blast on it takes a
## charge off; at 0 he is dazed, full it strikes
var bolt := {}
var _anvil_hit := false
var GEOC := []
var VOID := []
var FIND := []
## the gallery's own works (docs/board-mechanics.md): a mine cart to fill with stones of its colour cleared beside it,
## then it rolls away (CART: index into carts, -1 none); powder kegs, a fuse burnt by each hit or match beside, the last
## one blowing up the 3x3 round it (KEG: fuses left); the dark (DARK 1: unlit floor - whatever a blast that started in
## the light clears there is lit); the ore bucket, each knock tipping a nugget onto a stone under it (BUCKET:
## nuggets left); the conveyor (Royal Match's Conveyor Belt, docs/obstacles.md §5): a solid strip of slots, every slot
## a malachite basket riding a slot along after every move; a match beside a slot or a hit on it knocks the basket there
## (an open one breaks, one under a tarp loses the tarp first); the last basket gone, the conveyor goes and its cells
## are board again (BELT: index into belts, -1 none)
var CART := []
var carts := []      # {r, c, w, h, t (colour), need, left, done}
var KEG := []
var DARK := []
var BUCKET := []
var BELT := []
var belts := []      # {cells: [Vector2i] in the order the baskets ride, hp: [per slot: 0 empty, 1 open, 2 under a tarp], vert, done}
var LAMP := []       # the dark's lanterns, each standing in its cell ("L"), a pool of light round it
var _to_cart := {}   # cell key -> cart: a match of the cart's colour touching it goes into it whole (groups_to_blast)
const KEG_FUSES := 3
const KEG_BANG := 260.0   # ms from the last fuse to the bang

var n := 1
var depth := 0
var moves := 0
var hard := false
var beat := ""      # a generated level's place in the rhythm (LevelGen.BEAT): easy | normal | hard | super
var colors := 5
var goals := []      # {k, t, left}
var over := false
var coins_won := 0
var continues := 0   # times "five more moves" was bought in this level
var bonus := []      # stones freed from geodes, opened after the level
var geos := []       # {r, c, w, h, hp, hp_max, done}: a done geode stays on the board, an empty shell of rock
var gas_hit := false
var find := {}       # the sealed specimen: {r, c, w, h, hp, hp_max, integ, stone, done}
## where the find goes, rolled even when no stone is (the level window's preview: roll_find false): {r, c, w, h}, or {}
## when its map asks for none or no spot fits it — the window then promises none (it used to, and the board had none)
var find_plan := {}
## the boss fight (empty in an ordinary level): {B (the boss's data), stage, k (actions so far), timer,
## intent {act, cells}, clear (this board's share of health is gone)}. Its health is the "boss" goal.
var boss := {}
## the Fire Maiden (docs/fire-maiden.md), the bonus chase: {r, c (where she stands), marks (the cells she may leap to
## next, shown ahead), caught (how many times), cool (stone id -> moves before the gold of her last leaps cools)}
var maiden := {}
var guests := false   # a level of the road, not of a hunt or a story: its geodes may hold a guest (Guests)
const MAIDEN_CATCH := 5
static var MAIDEN_REACH := 0   # how near a cleared cell catches her: 0 - only the stone she stands on (beside her was too easy)
## the plesiosaur's hunt (CLAUDE.md 22.11): his neck lies round the board, the swallowed find a lump of light in it.
## {cfg, stage (the board: 0 belly .. 2 throat), track (the edge cells along this board's neck, the top end first),
## sides, at (the lump's place on it), stun, acc, wait, bite {cells, left}, lost}
var gulp := {}
var _gulp_fx := {}          # cells a special's blast reached this move (a harpoon, if one is by the lump)
var dead_cells: Array = []   # the cells cleared since the move began (a match beside the Fire Maiden catches her)
## a colour new stones are not made of (-1: any): the Mistress' lizards carry off the greens and none come back
var skip_colour := -1
var area_i := 0
## ore: which colour holds which kind, how often a stone of that colour holds it, what this level has broken
var ore_col := {}    # colour -> "iron" | "ore"
var ore_p := {}      # kind -> chance a new stone of its colour is ore-bearing
var mined := {iron = 0, ore = 0}
## the win's finale (Level._finale: the specials left and the moves left as dynamite) mines ore like any blast - so a
## win with moves to spare brings more (18.11; 11.11 it mined none, and saving moves was for nothing)
var finale := false
## a stone of an ore colour holds ore about one time in 5 (~10 of each ore a win, the finale's ~3 with it); a vein
## worked down to its last tenth, a third as often
const ORE_P := 0.19
const NOD_EVERY := 3    # a nodule grows a layer every this many moves
const NOD_SPREAD := 2   # a full nodule that grows on crusts this many stones round it and starts again
const ORE_POOR := 1.0 / 3.0
## the shapes a find comes sealed in, [w, h, weight]
const FIND_SHAPES := [[2, 2, 4.0], [2, 1, 2.0], [1, 2, 2.0], [3, 1, 1.0], [1, 3, 1.0]]

## how many hits a big block takes: more the deeper the mine and the later the level, 3 to 8
static func block_hp(level_n: int, dl: int) -> int:
	return clampi(3 + level_n / 10 + dl, 3, 8)

static func cells_of(b: Dictionary) -> Array:
	var out := []
	for dr in int(b.get("h", 2)):
		for dc in int(b.get("w", 2)):
			out.append(Vector2i(int(b.r) + dr, int(b.c) + dc))
	return out
var lift := 0        # equipment levels the rules care about
var vent := 0

var fx := []
var _cleared := {}
var _aimed := {}   # cells a drill already flies to this move: the next drill picks another
var _fell := {}    # cells a stone fell (or spawned) into in the last collapse: a cascade's special appears there
var _rock_hit := {}
var _geo_hit := {}
var _find_hit := false
var _max_t := 0.0
var _q := []

# ------------------------------------------------------------------ setup

func _grid(v) -> Array:
	var a := []
	for r in R:
		var row := []
		row.resize(C)
		row.fill(v)
		a.append(row)
	return a

func new_gem(colour: int = -2) -> Gem:
	if colour == -2:
		colour = rng.randi_range(0, colors - 1)
		if colour == skip_colour and colors > 1:
			colour = (colour + rng.randi_range(1, colors - 1)) % colors
	var g := Gem.new(uid, colour)
	uid += 1
	var kind: String = ore_col.get(colour, "")
	if kind != "" and rng.randf() < float(ore_p.get(kind, 0.0)):
		g.ore = kind
	return g

## how rich this level's ore is: the mine picks the colours, the depth's veins the density
## (vein = [iron left, own ore left] or [] for none; poor once it is down to its unminable last tenth)
func set_ore(area: int, dl: int, vein: Array, rich := false, iron := true) -> void:
	var O: Dictionary = Data.ore(area)
	var D: Dictionary = Data.depth(area, dl)
	ore_col = {int(O.iron): "iron", int(O.local): "ore"}
	var own_k := float(O.get("p", 1.0))   # a mine whose ore also comes from elsewhere (nodules) has fewer ore stones
	ore_p = {}
	for i in 2:
		var kind: String = ["iron", "ore"][i]
		var stock: int = int(D.fe) if i == 0 else int(D.au)
		var left: int = int(vein[i]) if vein.size() > i else stock
		var p := ORE_P * (ORE_POOR if left <= vein_floor(stock) else 2.0 if rich else 1.0) * (own_k if i == 1 else 1.0)
		ore_p[kind] = p if iron or kind == "ore" else 0.0

# ------------------------------------------------------------------ the boss

func boss_on() -> bool:
	return not boss.is_empty()

## the health this board starts from and the line it can't be pushed past: each board is an equal share of it
## (a third at the bosses of three boards, a quarter at the apprentice's four)
func boss_stages() -> int:
	return maxi(1, (boss.B.stages as Array).size())

func boss_last_stage() -> bool:
	return int(boss.stage) >= boss_stages() - 1

func boss_top() -> int:
	var n_st := boss_stages()
	return roundi(_boss_hp_max() * (n_st - int(boss.stage)) / float(n_st))

func boss_floor() -> int:
	var n_st := boss_stages()
	return roundi(_boss_hp_max() * (n_st - 1 - int(boss.stage)) / float(n_st))

func _boss_hp_max() -> int:
	return int(boss.get("hp_max", int(boss.B.hp)))

func boss_hp() -> int:
	var gi := goal_index("boss")
	return int(goals[gi].left) if gi >= 0 else 0

func _boss_damage(dmg: int, r: int, c: int, t: float) -> void:
	if boss.clear: return
	var gi := goal_index("boss")
	var g: Dictionary = goals[gi]
	var fl := boss_floor()
	if int(bolt.get("daze", 0)) > 0: dmg *= 2
	g.left = maxi(fl, int(g.left) - dmg)
	# (25.12, the user: at 1069 of 3201 the bar stood at the mark and the board stayed) under a hundredth of his health
	# from the mark counts as reaching it; his last board still goes down to nothing
	if fl > 0 and int(g.left) - fl < _boss_hp_max() * 0.01: g.left = fl
	if g.left <= fl and fl > 0: boss.clear = true
	_fx(t, "boss_hit", {dmg = dmg, r = r, c = c, left = g.left})

## this board's share of health is gone: the next board comes in
func boss_stage_clear() -> bool:
	return boss_on() and bool(boss.clear)

## the next board of the fight: a new shape, the health and moves carried over, a few moves more
func next_stage() -> void:
	var keep := boss.duplicate()
	var hp := boss_hp()
	var mv := moves + int(keep.B.stage_moves)
	var st: int = int(keep.stage) + 1
	setup(n, [], depth, {lift = lift, vent = vent}, area_i, false, boss_level(keep.B, st, keep.get("hp_max", int(keep.B.hp))))
	boss = keep
	boss.stage = st
	boss.clear = false
	goals[goal_index("boss")].left = hp
	moves = mv
	boss_plan()

## a board of the fight as a level def
static func boss_level(B: Dictionary, stage: int, hp_max: int) -> Dictionary:
	return {boss = B, stage = stage, hp = hp_max, map = B.stages[stage].map, goals = [["boss"]], moves = int(B.moves),
		gen = true, colors = 5, m = int(B.m)}

## what the boss does next and where, shown ahead: the board's actions in turn
func boss_plan() -> void:
	if scale_on():
		_shubin_plan()
		return
	var S: Dictionary = boss.B.stages[boss.stage]
	var acts: Array = S.acts
	var act: String = acts[int(boss.k) % acts.size()]
	boss.k = int(boss.k) + 1
	boss.timer = maxi(1, int(S.every) - (1 if int(boss.B.get("tier", 1)) >= 3 else 0))
	var cells := []
	var A: Dictionary = boss.B.act.get(act, {})
	if act in ["coils", "rockfall", "breath", "crust"]:
		var cand := []
		for r in range(1, R - 1):
			for c in C:
				var g: Gem = G[r][c]
				if playable(r, c) and g and g.sp == "" and g.item == "" and not LOCK[r][c] and not MUD[r][c]:
					cand.append(Vector2i(r, c))
		for k in mini(int(A.get("n", 4)), cand.size()):
			cells.append(cand.pop_at(rng.randi_range(0, cand.size() - 1)))
	if act == "lizards":
		cells = lizard_marks()
	if act == "tentacle":
		cells = _tentacle_path(A) if tentacles.size() < int(A.get("max", 3)) else []
	if act == "ink":
		cells = _ink_cells()
	if act == "tide":
		cells = _tide_cells(int(A.get("rows", 2)))
	if act == "hammer":
		cells = _hammer_cells()
	if act == "crucible":
		cells = _plain_cells(int(A.get("n", 2)), true)
	if act == "forge":
		cells = _tube_cells(int(A.get("len", 3)))
	boss.intent = {act = act, cells = cells}

# ------------------------------------------------------------------ Shubin and the canary (docs/mine8-shubin.md §7)
# No health: a balance scale. Its left pan is the canary's SONG - a note for every move it sings, and it sings while no
# gas is in the ring of cells round its cage; its right pan is the GAS on the board now (each cell weighs GAS_W notes).
# The tilt (song - gas) sinks Shubin into sleep: up at "win" he sleeps, the fight is won; down at "lose" he wakes and the
# canary falls. Between, where the needle stands is his mood: dozing, stirring, coughing - his acts get worse.

func scale_on() -> bool:
	return boss_on() and boss.B.has("scale")

func gas_count() -> int:
	var k := 0
	for r in R:
		for c in C:
			if GAS[r][c]: k += 1
	return k

func scale_tilt() -> float:
	return float(boss.song.notes) - float(boss.B.scale.get("gas_w", 2)) * gas_count()

## his mood by the needle: 0 dozing, 1 stirring, 2 coughing
func shubin_mood() -> int:
	var th: Array = boss.B.scale.get("moods", [-3, -7])
	var tl := scale_tilt()
	if tl > float(th[0]): return 0
	if tl > float(th[1]): return 1
	return 2

## the boss goal stands for how far the song still is from putting him to sleep
func scale_goal() -> void:
	var gi := goal_index("boss")
	if gi < 0: return
	goals[gi].left = maxi(0, ceili(float(boss.B.scale.win) - scale_tilt()))

func scale_lost() -> bool:
	return scale_on() and scale_tilt() <= float(boss.B.scale.lose)

## the ring of cells round the cage (the air the canary breathes)
func cage_ring() -> Array:
	var out := []
	if cage.is_empty(): return out
	for r in range(int(cage.r) - 1, int(cage.r) + 3):
		for c in range(int(cage.c) - 1, int(cage.c) + 3):
			if playable(r, c) and not CAGE[r][c]: out.append(Vector2i(r, c))
	return out

func canary_quiet() -> bool:
	return cage_ring().any(func(p: Vector2i) -> bool: return GAS[p.x][p.y] > 0)

## how far a cell is from the cage (cells, the cage's own square counts 0)
func cage_dist(r: int, c: int) -> int:
	if cage.is_empty(): return 99
	var dr := maxi(0, maxi(int(cage.r) - r, r - int(cage.r) - 1))
	var dc := maxi(0, maxi(int(cage.c) - c, c - int(cage.c) - 1))
	return maxi(dr, dc)

## the canary's move after the player's: it sings (a note on the scale) while its ring is clear of gas
func song_turn() -> Dictionary:
	var q := canary_quiet()
	boss.song.quiet = q
	if not q: boss.song.notes = int(boss.song.notes) + 1
	scale_goal()
	return {sang = not q}

## the fight opens in trouble: the seam full of gas, some of it right at the cage (the bird silent) - first steady the
## air, then sing him to sleep (B.scale.gas0: ring - clouds in the cage's ring, n - the rest, apart, anywhere)
func _shubin_gas0() -> void:
	var G0: Dictionary = boss.B.scale.get("gas0", {})
	var cells := []
	var ring := cage_ring().filter(func(p: Vector2i) -> bool: return _plain(p.x, p.y))
	for k in mini(int(G0.get("ring", 0)), ring.size()):
		cells.append(ring.pop_at(rng.randi_range(0, ring.size() - 1)))
	cells.append_array(_gas_cells(int(G0.get("n", 0)), 2))
	for p: Vector2i in cells:
		G[p.x][p.y] = null
		GAS[p.x][p.y] = 1

## what he does next, by his mood now (B.moods[mood]: every, acts in turn)
func _shubin_plan() -> void:
	var md := shubin_mood()
	var M: Dictionary = boss.B.moods[md]
	var acts: Array = M.acts
	var act: String = acts[int(boss.k) % acts.size()]
	boss.k = int(boss.k) + 1
	boss.timer = int(M.every)
	boss.mood = md
	var cells := []
	var A: Dictionary = boss.B.act.get(act, {})
	match act:
		"sigh":
			var nn: Array = A.get("n", [2, 3, 3])
			var near := int(A.get("near", 3)) if md == 0 else 2 if md == 1 else 1
			cells = _gas_cells(int(nn[md]), near)
		"cough":
			cells = _cough_cells()
		"knock":
			var cand := []
			for r in range(1, R - 1):
				for c in C:
					if cage_dist(r, c) == 2 and _plain(r, c): cand.append(Vector2i(r, c))
			for k in mini(int(A.get("n", 2)), cand.size()):
				cells.append(cand.pop_at(rng.randi_range(0, cand.size() - 1)))
	boss.intent = {act = act, cells = cells}

## n plain stones for gas to come out of, at least `near` cells from the cage, apart from each other
func _gas_cells(n_want: int, near: int) -> Array:
	var cand := []
	for r in R:
		for c in C:
			if _plain(r, c) and cage_dist(r, c) >= near: cand.append(Vector2i(r, c))
	var out := []
	while out.size() < n_want and not cand.is_empty():
		var p: Vector2i = cand.pop_at(rng.randi_range(0, cand.size() - 1))
		if out.any(func(q: Vector2i) -> bool: return absi(q.x - p.x) + absi(q.y - p.y) <= 1): continue
		out.append(p)
	return out

## the cough: a 3x3 of gas bursting out right beside the cage (touching its ring), on one side or another
func _cough_cells() -> Array:
	if cage.is_empty(): return []
	var best := []
	var best_v := -1
	var cr := int(cage.r)
	var cc := int(cage.c)
	var sz := int((boss.B.act.get("cough", {}) as Dictionary).get("size", 3))
	for p: Vector2i in [Vector2i(cr - 1 - sz, cc), Vector2i(cr + 2, cc), Vector2i(cr, cc - 1 - sz), Vector2i(cr, cc + 2),
			Vector2i(cr - 1 - sz, cc - 1 - sz), Vector2i(cr - 1 - sz, cc + 2), Vector2i(cr + 2, cc - 1 - sz), Vector2i(cr + 2, cc + 2)]:
		var cells := []
		for dr in sz:
			for dc in sz:
				if _plain(p.x + dr, p.y + dc): cells.append(Vector2i(p.x + dr, p.y + dc))
		var v := cells.size() * 10 + rng.randi_range(0, 9)
		if v > best_v:
			best_v = v
			best = cells
	return best

## his act lands: gas out of the marked stones, the gas drifting a cell towards the canary, rocks off the roof
func _shubin_act(out: Dictionary) -> void:
	var it: Dictionary = boss.intent
	var A: Dictionary = boss.B.act.get(it.act, {})
	match String(it.act):
		"sigh", "cough":
			var cells: Array = it.cells.filter(func(p: Vector2i) -> bool: return _plain(p.x, p.y))
			if cells.is_empty() and it.act == "sigh":
				cells = _gas_cells((A.get("n", [2, 3, 3]) as Array)[int(boss.get("mood", 0))], 2)
			for p: Vector2i in cells:
				out.removed.append((G[p.x][p.y] as Gem).id)
				G[p.x][p.y] = null
				GAS[p.x][p.y] = 1
				out.cells.append(p)
		"drift":
			# every gas cloud creeps a cell towards the cage, onto a plain stone there (the nearest clouds first)
			var gas := []
			for r in R:
				for c in C:
					if GAS[r][c]: gas.append(Vector2i(r, c))
			gas.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return cage_dist(a.x, a.y) < cage_dist(b.x, b.y))
			out.moved = []
			for p: Vector2i in gas:
				var d0 := cage_dist(p.x, p.y)
				if d0 <= 1: continue
				var best := Vector2i(-1, -1)
				for d in DIRS8:
					var q: Vector2i = p + d
					if _plain(q.x, q.y) and cage_dist(q.x, q.y) < d0 and not CAGE[q.x][q.y]:
						best = q
						break
				if best.x < 0: continue
				out.removed.append((G[best.x][best.y] as Gem).id)
				G[best.x][best.y] = null
				GAS[best.x][best.y] = 1
				GAS[p.x][p.y] = 0
				out.moved.append([p, best])
				out.cells.append(best)
		"knock":
			for p: Vector2i in it.cells:
				if not _plain(p.x, p.y): continue
				out.removed.append((G[p.x][p.y] as Gem).id)
				G[p.x][p.y] = null
				ROCK[p.x][p.y] = 1
				ROCK_MAX[p.x][p.y] = 1
				out.cells.append(p)
	scale_goal()

## a plain stone Brontes may work on: no special, nugget, lock, blocker
func _plain(r: int, c: int) -> bool:
	if not open(r, c) or LOCK[r][c]: return false
	var g: Gem = G[r][c]
	return g != null and g.sp == "" and g.item == ""

## n plain stones at random, apart from each other (away: not next to another chosen one or a billet)
func _plain_cells(n_want: int, away := false) -> Array:
	var cand := []
	for r in range(1, R - 1):
		for c in C:
			if _plain(r, c): cand.append(Vector2i(r, c))
	var out := []
	while out.size() < n_want and not cand.is_empty():
		var p: Vector2i = cand.pop_at(rng.randi_range(0, cand.size() - 1))
		if away and (out.any(func(q: Vector2i) -> bool: return absi(q.x - p.x) + absi(q.y - p.y) <= 2) \
				or DIRS4.any(func(d: Vector2i) -> bool: return playable(p.x + d.x, p.y + d.y) and POT[p.x + d.x][p.y + d.y] > 0)):
			continue
		out.append(p)
	return out

## where his hammer comes down: a 3x3 of the board with the most plain stones (the specials there don't count: he
## doesn't aim at them, but a player may leave one there for him); never the same place twice running
func _hammer_cells() -> Array:
	var best := []
	var best_v := -INF
	var was: Array = boss.get("hammer_was", [])
	for k in 40:
		var r := rng.randi_range(1, R - 2)
		var c := rng.randi_range(1, C - 2)
		var cells := []
		var v := 0.0
		for dr in range(-1, 2):
			for dc in range(-1, 2):
				var p := Vector2i(r + dr, c + dc)
				if not playable(p.x, p.y) or ANV[p.x][p.y]: continue
				cells.append(p)
				if _plain(p.x, p.y): v += 1.0
		if not was.is_empty() and Vector2i(r, c) == was[0]: v -= 6.0
		v += rng.randf() * 2.0
		if v > best_v:
			best_v = v
			best = cells
			boss.hammer_at = Vector2i(r, c)
	boss.hammer_was = [boss.get("hammer_at", Vector2i.ZERO)]
	return best

## where he lays a billet: fixed to the board's edge, n plain stones in from a side (along a row) or up from the bottom
## (shorter if none is that long, never under 2), not on the top row nor beside another billet. Base first
func _tube_cells(n_want: int) -> Array:
	for want in range(n_want, 1, -1):
		var cand := []
		var starts := []   # [base cell, the way in]
		for r in range(1, R - 1):
			for c in C:
				if not playable(r, c): continue
				if not playable(r, c - 1): starts.append([Vector2i(r, c), Vector2i(0, 1)])
				if not playable(r, c + 1): starts.append([Vector2i(r, c), Vector2i(0, -1)])
		for c in C:
			for r in range(R - 1, 1, -1):
				if playable(r, c) and not playable(r + 1, c): starts.append([Vector2i(r, c), Vector2i(-1, 0)])
		for st: Array in starts:
			var run := []
			for i in want:
				var p: Vector2i = (st[0] as Vector2i) + (st[1] as Vector2i) * i
				var near := false
				for d: Vector2i in DIRS4:
					if playable(p.x + d.x, p.y + d.y) and TUBE[p.x + d.x][p.y + d.y] >= 0: near = true
				if p.x < 1 or not _plain(p.x, p.y) or near: break
				run.append(p)
			if run.size() == want: cand.append(run)
		if not cand.is_empty(): return cand[rng.randi_range(0, cand.size() - 1)]
	return []

## a billet from its cells, base first: {cells, base, dir (base -> tip), vert}. A billet of one cell points away from
## the edge it is fixed to
func _tube_of(cells: Array) -> Dictionary:
	var base: Vector2i = cells[0]
	var dir := Vector2i(0, 1)
	if cells.size() > 1: dir = (cells[1] as Vector2i) - base
	else:
		for d: Vector2i in DIRS4:
			if not playable(base.x - d.x, base.y - d.y): dir = d
	return {cells = cells, base = base, dir = dir, vert = dir.x != 0}

## the cells of the billets still on the board
func tube_left() -> int:
	var k := 0
	for tb: Dictionary in tubes: k += (tb.cells as Array).size()
	return k

## a broken crucible's metal runs over the plain stones round it (the 8 cells); a metal goal grows by them
const POT_SPILL := 180.0
func _spill(t: float, r: int, c: int) -> void:
	var cells := []
	for d: Vector2i in DIRS8:
		var p := Vector2i(r + d.x, c + d.y)
		if not open(p.x, p.y) or LOCK[p.x][p.y] or _cleared.has(p.x * C + p.y): continue
		var g: Gem = G[p.x][p.y]
		if g == null or g.sp != "" or g.item != "" or not g.alive(): continue
		LOCK[p.x][p.y] = 6
		cells.append(p)
	var gi := goal_index("metal")
	if gi >= 0: goals[gi].left = int(goals[gi].left) + cells.size()
	_fx(t, "spill", {r = r, c = c, cells = cells})

## the forge's own move after each of the player's (Brontes): the thunderbolt charges unless the anvil was struck -
## full, it strikes the columns marked the move before; his daze wears off. Returns {bolt: {cols, cells, heal} | {}}
func forge_turn() -> Dictionary:
	var out := {bolt = {}}
	if not boss_on(): return out
	if not bolt.is_empty():
		var TA: Dictionary = boss.B.act.get("bolt", {})
		if int(bolt.daze) > 0:
			bolt.daze = int(bolt.daze) - 1
			if int(bolt.daze) == 0: bolt.ch = int(TA.get("reset", 2))
		elif not _anvil_hit:
			bolt.ch = int(bolt.ch) + 1
		if int(bolt.daze) == 0 and int(bolt.ch) >= int(TA.get("max", 6)):
			out.bolt = _bolt_strike(TA)
		elif int(bolt.daze) == 0 and int(bolt.ch) == int(TA.get("max", 6)) - 1 and (bolt.cols as Array).is_empty():
			bolt.cols = _bolt_cols()
		elif int(bolt.ch) < int(TA.get("max", 6)) - 1:
			bolt.cols = []
	_anvil_hit = false
	return out

## the two columns the thunderbolt will strike: among the fullest, one each side of the anvil
func _bolt_cols() -> Array:
	var left := []
	var right := []
	for c in C:
		var n_c := 0
		for r in R:
			if playable(r, c) and not ANV[r][c]: n_c += 1
		if n_c == 0: continue
		if c < int(bolt.c): left.append([c, n_c + rng.randf()])
		elif c > int(bolt.c) + 1: right.append([c, n_c + rng.randf()])
	var out := []
	for side: Array in [left, right]:
		if side.is_empty(): continue
		side.sort_custom(func(a, b): return a[1] > b[1])
		out.append(int(side[rng.randi_range(0, mini(2, side.size() - 1))][0]))
	return out

## the cells the thunderbolt will strike (its columns'), [] while none are marked
func bolt_cells() -> Array:
	var out := []
	if bolt.is_empty(): return out
	for c: int in bolt.get("cols", []):
		for r in R:
			if playable(r, c) and not ANV[r][c]: out.append(Vector2i(r, c))
	return out

## the thunderbolt strikes its columns: molten metal over their plain stones, he heals; it starts again low
func _bolt_strike(TA: Dictionary) -> Dictionary:
	if (bolt.cols as Array).is_empty(): bolt.cols = _bolt_cols()
	var res := {cols = (bolt.cols as Array).duplicate(), cells = [], heal = 0}
	for p: Vector2i in bolt_cells():
		if _plain(p.x, p.y):
			LOCK[p.x][p.y] = 6
			res.cells.append(p)
	var gi := goal_index("boss")
	var before := int(goals[gi].left)
	goals[gi].left = mini(boss_top(), before + int(TA.get("heal", 100)))
	res.heal = int(goals[gi].left) - before
	bolt.ch = int(TA.get("reset", 2))
	bolt.cols = []
	return res

## a stone a tentacle can take hold of
func _grip_ok(r: int, c: int) -> bool:
	if not open(r, c) or LOCK[r][c] or Vector2i(r, c) in ring: return false
	var g: Gem = G[r][c]
	return g != null and g.sp == "" and g.item == ""

## a tentacle's way onto the board: from a cell on the rim inwards, mostly straight, now and then turning;
## its length from the act's "len" [min, max]. [] when none fits
func _tentacle_path(A: Dictionary) -> Array:
	var L: Array = A.get("len", [3, 5])
	var starts := []
	for r in R:
		for c in C:
			if not _grip_ok(r, c): continue
			for d: Vector2i in DIRS4:
				if not playable(r - d.x, c - d.y): starts.append([Vector2i(r, c), d])
	for k in mini(30, starts.size()):
		var s: Array = starts.pop_at(rng.randi_range(0, starts.size() - 1))
		var want := rng.randi_range(int(L[0]), int(L[1]))
		var path: Array = [s[0]]
		var dir: Vector2i = s[1]
		while path.size() < want:
			var opts := []
			for nd: Vector2i in [dir, dir, dir, Vector2i(dir.y, dir.x), Vector2i(-dir.y, -dir.x)]:
				var q: Vector2i = path[-1] + nd
				if _grip_ok(q.x, q.y) and q not in path: opts.append(nd)
			if opts.is_empty(): break
			dir = opts[rng.randi_range(0, opts.size() - 1)]
			path.append(path[-1] + dir)
		if path.size() >= int(L[0]): return path
	return []

## a 3x3 patch of the board for the ink, away from the clouds already there
func _ink_cells() -> Array:
	var best := []
	var best_v := -INF
	for k in 24:
		var r := rng.randi_range(1, R - 2)
		var c := rng.randi_range(1, C - 2)
		var cells := []
		var inked := 0
		for dr in range(-1, 2):
			for dc in range(-1, 2):
				if playable(r + dr, c + dc) and not SEA[r + dr][c + dc]:
					cells.append(Vector2i(r + dr, c + dc))
					if INK[r + dr][c + dc]: inked += 1
		var v := cells.size() - inked * 2.0 + rng.randf()
		if v > best_v:
			best_v = v
			best = cells
	return best

## his eye swims: every EYE_EVERY moves (while open) it sinks and comes up somewhere else on the board, over four plain
## stones (no specials, ink, tide, grips or blocks), away from where it was. Returns the new top left, or (-1, -1)
const EYE_EVERY := 3
func eye_spot() -> Vector2i:
	if eye.is_empty() or int(eye.get("wait", EYE_EVERY)) > 0 or int(eye.shut) > 0: return Vector2i(-1, -1)
	var best := Vector2i(-1, -1)
	var best_v := -INF
	for r in R - 1:
		for c in C - 1:
			var ok := true
			for d in QUAD:
				var rr: int = r + d.x
				var cc: int = c + d.y
				var g: Gem = G[rr][cc] if playable(rr, cc) else null
				if not open(rr, cc) or g == null or g.sp != "" or g.item != "" or LOCK[rr][cc] or INK[rr][cc] \
						or (rr >= int(eye.r) and rr <= int(eye.r) + 1 and cc >= int(eye.c) and cc <= int(eye.c) + 1):
					ok = false
					break
			if not ok: continue
			# far from where it was, not hard against the board's edge, a little chance
			var v := Vector2(r - int(eye.r), c - int(eye.c)).length() * 0.6 + rng.randf() * 2.5
			if r == 0 or c == 0 or r == R - 2 or c == C - 2: v -= 1.0
			if v > best_v:
				best_v = v
				best = Vector2i(r, c)
	return best

## the eye moves to `to` (top left): its old cells are free for stones to fall into (the caller lets them), the four
## stones where it comes up go under. Returns the ids of those stones
func eye_move(to: Vector2i) -> Array:
	var gone := []
	for d in QUAD:
		SEA[int(eye.r) + d.x][int(eye.c) + d.y] = 0
	for d in QUAD:
		var g: Gem = G[to.x + d.x][to.y + d.y]
		if g: gone.append(g.id)
		G[to.x + d.x][to.y + d.y] = null
		SEA[to.x + d.x][to.y + d.y] = 2
	eye.r = to.x
	eye.c = to.y
	eye.wait = EYE_EVERY
	return gone

## the lowest rows of the board that have cells
func _tide_cells(rows: int) -> Array:
	var out := []
	var got := 0
	for r in range(R - 1, -1, -1):
		var any := false
		for c in C:
			if playable(r, c) and not SEA[r][c]:
				out.append(Vector2i(r, c))
				any = true
		if any: got += 1
		if got >= rows: break
	return out

## the rows the cove's tide floods: the bottom ones
func tide_cells() -> Array:
	return _tide_cells(int(tide.get("rows", 2)))

## the cove's tide after a move: the water in ebbs a move; at its time the sea floods the bottom rows.
## Returns {} with no tide, else {flood: [cells], ebbed: bool}
func tide_turn() -> Dictionary:
	if tide.is_empty(): return {}
	var out := {flood = [], ebbed = false}
	for r in R:
		for c in C:
			if TIDE[r][c]:
				TIDE[r][c] -= 1
				if TIDE[r][c] == 0: out.ebbed = true
	tide.wait = int(tide.wait) - 1
	if int(tide.wait) <= 0:
		tide.wait = int(tide.get("every", 5))
		for p: Vector2i in tide_cells():
			TIDE[p.x][p.y] = int(tide.get("moves", 2))
			out.flood.append(p)
	return out

## the greens the lizards will take: a share of the boss' weak colour on the board, at random
func lizard_marks(prefer: Array = []) -> Array:
	var A: Dictionary = boss.B.act.get("lizards", {})
	var greens := []
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.t == int(boss.B.weak) and g.sp == "" and g.item == "" and not LOCK[r][c]:
				greens.append(Vector2i(r, c))
	var n := roundi(greens.size() * float(A.get("share", 0.5)))
	var out := []
	for p in prefer:
		if p in greens and out.size() < n:
			out.append(p)
			greens.erase(p)
	while out.size() < n and not greens.is_empty():
		out.append(greens.pop_at(rng.randi_range(0, greens.size() - 1)))
	return out

## the boss's turn after the player's: counts down; at zero it acts and plans the next.
## Returns {} while it waits, else {act, cells (where it landed), removed (stone ids gone), heal}
func boss_turn() -> Dictionary:
	if not boss_on() or over or boss.clear: return {}
	boss.timer = int(boss.timer) - 1
	if boss.timer > 0: return {}
	var it: Dictionary = boss.intent
	var out := {act = it.act, cells = [], removed = [], heal = 0, drag = []}
	if scale_on():
		_shubin_act(out)
		boss_plan()
		return out
	var A: Dictionary = boss.B.act.get(it.act, {})
	# whatever he does, the tentacles left on the board first drag the stones at their tips into the deep
	if not tentacles.is_empty(): _drag(out, boss.B.act.get("tentacle", {}))
	if it.act == "hammer":
		# molten metal splashes over the stones under it, the player's specials there go off (the level sets them off)
		out.blast = []
		for p: Vector2i in it.cells:
			if not playable(p.x, p.y): continue
			var g: Gem = G[p.x][p.y]
			if g and g.sp != "" and open(p.x, p.y) and not LOCK[p.x][p.y]:
				out.blast.append(p)
			elif _plain(p.x, p.y):
				LOCK[p.x][p.y] = 6
			else: continue
			out.cells.append(p)
		boss_plan()
		return out
	if it.act == "crucible":
		# he sets crucibles full of metal down on plain stones
		var cells: Array = it.cells.filter(func(p: Vector2i) -> bool: return _plain(p.x, p.y))
		if cells.size() < int(A.get("n", 2)): cells = _plain_cells(int(A.get("n", 2)), true)
		for p: Vector2i in cells:
			out.removed.append((G[p.x][p.y] as Gem).id)
			G[p.x][p.y] = null
			POT[p.x][p.y] = 2
			out.cells.append(p)
		boss_plan()
		return out
	if it.act == "forge":
		# he lays a billet across the board, on a run of plain stones
		var cells: Array = it.cells
		if cells.is_empty() or not cells.all(func(p: Vector2i) -> bool: return _plain(p.x, p.y)):
			cells = _tube_cells(int(A.get("len", 3)))
		if not cells.is_empty():
			for p: Vector2i in cells:
				out.removed.append((G[p.x][p.y] as Gem).id)
				G[p.x][p.y] = null
				TUBE[p.x][p.y] = tubes.size()
			out.ti = tubes.size()
			tubes.append(_tube_of(cells.duplicate()))
			out.cells = cells
		boss_plan()
		return out
	if it.act == "tentacle":
		var path: Array = it.cells
		if path.is_empty() or not path.all(func(p: Vector2i) -> bool: return _grip_ok(p.x, p.y)):
			path = _tentacle_path(A)
		if tentacles.size() < int(A.get("max", 3)) and path.size():
			_tid += 1
			for p: Vector2i in path: LOCK[p.x][p.y] = 3
			tentacles.append({id = _tid, cells = path})
			out.cells = path
			out.tid = _tid
		boss_plan()
		return out
	if it.act in ["ink", "tide"]:
		var grid: Array = INK if it.act == "ink" else TIDE
		for p: Vector2i in it.cells:
			if not playable(p.x, p.y) or SEA[p.x][p.y]: continue
			grid[p.x][p.y] = int(A.get("moves", 3 if it.act == "ink" else 2))
			out.cells.append(p)
		boss_plan()
		return out
	if it.act == "lizards":
		# the stones moved since the cells were marked: the share of the greens there are now, the marked ones first.
		# They are left on the board for the show to carry off; the level removes them, refills without green
		# (skip_colour, cleared by the level after the refill) - no damage, no defence
		for p: Vector2i in lizard_marks(it.cells):
			out.cells.append(p)
			out.removed.append(G[p.x][p.y].id)
		skip_colour = int(boss.B.weak)
		boss_plan()
		return out
	for p: Vector2i in it.cells:
		var g: Gem = G[p.x][p.y]
		if g == null or g.sp != "" or g.item != "" or LOCK[p.x][p.y]: continue
		match String(it.act):
			"coils":
				LOCK[p.x][p.y] = 1
			"crust":
				LOCK[p.x][p.y] = 2
			"rockfall":
				out.removed.append(g.id)
				G[p.x][p.y] = null
				ROCK[p.x][p.y] = int(A.get("hard", 2 if int(boss.stage) >= 2 else 1))
				ROCK_MAX[p.x][p.y] = ROCK[p.x][p.y]
			"breath":
				out.removed.append(g.id)
				G[p.x][p.y] = null
				GAS[p.x][p.y] = 1
		out.cells.append(p)
	if it.act == "hoard":
		# every gold-bearing stone of its colour left on the board feeds it, never past this board's share
		var cnt := 0
		for r in R:
			for c in C:
				var g: Gem = G[r][c]
				if g and g.t == int(boss.B.weak) and g.ore == "ore": cnt += 1
		var gi := goal_index("boss")
		var before := int(goals[gi].left)
		goals[gi].left = mini(boss_top(), before + mini(int(A.cap), cnt * int(A.per)))
		out.heal = int(goals[gi].left) - before
	boss_plan()
	return out

## every tentacle on the board takes the stone at its tip down into the deep: he heals (never past this board's share).
## The cell stays gripped, empty; out.drag gets {tid, r, c, id}
func _drag(out: Dictionary, A: Dictionary) -> void:
	var gi := goal_index("boss")
	var before := int(goals[gi].left)
	for tn: Dictionary in tentacles:
		var p: Vector2i = tn.cells[-1]
		var g: Gem = G[p.x][p.y]
		if g == null or g.item != "": continue
		out.drag.append({tid = tn.id, r = p.x, c = p.y, id = g.id})
		G[p.x][p.y] = null
		goals[gi].left = mini(boss_top(), int(goals[gi].left) + int(A.get("drag", 20)))
	out.heal = int(out.heal) + int(goals[gi].left) - before

## cut the tentacle gripping (r, c) there: the cell and all of it out to the tip let go. A match beside it cuts only
## its tip (tip_only). Each cell cut hurts him a little. Returns whether anything was cut
func _cut_tentacle(r: int, c: int, t: float, tip_only: bool) -> bool:
	var p := Vector2i(r, c)
	for i in tentacles.size():
		var tn: Dictionary = tentacles[i]
		var j: int = tn.cells.find(p)
		if j < 0: continue
		if tip_only and j != tn.cells.size() - 1: return false
		var cut: Array = tn.cells.slice(j)
		tn.cells = tn.cells.slice(0, j)
		for qi in cut.size():
			var q: Vector2i = cut[qi]
			LOCK[q.x][q.y] = 0
			_goal_hit("tentacle", -1, q.x, q.y, t + 40.0 * qi)
		_fx(t, "tentacle_cut", {tid = tn.id, r = r, c = c, cells = cut, left = tn.cells.size()})
		if tn.cells.is_empty(): tentacles.remove_at(i)
		var A: Dictionary = boss.B.act.get("tentacle", {}) if boss_on() else {}
		if int(A.get("cut", 0)): _boss_damage(int(A.cut) * cut.size(), r, c, t)
		return true
	LOCK[r][c] = 0
	return true

## the sea's own move after each of the player's (the Kraken's boards): the maelstrom turns its ring a cell
## clockwise, stones and all, then sucks in up to `take` (act "maelstrom") of the blue stones and specials sitting
## beside its water, specials first; ink thins, the tide ebbs, the eye opens.
## Returns {turned: [[id, from, to]], sucked: [{id, r, c}]} (the sucked cells left empty: the caller lets stones fall)
func sea_turn() -> Dictionary:
	var out := {turned = [], sucked = []}
	for r in R:
		for c in C:
			if INK[r][c]: INK[r][c] -= 1
			if TIDE[r][c]: TIDE[r][c] -= 1
	if not eye.is_empty():
		eye.shut = maxi(0, int(eye.shut) - 1)
		eye.wait = int(eye.get("wait", EYE_EVERY)) - 1
	if ring.size():
		var gs := []
		for p: Vector2i in ring: gs.append(G[p.x][p.y])
		for i in ring.size():
			var to: Vector2i = ring[(i + 1) % ring.size()]
			G[to.x][to.y] = gs[i]
			if gs[i]: out.turned.append([(gs[i] as Gem).id, ring[i], to])
		_suck(out)
	return out

## the maelstrom takes the blue stones (the boss' weak colour) and the specials on the ring cells that touch its water
## side by side
func _suck(out: Dictionary) -> void:
	var A: Dictionary = boss.B.act.get("maelstrom", {}) if boss_on() else {}
	var take := int(A.get("take", 1))
	var weak := int(boss.B.weak) if boss_on() else -1
	var sp := []
	var blue := []
	for p: Vector2i in ring:
		var g: Gem = G[p.x][p.y]
		if g == null or g.item != "" or LOCK[p.x][p.y]: continue
		if not DIRS4.any(func(d: Vector2i) -> bool: return playable(p.x + d.x, p.y + d.y) and SEA[p.x + d.x][p.y + d.y] == 1): continue
		if g.sp != "": sp.append(p)
		elif g.t == weak: blue.append(p)
	sp.shuffle()
	blue.shuffle()
	for p: Vector2i in (sp + blue).slice(0, take):
		out.sucked.append({id = (G[p.x][p.y] as Gem).id, r = p.x, c = p.y})
		G[p.x][p.y] = null

## the ring of cells round a w x h block at (r, c), clockwise from its top-left corner
func _ring_round(r: int, c: int, w: int, h: int) -> Array:
	var out := []
	var r0 := r - 1
	var c0 := c - 1
	var r1 := r + h
	var c1 := c + w
	for x in range(c0, c1): out.append(Vector2i(r0, x))
	for y in range(r0, r1): out.append(Vector2i(y, c1))
	for x in range(c1, c0, -1): out.append(Vector2i(r1, x))
	for y in range(r1, r0, -1): out.append(Vector2i(y, c0))
	return out

## (25.12, the user: «you never see what it does, and one match beside it always breaks it») the stone flower lives by its
## own clock, a tick after each of the player's moves (act "flower": {moves [bud, inner, outer], n [petals], dmg, heal}):
##   st 0  a bud, shut: `moves[0]` and its inner ring of petals unfolds; nothing hurts it yet
##   st 1  the inner ring out: `moves[1]` to knock every petal off, one a hit (hit()); all off - she is hurt by `dmg`, a bud again
##   st 2  a petal of it was left: the big outer ring grows, the last chance, `moves[2]`
##   left standing again, it blooms: heals her by `heal` (never past this board's share), crusts every stone round it
## Returns {} without a flower, else {grow: the new st} | {bloom, heal, cells} | {left}
const PETALS := ["", "middle", "outer"]
func flower_turn() -> Dictionary:
	if flower.is_empty() or not boss_on() or over or boss.clear: return {}
	var A: Dictionary = boss.B.act.get("flower", {})
	flower.left = int(flower.left) - 1
	if int(flower.left) > 0: return {left = flower.left}
	if int(flower.st) < 2:
		_flower_ring(int(flower.st) + 1)
		return {grow = flower.st}
	var out := {bloom = true, heal = 0, cells = []}
	var gi := goal_index("boss")
	var before := int(goals[gi].left)
	goals[gi].left = mini(boss_top(), before + int(A.get("heal", 200)))
	out.heal = int(goals[gi].left) - before
	for dr in range(-1, 3):
		for dc in range(-1, 3):
			var p := Vector2i(int(flower.r) + dr, int(flower.c) + dc)
			if not playable(p.x, p.y) or FLW[p.x][p.y]: continue
			var g: Gem = G[p.x][p.y]
			if g and g.sp == "" and g.item == "" and not LOCK[p.x][p.y]:
				LOCK[p.x][p.y] = 2
				out.cells.append(p)
	_flower_ring(0)
	return out

func _flower_ring(st: int) -> void:
	var A: Dictionary = boss.B.act.get("flower", {}) if boss_on() else {}
	flower.st = st
	flower.left = int((A.get("moves", [2, 3, 3]) as Array)[st])
	flower.petals = []
	if st:
		for i in int(A.get("n", [0, 6, 8])[st]): flower.petals.append("%s_%d" % [PETALS[st], i])

## a hit on the open flower: one petal goes, the one nearest to where it was struck; the last one shuts it and hurts her
func _flower_hit(r: int, c: int, t: float) -> void:
	if int(flower.st) == 0 or (flower.petals as Array).is_empty(): return
	var parts: Dictionary = BoardSprites.flower_info().get("parts", {})
	var from := Vector2(c - int(flower.c) - 0.5, r - int(flower.r) - 0.5).normalized()
	var best := ""
	var bv := -INF
	for nm: String in flower.petals:
		var at: Array = parts.get(nm, [0.0, 0.0])
		var v := Vector2(float(at[0]), float(at[1])).normalized().dot(from)
		if v > bv:
			bv = v
			best = nm
	(flower.petals as Array).erase(best)
	var last: bool = (flower.petals as Array).is_empty()
	_fx(t, "flower_tear", {r = flower.r, c = flower.c, petal = best, left = flower.petals.size(), last = last, st = flower.st})
	if last:
		_flower_ring(0)
		flower.left = int(flower.left) + 1     # (this very move ticks it too)
		if boss_on(): _boss_damage(int(boss.B.act.get("flower", {}).get("dmg", 100)), r, c, t)

## the moves a level starts with: a generated level has them counted for its depth already
static func start_moves(def: Dictionary, dl: int, eq: Dictionary) -> int:
	return int(def.moves) - (0 if def.get("gen", false) else dl / 2) + int(eq.get("food", 0))

## the part of a vein that never runs out
static func vein_floor(stock: int) -> int:
	return int(ceil(stock * 0.1))

## level n at depth dl; pre: specials bought before the level; eq: {lift, vent, food};
## level: a def made by LevelGen (empty: the hand-made level n, hardened by depth the old way)
func setup(level_n: int, pre: Array = [], dl: int = 0, eq: Dictionary = {}, area: int = 0, roll_find := true, level: Dictionary = {}) -> void:
	var def: Dictionary = level if not level.is_empty() else Data.level_def(level_n)
	var gen := bool(def.get("gen", false))
	area_i = area
	boss = {}
	maiden = {}
	gulp = {}
	_gulp_fx = {}
	if def.has("boss"):
		boss = {B = def.boss, stage = int(def.get("stage", 0)), hp_max = int(def.hp), k = 0, timer = 0, intent = {}, clear = false}
		roll_find = false
	guests = roll_find
	n = level_n
	depth = dl
	var vein: Array = Save.d.vein[dl] if area == Save.area() and dl < Save.d.vein.size() else []
	# no ore is mined at the boss: only the stones of its weak colour carry gold, and hurt it more
	set_ore(area, dl, vein, bool(def.get("rich", false)), not def.has("boss"))
	# the Fire Maiden's chase: no ore but the gold she makes
	if def.get("maiden", false) or def.get("gulp", false) or def.has("hunt_lv"): ore_p = {}
	lift = int(eq.get("lift", 0))
	vent = int(eq.get("vent", 0))
	moves = start_moves(def, dl, eq)
	hard = bool(def.get("hard", false))
	beat = String(def.get("beat", ""))
	colors = int(def.colors) if gen else 6 if dl >= 4 else 5
	goals = []
	over = false
	coins_won = 0
	continues = 0
	mined = {iron = 0, ore = 0}
	bonus = []
	geos = []
	find = {}
	flower = {}
	cage = {}
	tentacles = []
	tide = {}
	kelp = {}
	ring = []
	eye = {}
	bolt = {}
	var rows: PackedStringArray = String(def.get("map", "")).split("|") if def.get("map", "") != "" else PackedStringArray()
	R = 9
	C = 8
	if rows.size():
		R = mini(rows.size(), MAX_R)
		C = 0
		for row in rows: C = mini(maxi(C, row.length()), MAX_C)
	# ORE_P is for a 9 x 8 board played in ~26 moves: a bigger board and a longer level break more stones, each of
	# them less often ore (a generated level; the boss' gold and the hand-made levels stay as they were)
	if gen and boss.is_empty():
		for k in ore_p: ore_p[k] = float(ore_p[k]) * minf(1.0, 72.0 / (R * C)) * minf(1.0, 26.0 / maxi(1, moves))
	CART = _grid(-1); KEG = _grid(0); LAMP = _grid(false); DARK = _grid(0); BUCKET = _grid(0); BELT = _grid(-1); carts = []; belts = []
	G = _grid(null); ROCK = _grid(0); MUD = _grid(0); GAS = _grid(0); LOCK = _grid(0); NOD = _grid(0); NOD_T = _grid(0); FLW = _grid(false); CAGE = _grid(false); INK = _grid(0); TIDE = _grid(0); SEA = _grid(0); GEOC = _grid(-1); VOID = _grid(false); FIND = _grid(false); POT = _grid(0); TUBE = _grid(-1); tubes = []; ANV = _grid(false)
	var rocks := 0; var muds := 0; var nugs := 0; var gas := 0; var locks := 0
	for r in R:
		var row: String = rows[r] if r < rows.size() else ""
		for c in C:
			var ch := row[c] if c < row.length() else "."
			match ch:
				"#": VOID[r][c] = true
				"r", "R":
					ROCK[r][c] = 2 if ch == "R" else 1
					rocks += 1
				"m":
					MUD[r][c] = 1
					muds += 1
				"n":
					var g := new_gem(-1)
					g.item = "nug"
					G[r][c] = g
					nugs += 1
				"g":
					GAS[r][c] = 1
					gas += 1
				"l":
					LOCK[r][c] = 1
					locks += 1
				"c":
					LOCK[r][c] = 2
				"i":
					LOCK[r][c] = 4
				"x":
					LOCK[r][c] = 7
				"Q":
					cage = {r = r, c = c}
					for d in QUAD:
						CAGE[r + d.x][c + d.y] = true
				"F":
					flower = {r = r, c = c, st = 0, left = 2, petals = []}
					for d in QUAD:
						FLW[r + d.x][c + d.y] = true
				"O", "E":
					var sn := 3 if ch == "O" else 2
					for dr in sn:
						for dc in sn: SEA[r + dr][c + dc] = 1 if ch == "O" else 2
					if ch == "O": ring = _ring_round(r, c, 3, 3)
					else: eye = {r = r, c = c, shut = 0}
				"h":
					LOCK[r][c] = 6
				"P":
					POT[r][c] = 2
				"T", "Y":
					TUBE[r][c] = -2   # a billet's cell: joined into bars below
				"A":
					bolt = {r = r, c = c, ch = 2, cols = [], daze = 0}
					for d in QUAD:
						ANV[r + d.x][c + d.y] = true
				"k":
					NOD[r][c] = 1
					NOD_T[r][c] = NOD_EVERY - (r + c) % 2   # neighbours a move apart, not all in step
				"W":
					# a mine cart, two cells wide: its colour and load from the level's list, in the order they appear
					var cl: Array = def.get("carts", [])
					var cd: Dictionary = cl[carts.size()] if carts.size() < cl.size() else {}
					var need := int(cd.get("need", 10))
					carts.append({r = r, c = c, w = 2, h = 1, t = int(cd.get("t", carts.size() % 5)), need = need, left = need, done = false})
					CART[r][c] = carts.size() - 1
					if c + 1 < C: CART[r][c + 1] = carts.size() - 1
				"K":
					KEG[r][c] = KEG_FUSES
				"L":
					LAMP[r][c] = true
				"B":
					BUCKET[r][c] = int(def.get("bucket", 3))
					nugs += BUCKET[r][c]
				"G":
					var gi := geos.size()
					var ghp := block_hp(level_n, dl)
					geos.append({r = r, c = c, w = 2, h = 2, hp = ghp, hp_max = ghp, done = false})
					for d in QUAD:
						GEOC[r + d.x][c + d.y] = gi
	# the billets: runs of "T" along a row and of "Y" down a column, each one bar
	for r in R:
		for c in C:
			if TUBE[r][c] != -2: continue
			var vert := (r < rows.size() and c < rows[r].length() and rows[r][c] == "Y")
			var cells := []
			var q := Vector2i(r, c)
			while q.x < R and q.y < C and TUBE[q.x][q.y] == -2:
				TUBE[q.x][q.y] = tubes.size()
				cells.append(q)
				q += Vector2i(1, 0) if vert else Vector2i(0, 1)
			# its base is the end against the board's edge (a hole or the rim beyond it)
			var out_a: Vector2i = cells[0] - (Vector2i(1, 0) if vert else Vector2i(0, 1))
			if playable(out_a.x, out_a.y): cells.reverse()
			tubes.append(_tube_of(cells))
	# the dark: a mask like the map ("d" unlit); the belts: rectangles [r0, c0, r1, c1] whose rim the stones ride round,
	# clockwise
	var dk: PackedStringArray = String(def.get("dark", "")).split("|") if def.get("dark", "") != "" else PackedStringArray()
	for r in mini(R, dk.size()):
		for c in mini(C, dk[r].length()):
			if dk[r][c] == "d" and playable(r, c): DARK[r][c] = 1
	# the conveyors: {path: [[r, c], ...] in the order the baskets ride (straight runs and right-angle turns), hp:
	# "1212.."}; or a straight strip {r, c, n, vert}
	for b: Dictionary in def.get("belts", []):
		var path := []
		if b.has("path"):
			for q in b.path: path.append(Vector2i(int(q[0]), int(q[1])))
		else:
			for i in int(b.n): path.append(Vector2i(int(b.r) + (i if b.get("vert", false) else 0), int(b.c) + (0 if b.get("vert", false) else i)))
		var cells := []
		var hp := []
		var hs := String(b.get("hp", ""))
		for i in path.size():
			var q: Vector2i = path[i]
			if not playable(q.x, q.y): continue
			cells.append(q)
			hp.append(int(hs[i]) if i < hs.length() else 1)
			BELT[q.x][q.y] = belts.size()
			G[q.x][q.y] = null
		belts.append({cells = cells, hp = hp, vert = bool(b.get("vert", false)), done = false})
	# the find: a specimen sealed in a 2x2 block of rock, somewhere in the lower half (not in every level: LevelGen.FIND_P)
	find_plan = {}
	if bool(def.get("find", true)):
		# (its own stream, from the level itself: the level window's preview rolls the same shape and spot — the board's
		# rng is unseeded, so the window showed one shape and the board had another)
		var frng := RandomNumberGenerator.new()
		frng.seed = hash([level_n, dl, area, String(def.get("map", "")), def.get("scheme", "")])
		var shape: Array = Stones.pick_w(FIND_SHAPES.map(func(sh): return [sh, sh[2]]), Rng32.new(frng.randi()))
		var fw: int = shape[0]
		var fh: int = shape[1]
		var spots := []
		for r in range(3, R - fh):
			for c in range(1, C - fw):
				var ok := true
				for d in cells_of({r = 0, c = 0, w = fw, h = fh}):
					var rr: int = r + d.x
					var cc: int = c + d.y
					if not playable(rr, cc) or ROCK[rr][cc] or GAS[rr][cc] or GEOC[rr][cc] >= 0 or LOCK[rr][cc] or MUD[rr][cc] or NOD[rr][cc] or FLW[rr][cc] or G[rr][cc] != null \
							or CART[rr][cc] >= 0 or KEG[rr][cc] or BUCKET[rr][cc] or BELT[rr][cc] >= 0 or DARK[rr][cc] or POT[rr][cc] or TUBE[rr][cc] >= 0:
						ok = false
				if ok:
					spots.append([r, c, absf(r + fh * 0.5 - R * 0.72) + absf(c + fw * 0.5 - C / 2.0) * 0.7])
		spots.sort_custom(func(a, b): return a[2] < b[2])
		if spots.size():
			var s: Array = spots[frng.randi_range(0, mini(5, spots.size() - 1))]
			find_plan = {r = s[0], c = s[1], w = fw, h = fh}
		if spots.size() and roll_find:
			var s: Array = [find_plan.r, find_plan.c]
			var hp := block_hp(level_n, dl)
			# (23.11) a hundred levels won with no legendary: this one's find is (Stones.LEGEND_EVERY — the 100th win)
			var due := Save.legend_due() and not Coach.off
			var stone := Stones.roll(Save.next_uid(), area, (0.6 if hard else 0.2) + dl * 0.35, dl, due)
			# the first find in a mine of skulls: the one picked to show what it holds (Stones.first_find)
			var first: Variant = Stones.first_find(area, (0.6 if hard else 0.2) + dl * 0.35, dl)
			if first != null: stone = first
			# the first stone a newcomer digs up himself — it brings the Scholar (StoryScene "sister_meet"): one picked by
			# eye (Stones.PICKED; its id is its seed, as the barrow's first skull), not pyrite as the old man's gift was
			if area == 0 and first == null and first_own_due():
				stone = Stones.picked("first_own", area, (0.6 if hard else 0.2) + dl * 0.35, dl)
			var tries := 0
			while String(stone.sid) == "pyrite" and not Save.told("s_sister_meet") and tries < 40:
				stone = Stones.roll(Save.next_uid(), area, (0.6 if hard else 0.2) + dl * 0.35, dl, due)
				tries += 1
			# (26.11) the first sure legendary is the living lightning (Stones.first_legend)
			if due and stone.get("legend", false) and not Save.d.get("leg_any", false):
				stone = Stones.first_legend(stone, area, (0.6 if hard else 0.2) + dl * 0.35, dl)
			# the collector's luck: after a run of finds with nothing new for a collection begun, one that brings a piece
			# (22.12: or a guest from a mine behind, Guests — one choosing a find: a guest is not picked over again)
			if first == null: stone = MineGuests.instead(stone, area, (0.6 if hard else 0.2) + dl * 0.35, dl)
			if first == null and not stone.has("guest") and Save.told("s_sister_meet"):
				stone = Awards.pity_roll(stone, area, (0.6 if hard else 0.2) + dl * 0.35, dl)
			find = {r = s[0], c = s[1], w = fw, h = fh, hp = hp, hp_max = hp, integ = 100, stone = stone, done = false}
			for p in cells_of(find):
				FIND[p.x][p.y] = true
	# the deeper you dig, the harder the board (a generated level is already made for its depth)
	if dl >= 1 and not gen:
		for r in R:
			for c in C:
				if ROCK[r][c] == 1:
					ROCK[r][c] = 2
	if dl >= 2 and not gen:
		var f := _free_cells()
		for k in dl + 1:
			if f.is_empty(): break
			var p: Vector2i = f.pop_at(rng.randi_range(0, f.size() - 1))
			GAS[p.x][p.y] = 1
	if dl >= 3 and not gen:
		var f := _free_cells()
		for k in dl * 2:
			if f.is_empty(): break
			var p: Vector2i = f.pop_at(rng.randi_range(0, f.size() - 1))
			LOCK[p.x][p.y] = 1
	ROCK_MAX = ROCK.duplicate(true)
	rocks = 0; gas = 0; locks = 0
	for r in R:
		for c in C:
			if ROCK[r][c]: rocks += 1
			if GAS[r][c]: gas += 1
			if LOCK[r][c] == 1: locks += 1
	timed = float(def.get("timed", 0))
	if timed > 0.0: moves = 999       # (the clock is the count)
	var KD: Dictionary = def.get("kelp", {})
	if not KD.is_empty():
		kelp = {every = int(KD.get("every", 4)), n = int(KD.get("n", 2)), wait = int(KD.get("every", 4))}
		_kelp_lay(int(KD.get("start", 5)))
	if not find.is_empty():
		goals.append({k = "find", t = -1, left = 1})
	for gd in def.goals:
		match String(gd[0]):
			"c": goals.append({k = "c", t = int(gd[1]), left = int(gd[2])})
			"rock": goals.append({k = "rock", t = -1, left = rocks + _count_granite()})
			"mud": goals.append({k = "mud", t = -1, left = muds})
			"nug": goals.append({k = "nug", t = -1, left = nugs})
			"gas": goals.append({k = "gas", t = -1, left = gas})
			"lock": goals.append({k = "lock", t = -1, left = locks})
			"crust": goals.append({k = "crust", t = -1, left = _count_lock(2)})
			"ice": goals.append({k = "ice", t = -1, left = _count_lock(4) + _count_lock(5)})
			"ink": goals.append({k = "ink", t = -1, left = _count_lock(7)})
			"metal": goals.append({k = "metal", t = -1, left = _count_lock(6)})
			"pot": goals.append({k = "pot", t = -1, left = _count(POT)})
			"tube": goals.append({k = "tube", t = -1, left = tube_left()})
			"tentacle": goals.append({k = "tentacle", t = -1, left = 0})
			"geo": goals.append({k = "geo", t = -1, left = geos.size()})
			"cart": goals.append({k = "cart", t = -1, left = carts.size()})
			"keg": goals.append({k = "keg", t = -1, left = _count(KEG)})
			"belt": goals.append({k = "belt", t = -1, left = belt_left()})
			"dark": goals.append({k = "dark", t = -1, left = _count(DARK)})
			"boss": goals.append({k = "boss", t = int(boss.B.weak), left = int(def.hp)})
			"maiden": goals.append({k = "maiden", t = -1, left = MAIDEN_CATCH})
			"gulp": goals.append({k = "gulp", t = -1, left = 1})
	# fill without ready-made matches, and make sure a move exists
	for tries in 40:
		for r in R:
			for c in C:
				if open(r, c) and not (G[r][c] != null and G[r][c].item != ""):
					var t := 0
					while true:
						t = rng.randi_range(0, colors - 1)
						if not ((c >= 2 and col(r, c - 1) == t and col(r, c - 2) == t) or (r >= 2 and col(r - 1, c) == t and col(r - 2, c) == t)):
							break
					G[r][c] = new_gem(t)
		if find_groups().is_empty() and has_moves():
			break
	var TI: Dictionary = def.get("tide", {})
	if not TI.is_empty():
		tide = TI.duplicate()
		tide.wait = int(TI.get("every", 5))
	# the cove's tentacles (no Kraken behind them: they only hold their stones till cut) reach in over the filled board
	var TD: Dictionary = def.get("tentacles", {})
	for i in int(TD.get("n", 0)):
		var path := _tentacle_path({len = TD.get("len", [3, 5])})
		if path.is_empty(): break
		_tid += 1
		for q: Vector2i in path: LOCK[q.x][q.y] = 3
		tentacles.append({id = _tid, cells = path})
	var tg := goal_index("tentacle")
	if tg >= 0:
		for tn: Dictionary in tentacles: goals[tg].left += (tn.cells as Array).size()
	# the Fire Maiden comes out of the fire once the board is filled
	if goal_index("maiden") >= 0: maiden_start()
	if goal_index("gulp") >= 0: gulp_start(def.get("gulp_cfg", {}))
	# boosters chosen before the level land on the board as ready specials
	var cand := []
	for r in range(1, R - 1):
		for c in C:
			var g: Gem = G[r][c]
			if g and g.t >= 0 and not LOCK[r][c] and not DARK[r][c]:
				cand.append(g)
	for sp in pre:
		if cand.is_empty(): break
		var g: Gem = cand.pop_at(rng.randi_range(0, cand.size() - 1))
		g.sp = sp
		g.t = -1
		g.ore = ""
	if boss_on():
		if scale_on():
			boss.song = {notes = int(boss.B.scale.get("start", 4)), quiet = false, fell = false}
			_shubin_gas0()
		boss_plan()
		# the first moves are the player's: he only acts after `calm` of them
		if scale_on(): boss.timer = int(boss.timer) + int(boss.B.scale.get("calm", 0))
		if scale_on(): scale_goal()

## a special handed in mid-level (the second "five more moves" brings dynamite): on a plain stone away from the edges
func give_special(sp: String) -> Vector2i:
	var cand := []
	for r in range(1, R - 1):
		for c in C:
			var g: Gem = G[r][c]
			if g and g.t >= 0 and g.sp == "" and not LOCK[r][c] and not DARK[r][c]:
				cand.append(Vector2i(r, c))
	if cand.is_empty(): return Vector2i(-1, -1)
	var p: Vector2i = cand[rng.randi_range(0, cand.size() - 1)]
	var g: Gem = G[p.x][p.y]
	g.sp = sp
	g.t = -1
	g.ore = ""
	return p

## the kelp a hunt level starts with: in clumps (each next beside one laid, mostly), on cells that take a stone
func _kelp_lay(k: int) -> void:
	var free := _free_cells()
	var laid: Array = []
	while laid.size() < k and not free.is_empty():
		var p: Vector2i = free[rng.randi_range(0, free.size() - 1)]
		if not laid.is_empty() and rng.randf() < 0.65:
			var near: Array = free.filter(func(q: Vector2i) -> bool:
				for l: Vector2i in laid:
					if absi(l.x - q.x) + absi(l.y - q.y) == 1: return true
				return false)
			if not near.is_empty(): p = near[rng.randi_range(0, near.size() - 1)]
		free.erase(p)
		LOCK[p.x][p.y] = 2
		laid.append(p)

## after a move on a hunt level: every kelp.every moves the kelp grips kelp.n more plain stones, beside the kelp first.
## Returns the cells (the goal grows by them)
func kelp_turn() -> Array:
	if kelp.is_empty() or over: return []
	kelp.wait = int(kelp.wait) - 1
	if int(kelp.wait) > 0: return []
	kelp.wait = int(kelp.every)
	var plain := func(r: int, c: int) -> bool:
		var g: Gem = G[r][c] if playable(r, c) else null
		return g != null and g.sp == "" and g.item == "" and not LOCK[r][c] and not TIDE[r][c] and not ROCK[r][c]
	var near: Array = []
	var any: Array = []
	for r in R:
		for c in C:
			if not plain.call(r, c): continue
			any.append(Vector2i(r, c))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(r, c) + d
				if q.x >= 0 and q.x < R and q.y >= 0 and q.y < C and LOCK[q.x][q.y] == 2:
					near.append(Vector2i(r, c))
					break
	var out: Array = []
	for i in int(kelp.n):
		var pool: Array = near if not near.is_empty() else any
		if pool.is_empty(): break
		var p: Vector2i = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		near.erase(p)
		any.erase(p)
		LOCK[p.x][p.y] = 2
		out.append(p)
	var gi := goal_index("crust")
	if gi >= 0: goals[gi].left = int(goals[gi].left) + out.size()
	return out

func _free_cells() -> Array:
	var a := []
	for r in range(1, R - 1):
		for c in C:
			if playable(r, c) and not ROCK[r][c] and not GAS[r][c] and GEOC[r][c] < 0 and not FIND[r][c] and G[r][c] == null and not LOCK[r][c] and not MUD[r][c] and not NOD[r][c] and not FLW[r][c] and CART[r][c] < 0 and not KEG[r][c] and not BUCKET[r][c] and not LAMP[r][c] and not POT[r][c] and TUBE[r][c] < 0:
				a.append(Vector2i(r, c))
	return a

func _count(grid: Array) -> int:
	var k := 0
	for r in R:
		for c in C:
			if playable(r, c) and grid[r][c]: k += 1
	return k

func _count_lock(v: int) -> int:
	var k := 0
	for r in R:
		for c in C:
			if LOCK[r][c] == v: k += 1
	return k

func _count_granite() -> int:
	var k := 0
	for r in R:
		for c in C:
			if ROCK[r][c] == 2: k += 1
	return k

# ------------------------------------------------------------------ queries

# ------------------------------------------------------------------ the plesiosaur's hunt
# He swallowed the find: it is a lump of light in his neck, and his neck is the board's frame. The fight climbs his
# neck from the belly to the mouth over three boards (gulp.stage 0..2), the neck zigzagging up:
#   0 the belly  - his body under the board's bottom left; the neck runs along the bottom to the right and up the
#                  right side, and off past the top right
#   1 the neck   - in at the bottom right, along the bottom to the left, up the left side and off past the top left
#   2 the throat - in at the bottom left, along the bottom, up the right side and along the top to his head
# After every move the lump slips towards the belly; stones cleared in the cells beside it (a match there, a blast)
# knock it back up, a place each (two a move at most), a special's blast two places more. Knocked past a board's top
# end it is on the next board up (at its bottom); slipped past a board's bottom end, on the one below (at its top) -
# off the belly's end the find is lost; past the mouth it is out, won. No count of moves.
# In the way: pebbles (gastroliths: he swallows stones for ballast) lie in cells along the neck on every board -
# rock, to be broken before a match there can count. On the upper boards he bites to bar the find's way: he marks a
# 2x2 across the neck just ahead of the lump and two moves on crushes its stones to rubble (rock) - unless the lump
# has been knocked past it by then (he snaps at nothing), or a special is in the square: it goes off in his mouth,
# four places up and he chokes (no slip next move).
# Left alone he swallows: after cfg.idle moves in a row without a knock the lump goes cfg.idle_down places down more.
# On every board the water climbs a row every cfg.rise moves from the bottom up (nothing under it moves); it drives
# the find up: under the water the lump slips cfg.drown_down more a move, and the board's water stays where it was
# when the find left it (fall back and it is still there). The whole board under: he dives. On the upper boards
# kelp off his neck grips stones of the lane every cfg.kelp_every moves.
# And there is a count of moves (cfg.moves): out of them he dives, the find with him. The pebbles and the rubble of
# a bite are granite (cfg.rock_hp 2: two blows).
const GULP := {start = 0.45, slide = [0.25, 0.5, 0.5], bite_every = [0, 5, 3], bite_warn = 2, push_max = 2, harpoon = 2,
	bite_down = 2, choke_up = 4, rocks = [3, 4, 3], stages = 3, rock_hp = 2, idle = 0, idle_down = 2, moves = 48,
	rise = [4, 3, 3], drown_down = 1, kelp_every = [0, 4, 5], kelp_n = 2}

## a board's stretch of neck: [cells (the top end first), sides (which way is out of the board at each: screen x, y)]
func gulp_track(stage: int) -> Array:
	var cells: Array = []
	var sides: Array = []
	var U := Vector2i(0, -1)
	var Rt := Vector2i(1, 0)
	var D := Vector2i(0, 1)
	var L := Vector2i(-1, 0)
	match stage:
		0:
			for r in range(0, R):
				cells.append(Vector2i(r, C - 1)); sides.append(Rt)
			for c in range(C - 2, 2, -1):
				cells.append(Vector2i(R - 1, c)); sides.append(D)
		1:
			for r in range(0, R):
				cells.append(Vector2i(r, 0)); sides.append(L)
			for c in range(1, C):
				cells.append(Vector2i(R - 1, c)); sides.append(D)
		_:
			for c in range(C / 2, C):
				cells.append(Vector2i(0, c)); sides.append(U)
			for r in range(1, R):
				cells.append(Vector2i(r, C - 1)); sides.append(Rt)
			for c in range(C - 2, -1, -1):
				cells.append(Vector2i(R - 1, c)); sides.append(D)
	return [cells, sides]

func gulp_start(cfg: Dictionary) -> void:
	var G0: Dictionary = GULP.duplicate(true)
	G0.merge(cfg, true)
	gulp = {cfg = G0, stage = 0, track = [], sides = [], at = 0, stun = 0, acc = 0.0, lost = false, wait = 0, bite = {cells = [], left = 0}}
	_gulp_stage(int(G0.get("stage0", 0)))
	gulp.seen = [int(gulp.stage)]
	gulp.at = clampi(int((gulp.track as Array).size() * float(G0.start)), 0, (gulp.track as Array).size() - 1)
	_gulp_rocks()
	_gulp_goal()

func _gulp_stage(st: int) -> void:
	var tk := gulp_track(st)
	gulp.stage = st
	gulp.track = tk[0]
	gulp.sides = tk[1]
	gulp.bite = {cells = [], left = 0}
	gulp.wait = int(gulp.cfg.bite_every[st])
	gulp.acc = 0.0
	gulp.kelp = int(gulp.cfg.kelp_every[st])
	# the water on this board: where it stood when the lump was last here (it keeps the boards below flooded)
	if not gulp.has("water"): gulp.water = [0, 0, 0]
	gulp.rise_wait = int(gulp.cfg.rise[st]) + 1
	tide = {}
	_gulp_flood()

## the board's water: its bottom gulp.water[stage] rows under (TIDE: nothing there moves or matches). Returns the cells
## that went under now
func _gulp_flood() -> Array:
	var lv: int = int((gulp.water as Array)[int(gulp.stage)])
	var out: Array = []
	for r in R:
		for c in C:
			var wet := r >= R - lv
			if wet and not TIDE[r][c] and playable(r, c): out.append(Vector2i(r, c))
			TIDE[r][c] = 999 if wet else 0
	return out

## is the lump's own place under the water?
func gulp_drowned() -> bool:
	var tr: Array = gulp.track
	var p: Vector2i = tr[clampi(int(gulp.at), 0, tr.size() - 1)]
	return TIDE[p.x][p.y] > 0

## where the lump stands on the whole neck: [places from the mouth, places in all]
func gulp_overall() -> Array:
	var before := 0
	var total := 0
	for st in int(gulp.cfg.stages):
		var n: int = (gulp_track(st)[0] as Array).size()
		total += n
		if st > int(gulp.stage): before += n
	return [before + int(gulp.at), total]

## the lane of the lump: the whole row of the board it lies beside (on a side of the frame) or the whole column
## (on the top or the bottom). Stones cleared anywhere in it knock the lump
func gulp_zone() -> Array:
	var tr: Array = gulp.track
	var i := clampi(int(gulp.at), 0, tr.size() - 1)
	var p: Vector2i = tr[i]
	var s: Vector2i = (gulp.sides as Array)[i]
	var out: Array = []
	if s.x != 0:
		for c in C:
			if playable(p.x, c): out.append(Vector2i(p.x, c))
	else:
		for r in R:
			if playable(r, p.y): out.append(Vector2i(r, p.y))
	return out

## the cells right beside the lump: its own place on the neck and one either side (a blast here is a harpoon)
func gulp_near() -> Array:
	var tr: Array = gulp.track
	var out: Array = []
	for i in range(int(gulp.at) - 1, int(gulp.at) + 2):
		if i >= 0 and i < tr.size(): out.append(tr[i])
	return out

## what the move so far would knock the lump back by: {push, harpoon (a special's blast was in it)}
func gulp_push() -> Dictionary:
	var z := gulp_zone()
	var n := 0
	var harp := false
	for p: Vector2i in dead_cells:
		if p in z: n += 1
	for p: Vector2i in gulp_near():
		if _gulp_fx.has(p.x * C + p.y): harp = true
	# (a stone of the lane: a place; three and more: two)
	var push := mini((n + 1) / 2, int(gulp.cfg.push_max))
	if harp: push += int(gulp.cfg.harpoon)
	return {push = push, harpoon = harp}

func _gulp_goal() -> void:
	var gi := goal_index("gulp")
	if gi >= 0: goals[gi].left = int(gulp_overall()[0]) + 1

## pebbles on the board's stretch of neck, ahead of the lump (towards the mouth) first: a plain stone's cell turns to
## rock. Returns [[cell, the stone's id], ...]
func _gulp_rocks() -> Array:
	var tr: Array = gulp.track
	var want := int(gulp.cfg.rocks[int(gulp.stage)])
	var ahead: Array = []
	var behind: Array = []
	for i in tr.size():
		if absi(i - int(gulp.at)) <= 1: continue
		var p: Vector2i = tr[i]
		var g: Gem = G[p.x][p.y] if playable(p.x, p.y) else null
		if g == null or g.sp != "" or g.item != "" or LOCK[p.x][p.y] or ROCK[p.x][p.y]: continue
		if i < int(gulp.at): ahead.append(p)
		else: behind.append(p)
	var out: Array = []
	var last := Vector2i(-9, -9)
	while out.size() < want and not (ahead.is_empty() and behind.is_empty()):
		var pool: Array = ahead if not ahead.is_empty() else behind
		var p: Vector2i = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		if absi(p.x - last.x) + absi(p.y - last.y) <= 1: continue      # (not two side by side: a wall)
		last = p
		var g: Gem = G[p.x][p.y]
		out.append([p, g.id])
		G[p.x][p.y] = null
		ROCK[p.x][p.y] = int(gulp.cfg.rock_hp)
		ROCK_MAX[p.x][p.y] = int(gulp.cfg.rock_hp)
	return out

## kelp grips cfg.kelp_n plain stones of the lump lane, the nearest to the lump first (LOCK 2: the stone cannot be
## moved till a match beside it, or with it, tears the kelp off). Returns the cells
func _gulp_kelp() -> Array:
	var tr: Array = gulp.track
	var me: Vector2i = tr[clampi(int(gulp.at), 0, tr.size() - 1)]
	var lane := gulp_zone()
	lane.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return absi(a.x - me.x) + absi(a.y - me.y) < absi(b.x - me.x) + absi(b.y - me.y))
	var out: Array = []
	for p: Vector2i in lane:
		if out.size() >= int(gulp.cfg.kelp_n): break
		var g: Gem = G[p.x][p.y]
		if g == null or g.sp != "" or g.item != "" or LOCK[p.x][p.y] or ROCK[p.x][p.y] or TIDE[p.x][p.y] or p in (gulp.bite.cells as Array): continue
		LOCK[p.x][p.y] = 2
		out.append(p)
	return out

## no move left above the water: the stones are shuffled; false if that does not help either
func _gulp_reshuffle() -> bool:
	shuffle()
	return has_moves()

## the 2x2 he will bite: across the neck just ahead of the lump (towards the mouth) - two of its cells and the two
## inside them. Returns [cells, the farther of the two places on the neck], or [] if nothing there can be bitten
func _gulp_mark() -> Array:
	var tr: Array = gulp.track
	var sd: Array = gulp.sides
	var at := int(gulp.at)
	for i in range(at - 2, maxi(at - 7, 0), -1):
		if sd[i] != sd[i - 1]: continue        # (not round a corner)
		var s: Vector2i = sd[i]
		var d := Vector2i(-s.y, -s.x)          # (into the board: cells are (row, column))
		var cells: Array = [tr[i], tr[i - 1], (tr[i] as Vector2i) + d, (tr[i - 1] as Vector2i) + d]
		var ok := true
		for p: Vector2i in cells:
			var g: Gem = G[p.x][p.y] if playable(p.x, p.y) else null
			if g == null or LOCK[p.x][p.y] or ROCK[p.x][p.y] or TIDE[p.x][p.y] or g.item != "": ok = false
		if ok: return [cells, i - 1]
	return []

## the move is over. Returns {from, to (the lump's places before and after the knock), push, harpoon, bite {cells,
## ids, choke} or {}, slid, at, mark (the next bite's cells, if marked now), stage (the board it is on now) and
## moved (+1 up a board, -1 down, 0), rocks (pebbles laid on a new board: [[cell, id]]), won, lost}. Stones bitten
## or turned to pebbles are gone from the grid here; the level lets the board fall
func gulp_after() -> Dictionary:
	if gulp.is_empty() or over: return {}
	var cfg: Dictionary = gulp.cfg
	var out := {from = int(gulp.at), to = int(gulp.at), at = int(gulp.at), push = 0, harpoon = false, bite = {}, slid = 0, mark = [],
		stage = int(gulp.stage), moved = 0, rocks = [], won = false, lost = false, gulped = false, idle = 0, kelp = [], flood = [], drown = false}
	var kp := gulp_push()
	dead_cells = []
	_gulp_fx = {}
	out.push = int(kp.push)
	out.harpoon = bool(kp.harpoon)
	var at: int = int(gulp.at) - int(kp.push)
	out.to = maxi(at, 0)
	gulp.at = maxi(at, 0)
	if at < 0 and _gulp_up(out): return out
	# his bite (on the boards where he bites)
	var B: Dictionary = gulp.bite
	if not (B.cells as Array).is_empty():
		B.left = int(B.left) - 1
		if int(B.left) <= 0:
			var ids: Array = []
			var choke := false
			var cells: Array = []
			var miss := int(gulp.at) <= int(B.get("idx", -1))      # (the find is past his teeth already)
			for p: Vector2i in B.cells:
				var g: Gem = G[p.x][p.y] if playable(p.x, p.y) else null
				if g and g.sp != "" and not LOCK[p.x][p.y]: choke = true
			if choke or not miss:
				for p: Vector2i in B.cells:
					var g: Gem = G[p.x][p.y] if playable(p.x, p.y) else null
					if g == null or LOCK[p.x][p.y]: continue
					ids.append(g.id)
					cells.append(p)
					G[p.x][p.y] = null
					if not choke:
						# crushed to rubble: rock across the find's way
						ROCK[p.x][p.y] = int(cfg.rock_hp)
						ROCK_MAX[p.x][p.y] = int(cfg.rock_hp)
			out.bite = {cells = B.cells, hit = cells, ids = ids, choke = choke, miss = miss and not choke}
			gulp.bite = {cells = [], left = 0}
			gulp.wait = int(cfg.bite_every[int(gulp.stage)])
			if choke:
				gulp.at = int(gulp.at) - int(cfg.choke_up)
				gulp.stun = 1
				if int(gulp.at) < 0:
					gulp.at = 0
					if _gulp_up(out): return out
	elif int(cfg.bite_every[int(gulp.stage)]) > 0:
		gulp.wait = int(gulp.wait) - 1
		if int(gulp.wait) <= 0:
			var mk := _gulp_mark()
			if not mk.is_empty():
				gulp.bite = {cells = mk[0], idx = int(mk[1]), left = int(cfg.bite_warn)}
				out.mark = mk[0]
	# the slip towards the belly
	var n: int = (gulp.track as Array).size()
	var before: int = gulp.at
	# the kelp off his neck grips stones of the lane, the nearest to the lump first
	if int(cfg.kelp_every[int(gulp.stage)]) > 0:
		gulp.kelp = int(gulp.get("kelp", 0)) - 1
		if int(gulp.kelp) <= 0:
			gulp.kelp = int(cfg.kelp_every[int(gulp.stage)])
			out.kelp = _gulp_kelp()
	# the water climbs a row every cfg.rise moves, from the board's bottom up: it drives the find up his neck
	gulp.rise_wait = int(gulp.get("rise_wait", 3)) - 1
	if int(gulp.rise_wait) <= 0:
		gulp.rise_wait = int(cfg.rise[int(gulp.stage)])
		gulp.water[int(gulp.stage)] = mini(R, int(gulp.water[int(gulp.stage)]) + 1)
		out.flood = _gulp_flood()
	# (moves in a row without a knock: left alone, he swallows - the lump goes down more)
	gulp.idle = 0 if int(kp.push) > 0 or not (out.bite as Dictionary).is_empty() and bool(out.bite.choke) else int(gulp.get("idle", 0)) + 1
	out.idle = int(gulp.idle)
	if int(gulp.stun) > 0: gulp.stun = int(gulp.stun) - 1
	elif before < n:
		if int(cfg.idle) > 0 and int(gulp.idle) >= int(cfg.idle):
			gulp.idle = 0
			gulp.at = int(gulp.at) + int(cfg.idle_down)
			out.gulped = true
		# under the water it slips the faster: he swallows it down
		if gulp_drowned():
			gulp.at = int(gulp.at) + int(cfg.drown_down)
			out.drown = true
		gulp.acc = float(gulp.acc) + float(cfg.slide[int(gulp.stage)])
		while float(gulp.acc) >= 1.0:
			gulp.acc = float(gulp.acc) - 1.0
			gulp.at = int(gulp.at) + 1
	out.slid = int(gulp.at) - before
	if int(gulp.at) >= n:
		if int(gulp.stage) <= 0:
			gulp.at = n - 1
			gulp.lost = true
			out.lost = true
			over = true
		else:
			# down a board: it is at that board's top end, with a place in hand
			_gulp_stage(int(gulp.stage) - 1)
			gulp.at = 2
			out.moved = -1
			out.stage = int(gulp.stage)
	# the whole board under, or nothing left to move above the water: he dives with it
	if not out.lost and int(out.moved) == 0 and (int(gulp.water[int(gulp.stage)]) >= R or not has_moves() and not _gulp_reshuffle()):
		gulp.lost = true
		out.lost = true
		out.dived = true
		over = true
	if moves <= 0 and not out.lost:
		# out of moves: he dives, the find with him
		gulp.lost = true
		out.lost = true
		out.dived = true
		over = true
	out.at = int(gulp.at)
	_gulp_goal()
	return out

## knocked past the board's top end: out of his mouth on the last board (true: the hunt is won), else on to the
## bottom of the next board up, its pebbles laid
func _gulp_up(out: Dictionary) -> bool:
	if int(gulp.stage) >= int(gulp.cfg.stages) - 1:
		out.won = true
		out.at = 0
		goals[goal_index("gulp")].left = 0
		return true
	_gulp_stage(int(gulp.stage) + 1)
	# (well clear of the board's bottom end, and no slip on the next move: it does not fall straight back)
	gulp.at = (gulp.track as Array).size() - 4
	gulp.stun = 1
	out.moved = 1
	out.stage = int(gulp.stage)
	out.at = int(gulp.at)
	# (its pebbles are laid the first time it comes to the board only)
	if not (gulp.seen as Array).has(int(gulp.stage)):
		(gulp.seen as Array).append(int(gulp.stage))
		out.rocks = _gulp_rocks()
	_gulp_goal()
	return true

# ------------------------------------------------------------------ the Fire Maiden

## she comes out of the fire in the middle of the board
func maiden_start() -> void:
	maiden = {r = R / 2, c = C / 2, marks = [], caught = 0, cool = {}}
	maiden.marks = _maiden_marks()

## how many cells she may leap to: two at first, three once caught twice
func maiden_phase() -> int:
	return 0 if int(maiden.caught) < 2 else 1 if int(maiden.caught) < 4 else 2

## a plain stone she can land on: open, not locked, not a special or an item
func _maiden_ok(r: int, c: int) -> bool:
	if not playable(r, c) or LOCK[r][c]: return false
	var g: Gem = G[r][c]
	return g != null and g.sp == "" and g.item == "" and g.t >= 0

## the next cells she may leap to: 2-4 cells away, spread apart, not where she stands
func _maiden_marks() -> Array:
	var n := 2 if maiden_phase() == 0 else 3
	var cand: Array = []
	for r in R:
		for c in C:
			var d := absi(r - int(maiden.r)) + absi(c - int(maiden.c))
			if d >= 2 and d <= 4 and _maiden_ok(r, c): cand.append(Vector2i(r, c))
	cand.shuffle()
	var out: Array = []
	for p: Vector2i in cand:
		var far := true
		for q: Vector2i in out:
			if absi(p.x - q.x) + absi(p.y - q.y) < 2: far = false
		if far: out.append(p)
		if out.size() >= n: break
	return out

## a stone turns to gold where she lands (its ore: the mine's own, which in Old Adit is gold); from her third phase
## the gold she leaves cools back to stone in two moves unless it is broken first
func _gild(g: Gem, cool: bool) -> void:
	g.ore = "ore"
	if cool: maiden.cool[g.id] = 2

## her leap after a move: onto one of the marks (a mark no longer fit for her - the board moved - is skipped).
## Returns {from, to, gold (the stone gilded: id or -1), cooled (ids gone back to stone), marks}
func maiden_hop() -> Dictionary:
	var out := {from = Vector2i(int(maiden.r), int(maiden.c)), to = Vector2i(-1, -1), gold = -1, cooled = []}
	# the gold of her last leaps cools first
	for id in (maiden.cool as Dictionary).keys():
		maiden.cool[id] = int(maiden.cool[id]) - 1
		if int(maiden.cool[id]) <= 0:
			maiden.cool.erase(id)
			var g := _gem_by_id(int(id))
			if g and g.ore == "ore":
				g.ore = ""
				out.cooled.append(int(id))
	var opts: Array = (maiden.marks as Array).filter(func(p: Vector2i) -> bool: return _maiden_ok(p.x, p.y))
	if opts.is_empty():
		maiden.marks = _maiden_marks()
		opts = maiden.marks
	if not opts.is_empty():
		var to: Vector2i = opts[rng.randi() % opts.size()]
		maiden.r = to.x
		maiden.c = to.y
		out.to = to
		var g: Gem = G[to.x][to.y]
		_gild(g, maiden_phase() == 2)
		out.gold = g.id
	maiden.marks = _maiden_marks()
	out.marks = maiden.marks
	return out

## a match right beside her (or on her stone) catches her: one of her flames goes out, she scatters gold round her
## and leaps far off at once. Returns the stones gilded, or [] if the cells cleared did not touch her
func maiden_catch(cleared: Array) -> Array:
	if maiden.is_empty(): return []
	var hit := false
	for p: Vector2i in cleared:
		if absi(p.x - int(maiden.r)) + absi(p.y - int(maiden.c)) <= MAIDEN_REACH: hit = true
	if not hit: return []
	maiden.caught = int(maiden.caught) + 1
	var gi := goal_index("maiden")
	if gi >= 0: goals[gi].left = maxi(0, int(goals[gi].left) - 1)
	var near: Array = []
	for r in range(int(maiden.r) - 2, int(maiden.r) + 3):
		for c in range(int(maiden.c) - 2, int(maiden.c) + 3):
			if _maiden_ok(r, c) and (G[r][c] as Gem).ore == "": near.append(G[r][c])
	near.shuffle()
	var out: Array = []
	for g: Gem in near.slice(0, 3):
		_gild(g, false)
		out.append(g.id)
	# off she goes, as far as she can
	var best := Vector2i(-1, -1)
	var bd := -1
	for r in R:
		for c in C:
			var d := absi(r - int(maiden.r)) + absi(c - int(maiden.c))
			if _maiden_ok(r, c) and d > bd:
				bd = d
				best = Vector2i(r, c)
	if best.x >= 0:
		maiden.r = best.x
		maiden.c = best.y
	maiden.marks = _maiden_marks()
	return out

## the move is over: caught (a cell cleared beside her) -> {caught = true, gold = ids scattered}, else she leaps ->
## {caught = false, hop = maiden_hop()}; {} without her
func maiden_after() -> Dictionary:
	if maiden.is_empty() or goals_done(): return {}
	var before := int(maiden.caught)
	var gold := maiden_catch(dead_cells)
	dead_cells = []
	if int(maiden.caught) > before: return {caught = true, gold = gold}
	return {caught = false, hop = maiden_hop()}

func _gem_by_id(id: int) -> Gem:
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.id == id: return g
	return null

func playable(r: int, c: int) -> bool:
	return r >= 0 and c >= 0 and r < R and c < C and not VOID[r][c]

func open(r: int, c: int) -> bool:
	return playable(r, c) and not ROCK[r][c] and not GAS[r][c] and GEOC[r][c] < 0 and not FIND[r][c] and not NOD[r][c] and not FLW[r][c] and not CAGE[r][c] and not SEA[r][c] and not TIDE[r][c] \
		and CART[r][c] < 0 and not KEG[r][c] and not BUCKET[r][c] and not LAMP[r][c] and not POT[r][c] and TUBE[r][c] < 0 and not ANV[r][c] \
		and BELT[r][c] < 0

## the colour a cell counts as for matching, -1 if it can't match
func col(r: int, c: int) -> int:
	if r < 0 or c < 0 or r >= R or c >= C: return -1
	var g: Gem = G[r][c]
	if g == null or g.sp != "" or g.item != "" or not g.alive() or TIDE[r][c] or LOCK[r][c] == 7 or LOCK[r][c] == 6: return -1
	return g.t

func gem_at(r: int, c: int) -> Gem:
	return G[r][c] if playable(r, c) else null

func goals_done() -> bool:
	for g in goals:
		if g.left > 0: return false
	return true

func goal_index(k: String) -> int:
	for i in goals.size():
		if goals[i].k == k: return i
	return -1

# ------------------------------------------------------------------ matching

## connected groups of 3+ in a row or 2x2 squares, each with the special it makes
func find_groups() -> Array:
	var runs := []
	for r in R:
		var c := 0
		while c < C:
			var t := col(r, c)
			var e := c + 1
			if t >= 0:
				while e < C and col(r, e) == t: e += 1
			if t >= 0 and e - c >= 3:
				var ks := []
				for i in e - c: ks.append(r * C + c + i)
				runs.append({d = "h", len = e - c, ks = ks})
			c = e
	for c in C:
		var r := 0
		while r < R:
			var t := col(r, c)
			var e := r + 1
			if t >= 0:
				while e < R and col(e, c) == t: e += 1
			if t >= 0 and e - r >= 3:
				var ks := []
				for i in e - r: ks.append((r + i) * C + c)
				runs.append({d = "v", len = e - r, ks = ks})
			r = e
	var squares := []
	for r in R - 1:
		for c in C - 1:
			var t := col(r, c)
			if t >= 0 and col(r, c + 1) == t and col(r + 1, c) == t and col(r + 1, c + 1) == t:
				squares.append({ks = [r * C + c, r * C + c + 1, (r + 1) * C + c, (r + 1) * C + c + 1]})
	# union-find over every matched cell
	var parent := {}
	var find_root := func(k: int) -> int:
		while parent[k] != k:
			parent[k] = parent[parent[k]]
			k = parent[k]
		return k
	for set_ in runs + squares:
		for k in set_.ks:
			if not parent.has(k): parent[k] = k
		for k in set_.ks:
			var a: int = find_root.call(set_.ks[0])
			var b: int = find_root.call(k)
			if a != b: parent[b] = a
	var groups := {}
	for k in parent:
		var root: int = find_root.call(k)
		if not groups.has(root):
			groups[root] = {cells = [], max_h = 0, max_v = 0, squares = 0}
		groups[root].cells.append(k)
	for ru in runs:
		var g: Dictionary = groups[find_root.call(ru.ks[0])]
		if ru.d == "h": g.max_h = maxi(g.max_h, ru.len)
		else: g.max_v = maxi(g.max_v, ru.len)
	for sq in squares:
		groups[find_root.call(sq.ks[0])].squares += 1
	var out := []
	for g in groups.values():
		var mh: int = g.max_h
		var mv: int = g.max_v
		g.special = "orb" if mh >= 5 or mv >= 5 else "bomb" if mh >= 3 and mv >= 3 else "rh" if mh == 4 else "rv" if mv == 4 else "drill" if g.squares else ""
		out.append(g)
	return out

func _try_swap_matches(r1: int, c1: int, r2: int, c2: int) -> bool:
	if not open(r1, c1) or not open(r2, c2) or G[r1][c1] == null or G[r2][c2] == null or LOCK[r1][c1] or LOCK[r2][c2]:
		return false
	var a = G[r1][c1]
	G[r1][c1] = G[r2][c2]
	G[r2][c2] = a
	var ok := not find_groups().is_empty()
	G[r2][c2] = G[r1][c1]
	G[r1][c1] = a
	return ok

func has_moves() -> bool:
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.sp != "": return true
	for r in R:
		for c in C:
			if open(r, c) and (_try_swap_matches(r, c, r, c + 1) or _try_swap_matches(r, c, r + 1, c)):
				return true
	return false

## the move the hint shows (as in Royal Match): two specials swapped together, then the swap that makes the biggest
## special, then the longest match; a special tapped in place beats only a plain match of three or four
func best_move() -> Array:
	const SPW := {orb = 100, bomb = 60, drill = 50, rh = 40, rv = 40}
	var best := []
	var score := 0
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.sp != "" and not LOCK[r][c] and score < 35:
				best = [r, c, r, c]
				score = 35
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				var rr: int = r + d.x
				var cc: int = c + d.y
				if not open(r, c) or not open(rr, cc): continue
				var a: Gem = G[r][c]
				var b: Gem = G[rr][cc]
				if a == null or b == null or LOCK[r][c] or LOCK[rr][cc]: continue
				var s := 0
				if a.sp != "" and b.sp != "":
					s = 150
				elif a.sp == "" and b.sp == "":
					G[r][c] = b
					G[rr][cc] = a
					for gr in find_groups():
						s = maxi(s, int(SPW.get(gr.special, 0)) + (gr.cells as Array).size())
					G[r][c] = a
					G[rr][cc] = b
				if s > score:
					best = [r, c, rr, cc]
					score = s
	return best if not best.is_empty() else find_move()

## a move that works, as [r1, c1, r2, c2]; a special is tapped in place (r1 == r2, c1 == c2)
func find_move() -> Array:
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.sp != "": return [r, c, r, c]
	for r in R:
		for c in C:
			for d in [Vector2i(0, 1), Vector2i(1, 0)]:
				if _try_swap_matches(r, c, r + d.x, c + d.y):
					return [r, c, r + d.x, c + d.y]
	return []

# ------------------------------------------------------------------ blasts

func _push(r: int, c: int, t: float, kind := "fx", lit := false) -> void:
	_q.append({t = t, r = r, c = c, kind = kind, lit = lit})

func _push_fn(t: float, fn: Callable) -> void:
	_q.append({t = t, fn = fn})

func _fx(t: float, type: String, extra := {}) -> void:
	var e := {t = t, type = type}
	e.merge(extra)
	fx.append(e)

## run every hit a move causes, in time order; returns when the last one lands (ms)
func run_blast(events: Array) -> float:
	_cleared = {}
	_aimed = {}
	_rock_hit = {}
	_geo_hit = {}
	_find_hit = false
	_max_t = 0.0
	_q = events.duplicate()
	while not _q.is_empty():
		_q.sort_custom(func(a, b): return a.t < b.t)
		var e: Dictionary = _q.pop_front()
		if e.has("fn"):
			e.fn.call(e.t)
		else:
			hit(e.r, e.c, e.t, e.kind, bool(e.get("lit", false)))
	_to_cart = {}
	return _max_t

func _goal_hit(k: String, colour: int, r: float, c: float, at: float) -> void:
	for i in goals.size():
		var g: Dictionary = goals[i]
		if g.k == k and (k != "c" or g.t == colour) and g.left > 0:
			g.left -= 1
			_fx(at, "goal", {gi = i, k = k, color = colour, r = r, c = c})
			return

## lit: the blast started in the light (a match touching a lit cell, a special set off in the light): the dark
## it reaches is lit
func hit(r: int, c: int, t: float, kind: String, lit := false) -> void:
	if not playable(r, c): return
	if kind == "fx" and not gulp.is_empty(): _gulp_fx[r * C + c] = true
	_max_t = maxf(_max_t, t)
	var k := r * C + c
	if TIDE[r][c]: return   # under water: out of reach
	if lit and DARK[r][c]: _light(r, c, t)   # a rock broken beside a lit match catches the light too
	if CART[r][c] >= 0 or LAMP[r][c]: return   # the cart takes no harm (it is filled from beside), nor a lantern
	if BELT[r][c] >= 0:   # a knock on the basket riding in this slot, once a blast
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		_belt_hit(BELT[r][c], r, c, t)
		return
	if KEG[r][c]:    # a fuse burns down with each hit or match beside it; the last one blows the keg up
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		KEG[r][c] -= 1
		_fx(t, "keg", {r = r, c = c, left = KEG[r][c]})
		if KEG[r][c] == 0:
			var lit_here: bool = lit or not DARK[r][c]
			_goal_hit("keg", -1, r, c, t)
			_fx(t + KEG_BANG, "keg_boom", {r = r, c = c})
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					if dr or dc: _push(r + dr, c + dc, t + KEG_BANG + 30.0 + (absi(dr) + absi(dc)) * 25.0, "fx", lit_here)
		return
	if BUCKET[r][c]:   # a knock tips a nugget out onto a stone under it, once a blast
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		_push_fn(t + 160.0, _tip_bucket.bind(r, c))
		return
	if SEA[r][c]:    # the maelstrom's water takes nothing; his eye, open, takes a hit hard and shuts
		if SEA[r][c] == 2 and not eye.is_empty() and not _rock_hit.has(-2):
			_rock_hit[-2] = true
			if int(eye.shut) <= 0 and boss_on():
				var A: Dictionary = boss.B.act.get("eye", {})
				eye.shut = int(A.get("shut", 2)) + 1
				_fx(t, "eye_hit", {r = float(eye.r) + 0.5, c = float(eye.c) + 0.5})
				_boss_damage(int(A.get("dmg", 60)), int(eye.r), int(eye.c), t)
		return
	if POT[r][c]:    # a crucible: a knock a blast; the second breaks it and its metal spills over the stones round it
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		POT[r][c] -= 1
		_fx(t, "pot", {r = r, c = c, left = POT[r][c]})
		if POT[r][c] == 0:
			_goal_hit("pot", -1, r, c, t)
			if boss_on(): _boss_damage(int(boss.B.act.get("crucible", {}).get("dmg", 60)), r, c, t)
			_push_fn(t + POT_SPILL, _spill.bind(r, c))
		return
	if TUBE[r][c] >= 0:   # a billet: only a special or a booster melts it - a cell off its tip a blast, towards its base
		var ti: int = TUBE[r][c]
		if kind == "adj" or kind == "match" or _rock_hit.has(-100 - ti): return
		_rock_hit[-100 - ti] = true
		var cells: Array = tubes[ti].cells
		var p: Vector2i = cells.pop_back()
		TUBE[p.x][p.y] = -1
		var dir := Vector2i(0, 1) if cells.is_empty() else p - (cells[cells.size() - 1] as Vector2i)
		_goal_hit("tube", -1, p.x, p.y, t)
		_fx(t, "tube", {r = p.x, c = p.y, ti = ti, left = cells.size(), dr = dir.x, dc = dir.y})
		if boss_on(): _boss_damage(int(boss.B.act.get("forge", {}).get("dmg", 40)), p.x, p.y, t)
		return
	if ANV[r][c]:    # the anvil: a blast on it knocks a charge off the thunderbolt; the last one dazes him
		if _rock_hit.has(-3) or bolt.is_empty(): return
		_rock_hit[-3] = true
		_anvil_hit = true
		var TA: Dictionary = boss.B.act.get("bolt", {})
		if int(bolt.ch) > 0:
			bolt.ch = int(bolt.ch) - 1
			_fx(t, "bolt_hit", {r = float(bolt.r) + 0.5, c = float(bolt.c) + 0.5, ch = bolt.ch})
			_boss_damage(int(TA.get("dmg", 25)), int(bolt.r), int(bolt.c), t)
			if int(bolt.ch) <= 0:
				bolt.daze = int(TA.get("daze", 2)) + 1
				bolt.cols = []
				boss.timer = int(boss.timer) + int(TA.get("delay", 2))
				_fx(t, "daze", {r = float(bolt.r) + 0.5, c = float(bolt.c) + 0.5})
		return
	if ROCK[r][c]:   # rocks soak a hit
		if kind == "adj" and _rock_hit.has(k): return
		_rock_hit[k] = true
		ROCK[r][c] -= 1
		_goal_hit("rock", -1, r, c, t)
		_fx(t, "rock", {r = r, c = c, left = ROCK[r][c], granite = ROCK_MAX[r][c] >= 2})
		return
	if GAS[r][c]:    # gas pops with one hit
		if kind == "adj" and _rock_hit.has(k): return
		_rock_hit[k] = true
		GAS[r][c] = 0
		gas_hit = true
		_goal_hit("gas", -1, r, c, t)
		if scale_on(): scale_goal()
		_fx(t, "gas", {r = r, c = c})
		return
	if FLW[r][c]:    # the stone flower: a match takes a petal for every cell of it it lies along, a special one in all
		var fk: int = k if kind == "adj" else -1
		if _rock_hit.has(fk): return
		_rock_hit[fk] = true
		_flower_hit(r, c, t)
		return
	if NOD[r][c]:    # a nodule is cut off whole by any hit or a match beside it: its layers are ore
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		var layers: int = NOD[r][c]
		NOD[r][c] = 0
		_fx(t, "nodule", {r = r, c = c, stage = layers})
		if boss.is_empty():
			mined.ore += layers
			for i in layers: _fx(t + i * 90.0, "ore", {kind = "ore", r = r, c = c})
		return
	if GEOC[r][c] >= 0:   # a geode block takes one hit per blast; once open its empty shell stays, taking no more
		var gi: int = GEOC[r][c]
		var geo: Dictionary = geos[gi]
		if _geo_hit.has(gi) or geo.done: return
		_geo_hit[gi] = true
		geo.hp -= 1
		_fx(t, "geo_hit", {gi = gi, hp = geo.hp})
		if geo.hp <= 0:
			geo.done = true
			_goal_hit("geo", -1, geo.r + 0.5, geo.c + 0.5, t)
			var gs := Stones.roll(Save.next_uid(), Save.area(), 0.5 + depth * 0.35, depth)
			# (22.11) the first stone of one's own may come out of a geode before any find: then it is the picked one
			# (a board with the picked find has it there already; one geode a board)
			var own_here := String((find.get("stone", {}) as Dictionary).get("picked", "")) == "first_own" or bonus.any(func(b: Dictionary) -> bool: return String(b.get("picked", "")) == "first_own")
			if Save.area() == 0 and first_own_due() and not own_here:
				gs = Stones.picked("first_own", 0, 0.5 + depth * 0.35, depth)
			elif guests: gs = MineGuests.instead(gs, Save.area(), 0.5 + depth * 0.35, depth)
			bonus.append(gs)
			_fx(t, "geo_open", {gi = gi, r = geo.r, c = geo.c})
		return
	if FIND[r][c]:   # careful work peels the rock, blasts chip the stone itself
		if find.is_empty() or find.done or _find_hit: return
		_find_hit = true
		find.hp -= 1
		var rough := kind != "adj" and kind != "pick"
		var chip := 0
		if rough:
			chip = roundi(12.0 * (1.0 - lift * 0.25))
			find.integ = maxi(10, find.integ - chip)
		_fx(t, "find_hit", {rough = rough, chip = chip, hp = find.hp, integ = find.integ})
		if find.hp <= 0:
			find.done = true
			# the stone comes out and the block with it, whether it was dug out with care or blasted apart
			for p in cells_of(find): FIND[p.x][p.y] = false
			_goal_hit("find", -1, find.r + (find.h - 1) * 0.5, find.c + (find.w - 1) * 0.5, t)
			_fx(t, "find_done", {r = find.r + (find.h - 2) * 0.5, c = find.c + (find.w - 2) * 0.5})
		return
	if LOCK[r][c] == 3:   # a tentacle is cut where it is hit; from beside, only at its tip
		if _rock_hit.has(k) or not _cut_tentacle(r, c, t, kind == "adj"): return
		_rock_hit[k] = true
		_cleared[k] = true
		return
	if LOCK[r][c] == 7:   # the ink: nothing but a special or a booster washes it off; the stone under it stays
		if kind == "adj" or kind == "match" or _rock_hit.has(k): return
		_rock_hit[k] = true
		_cleared[k] = true
		LOCK[r][c] = 0
		_goal_hit("ink", -1, r, c, t)
		_fx(t, "roof", {r = r, c = c})
		return
	if LOCK[r][c] == 4 or LOCK[r][c] == 5:   # ice: one layer a hit, from beside too; the stone stays frozen in till the last one goes
		if _rock_hit.has(k): return
		_rock_hit[k] = true
		_cleared[k] = true
		LOCK[r][c] = 5 if LOCK[r][c] == 4 else 0
		if LOCK[r][c] == 0: _goal_hit("ice", -1, r, c, t)
		_fx(t, "ice", {r = r, c = c, left = LOCK[r][c]})
		return
	if LOCK[r][c]:   # the timber breaks, the stone under it stays; a crust also cracks off from a match beside it
		var crust: bool = LOCK[r][c] >= 2
		var metal: bool = LOCK[r][c] == 6
		if kind == "adj" and (not crust or _rock_hit.has(k)): return
		_rock_hit[k] = true
		LOCK[r][c] = 0
		_goal_hit("metal" if metal else "crust" if crust else "lock", -1, r, c, t)
		_fx(t, "metal" if metal else "crust" if crust else "lock", {r = r, c = c})
		_cleared[k] = true
		return
	var g: Gem = G[r][c]
	if g == null or g.item != "" or _cleared.has(k): return
	_cleared[k] = true
	g.die_t = t
	_fx(t, "clear", {id = g.id, r = r, c = c, sp = g.sp, color = g.t})
	if g.ore != "" and g.sp == "":
		mined[g.ore] += 1
		if boss.is_empty(): _fx(t, "ore", {kind = g.ore, r = r, c = c})
	if not boss.is_empty():
		var D: Dictionary = boss.B.dmg
		var dmg := int(D.special) if g.sp != "" else (int(D.ore) if g.ore == "ore" else int(D.weak)) if g.t == int(boss.B.weak) else 0
		if dmg: _boss_damage(dmg, r, c, t)
	if INK[r][c]:
		INK[r][c] = 0
		_fx(t, "ink", {r = r, c = c})
	if MUD[r][c]:
		MUD[r][c] = 0
		_goal_hit("mud", -1, r, c, t)
		_fx(t, "mud", {r = r, c = c})
	if g.t >= 0 and g.sp == "":
		_goal_hit("c", g.t, r, c, t)
	if g.t >= 0 and g.sp == "" and not carts.is_empty():
		_load_cart(g, r, c, t)
	if g.sp != "":
		activate(g.sp, r, c, t + 70.0, g, lit or not DARK[r][c])
	if kind == "match":
		for d in DIRS4:
			var rr: int = r + d.x
			var cc: int = c + d.y
			if playable(rr, cc) and (ROCK[rr][cc] or GAS[rr][cc] or GEOC[rr][cc] >= 0 or FIND[rr][cc] or NOD[rr][cc] or LOCK[rr][cc] >= 2 or FLW[rr][cc] or SEA[rr][cc] == 2 \
					or KEG[rr][cc] or BUCKET[rr][cc] or POT[rr][cc] or ANV[rr][cc] or BELT[rr][cc] >= 0):
				hit(rr, cc, t, "adj", lit)

## a cell of the dark is lit
func _light(r: int, c: int, t: float) -> void:
	DARK[r][c] = 0
	_goal_hit("dark", -1, r, c, t)
	_fx(t, "light", {r = r, c = c})

## the cart beside (r, c), corners too, that takes stones of this colour, or -1
const DIRS8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
func _cart_beside(r: int, c: int, colour: int) -> int:
	if colour < 0: return -1
	for d in DIRS8:
		var rr: int = r + d.x
		var cc: int = c + d.y
		if not playable(rr, cc) or CART[rr][cc] < 0: continue
		var cart: Dictionary = carts[CART[rr][cc]]
		if not cart.done and int(cart.t) == colour and int(cart.left) > 0: return CART[rr][cc]
	return -1

## a stone of a cart's colour goes into it: cleared beside it, or in a match that touched it; the last one it wanted
## sends it rolling off the board
func _load_cart(g: Gem, r: int, c: int, t: float) -> void:
	var ci := _cart_beside(r, c, g.t)
	if ci < 0 and _to_cart.has(r * C + c): ci = int(_to_cart[r * C + c])
	if ci >= 0:
		var cart: Dictionary = carts[ci]
		if cart.done or int(cart.left) <= 0: return
		cart.left = int(cart.left) - 1
		_fx(t, "cart_load", {ci = ci, id = g.id, r = r, c = c, color = g.t, left = cart.left})
		if int(cart.left) == 0:
			cart.done = true
			for p in cells_of(cart): CART[p.x][p.y] = -1
			_goal_hit("cart", -1, float(cart.r), float(cart.c) + 0.5, t + 380.0)
			_fx(t + 380.0, "cart_go", {ci = ci, r = cart.r, c = cart.c})

## a nugget here can come down to the bottom: no work standing under it, no hole with board below the hole
func _falls_clear(r: int, c: int) -> bool:
	var gap := false
	for rr in range(r + 1, R):
		if playable(rr, c) and (LAMP[rr][c] or KEG[rr][c] or CART[rr][c] >= 0 or BUCKET[rr][c] or BELT[rr][c] >= 0): return false
		if not playable(rr, c): gap = true
		elif gap: return false
	return true

## the bucket tips a nugget onto a stone: the first plain one under it, else the nearest
func _tip_bucket(t: float, r: int, c: int) -> void:
	if BUCKET[r][c] <= 0: return
	var best := Vector2i(-1, -1)
	var best_d := INF
	for rr in R:
		for cc in C:
			var g: Gem = G[rr][cc] if playable(rr, cc) else null
			if g == null or not g.alive() or g.sp != "" or g.item != "" or LOCK[rr][cc] or not open(rr, cc) or not _falls_clear(rr, cc): continue
			var d := absf(cc - c) * 3.0 + (float(rr - r) if rr > r else (r - rr) * 4.0 + 6.0)
			if d < best_d:
				best_d = d
				best = Vector2i(rr, cc)
	if best.x < 0: return
	var g: Gem = G[best.x][best.y]
	g.item = "nug"
	g.t = -1
	g.ore = ""
	BUCKET[r][c] -= 1
	_fx(t, "bucket_tip", {r = r, c = c, tr = best.x, tc = best.y, id = g.id, left = BUCKET[r][c]})

func activate(sp: String, r: int, c: int, t: float, g: Gem = null, lit := false) -> void:
	match sp:
		"rh", "rv":
			_fx(t, "rocket", {sp = sp, r = r, c = c})
			if sp == "rh":
				for d in range(1, C):
					_push(r, c - d, t + d * 32, "fx", lit)
					_push(r, c + d, t + d * 32, "fx", lit)
			else:
				for d in range(1, R):
					_push(r - d, c, t + d * 32, "fx", lit)
					_push(r + d, c, t + d * 32, "fx", lit)
		"bomb":
			blast_area(r, c, 2, t, lit)
		"drill":
			for d in DIRS4: _push(r + d.x, c + d.y, t + 20, "fx", lit)
			var tgt := drill_target(r, c)
			if tgt.x >= 0:
				_aimed[tgt.x * C + tgt.y] = true
				_fx(t, "drill", {r = r, c = c, tr = tgt.x, tc = tgt.y})
				_push(tgt.x, tgt.y, t + 420, "fx", lit)
				if g and g.carry != "":
					_push_fn(t + 430, _drill_carry.bind(g.carry, tgt.x, tgt.y, lit))
		"orb":
			orb_color(r, c, most_color(), t, "", lit)

func blast_area(r: int, c: int, rad: int, t: float, lit := false) -> void:
	_fx(t, "boom", {r = r, c = c, rad = rad})
	for dr in range(-rad, rad + 1):
		for dc in range(-rad, rad + 1):
			_push(r + dr, c + dc, t + maxi(absi(dr), absi(dc)) * 40, "fx", lit)

## the resonator hits every stone of one colour, or turns them into specials first
func orb_color(r: int, c: int, colour: int, t: float, make_sp := "", lit := false) -> void:
	var i := 0
	_fx(t, "orb", {r = r, c = c})
	for rr in R:
		for cc in C:
			if col(rr, cc) != colour: continue
			var tt := t + i * 28.0
			i += 1
			_fx(tt, "zap", {r = r, c = c, tr = rr, tc = cc})
			if make_sp != "":
				var g: Gem = G[rr][cc]
				g.convert_sp = (("rh" if rng.randf() < 0.5 else "rv") if make_sp == "rocket" else make_sp)
				g.convert_t = tt
				_fx(tt, "convert", {id = g.id, sp = g.convert_sp})
				_push_fn(tt + 260 + i * 20, _fire_converted.bind(g, rr, cc, lit))
			else:
				_push(rr, cc, tt + 150, "fx", lit)

func _fire_converted(t: float, g: Gem, r: int, c: int, lit := false) -> void:
	g.sp = g.convert_sp
	g.t = -1
	hit(r, c, t, "fx", lit)
	# (a stone under timber, crust, scale or ice was turned too: the hit only broke what held it, and the special
	# stood on the board after the resonator. It goes off all the same, through every layer left)
	var k := r * C + c
	for i in 3:
		if not g.alive() or G[r][c] != g: break
		_cleared.erase(k)
		_rock_hit.erase(k)
		hit(r, c, t + 40.0 * (i + 1), "fx", lit)

func _start_combo(t: float, a: Gem, b: Gem, r1: int, c1: int, r2: int, c2: int) -> void:
	_cleared[r1 * C + c1] = true
	_cleared[r2 * C + c2] = true
	a.die_t = t
	b.die_t = t
	_fx(t, "clear", {id = a.id, r = r2, c = c2, sp = a.sp, color = -1})
	_fx(t, "clear", {id = b.id, r = r1, c = c1, sp = b.sp, color = -1})
	_fx(t, "combo", {r = r2, c = c2, a = a.sp, b = b.sp})
	combo(a, b, r2, c2, t + 60, not DARK[r1][c1] or not DARK[r2][c2])

func _start_orb(t: float, orb: Gem, r: int, c: int, colour: int) -> void:
	_cleared[r * C + c] = true
	orb.die_t = t
	_fx(t, "clear", {id = orb.id, r = r, c = c, sp = "orb", color = -1})
	orb_color(r, c, colour, t + 40, "", not DARK[r][c])

func _drill_carry(t: float, sp: String, r: int, c: int, lit := false) -> void:
	activate(sp, r, c, t, null, lit)

func most_color() -> int:
	var cnt := [0, 0, 0, 0, 0, 0]
	for r in R:
		for c in C:
			var t := col(r, c)
			if t >= 0: cnt[t] += 1
	var best := 0
	for i in cnt.size():
		if cnt[i] > cnt[best]: best = i
	return best

## the drill flies to whatever the level still needs most
func drill_target(r: int, c: int) -> Vector2i:
	var need := {}
	for g in goals:
		if g.left > 0: need[("c%d" % g.t) if g.k == "c" else g.k] = true
	var cand := []
	var best := 0
	for rr in R:
		for cc in C:
			if not playable(rr, cc) or absi(rr - r) + absi(cc - c) <= 1 or _cleared.has(rr * C + cc) or _aimed.has(rr * C + cc): continue
			var w := 0
			if FIND[rr][cc] and need.has("find"): w = 7
			elif BUCKET[rr][cc] and need.has("nug"): w = 6
			elif KEG[rr][cc]: w = 6 if need.has("keg") else 3
			elif BELT[rr][cc] >= 0 and need.has("belt") and belt_hp(rr, cc) > 0: w = 6
			elif DARK[rr][cc] and need.has("dark") and G[rr][cc] != null: w = 5
			elif need.has("cart") and _feeds_cart(rr, cc): w = 5
			elif GAS[rr][cc] and need.has("gas"): w = 6
			elif GEOC[rr][cc] >= 0 and not geos[GEOC[rr][cc]].done and need.has("geo"): w = 6
			elif LOCK[rr][cc] == 1 and need.has("lock"): w = 5
			elif LOCK[rr][cc] == 2 and need.has("crust"): w = 5
			elif (LOCK[rr][cc] == 4 or LOCK[rr][cc] == 5) and need.has("ice"): w = 5
			elif ROCK[rr][cc] and need.has("rock"): w = 6
			elif MUD[rr][cc] and need.has("mud"): w = 5
			elif col(rr, cc) >= 0 and need.has("c%d" % col(rr, cc)): w = 4
			elif SEA[rr][cc] == 2 and int(eye.get("shut", 1)) <= 0: w = 6
			elif LOCK[rr][cc] == 3: w = 6 if need.has("tentacle") else 4
			elif LOCK[rr][cc] == 7: w = 7 if need.has("ink") else 3
			elif TUBE[rr][cc] >= 0: w = 7 if need.has("tube") or boss_on() else 4
			elif POT[rr][cc]: w = 6 if need.has("pot") or boss_on() else 3
			elif LOCK[rr][cc] == 6: w = 5 if need.has("metal") else 2
			elif ANV[rr][cc] and int(bolt.get("ch", 0)) > 0: w = 5
			elif NOD[rr][cc] >= 3: w = 3
			elif G[rr][cc] != null and G[rr][cc].item == "": w = 1
			if w:
				cand.append([Vector2i(rr, cc), w])
				best = maxi(best, w)
	var top := cand.filter(func(x): return x[1] == best)
	if top.is_empty(): return Vector2i(-1, -1)
	return top[rng.randi_range(0, top.size() - 1)][0]

## a stone here, cleared, would go into a cart beside it
func _feeds_cart(r: int, c: int) -> bool:
	return _cart_beside(r, c, col(r, c)) >= 0

## two specials swapped together
func combo(a: Gem, b: Gem, r: int, c: int, t: float, lit := false) -> void:
	var s := {a.sp: true, b.sp: true}
	var rk := func(x: String) -> bool: return x == "rh" or x == "rv"
	if a.sp == "orb" and b.sp == "orb":
		_fx(t, "boom", {r = r, c = c, rad = 6})
		for rr in R:
			for cc in C:
				_push(rr, cc, t + (absi(rr - r) + absi(cc - c)) * 25, "fx", lit)
		return
	if s.has("orb"):
		var other := b.sp if a.sp == "orb" else a.sp
		orb_color(r, c, most_color(), t, "rocket" if rk.call(other) else other, lit)
		return
	if rk.call(a.sp) and rk.call(b.sp):
		activate("rh", r, c, t, null, lit)
		activate("rv", r, c, t, null, lit)
		return
	if s.has("bomb") and (rk.call(a.sp) or rk.call(b.sp)):
		_fx(t, "boom", {r = r, c = c, rad = 1})
		for d in [-1, 0, 1]:
			activate("rh", r + d, c, t + 40, null, lit)
			activate("rv", r, c + d, t + 40, null, lit)
		return
	if a.sp == "bomb" and b.sp == "bomb":
		blast_area(r, c, 4, t, lit)
		return
	if s.has("drill"):
		var other := b.sp if a.sp == "drill" else a.sp
		if other == "drill":
			for k in 3: activate("drill", r, c, t + k * 60, null, lit)
		else:
			var carrier := Gem.new(0, -1)
			carrier.carry = other
			activate("drill", r, c, t, carrier, lit)

# ------------------------------------------------------------------ turn steps

## turn matched groups into blast events; returns {events, created}. swap_cells decides where a new special appears
func groups_to_blast(groups: Array, swap_cells: Array, events: Array) -> Array:
	var created := []
	for g in groups:
		var pos := Vector2i(-1, -1)
		if g.special != "":
			var key := -1
			for sc in swap_cells:
				var kk: int = sc.x * C + sc.y
				if kk in g.cells:
					key = kk
					break
			var sp: String = g.special
			# dynamite lies the way the player swiped (as in Royal Match); one made by a cascade keeps its line's way
			if key >= 0 and (sp == "rh" or sp == "rv") and swap_cells.size() >= 2:
				sp = "rh" if Vector2i(swap_cells[0]).x == Vector2i(swap_cells[1]).x else "rv"
			if key < 0:
				# a cascade's special: where the stones that closed the match fell in (as in Royal Match), else its middle
				var cells: Array = (g.cells as Array).duplicate()
				cells.sort()
				var fell := cells.filter(func(k: int) -> bool: return _fell.has(k))
				var pool: Array = fell if not fell.is_empty() else cells
				key = pool[pool.size() / 2]
			pos = Vector2i(key / C, key % C)
			created.append({r = pos.x, c = pos.y, sp = sp})
		# a match touching the light carries it to all its cells (the dark's goal)
		var lit := false
		for k in g.cells:
			if not DARK[k / C][k % C]: lit = true
		# a match of a cart's colour touching the cart goes into it, every stone of it
		if not carts.is_empty():
			var ci := -1
			for k in g.cells:
				var q := _cart_beside(k / C, k % C, col(k / C, k % C))
				if q >= 0: ci = q
			if ci >= 0:
				for k in g.cells: _to_cart[k] = ci
		for k in g.cells:
			var r: int = k / C
			var c: int = k % C
			events.append({t = 0.0, r = r, c = c, kind = "match", lit = lit})
			if pos.x >= 0 and G[r][c] and not LOCK[r][c]:
				G[r][c].merge = pos
	return created

## drop destroyed stones from the grid; returns their ids
func remove_dead() -> Array:
	var ids := []
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and not g.alive():
				ids.append(g.id)
				dead_cells.append(Vector2i(r, c))
				G[r][c] = null
	return ids

func place_specials(created: Array) -> Array:
	var out := []
	for s in created:
		var g := new_gem(-1)
		g.sp = s.sp
		G[s.r][s.c] = g
		out.append(g)
	return out

## gravity: straight down first, then sideways around rocks; new stones appear where nothing can fall in
## (see _is_spawn). Returns the stones that spawned.
func collapse() -> Array:
	var spawned := []
	var spawn_n := []
	spawn_n.resize(C)
	spawn_n.fill(0)
	_fell = {}
	var moved := true
	while moved:
		moved = false
		for r in range(R - 1, -1, -1):
			for c in C:
				if not open(r, c) or G[r][c] != null: continue
				if r > 0 and open(r - 1, c) and G[r - 1][c] != null and not LOCK[r - 1][c]:
					G[r][c] = G[r - 1][c]
					G[r - 1][c] = null
					_fell[r * C + c] = true
					moved = true
					continue
				if _is_spawn(r, c):
					var g := new_gem()
					spawn_n[c] += 1
					g.spawn_y = r - spawn_n[c] - 0.3
					G[r][c] = g
					spawned.append(g)
					_fell[r * C + c] = true
					moved = true
					continue
				var from_above: bool = r > 0 and open(r - 1, c) and not LOCK[r - 1][c]
				if not from_above:
					var dcs := [-1, 1] if rng.randf() < 0.5 else [1, -1]
					for dc in dcs:
						var sr := r - 1
						var sc: int = c + dc
						if sr >= 0 and open(sr, sc) and G[sr][sc] != null and not LOCK[sr][sc] and not (open(r, sc) and G[r][sc] == null):
							G[r][c] = G[sr][sc]
							G[sr][sc] = null
							_fell[r * C + c] = true
							moved = true
							break
	return spawned

## a cell gets new stones when nothing can fall into it: the cell above and both upper diagonals are walled off
## (rock, gas, a geode, the find, a timber-locked stone or the edge). A lone rock is flowed around;
## a whole wall of them has stones seeping in underneath, so no part of the board starves.
func _is_spawn(r: int, c: int) -> bool:
	if r == 0: return true
	return _walled(r - 1, c) and _walled(r - 1, c - 1) and _walled(r - 1, c + 1)

func _walled(r: int, c: int) -> bool:
	return c < 0 or c >= C or not open(r, c) or LOCK[r][c]

## nuggets that reached the bottom of their column are collected; returns [{id, r, c}]
func collect_nuggets() -> Array:
	var out := []
	for c in C:
		for r in R:
			var g: Gem = G[r][c]
			if g == null or g.item != "nug": continue
			# it has come as far down as it can: the bottom of the board below it, or an opened geode's shell
			var below := r + 1
			while below < R and not playable(below, c): below += 1
			var shell: bool = below < R and GEOC[below][c] >= 0 and geos[GEOC[below][c]].done
			if below < R and not shell: continue
			G[r][c] = null
			fx = []
			_goal_hit("nug", -1, r, c, 0.0)
			out.append({id = g.id, r = r, c = c, goal_fx = fx.duplicate()})
	fx = []
	return out

## reshuffle loose stones until there is a move and nothing is pre-matched
func shuffle() -> void:
	var cells := []
	var gems := []
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.sp == "" and g.item == "" and not LOCK[r][c] and not TIDE[r][c]:
				cells.append(Vector2i(r, c))
				gems.append(g)
	for tries in 60:
		for i in range(gems.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = gems[i]; gems[i] = gems[j]; gems[j] = tmp
		for i in cells.size():
			G[cells[i].x][cells[i].y] = gems[i]
		if find_groups().is_empty() and has_moves():
			break

## swap two neighbours; returns null if the swap isn't allowed, otherwise
## {special: bool, events, swap_cells} — for a plain swap with no match, events is empty and the swap is undone
func swap(r1: int, c1: int, r2: int, c2: int) -> Variant:
	if not open(r1, c1) or not open(r2, c2): return null
	var a: Gem = G[r1][c1]
	var b: Gem = G[r2][c2]
	if a == null or b == null or LOCK[r1][c1] or LOCK[r2][c2]: return null
	G[r1][c1] = b
	G[r2][c2] = a
	var cells := [Vector2i(r1, c1), Vector2i(r2, c2)]
	if a.sp != "" or b.sp != "":
		if a.sp != "" and b.sp != "":
			return {special = true, swap_cells = [], events = [{t = 0.0, fn = _start_combo.bind(a, b, r1, c1, r2, c2)}]}
		var spg := a if a.sp != "" else b
		var other := b if a.sp != "" else a
		var sr := r2 if a.sp != "" else r1
		var sc := c2 if a.sp != "" else c1
		if spg.sp == "orb" and other.t >= 0:
			return {special = true, swap_cells = [], events = [{t = 0.0, fn = _start_orb.bind(spg, sr, sc, other.t)}]}
		return {special = true, swap_cells = cells, events = [{t = 0.0, r = sr, c = sc, kind = "fx"}]}
	if find_groups().is_empty():
		G[r1][c1] = a
		G[r2][c2] = b
		return {special = false, swap_cells = cells, events = [], undone = true}
	return {special = false, swap_cells = cells, events = []}

func use_move() -> void:
	# (the hunt has no count of moves: the rising water is its clock; never below 0 — the count showed -1, 7.12)
	if gulp.is_empty(): moves = maxi(0, moves - 1)
	dead_cells = []
	_gulp_fx = {}
	gas_hit = false
	_anvil_hit = false

## gas creeps onto a neighbouring stone if nobody touched it this turn; returns the cell or (-1,-1)
func gas_spread() -> Vector2i:
	# Shubin's seam: the gas is his breath, only his acts bring it (sigh, drift, cough) - it doesn't creep on its own
	if scale_on():
		gas_hit = false
		return Vector2i(-1, -1)
	if gas_hit:
		gas_hit = false
		return Vector2i(-1, -1)
	if vent and rng.randf() < 0.5:
		return Vector2i(-1, -1)
	var cand := []
	for r in R:
		for c in C:
			if not GAS[r][c]: continue
			for d in DIRS4:
				var rr: int = r + d.x
				var cc: int = c + d.y
				if not playable(rr, cc): continue
				var g: Gem = G[rr][cc]
				if g and g.t >= 0 and g.sp == "" and g.item == "" and not LOCK[rr][cc] and BELT[rr][cc] < 0:
					cand.append(Vector2i(rr, cc))
	if cand.is_empty():
		return Vector2i(-1, -1)
	var p: Vector2i = cand[rng.randi_range(0, cand.size() - 1)]
	G[p.x][p.y] = null
	GAS[p.x][p.y] = 1
	var gi := goal_index("gas")
	if gi >= 0: goals[gi].left += 1
	if scale_on(): scale_goal()
	return p

## the conveyors run a slot after every move: each basket rides on, the last one round to the first slot.
## Returns {turned: [belt indexes]}
func belt_turn() -> Dictionary:
	var out := {turned = []}
	for bi in belts.size():
		var b: Dictionary = belts[bi]
		if b.done or (b.hp as Array).size() < 2: continue
		var hp: Array = b.hp
		hp.push_front(hp.pop_back())
		out.turned.append(bi)
	return out

## the basket riding in the slot at (r, c): 0 none, 1 open, 2 under a tarp
func belt_hp(r: int, c: int) -> int:
	if not playable(r, c) or BELT[r][c] < 0: return 0
	var b: Dictionary = belts[BELT[r][c]]
	var i: int = (b.cells as Array).find(Vector2i(r, c))
	return int(b.hp[i]) if i >= 0 else 0

## baskets still to break on all the conveyors
func belt_left() -> int:
	var n := 0
	for b: Dictionary in belts:
		for h in b.hp:
			if int(h) > 0: n += 1
	return n

## a knock on a conveyor's slot: the tarp off its basket, or the basket broken; the last one breaks the conveyor
func _belt_hit(bi: int, r: int, c: int, t: float) -> void:
	var b: Dictionary = belts[bi]
	var i: int = (b.cells as Array).find(Vector2i(r, c))
	if i < 0 or int(b.hp[i]) <= 0: return
	b.hp[i] = int(b.hp[i]) - 1
	_fx(t, "belt_hit", {bi = bi, slot = i, hp = b.hp[i], r = r, c = c})
	if int(b.hp[i]) > 0: return
	_goal_hit("belt", -1, r, c, t + 240.0)
	for h in b.hp:
		if int(h) > 0: return
	b.done = true
	for q: Vector2i in b.cells: BELT[q.x][q.y] = -1
	_fx(t + 120.0, "belt_gone", {bi = bi})

## the nodules grow a layer every NOD_EVERY moves; a full one overgrows instead: malachite crusts the stones round it
## and it starts again from its core. Returns what changed: [{r, c, from, stage, crust: [cells]}]
func nodule_grow() -> Array:
	var out := []
	for r in R:
		for c in C:
			if not NOD[r][c]: continue
			NOD_T[r][c] -= 1
			if NOD_T[r][c] > 0: continue
			NOD_T[r][c] = NOD_EVERY
			var e := {r = r, c = c, from = NOD[r][c], crust = []}
			if NOD[r][c] < 3:
				NOD[r][c] += 1
			else:
				var cand := []
				for d in DIRS4:
					var rr: int = r + d.x
					var cc: int = c + d.y
					if not playable(rr, cc): continue
					var g: Gem = G[rr][cc]
					if g and g.t >= 0 and g.sp == "" and g.item == "" and not LOCK[rr][cc]:
						cand.append(Vector2i(rr, cc))
				for i in mini(NOD_SPREAD, cand.size()):
					var p: Vector2i = cand.pop_at(rng.randi_range(0, cand.size() - 1))
					LOCK[p.x][p.y] = 2
					e.crust.append(p)
				NOD[r][c] = 1
			e.stage = NOD[r][c]
			out.append(e)
	return out

## leftover moves turn into dynamite across the board: returns the cells that got it
func finale_picks() -> Array:
	var k := mini(moves, 15)
	var cand := []
	for r in R:
		for c in C:
			var g: Gem = G[r][c]
			if g and g.t >= 0 and g.sp == "" and not LOCK[r][c]:
				cand.append(Vector2i(r, c))
	var picks := []
	for i in k:
		if cand.is_empty(): break
		var p: Vector2i = cand.pop_at(rng.randi_range(0, cand.size() - 1))
		var g: Gem = G[p.x][p.y]
		g.sp = "rh" if rng.randf() < 0.5 else "rv"
		g.t = -1
		moves -= 1
		coins_won += 5
		picks.append(p)
	return picks

func booster_events(id: String, r: int, c: int) -> Array:
	if id == "pick":
		return [{t = 0.0, r = r, c = c, kind = "pick", lit = true}]
	return [{t = 0.0, fn = _bore_at.bind(id, r, c)}]

## the drill boosters: the drill comes in from the board's edge (left, or the top) and bores through the whole
## row or column, one cell after another as its tip reaches it
func _bore_at(t: float, id: String, r: int, c: int) -> void:
	_fx(t, "bore", {sp = id, r = r, c = c})
	var n := C if id == "bore_h" else R
	for k in n:
		if id == "bore_h": _push(r, k, t + BORE_IN + k * BORE_STEP, "fx", true)
		else: _push(k, c, t + BORE_IN + k * BORE_STEP, "fx", true)

const BORE_IN := 340.0     # ms until the tip reaches the first cell (the drill comes up to the rim and revs first)
const BORE_STEP := 55.0    # ms a cell

## the find as it comes out of the rock: its condition by how much was chipped off, and its price with it
## (22.11) the first stone a newcomer gets himself is still to come: the picked one (Stones.PICKED.first_own) — till it
## is noted (Save.note_find), and never once the Scholar has come for another (a game from before it)
static func first_own_due() -> bool:
	return not Coach.off and not Save.told("first_own") and not Save.told("s_sister_meet")

func extracted_stone(diadem := false) -> Dictionary:
	var s: Dictionary = find.stone.duplicate(true)
	Stones.dug(s, int(find.integ), 1.1 if diadem else 1.0)
	return s
