class_name Home
extends Control
## The home screen: the mine in cross-section fills the phone, with the mine's name on the sky,
## the task and Play buttons over the dark rock and the tab bar at the bottom.
## Tapping a horizon picks the depth to dig at; a locked one leads to the depot.

signal play(n: int, pre: Array, dl: int)
signal go(screen: String)

var ui_root: VBoxContainer
const COPPER_VIEW := "res://scripts/screens/mine_view_copper.gd"
const SEA_VIEW := "res://scripts/screens/mine_view_sea.gd"
const FIRE_VIEW := "res://scripts/screens/mine_view_fire.gd"
const ICE_VIEW := "res://scripts/screens/mine_view_ice.gd"
const WEB_VIEW := "res://scripts/screens/mine_view_web.gd"
const BARROW_VIEW := "res://scripts/screens/mine_view_barrow.gd"
const SEAM_VIEW := "res://scripts/screens/mine_view_seam.gd"
var _views := {}            # area -> its drawn mine
var view: MineView          # the drawn mine (Old Adit), scrolled with a finger
var scroll := -1.0          # how far the drawn mine is scrolled down, screen units (-1: not placed yet)
static var start_scroll := -1.0   # a test key puts the first view here (-- scroll=N)
## the prologue's gift: pyrites picked by eye (`-- find_seeds=pyrite,1500`, then `reveal=<seed>`), each as `reveal` rolls it
static var rise := false    # just dug out of the prologue's cave-in: the mine is seen from its bottom up to the guide
static var dive := 0.0      # a test key for the trailer (-- dive=S): no chrome, the camera falls from the sky to the bottom in S s
var _vel := 0.0             # the drawn mine's fling after the finger lets go, screen units a second
var _track: Array = []      # the last few [time, y] of the finger, for the fling speed
var _glide: Tween
var _press := Vector2.ZERO
var _press_scroll := 0.0
var _dragging := false
var _down := false
var _top_shade: TextureRect
var _tasks: Button         # the Next plate (the first-time note points at it)
var _row: Control           # the Play / next-depth row: the level window keeps clear of it
var rail: AwardsRail        # the awards waiting to be claimed, down the right edge
var _bar: Control           # the top bar (a claimed award's coins fly to it)
var _sheet: Awards        # an award's sheet open over the mine (from the rail)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color("#0b0f17")
	bg.size = get_viewport_rect().size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# the drawn mine of each area that has one: Old Adit (MineView) and, once its screen exists, Copper Mountain
	# (CopperView in mine_view_copper.gd - extends MineView, so Home talks to it the same way)
	if MineView.available():
		_views[0] = MineView.new()
	if ResourceLoader.exists(COPPER_VIEW):
		var cv: MineView = (load(COPPER_VIEW) as GDScript).new()
		if cv.has_method("available_here") and cv.call("available_here"):
			_views[1] = cv
		else:
			cv.free()
	# Whalebone Cove (SeaView in mine_view_sea.gd, the same way)
	if ResourceLoader.exists(SEA_VIEW):
		var sv: MineView = (load(SEA_VIEW) as GDScript).new()
		if sv.has_method("available_here") and sv.call("available_here"):
			_views[2] = sv
		else:
			sv.free()
	# Fire Horizon (FireView in mine_view_fire.gd, the same way)
	if ResourceLoader.exists(FIRE_VIEW):
		var fv: MineView = (load(FIRE_VIEW) as GDScript).new()
		if fv.has_method("available_here") and fv.call("available_here"):
			_views[3] = fv
		else:
			fv.free()
	# Proval (IceView in mine_view_ice.gd, the same way)
	if ResourceLoader.exists(ICE_VIEW):
		var iv: MineView = (load(ICE_VIEW) as GDScript).new()
		if iv.has_method("available_here") and iv.call("available_here"):
			_views[4] = iv
		else:
			iv.free()
	# Spider Hollow (WebView in mine_view_web.gd, the same way) - a mine of its own, outside the first arc's chain
	if ResourceLoader.exists(WEB_VIEW):
		var wv: MineView = (load(WEB_VIEW) as GDScript).new()
		if wv.has_method("available_here") and wv.call("available_here"):
			_views[5] = wv
		else:
			wv.free()
	# Deathless Barrow (BarrowView in mine_view_barrow.gd, the same way) - Koschei's, a second mine of its own
	if ResourceLoader.exists(BARROW_VIEW):
		var bv: MineView = (load(BARROW_VIEW) as GDScript).new()
		if bv.has_method("available_here") and bv.call("available_here"):
			_views[6] = bv
		else:
			bv.free()
	# Whispering Seam (SeamView in mine_view_seam.gd, the same way) - Shubin's and the canary's, a third mine of its own
	if ResourceLoader.exists(SEAM_VIEW):
		var sv: MineView = (load(SEAM_VIEW) as GDScript).new()
		if sv.has_method("available_here") and sv.call("available_here"):
			_views[7] = sv
		else:
			sv.free()
	for a in _views:
		var mv: MineView = _views[a]
		mv.visible = false
		add_child(mv)
	view = _views.get(ai(), _views.get(0))
	if view:
		# the name and the plaques stay readable over the mine as it scrolls under them
		_top_shade = TextureRect.new()
		var gt := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0.03, 0.04, 0.07, 0.92))
		gr.set_color(1, Color(0.03, 0.04, 0.07, 0.0))
		gr.add_point(0.55, Color(0.03, 0.04, 0.07, 0.7))
		gt.gradient = gr
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		_top_shade.texture = gt
		_top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_shade.size = Vector2(get_viewport_rect().size.x, 190 + UI.safe_top())
		_top_shade.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(_top_shade)
	_dust()
	rail = AwardsRail.new()
	add_child(rail)
	rail.claim.connect(_open_award)
	render()

func ai() -> int:
	return Save.area()

func dl_sel() -> int:
	return mini(int(Save.d.depth_sel[ai()]), int(Save.d.depth[ai()]))

func render() -> void:
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	if _views.has(ai()) and view != _views[ai()]:
		view = _views[ai()]
		scroll = -1.0
	for a in _views:
		(_views[a] as MineView).visible = false
	var drawn := uses_view()
	if view:
		view.visible = drawn
		_top_shade.visible = drawn
		if _dust_p: _dust_p.visible = not drawn
	if drawn:
		view.scale = Vector2.ONE * (vp.x / 1536.0)
		view.setup(ai())
		if scroll < 0:
			# the depth being dug a little below the middle of the screen
			scroll = view.band_y(dl_sel()) * view.scale.y - vp.y * 0.45
			if start_scroll >= 0: scroll = start_scroll
		_scroll_to(scroll)
		if view.focus_y >= 0.0:
			_glide_to(view.focus_y * view.scale.y - vp.y * 0.45)
		# an event asked for from the admin: glide to where it happens (the mines that say where)
		if MineView.force_event != "" and view.has_method("event_y"):
			var ey: float = view.call("event_y", MineView.force_event)
			if ey >= 0.0: _glide_to(ey * view.scale.y - vp.y * 0.45)
	# the awards waiting to be claimed at the right edge, under the gear (not in the trailer's dive or the prologue's rise)
	rail.visible = not rise and dive <= 0.0
	rail.position = Vector2(vp.x - 10.0 - AwardsRail.D, 62.0 + UI.safe_top())
	if rail.visible: rail.refresh()
	if ui_root:
		ui_root.queue_free()
	ui_root = VBoxContainer.new()
	ui_root.size = vp
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_theme_constant_override("separation", 0)
	add_child(ui_root)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]: pad.add_theme_constant_override("margin_" + side, 12)
	pad.add_theme_constant_override("margin_top", 10 + int(UI.safe_top()))
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ui_root.add_child(pad)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	pad.add_child(col)
	var bar := Chrome.top_bar()
	_bar = bar
	col.add_child(bar)
	col.add_child(Kit.hanging(Kit.title_plate(String(Data.AREAS[ai()].n)), bar))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(fill)
	# one row at the bottom, as in a mobile match-three: the big Play, the mine's progress beside it
	var row := HBoxContainer.new()
	_row = row
	row.add_theme_constant_override("separation", 10)
	var play := _play_button()
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.size_flags_stretch_ratio = 0.9
	row.add_child(play)
	var task := _tasks_button()
	_tasks = task
	task.set_meta("coach_cham", 10.0)   # (the plate's cut corners: a tip's hole of its shape — Coach)
	task.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(task)
	col.add_child(row)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 10)
	gap2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap2)
	ui_root.add_child(Chrome.nav_bar("home", func(id: String): go.emit(id)))
	_coach_test.call_deferred()
	if drawn:
		# the scroll's floor depends on where the Play row ends up: settle it again once the row is laid out
		(func(): _scroll_to(scroll)).call_deferred()
		if rise:
			rise = false
			_rise()
		elif _gift_owed():
			# (the game was closed on the gift's card before it was taken: he comes with it again)
			_rise()
		elif dive > 0.0:
			_dive()
		else:
			_ore_to_bar()
			# the guide has his say once what changed has played out
			_guide_later(3.6 if view.focus_y >= 0.0 or not MineView.last_result.is_empty() else 1.0)

## (22.11) after a won level the ore and iron it dug leave its depth for the bar: the kit's own icons rise out of the
## working face in arcs, one by one, into their capsules, and the numbers there count up as they land (they start at
## what there was before the level). Was the other way about — plain dots dropping from the top into the depth
func _ore_to_bar() -> void:
	var r: Dictionary = view._react if view else {}
	if r.is_empty() or not bool(r.get("won", false)) or not is_instance_valid(_bar): return
	var got := {iron = int(r.get("iron", 0)), ore = int(r.get("ore", 0))}
	if got.iron + got.ore <= 0: return
	var caps: Dictionary = _bar.get_meta("caps", {})
	var labels := {}
	var shown := {}
	for kind: String in ["iron", "ore"]:
		var cap := caps.get(kind) as Control
		if cap == null: return
		labels[kind] = cap.get_child(1) as Label
		shown[kind] = (int(Save.d.fe) if kind == "iron" else int(Save.d.ore)) - int(got[kind])
		(labels[kind] as Label).text = UI.fmt(int(shown[kind]))
	var bar := _bar
	# (the mine rides to the depth first, the crew cheers)
	await get_tree().create_timer(1.3).timeout
	var lay := CanvasLayer.new()
	lay.layer = 6
	add_child(lay)
	# one icon per few lumps (no more than 9 of a kind), each carrying its share of the count
	var flights: Array = []
	for kind: String in ["iron", "ore"]:
		var n := mini(int(got[kind]), 9)
		for i in n:
			var share := int(got[kind]) / n + (1 if i < int(got[kind]) % n else 0)
			flights.append([kind, share])
	# iron and ore by turns
	var mixed: Array = []
	var irn := flights.filter(func(f: Array) -> bool: return f[0] == "iron")
	var ore := flights.filter(func(f: Array) -> bool: return f[0] == "ore")
	for i in maxi(irn.size(), ore.size()):
		if i < ore.size(): mixed.append(ore[i])
		if i < irn.size(): mixed.append(irn[i])
	var at := Vector2.ZERO
	for i in mixed.size():
		if not is_inside_tree() or not is_instance_valid(bar): break
		var kind: String = mixed[i][0]
		var share: int = mixed[i][1]
		if view and view._react.has("at"): at = view._react.at
		var from := view.get_global_transform_with_canvas() * at if at != Vector2.ZERO else get_viewport_rect().size * Vector2(0.5, 0.6)
		var cap := caps[kind] as Control
		var to := cap.get_global_transform_with_canvas() * Vector2(15, 18)
		var ic := TextureRect.new()
		ic.texture = Kit.tex("icons/" + Kit.res_name(kind))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.size = Vector2(30, 30)
		ic.pivot_offset = Vector2(15, 15)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = from - Vector2(15, 15) + Vector2(randf_range(-26, 26), randf_range(-8, 8))
		ic.scale = Vector2(0.3, 0.3)
		lay.add_child(ic)
		var p0 := ic.position
		var p2 := to - Vector2(15, 15)
		# a curve out of the face: up and to a side, then into the capsule
		var p1 := Vector2(lerpf(p0.x, p2.x, 0.3) + randf_range(-90, 90), minf(p0.y, p2.y) + (p0.y - p2.y) * 0.35)
		var dur := clampf((p2 - p0).length() / 900.0, 0.55, 0.95)
		var tw := ic.create_tween()
		tw.tween_property(ic, "scale", Vector2(1.15, 1.15), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(u: float) -> void:
			ic.position = p0.lerp(p1, u).lerp(p1.lerp(p2, u), u)
			ic.scale = Vector2.ONE * lerpf(1.15, 0.8, u)
			ic.rotation = sin(u * PI) * 0.4, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			ic.queue_free()
			if not is_instance_valid(bar): return
			shown[kind] = int(shown[kind]) + share
			var l := labels[kind] as Label
			if is_instance_valid(l): l.text = UI.fmt(int(shown[kind]))
			cap.pivot_offset = cap.size / 2
			var bt := cap.create_tween()
			bt.tween_property(cap, "scale", Vector2(1.08, 1.08), 0.06)
			bt.tween_property(cap, "scale", Vector2.ONE, 0.12)
			Sfx.play("coin"))
		await get_tree().create_timer(0.11).timeout
	await get_tree().create_timer(1.2).timeout
	lay.queue_free()

## an award's medallion at the edge (AwardsRail): its sheet over the mine screen, as in the awards' list — what it
## was for, what it gives, the Claim button (the seal, the coins to the bar, the geode); closed, the rail and the bar
## are laid out again
func _open_award(nm: String) -> void:
	if is_instance_valid(_sheet): return
	for e: Dictionary in Awards.LIST:
		if String(e.n) != nm or Awards._state(e) != "ready": continue
		Sfx.play("open")
		_sheet = Awards.sheet_over(self, e, _bar)
		_sheet.go.connect(func(id: String): go.emit(id))
		_sheet.closed.connect(func(): if is_inside_tree(): render.call_deferred())
		return

## what stands between the shaft and its next depth: the job of the deepest open depth (paid in the mine's own ore),
## then the drill (iron + coins). At the last depth only its job is left, then the next mine.
## Returns {k (deepest open), job [id, text, cost] or [], job_done, last, tool, fe, coins}
func next_step() -> Dictionary:
	var a := ai()
	var A: Dictionary = Data.AREAS[a]
	var k: int = Save.d.depth[a]
	var last: bool = k >= Data.depths(a).size() - 1
	var job: Array = A.tasks[k] if k < A.tasks.size() else []
	var out := {k = k, job = job, job_done = job.is_empty() or job[0] in Save.d.built[a], last = last, tool = "", fe = 0, coins = 0}
	if not last:
		var D: Dictionary = Data.depth(a, k + 1)
		out.tool = String(D.tool)
		out.fe = int(D.drill[0])
		out.coins = Data.drill_coins(a, int(D.drill[1]))
	return out

func _tasks_button() -> Button:
	var a := ai()
	var st := next_step()
	var all_done: bool = st.last and st.job_done
	var boss := _boss_waits()
	if all_done: return _done_button(a, boss)
	# the green button's slate twin (the same brass rim and end rivets). (22.11) The building icon beside the heading, not
	# down the left: the ticks get the whole width — with the icon on the left a big drill price ("24.6k") ran off the plate
	var b := Kit.button("", "btn_dark", 14, 0.0)
	b.custom_minimum_size = Vector2(0, 70)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := "Last depth" if st.last else "Next: %d m" % Data.depth_m(a, int(st.k) + 1)
	var hr := HBoxContainer.new()
	hr.alignment = BoxContainer.ALIGNMENT_CENTER
	hr.add_theme_constant_override("separation", 5)
	hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bi := Kit.icon("build", 20)
	bi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hr.add_child(bi)
	hr.add_child(Kit.label(head, 13, UI.display, Kit.AMBER))
	v.add_child(hr)
	# the ticks in one line, centred: job · iron · coins (each met one a tick, not "52/52")
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# (24.12, the user: the ore said 44/44 beside the others' ticks. A tick once there is enough, as they have; and it counts
	# what is left to pay - with a step built, "29/44" said too little where 29 was all it still took)
	var due := _ore_due(st)
	var ore_ok: bool = int(Save.d.ore) >= due
	h.add_child(_tick("ore", "✓" if ore_ok else "%d/%d" % [int(Save.d.ore), due], ore_ok))
	if not st.last:
		var fe_ok: bool = Save.d.fe >= int(st.fe)
		h.add_child(_tick("iron", "✓" if fe_ok else "%d/%d" % [mini(Save.d.fe, int(st.fe)), int(st.fe)], fe_ok))
		h.add_child(_tick("coin", "✓" if Save.d.coins >= int(st.coins) else UI.fmt(int(st.coins)), Save.d.coins >= int(st.coins)))
	v.add_child(h)
	b.add_child(v)
	b.pressed.connect(_open_next)
	# (24.12, the user: went on digging the same depth with the price of the next one already in hand)
	if next_paid(st):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/plate_glint.gdshader")
		b.material = m
		b.resized.connect(func(): m.set_shader_parameter("size", b.size))
	return b

## what this depth's job still takes in ore: the steps not built yet
func _ore_due(st: Dictionary) -> int:
	if st.job_done: return 0
	var cost := int(st.job[2])
	return cost - ceili(cost * MineView.job_step(ai(), String(st.job[0])) / float(MineView.job_steps(ai())))

## the whole way on is paid for: what is left of this depth's job in ore, the drill's iron and coins (on the last depth
## the job alone - the boss is behind it)
func next_paid(st: Dictionary) -> bool:
	return int(Save.d.ore) >= _ore_due(st) and (st.last or (int(Save.d.fe) >= int(st.fe) and int(Save.d.coins) >= int(st.coins)))

## everything built: where to go from here, in the Level button's own shape — a mark on the left, the name big, a line under it
## (24.12, the user: it kept the building's icon and a small pink name). The boss: his sign, on the ruby of the Fight button
func _done_button(a: int, boss: bool) -> Button:
	var B: Dictionary = Data.AREAS[a].get("boss", {})
	var b := Kit.button("", "btn_ruby" if boss else "btn_dark", 20, 0.0)
	b.custom_minimum_size = Vector2(0, 70)
	var pic := Kit.icon("map" if Data.has_next(a) else "collection", 34)
	var big := "Next mine" if Data.has_next(a) else "The tale" if a == Data.CHAIN - 1 else "All built"
	var small: String = String(Data.AREAS[a + 1].n) if Data.has_next(a) else "Mine fitted out"
	if boss:
		pic.texture = load("res://assets/atlas/emblem_%s.png" % B.id)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		big = String(B.n)
		small = "Boss · %d m" % int(B.m)
	var d := 46.0 if boss else 34.0
	pic.size = Vector2(d, d)
	pic.position = Vector2(34.0 - d / 2, 35.0 - d / 2)
	b.add_child(pic)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 58
	v.offset_right = -14
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t: Array in [[big, UI.FIGURE, UI.display, Kit.ON_GREEN if boss else Kit.CREAM], [small, UI.NOTE, UI.body_bold, Color("#f0c8c4") if boss else Kit.DIM]]:
		var l := Kit.label(t[0], t[1], t[2], t[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		_fit_text(l, t[1], v)
	b.add_child(v)
	b.pressed.connect(_open_next)
	return b

## one requirement: its badge and how far along it is, green once met
func _tick(kind: String, text: String, ok: bool) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 1)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Kit.res_icon(kind, 15)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	if text == "✓":
		var ck := Kit.icon("check", 13)
		ck.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ck)
	else:
		h.add_child(Kit.label(text, 11, UI.body_bold, UI.GOOD if ok else Kit.CREAM))
	return h

func _play_button() -> Button:
	var n: int = Save.d.level
	var def := LevelGen.current(dl_sel())
	# the drawn kit's green plate: the brass play mark on the left, the level and its moves beside it
	var b := Kit.button("", "btn_green", 20, 0.0)
	b.custom_minimum_size = Vector2(0, 70)
	var pi := Kit.icon("play", 28)
	pi.size = Vector2(28, 28)
	pi.position = Vector2(21, 21)
	b.add_child(pi)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 52        # (clear of the play mark, 21..49)
	v.offset_right = -20       # (clear of the plate's brass rim and its rivet)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Kit.label("Level %d" % n, UI.TITLE, UI.display, Kit.ON_GREEN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_fit_text(t, UI.TITLE, v)
	var bits := (["rich"] if def.get("rich", false) else []) + (["streak %d" % Save.d.streak] if Save.d.streak >= 2 else [])
	if bits:
		var s := Kit.label(UI.sentence(" · ".join(bits)), UI.TINY, UI.body_bold, Color("#d8f0c8"))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
		_fit_text(s, UI.TINY, v)
	b.add_child(v)
	b.pressed.connect(_on_play)
	return b

## a line that must stay inside its plate: it does not widen the plate, and when the plate is too narrow for it at
## `top` points (a long level number, "rich vein! · streak 43"), its font shrinks until it fits `room`
static func _fit_text(l: Label, top: int, room: Control) -> void:
	l.clip_text = true
	var fit := func() -> void:
		var w := room.size.x
		if w <= 0.0 or not is_instance_valid(l): return
		var f: Font = l.get_theme_font("font")
		var pt := top
		while pt > 8 and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x + 6.0 > w: pt -= 1
		l.add_theme_font_size_override("font_size", pt)
	room.resized.connect(fit)
	fit.call_deferred()

# ---------------------------------------------------------------- input on the picture

## the drawn mine is used where its pictures exist (Old Adit, for now)
func uses_view() -> bool:
	return view != null and _views.has(ai()) and _views[ai()] == view

## a smooth ride of the drawn mine to a scroll position (the finger stops it)
func _glide_to(v: float) -> void:
	if _glide: _glide.kill()
	_vel = 0.0
	_glide = create_tween()
	_glide.tween_method(_scroll_to, scroll, v, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _process(dt: float) -> void:
	if view == null or not uses_view() or _down or absf(_vel) < 1.0:
		return
	var was := scroll
	_scroll_to(scroll - _vel * dt)
	_vel *= exp(-3.2 * dt)
	if absf(_vel) < 25.0 or scroll == was:
		_vel = 0.0

func _scroll_to(v: float) -> void:
	var vp := get_viewport_rect().size
	# the last depth can come all the way up above the Play row and the tab bar (whatever they measure on this phone)
	var below := 230.0
	if is_instance_valid(_row) and _row.is_inside_tree() and _row.size.y > 0.0:
		below = vp.y - _row.get_global_rect().position.y + 8.0
	elif is_instance_valid(_row):
		_scroll_to.call_deferred(v)      # the row is laid out next frame: settle the limit then
	scroll = clampf(v, 0.0, maxf(0.0, view.content_height() + below - vp.y))
	view.position = Vector2(0, -scroll)

func _gui_input(e: InputEvent) -> void:
	if uses_view(): _view_input(e)

## test key (-- ui=demo_build): the next step of the mine, paid for - a job's step, or the drill down
func _demo_build() -> void:
	Save.d.ore += 100
	Save.d.fe += 100
	Save.d.coins += 5000
	var st := next_step()
	if not st.job_done:
		_build(String(st.job[0]), int(st.k))
	else:
		_dig()

## test key (-- ui=demo_niche): a tap on the first stone standing in a niche
func _demo_niche() -> void:
	for k in Data.depths(ai()).size():
		# each mine knows where its pedestals are (Copper Mountain keeps them in its mine.json)
		var nc: Array = view.call("niche_spot", k) if view.has_method("niche_spot") else MineView.NICHES.get(k + 1, [0, 0])
		var p := Vector2(float(nc[0]), view.band_y(k) + float(nc[1]) - 40)
		if not view.niche_at(p).is_empty():
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = view.get_global_transform() * p
			e.pressed = true
			_view_input(e)
			e = e.duplicate()
			e.pressed = false
			_view_input(e)
			return

## after a build: the drawn mine glides to the place that changed, dust bursts over it
func _show_job(tid: String) -> void:
	if not uses_view(): return
	var at := view.job_pos(tid)
	var vp := get_viewport_rect().size
	view.burst(at)          # the screen itself glides there from render() (MineView.focus_y)

## the drawn mine: a finger drags it up and down; a short touch picks a depth
func _view_input(e: InputEvent) -> void:
	var pressed := false
	var released := false
	var moved := false
	var pos := Vector2.ZERO
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		pressed = e.pressed
		released = not e.pressed
		pos = e.position
	elif e is InputEventScreenTouch:
		pressed = e.pressed
		released = not e.pressed
		pos = e.position
	elif (e is InputEventMouseMotion and _down) or e is InputEventScreenDrag:
		moved = true
		pos = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_to(scroll + (-60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0))
		accept_event()
		return
	var now := Time.get_ticks_msec() / 1000.0
	if pressed:
		_down = true
		_dragging = false
		_press = pos
		_press_scroll = scroll
		_vel = 0.0
		if _glide: _glide.kill()
		_track = [[now, pos.y]]
	elif moved and _down:
		_track.append([now, pos.y])
		while _track.size() > 2 and now - float(_track[0][0]) > 0.12: _track.pop_front()
		if _dragging or absf(pos.y - _press.y) > 10:
			_dragging = true
			_scroll_to(_press_scroll - (pos.y - _press.y))
	elif released and _down:
		_down = false
		# the fling: the finger's speed over its last ~0.1 s carries on and slows down
		if _dragging and _track.size() >= 2:
			var a: Array = _track[0]
			var dtt := now - float(a[0])
			if dtt > 0.01 and now - float(_track[-1][0]) < 0.08:
				_vel = clampf((pos.y - float(a[1])) / dtt, -4000.0, 4000.0)
		if not _dragging:
			var lp := view.get_global_transform().affine_inverse() * pos
			if view.has_method("maiden_hit") and view.maiden_hit(lp):
				# the Fire Maiden caught dancing in the mine: her gold stays in the rock - the next level is rich
				Save.d.lrich = true
				Save.persist()
				Sfx.play("mdn_laugh")
				for i in 6:
					get_tree().create_timer(i * 0.07).timeout.connect(func(): Sfx.play("mdn_giggle", i))
				Ov.toast("The Fire Maiden danced here! Your next level is a rich vein")
				Awards.once("ev:0:maiden")
				accept_event()
				return
			if view.has_method("event_hit") and view.event_hit(lp):
				# a rare event caught as it happens (the awards count only caught ones)
				accept_event()
				return
			var stone := view.niche_at(lp)
			if not stone.is_empty():
				# the find on its pedestal: its card, as in the museum
				Sfx.play("open")
				var v := Ov.find_card()
				Reveal.stone_card(v, stone, 400, func(): Ov.close())
				v.add_child(Ov.text("Found at %d m" % Data.depth_m(ai(), int(stone.get("dl", 0))), 13))
				accept_event()
				return
			var k := view.band_at(lp)
			if k >= 0:
				_pick_depth(k)
	accept_event()

func _pick_depth(k: int) -> void:
	if k <= int(Save.d.depth[ai()]):
		if int(Save.d.depth_sel[ai()]) != k:
			Save.d.depth_sel[ai()] = k
			Save.persist()
			Sfx.play("swap")
			render()
			Ov.toast("Digging at %d m" % Data.depth_m(ai(), k))
	else:
		_open_next()

var _dust_p: CPUParticles2D

func _dust() -> void:
	# motes drifting in the lamplight over the galleries (the drawn mine has its own, in its galleries)
	var p := CPUParticles2D.new()
	_dust_p = p
	p.amount = 40
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var vp := get_viewport_rect().size
	p.position = Vector2(vp.x / 2, vp.y * 0.55)
	p.emission_rect_extents = Vector2(vp.x / 2, vp.y * 0.14)
	p.gravity = Vector2(0, -3)
	p.direction = Vector2(1, 0)
	p.spread = 180
	p.initial_velocity_min = 2
	p.initial_velocity_max = 8
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.85, 0.55, 0))
	g.add_point(0.5, Color(1.3, 1.1, 0.7, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 0.85, 0.55, 0))
	p.color_ramp = g
	add_child(p)

# ---------------------------------------------------------------- level panel

func _on_play() -> void:
	Save.tick_lives()
	if Save.d.lives <= 0:
		Ov.panel("No lives", "Next life in %d min." % Save.minutes_to_life(), [
			["Refill · %s" % UI.coins(Data.priced(300)), "gold", func():
				if Save.d.coins < Data.priced(300): return
				Save.d.coins -= Data.priced(300)
				Save.d.lives = Save.MAX_LIVES
				Save.d.life_at = 0
				Save.persist()
				Ov.close()
				render(), Save.d.coins >= Data.priced(300)],
			["Wait", "glass", func(): Ov.close()]])
		return
	_level_panel(dl_sel(), Data.streak_free(Save.d.streak))

## the open window stays between the top bar and the Play row, never covering them
func _keep_clear() -> void:
	var vp := get_viewport_rect().size
	Ov.keep_clear(UI.safe_top() + 118.0, vp.y - _row.get_global_rect().position.y + 8.0 if _row else 0.0)

func _level_panel(dl: int, sel: Array) -> void:
	var n: int = Save.d.level
	var def := LevelGen.current(dl)
	var free := Data.streak_free(Save.d.streak)
	for f in free:
		if not f in sel: sel.append(f)
	var v := Ov.card(350)
	Kit.lantern(Ov.holder())
	_keep_clear()
	v.add_child(UI.title("Level %d" % n, UI.NAME))
	v.add_child(Kit.rule(220))
	# (24.12, the user: the middle was four things in four manners. Now: what is asked, the depth, what to take along, and Play,
	# which says what lies down there)
	if def.get("intro", false):
		var nk := LevelGen.new_kind(dl, ai())
		var nk_n: String = {sand = "sandstone", granite = "granite", mud = "mud", gas = "firedamp gas", lock = "timbered stones",
			crust = "malachite crust", ice = "ice"}.get(nk, nk)
		if nk != "": v.add_child(Ov.text("New at this depth: %s" % nk_n, 13, UI.GOLD))
	# what the level asks for, read from its map
	var goals := HBoxContainer.new()
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.add_theme_constant_override("separation", 12)
	# the goals as the level will count them: a board set up from the same map (no find rolled - it would take a stone id;
	# but where it goes and its shape are: the window promises a find only when the board will have one, in its shape)
	var m := BoardModel.new()
	m.setup(n, [], dl, {}, Save.area(), false, def)
	if not m.find_plan.is_empty():
		BoardSprites.find_shape = "%dx%d" % [int(m.find_plan.w), int(m.find_plan.h)]
		goals.add_child(_goal_chip("find", 0, "Specimen"))
	for g: Dictionary in m.goals:
		var k: String = g.k
		var colour: int = int(g.t)
		if k == "rock":
			var sand := false
			var granite := false
			for r in m.R:
				for c in m.C:
					if m.ROCK_MAX[r][c] >= 2: granite = true
					elif m.ROCK_MAX[r][c] == 1: sand = true
			colour = 2 if sand and granite else 1 if granite else 0
		goals.add_child(_goal_chip(k, colour, str(int(g.left))))
	v.add_child(goals)
	v.add_child(Kit.rule(220))
	v.add_child(_depth_row(dl, sel))
	v.add_child(_pre_row(sel, free, func(): _level_panel(dl, sel)))
	var pb := Ov.btn("", "green", func():
		var sps := _pre_take(sel, free)
		Ov.close()
		play.emit(n, sps, dl))
	_play_face(pb, dl, def.get("rich", false))
	v.add_child(pb)
	Ov.cross()

## the depth with − and + either side, on the edges of the tiles below; the way that is shut stays, faded
func _depth_row(dl: int, sel: Array) -> Control:
	var open: int = Save.d.depth[ai()]
	var row := HBoxContainer.new()
	var go := func(name: String, to: int) -> Button:
		var b := Kit.icon_button(name, 46, "sq_dark")
		b.disabled = to < 0 or to > open
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			Save.d.depth_sel[ai()] = to
			Save.persist()
			_level_panel(to, sel))
		return b
	row.add_child(go.call("minus", dl - 1))
	var mid := HBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 6)
	mid.add_child(Kit.label("Depth:", UI.TITLE, UI.display, Kit.CREAM))
	mid.add_child(Kit.label("%d m" % Data.depth_m(ai(), dl), UI.TITLE, UI.display, Kit.AMBER))
	row.add_child(mid)
	row.add_child(go.call("plus", dl + 1))
	return row

## the specials to start with (Data.PRE): the streak's free ones lit, bought or kept ones toggled; `again` redraws the window
func _pre_row(sel: Array, free: Array, again: Callable) -> HBoxContainer:
	var pre := HBoxContainer.new()
	pre.add_theme_constant_override("separation", 8)
	for p in Data.PRE:
		var id: String = p.id
		var fr := id in free
		var have: int = Save.d.pre[id]
		var on := id in sel
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 92)
		var st := Kit.box("tile_on" if on else "tile", 0.0)
		for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, st)
		var bv := VBoxContainer.new()
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", 0)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sp0: String = p.sp[0]
		var ic := UI.icon(38, func(ci: Control):
			# the specials as the board draws them (special_kit.py: dynamite stick, the charge, the resonator)
			if BoardSprites.gem_style != "":
				BoardSprites.draw(ci, BoardSprites.tex(sp0), Vector2(19, 19), 38)
				return
			GemArt.begin(ci, Transform2D(0.0, Vector2(19, 19)))
			GemArt.special(ci, sp0, 38)
			GemArt.end(ci))
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bv.add_child(ic)
		var nl := Kit.label(p.n, 13, UI.body_bold)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(nl)
		var sl := Kit.label("Free" if fr else ("Have %d" % have) if have else UI.coins(Data.priced(int(p.price))), 11, UI.body, UI.GOOD if fr else UI.MUTED)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bv.add_child(sl)
		b.add_child(bv)
		b.pressed.connect(func():
			if fr: return
			if on: sel.erase(id)
			elif have > 0: sel.append(id)
			elif Save.d.coins >= Data.priced(int(p.price)):
				Save.d.coins -= Data.priced(int(p.price))
				Save.d.pre[id] += 1
				Save.persist()
				Sfx.play("coin")
				sel.append(id)
			else:
				Ov.toast("Not enough coins")
				return
			again.call())
		pre.add_child(b)
	return pre

## the chosen specials as the board's own (sp ids), the kept ones used up (the streak's are free)
func _pre_take(sel: Array, free: Array) -> Array:
	var sps := []
	for p in Data.PRE:
		if p.id in sel:
			if not p.id in free: Save.d.pre[p.id] -= 1
			sps.append_array(p.sp)
	Save.persist()
	return sps

func _goal_chip(k: String, colour: int, text: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var glow := Color("#c8b0ff")
	# the same icons as the level's own header (Level: gas is its live shader there too)
	var ic: Control = Level.gas_icon(34) if k == "gas" and BoardSprites.gem_style != "" else UI.icon(34, func(ci: Control):
		GemArt.begin(ci, Transform2D.IDENTITY)
		GemArt.goal_icon(ci, k, colour, 34, glow)
		GemArt.end(ci))
	if not ic.material: ic.material = BoardSprites.plain_material()   # the stock shader draws no textures on iPhone (see Level)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Kit.label(text, 13, UI.body_bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v

# ---------------------------------------------------------------- tasks

static func chest_text(c: Dictionary) -> String:
	if c.get("coins", 0): return UI.coins(int(c.coins))
	if c.get("pick", 0): return "pickaxe"
	if c.get("bore_h", 0): return "rock drill"
	return "a charge before the level"

## the Play button's face: the mark of the mine screen's Level button, a groove, and what the chosen depth holds — its iron and
## the mine's own ore still in the veins ("left": bare figures by a button read as its price), how many times the coins; a
## rich vein in gold
func _play_face(b: Button, dl: int, rich: bool) -> void:
	const SOFT := Color("#d8f0c8")
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 17
	h.offset_right = -8
	h.add_theme_constant_override("separation", 0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := Kit.icon("play", 34)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(mark)
	# the same bar as every divider of the game, on end
	var cut := Control.new()
	cut.custom_minimum_size = Vector2(22, 0)
	cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cut.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cut.draw.connect(func():
		cut.draw_set_transform(Vector2(roundf(cut.size.x * 0.6) + 3.0, 9), PI / 2)
		Kit.bar(cut, Rect2(0, 0, cut.size.y - 18, 6)))
	h.add_child(cut)
	for i in 3:
		var fig := "×" + ("%.1f" % Data.depth_pay(dl)).trim_suffix(".0")
		var note := "coins"
		var col := Kit.ON_GREEN
		var nc := SOFT
		var ic := Kit.res_icon("coin" if i == 2 else "iron" if i == 0 else "ore", 24)
		if i < 2:
			var left := Level.vein_after(dl, i, 0)
			fig = str(left)
			note = "left"
			if left <= BoardModel.vein_floor(maxi(Level.vein_stock(dl, i), left)):
				fig = "–"
				note = "none"
				ic.modulate.a = 0.5
				col = Color(SOFT, 0.6)
				nc = col
			elif rich and i == 1:
				note = "rich ×2"
				col = Kit.AMBER
				nc = Kit.AMBER
		var cell := HBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size = Vector2(1, 0)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", 4)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(ic)
		var nv := VBoxContainer.new()
		nv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nv.add_theme_constant_override("separation", -5)
		nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nv.add_child(Kit.label(fig, UI.FIGURE, UI.figure, col))
		nv.add_child(Kit.label(note, UI.TINY, UI.body_bold, nc))
		for l: Label in nv.get_children(): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(nv)
		h.add_child(cell)
	b.add_child(h)

## the checklist for the next depth: this depth's job, the drill's iron and coins, each ticked off; Dig down
## once all three are met. At the last depth: its job, then the next mine.
## the miner's card (a snapshot key: `ui=profile`)
func _profile() -> void:
	ProfileCard.open()

## the boss's frame handed over (`-- beaten ui=award_frame`, on a save whose card has not seen it)
func _award_frame() -> void:
	ProfileCard.award_frame(Save.area())

## (27.11, the game locked: a geode of an award opened in the 3.2 s after a build, and the depth window, opening on
## its own, closed the stone's card under it — the geode waited for that card for ever) a window the mine opens by
## itself waits while another window or a geode's opening is on the screen
func _open_next_when_free() -> void:
	while is_inside_tree() and (Ov.is_open() or GeodeOpen.live > 0):
		await get_tree().create_timer(0.3).timeout
	if is_inside_tree() and is_visible_in_tree(): _open_next()

func _open_next() -> void:
	var a := ai()
	var st := next_step()
	# all built and the boss waits: straight to the boss's window (18.11: the depth window only led to it)
	if st.last and st.job_done and _boss_waits():
		_fight_boss()
		return
	# the last mine of the tale, all done: what is left to do
	if st.last and st.job_done and a == Data.CHAIN - 1 and not _boss_waits():
		_arc_told()
		return
	var on := String(Data.ore(a).n).to_lower()
	var v := Ov.card(350)
	_keep_clear()
	var here := Data.depth_m(a, int(st.k))
	v.add_child(UI.title("Last depth · %d m" % here if st.last else "Down to %d m" % Data.depth_m(a, int(st.k) + 1), 22))
	v.add_child(Kit.rule(220))
	v.add_child(Ov.text(Level.vein_text_for(a, int(st.k)), 13))
	# 1: the job of this depth
	if not st.job.is_empty():
		var cost: int = MineView.step_cost(a, String(st.job[0]), int(st.job[2]))
		var can: bool = not st.job_done and Save.d.ore >= cost
		var paid: Array = _steps_paid(a, String(st.job[0]), int(st.job[2]))
		var bt: Button = null
		# (18.11: the Build button only when it can be paid; short of gold the row shows the red "!" as the drill's
		# rows do — the greyed button said the same thing another way)
		if can:
			bt = Kit.button("Build ×%d" % int(paid[0]) if int(paid[0]) > 1 else "Build", "btn_gold", 15, 0.0)
		var stp := _step_label(a, String(st.job[0]))
		var i: int = st.k
		var tid: String = st.job[0]
		var pn: int = maxi(1, int(paid[0]))
		if bt: bt.pressed.connect(func():
			Ov.close()
			_build_many(tid, i, pn))
		# the first build: its button shown (over the window)
		if bt and can and Save.told("c_next") and not Save.told("c_build"):
			_coach_build(bt)
		var need := "%s %s for %d steps · you have %s" % [UI.fmt(int(paid[1])), on, pn, UI.fmt(Save.d.ore)] if pn > 1 else "%s %s · you have %s" % [UI.fmt(cost), on, UI.fmt(Save.d.ore)]
		v.add_child(_need_row("ore", String(st.job[1]) + stp, "Done" if st.job_done else need, st.job_done, bt))
	if not st.last:
		var fe: int = st.fe
		var cn: int = st.coins
		v.add_child(_need_row("iron", "%s: iron" % st.tool, "%s iron · you have %s" % [UI.fmt(fe), UI.fmt(Save.d.fe)], Save.d.fe >= fe, null))
		v.add_child(_need_row("coin", "%s: coins" % st.tool, "%s · you have %s" % [UI.coins(cn), UI.fmt(Save.d.coins)], Save.d.coins >= cn, null))
		var ok: bool = st.job_done and Save.d.fe >= fe and Save.d.coins >= cn
		var dig := Ov.btn("Dig down · %s" % st.tool, "green" if ok else "glass", func(): _dig(), ok)
		v.add_child(dig)
	elif st.job_done and Data.has_next(a):
		v.add_child(_next_mine_btn(a))
	# (18.11: no All jobs, no Close, no line on where iron comes from — the cross on the corner closes it, as the profile's)
	Ov.cross()

## the mine has a boss and it is not beaten yet
func _boss_waits() -> bool:
	var a := ai()
	return Data.AREAS[a].has("boss") and not bool(Save.d.boss_won[a])

## into the fight: a life like any level; the fight sits one below the mine's last depth
func _fight_boss() -> void:
	Save.tick_lives()
	if Save.d.lives <= 0:
		Ov.close()
		_on_play()
		return
	_boss_panel([])

## before the fight, as before a level: who waits below, the streak's specials and the ones to buy, Fight
## (the fight button went straight in: no streak specials, nothing to buy; the bosses' health is tuned with the streak's)
func _boss_panel(sel: Array) -> void:
	var B: Dictionary = Data.AREAS[ai()].boss
	var free := Data.streak_free(Save.d.streak)
	for f in free:
		if not f in sel: sel.append(f)
	var v := Ov.card(350)
	_keep_clear()
	# not a level's window: the boss's own medallion on top (as in the atlas: its sign, a socket for each difficulty,
	# a ruby in each one beaten, the empty ones flaring now and then), the name over a gene's brass bar, a ruby Fight
	# (in one row: the medallion on the left, the name and where on the right — centred alone it left the sides empty)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_theme_constant_override("separation", 14)
	var md := BossMedal.new(ai())
	md.custom_minimum_size = Vector2(104, 104)
	md.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(md)
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 4)
	var nm := Reveal.chip(String(B.n), true)
	nm.add_theme_font_override("font", UI.display)
	var fs := UI.NAME      # a long name steps down so as not to run under the cross
	while fs > UI.FIGURE and UI.display.get_string_size(String(B.n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 152.0: fs -= 1
	nm.add_theme_font_size_override("font_size", fs)
	nm.add_theme_color_override("font_color", Kit.CREAM)
	nm.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# (flush left with the lines under it: the chip's own side margin off on the left)
	(nm.get_theme_stylebox("normal") as StyleBoxEmpty).content_margin_left = 0
	col.add_child(nm)
	if B.has("sub"):
		col.add_child(Kit.label(String(B.sub), 14, UI.display, UI.GOLD))
	col.add_child(Kit.label("%d m" % int(B.m), 13, UI.body, Kit.DIM))
	head.add_child(col)
	v.add_child(head)
	v.add_child(_pre_row(sel, free, func(): _boss_panel(sel)))
	v.add_child(Ov.btn("Fight", "ruby", func():
		var sps := _pre_take(sel, free)
		Ov.close()
		play.emit(Save.d.level, sps, Data.depths(ai()).size())))
	Ov.cross()

## the first time the window can build: a note on its Build button, once the window has come up
## (22.11: a quick tap could close the window before the note came, or under it — the note hung on the bare mine,
## over the guide's bubble: it shows only on the open window, with nothing else talking, and goes with the window)
func _coach_build(bt: Button) -> void:
	await get_tree().create_timer(0.55).timeout
	if not (is_instance_valid(bt) and bt.is_visible_in_tree() and Ov.is_open()) or _bubble: return
	bt.set_meta("coach_cham", 10.0)   # (btn_gold's cut corners: Coach's hole of its shape)
	var c := Coach.note(self, "c_build", "Build: the ore goes into the mine, and you see it change.", bt.get_global_rect(), 21, bt)
	if c == null: return
	var gone := func() -> void: if is_instance_valid(c): c.drop()
	Ov.closed.connect(gone, CONNECT_ONE_SHOT)
	c.dismissed.connect(func() -> void: if Ov.closed.is_connected(gone): Ov.closed.disconnect(gone))

## one line of the checklist: badge, what, how far along, a tick (or a button doing it)
func _need_row(kind: String, what: String, sub: String, ok: bool, action: Button) -> PanelContainer:
	# a kit card: the resource's icon, what is needed and how much there is, then a check (met), a warning (not yet)
	# or the button that does it
	var row := PanelContainer.new()
	var st := Kit.box("card", 0.0)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 9
	st.content_margin_bottom = 9
	row.add_theme_stylebox_override("panel", st)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var ic := Kit.res_icon(kind, 32)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 0)
	var nl := Kit.label(what, 15, UI.display)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(nl)
	var sl := Kit.label(sub, 12, UI.body, UI.GOOD if ok else Kit.DIM)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(sl)
	h.add_child(tv)
	if action:
		action.custom_minimum_size = Vector2(78, 40)
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(action)
	else:
		var tick := Kit.icon("check" if ok else "alert", 24)
		tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(tick)
	row.add_child(h)
	return row

## through to the next depth: the drill takes its iron and coins, the new depth is where the next levels are dug
func _dig() -> void:
	var a := ai()
	var st := next_step()
	if st.last or not st.job_done or Save.d.fe < int(st.fe) or Save.d.coins < int(st.coins): return
	Save.d.fe -= int(st.fe)
	Save.d.coins -= int(st.coins)
	var k: int = int(st.k) + 1
	Diag.note("dig to %d m" % Data.depth_m(a, k))
	Save.d.depth[a] = k
	Save.d.depth_sel[a] = k
	Save.persist()
	Sfx.play("build")
	Sfx.buzz(50)
	Ov.close()
	render()
	if uses_view():
		var vp := get_viewport_rect().size
		pass   # render() glides to the new depth (MineView.focus_y)
	_build_pop()
	Ov.toast("%s broke through: %d m" % [st.tool, Data.depth_m(a, k)])

## the way on to the next mine: iron and coins; the ore of this one left over is sold
## the way on to the next mine, open once its boss is beaten: no price (playtest 31.10 - saving up for the next mine
## after beating the boss felt silly; `next` in the data is no longer asked for)
func _next_mine_btn(a: int) -> Button:
	var nm := String(Data.AREAS[a + 1].n)
	var b := Ov.btn("Go to %s ›" % nm, "green", func():
		var sold := Save.open_mine(a + 1)
		Save.persist()
		Ov.close()
		render()
		Ov.toast("Welcome to %s" % nm + (" · leftover ore sold for %s" % UI.coins(sold) if sold else ""))
		Stones.tell_legends(self))
	b.custom_minimum_size.y = 60
	return b

## " · step 2/3" for a job paid in steps, "" otherwise
func _step_label(a: int, tid: String) -> String:
	var n := MineView.job_steps(a)
	if n <= 1 or tid in Save.d.built[a]: return ""
	return " · step %d/%d" % [MineView.job_step(a, tid) + 1, n]

## how many steps of a job the ore in hand pays for, in a row from the next one, and what they cost together: [n, ore]
func _steps_paid(a: int, tid: String, cost: int) -> Array:
	var n := MineView.job_steps(a)
	var s := MineView.job_step(a, tid)
	var ore := int(Save.d.ore)
	var k := 0
	var sum := 0
	while s + k < n:
		var c := ceili(cost * (s + k + 1) / float(n)) - ceili(cost * (s + k) / float(n))
		if ore < sum + c: break
		sum += c
		k += 1
	return [k, sum]

## (15.11) every step the ore pays for at one press: built in turn, each stage coming in quicker (MineView.reveal_k),
## the next once the last has played — rather than pressing Build again and again with the stages lost in between
var _building := false
func _build_many(tid: String, i: int, n: int) -> void:
	if _building: return
	_building = true
	Diag.note("build %s x%d" % [tid, n])
	MineView.reveal_k = 0.45 if n > 1 else 1.0   # (0.2 s wait + 1.2 s: done before the next step at 1.5 s)
	for k in n:
		if k > 0:
			await get_tree().create_timer(1.5).timeout
			if not is_inside_tree(): break
		_build(tid, i)
	MineView.reveal_k = 1.0
	_building = false

## one step of a job (all of it where jobs are not split): the ore is paid, the picture moves on a step; the last step
## finishes the job (the mine's chest, the way down)
func _build(tid: String, i: int) -> void:
	var a := ai()
	var A: Dictionary = Data.AREAS[a]
	var t: Array = A.tasks[i]
	var price := MineView.step_cost(a, tid, int(t[2]))
	if tid in Save.d.built[a] or Save.d.ore < price or i > int(Save.d.depth[a]): return
	Save.d.ore -= price
	var done := MineView.job_step(a, tid) + 1
	if not Save.d.has("jstep"): Save.d.jstep = {}
	if done < MineView.job_steps(a):
		Save.d.jstep["%d:%s" % [a, tid]] = done
		Save.persist()
		Sfx.play("build")
		Sfx.buzz(30)
		Ov.close()
		render()
		_show_job(tid)
		_build_pop()
		Ov.toast("%s · step %d of %d" % [String(t[1]), done, MineView.job_steps(a)])
		return
	Save.d.jstep.erase("%d:%s" % [a, tid])
	Save.d.built[a].append(tid)
	var ch: Dictionary = Data.CHEST[i] if i < Data.CHEST.size() else {coins = 100}
	if ch.get("coins", 0): Save.d.coins += Data.priced(int(ch.coins), a)
	if ch.get("pick", 0): Save.d.boost.pick += int(ch.pick)
	if ch.get("bore_h", 0): Save.d.boost.bore_h += int(ch.bore_h)
	if ch.has("pre"): Save.d.pre[ch.pre] += 1
	Save.persist()
	Sfx.play("build")
	Sfx.buzz(40)
	Ov.close()
	render()
	_show_job(tid)
	_build_pop()
	get_tree().create_timer(0.5).timeout.connect(func(): Ov.toast("Mine chest: " + chest_text(ch)))
	if i < Data.depths(a).size() - 1:
		get_tree().create_timer(3.2 if uses_view() else 0.9).timeout.connect(_open_next_when_free)   # the drawn mine plays the change first
	var all := true
	for x in A.tasks:
		if not x[0] in Save.d.built[a]: all = false
	if all:
		await get_tree().create_timer(6.0 if uses_view() else 0.9).timeout   # the drawn mine plays the change (and the chamber its tremor) first
		# (18.11: no reward window — the mine's award "Rigged: <mine>" pays it, at the edge with the others)
		Awards.check()
		render()
		if _boss_waits():
			# who waits below: the story says it first (Old Adit), then the boss's window
			while _bubble and is_inside_tree(): await get_tree().create_timer(0.3).timeout   # (the guide or a story is talking: let it end)
			if not is_inside_tree(): return
			var beat := _story_beat()
			if beat != "" and not Coach.off:
				_bubble = GuideBubble.new(view, "")   # (holds the place: the guide says nothing meanwhile)
				var sc := StoryScene.play(self, beat)
				await sc.finished
				_bubble.queue_free()
				_bubble = null
				Save.tell("s_" + beat)
			if is_inside_tree() and not Ov.is_open(): _fight_boss()
			return
		var btns := []
		if Data.has_next(a):
			btns.append(["Go to %s ›" % Data.AREAS[a + 1].n, "green", func():
				Save.open_mine(a + 1)
				Save.persist()
				Ov.close()
				render()
				Stones.tell_legends(self), true])
		btns.append(["Later", "glass", func(): Ov.close()])
		var tail := "The way on is open." if Data.has_next(a) else "New mines are coming in the next version."
		# Proval ends the first arc: the gate is open and the apprentice waits beyond it (his fight is still to come)
		if a == 4 and not A.has("boss"): tail = "The dwarven gate stands open. He is waiting beyond it."
		Ov.panel(A.n + " is fitted out!", tail, btns)

## a price in ore: the round badge and the number
static func ore_tag(kind: String, n: int, fs: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := fs * 0.62
	var ic := UI.icon(int(r * 2 + 2), func(ci: Control): Chrome.coin_icon(ci, kind, Vector2(r + 1, r + 1), r))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	h.add_child(UI.label(str(n), fs, UI.figure, UI.GOLD))
	return h

## a burst of sparks when something gets built
func _build_pop() -> void:
	var p := CPUParticles2D.new()
	p.position = get_viewport_rect().size * Vector2(0.5, 0.45)
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 60
	p.lifetime = 1.2
	p.spread = 180
	p.initial_velocity_min = 80
	p.initial_velocity_max = 260
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 2
	p.scale_amount_max = 5
	var g := Gradient.new()
	g.set_color(0, Color(2.0, 1.6, 0.7))
	g.set_color(1, Color(1, 0.7, 0.3, 0))
	p.color_ramp = g
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)

# ---------------------------------------------------------------- the guide talks (docs/onboarding.md)

## his first words in each mine
const HELLO := {
	0: "Gold's still in this old adit, if you've the patience for it. Go on, press Play - I'll watch.",
	1: "The Mountain lets us dig, so long as we mind our manners. Cut the green buds before they crust over.",
	2: "Mind the sea here, it has long arms. Under the cove the old shells have turned to pyrite - that's our ore.",
	3: "Hear that? The mountain breathes like a forge. Work to its beat and it won't burn you.",
	4: "Coal pays here. Warm the barracks first - in the polar night nothing else gets done.",
	5: "Silver, and something that spins in the dark under it. Dig by the lamps, and never sleep in the crevice.",
	6: "Sit, I'll sing you the tale. The oak, the chest, the hare, the duck, the egg, the needle. Dig, and you'll hear the rest.",
	7: "Hear her sing? While the canary sings, the air is good and old Shubin sleeps. If she stops - you run.",
}
## before the first level with a new kind of rock in it
const ROCK_LINE := {
	granite = "Granite from here down. It won't give at the first knock - hit it twice.",
	gas = "Smell that? Firedamp. It creeps a little every turn - clear it before it spreads.",
	lock = "They shored this level with timber. Knock the pinned stones loose.",
	crust = "Malachite crust down here - it locks a stone. Match right beside it to crack it off.",
	ice = "The stones are frozen in from here down. Two knocks beside each, and the ice lets go.",
}
var _bubble: GuideBubble
var _guide_waits := false

## what the guide has to say now, once each (Save.told): {id, text}, or empty
func _guide_line() -> Dictionary:
	var a := ai()
	if not Save.told("g_hello_%d" % a) and HELLO.has(a):
		return {id = "g_hello_%d" % a, text = HELLO[a]}
	if not Save.told("g_ore") and (int(Save.d.ore) > 0 or int(Save.d.fe) > 0):
		return {id = "g_ore", text = "See the ore come in? Every lump you break on the board goes to the mine. Ore builds it."}
	var st := next_step()
	if not st.job_done and not Save.told("g_build"):
		var cost := MineView.step_cost(a, String(st.job[0]), int(st.job[2]))
		if int(Save.d.ore) >= cost:
			return {id = "g_build", text = "That's ore enough to start on it: %s. The plate by Play shows what's next." % String(st.job[1]).to_lower()}
	if st.job_done and not st.last and not Save.told("g_drill"):
		return {id = "g_drill", text = "That's this level fitted out. Iron and coin for the drill, and we go deeper."}
	if int(Save.d.depth[a]) > 0 and not Save.told("g_deeper"):
		return {id = "g_deeper", text = "Deeper rock, better stones. Tap a level of the mine to dig there."}
	var kind := LevelGen.new_kind(dl_sel(), a)
	if ROCK_LINE.has(kind) and not Save.told("g_rock_" + kind):
		return {id = "g_rock_" + kind, text = ROCK_LINE[kind]}
	if bool(LevelGen.current(dl_sel()).get("rich", false)) and not Save.told("g_rich"):
		return {id = "g_rich", text = "A rich seam this time! Twice the ore on the board - don't waste it."}
	return {}

## let the guide say his next line, once the screen has settled (`delay`: what was built or dug plays first)
func _guide_later(delay: float) -> void:
	if _guide_waits or _bubble or Coach.off: return
	_guide_waits = true
	await get_tree().create_timer(delay).timeout
	_guide_waits = false
	if not is_inside_tree() or not uses_view() or _bubble or Ov.is_open():
		return
	# (a coach's note is up — the Next plate, the Build button: he waits for it to be done with)
	if Coach.up(self):
		_guide_later(1.0)
		return
	# (what a close left — the hoard, unopened stones — is given out first, Main._settle: he waits for it)
	if int(Save.d.hoard_due) >= 0 or (Save.d.owed as Array).size():
		_guide_later(2.0)
		return
	# a story moment comes before his everyday words
	var beat := _story_beat()
	if beat != "":
		_bubble = GuideBubble.new(view, "")   # (holds the place: nothing else talks meanwhile)
		var s := StoryScene.play(self, beat)
		await s.finished
		_bubble.queue_free()
		_bubble = null
		Save.tell("s_" + beat)
		# her atlas: the tab lit up, a touch on it opens it
		if beat == "sister_meet": _show_atlas_tab()
		# the tale's end: what is left to do
		if beat == "proval_after" and is_inside_tree():
			_arc_told()
			return
		_guide_later(0.5)
		return
	var line := _guide_line()
	if line.is_empty(): return
	# the mine rides to him first
	_glide_to(view.guide_head().y * view.scale.y - get_viewport_rect().size.y * 0.42)
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree() or _bubble: return
	if Ov.is_open() or Coach.up(self):
		_guide_later(1.0)
		return
	_bubble = GuideBubble.new(view, String(line.text))
	add_child(_bubble)
	_bubble.closed.connect(func():
		Save.tell(String(line.id))
		_bubble = null
		# where to build: the Next plate shown, the first time he speaks of it
		if String(line.id) == "g_build" and _tasks and is_instance_valid(_tasks):
			Coach.note(self, "c_next", "This plate shows what to build next and what it needs. Tap it.", _tasks.get_global_rect(), 19, _tasks)
		_guide_later(0.5))

## the story moment due on this screen (StoryScene.SCENES), once each, or ""
func _story_beat() -> String:
	var a := ai()
	if a == 0 and bool(Save.d.boss_won[0]) and not Save.told("s_poloz_after"):
		return "poloz_after"
	# Old Adit, in order (docs/story.md): she comes for the first stone he digs up himself (the gift was pyrite),
	# the knocking at 100 m, his notebook at 200 m
	if a == 0 and not Save.told("s_sister_meet") and _own_find():
		return "sister_meet"
	if a == 0 and Save.told("s_sister_meet") and int(Save.d.depth[0]) >= 1 and not Save.told("s_knock"):
		return "knock"
	if a == 0 and Save.told("s_knock") and int(Save.d.depth[0]) >= 3 and not Save.told("s_notebook"):
		return "notebook"
	var st := next_step()
	if a == 0 and _boss_waits() and st.last and st.job_done and not Save.told("s_poloz_before"):
		return "poloz_before"
	# Proval, the end of the first arc (docs/mine5-proval.md §8): his prints at the rim, his letter in the ice at 100 m,
	# the four-coloured light from below at 250 m, the frozen dwarf at 350 m, the voice at 400 m, him at the gate
	if a == 4:
		var dp := int(Save.d.depth[4])
		for e: Array in [["proval_arrive", 0], ["proval_letter", 1], ["proval_heart", 4], ["proval_dwarf", 6], ["proval_voice", 7]]:
			if dp >= int(e[1]) and not Save.told("s_" + String(e[0])):
				return String(e[0])
		if "gate" in Save.d.built[4] and not Save.told("s_proval_gate"):
			return "proval_gate"
		if bool(Save.d.boss_won[4]) and not Save.told("s_proval_after"):
			return "proval_after"
	return ""

## the first arc is told (after the scene at the gate, and from the Next plate of its last mine ever after): no "next
## mine" to send the player to yet, so what there still is - each line counted from the save
func _arc_told() -> void:
	var v := Ov.card(350)
	_keep_clear()
	v.add_child(UI.title("The tale is told", UI.TITLE))
	var r := Kit.rule(220)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(r)
	v.add_child(Ov.text("The heart is back in the ice, the gate is shut, and the mountains are quiet. The mines are yours now.", 14))
	var furious := 0
	var bosses := 0
	for a in Data.CHAIN:
		if not Data.AREAS[a].has("boss"): continue
		bosses += 1
		if Awards.tier_of(a) >= Awards.TIERS: furious += 1
	var kinds := 0
	var found := 0
	for a in Data.CHAIN:
		for sid: String in Data.AREAS[a].pool:
			kinds += 1
			if Save.d.atlas.has(sid): found += 1
	var rows := [
		["Keepers at their worst", "%d / %d" % [furious, bosses], "Fight them again from the Atlas: Furious, then Undying"],
		["Stones in the atlas", "%d / %d" % [found, kinds], "Every mine still gives finds - the old veins too"],
		["Awards", "", "Collections, feats and secrets: the mantelpiece in the Cabinet"]]
	for row: Array in rows:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 0)
		var top := HBoxContainer.new()
		var nm := UI.label(String(row[0]), 15, UI.display, Kit.AMBER)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		if String(row[1]) != "": top.add_child(UI.label(String(row[1]), 15, UI.body_bold, UI.GOLD))
		box.add_child(top)
		var sub := UI.label(String(row[2]), 12, UI.body, Color("#b8ad9a"))
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sub)
		v.add_child(box)
	v.add_child(Ov.text("New mines are on their way.", 12, Color("#8f8676")))
	v.add_child(Ov.btn("Back to the mine", "green", func(): Ov.close()))

## a stone of his own in the atlas: anything but the old man's pyrite
func _own_find() -> bool:
	for sid: String in Save.d.atlas:
		if sid != "pyrite": return true
	return false

## after she is met: the Atlas tab shown with the coach's dark round it
func _show_atlas_tab() -> void:
	var tab := ui_root.find_child("tab_atlas", true, false) as Control
	if tab == null or Coach.off: return
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var coach := Coach.new()
	layer.add_child(coach)
	tab.set_meta("coach_r", 5.0)
	coach.open([tab.get_global_rect()], "Her atlas: every kind of stone you find. Have a look.", false, [tab])
	await coach.dismissed
	layer.queue_free()

## out of the cave-in: the whole mine goes by from its dark bottom up to the surface, to the old man with the lantern
func _dive() -> void:
	ui_root.visible = false
	await get_tree().process_frame
	await get_tree().process_frame
	_scroll_to(1e9)
	var bottom := scroll
	_scroll_to(0.0)
	if _glide: _glide.kill()
	# at an even speed: shots of several mines join into one fall
	_glide = create_tween()
	_glide.tween_method(_scroll_to, 0.0, bottom, dive)

func _rise() -> void:
	_guide_waits = true
	# hands off while the camera rides: a tap stopped the ride, and what came after waited for it for ever
	var hold := CanvasLayer.new()
	hold.layer = 24
	var wall := Control.new()
	wall.mouse_filter = Control.MOUSE_FILTER_STOP
	wall.size = get_viewport_rect().size
	hold.add_child(wall)
	# (deferred: _rise runs from the screen's _ready, while the root is still setting up its children — a plain
	# add_child failed there, and the wall was never up: taps went through the ride, 22.11)
	get_tree().root.add_child.call_deferred(hold)
	await get_tree().process_frame
	_scroll_to(1e9)
	await get_tree().create_timer(0.6).timeout
	if _glide: _glide.kill()
	_glide = create_tween()
	var to := view.guide_head().y * view.scale.y - get_viewport_rect().size.y * 0.42
	# (2.8 s: at 4.5 it dragged — the first look at the mine is a quick ride up, not a wait)
	_glide.tween_method(_scroll_to, scroll, to, 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(3.1).timeout
	hold.queue_free()
	if not is_inside_tree(): return
	await StoryScene.play(self, "prologue_meet").finished
	Save.tell("g_hello_0")    # he has just said hello
	# his gift: "gold" - a handpicked pyrite (Stones.PICKED.gift: violets at its foot, a peacock butterfly). The newcomer thanks him on the card's one button, he laughs
	var gift := Stones.picked("gift", 0, 0.8, 1)
	gift.gift = true
	var rv := Reveal.new()
	rv.name_as = "Gold?"
	rv.reply = "Gold! Thank you!"
	rv.show_stone(gift)
	await rv.replied
	await StoryScene.play(self, "fools_gold").finished
	rv.unmask(gift)
	await rv.finished
	Save.tell("gift_got")
	# and the first beams of the headframe: his ore, the newcomer's hand — the Next plate shown, then its Build button
	# (it used to build by itself: nothing learnt of how the mine is built)
	var nx := next_step()
	if not nx.job_done and is_inside_tree():
		var tid := String(nx.job[0])
		await _say("Now - help me raise the headframe. I've put by the ore for the first beams.")
		Save.d.ore += MineView.step_cost(ai(), tid, int(nx.job[2]))
		Save.tell("g_build")    # (his line about it is just said)
		render()
		await get_tree().process_frame
		if _tasks and is_instance_valid(_tasks):
			Coach.note(self, "c_next", "This plate shows what to build next and what it needs. Tap it.", _tasks.get_global_rect(), 19, _tasks)
		# (he talks on once it is built: the build redraws the screen, and that lets him)
		_guide_waits = false
		return
	_guide_waits = false
	_guide_later(0.6)

## the prologue's gift not taken yet: the game closed on its card (before Keep or Sell) — it was never kept, and nothing
## offered it again. Not if a gift stone is in the inventory already (closed between Keep and the card's end)
func _gift_owed() -> bool:
	if Coach.off or Save.told("gift_got") or not Save.told("prologue") or Save.area() != 0: return false
	for s: Dictionary in Save.d.coll:
		if Save.is_gift(s): return false
	# (an old game that went on past it — a level won, a step built — had its gift: maybe sold, it is not owed)
	if int(Save.d.level) > 1: return false
	for w in Save.d.dwins:
		if int(w) > 0: return false
	for k: String in Save.d.get("jstep", {}):
		if k.begins_with("0:"): return false
	return true

## the guide says one line now (the mine rides to him), whatever else is due
func _say(text: String) -> void:
	_glide_to(view.guide_head().y * view.scale.y - get_viewport_rect().size.y * 0.42)
	await get_tree().create_timer(0.7).timeout
	_bubble = GuideBubble.new(view, text)
	add_child(_bubble)
	await _bubble.closed
	_bubble = null

## for screenshots: ui=award_first opens the sheet of the first award waiting at the edge, as a tap on its medallion does
func _award_first() -> void:
	var rl := Awards.rail(1)
	if rl.size(): _open_award(String(rl[0].n))


## a test key (-- coach_test=build|next|atlas): that first-time tip, shown on its own over the mine (a shot of it)
func _coach_test() -> void:
	var w := ""
	for ar in OS.get_cmdline_user_args():
		if ar.begins_with("coach_test="): w = ar.get_slice("=", 1)
	if w == "": return
	Coach.off = false
	await get_tree().create_timer(1.0).timeout
	match w:
		"next":
			if _tasks: Coach.note(self, "c_next_test", "This plate shows what to build next and what it needs. Tap it.", _tasks.get_global_rect(), 19, _tasks)
		"atlas": _show_atlas_tab()
		"build":
			Save.tell("c_next")
			_open_next()
