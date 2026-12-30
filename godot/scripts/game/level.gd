class_name Level
extends Control
## One level: the gallery backdrop, the board, its effects and the HUD.
## Runs the turn loop (blast → pops → gravity → cascades) by asking BoardModel for the rules
## and BoardView / FxLayer for the show.

signal finished(result: Dictionary)   # {won, n, stone, bonus, coins}

var model := BoardModel.new()
var bg: TextureRect
var bg_layer: CanvasLayer
var holder: Control
var shaker: Node2D
var board: BoardView
var fx: FxLayer
var hud: CanvasLayer
var goal_boxes := []      # {root, label, shown}
var moves_label: Label
var moves_token: PanelContainer
var title_label: Label
var hint_label: Label
var booster_bar: HBoxContainer
var overlay: Control
var busy := true
## a move made while the last one still cascades (Royal Match's way): its events and swap wait for the cascade's next
## step, its turn's end (gas, nodules) is played once more when the cascade is done
var _resolving := false
var _queued_ev: Array = []
var _queued_sw: Array = []
var _extra_moves := 0
var _swipes_in_flight := 0
## (15.11) a move made while the step's blast plays goes off at once, as in Royal Match (it waited for the next step:
## the swapped stones stood a second in their match): _phase "blast" — the step waits out its hits, the stones are
## not yet removed; such a move's blast joins this step (_side_blast): its specials, and the step waits for it too
var _phase := ""
var _side_created: Array = []
var _side_until := 0
var _queued_at := 0     # when a move waited for the next step (the journal says how long)
var booster := ""
var idle := 0.0
var _hinted := false
var _flights := 0
const COUNTER_GAIN_DB := -3.5
var _counter_timers: Dictionary = {}
var aw_boost := false    # a booster was used on this board (Awards: Bare Hands)
var _kegs := 0           # kegs gone off in this move (Awards: Powder Party)
# the achievements' watch over a board (Awards): a move in the lower half, a special or a combo in this move, the dark
# left when the move began, matches the belts made, the Kraken's eye hits since it last swam
var _low := false
## (26.11) the fluorescent stones' secret ways (Stones.code_of, CardFluor): the board's first swipes against the ways of
## the kept stones found at this depth; one played whole and a rare geode joins the goals — the player's when the board
## is won (then the stone's secret is spent)
const CODE_LUCK := 5.0
var _codes = null          # [{id, code}] still matching; null: not looked up yet
var _code_i := 0
var _code_won := -1        # the stone whose way was played
var _sp_move := false
var _combo_move := false
## Avalanche: this long a cascade of one move, the finale apart (tests/cascade_odds.tscn: share of levels per bar)
const AVALANCHE := 10
var _dark0 := -1
var _belt_n := 0
var eye_hits := 0
var ore_chips := {}     # kind -> {root, count, vein}: what this level has mined so far, and the depth's vein
var ore_shown := {iron = 0, ore = 0}
var rich := false        # a rich vein this time: twice the ore stones
var _moves_cap: Label
var _timed := false          # a level against the clock (BoardModel.timed): the token counts seconds down
var _tick_s := -1            # (the last whole second shown: the last ten throb)
var hunt_lv := -1            # a level of the plesiosaur hunt (LevelGen.HUNT): no ore, no depth's progress
var gulp_view: GulpView    # the plesiosaur's hunt (GULP): his neck round the board, the swallowed find a lump in it
var maiden: MaidenView     # the Fire Maiden's chase (MAIDEN, docs/fire-maiden.md): she dances on the board
var _mclear: Array = []      # cells cleared in this move: one beside her catches her
var prologue := false    # the very first board: the newcomer digs out of a cave-in towards a lantern (PROLOGUE)
var _light: TextureRect  # the prologue's lantern light from above, nearer as the rubble goes
var _rubble := 1         # how much rubble the prologue started with
var _lamp: KitLantern    # his lantern, hanging into the shaft over the rubble
var coach: Coach                # the tutorial's show on the board, over everything
var goals_line: Control         # the goals plate and the moves token: what the goals tip points at
var _coach_move: Array = []     # the one swap the tutorial lets through, while it shows it
var _coach_cell := Vector2i(-1, -1)   # the one special it lets the player set off
var _coach_tip := ""
var find_studio: SpecStudio     # the sealed specimen, turning slowly inside its block
var find_spec: Node3D

## backgrounds of the board: three of each mine, in the style of its surface picture (art/level_bg/gen_mine.sh, GPT)
const BG_N := 3
static var last_bg := -1

static func bg_path(area: int, i: int) -> String:
	var a := clampi(area, 0, Data.AREAS.size() - 1)
	while a > 0 and not ResourceLoader.exists("res://assets/ui/level_bg/%d_%d.png" % [a, i + 1]): a -= 1
	return "res://assets/ui/level_bg/%d_%d.png" % [a, i + 1]

## a different background of this mine from the last level; `-- bg=N` (0..2) picks one for a shot
static func _pick_bg() -> String:
	var area := Save.area()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("bg="): return bg_path(area, clampi(int(a.get_slice("=", 1)), 0, BG_N - 1))
	if last_bg < 0:
		last_bg = randi() % BG_N
	else:
		last_bg = (last_bg + 1 + randi() % (BG_N - 1)) % BG_N
	return bg_path(area, last_bg)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_to_group("level")   # (Chrome.settings finds the level under its window: restyle_board)
	bg_layer = CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	# behind the board: one of the mine's backgrounds at random (a boss fight puts its own in LevelBoss.mount)
	bg = TextureRect.new()
	bg.texture = load(_pick_bg())
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_layer.add_child(bg)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(holder)
	shaker = Node2D.new()
	holder.add_child(shaker)
	board = BoardView.new()
	shaker.add_child(board)
	fx = FxLayer.new()
	fx.board = board
	shaker.add_child(fx)
	board.swiped.connect(_on_swipe)
	board.tapped.connect(_on_tap)
	hud = CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	_build_hud()
	var coach_layer := CanvasLayer.new()
	coach_layer.layer = 3
	add_child(coach_layer)
	coach = Coach.new()
	coach_layer.add_child(coach)

# ---------------------------------------------------------------- start

## level: a generated def (LevelGen), or empty for the hand-made level n
func start(n: int, pre: Array = [], dl: int = 0, level: Dictionary = {}) -> void:
	var eq: Dictionary = Save.d.eq
	model = BoardModel.new()
	model.rng.randomize()
	prologue = bool(level.get("prologue", false))
	# the cave-in has its own picture: the bottom of a collapsed shaft
	if prologue and ResourceLoader.exists(PROLOGUE_BG): bg.texture = load(PROLOGUE_BG)
	var chase := bool(level.get("maiden", false))
	if chase and ResourceLoader.exists(MAIDEN_BG): bg.texture = load(MAIDEN_BG)
	var hunt := bool(level.get("gulp", false))
	if hunt and ResourceLoader.exists(GULP_BG): bg.texture = load(GULP_BG)
	hunt_lv = int(level.get("hunt_lv", -1))
	model.setup(n, pre, dl, eq, Save.area(), not prologue and not chase and not hunt and hunt_lv < 0, level)
	BoardSprites.kelp_look = model.kelp_on()
	# (test key: the cove's ink washed off every other cell, leaving lone inked cells - how the ink looks once specials
	# have been at it)
	if OS.get_cmdline_user_args().has("ink_holes"):
		for r in model.R:
			for c in model.C:
				if model.LOCK[r][c] == 7 and (r + c) % 2 == 0: model.LOCK[r][c] = 0
	_timed = model.timed > 0.0
	rich = bool(level.get("rich", false))
	# the journal (♪ held): what was played and how it ended
	Diag.note("-> level %d, %s, %d m%s, %d moves%s" % [n, String(Data.AREAS[Save.area()].n), Data.depth_m(Save.area(), dl) if dl < Data.depths(Save.area()).size() else 0,
		(", " + model.beat) if String(model.beat) not in ["", "normal"] else "", model.moves, " (boss)" if model.boss_on() else " (prologue)" if prologue else ""])
	finished.connect(func(res: Dictionary) -> void:
		var mined: Dictionary = res.get("mined", {})
		Diag.note("<- level %s, %d moves left, iron +%d, ore +%d, coins +%d%s" % ["won" if res.get("won", false) else "lost", maxi(0, model.moves),
			int(mined.get("iron", 0)), int(mined.get("ore", 0)), int(res.get("coins", 0)), ", a find" if not (res.get("stone", {}) as Dictionary).is_empty() else ""]))
	Save.persist()
	var vp := get_viewport_rect().size
	bg.size = vp
	_layout()
	board.rebuild(model)
	_mount_find()
	_render_hud()
	if model.boss_on(): LevelBoss.mount(self)
	if not model.maiden.is_empty():
		maiden = MaidenView.new()
		board.add_child(maiden)
		maiden.setup(board, Vector2i(int(model.maiden.r), int(model.maiden.c)))
		maiden.marks = model.maiden.marks
	if not model.gulp.is_empty():
		gulp_view = GulpView.new()
		# (beside the board, over it: the board cuts off what is drawn past its frame)
		board.get_parent().add_child(gulp_view)
		gulp_view.glow = level.get("glow", gulp_view.glow)
		gulp_view.setup(board, model)
		gulp_view.position = board.position
		# (the first board's pebbles are in the model already: its stones there were never built)
	busy = true
	booster = ""
	hint_label.text = ""
	if not prologue and not model.boss_on(): _banner()
	await board.drop_in()
	if model.boss_on(): LevelBoss.start(self)
	if prologue:
		_light_up()
		# someone up there, unseen: only a voice and his lantern
		# the one lantern, lifted over the scene's dark while he speaks (a second one of the scene's swung out of step)
		var over := CanvasLayer.new()
		over.layer = 26
		add_child(over)
		var at := _lamp.get_global_transform_with_canvas()
		_lamp.reparent(over, false)
		_lamp.position = at.origin
		_lamp.scale = at.get_scale()
		await StoryScene.play(self, "prologue_voice").finished
		_lamp.reparent(holder, false)
		_lamp.scale = Vector2.ONE
		_lamp.position = holder.get_global_transform_with_canvas().affine_inverse() * at.origin
		over.queue_free()
	busy = false
	idle = 0.0
	_coach_next()

## what this board is about, in a few words: its biggest work first ([title, the task])
func _board_theme() -> Array:
	return board_theme(model)

## (static: Jump reads it for the boards a simulated career played — their banners count as seen)
static func board_theme(model: BoardModel) -> Array:
	var has := func(k: String) -> bool: return model.goal_index(k) >= 0
	if has.call("gulp"): return ["The Plesiosaur", "Knock your find back up his neck: match beside its light"]
	if has.call("maiden"): return ["The Fire Maiden", "Catch her: break the stone she dances on"]
	if has.call("dark"): return ["The Dark Gallery", "Carry the light down: match next to it"]
	if has.call("cart"): return ["Ore Carts" if model.carts.size() > 1 else "The Ore Cart", "Match stones of its colour right beside it"]
	var bucket := false
	var kegs := false
	for r in model.R:
		for c in model.C:
			if model.BUCKET[r][c]: bucket = true
			if model.KEG[r][c]: kegs = true
	if bucket: return ["The Ore Bucket", "Knock nuggets out of it and bring them down"]
	if has.call("keg"): return ["Powder Kegs", "Set every keg off"]
	if has.call("tube"): return ["Billets", "Only specials melt them"]
	if has.call("pot"): return ["Crucibles", "Two matches beside one break it - mind the metal"]
	if has.call("metal"): return ["Molten Metal", "Match beside it to crack it off"]
	if has.call("tentacle"): return ["Tentacles", "Hit one to cut it off"]
	if not model.tide.is_empty(): return ["The Tide", "Every few moves the sea floods the bottom rows"]
	if has.call("ink"): return ["Ink", "Only specials wash it off"]
	if not model.belts.is_empty(): return ["The Conveyor", "Break every basket it carries"]
	if kegs: return ["Blasting Day", "Kegs blow the rock round them"]
	if has.call("nug"): return ["Gold Run", "Bring the nuggets down"]
	if has.call("geo"): return ["The Geode", "Crack it open"]
	if has.call("gas"): return ["Firedamp", "Gas creeps every move: keep it down"]
	if has.call("lock"): return ["Timbered Stones", "Knock the timber loose"]
	if has.call("crust") and model.kelp_on(): return ["Kelp", "It grips the stones and spreads: tear it off with a match beside it"]
	if has.call("crust"): return ["Malachite", "Crack the crust off"]
	if has.call("ice"): return ["Frozen Seam", "Break the ice"]
	if has.call("mud"): return ["Mudflats", "Wash the mud off"]
	if has.call("rock"): return ["Rubble", "Clear the rock"]
	return ["", ""]

## a hard level's mark (the banner's line, the title)
const HARD_COL := Color("#e0584a")
## coins a win brings on a hard level and a super hard one (LevelGen.BEAT)
const HARD_PAY := {"hard": 1.5, "super": 2.0}

## the board's name and task across it as it starts, on a slate band, then gone
func _banner() -> void:
	var th := _board_theme()
	# (a board's name and task the first time only: shown on every level with mud or the belt it explained, again and
	# again, what the player knew. A hard level still says so, with its board's name)
	var seen := String(th[0]) != "" and Save.told("ban:" + String(th[0]))
	if String(th[0]) != "" and not seen and not Coach.off: Save.tell("ban:" + String(th[0]))
	var hard_line := "Super hard level" if model.beat == "super" else "Hard level" if model.hard else ""
	if seen and hard_line == "": return
	if String(th[0]) == "" and hard_line == "": return
	var vp := get_viewport_rect().size
	var band := PanelContainer.new()
	var st := Kit.box("card", 0.0)
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	band.add_theme_stylebox_override("panel", st)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	if hard_line != "":
		var hl := Kit.label(UI.sentence(hard_line), 15, UI.display, HARD_COL)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hl)
	var t := Kit.label(String(th[0]), 26, UI.display, Kit.AMBER)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	if not seen:
		var s := Kit.label(String(th[1]), 14, UI.body_bold, Kit.CREAM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
	band.add_child(v)
	hud.add_child(band)
	band.size = Vector2(vp.x - 40, 0)
	band.reset_size()
	band.size.x = vp.x - 40
	var y := holder.position.y + holder.size.y * 0.42 - band.size.y * 0.5
	band.position = Vector2(-vp.x, y)
	var tw := create_tween()
	tw.tween_property(band, "position:x", 20.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.0)
	tw.tween_property(band, "position:x", vp.x + 20.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(band.queue_free)

## one studio for the sealed find, kept for the whole session and moved from level to level: a fresh
## viewport, world and render targets every level were part of the hitch on entering one. Same
## anti-aliasing as the start-up shader warm-up, so its shaders are already compiled for it.
static var _find_pool: SpecStudio

## the game is closing: free the pooled studio's viewport while the renderer is still up. Left to itself it sits outside
## the tree after the last level and is freed with the script, after the rendering server is gone - a crash on quit.
static func release_pool() -> void:
	if _find_pool and is_instance_valid(_find_pool.vp):
		_find_pool.vp.free()
	_find_pool = null

func _exit_tree() -> void:
	Spec.warm_pause = false
	Spec.warm_rest(6.0)   # (the mine screen plays the level's end first: the ore's flight, the crew, a build)
	# hand the pooled studio back alive: it outlives this level
	if find_studio and find_studio.vp.get_parent() == self:
		find_studio.clear()
		remove_child(find_studio.vp)

func _mount_find() -> void:
	if find_studio:
		find_studio.clear()
		find_spec = null
	board.find_tex = null
	if model.find.is_empty():
		return
	if not _find_pool:
		_find_pool = SpecStudio.make(200, Viewport.MSAA_4X).lite()
	find_studio = _find_pool
	find_studio.clear()
	# the sealed find turns slowly: 30 renders a second are plenty (see _process)
	find_studio.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if find_studio.vp.get_parent():
		find_studio.vp.get_parent().remove_child(find_studio.vp)
	add_child(find_studio.vp)
	board.find_tex = find_studio.vp.get_texture()
	var st := find_studio
	var p: Node3D = await st.show_async(Spec.of_stone(model.find.stone), true)
	if st != find_studio or p == null:
		return
	find_spec = p
	find_spec.rotation = Vector3(0.12, 0.6, 0)

func _layout() -> void:
	if model.boss_on():
		LevelBoss.layout(self)
		return
	var vp := get_viewport_rect().size
	var top := 162.0 + UI.safe_top()
	var bottom := 118.0 + UI.safe_bottom()
	board.layout(Vector2(vp.x - 12, vp.y - top - bottom), model.R, model.C)
	holder.position = Vector2((vp.x - board.size.x) / 2, top + (vp.y - top - bottom - board.size.y) / 2)
	holder.size = board.size

# ---------------------------------------------------------------- HUD

func _build_hud() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 12)
	margin.add_theme_constant_override("margin_top", 8 + int(UI.safe_top()))
	hud.add_child(margin)
	margin.add_child(root)
	# top line: close and the level title
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var close := Kit.icon_button("close", 44)
	close.pressed.connect(_on_quit)
	top.add_child(close)
	top.add_theme_constant_override("separation", 10)
	var title_pill := PanelContainer.new()
	title_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# the drawn kit's title plate: dark iron with a brass rim and a rivet at each end
	var tp := Kit.box("title", 0.0)
	tp.content_margin_left = 22
	tp.content_margin_right = 22
	tp.content_margin_top = 8
	tp.content_margin_bottom = 9
	title_pill.add_theme_stylebox_override("panel", tp)
	title_label = Kit.label("Level", 15, UI.display, Kit.CREAM)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.custom_minimum_size = Vector2(60, 0)
	title_pill.add_child(title_label)
	top.add_child(title_pill)
	# the settings (sound, vibration, tips): where the board's look panel used to open
	var gear := Kit.icon_button("gear", 44)
	gear.pressed.connect(func():
		if busy or model.over or overlay.visible or Ov.is_open(): return
		Chrome.settings())
	top.add_child(gear)
	root.add_child(top)
	# goals and the moves token
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var goals_panel := PanelContainer.new()
	goals_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goals_panel.custom_minimum_size = Vector2(60, 78)
	var gp := Kit.box("card", 0.0)
	gp.content_margin_left = 12
	gp.content_margin_right = 12
	gp.content_margin_top = 9
	gp.content_margin_bottom = 9
	goals_panel.add_theme_stylebox_override("panel", gp)
	var plate := VBoxContainer.new()
	plate.add_theme_constant_override("separation", 4)
	goals_panel.add_child(plate)
	# the goals share the plate in even cells, each centred in its own
	var goals_row := HBoxContainer.new()
	goals_row.name = "Goals"
	goals_row.add_theme_constant_override("separation", 0)
	plate.add_child(goals_row)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.1)
	rule.custom_minimum_size = Vector2(0, 1)
	var rule_wrap := MarginContainer.new()
	for side in ["left", "right"]: rule_wrap.add_theme_constant_override("margin_" + side, 10)
	rule_wrap.add_child(rule)
	rule_wrap.name = "OreRule"
	plate.add_child(rule_wrap)
	# under them, the ore mined so far, each with what is left in the depth's vein in small grey
	var ores := HBoxContainer.new()
	ores.name = "Ores"
	ores.add_theme_constant_override("separation", 0)
	for kind in ["iron", "ore"]:
		var cell := CenterContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		var k: String = kind
		var ic := Kit.res_icon(k, 20)
		h.add_child(ic)
		var count := UI.label("0", 15, UI.figure)
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(count)
		var vein := UI.label("", 11, UI.body_bold, UI.MUTED)
		vein.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(vein)
		cell.add_child(h)
		ores.add_child(cell)
		ore_chips[kind] = {root = h, icon = ic, count = count, vein = vein}
	plate.add_child(ores)
	line.add_child(goals_panel)
	goals_line = line
	# (a tip on it: a hole of each part's own shape — Coach)
	goals_panel.set_meta("coach_r", 7.0)
	moves_token = PanelContainer.new()
	moves_token.custom_minimum_size = Vector2(80, 80)
	moves_token.set_meta("coach_circle", true)
	goals_line.set_meta("coach_parts", [goals_panel, moves_token])
	moves_token.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# the drawn kit's token: a slate disc in a riveted brass ring, the count in its exact middle
	var ring := Kit.tex("ring")
	moves_token.draw.connect(func():
		var d := minf(moves_token.size.x, moves_token.size.y)
		var c := moves_token.size / 2
		moves_token.draw_circle(c + Vector2(2, 4), d / 2, Color(0, 0, 0, 0.3), true, -1.0, true)
		moves_token.draw_texture_rect(ring, Rect2(c - Vector2(d, d) / 2, Vector2(d, d)), false))
	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", -4)
	var small := Kit.label("Moves", 9, UI.body_bold, Kit.DIM)
	_moves_cap = small
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(small)
	moves_label = Kit.label("0", 28, UI.figure, Kit.AMBER)
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(moves_label)
	moves_token.add_child(mv)
	moves_token.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(moves_token)
	root.add_child(line)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	# (light letters on a dark outline: dark ink was lost on every mine's background — the sea, the rocks under the board)
	hint_label = UI.label("", 14, UI.body_bold, Kit.CREAM)
	UI.over_picture(hint_label)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint_label)
	# booster bar at the bottom, like the game's tab bar
	var bar := PanelContainer.new()
	var bs := StyleBoxEmpty.new()
	bs.content_margin_top = 6
	bs.content_margin_bottom = maxf(18.0, UI.safe_bottom() + 4.0)
	bar.add_theme_stylebox_override("panel", bs)
	booster_bar = HBoxContainer.new()
	booster_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	booster_bar.add_theme_constant_override("separation", 18)
	bar.add_child(booster_bar)
	var bar_wrap := MarginContainer.new()
	bar_wrap.add_theme_constant_override("margin_left", -12)
	bar_wrap.add_theme_constant_override("margin_right", -12)
	bar_wrap.add_child(bar)
	root.add_child(bar_wrap)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	hud.add_child(overlay)

func _render_hud() -> void:
	title_label.text = "Level %d · %d m%s" % [model.n, Data.depth_m(Save.area(), model.depth), " · rich vein" if rich else " · super hard" if model.beat == "super" else " · hard" if model.hard else ""]
	if prologue: title_label.text = "Cave-in"
	if not model.maiden.is_empty(): title_label.text = "The Fire Maiden"
	if not model.gulp.is_empty(): title_label.text = "The Plesiosaur"
	if hunt_lv >= 0: title_label.text = "The Hunt · %d of %d" % [hunt_lv + 1, HuntRibbon.FIGHTS]
	if model.boss_on():
		title_label.text = "%s · %d m" % [model.boss.B.n, int(model.boss.B.m)]
	# no ore is mined at the boss
	for nm in ["Ores", "OreRule"]:
		(hud.find_child(nm, true, false) as Control).visible = not model.boss_on() and model.gulp.is_empty() and hunt_lv < 0
	var row: HBoxContainer = hud.find_child("Goals", true, false)
	for ch in row.get_children(): ch.queue_free()
	goal_boxes.clear()
	if not model.find.is_empty(): BoardSprites.find_shape = "%dx%d" % [int(model.find.get("w", 2)), int(model.find.get("h", 2))]
	for i in model.goals.size():
		var g: Dictionary = model.goals[i]
		if String(g.k) == "gulp":
			# the hunt: no count on the plate - a scale from his belly to his mouth, the find's light on it
			var bar := GulpView.Bar.new()
			bar.model = model
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.custom_minimum_size = Vector2(0, 52)
			row.add_child(bar)
			var dummy := Label.new()
			dummy.visible = false
			bar.add_child(dummy)
			goal_boxes.append({root = bar, icon = bar, label = dummy, shown = 0})
			continue
		# a cell of the plate: the icon over its count
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", -2)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var glow := Color("#c8b0ff")   # (27.11: not the find's rarity — it is told when the find is out)
		var k: String = g.k
		var colour: int = rock_mix() if k == "rock" else g.t
		var isz := 32 if model.goals.size() <= 3 else 28
		var gic := gas_icon(isz) if k == "gas" and BoardSprites.gem_style != "" else ink_icon(isz) if k == "ink" else UI.icon(isz, func(ci):
			GemArt.begin(ci, Transform2D.IDENTITY)
			GemArt.goal_icon(ci, k, colour, isz, glow)
			GemArt.end(ci))
		# textures in the interface go through the stones' own shader: on iPhone the stock one draws nothing after the
		# shader bake, and takes the plates and text drawn next to it down with it
		if gic.material == null: gic.material = BoardSprites.plain_material()
		gic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(gic)
		var l := UI.label("", 13 if k == "find" else 15, UI.figure)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		row.add_child(box)
		goal_boxes.append({root = box, icon = gic, label = l, shown = g.left})
		_render_goal(i)
	_render_moves()
	_render_boosters()
	ore_shown = {iron = 0, ore = 0}
	_render_ore()

## the ore chips: mined so far, and the vein as it will stand if the level is won
func _render_ore() -> void:
	for i in 2:
		var kind: String = ["iron", "ore"][i]
		var ch: Dictionary = ore_chips[kind]
		var left := vein_after(model.depth, i, int(ore_shown[kind]))
		var stock := vein_stock(model.depth, i)
		var poor := left <= BoardModel.vein_floor(stock)
		ch.count.text = str(ore_shown[kind])
		# the chase: only her gold counts, no veins
		if not model.maiden.is_empty():
			(ch.root as Control).visible = kind == "ore"
			ch.vein.text = ""
			continue
		ch.vein.text = str(left) if not poor else "out"
		ch.vein.add_theme_color_override("font_color", Color("#e0904a") if poor else UI.MUTED)

## "Veins: iron 48/51 · gold 51/51" for a depth of the current mine
static func vein_text_for(a: int, dl: int) -> String:
	var parts := []
	for i in 2:
		var stock := vein_stock(dl, i)
		var left := vein_after(dl, i, 0)
		var nm: String = "iron" if i == 0 else String(Data.ore(a).n).to_lower()
		parts.append("%s %s" % [nm, "worked out" if left <= BoardModel.vein_floor(stock) else "%d/%d" % [left, stock]])
	return "Veins at %d m: " % Data.depth_m(a, dl) + " · ".join(parts)

## the depth's stock of one ore: 0 iron, 1 the mine's own
static func vein_stock(dl: int, i: int) -> int:
	var D: Dictionary = Data.depth(Save.area(), dl)
	return int(D.fe) if i == 0 else int(D.au)

## what is left in a vein once `taken` more is mined from it; its last tenth never goes
static func vein_after(dl: int, i: int, taken: int) -> int:
	var stock := vein_stock(dl, i)
	var left: int = int(Save.d.vein[dl][i]) if dl < Save.d.vein.size() else stock
	var fl := BoardModel.vein_floor(stock)
	return left if left <= fl else maxi(fl, left - taken)

## the find's condition in the header: Pristine, Fine, Chipped, Damaged
const COND_COL := [Color("#9fe08a"), Color("#efe2c4"), Color("#f0a85a"), Color("#e8604c")]

func _render_goal(i: int) -> void:
	var gb: Dictionary = goal_boxes[i]
	var g: Dictionary = model.goals[i]
	if g.k == "boss":
		gb.label.text = "%d" % int(g.left)
		gb.label.add_theme_color_override("font_color", Color("#b0242c"))
	elif g.k == "find":
		# not a bare percent: the find's condition by name, the way its card will call it (playtest 31.10, task 2)
		var cond: Array = Stones.condition(int(model.find.integ))
		gb.label.text = str(cond[1])
		_goal_tick(gb.icon, bool(model.find.done), true)
		gb.label.add_theme_color_override("font_color", COND_COL[Stones.CONDITION.find(cond)])
	else:
		gb.label.text = str(gb.shown) if gb.shown > 0 else ""
		_goal_tick(gb.label, gb.shown <= 0)
		gb.label.add_theme_color_override("font_color", UI.GOOD if gb.shown <= 0 else UI.INK)

## the kit's tick of a met goal: in place of its number, or at the corner of its picture (the find keeps its word)
func _goal_tick(on: Control, met: bool, corner := false) -> void:
	var t: TextureRect = on.get_node_or_null("tick")
	if t: t.visible = met
	if t or not met: return
	t = Kit.icon("check", 18)
	t.name = "tick"
	var mid := Vector2(-3, -7) if corner else Vector2.ZERO
	t.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if corner else Control.PRESET_CENTER)
	t.offset_left = mid.x - 9
	t.offset_right = mid.x + 9
	t.offset_top = mid.y - 9
	t.offset_bottom = mid.y + 9
	on.add_child(t)

## a met goal's ring of light and sparks, in the HUD over its icon
func _goal_burst(box: Control) -> void:
	var at := box.get_global_rect().get_center()
	var n := Node2D.new()
	n.material = FxLayer.add_material()
	n.position = at
	hud.add_child(n)
	var t0 := Time.get_ticks_msec() / 1000.0
	n.draw.connect(func():
		var k := clampf((Time.get_ticks_msec() / 1000.0 - t0) / 0.5, 0.0, 1.0)
		var r := 14.0 + 40.0 * (1.0 - pow(1.0 - k, 3.0))
		n.draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(1.0, 0.85, 0.45, (1.0 - k) * 0.9), 5.0 * (1.0 - k) + 1.0, true)
		GemArt.radial_disc(n, Vector2.ZERO, 30.0, Color(1.0, 0.9, 0.6, (1.0 - k) * 0.6), Color(1.0, 0.8, 0.4, (1.0 - k) * 0.2), Color(1, 0.8, 0.4, 0)))
	var tw := create_tween()
	tw.tween_method(func(_k: float): n.queue_redraw(), 0.0, 1.0, 0.5)
	tw.tween_callback(n.queue_free)

func _render_moves() -> void:
	moves_label.text = str(model.moves)
	if _timed:
		_render_time()
		return
	if not model.gulp.is_empty():
		# no count of moves in the hunt: the rising water is the clock
		moves_token.modulate.a = 0.0
		return
	var low := model.moves <= 5 and not model.over
	moves_label.add_theme_color_override("font_color", Color("#ff5a4a") if low else Kit.AMBER)
	# the last moves: the count throbs as each one goes
	if low and model.moves > 0:
		moves_label.pivot_offset = moves_label.size / 2
		var tw := create_tween()
		tw.tween_property(moves_label, "scale", Vector2(1.35, 1.35), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(moves_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
	if model.boss_on(): LevelBoss.moves(self)

## the clock of a timed level on the moves token: m:ss, red and throbbing for the last ten seconds
func _render_time() -> void:
	var s := ceili(maxf(0.0, model.timed))
	if _moves_cap: _moves_cap.text = "Time"
	moves_label.text = "%d:%02d" % [s / 60, s % 60]
	moves_label.add_theme_font_size_override("font_size", UI.TITLE)
	var low := s <= 10 and not model.over
	moves_label.add_theme_color_override("font_color", Color("#ff5a4a") if low else Kit.AMBER)
	if low and s != _tick_s and s > 0:
		moves_label.pivot_offset = moves_label.size / 2
		var tw := create_tween()
		tw.tween_property(moves_label, "scale", Vector2(1.3, 1.3), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(moves_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_SINE)
		Sfx.play("click")
	_tick_s = s

## the clock runs out: as out of moves, the move under way plays out first (_after_turn checks it)
func _clock(dt: float) -> void:
	if not _timed or model.over or coach.visible or overlay.get_child_count() > 0 or Ov.is_open(): return
	model.timed = maxf(0.0, model.timed - dt)
	_render_time()
	if model.timed <= 0.0 and not busy:
		model.over = true
		_out_of_moves()

func _render_boosters() -> void:
	for ch in booster_bar.get_children(): ch.queue_free()
	# a booster opening for the first time: say so once
	var fresh := []
	for bo in Data.BOOSTS:
		if Data.boost_open(bo) and not String(bo.id) in Save.d.btold:
			Save.d.btold.append(bo.id)
			fresh.append("%s: %s" % [bo.n, String(bo.d).to_lower()])
	if not fresh.is_empty():
		Save.persist()
		_toast("New booster! " + "; ".join(fresh))
	for bo in Data.BOOSTS:
		var id: String = bo.id
		var b := Button.new()
		b.custom_minimum_size = Vector2(64, 64)
		# the drawn kit's tiles (the chosen one lit warm), in the boss fight too
		for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, Kit.box("tile_on" if booster == id else "tile", 0.0))
		var open := Data.boost_open(bo)
		var ic := UI.icon(44, func(ci):
			if id != "pick" or BoardSprites.gem_style != "":
				BoardSprites.draw(ci, BoardSprites.tex(id), Vector2(22, 22), 44)
				return
			GemArt.begin(ci, Transform2D(-0.7, Vector2(22, 22)))
			ci.draw_rect(Rect2(-2, -2, 4, 21), Color("#8a5a2c"))
			ci.draw_polyline(PackedVector2Array([Vector2(-16, -1), Vector2(-8, -9), Vector2(0, -11), Vector2(8, -9), Vector2(16, -1)]), Color("#9aa6b4"), 5, true)
			GemArt.end(ci))
		ic.material = BoardSprites.plain_material()
		ic.position = Vector2(10, 10)
		b.add_child(ic)
		if not open:
			# not yet: the tool in shadow, the depth it opens at under it
			ic.modulate = Color(0.25, 0.24, 0.23, 0.45)
			var at := UI.label("%d m" % Data.depth_m(0, int(bo.at)), 13, UI.body_bold, Color("#ece6dc"))
			UI.over_picture(at)
			at.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			at.custom_minimum_size = Vector2(64, 0)
			at.position = Vector2(0, 22)
			b.add_child(at)
			b.pressed.connect(func(): _toast("%s opens at %d m" % [bo.n, Data.depth_m(0, int(bo.at))]))
			booster_bar.add_child(b)
			continue
		var n: int = Save.d.boost[id]
		var badge := UI.label(str(n) if n else "+", 12, UI.body_bold)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var bstyle := StyleBoxFlat.new()
		bstyle.bg_color = Color("#e23a55") if n else Color("#e3a51e")
		bstyle.set_corner_radius_all(11)
		bstyle.border_color = Color("#ece6dc")
		bstyle.set_border_width_all(2)
		badge.add_theme_stylebox_override("normal", bstyle)
		badge.custom_minimum_size = Vector2(24, 22)
		badge.position = Vector2(46, 46)
		b.add_child(badge)
		b.pressed.connect(func(): _on_booster(bo))
		booster_bar.add_child(b)

## where a goal's counter sits, in the effects layer's coordinates
func _goal_target(gi: int) -> Vector2:
	var ic: Control = goal_boxes[gi].icon
	return fx.get_global_transform().affine_inverse() * ic.get_global_rect().get_center()

## the gas goal: a single pocket of the board's own gas (shaders/gas.gdshader), drifting as on the board
static func gas_icon(S: float) -> Control:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(S, S)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color(0, 0, 0, 1)   # no gas neighbours
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gas.gdshader")
	m.set_shader_parameter("overhang", 0.95)
	m.set_shader_parameter("cell_px", S / 0.95)
	r.material = m
	return r

## the ink goal: one inked cell drawn by the board's own ink (shaders/ink.gdshader), the same blot as on the board
static var _ink_one: ImageTexture
static func ink_icon(S: float) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(S, S)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ink_one == null:
		var img := Image.create(3, 3, false, Image.FORMAT_L8)
		img.set_pixel(1, 1, Color.WHITE)
		_ink_one = ImageTexture.create_from_image(img)
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.color = Color.WHITE
	var cell := S * 0.95          # (the blot reaches a little past its cell: the rect is that cell and its margin)
	r.size = Vector2(cell, cell) * 3.0
	r.position = Vector2(S, S) * 0.5 - r.size * 0.5
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ink.gdshader")
	m.set_shader_parameter("mask", _ink_one)
	m.set_shader_parameter("cells", Vector2(3, 3))
	r.material = m
	holder.add_child(r)
	return holder

## which rock the rock goal shows: 0 sandstone, 1 granite, 2 both
func rock_mix() -> int:
	var sand := false
	var granite := false
	for r in model.R:
		for c in model.C:
			if model.ROCK_MAX[r][c] >= 2: granite = true
			elif model.ROCK_MAX[r][c] == 1: sand = true
	return 2 if sand and granite else 1 if granite else 0

# ---------------------------------------------------------------- input

var _find_since := 0.0
var _light_snd := 0      # the dark's chimes: one at a time, rising while the light runs on
var _light_n := 0

static var _rush_on := OS.get_cmdline_user_args().has("rush")
func _process(dt: float) -> void:
	_clock(dt)
	# no shader warm-up stalls while a level is on screen (Spec._warm) - to its very end: it used to start again
	# the moment the level was won, under the finale's explosions (2-3 frames a second on the phone, 26.11)
	Spec.warm_pause = true
	if _rush_on and model and not model.over: _rush(dt)
	if find_spec:
		find_spec.rotation.y += dt * 0.5
	if _light: _light_tick()
	if find_studio:
		# 30 renders a second by the clock, whatever the screen's refresh rate
		_find_since += dt
		if _find_since >= 1.0 / 30.0 - 0.002 or not find_spec:
			_find_since = 0.0
			find_studio.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if busy or model.over or coach.visible: return
	idle += dt
	if idle > 5.0 and not _hinted:
		_hinted = true
		var mv := model.best_move()
		if not mv.is_empty(): board.hint(mv)

func _on_swipe(r1: int, c1: int, r2: int, c2: int) -> void:
	if model.over: return
	if busy:
		if _resolving: await _swipe_mid(r1, c1, r2, c2)
		return
	_touched()
	if booster != "":
		return
	if _no_moves(): return
	var a: BoardModel.Gem = model.gem_at(r1, c1)
	var b: BoardModel.Gem = model.gem_at(r2, c2)
	if a == null or b == null: return
	if not _coach_allows(r1, c1, r2, c2):
		Sfx.play("bad")
		return
	var a_id := a.id
	var b_id := b.id
	var res = model.swap(r1, c1, r2, c2)
	if res == null:
		Sfx.play("bad")
		return
	if not res.get("undone", false): _coach_done()
	busy = true
	Sfx.play("field_swap" if board.minerals else "swap")
	if res.get("undone", false):
		await board.animate_swap(a_id, b_id, true)
		Sfx.play("bad")
		busy = false
		return
	await board.animate_swap(a_id, b_id)
	_code_step(Vector2i(r2 - r1, c2 - c1))
	_aw_move(r1, r2)
	model.use_move()
	_render_moves()
	await _resolve(res.events, res.swap_cells)
	await _after_turn()

func _on_tap(r: int, c: int) -> void:
	if model.over: return
	if busy:
		if _resolving: _tap_mid(r, c)
		return
	_touched()
	if booster != "":
		await _use_booster(r, c)
		return
	if not _coach_move.is_empty() or (_coach_cell.x >= 0 and Vector2i(r, c) != _coach_cell): return
	var g: BoardModel.Gem = model.gem_at(r, c)
	if g and g.sp != "" and not model.LOCK[r][c] and not model.TIDE[r][c]:
		if _no_moves(): return
		_coach_done()
		busy = true
		_code_step(Vector2i.ZERO)
		_aw_move(r, r)
		_sp_move = true
		model.use_move()
		_render_moves()
		await _resolve([{t = 0.0, r = r, c = c, kind = "fx"}], [])
		await _after_turn()

## (7.12, iPhone: the count went to -1 in a finale — a move was taken with none left, by a path not found; every
## move asks this first, and the log says if it ever comes)
func _no_moves() -> bool:
	if model.moves > 0 or _timed or not model.gulp.is_empty(): return false
	Diag.note("a move with no moves left refused (busy %s, resolving %s)" % [busy, _resolving])
	return true

## a swap while the board is still cascading: only stones at rest that nothing below can move, a match of their own;
## the swap plays first and is checked again before it counts (the cascade went on meanwhile)
func _swipe_mid(r1: int, c1: int, r2: int, c2: int) -> void:
	if booster != "" or coach.visible or not Save.told("swap") or model.moves <= 0: return
	# (nor in the plesiosaur hunt: its knock counts the move's cleared cells, and a second move began a new count)
	if model.boss_on() or not model.belts.is_empty() or not model.tide.is_empty() or not model.gulp.is_empty(): return
	if not _still(r1, c1) or not _still(r2, c2): return
	var a: BoardModel.Gem = model.G[r1][c1]
	var b: BoardModel.Gem = model.G[r2][c2]
	var ok := _mid_swap_ok(r1, c1, r2, c2)
	_touched()
	_swipes_in_flight += 1
	Sfx.play("field_swap" if board.minerals else "swap")
	if not ok:
		await board.animate_swap(a.id, b.id, true)
		Sfx.play("bad")
		_swipes_in_flight -= 1
		return
	await board.animate_swap(a.id, b.id)
	# the cascade went on while they moved: still the same two stones, still a match?
	var res = null
	if model.G[r1][c1] == a and model.G[r2][c2] == b and a.alive() and b.alive() and model.moves > 0 and _mid_swap_ok(r1, c1, r2, c2):
		res = model.swap(r1, c1, r2, c2)
	# each picture to where its stone now is (only these two: the rest may be falling)
	for q: Vector2i in [Vector2i(r1, c1), Vector2i(r2, c2)]:
		var g: BoardModel.Gem = model.G[q.x][q.y]
		var n: GemNode = board.nodes.get(g.id) if g else null
		if n:
			n.position = board.cell_center(q.x, q.y)
			n.z_index = 0
	if res == null:
		_swipes_in_flight -= 1
		return
	_code_step(Vector2i(r2 - r1, c2 - c1))
	_aw_move(r1, r2)
	model.use_move()
	_render_moves()
	_extra_moves += 1
	if _phase == "blast":
		_side_blast(res.events, [] if res.special else res.swap_cells)
		Diag.note("mid-cascade move: at once")
	else:
		_queued_ev.append_array(res.events)
		if not res.special: _queued_sw = res.swap_cells
		_queued_at = Time.get_ticks_msec()
	_swipes_in_flight -= 1

## a special tapped while the board is still cascading (as in Royal Match): one at rest goes off in the next step
func _tap_mid(r: int, c: int) -> void:
	if booster != "" or coach.visible or not _coach_move.is_empty() or not Save.told("swap") or model.moves <= 0: return
	# (nor in the plesiosaur hunt: its knock counts the move's cleared cells, and a second move began a new count)
	if model.boss_on() or not model.belts.is_empty() or not model.tide.is_empty() or not model.gulp.is_empty(): return
	var g: BoardModel.Gem = model.G[r][c] if model.open(r, c) else null
	if g == null or g.sp == "" or not _still(r, c): return
	for e: Dictionary in _queued_ev:
		if e.get("r", -1) == r and e.get("c", -1) == c: return
	_touched()
	model.use_move()
	_render_moves()
	_extra_moves += 1
	if _phase == "blast":
		_side_blast([{t = 0.0, r = r, c = c, kind = "fx"}], [])
		Diag.note("mid-cascade tap: at once")
	else:
		_queued_ev.append({t = 0.0, r = r, c = c, kind = "fx"})
		_queued_at = Time.get_ticks_msec()

## a move's own blast in the middle of a step's (the step is waiting out its hits, nothing is removed or falling yet):
## its match and specials go off now; the step waits for its hits and places its specials with its own
func _side_blast(ev0: Array, sw: Array) -> void:
	var ev: Array = ev0.duplicate()
	if OS.get_cmdline_user_args().has("rush"): print("SIDE blast ", sw)
	var keys := sw.map(func(q: Vector2i) -> int: return q.x * model.C + q.y)
	var mine: Array = model.find_groups().filter(func(g: Dictionary) -> bool:
		for k in g.cells:
			if k in keys: return true
		return false)
	var created := model.groups_to_blast(mine, sw, ev)
	var merges := {}
	for r in model.R:
		for c in model.C:
			var g: BoardModel.Gem = model.G[r][c]
			if g and g.alive() and g.merge.x >= 0: merges[g.id] = g.merge
	model.fx = []
	var before := board.snap()
	var t := model.run_blast(ev)
	board.hold(before, true)
	var duration := _show_blast(merges, created, 1, t)
	_side_created.append_array(created)
	_side_until = maxi(_side_until, Time.get_ticks_msec() + ceili(duration * 1000.0))

## testing (`-- rush`, with `autoplay=N`): while a cascade runs, now and then a move of the stones at rest, as a quick
## player would - to see moves made mid-cascade and the board staying in step
var _rush_at := 0.0
func _rush(dt: float) -> void:
	_rush_at += dt
	if _rush_at < 0.3 or not _resolving: return
	_rush_at = 0.0
	if not Save.told("swap"): Save.tell("swap")   # a test save without the tutorial: mid-cascade moves need the first swap told
	var pairs := []
	for r in model.R:
		for c in model.C:
			var sg: BoardModel.Gem = model.G[r][c]
			if sg and sg.sp != "" and _still(r, c) and randf() < 0.5:
				print("RUSH tap ", [r, c, sg.sp, sg.id], " moves left ", model.moves)
				_tap_mid(r, c)
				return
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0)]:
				var q := Vector2i(r, c) + d
				if q.x < model.R and q.y < model.C and _still(r, c) and _still(q.x, q.y) and _mid_swap_ok(r, c, q.x, q.y):
					pairs.append([r, c, q.x, q.y])
	if pairs.is_empty(): return
	var mv: Array = pairs[randi() % pairs.size()]
	print("RUSH move ", mv, " moves left ", model.moves)
	_swipe_mid(mv[0], mv[1], mv[2], mv[3])

## a stone at rest: alive, not melting into a special, its picture in its cell, nothing empty or dying below it
func _still(r: int, c: int) -> bool:
	if not model.open(r, c) or model.LOCK[r][c]: return false
	var g: BoardModel.Gem = model.G[r][c]
	if g == null or not g.alive() or g.merge.x >= 0 or g.convert_t >= 0.0: return false
	if board.minerals and board.minerals.motion.has(g.id): return false
	var n: GemNode = board.nodes.get(g.id)
	if n == null or n.position.distance_to(board.cell_center(r, c)) > 1.0: return false
	for rr in range(r + 1, model.R):
		if not model.open(rr, c): continue
		var h: BoardModel.Gem = model.G[rr][c]
		if h == null or not h.alive(): return false
	return true

## would swapping these two make a move of its own: a special among them, or a match one of them is in (the board
## has other matches mid-cascade - model.swap alone would take any of those for this move's)
func _mid_swap_ok(r1: int, c1: int, r2: int, c2: int) -> bool:
	var a: BoardModel.Gem = model.G[r1][c1]
	var b: BoardModel.Gem = model.G[r2][c2]
	if a == null or b == null: return false
	if a.sp != "" or b.sp != "": return true
	model.G[r1][c1] = b
	model.G[r2][c2] = a
	var keys := [r1 * model.C + c1, r2 * model.C + c2]
	var hit := false
	for gr in model.find_groups():
		for k in gr.cells:
			if k in keys: hit = true
	model.G[r1][c1] = a
	model.G[r2][c2] = b
	return hit

func _touched() -> void:
	idle = 0.0
	_hinted = false

# ---------------------------------------------------------------- the turn

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _resolve(first: Array, swap_cells: Array) -> void:
	var cascade := 0
	var moves_in := _extra_moves   # a move made mid-cascade starts its own count (else every move of a long run added up)
	var sw := swap_cells
	_kegs = 0
	_resolving = true
	while true:
		# a move made meanwhile joins this step: its special's events, its swap for where a new special goes
		var ev := first + _queued_ev
		if not _queued_ev.is_empty() and _queued_at > 0:
			Diag.note("mid-cascade move: queued, went off after %d ms" % (Time.get_ticks_msec() - _queued_at))
			_queued_at = 0
		_queued_ev = []
		first = []
		if not _queued_sw.is_empty():
			sw = _queued_sw
			_queued_sw = []
		var groups := model.find_groups()
		if groups.is_empty() and ev.is_empty():
			if _swipes_in_flight > 0:
				await _wait(0.05)
				continue
			_resolving = false
			_aw_settled()
			break
		if _extra_moves != moves_in:
			moves_in = _extra_moves
			cascade = 0
		cascade += 1
		# (not in the prologue: four colours on an open cave cascade by themselves)
		# (nor in the finale: the won level's specials and moves turned to dynamite cascade by themselves — Avalanche came
		# with nearly every first win, 15.11)
		if cascade == AVALANCHE and not prologue and not model.finale: Awards.once("avalanche")
		# a cascade's count over the stones that fell into place by themselves
		if cascade >= 2 and not groups.is_empty():
			var g0: Array = groups[0].cells
			var k0: int = g0[g0.size() / 2]
			var at := board.cell_center(k0 / model.C, k0 % model.C)
			if cascade in [5, 7]: at.y = maxf(at.y, board.TS * 2.2)      # clear of the praise over the first rows
			fx.chain_text(at, cascade)
		var created := model.groups_to_blast(groups, sw, ev)
		var merges := {}
		for r in model.R:
			for c in model.C:
				var g: BoardModel.Gem = model.G[r][c]
				if g and g.merge.x >= 0: merges[g.id] = g.merge
		model.fx = []
		var before := board.snap()
		var max_t := model.run_blast(ev)
		board.hold(before)
		var duration := _show_blast(merges, created, cascade, max_t)
		_phase = "blast"
		await _wait(duration)
		# a move made meanwhile is still going off: its hits land before the stones are taken away
		while Time.get_ticks_msec() < _side_until or (board.minerals and not board.minerals.shots.is_empty()): await _wait(0.016)
		_phase = ""
		created.append_array(_side_created)
		_side_created = []
		board.release_all()
		for id in model.remove_dead():
			if board.nodes.has(id): board.remove_node(id)
		for g in model.place_specials(created):
			for s in created:
				if model.G[s.r][s.c] == g:
					board.grow_special(g, s.r, s.c)
					fx.ring(s.r, s.c, 0.4, Color(1.0, 0.85, 0.55))
					fx.flash(s.r, s.c, Color(1.0, 0.85, 0.55), 1.3, 0.3)
		# (praise only for a rare long cascade: "Great!" came at every third step and covered the board, 24.12)
		if cascade == 5: _cheer("Brilliant!")
		elif cascade == 7: _cheer("Nugget!")
		board.refresh()
		await board.animate_collapse(model.collapse())
		while true:
			var got := model.collect_nuggets()
			if got.is_empty(): break
			for n in got:
				board.remove_node(n.id)
				fx.sparkle(n.r, n.c, Color("#ffd24a"), 18)
				_counter_sound("coin")
				_play_fx(n.goal_fx, {})
			await _wait(0.12)
			await board.animate_collapse(model.collapse())
		sw = []
	if not model.over and not model.has_moves():
		_cheer("Shuffling")
		model.shuffle()
		await board.animate_shuffle()

## Bridge the approved mineral timings to real cell events. The board model
## still owns damage, rewards, ore, objectives and concurrent input.
func _show_blast(merges: Dictionary, created: Array, cascade: int, max_t: float) -> float:
	var list := model.fx.duplicate(true)
	var tray = board.minerals
	if not tray:
		_play_fx(list, merges)
		Sfx.play("pop", cascade)
		if not created.is_empty(): get_tree().create_timer(0.12).timeout.connect(func(): Sfx.play("special"))
		return max_t * 0.001 + 0.26
	var turn := maxi(0, cascade - 1)
	tray.turn_index = turn
	var shot = tray.present(list, merges, turn)
	var rate: float = tray.RATES[mini(turn, 3)]
	var offset: float = shot.delay if shot else 0.0
	var duration := (max_t * 0.001 + offset + 0.26) / rate
	if shot:
		duration = maxf(duration, shot.effect.end_time / rate)
	else:
		get_tree().create_timer(0.073).timeout.connect(func(): Sfx.play("field_pop" if turn == 0 else "field_cascade", turn))
	if not created.is_empty():
		get_tree().create_timer(0.17).timeout.connect(tray.play_sound.bind("bind", -14.0, 1.06))
	for e: Dictionary in list:
		var dt: float = (e.t * 0.001 + offset) / rate
		if shot:
			if e.type in ["rocket","boom","drill","orb","zap","convert","combo"]: e.mineral = true
			if e.type == "clear" and shot.taken.has(e.id): e.mineral = true
		var cb := _fx_one.bind(e, merges)
		if dt <= 0.0: cb.call()
		else: get_tree().create_timer(dt).timeout.connect(cb)
	return duration

## turn the model's effect list into the show, each at its moment
func _play_fx(list: Array, merges: Dictionary) -> void:
	for e in list:
		var cb := _fx_one.bind(e, merges)
		if e.t <= 0.0: cb.call()
		else: get_tree().create_timer(e.t / 1000.0).timeout.connect(cb)

## One audible tick per group of arrivals. Their flight times vary by up to
## 120 ms. Keep completion chimes separate so progress never masks a goal.
func _counter_sound(key: String, arg := 0) -> void:
	var timer: SceneTreeTimer = _counter_timers.get(key)
	if timer and timer.time_left > 0.0: return
	_counter_timers[key] = get_tree().create_timer(0.25 if key == "special" else 0.14, false)
	Sfx.play(key, arg, COUNTER_GAIN_DB)

## the effects that change a cell's look: the cell shows its new state from the moment of its hit (BoardView.hold)
const CELL_FX := ["rock", "gas", "mud", "lock", "crust", "ice", "metal", "ink", "roof", "nodule", "pot", "tube", "spill", "tentacle_cut"]

func _fx_one(e: Dictionary, merges: Dictionary) -> void:
	if e.get("mineral", false) and e.type != "combo":
		if e.type == "clear":
			if e.sp != "": _sp_move = true
			board.remove_node(e.id)
		elif e.type == "rocket": Sfx.buzz(20)
		elif e.type == "boom": Sfx.buzz(45)
		return
	if String(e.type) in CELL_FX:
		if e.has("cells"):
			for p: Vector2i in e.cells: board.release(p.x, p.y)
		elif e.has("r") and e.has("c"): board.release(int(e.r), int(e.c))
	match String(e.type):
		"clear":
			if String(e.get("sp", "")) != "": _sp_move = true
			board.pop_gem(e.id, merges.get(e.id, Vector2i(-1, -1)))
			if not board.minerals and e.color >= 0 and not merges.has(e.id):
				fx.gem_chips(e.r, e.c, Color.html(Data.GEMS[e.color].c))
				fx.pop_glow(e.r, e.c, Color.html(Data.GEMS[e.color].c))
		"rock":
			board.redraw_under()
			if BoardSprites.gem_style != "" and e.left == 0:
				fx.shards(e.r, e.c, BoardSprites.granite() if e.get("granite", false) else BoardSprites.sand(), Color("#c89a62"))
			else:
				fx.debris(e.r, e.c, Color("#c89a62") if e.left == 0 else Color("#8a919c"), 10)
			Sfx.play("rock")
			Sfx.buzz(10)
		"gas":
			board.redraw_under()
			fx.debris(e.r, e.c, Color("#a2dc3c"), 12)
			Sfx.play("rock")
		"mud":
			board.redraw_under()
			if BoardSprites.gem_style != "": fx.shards(e.r, e.c, "mud", Color("#7a4a2a"))
			else: fx.debris(e.r, e.c, Color("#7a5a3a"), 8)
		"lock":
			board.over.queue_redraw()
			fx.debris(e.r, e.c, Color("#b07a3e"), 10)
			Sfx.play("rock")
		"crust":
			board.over.queue_redraw()
			if model.kelp_on():
				# (the hunt: it is kelp, torn off)
				fx.debris(e.r, e.c, Color("#5f7d3a"), 9)
				Sfx.play("pop")
			else:
				fx.plates(e.r, e.c, BoardSprites.malachite_look(e.r, e.c))
				Sfx.play("crust")
		"ice":
			board.over.queue_redraw()
			if BoardSprites.gem_style != "" and int(e.left) == 0: fx.shards(e.r, e.c, "ice", Color("#d8efff"))
			else: fx.debris(e.r, e.c, Color("#d8efff"), 12 if int(e.left) == 0 else 7)
			fx.sparkle(e.r, e.c, Color("#bfe6ff"), 8 if int(e.left) == 0 else 4)
			Sfx.play("ice")
		"flower_tear":
			board.flower_layer.queue_redraw()
			fx.petals(e.r, e.c, String(e.petal), BoardView.FLOWER_K[int(e.st)])
			LevelBoss.flower_plan(self)
			Sfx.play("crust")
			if bool(e.last):
				# the last petal off: it shuts, and she feels it
				fx.flash(e.r + 0.5, e.c + 0.5, Color(1.2, 2.0, 1.4), 1.8)
				fx.ring(e.r + 0.5, e.c + 0.5, 1.8, Color(0.6, 1.8, 1.0))
				fx.hitstop(0.06)
			if not has_meta("tear_told"):
				set_meta("tear_told", true)
				LevelBoss.line(self, "tear")
		"nodule":
			board.redraw_under()
			fx.shards(e.r, e.c, "malachite", Color("#2f8a62"))
			fx.sparkle(e.r, e.c, Color("#5fe0a0"), 6 + int(e.stage) * 6)
			if int(e.stage) >= 3: fx.pop_text(e.r, e.c, "+%d" % int(e.stage), Kit.CREAM, UI.FIGURE)
			Sfx.play("nodule", int(e.stage))
			Sfx.buzz(10 + int(e.stage) * 8)
		"geo_hit":
			board.geo_hit_at[e.gi] = Time.get_ticks_msec() / 1000.0
			Sfx.play("crack", 4 - e.hp)
			var geo: Dictionary = model.geos[e.gi]
			fx.debris(geo.r + 0.5, geo.c + 0.5, Color("#9a8a78"), 12)
		"geo_open":
			board.redraw_under()
			fx.sparkle(e.r + 0.5, e.c + 0.5, Color("#d8b8ff"), 30)
			Sfx.play("reveal", 1)
			# (the first time only: after every geode it was noise — 22.11)
			if not Save.told("t_geode"):
				Save.tell("t_geode")
				_toast("Geode cracked: a stone awaits you at the end of the level")
		"find_hit":
			board.find_hit_at = Time.get_ticks_msec() / 1000.0
			var F: Dictionary = model.find
			var fr: float = F.r + (F.h - 2) * 0.5
			var fc: float = F.c + (F.w - 2) * 0.5
			if e.rough:
				Sfx.play("crack", 3)
				Sfx.buzz(35)
				fx.debris(fr + 0.5, fc + 0.5, Color("#ffb090"), 16)
				fx.pop_text(fr + 0.5, fc + 0.5, "chipped −%d%%" % e.chip)
				# the header's condition jolts red: the blast cost the find something
				var gj := model.goal_index("find")
				if gj >= 0:
					var lb: Label = goal_boxes[gj].label
					lb.pivot_offset = lb.size / 2.0
					var tw := lb.create_tween()
					tw.tween_property(lb, "scale", Vector2(1.35, 1.35), 0.08)
					tw.tween_property(lb, "scale", Vector2.ONE, 0.25)
			else:
				Sfx.play("rock")
				fx.debris(fr + 0.5, fc + 0.5, Color("#9a8a78"), 9)
			var gi := model.goal_index("find")
			if gi >= 0: _render_goal(gi)
		"find_done":
			board.find_done_at = Time.get_ticks_msec() / 1000.0
			board.redraw_under()
			var col := Data.rarity_color(model.find.stone.tier)
			fx.sparkle(e.r + 0.5, e.c + 0.5, Color(col.r * 1.5, col.g * 1.5, col.b * 1.5), 44)
			fx.flash(e.r + 0.5, e.c + 0.5, Color(col.r * 2, col.g * 2, col.b * 2), 2.0)
			Sfx.play("reveal", model.find.stone.tier)
			Sfx.buzz(60)
			_toast("Specimen extracted · %s" % Stones.condition(int(model.find.integ))[1])
		"goal":
			_flights += 1
			var gi: int = e.gi
			var glow := Color("#c8b0ff")
			fx.fly_icon(e.r, e.c, _goal_target(gi), e.k, e.color, glow, func():
				_flights -= 1
				var gb: Dictionary = goal_boxes[gi]
				gb.shown = maxi(model.goals[gi].left, gb.shown - 1)
				_render_goal(gi)
				var box: Control = gb.root
				box.pivot_offset = box.size / 2
				var tw := create_tween()
				if gb.shown <= 0 and not gb.get("done", false):
					# the goal met: its tick pops big, with a ring of light round it
					gb.done = true
					tw.tween_property(box, "scale", Vector2(1.6, 1.6), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw.tween_property(box, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_SINE)
					_goal_burst(box)
					_counter_sound("special")
				else:
					tw.tween_property(box, "scale", Vector2(1.25, 1.25), 0.08)
					tw.tween_property(box, "scale", Vector2.ONE, 0.12)
				_counter_sound("pop", 2))
		"ore":
			_flights += 1
			var kind: String = e.kind
			var box: Control = ore_chips[kind].root
			var to: Vector2 = fx.get_global_transform().affine_inverse() * (ore_chips[kind].icon as Control).get_global_rect().get_center()
			fx.fly_badge(e.r, e.c, to, kind, func():
				_flights -= 1
				ore_shown[kind] += 1
				_render_ore()
				box.pivot_offset = box.size / 2
				var tw := create_tween()
				tw.tween_property(box, "scale", Vector2(1.08, 1.08), 0.07)
				tw.tween_property(box, "scale", Vector2.ONE, 0.12)
				_counter_sound("coin"))
		"light":
			board.light_cell(int(e.r), int(e.c))
			fx.sparkle(e.r, e.c, Color(1.0, 0.8, 0.45), 5)
			fx.flash(e.r, e.c, Color(1.0, 0.72, 0.35), 1.0, 0.45)
			var now := Time.get_ticks_msec()
			if now - _light_snd > 70:
				_light_n = _light_n + 1 if now - _light_snd < 400 else 0
				_light_snd = now
				Sfx.play("light", _light_n)
		"cart_load":
			board.cart_bump[int(e.ci)] = Time.get_ticks_msec() / 1000.0
			var ct: Dictionary = model.carts[int(e.ci)]
			fx.fly_gem(e.r, e.c, board.cell_center(float(ct.r) - 0.25, float(ct.c) + 0.5), int(e.color))
			Sfx.play("cart_load", int(ct.need) - int(e.left))
		"cart_go":
			board.cart_go_at[int(e.ci)] = Time.get_ticks_msec() / 1000.0
			fx.debris(e.r, float(e.c) + 0.5, Color("#8a6a48"), 14)
			fx.sparkle(e.r, float(e.c) + 0.5, Color(1.8, 1.4, 0.6), 18)
			Sfx.play("cart_go")
			Sfx.buzz(30)
		"belt_hit":
			board.belt_view.hit(int(e.bi), int(e.slot), int(e.hp))
			if int(e.hp) == 0: _belt_n += 1
			Sfx.buzz(20)
		"belt_gone":
			board.belt_view.gone(int(e.bi))
			fx.shake = maxf(fx.shake, 6.0)
			Sfx.buzz(40)
		"keg":
			board.keg_hit[int(e.r) * model.C + int(e.c)] = Time.get_ticks_msec() / 1000.0
			fx.sparkle(e.r - 0.35, e.c, Color(2.0, 1.4, 0.5), 8)
			Sfx.play("fuse")
		"keg_boom":
			_kegs += 1
			if _kegs == 3: Awards.once("domino")
			if _kegs == 5: Awards.once("kegs5")
			fx.boom(e.r, e.c, 1)
			fx.debris(e.r, e.c, Color("#7a5434"), 18)
			fx.hitstop(0.05)
			fx.shake = maxf(fx.shake, 10.0)
			Sfx.play("boom")
			Sfx.play("rockfall")
			Sfx.buzz(60)
		"bucket_tip":
			board.bucket_hit[int(e.r) * model.C + int(e.c)] = Time.get_ticks_msec() / 1000.0
			fx.toss_nugget(e.r, e.c, e.tr, e.tc, func():
				var n: GemNode = board.nodes.get(int(e.id))
				if n: n.become_nugget()
				fx.sparkle(e.tr, e.tc, Color("#ffd24a"), 10))
			Sfx.play("coin")
		"pot":
			# a crucible knocked: it jolts and chips; the second knock breaks it (its metal spills a moment later)
			board.forge_view.knock(int(e.r), int(e.c), int(e.left))
			if int(e.left) == 0:
				fx.flash(e.r, e.c, Color(2.4, 1.4, 0.5), 1.8)
				fx.burst(board.cell_center(e.r, e.c), Color(2.2, 1.2, 0.35), 18, 320.0, 450.0, 3.5, true)
				fx.shake = maxf(fx.shake, 6.0)
				Sfx.play("rockfall")
				Sfx.buzz(40)
			else:
				fx.burst(board.cell_center(e.r, e.c), Color(2.0, 1.1, 0.35), 5, 200.0, 300.0, 2.5, true)
				Sfx.play("crack")
				Sfx.buzz(15)
		"spill":
			# the broken crucible's metal arcs onto the stones round it and splats there
			board.forge_view.spill(int(e.r), int(e.c), e.cells)
			if not (e.cells as Array).is_empty(): Sfx.play("gas")
		"tube":
			# a billet's tip melts back towards its base: a flare of white heat, drops running off
			board.forge_view.melt_tip(int(e.ti), int(e.r), int(e.c), Vector2i(int(e.get("dr", 0)), int(e.get("dc", 1))))
			fx.flash(e.r, e.c, Color(2.4, 1.7, 0.8), 1.4)
			fx.burst(board.cell_center(e.r, e.c), Color(2.2, 1.3, 0.45), 14, 300.0, 420.0, 3.0, true)
			if model.boss_on(): LevelBoss.sound(self, "clang", "crack")
			else: Sfx.play("crack")
			Sfx.buzz(25)
		"metal":
			# the metal skin cracks off the stone in curled flakes
			board.forge_view.crack_off(int(e.r), int(e.c))
			fx.burst(board.cell_center(e.r, e.c), Color(2.0, 1.1, 0.4), 6, 200.0, 400.0, 2.5, true)
			Sfx.play("crust")
		"bolt_hit":
			board.anvil_at = Time.get_ticks_msec() / 1000.0
			fx.flash(e.r, e.c, Color(1.6, 1.0, 2.6), 2.2)
			fx.burst(board.cell_center(e.r, e.c), Color(1.4, 1.0, 2.4), 14, 260.0, 300.0, 3.0, true)
			LevelBoss.sound(self, "anvil", "crack")
			board.bolt_marks = model.bolt_cells()
			board.over.queue_redraw()
		"daze":
			fx.ring(e.r, e.c, 2.4, Color(1.6, 1.2, 2.6))
			var bv := LevelBoss.view(self)
			if bv: bv.hit(true)
			LevelBoss.line(self, "daze")
			Awards.mark("boss:3:daze")
			if not board.bolt_marks.is_empty(): Awards.once("boss:3:rod")
			LevelBoss.sound(self, "daze", "boom")
			_cheer("Dazed! Double damage")
		"tentacle_cut":
			board.sea_over.queue_redraw()
			for p: Vector2i in e.cells: fx.debris(p.x, p.y, Color("#8a6a7a"), 7)
			LevelBoss.sound(self, "cut", "crust")
		"ink":
			board.sea_over.queue_redraw()
		"roof":
			board.ink_layer.queue_redraw()
			fx.debris(e.r, e.c, Color(0.08, 0.07, 0.16), 10)
			fx.sparkle(e.r, e.c, Color(0.5, 0.85, 1.0), 6)
			Sfx.play("kr_ink")
		"eye_hit":
			eye_hits += 1
			if eye_hits == 3: Awards.once("boss:2:eye3")
			board.eye_at = Time.get_ticks_msec() / 1000.0
			fx.flash(e.r, e.c, Color(0.8, 1.8, 2.4), 2.0)
			LevelBoss.sound(self, "eye", "boom")
			if not has_meta("eye_told"):
				set_meta("eye_told", true)
				LevelBoss.line(self, "eye")
		"boss_hit":
			LevelBoss.on_hit(self, e)
			if int(e.dmg) >= 25: fx.pop_text(e.r + 0.75, e.c, "−%d" % int(e.dmg), UI.RUBY, clampi(20 + int(e.dmg) / 6, 24, 38))
		"bore":
			fx.bore(e.sp, e.r, e.c, BoardModel.BORE_IN / 1000.0, BoardModel.BORE_STEP / 1000.0)
			Sfx.play("rocket")
			Sfx.play("rockfall")
			Sfx.buzz(30)
		"rocket":
			fx.rocket(e.sp, e.r, e.c)
			Sfx.play("rocket")
			Sfx.buzz(20)
		"boom":
			fx.boom(e.r, e.c, e.rad)
			Sfx.play("boom")
			Sfx.buzz(45)
		"drill":
			fx.drill(e.r, e.c, e.tr, e.tc)
		"zap":
			fx.zap(e.r, e.c, e.tr, e.tc)
		"orb":
			Sfx.play("zap")
			if BoardSprites.gem_style != "":
				# the radar pings: a cyan wave rolls out over the board before the zaps find their stones
				fx.flash(e.r, e.c, Color(0.6, 2.0, 2.6), 1.4)
				fx.ring(e.r, e.c, 3.0, Color(0.5, 1.8, 2.4))
			else:
				fx.flash(e.r, e.c, Color(1.8, 1.2, 2.6), 1.4)
		"convert":
			board.convert_gem(e.id, e.sp)
		"combo":
			# Awards (Mad Alchemist): which two met, rockets of either way as one
			var ab: Array = [String(e.a), String(e.b)].map(func(x: String) -> String: return "rocket" if x in ["rh", "rv"] else x)
			ab.sort()
			Awards.once("mix:%s+%s" % ab)
			# (Overkill: a resonator with another special — two sticks of dynamite together came every level, 15.11)
			if "orb" in ab: _combo_move = true
			_sp_move = true
			if e.get("mineral", false): return
			# two specials together: a white-hot burst and the game holding its breath a moment
			fx.flash(e.r, e.c, Color(1.0, 0.85, 0.5), 3.0, 0.4)
			fx.ring(e.r, e.c, 2.5, Color(1.0, 0.85, 0.55))
			fx.shake = maxf(fx.shake, 12.0)
			fx.hitstop(0.08)

func _flights_done() -> void:
	var guard := 0
	while _flights > 0 and guard < 60:
		guard += 1
		await _wait(0.06)

func _after_turn() -> void:
	await _flights_done()
	if gulp_view:
		if await _gulp_turn(): return
		board.sync()
		busy = false
		idle = 0.0
		_hinted = false
		return
	if maiden: await _maiden_turn()
	if model.goals_done():
		model.over = true
		await _finale()
		_win()
		return
	if model.boss_on():
		var stage_was: int = int(model.boss.stage)
		await LevelBoss.after_turn(self)
		if int(model.boss.stage) != stage_was:
			busy = false
			return
		# his own turn can finish him (Brontes: a special left under his hammer goes off)
		if model.goals_done():
			model.over = true
			await _finale()
			_win()
			return
	# the turn's end once for every move this cascade took (moves made during it, _swipe_mid)
	var turns := 1 + _extra_moves
	_extra_moves = 0
	for k in turns:
		var p := model.gas_spread()
		if p.x >= 0:
			board.sync(true)   # the gassed stone goes (and any other the model no longer has)
			board.redraw_under()
			fx.sparkle(p.x, p.y, Color("#c8f070"), 14)
			Sfx.play("gas")
			var gi := model.goal_index("gas")
			if gi >= 0:
				goal_boxes[gi].shown += 1
				_render_goal(gi)
			if not Save.told("gas_spread"):
				Save.tell("gas_spread")
				_toast("Gas is spreading — hit it every move")
			await _wait(0.26)
		await _grow_nodules()
		if not model.kelp.is_empty(): _kelp_turn()
	# Shubin: the gas outweighed the song - he wakes, the canary falls
	if model.scale_lost():
		model.over = true
		await LevelBoss.shubin_lost(self)
		_canary_fell()
		return
	if not model.tide.is_empty() and not model.boss_on():
		await _tide()
	if not model.belts.is_empty():
		await _belts()
		if model.goals_done():
			model.over = true
			# (against the clock: a special for every eight seconds left, five at most - not 999 moves' worth)
			if _timed: model.moves = clampi(int(model.timed / 8.0), 0, 5)
			await _finale()
			_win()
			return
	if _timed and model.timed <= 0.0:
		model.over = true
		await _wait(0.3)
		_out_of_moves()
		return
	if model.moves <= 0:
		model.over = true
		await _wait(0.3)
		_out_of_moves()
		return
	board.sync()
	busy = false
	idle = 0.0
	_hinted = false
	_coach_next()

# ---------------------------------------------------------------- the tutorial (docs/onboarding.md)

const TIP := {
	swap = "Swap two stones to make a row of three",
	goals = "These are the level's goals. Clear them before the moves run out",
	sp_rocket = "Four in a row make a stick of dynamite. Tap it!",
	sp_bomb = "An L or a T makes a dynamite bundle. Tap it!",
	sp_drill = "A square of four makes a drill. Tap it!",
	sp_orb = "Five in a row make a resonator. Tap it!",
	sand = "Sand crumbles when you match right beside it",
	mud = "Mud lies under a stone: break that stone to wash it off",
	granite = "Granite takes two hits beside it",
	gas = "Gas creeps every move. Match beside it to clear it",
	lock = "Timber pins a stone. Match that stone to knock it loose",
	ice = "Ice holds a stone fast. Match beside it twice to break it",
	cart = "Fill the cart: match stones of its colour right beside it",
	keg = "A powder keg! Match beside it three times and it blows up everything round it",
	dark = "The gallery is dark. Match next to the light to carry it further",
	belt = "A conveyor! Match next to a basket to break it. After every move the baskets ride a step along",
	bucket = "Knock the ore bucket: a nugget tips out. Bring every nugget down to the bottom",
	nod = "A malachite nodule: it grows every few moves. Hit it or match right beside it to cut its copper",
	crust = "Malachite crust holds a stone. Match beside it or that stone to crack it off",
	tentacle = "A tentacle grips these stones. Hit it anywhere: it is cut off from there to its tip",
	ink = "Ink hides a stone and holds it. Only a special or a booster washes it off",
	metal = "Molten metal holds a stone: it can't be moved or matched. Match beside it to crack it off",
	pot = "A crucible! Two matches beside it break it - and its metal spills over the stones round it",
	tube = "A billet. Only specials and boosters melt it, a piece at a time",
	gulp_zone = "Your find glows in his neck. Match stones in the lit line across the board: that knocks it towards his mouth, a special beside it harder. The water climbs from below: keep it above",
	gulp_bite = "He will bite here in two moves and crush these stones to rubble across your find's way. Knock the find past it first - or get a special into the square: it goes off in his mouth",
	find = "A find is sealed in this rock. Matches beside it and the pick dig it out clean - blasts chip it, and it sells for less",
}
const TIP_SP := {rh = "sp_rocket", rv = "sp_rocket", bomb = "sp_bomb", drill = "sp_drill", orb = "sp_orb"}

## the next tip this board has for the player, if any: whenever the player may move. One at a time, each once
## (Save.told): the first swap (only that one goes through), the goals, a special the first time one stands on
## the board (only it can be set off), an obstacle the first time the board has it
func _coach_next() -> void:
	if Coach.off or model.boss_on() or model.over or busy or coach.visible: return
	if not Save.told("swap"):
		var mv := model.find_move()
		if mv.size() < 4 or (mv[0] == mv[2] and mv[1] == mv[3]): return
		_coach_move = mv
		_coach_tip = "swap"
		coach.open([_cells_rect(_match_cells(mv))], TIP.swap, false, _gem_nodes([Vector2i(mv[0], mv[1]), Vector2i(mv[2], mv[3])]))
		coach.hand(_cell_screen(mv[0], mv[1]), _cell_screen(mv[2], mv[3]))
		return
	if gulp_view:
		# the hunt has its own two tips (the second comes with his first bite, _gulp_turn)
		if not Save.told("gulp_zone"): _coach_tap("gulp_zone", [_cells_rect(model.gulp_zone())])
		return
	if not Save.told("goals"):
		_coach_tap("goals", [goals_line.get_global_rect()], [goals_line])
		return
	for r in model.R:
		for c in model.C:
			var g: BoardModel.Gem = model.G[r][c]
			if g and TIP_SP.has(g.sp) and not Save.told(TIP_SP[g.sp]) and not model.LOCK[r][c]:
				_coach_cell = Vector2i(r, c)
				_coach_tip = TIP_SP[g.sp]
				coach.open([_cells_rect([_coach_cell])], TIP[_coach_tip], false, _gem_nodes([_coach_cell]))
				var p := _cell_screen(r, c)
				coach.hand(p, p)
				return
	if not model.find.is_empty() and not model.find.done and not Save.told("find"):
		var F: Dictionary = model.find
		var fc := []
		for r in range(int(F.r), int(F.r) + int(F.h)):
			for c in range(int(F.c), int(F.c) + int(F.w)): fc.append(Vector2i(r, c))
		var rects := [_cells_rect(fc)]
		var gi := model.goal_index("find")
		if gi >= 0: rects.append((goal_boxes[gi].root as Control).get_global_rect())
		_coach_tap("find", rects)
		return
	for id in ["cart", "keg", "dark", "belt", "bucket", "nod", "crust", "tentacle", "ink", "pot", "tube", "metal", "sand", "mud", "granite", "gas", "lock", "ice"]:
		if Save.told(id): continue
		if id == "crust" and model.kelp_on(): continue      # (the kelp: its banner says it)
		var cells := _obstacle_cells(id)
		if cells.is_empty(): continue
		# a few that lie together: the first and its nearest
		var first: Vector2i = cells[0]
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - first).length_squared() < (b - first).length_squared())
		var rects := []
		for p in cells.slice(0, 3): rects.append(_cells_rect([p]))
		_coach_tap(id, rects)
		return

## a tip read and closed with a touch anywhere; the next one follows
func _coach_tap(id: String, rects: Array, targets: Array = []) -> void:
	busy = true
	coach.open(rects, TIP[id], true, targets)
	await coach.dismissed
	Save.tell(id)
	busy = false
	_coach_next()

func _coach_allows(r1: int, c1: int, r2: int, c2: int) -> bool:
	if not _coach_move.is_empty():
		var m := _coach_move
		return (r1 == m[0] and c1 == m[1] and r2 == m[2] and c2 == m[3]) or (r1 == m[2] and c1 == m[3] and r2 == m[0] and c2 == m[1])
	if _coach_cell.x >= 0:
		return Vector2i(r1, c1) == _coach_cell or Vector2i(r2, c2) == _coach_cell
	return true

## the shown move was made: the tip is learnt
func _coach_done() -> void:
	if _coach_tip == "": return
	Save.tell(_coach_tip)
	_coach_tip = ""
	_coach_move = []
	_coach_cell = Vector2i(-1, -1)
	coach.close()

## the cells a swap lines up, the two swapped among them
func _match_cells(mv: Array) -> Array:
	var a := Vector2i(mv[0], mv[1])
	var b := Vector2i(mv[2], mv[3])
	var col := func(p: Vector2i) -> int:
		var q := b if p == a else (a if p == b else p)
		if q.x < 0 or q.y < 0 or q.x >= model.R or q.y >= model.C: return -1
		var g: BoardModel.Gem = model.G[q.x][q.y]
		return g.t if g and g.sp == "" else -1
	var out := [a, b]
	for p in [a, b]:
		var t: int = col.call(p)
		if t < 0: continue
		for d in [Vector2i(0, 1), Vector2i(1, 0)]:
			var run := [p]
			for s in [1, -1]:
				var q: Vector2i = p + d * s
				while col.call(q) == t:
					run.append(q)
					q += d * s
			if run.size() >= 3:
				for q in run:
					if not out.has(q): out.append(q)
	return out

func _obstacle_cells(id: String) -> Array:
	var out := []
	for r in model.R:
		for c in model.C:
			var on := false
			match id:
				"sand": on = model.ROCK[r][c] > 0 and model.ROCK_MAX[r][c] < 2
				"granite": on = model.ROCK[r][c] > 0 and model.ROCK_MAX[r][c] >= 2
				"mud": on = model.MUD[r][c] > 0
				"gas": on = model.GAS[r][c] > 0
				"lock": on = model.LOCK[r][c] == 1
				"ice": on = model.LOCK[r][c] == 4 or model.LOCK[r][c] == 5
				"cart": on = model.CART[r][c] >= 0
				"keg": on = model.KEG[r][c] > 0
				"dark": on = model.DARK[r][c] > 0 and _beside_light(r, c)
				"belt": on = model.BELT[r][c] >= 0
				"bucket": on = model.BUCKET[r][c] > 0
				"nod": on = model.NOD[r][c] > 0
				"crust": on = model.LOCK[r][c] == 2
				"tentacle": on = model.LOCK[r][c] == 3
				"ink": on = model.LOCK[r][c] == 7
				"metal": on = model.LOCK[r][c] == 6
				"pot": on = model.POT[r][c] > 0
				"tube": on = model.TUBE[r][c] >= 0
			if on: out.append(Vector2i(r, c))
	return out

## a dark cell on the edge of the light: where the tip shows the dark (its middle, where nothing is lit, says less)
func _beside_light(r: int, c: int) -> bool:
	for d: Vector2i in BoardModel.DIRS4:
		if model.playable(r + d.x, c + d.y) and not model.DARK[r + d.x][c + d.y]: return true
	return false

## a cell's middle on the screen (the coach's layer has no transform of its own)
func _cell_screen(r: int, c: int) -> Vector2:
	return board.get_global_transform_with_canvas() * board.cell_center(r, c)

## the screen rect round some cells
## the board's stones standing in these cells (a tip lights them and makes them hop: Coach)
func _gem_nodes(cells: Array) -> Array:
	var out := []
	for p: Vector2i in cells:
		var g: BoardModel.Gem = model.G[p.x][p.y]
		if g and board.nodes.has(g.id): out.append(board.nodes[g.id])
	return out

func _cells_rect(cells: Array) -> Rect2:
	var xf := board.get_global_transform_with_canvas()
	var out := Rect2()
	for i in cells.size():
		var p: Vector2i = cells[i]
		var lo := xf * (board.cell_center(p.x, p.y) - Vector2.ONE * board.TS * 0.5)
		var hi := xf * (board.cell_center(p.x, p.y) + Vector2.ONE * board.TS * 0.5)
		var r := Rect2(lo, hi - lo)
		out = r if i == 0 else out.merge(r)
	return out

## the cove's tide after a move: the water in ebbs, and at its time the sea floods the bottom rows (BoardModel.tide_turn)
func _tide() -> void:
	var res := model.tide_turn()
	if res.is_empty(): return
	board.sea_over.queue_redraw()
	if (res.flood as Array).is_empty():
		if res.ebbed: Sfx.play("kr_tide")
		return
	for p: Vector2i in res.flood: fx.sparkle(p.x, p.y, Color("#9fd8ea"), 3)
	Sfx.play("kr_tide")
	Sfx.buzz(25)
	if not Save.told("t_tide"):
		if not Coach.off: Save.tell("t_tide")
		_toast("The tide is in: nothing under the water moves till it ebbs")
	board.refresh()
	await _wait(0.45)
	if not model.has_moves():
		model.shuffle()
		await board.animate_shuffle()

## the conveyors run a slot after every move: their baskets ride along (three broken in a move: Conveyor Chef)
func _belts() -> void:
	if _belt_n >= 3: Awards.once("belt3")
	_belt_n = 0
	if model.belt_turn().turned.is_empty(): return
	Sfx.play("belt")
	await board.belt_view.turn()
	await _flights_done()

## Copper Mountain: the malachite nodules grow; a full one overgrows and crusts the stones round it
func _grow_nodules() -> void:
	var grown := model.nodule_grow()
	if grown.is_empty(): return
	board.grow_nodules(grown)
	var crusted := false
	for e: Dictionary in grown:
		for p: Vector2i in e.crust:
			crusted = true
			fx.sparkle(p.x, p.y, Color("#3fd08a"), 10)
		if e.crust.size(): fx.debris(e.r, e.c, Color("#2f8a62"), 8)
	board.over.queue_redraw()
	Sfx.play("pop", 2)
	if crusted and not Save.told("crust_grow"):
		Save.tell("crust_grow")
		_toast("Overgrown! Malachite crusted the stones round it")
	elif not Save.told("nodule_grow"):
		Save.tell("nodule_grow")
		_toast("Malachite grows: the bigger it is, the more copper it gives — cut it off from beside")
	await _wait(NOD_WAIT)
	if not model.has_moves():
		_cheer("Shuffling")
		model.shuffle()
		await board.animate_shuffle()

const NOD_WAIT := 0.45

func _on_booster(bo: Dictionary) -> void:
	if busy or model.over: return
	var id: String = bo.id
	if Save.d.boost[id] <= 0:
		_buy_booster(bo)
		return
	if id == "pan":
		await _use_pan()
		return
	booster = "" if booster == id else id
	hint_label.text = ("%s: %s — tap a cell" % [bo.n, String(bo.d).to_lower()]) if booster != "" else ""
	_render_boosters()

func _use_booster(r: int, c: int) -> void:
	if not model.playable(r, c): return
	var id := booster
	booster = ""
	hint_label.text = ""
	Save.d.boost[id] -= 1
	aw_boost = true
	Save.persist()
	_render_boosters()
	busy = true
	if id == "pick":
		fx.pickaxe(r, c)
		await _wait(FxLayer.PICK_HIT)
	await _resolve(model.booster_events(id, r, c), [])
	await _booster_done()

## the gold pan: every loose stone is shaken up and settles somewhere else; specials, nuggets, anything locked,
## nodules and the rest of the board stay where they are. It costs no move.
func _use_pan() -> void:
	booster = ""
	hint_label.text = ""
	Save.d.boost.pan = maxi(0, Save.d.boost.pan - 1)
	Save.persist()
	_render_boosters()
	busy = true
	Sfx.play("pan")
	await fx.pan()
	model.shuffle()
	await board.animate_shuffle(true)
	await _resolve([], [])     # only if the shake-up could not help leaving a line ready
	await _booster_done()

func _booster_done() -> void:
	await _flights_done()
	if model.goals_done():
		model.over = true
		await _finale()
		_win()
		return
	if model.boss_stage_clear():
		await LevelBoss.next_board(self)
	elif not model.has_moves():
		_cheer("Shuffling")
		model.shuffle()
		await board.animate_shuffle()
	busy = false

func _buy_booster(bo: Dictionary) -> void:
	var price: int = Data.priced(int(bo.price))
	_panel("%s" % bo.n, "%s. Buy 3?" % bo.d, [
		["Buy · %s" % UI.coins(price), "gold", func():
			if Save.d.coins < price: return
			Save.d.coins -= price
			Save.d.boost[bo.id] += 3
			Save.persist()
			Sfx.play("coin")
			_close_panel()
			_render_boosters(), Save.d.coins >= price],
		["Not now", "glass", _close_panel, true]])

# ---------------------------------------------------------------- level end

func _finale() -> void:
	if model.boss_on(): await LevelBoss.defeat(self)
	# as in Royal Match: the specials the player left on the board go off first (and what their blasts make),
	# then the moves left turn into dynamite
	var cheered := false
	# the level is won: stones falling in now come in a sixth colour too, so the blasts' cascades die out sooner
	# (with five, a big board kept cascading for 5-10 s before the win card)
	if not model.boss_on(): model.colors = maxi(model.colors, 6)
	model.finale = true    # what the finale breaks brings coins, not ore
	if not model.boss_on():
		for round_ in 4:
			var ev := []
			for r in model.R:
				for c in model.C:
					var g: BoardModel.Gem = model.G[r][c]
					if g and g.sp != "" and g.alive() and not model.LOCK[r][c]:
						ev.append({t = ev.size() * 150.0, r = r, c = c, kind = "fx"})
						model.coins_won += 5
			if ev.is_empty(): break
			if not cheered:
				_cheer("Blast shift!")
				cheered = true
				await _wait(0.5)
			await _resolve(ev, [])
			await _flights_done()
	if model.moves <= 0: return
	if not cheered:
		_cheer("Blast shift!")
		await _wait(0.5)
	var picks := model.finale_picks()
	for p in picks:
		var g: BoardModel.Gem = model.G[p.x][p.y]
		board.convert_gem(g.id, g.sp)
		_render_moves()
		Sfx.play("coin")
		await _wait(0.09)
	var ev := []
	for i in picks.size():
		ev.append({t = i * 120.0, r = picks[i].x, c = picks[i].y, kind = "fx"})
	await _resolve(ev, [])
	await _flights_done()

func _win() -> void:
	if maiden:
		await _maiden_end(true)
		return
	Sfx.play("win")
	Sfx.buzz(80)
	var coins := roundi((20 + model.coins_won) * Data.depth_pay(model.depth) * (1.0 + Save.d.eq.crush * 0.25) * Save.coin_mul()
		* float(HARD_PAY.get(model.beat, 1.0)) * Data.mine_k(Save.area()))
	Save.d.coins += coins
	# the ore counts only now, and comes out of the depth's veins (none is mined at the boss)
	if model.boss_on():
		model.mined = {iron = 0, ore = 0}
		Save.d.boss_won[Save.area()] = true
		Save.d.cabinet_events.append("boss")
		LevelBoss.line(self, "win")
		# the reward, the boss's hoard (Hoard), is opened after the fight (Main._on_level_finished)
	if hunt_lv >= 0: model.mined = {iron = 0, ore = 0}
	Save.d.fe += int(model.mined.iron)
	Save.d.ore += int(model.mined.ore)
	if model.depth < Save.d.vein.size() and hunt_lv < 0:
		for i in 2:
			Save.d.vein[model.depth][i] = vein_after(model.depth, i, int(model.mined[["iron", "ore"][i]]))
	if hunt_lv < 0:
		Save.d.level = maxi(Save.d.level, model.n + 1)
		Save.d.streak += 1
	var stone := {}
	if not model.find.is_empty() and model.find.done:
		stone = model.extracted_stone(Save.has_jewel("diadem"))
	# (a fluorescent stone's secret way was played on this board: spent)
	if _code_won >= 0:
		for st: Dictionary in Save.d.coll:
			if int(st.get("id", -1)) == _code_won: st.code_done = true
		Diag.note("a fluorescent stone's way played: the geode is won")
	# (the find and the geodes are the player's from now on, kept or not: a close on their cards does not lose them)
	if not prologue:
		Save.owe(stone)
		for b: Dictionary in model.bonus: Save.owe(b)
	# (won: closed in the moment before the result reaches Main, it must not count as a level left)
	Save.d.in_level = false
	Save.persist()
	_awards_won(stone)
	_victory_fx()
	await _wait(0.6)
	finished.emit({won = true, n = model.n, depth = model.depth, coins = coins, stone = stone, bonus = model.bonus, mined = model.mined.duplicate(), boss = model.boss_on(), prologue = prologue})

## what a won board tells the achievements (Awards: Mastery, Bosses, Secrets)
func _awards_won(stone: Dictionary) -> void:
	if prologue: return   # the scripted first board proves nothing (40 moves, four colours)
	# (on a hard level: the plain ones are tight enough that the last move won one of the first few, 15.11)
	if model.moves == 0 and model.hard and not model.boss_on(): Awards.once("last_move")
	if not _low and not model.boss_on(): Awards.once("lazy")
	if _combo_move: Awards.once("overkill")
	if model.hard and not aw_boost and not model.boss_on(): Awards.once("bare_hands")
	if not stone.is_empty():
		var ci := Stones.CONDITION.find(Stones.condition(int(model.find.integ)))
		if int(model.find.integ) >= 100: Awards.once("clean_find")   # (not a single chip — Pristine forgives one)
		if ci == Stones.CONDITION.size() - 1: Awards.once("broken_find")
		if ci == Stones.CONDITION.size() - 1 and bool(stone.get("legend", false)): Awards.once("unlucky")
	if model.boss_on():
		var a := Save.area()
		if a == 0 and int(Save.d.boss_tries[0]) == 0: Awards.once("boss:0:first")
		if a == 4 and int(Save.d.boss_tries[4]) == 0: Awards.once("boss:4:first")
		if a == 0 and _sp_move: Awards.once("boss:0:special")
		if a == 1 and int(get_meta("aw_stolen", 0)) == 0: Awards.once("boss:1:greens")
		if a == 1 and int(get_meta("aw_stolen", 0)) == 1: Awards.once("boss:1:one")
		if a == 2 and not has_meta("aw_dragged"): Awards.once("boss:2:hold")

## a move begins: what it is watched for (Awards)
## a move made, `d` its swipe ([rows, columns]; zero: not a swipe — a special tapped): one more step of a secret way, or
## the end of every way begun
func _code_step(d: Vector2i) -> void:
	if _codes == null:
		_codes = [] if (prologue or maiden or hunt_lv >= 0 or model.boss_on()) else Stones.codes_for(model.depth)
	if _codes.is_empty() or _code_won >= 0: return
	if d == Vector2i.ZERO or aw_boost:
		_codes = []
		return
	_codes = _codes.filter(func(c: Dictionary) -> bool: return _code_i < (c.code as Array).size() and (c.code as Array)[_code_i] == d)
	_code_i += 1
	for c: Dictionary in _codes:
		if (c.code as Array).size() == _code_i:
			_code_won = int(c.id)
			_codes = []
			_code_reward()
			return

## the way played whole: a rare geode, the player's if the board is won — set among the goals, done already
func _code_reward() -> void:
	# (26.11, played through: «luck 5» gave a plain stone of tier 1, and the best of 24 rolls no better — a mine's
	# upper depths have no rare stones to give) a stone from the bottom of the farthest mine the player has reached,
	# the dearest of a handful of rolls there; never a legendary: that is not this prize
	var far := Save.reached()
	var deep := Data.depths(far).size() - 1
	var gs := {}
	for n in 16:
		var c := Stones.roll(Save.next_uid(), far, CODE_LUCK, deep)
		if bool(c.get("legend", false)): continue
		c.area = far
		if gs.is_empty() or int(c.get("value", 0)) > int(gs.get("value", 0)): gs = c
	model.bonus.append(gs)
	Sfx.play("reveal", 4)
	Sfx.buzz(60)
	var row: HBoxContainer = hud.find_child("Goals", true, false)
	if row == null: return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var isz := 32 if model.goals.size() <= 2 else 28
	var glow := Data.rarity_color(int(gs.get("tier", 3)))
	var gic := UI.icon(isz, func(ci):
		GemArt.begin(ci, Transform2D.IDENTITY)
		GemArt.goal_icon(ci, "geo", 0, isz, glow)
		GemArt.end(ci))
	if gic.material == null: gic.material = BoardSprites.plain_material()
	gic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(gic)
	var l := UI.label("", 15, UI.figure)
	_goal_tick(l, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", UI.GOOD)
	box.add_child(l)
	row.add_child(box)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.5)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(box): _goal_burst(box)

func _aw_move(r1: int, r2: int) -> void:
	if maxi(r1, r2) >= model.R / 2: _low = true
	_sp_move = false
	_combo_move = false
	var gi := model.goal_index("dark")
	_dark0 = int(model.goals[gi].left) if gi >= 0 else -1

## the board has settled after a move
func _aw_settled() -> void:
	var gi := model.goal_index("dark")
	if _dark0 >= 0 and gi >= 0 and _dark0 - int(model.goals[gi].left) >= 6: Awards.once("lights_out")
	_dark0 = -1

## the canary fell (Shubin's fight): the fight is lost, no moves to buy - the air is gone
func _canary_fell() -> void:
	Sfx.play("lose")
	var price := Data.continue_price(model.continues, Save.area())
	_panel("The canary fell", "The gas outweighed its song and Shubin woke. Fresh air brings the bird round.", [
		["Fresh air · %s coins" % UI.fmt(price), "gold", func():
			if Save.d.coins < price: return
			Save.d.coins -= price
			Save.persist()
			model.continues += 1
			_close_panel()
			Sfx.play("coin")
			await LevelBoss.shubin_revive(self)
			busy = false, Save.d.coins >= price],
		["Give up (−1 life)", "glass", func():
			Save.tick_lives()
			Save.d.streak = 0
			Save.d.in_level = false   # (lost here, not again at the next start)
			Save.d.lives = maxi(0, Save.d.lives - 1)
			if not Save.d.life_at: Save.d.life_at = Save.now_ms()
			Save.persist()
			_close_panel()
			finished.emit({won = false, n = model.n, depth = model.depth, boss = model.boss_on()}), true]])

func _out_of_moves() -> void:
	if maiden:
		await _maiden_end(false)
		return
	Sfx.play("lose")
	var left := 0
	for g in model.goals:
		if g.left > 0: left += 1
	var price := Data.continue_price(model.continues, Save.area())
	var msg := "Goals left: %d.%s %s" % [left, " The specimen will stay in the rock." if not model.find.is_empty() and not model.find.done else "", "Fifteen more seconds?" if _timed else "Five more moves?"]
	_panel("Out of time" if _timed else "Out of moves", msg, [
		["%s%s · %s coins" % ["+15 seconds" if _timed else "+5 moves", " + dynamite" if model.continues >= 1 else "", UI.fmt(price)], "gold", func():
			if Save.d.coins < price: return
			Save.d.coins -= price
			Save.persist()
			if _timed: model.timed += 15.0
			else: model.moves += 5
			model.over = false
			var gift := model.continues >= 1
			model.continues += 1
			_render_moves()
			_close_panel()
			Sfx.play("coin")
			if gift:
				var at := model.give_special("rh" if model.rng.randf() < 0.5 else "rv")
				if at.x >= 0:
					board.refresh()
					fx.flash(at.x, at.y, Color(2.2, 1.6, 0.8), 1.6)
			busy = false, Save.d.coins >= price],
		["Give up (−1 life)", "glass", func():
			Save.tick_lives()
			Save.d.streak = 0
			Save.d.in_level = false   # (lost here, not again at the next start)
			Save.d.lives = maxi(0, Save.d.lives - 1)
			if not Save.d.life_at: Save.d.life_at = Save.now_ms()
			Save.persist()
			_close_panel()
			finished.emit({won = false, n = model.n, depth = model.depth, boss = model.boss_on()}), true]])

func _on_quit() -> void:
	if model.over or busy:
		if not model.over: return
	_panel("Leave the level?", "It counts as a loss and costs a life.", [
		["Leave", "red", func():
			Save.tick_lives()
			Save.d.streak = 0
			Save.d.in_level = false   # (lost here, not again at the next start)
			Save.d.lives = maxi(0, Save.d.lives - 1)
			if not Save.d.life_at: Save.d.life_at = Save.now_ms()
			Save.persist()
			_close_panel()
			finished.emit({won = false, n = model.n, depth = model.depth, boss = model.boss_on()}), true],
		["Keep playing", "green", _close_panel, true]])

# ---------------------------------------------------------------- small UI helpers

# ---------------------------------------------------------------- the looks panel

## `-- level=1 gen depth=6 ui=boss_demo`: the boss' whole show without playing (hits, its turn, a lost board, the end)
func _boss_demo() -> void:
	if model.boss_on(): await LevelBoss.demo(self)

## `-- area=2 level=1 gen depth=9 ui=boss_next`: the next board of the fight comes in now (the Kraken rising, his gulls)
func _boss_next() -> void:
	if not model.boss_on(): return
	busy = true
	await LevelBoss.next_board(self)
	busy = false

## `-- area=2 level=1 gen depth=9 boss_stage=2 ui=eye_swim`: his eye sinks and comes up elsewhere right away
func _eye_swim() -> void:
	if not model.boss_on() or model.eye.is_empty(): return
	busy = true
	model.eye.wait = 0
	await LevelBoss._eye_swim(self)
	busy = false

## `-- maiden ui=maiden_catch [catches=N]`: she is caught N times in a row (a match beside her each turn), for a look
func _maiden_catch() -> void:
	var n := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("catches="): n = int(a.substr(8))
	for i in n:
		if model.over: return
		busy = true
		_mclear = [Vector2i(int(model.maiden.r), int(model.maiden.c))]
		await _after_turn()
		await _wait(0.3)

## `-- area=7 level=1 gen depth=9 ui=shubin_act act=sigh|drift|cough|knock|lose|win|quiet [notes=N gas=N]`: Shubin's
## fight without playing - his act now, the canary silenced by gas in its ring, the bird falling, the lullaby
func _shubin_act() -> void:
	if not model.scale_on(): return
	var act := "sigh"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("act="): act = arg.get_slice("=", 1)
		if arg.begins_with("notes="): model.boss.song.notes = int(arg.get_slice("=", 1))
	busy = true
	match act:
		"quiet", "lose":
			# gas into the canary's ring (and more for the loss)
			var ring := model.cage_ring()
			var n := 3 if act == "quiet" else ring.size()
			for i in n:
				var p: Vector2i = ring[i * 3 % ring.size()]
				if model.G[p.x][p.y]: board.remove_node((model.G[p.x][p.y] as BoardModel.Gem).id)
				model.G[p.x][p.y] = null
				model.GAS[p.x][p.y] = 1
			if act == "lose": model.boss.song.notes = 0
			model.scale_goal()
			board.redraw_under()
			if act == "quiet":
				await LevelBoss.after_turn(self)
			else:
				model.over = true
				await LevelBoss.shubin_lost(self)
				_canary_fell()
		"win":
			model.boss.song.notes = int(model.boss.B.scale.win) + model.gas_count() * 2
			model.scale_goal()
			model.over = true
			await _finale()
			_win()
		_:
			model.boss.k = 0
			model.boss.B.moods = [{every = 1, acts = [act]}, {every = 1, acts = [act]}, {every = 1, acts = [act]}]
			model.boss_plan()
			model.boss.timer = 1
			LevelBoss.show_intent(self)
			await _wait(1.0)
			await LevelBoss.after_turn(self)
	busy = false

## `-- area=3 level=1 gen depth=9 [boss_stage=N] ui=forge_act act=hammer|crucible|forge|bolt|daze`: Brontes acts right away
## (the bolt: charged to one short of full, it strikes after this move; daze: its last charge knocked off)
func _forge_act() -> void:
	if not model.boss_on() or not model.boss.B.act.has("crucible"): return
	var act := "hammer"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("act="): act = arg.get_slice("=", 1)
	if act == "daze":
		# the last charge knocked off the bolt: he reels
		if model.bolt.is_empty(): return
		model.bolt.ch = 1
		await _wait(1.0)
		model.fx = []
		model.run_blast([{t = 0.0, r = int(model.bolt.r), c = int(model.bolt.c), kind = "fx"}])
		_play_fx(model.fx.duplicate(), {})
		return
	if act == "bolt":
		if model.bolt.is_empty(): return
		model.bolt.ch = int(model.boss.B.act.bolt.get("max", 6)) - 1
		model.bolt.cols = model._bolt_cols()
	else:
		model.boss.k = 0
		model.boss.B.stages[model.boss.stage].acts = [act]
		model.boss_plan()
		model.boss.timer = 1
	LevelBoss.show_intent(self)
	await _wait(1.0)
	busy = true
	await LevelBoss.after_turn(self)
	busy = false

func _flower_lab() -> void:
	busy = true
	await LevelBoss.flower_lab(self)
	busy = false

## `-- area=3 level=1 gen depth=5 feat=pot,tube ui=forge_lab`: the forge's pieces struck one after another, to watch
## them move (a crucible knocked twice and spilling, a billet's tip melting back twice, the spilt metal cracked off)
func _forge_lab() -> void:
	busy = true
	await _wait(1.2)
	var blow := func(p: Vector2i) -> void:
		await _resolve([{t = 0.0, r = p.x, c = p.y, kind = "fx"}], [])
		await _wait(0.6)
	var pot := Vector2i(-1, -1)
	for r in model.R:
		for c in model.C:
			if model.POT[r][c] and pot.x < 0: pot = Vector2i(r, c)
	if pot.x >= 0:
		await blow.call(pot)
		await blow.call(pot)
	for tb: Dictionary in model.tubes:
		for i in 2:
			if (tb.cells as Array).is_empty(): break
			await blow.call(tb.cells[(tb.cells as Array).size() - 1])
	for r in model.R:
		for c in model.C:
			if model.LOCK[r][c] == 6 and pot.x >= 0 and absi(r - pot.x) <= 1 and absi(c - pot.y) <= 1:
				await blow.call(Vector2i(r, c))
				break
	busy = false

## `-- area=1 level=1 gen depth=6 ui=boss_raid`: the Mistress' lizards come for the greens right away
func _boss_raid() -> void:
	if not model.boss_on() or not model.boss.B.act.has("lizards"): return
	model.boss.intent = {act = "lizards", cells = model.lizard_marks()}
	model.boss.timer = 1
	LevelBoss.show_intent(self)
	await _wait(0.8)
	busy = true
	await LevelBoss.after_turn(self)
	busy = false

## the stones' set changed in the settings (Chrome.settings): repaint the board in place, no new board, no lost moves
func restyle_board() -> void:
	board.restyle()
	for gb: Dictionary in goal_boxes: (gb.root as Control).queue_redraw()

## a centred card with a title, text and buttons [[label, kind, callable, enabled], ...]; returns its column.
## The drawn kit's window, as Ov.card (it was the old glass plate): slate in a brass-and-iron frame, a brass rule
## under the title, kit buttons (green -> the green plate, gold -> brass, anything else -> dark slate)
func _panel(title_text: String, body_text: String, buttons: Array) -> VBoxContainer:
	for ch in overlay.get_children(): ch.queue_free()
	Sfx.play("open")
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.box("window", 20.0))
	card.custom_minimum_size = Vector2(340, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.add_child(UI.title(title_text, 22))
	v.add_child(Kit.rule(220))
	if body_text != "":
		v.add_child(Ov.text(body_text))
	for b in buttons:
		v.add_child(Ov.btn(b[0], b[1], b[2], b[3]))
	card.add_child(v)
	center.add_child(card)
	overlay.visible = true
	card.scale = Vector2(0.86, 0.86)
	card.modulate.a = 0.0
	card.resized.connect(func(): card.pivot_offset = card.size / 2)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.16)
	return v

func _close_panel() -> void:
	overlay.visible = false
	for ch in overlay.get_children(): ch.queue_free()

## a short note: the overlay's kit toast, low on the screen (it was a glass plate over the goals)
func _toast(text: String) -> void:
	Ov.toast(text)

## test (ui=type_lab): every kind of word over the board at once
func _type_lab() -> void:
	get_tree().create_timer(1.5).timeout.connect(_type_lab)
	_cheer("Brilliant!")
	for i in 5: fx.chain_text(board.cell_center(3.0, 0.8 + i * 1.6), [2, 3, 5, 6, 8][i])
	for i in 4: fx.pop_text(4.6, 1.0 + i * 2.0, "−%d" % [25, 50, 75, 120][i], UI.RUBY, clampi(20 + [25, 50, 75, 120][i] / 6, 24, 38))
	fx.pop_text(6.5, 2.0, "chipped −12%")
	fx.pop_text(6.5, 6.0, "+3", Kit.CREAM, UI.FIGURE)

func _cheer(text: String) -> void:
	var vp := get_viewport_rect().size
	var l := UI.brass(text, 30, Vector2(vp.x, 50))
	hud.add_child(l)
	# over the board's first rows, not its middle
	l.position = Vector2(0, board.global_position.y + board.cell_center(0.5, 0).y - 25.0)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.3, 0.3)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2(1.1, 1.1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)

## the win: the mine answers — gold sparks fly up off the board and drift down, while dust and grit sift from the
## roof (the old coloured confetti did not belong underground)
func _victory_fx() -> void:
	var vp := get_viewport_rect().size
	var soft := GradientTexture2D.new()
	var sg := Gradient.new()
	sg.set_color(0, Color(1, 1, 1, 1))
	sg.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = sg
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	# soft dust from the roof
	var dust := _victory_emitter(Vector2(vp.x / 2, -10), Vector2(vp.x / 2, 6), 70, 2.8, 0.5)
	dust.texture = soft
	dust.gravity = Vector2(0, 40)
	dust.initial_velocity_min = 10
	dust.initial_velocity_max = 50
	dust.direction = Vector2(0, 1)
	dust.spread = 25
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.6
	dust.color_ramp = _ramp([Color(0.62, 0.52, 0.4, 0.0), Color(0.62, 0.52, 0.4, 0.6), Color(0.5, 0.42, 0.33, 0.0)])
	# grit falling with it, faster, not spinning like paper
	var grit := _victory_emitter(Vector2(vp.x / 2, -10), Vector2(vp.x / 2, 6), 40, 1.8, 0.6)
	grit.gravity = Vector2(0, 700)
	grit.initial_velocity_min = 20
	grit.initial_velocity_max = 90
	grit.direction = Vector2(0, 1)
	grit.spread = 10
	grit.scale_amount_min = 1.5
	grit.scale_amount_max = 3.5
	grit.color_ramp = _ramp([Color("#8a7660"), Color("#5e4e3e"), Color(0.37, 0.31, 0.24, 0.0)])
	# gold sparks thrown up off the board, then sinking and going out
	var sparks := _victory_emitter(Vector2(vp.x / 2, vp.y * 0.52), Vector2(vp.x * 0.38, vp.y * 0.18), 90, 1.6, 0.8)
	sparks.texture = soft
	sparks.gravity = Vector2(0, 180)
	sparks.initial_velocity_min = 80
	sparks.initial_velocity_max = 260
	sparks.direction = Vector2(0, -1)
	sparks.spread = 40
	sparks.damping_min = 40
	sparks.damping_max = 90
	sparks.scale_amount_min = 0.25
	sparks.scale_amount_max = 0.6
	sparks.color_ramp = _ramp([Color(1.0, 0.93, 0.6, 1.0), Color(1.0, 0.72, 0.25, 0.9), Color(0.85, 0.4, 0.1, 0.0)])

func _victory_emitter(at: Vector2, ext: Vector2, amount: int, life: float, burst: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = at
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = ext
	p.amount = amount
	p.one_shot = true
	p.explosiveness = burst
	p.lifetime = life
	hud.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)
	return p

func _ramp(cols: Array[Color]) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, cols[0])
	g.set_color(1, cols[cols.size() - 1])
	for i in range(1, cols.size() - 1):
		g.add_point(i / float(cols.size() - 1), cols[i])
	return g

# ---------------------------------------------------------------- the prologue (docs/onboarding.md, first entry)

## the very first board: a cave-in at the mouth of a shaft, sand rubble overhead, a lantern beyond it. Easy, a few
## colours, moves to spare; no find, no boss. Won, the camera rises through the mine to the one holding the lantern
const PROLOGUE := {
	prologue = true, gen = true, colors = 4, moves = 40, goals = [["rock"]],
	map = "##rrrr##|#rrrrrr#|#rr..rr#|#......#|........|........|........|........",
}

## the Fire Maiden's chase (docs/fire-maiden.md): no losing - catch her five times or run out of moves, the gold is
## yours either way; opened by the achievement Where She Danced, once a week
## 18 moves (sim_maiden): a player who goes for her catches all five in about 11, a careless one two or three
const MAIDEN := {maiden = true, gen = true, colors = 5, moves = 18, goals = [["maiden"]],
	map = ".........|.........|.........|.........|.........|.........|.........|.........|........."}
const MAIDEN_BG := "res://assets/maiden/bg.png"
const MAIDEN_COIN := 40    # coins for each gold stone broken

## after a move: a match beside her catches her (she flinches, scatters gold, leaps far off); else she leaps on to a
## marked cell and the stone there turns to gold
func _maiden_turn() -> void:
	if not _mclear.is_empty(): model.dead_cells.append_array(_mclear)    # (ui=maiden_catch)
	_mclear = []
	var after := model.maiden_after()
	if after.is_empty(): return
	var gold: Array = after.get("gold", [])
	var gi := model.goal_index("maiden")
	if bool(after.caught):
		goal_boxes[gi].shown = int(model.goals[gi].left)
		_render_goal(gi)
		if int(model.goals[gi].left) <= 0: _goal_burst(goal_boxes[gi].root)
		Sfx.play("mdn_caught")
		Sfx.buzz(40)
		fx.hitstop(0.06)
		maiden.giggle()
		await maiden.caught()
		for id in gold: _gild_node(int(id), true)
		if int(model.goals[gi].left) <= 0: return
		maiden.marks = []
		await maiden.hop(Vector2i(int(model.maiden.r), int(model.maiden.c)), 0.7)
		maiden.marks = model.maiden.marks
		return
	var res: Dictionary = after.hop
	for id in res.cooled: _gild_node(int(id), false)
	if Vector2i(res.to).x >= 0:
		maiden.marks = []
		Sfx.play("mdn_hop")
		await maiden.hop(res.to)
		Sfx.play("mdn_land")
		_gild_node(int(res.gold), true)
		var to: Vector2i = res.to
		fx.sparkle(to.x, to.y, Color(2.2, 1.7, 0.6), 12)
	maiden.marks = res.marks

## a stone turns to gold (or cools back): its node redrawn with the ore's veins
func _gild_node(id: int, on: bool) -> void:
	var n: GemNode = board.nodes.get(id)
	if n == null: return
	n.ore = "ore" if on else ""
	n._ore_glow(n.ore_kind())
	n.queue_redraw()

## the chase is over: she laughs and runs off; the gold broken is paid in coins, all five catches leave a find
func _maiden_end(all: bool) -> void:
	model.over = true
	busy = true
	Sfx.play("win" if all else "mdn_caught")
	maiden.giggle(9)
	await maiden.run_away()
	var gold := int(model.mined.ore)
	var coins := gold * MAIDEN_COIN
	var stone := {}
	if all: stone = Stones.maiden_gold(Save.next_uid())
	finished.emit({won = true, maiden = true, n = model.n, caught = BoardModel.MAIDEN_CATCH - int(model.goals[model.goal_index("maiden")].left),
		gold = gold, coins = coins, stone = stone, bonus = [], mined = model.mined.duplicate(), boss = false, prologue = false})

# ---------------------------------------------------------------- the plesiosaur's hunt
## the fight for the find he swallowed (BoardModel.gulp): no count of moves, no goals but one - knock the find's light
## back up his neck and out of his mouth
const GULP := {gulp = true, gen = true, colors = 5, moves = 99, goals = [["gulp"]],
	map = ".........|.........|.........|.........|.........|.........|.........|.........|........."}
const GULP_BG := "res://assets/boss/kraken/bg.png"     # the cove's dark water (the Kraken's grotto): he lives there too

## after a move: the knock (stones cleared beside the lump), the climb to the next board if it went past this one's
## top, his bite if it is due, the lump's slip (and the fall to the board below); true once the hunt is over
func _gulp_turn() -> bool:
	var a := model.gulp_after()
	if a.is_empty(): return false
	var B: Dictionary = a.bite
	var climbed := int(a.moved) > 0
	if int(a.push) > 0:
		gulp_view.knock(bool(a.harpoon), int(a.push))
		Sfx.play("special" if a.harpoon else "pop", 3)
		Sfx.buzz(45 if a.harpoon else 15)
		if a.harpoon:
			fx.shake = maxf(fx.shake, 8.0)
			fx.hitstop(0.05)
		# (past the top end: on out of this board's neck - into the next board, or his mouth)
		var past: bool = bool(a.won) or (climbed and B.is_empty())
		await gulp_view.move_lump(gulp_view._f0 + 0.5 if past and not bool(a.won) else float(a.to))
	if bool(a.won) and B.is_empty():
		await _gulp_end(true)
		return true
	if not B.is_empty():
		Sfx.play("rumble")
		await gulp_view.bite(B.cells, bool(B.choke), func() -> void:
			for id in B.ids: board.remove_node(int(id))
			Sfx.play("boom" if B.choke else "bad")
			Sfx.buzz(70 if B.choke else 35)
			fx.shake = maxf(fx.shake, 14.0 if B.choke else 9.0)
			fx.hitstop(0.06))
		if not bool(B.choke) and not bool(B.get("miss", false)):
			for p: Vector2i in B.hit: fx.debris(p.x, p.y, Color("#9a8a78"), 8)
			Sfx.play("rockfall")
		elif bool(B.get("miss", false)): _toast("He snapped at nothing")
		board.refresh()
		board.redraw_under()
		await board.animate_collapse(model.collapse())
		await _resolve([], [])
		model.dead_cells = []
		if bool(a.won):
			await _gulp_end(true)
			return true
		if climbed: await gulp_view.move_lump(gulp_view._f0 + 0.5)
	if int(a.moved) != 0:
		# another board of his neck: up (the pebbles there laid) or back down
		if not climbed: await gulp_view.move_lump(gulp_view._f1 - 0.5, 0.4)
		Sfx.play("rise" if climbed else "lose")
		Sfx.buzz(60)
		fx.shake = maxf(fx.shake, 10.0)
		await gulp_view.restage(climbed)
		board.sea_over.queue_redraw()        # (the tide is the belly board's only)
		board.refresh()
		_gulp_rocks(a.rocks)
		_toast(["His belly", "Up his neck", "His throat: the mouth is near"][clampi(int(a.stage), 0, 2)] if climbed else "It slipped back down")
	else:
		if bool(a.gulped):
			# left alone too long: he swallows
			Sfx.play("sea_gulp")
			Sfx.buzz(50)
			gulp_view.gulp_down()
		await gulp_view.move_lump(float(a.at), 0.45)
	if not (a.kelp as Array).is_empty():
		# kelp lashes out of the water onto the stones (BoardView.kelp_in: each grows round its stone)
		board.kelp_grow(a.kelp)
		Sfx.play("sea_rush")
	if not (a.flood as Array).is_empty():
		# the water climbs a row
		board.tide_rise(a.flood)
		Sfx.play("kr_tide")
		Sfx.buzz(20)
	gulp_view.warn = int(a.idle) >= int(model.gulp.cfg.idle) - 1 and int(model.gulp.cfg.idle) > 0
	gulp_view.set_mark(model.gulp.bite.cells, int(model.gulp.bite.left))
	if not (a.mark as Array).is_empty():
		Sfx.play("hiss")
		# the first bite marked: what it is, and what to do about it
	if bool(a.lost):
		await _gulp_end(false)
		return true
	if not model.has_moves():
		model.shuffle()
		board.animate_shuffle()
	return false

## a hunt level's kelp spreading after a move: it lashes round its new stones, the goal's count grows
func _kelp_turn() -> void:
	var cells := model.kelp_turn()
	if cells.is_empty(): return
	board.kelp_grow(cells)
	Sfx.play("sea_rush")
	var gi := model.goal_index("crust")
	if gi >= 0:
		goal_boxes[gi].shown = int(model.goals[gi].left)
		_render_goal(gi)

## pebbles laid on the neck's cells (BoardModel._gulp_rocks): the stones there go, the rock shows
func _gulp_rocks(rocks: Array) -> void:
	if rocks.is_empty(): return
	for e: Array in rocks:
		board.remove_node(int(e[1]))
		var p: Vector2i = e[0]
		fx.debris(p.x, p.y, Color("#9a8a78"), 8)
	board.refresh()
	board.redraw_under()
	Sfx.play("rockfall")

## the hunt is over: the find flies out of his mouth, or goes down for good (this time)
func _gulp_end(won: bool) -> void:
	model.over = true
	busy = true
	Save.d.in_level = false
	if won:
		Sfx.play("win")
		Sfx.buzz(90)
		fx.shake = maxf(fx.shake, 16.0)
		await gulp_view.spit()
	else:
		Sfx.play("lose")
		await gulp_view.swallow()
	finished.emit({won = won, gulp = true, n = model.n, coins = 0, stone = {}, bonus = [], mined = {iron = 0, ore = 0}, boss = false, prologue = false})

const PROLOGUE_BG := "res://assets/ui/level_bg/prologue.png"

## the lantern's light over the rubble: a warm glow from above the board
func _light_up() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
	g.add_point(0.4, Color(1.0, 0.72, 0.32, 0.45))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.6, 0.2, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	# from the middle out to the edge's midpoints: the corners and edges are clear (from the top edge they were not -
	# its bright cut showed as a rectangle behind the lantern)
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 256
	gt.height = 256
	_rubble = maxi(1, _rubble_left())
	_light = TextureRect.new()
	_light.texture = gt
	_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_light)
	_lamp = KitLantern.new(64.0)
	_lamp.position = Vector2(board.size.x / 2, -78.0)
	holder.add_child(_lamp)
	# its chain runs up out of the screen: from the edge, not from nowhere
	_lamp.reach_top((holder.get_global_transform_with_canvas().affine_inverse() * Vector2.ZERO).y)
	_light_tick()

## nearer and brighter as the rubble goes; it flickers like a flame
func _light_tick() -> void:
	var done := 1.0 - clampf(float(_rubble_left()) / float(_rubble), 0.0, 1.0)
	var w := board.size.x * (1.0 + 0.6 * done)
	var h := board.size.y * (0.8 + 0.9 * done)
	_light.size = Vector2(w, h)
	# the glow's middle under the lantern, sinking into the board as the way clears
	_light.position = Vector2((board.size.x - w) / 2, -40.0 + 0.25 * board.size.y * done - h / 2)
	var flick := 0.92 + 0.08 * sin(Time.get_ticks_msec() / 1000.0 * 9.0) * sin(Time.get_ticks_msec() / 1000.0 * 3.7)
	_light.modulate.a = (0.55 + 0.45 * done) * flick

func _rubble_left() -> int:
	for gl in model.goals:
		if String(gl.k) == "rock": return int(gl.left)
	return 0
