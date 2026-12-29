class_name Reveal
extends RefCounted
## Finding out what you dug up: turn the specimen in your hand and decide whether to sell it or keep it
## (a geode is cracked open first by GeodeOpen). Awaited:  var r := Reveal.new(); r.show_stone(s); await r.finished

signal finished
signal replied    # the reply button was pressed (see `reply`)

## a joke the guide plays (the prologue's gift, docs/onboarding.md): the card first shows `name_as` instead of the stone's
## name and one button, `reply` - the player's own words; pressed, it emits `replied` and waits for unmask(), which
## types the real name in and brings the usual Sell / Keep
var name_as := ""
var reply := ""
var _btn_row: Control
static var _name_l: Label   # the last card's name, for unmask()

## the reveal: a live specimen, its label, sell or keep. `others` were the stones not chosen.
func show_stone(s: Dictionary, others := []) -> void:
	var tier: int = s.tier
	Diag.note("card: %s, tier %d, %d coins" % [Stones.name_of(s), tier, int(s.get("value", 0))])
	Sfx.play("reveal", tier)
	Sfx.buzz(140 if tier >= 3 else 40)
	if not s.sid in Save.d.seen:
		Save.d.seen.append(s.sid)
	# the awards this find may complete, told apart from those complete before it (Awards.say_after_find)
	var says_before := Awards.said_ready()
	# into the atlas whether it is kept or sold
	Save.count_find(Save.area())
	Save.note_find(s, Save.area(), mini(int(Save.d.depth_sel[Save.area()]), int(Save.d.depth[Save.area()])), true)
	Save.persist()
	var v := Ov.find_card()
	var traits: Array = s.get("traits", [])
	var shown := s.duplicate()
	if name_as != "": shown.name_as = name_as
	var view := stone_card(v, shown, 400 if others.is_empty() else 360)
	if others.size():
		var names := []
		for o in others: names.append(Stones.name_of(o))
		v.add_child(Ov.text("The others were: " + ", ".join(names), 13))
	var sell := func():
		Save.d.coins += roundi(float(s.value) * Save.coin_mul())
		Save.paid(s.get("id", -1))
		Save.persist()
		Sfx.play("coin")
		Ov.close()
		await Awards.say_after_find(says_before)
		finished.emit()
	var keep := func():
		# where it was found: the mine's screen puts the best find of each depth on its pedestal
		Save.d.coll.append(kept_entry(s, {id = s.id, sid = s.sid, kind = s.get("kind", "crystal"), gi = s.gi, traits = traits, legend = s.get("legend", false), g = s.g, value = s.value, tier = s.tier,
			area = Save.area(), dl = mini(int(Save.d.depth_sel[Save.area()]), int(Save.d.depth[Save.area()]))}))
		Save.paid(s.get("id", -1))
		Save.persist()
		Ov.close()
		# (where a kept stone went: told the first time only — after every find and geode it was noise)
		if not Save.told("t_inv"):
			Save.tell("t_inv")
			Ov.toast("Added to your cabinet")
		await Awards.say_after_find(says_before)
		finished.emit()
	# (a new record says so by its ribbon - a tap on it tells the rule the first time - not by a line on every find)
	var make_row := func() -> Control:
		var price := roundi(float(s.value) * Save.coin_mul())
		return action_row(find_button("Sell" + UI.price(price), "gold", 16), sell, find_button("Keep", "green"), keep)
	# (the card weighed it by its model — Stones.settle on `shown`: the find takes the weight and price, the Sell button too)
	view.built.connect(func(_p: Node3D) -> void:
		s.tier = shown.tier
		if shown.has("gt"): s.gt = shown.gt)
	view.built.connect(func(_p: Node3D) -> void:
		# (22.12: an Astra skull is priced by its genes too, but not weighed — its Value moved and Sell kept the old price)
		if s.has("astra") and String(s.get("form", "")) == "skull" and int(shown.value) != int(s.value):
			s.value = shown.value
			Save.note_price(s)
			if is_instance_valid(_btn_row): sell_text(_btn_row, roundi(float(s.value) * Save.coin_mul()))
			return
		if not shown.get("gm", false) or s.get("gm", false): return
		for k in ["g", "value", "gm"]: s[k] = shown[k]
		Save.note_price(s)
		if is_instance_valid(_btn_row):
			sell_text(_btn_row, roundi(float(s.value) * Save.coin_mul())))
	if reply != "":
		var b := find_button(reply, "gold")
		# Only the prologue needs the row later. Both callbacks hold this Reveal through
		# finished, so keeping their factory on the Reveal itself would retain every find.
		b.set_meta("make_row", make_row)
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(func():
			b.disabled = true
			replied.emit())
		_btn_row = b
	else:
		_btn_row = make_row.call()
	v.add_child(_btn_row)
	# once in a game: the first find a plesiosaur circles, it swallows — there, on its card (Swim.gulp). The card stays,
	# the plesiosaur alone on it; the find is the player's still, to be won back (hunt)
	if name_as == "":
		gulp_watch(view, v, _btn_row, func() -> Control:
			Save.d.coll.append(kept_entry(s, {id = s.id, sid = s.sid, kind = s.get("kind", "crystal"), gi = s.gi, traits = s.get("traits", []), legend = s.get("legend", false), g = s.g, value = s.value, tier = s.tier,
				area = Save.area(), dl = mini(int(Save.d.depth_sel[Save.area()]), int(Save.d.depth[Save.area()])), gulp = true}))
			Save.paid(s.get("id", -1))
			Diag.note("the plesiosaur swallowed " + Stones.name_of(s))
			return action_row(find_button("Later", "dark"), func():
				Ov.close()
				await Awards.say_after_find(says_before)
				finished.emit(), hunt_button(), hunt))

## a card's Sell button told its new price (once the stone was weighed by its model)
static func sell_text(row: Node, price: int) -> void:
	var bs := row.find_children("*", "Button", true, false)
	# (13.12) a kintsugi card keeps its buttons on its back while the face is broken: they are not under the card then
	var back: Node = row.get_meta("back_row") as Node if row.has_meta("back_row") else null
	if is_instance_valid(back) and not row.is_ancestor_of(back):
		bs.append_array(back.find_children("*", "Button", true, false))
		if back is Button: bs.append(back)
	for b in bs:
		if (b as Button).text.begins_with("Sell" + UI.COIN): (b as Button).text = "Sell" + UI.price(price)

## what goes into the inventory for a kept find: `entry` (what Keep sets: where it was found, the traits and tier as the
## card shows them) and everything else the find carries as it is — its integrity above all (18.11: Keep built its
## entry from a list of fields that left `integ` out, and a Fine find came back from the inventory Pristine, whole
## again), and any gene a test or the admin pinned on it
static func kept_entry(s: Dictionary, entry: Dictionary) -> Dictionary:
	for k in s:
		if not entry.has(k): entry[k] = s[k]
	return entry

## the plesiosaur takes the find from its card (a find's reveal, or its card in the inventory if it never met one
## there): once the stone is built and a plesiosaur is with it, the card's buttons (`row`) wait while it comes; when
## its jaws shut, `taken` does the keeping (the stone marked `gulp`) and gives the buttons the card has from then on —
## and the card says what happened: nothing of the find's on it any more
static var gulp_test := false   # a test key (-- gulp_test): it comes for the find at every opening of its card, and nothing is kept of it

static func gulp_watch(view: SpecView, v: VBoxContainer, row: Control, taken: Callable) -> void:
	if Save.told("gulp") and not gulp_test:
		return
	view.built.connect(func(p: Node3D) -> void:
		var sw: Node = null
		for n in p.find_children("*", "Node3D", true, false):
			if n.has_signal("gulped") and bool(n.get("visits")): sw = n
		if sw == null or (Save.told("gulp") and not gulp_test) or not is_instance_valid(row):
			return
		for b in row.find_children("*", "BaseButton", true, false):
			(b as BaseButton).disabled = true
		if row is BaseButton: (row as BaseButton).disabled = true
		row.create_tween().tween_property(row, "modulate:a", 0.35, 0.4)
		sw.call("gulp", 1.6)
		sw.connect("gulped", func() -> void:
			if gulp_test:
				# (only the show: the card's buttons come back, the save knows nothing)
				if is_instance_valid(row):
					for b in row.find_children("*", "BaseButton", true, false):
						(b as BaseButton).disabled = false
					if row is BaseButton: (row as BaseButton).disabled = false
					row.modulate.a = 1.0
				return
			Save.tell("gulp")
			var next: Control = taken.call()
			Save.persist()
			Sfx.buzz(90)
			if not is_instance_valid(v): return
			for c in view.get_children():
				if c is SpecCallouts: c.queue_free()
			for cn: Dictionary in view.tapped.get_connections():
				view.tapped.disconnect(cn.callable)
			for k: String in ["ribbon_rec", "ribbon_last"]:
				if v.has_meta(k) and is_instance_valid(v.get_meta(k)): (v.get_meta(k) as Node).queue_free()
			for c in v.get_children():
				c.queue_free()
			gulp_info(v)
			next.modulate.a = 0.0
			v.add_child(next)
			# (the buttons come when it has had its look at the player)
			next.create_tween().tween_property(next, "modulate:a", 1.0, 0.5).set_delay(2.2)
		, CONNECT_ONE_SHOT))

## what a swallowed find's card says instead of its weight, worth and genes
static func gulp_info(v: VBoxContainer) -> void:
	# the hunt, where the find's weight and worth were: its ribbon (HuntRibbon) and a line on where it stands
	var hs := HuntRibbon.state()
	var cap := Kit.label("The hunt", 13, UI.display, Kit.AMBER)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_constant_override("outline_size", 0)
	v.add_child(cap)
	v.add_child(HuntRibbon.new())
	var line := Ov.text(HuntRibbon.line_text(hs), 13)
	if bool(hs.lost): line.add_theme_color_override("font_color", Color("#d98a6a"))
	v.add_child(line)

static func hunt_button() -> Button:
	var hs := HuntRibbon.state()
	return find_button(HuntRibbon.button_text(hs), "gold" if HuntRibbon.at_geode(hs) else "ruby")

## after the plesiosaur, for the find (the hunt itself is not made yet)
static func hunt() -> void:
	Ov.close()
	var mn := (Engine.get_main_loop() as SceneTree).current_scene
	if mn and mn.has_method("hunt_next"): mn.call("hunt_next")
	else: Ov.toast("The hunt is not ready yet")

## the joke is over: the stone's own name types in over `name_as`, and the usual buttons come
func unmask(s: Dictionary) -> void:
	if is_instance_valid(_name_l):
		_name_l.text = Stones.name_of(s)
		TitleStrip.fit(_name_l, float(_name_l.get_meta("fit_w", 0.0)))
		_name_l.visible_ratio = 0.0
		_name_l.create_tween().tween_property(_name_l, "visible_ratio", 1.0, 0.6)
	if is_instance_valid(_btn_row) and _btn_row.has_meta("make_row"):
		var parent := _btn_row.get_parent()
		var at := _btn_row.get_index()
		var make_row: Callable = _btn_row.get_meta("make_row")
		_btn_row.queue_free()
		_btn_row = make_row.call()
		parent.add_child(_btn_row)
		parent.move_child(_btn_row, at)

## the stroke under a find's name: how rare the mineral is (Stones.body_tier), in the metals the frames are of (24.12, the
## user: a colour of its own - blue on silver, purple on gold - was a second language)
## (METALS in turn, as the frames read from afar: the edging's light gold is near white in a line this thin)
const STROKES := [Color(0.72, 0.49, 0.35), Color(0.8, 0.86, 0.93), Color(0.95, 0.66, 0.56), Color(0.91, 0.72, 0.42), Color(0.66, 0.52, 0.95)]
static func stroke_col(tier: int) -> Color:
	return STROKES[clampi(tier, 0, 4)]

## a tile's thin rim in its find's metal (26.12: a legend's film runs across it, one colour cannot say it)
const FILM := [Color(0.93, 0.76, 0.45), Color(0.85, 0.5, 0.35), Color(0.74, 0.36, 0.6), Color(0.5, 0.4, 0.87), Color(0.34, 0.55, 0.95), Color(0.38, 0.8, 0.88)]
static func film(u: float) -> Color:
	var f := clampf(u, 0.0, 1.0) * (FILM.size() - 1)
	var i := mini(int(f), FILM.size() - 2)
	return (FILM[i] as Color).lerp(FILM[i + 1], f - i)

static func film_rim(ci: CanvasItem, r: Rect2, rad: float, wd: float) -> void:
	r = r.grow(-wd / 2.0)
	rad -= wd / 2.0
	var pts := PackedVector2Array()
	for k in 4:
		var c := r.position + Vector2(r.size.x - rad if k in [1, 2] else rad, r.size.y - rad if k >= 2 else rad)
		for j in 7: pts.append(c + Vector2.from_angle(PI + PI / 2.0 * (k + j / 6.0)) * rad)
		if k % 2 == 0:       # along the top and the foot the colours need points of their own
			var to := Vector2(r.end.x - rad, r.position.y) if k == 0 else Vector2(r.position.x + rad, r.end.y)
			var from := pts[pts.size() - 1]
			for j in range(1, 8): pts.append(from.lerp(to, j / 8.0))
	pts.append(pts[0])
	var cols := PackedColorArray()
	for p in pts: cols.append(film((p.x - r.position.x) / r.size.x))
	ci.draw_polyline_colors(pts, cols, wd, true)

## where the ink of a label's first letter begins: a letter stands a little in from its line's edge, each by its own
## measure (23.12: the rarity stroke stood out to the left of the name)
static func stroke(ci: CanvasItem, name_: Label, y: float, len_: float, col: Color) -> void:
	var x := _ink_left(name_)
	ci.draw_polyline_colors(PackedVector2Array([Vector2(x, y), Vector2(x + len_ * 0.23, y), Vector2(x + len_, y)]),
		PackedColorArray([col, col, Color(col, 0)]), 1.6, true)

static func _ink_left(l: Label) -> float:
	var line := TextLine.new()
	line.add_string(l.text, l.get_theme_font("font"), l.get_theme_font_size("font_size"))
	var ts := TextServerManager.get_primary_interface()
	var gl := ts.shaped_text_get_glyphs(line.get_rid())
	if gl.is_empty(): return 0.0
	var g: Dictionary = gl[0]
	var pts: PackedVector3Array = ts.font_get_glyph_contours(g.font_rid, int(g.font_size), int(g.index)).get("points", PackedVector3Array())
	if pts.is_empty(): return 0.0
	var x := INF
	for p in pts: x = minf(x, p.x)
	return x + (g.offset as Vector2).x

## One continuous bezel around both the specimen and its label. The window still extends
## behind the panel so rotating a tall specimen cannot expose the back of the case.
const CARD_PAD := 5.0
const CARD_R := 24.0
const INFO_R := 22.0         # overlap, also used by callouts and legendary effects
const TITLE_H := 64.0        # the name in the corner covers this much of the stone's frame
const CHIPS_MAX := 5
## (23.12, the owner; 24.12: the gene's rarity, the mineral's is the stroke under the name) the card's metal tells how
## rare the find's rarest gene is (Stones.frame_tier): the frame, the rims of the
## buttons and of the bookmarks, the bars under the genes, the cross and the heart. Not the meaning's own colours: a gold
## Sell, a green Keep, the price, a rare gene's word. Tempered steel for a legend: straw, purple, blue along the rim.
## Pictures: assets/ui/kit/find/<metal>/, baked by art/astra/find_frame.py
## (26.12, the user: a legend in dark silver read poorer than bronze) up to gold, and past it the film of hot steel
const METALS := ["bronze", "silver", "rose", "gold", "temper"]
static var metal := "gold"    # of the card being built: what its caller adds after stone_card wears it too

static func _worn(n: Object, kind: String) -> Texture2D:
	return Kit.tex("find/%s/%s" % [n.get_meta("metal", "gold"), kind])

## the whole card into another metal: a rare gene came out as the stone was built (a flash runs over the frame)
static func wear(card: Control, m: String, flash := true) -> void:
	metal = m
	if String(card.get_meta("metal", "")) == m: return
	card.set_meta("metal", m)
	(card.get_theme_stylebox("panel") as KitBox).tex = _worn(card, "frame")
	card.queue_redraw()
	for c: Node in card.find_children("*", "Control", true, false):
		if c is RecordRibbon:
			(c as RecordRibbon).metal = m
			(c as RecordRibbon).queue_redraw()
		if not c.has_meta("metal"): continue
		c.set_meta("metal", m)
		if c is GeneGlow: (c as GeneGlow).take_metal()
		if c.has_meta("find_kind"):
			var kind := String(c.get_meta("find_kind"))
			for st: Array in [["normal", kind], ["pressed", kind + "_down"], ["disabled", "dark"]]:
				((c as Button).get_theme_stylebox(st[0]) as KitBox).tex = _worn(c, st[1])
		(c as Control).queue_redraw()
		if flash and (c.has_meta("find_rim")): _flash(c as Control)
	if flash: _flash(card)

static func _flash(c: Control) -> void:
	c.self_modulate = Color(2.2, 2.2, 2.2)
	c.create_tween().tween_property(c, "self_modulate", Color.WHITE, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
## a skull's crystals of its mineral (its title names the mineral), and what is not named on a skull at all: how
## clear those crystals are, specks and clouds inside them
const SKULL_STONE := ["sk_crown", "sk_eyes", "sk_fangs", "sk_maw"]
const SKULL_MUTE := ["sk_frost", "sk_wax", "inkspots", "clouds"]
static var chips_max := 0    # a test key (-- chips=N): at most N gene badges and no record line - every card holds as much (showcase)
static var info_h := 0.0     # a test key (-- card_h=N): the info panel this tall whatever it holds, so every card is one size (showcase)

## the stone is its species' atlas record (the most valuable ever found, the atlas's picture of it): sold, the page
## turns grey (Atlas.best_kept)
static func is_record(s: Dictionary) -> bool:
	if not s.has("id"): return false
	Save.mend_best(Stones.atlas_id(s))
	var e: Dictionary = Save.d.atlas.get(Stones.atlas_id(s), {})
	return e.has("best") and int(e.best.id) == int(s.id)

## (24.12) Astra's own legendary effects of the card (her round 7, art/astra: res://scripts/astra/card_<id>.gd, `attach`), on a
## stone of her builders: the record's `astra_fx`. Only the tester's panel gives them (Admin.pick_astra), the game does not yet
const ASTRA_FX := {lightning = "Living lightning", lava = "Lava", frost = "Frost bloom", aurora = "Northern lights", phoenix = "Phoenix", kintsugi = "Kintsugi", levitation = "Levitation", den = "Cave bear", fluor = "Fluorescence", heart = "Star heart"}

## the info panel of the find card (and of a mine's: MinesSky): the screens' stone, round at the top, `v` in it
static func lining(v: Control) -> PanelContainer:
	# The lining overlaps the stone by the radius of its two upper corners.
	var info := PanelContainer.new()
	var ist := StyleBoxFlat.new()
	ist.bg_color = Color.WHITE
	ist.corner_radius_top_left = int(INFO_R)
	ist.corner_radius_top_right = int(INFO_R)
	ist.corner_detail = 24
	ist.corner_radius_bottom_left = int(CARD_R - CARD_PAD)
	ist.corner_radius_bottom_right = int(CARD_R - CARD_PAD)
	ist.content_margin_left = 16
	ist.content_margin_right = 16
	ist.content_margin_top = 16
	ist.content_margin_bottom = 14
	info.add_theme_stylebox_override("panel", ist)
	info.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var slate := Control.new()
	slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slate.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	slate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rock := Kit.tex("stone_big")
	slate.draw.connect(func():
		const S := 3.0               # tile px per point, as the window draws it (Kit.FRAMES.window)
		slate.draw_set_transform(-slate.position, 0.0, Vector2.ONE / S)
		slate.draw_texture_rect(rock, Rect2(Vector2.ZERO, info.size * S), true)
		slate.draw_set_transform(-slate.position, 0.0, Vector2.ONE)
		# the stone's shade fading down into the panel
		for i in 10:
			slate.draw_rect(Rect2(0, i, info.size.x, 1), Color(0, 0, 0, 0.3 * (1.0 - i / 10.0))))
	info.add_child(slate)
	info.resized.connect(slate.queue_redraw)
	info.add_child(v)
	return info

## mark: the record's ribbon may show (the atlas passes false for a record that was sold)
static func stone_card(v: VBoxContainer, s: Dictionary, view_h: float, on_close := Callable(), mark := true) -> SpecView:
	# the card's own box becomes the info panel's content: the stone goes above it, edge to edge
	var card := v.get_parent() as PanelContainer
	metal = METALS[Stones.frame_tier(s)]
	card.set_meta("metal", metal)
	card.add_theme_stylebox_override("panel", _find_box("frame", CARD_PAD))
	card.remove_child(v)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", int(-INFO_R))
	card.add_child(outer)
	# Awards (a secret): two minutes looking at one stone
	var stare := Timer.new()
	stare.wait_time = 120.0
	stare.one_shot = true
	stare.autostart = true
	stare.timeout.connect(func(): Awards.once("patience"))
	outer.add_child(stare)
	v.add_theme_constant_override("separation", 10)
	var so := Spec.of_stone(s)
	var frame := PanelContainer.new()
	var fst := StyleBoxFlat.new()
	fst.bg_color = Color.WHITE
	fst.corner_radius_top_left = int(CARD_R - CARD_PAD)
	fst.corner_radius_top_right = int(CARD_R - CARD_PAD)
	fst.anti_aliasing = true
	frame.add_theme_stylebox_override("panel", fst)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var view := SpecView.new(384)
	view.custom_minimum_size = Vector2(320, view_h + INFO_R)
	frame.add_child(view)
	outer.add_child(frame)
	view.show_spec(so)
	# the stone in the middle of what is left free: below the name, above the panel's lip (the camera rises a little)
	view.resized.connect(func():
		var cam := view.studio.cam
		var span := 2.0 * 6.6 * tan(deg_to_rad(28.0) / 2.0)    # what the studio's camera sees across, at the stone
		var per_pt := span / (view.size.x if view.size.y > view.size.x else view.size.y)
		cam.v_offset = (TITLE_H - INFO_R) / 2.0 * per_pt)
	# over the stone: a shade under the name, the name in the corner with a short rule in the rarity's colour, the ✕
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.set_color(0, Color(0, 0, 0, 0.55))
	gg.set_color(1, Color(0, 0, 0, 0))
	gt.gradient = gg
	gt.fill_from = Vector2(0.5, 0)
	gt.fill_to = Vector2(0.5, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 92
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_child(shade)
	var head := VBoxContainer.new()
	head.position = Vector2(20, 15)
	head.add_theme_constant_override("separation", 0)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := Kit.label(String(s.get("name_as", Stones.name_of(s))), 26, UI.display, Color("#f6eddb"))
	_name_l = name_l
	name_l.add_theme_constant_override("outline_size", 0)
	name_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	name_l.add_theme_constant_override("shadow_offset_y", 1)
	head.add_child(TitleStrip.wrap(name_l))
	# (23.12: close under the name, as its underline)
	head.add_theme_constant_override("separation", -5)
	var hue := stroke_col(Stones.body_tier(s))
	var rule := ColorRect.new()
	rule.color = Color.TRANSPARENT
	rule.custom_minimum_size = Vector2(52, 8)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		stroke(rule, name_l, 4.0, 52.0, hue))
	name_l.draw.connect(rule.queue_redraw)   # (another name, another first letter: unmask)
	rule.set_meta("name_rule", true)   # (CardDeathless: it falls with the name)
	head.add_child(rule)
	view.add_child(head)
	# (a long name would run under the ✕: one line still, its end fading out before the ✕, slid along with a finger)
	var fit := func() -> void: TitleStrip.fit(name_l, view.size.x - 20.0 - (100.0 if on_close.is_valid() else 20.0))   # (the ✕ and the heart left of it)
	view.resized.connect(fit)
	fit.call_deferred()
	if on_close.is_valid():
		var x := thin_close(true)
		x.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		x.position = Vector2(-52, 9)
		x.pressed.connect(on_close)
		view.add_child(x)
		# (21.12) a favourite: a heart in the ✕'s look, left of it; filled in the ✕'s rim colour (not red — the find
		# keeps the eye). A favourite is never offered in "Sell duplicates", and selling it asks twice
		# (a stone sold has none: there is nothing to keep — 24.12, the user; `mark`: it is still in the inventory)
		if mark:
			var fav := thin_heart(s)
			fav.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			fav.position = Vector2(-96, 9)
			view.add_child(fav)
	var info := lining(v)
	if info_h > 0.0:
		info.custom_minimum_size.y = info_h
		# the buttons (added by the caller, last) sit at the panel's foot on every card
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
		(func():
			if not is_instance_valid(v) or v.get_child_count() < 2: return
			var gap := Control.new()
			gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(gap)
			v.move_child(gap, v.get_child_count() - 2)).call_deferred()
	outer.add_child(info)
	# A sold atlas record can have a fact, a note and three rows of long gene names.
	# Leave ordinary cards centred. For a tall one, reserve the safe area first, then
	# take only the missing height from the window. Chips can arrive or disappear later.
	var fit_height := func() -> void:
		if not is_instance_valid(info) or not info.is_inside_tree() or card.get_parent() != Ov.holder(): return
		var top := ceilf(UI.safe_top()) + 4.0
		var bottom := ceilf(UI.safe_bottom()) + 4.0
		var room := floorf(card.get_viewport_rect().size.y) - info.get_combined_minimum_size().y - 2.0 * CARD_PAD
		if room - view_h < 2.0 * maxf(top, bottom):
			Ov.keep_clear(top, bottom)
		else:
			Ov.keep_clear(0, 0)
		view.custom_minimum_size.y = minf(view_h, maxf(1.0, room - top - bottom)) + INFO_R
	info.minimum_size_changed.connect(fit_height)
	fit_height.call_deferred()
	# The record bookmarks tuck under the rim, clipped to the lining.
	var gulp: bool = s.get("gulp", false)
	if mark and chips_max == 0 and not s.has("name_as") and not gulp and is_record(s):
		var rr := RecordRibbon.make(card, info)
		rr.metal = metal
		rr.head = "Atlas record"
		rr.lines = PackedStringArray(["Your finest " + AlbumCard.name_of(Stones.atlas_id(s))])   # (24.12: a skull has a page of its own, not its mineral's)
		# (the atlas's own first note says it already)
		rr.rule_id = "" if Save.told("c_atlas") else "rule_atlas"
		rr.rule = "Sold, its atlas page turns grey."
		info.add_child(rr)
		v.set_meta("ribbon_rec", rr)
	# the last kept stone with a gene an achievement shows (Awards.last_genes): a shorter green ribbon in the left corner
	var lastg := Awards.last_genes(s) if chips_max == 0 and not s.has("name_as") and not gulp else PackedStringArray()
	if not lastg.is_empty():
		# a tap on it names them (many have no badge: the life on a stone is shown by its callouts only)
		var lr := RecordRibbon.make(card, info, true)
		lr.metal = metal
		lr.head = "Last examples of:"
		for t in lastg: lr.lines.append(t.substr(0, 1).to_upper() + t.substr(1))
		lr.rule_id = "rule_awards"
		lr.rule = "Sold, %s grey in the awards." % ("they turn" if lastg.size() > 1 else "it turns")
		info.add_child(lr)
		v.set_meta("ribbon_last", lr)
	var rim := _info_rim(card, info)
	rim.name = "InfoRim"   # (CardKintsugi hides it while the block it lies on is broken)
	card.add_child(rim)
	# (the plesiosaur swallowed it: the card has only the plesiosaur, and says so)
	if gulp:
		gulp_info(v)
		return view
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	# (a gem cut at the lapidary's wheel weighs in carats — Lapidary)
	var wl := _stat(stats, "Weight", ("%s ct" % str(float(s.ct))) if s.has("ct") else Stones.fmt_weight(int(s.g)))
	# the condition: how carefully it was dug out (the old grade letter is gone). A stone from a geode or a reward
	# was never blasted: pristine
	var cond := Stones.condition(int(s.get("integ", 100)))
	var ci := int(cond[0])
	# (by its place in the list, not the old thresholds: Pristine is 88 and up now, Fine 70 — 20.11)
	var cix := Stones.CONDITION.find(cond)
	if s.get("astra", "") == "trilobite" and String(s.get("cut", "")) == "":
		var preserved: int = (load("res://scripts/astra/trilobite.gd") as GDScript).call("preservation", int(s.get("astra_seed", s.id)), int(s.get("integ", 100)))
		_stat(stats, "Preserved", "%d%%" % preserved)
	elif s.get("mended", false): _stat(stats, "Condition", "Mended", UI.GOLD)
	else: _stat(stats, "Condition", String(cond[1]), [Color("#8bdabb"), Kit.CREAM, Color("#f0b040"), Color("#ff8071")][clampi(cix, 0, 3)])
	var vl := _stat(stats, "Value", UI.fmt(int(s.value)), UI.GOLD)
	v.add_child(stats)
	# lightning in the stone does not keep to its frame (CardBolt): it leaps to the card's rim, a button, the price
	view.built.connect(func(p: Node3D) -> void:
		CardBolt.attach(card, view, v, vl, p, s)
		# and frost on the stone frosts its card over (CardFrost)
		CardFrost.attach(card, view, info, p)
		# and lava drips onto its card's brass (CardLava)
		CardLava.attach(card, view, info, p)
		# and the cloud of butterflies settles on its card too (CardFlies)
		CardFlies.attach(card, view, info, p)
		CardCandle.attach(card, view, info, String(SpecGenome.of(so).get("fx", "")), p, s)
		# and the northern lights make the card a shiny one (CardAurora)
		CardAurora.attach(card, info, p)
		# and levitation lifts the whole card (CardLevitate)
		CardLevitate.attach(card, view, info, p)
		# and the jellyfish swim out over a card sunk in deep water (CardJelly)
		CardJelly.attach(card, view, info, p)
		# and the crystal bloom grows its crystals out of the card's frame too (CardBloom)
		CardBloom.attach(card, view, info, p)
		# and the star heart beats through its card (CardHeart)
		CardHeart.attach(card, view, info, p)
		# and the watching eyes open all over their card (CardEyes)
		CardEyes.attach(card, view, info, p)
		# and the awakened trilobite walks out over its card's panel, ploughing the silt (CardTrilobite)
		CardTrilobite.attach(card, view, info, p)
		# and the phoenix burns and rises again over its card (CardPhoenix)
		CardPhoenix.attach(card, view, info, p)
		# and the fluorescent stone keeps a secret on its card's back (CardFluor)
		CardFluor.attach(card, view, info, p, s)
		# and the kitsune pays in fox money: the Value bewitched while the fox is here (CardFox)
		CardFox.attach(card, view, info, vl, String(SpecGenome.of(so).get("fx", "")), p, s))
	# its weight from what was built (Stones.settle, 20.11): the first time the stone is built, the card's figures move to it
	view.built.connect(func(p: Node3D) -> void:
		if Stones.settle(s, p):
			if is_instance_valid(wl): wl.text = Stones.fmt_weight(int(s.g))
			if is_instance_valid(vl): vl.text = UI.fmt(int(s.value))
			if s in Save.d.coll: Save.persist())
	var gene := SpecGenome.of(so)
	# a skull's title says its mineral too, where it has crystals of it: "Wolf Skull with Rock Crystal" (a long one
	# runs along under a finger, TitleStrip) - and so the crown, the eyes and the teeth are not named again below
	var is_skull := String(gene.get("form", "")) == "skull"
	if is_skull and not s.has("name_as"):
		for a in ([SKULL_STONE[0]] if s.has("astra") else gene.accents):   # (Astra's skull always bears its mineral)
			if a in SKULL_STONE:
				name_l.text = "%s with %s" % [Stones.name_of(s), String(Data.SP[s.sid].n)]
				fit.call_deferred()
				break
	# kintsugi breaks the card's panel and mends it with gold; its buttons on the card's back (CardKintsugi)
	var kin_fx := String(gene.fx)
	view.built.connect(func(p: Node3D) -> void: CardKintsugi.attach(card, view, info, v, p, kin_fx, s))
	# and the opal fire turns the panel's slate to opal (CardOpal)
	view.built.connect(func(_p: Node3D) -> void: CardOpal.attach(card, view, info, kin_fx, s))
	# and the starry sky makes the panel a night sky, its traits a constellation (CardStarry)
	var star_fx := "starry" if SpecLegend.has(gene, "starry") else kin_fx   # (or a pair's second half: the storm's)
	view.built.connect(func(_p: Node3D) -> void: CardStarry.attach(card, view, info, star_fx, s))
	# the wolf's moon: a tap and the skull howls; a wolf's tracks across the panel at the new moon (CardMoon)
	view.built.connect(func(p: Node3D) -> void: CardMoon.attach(card, view, info, kin_fx, p))
	# the deer's blossoming horns: the year goes round the card with them — a vine flowers along the frame, its
	# petals fall and lie on the panel, a tap is a gust (CardDeer)
	view.built.connect(func(p: Node3D) -> void: CardDeer.attach(card, view, info, kin_fx, p))
	# the bull's and the musk ox's thunder horns: the strike that leaps to the card is its butt — the card is knocked;
	# a tap teases it, the third and it charges (CardBull, over CardBolt)
	view.built.connect(func(p: Node3D) -> void: CardBull.attach(card, view, info, kin_fx, p))
	# the horse's breath: the card breathes with it, and the steed comes at a tap — hooves, its head out of the steam,
	# a neigh, fire, a gust over the panel (CardSteed)
	view.built.connect(func(p: Node3D) -> void: CardSteed.attach(card, view, info, kin_fx, p))
	# the tyrannosaur's lava awakening: its steps shake the card, its roar cracks the panel's slate and throws ash
	# over it; a tap on the stone wakes it (CardRex)
	view.built.connect(func(p: Node3D) -> void: CardRex.attach(card, view, info, kin_fx, p))
	# (12.12) the lion's roar: a tap and it roars — a shock wave through the card, a second and its paw slashes it
	# (CardRoar); the cave bear's den: the panel a cave wall by torchlight, its paw rakes it, a finger leaves a hand
	# stencil (CardDen)
	view.built.connect(func(p: Node3D) -> void: CardRoar.attach(card, view, info, kin_fx, p, s))
	view.built.connect(func(p: Node3D) -> void: CardDen.attach(card, view, info, kin_fx, p))
	# (14.12) the alligator's lurker: the panel a swamp, its eyes and nostrils above the water; a tap on the stone and
	# its jaws drag one of the panel's words under (CardLurker)
	view.built.connect(func(p: Node3D) -> void: CardLurker.attach(card, view, info, kin_fx, p))
	# (15.12) the fern's spring: the panel the fern's shale with the prints of its forest, which green with the spring;
	# fiddleheads come up from behind the panel and uncoil, then it all goes back to stone; a tap — spores (CardSpring)
	view.built.connect(func(p: Node3D) -> void: CardSpring.attach(card, view, info, kin_fx, p))
	# the triceratops's amber drop: the amber thaws and runs out over the panel; a tap on the stone raps on it
	# (CardAmber)
	view.built.connect(func(p: Node3D) -> void: CardAmber.attach(card, view, info, kin_fx, p))
	# Yaga's fire: the card is night, lit only from the skull's eyes; its gaze burns the words, the fence of her hut
	# rises round the card (CardYaga)
	view.built.connect(func(p: Node3D) -> void: CardYaga.attach(card, view, info, kin_fx, p))
	# deathless: now and then the card falls apart with its skull — the name letter by letter, the figures, the
	# buttons in a heap — and gathers itself again, not always quite right at first (CardDeathless)
	view.built.connect(func(p: Node3D) -> void: CardDeathless.attach(card, view, info, kin_fx, p))
	# and the dragon fire: the card is the shell's outer whorl, its chambers lit by the stone's own wave (CardDragon)
	view.built.connect(func(p: Node3D) -> void: CardDragon.attach(card, view, info, gene, s, p))
	# the chameleon on its twig in the window's corner (CardChameleon); on a skull, its skeleton
	var sk_cham := String(gene.get("form", "")) == "skull"
	view.built.connect(func(_p: Node3D) -> void: CardChameleon.attach(card, view, info, kin_fx, sk_cham))
	if ASTRA_FX.has(String(s.get("astra_fx", ""))):
		view.built.connect(func(p: Node3D) -> void:
			view.live.set_meta("astra_tap", true)
			(load("res://scripts/astra/card_%s.gd" % String(s.astra_fx)) as GDScript).call("attach", {card = card, view = view,
				info = info, box = v, price = vl, name = name_l.get_parent(), stone = p, cam = view.studio.cam, data = s}))
	# (just mended by one: the gold runs in)
	if s.get("mended", false) and int(s.get("id", -2)) == CardKintsugi.pour_id:
		CardKintsugi.pour_id = -1
		view.built.connect(func(p: Node3D) -> void: CardKintsugi.pour(view, p), CONNECT_ONE_SHOT)
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 6)
	# every gene the find rolled, keyed as the builder marks them: [name, rare]; hidden until the stone is built
	var genes := {}
	if String(gene.fx) != "":
		genes.fx = [SpecLegend.name_of(gene), true]
	for id in s.get("traits", []):
		# (a skull's crystals are small: what is inside their glass - a phantom, chlorite, a twin - is not to be seen;
		# moss on it and the colour of its crystals are)
		if is_skull and not id in SpecGenome.SKULL_SEEN: continue
		if id in Stones.NO_GENE: continue
		var t: Dictionary = Data.TR[id]
		genes[id] = [t.n, float(t.p) < 0.06]
		# (on a skull the trait "moss agate" is moss growing on the bone: beside "agate bone" it read as a second
		# agate. One "moss", and none if the skull's own moss is named already)
		if is_skull and id == "moss":
			if (gene.accents as Array).has("sk_moss"): genes.erase(id)
			else: genes[id][0] = "moss"
	for a in gene.accents:
		if is_skull and (a in SKULL_STONE or a in SKULL_MUTE) and a != "sk_maw": continue
		# (a butterfly cloud says it all: not "monarch ×7" beside it as well)
		if SpecLegend.has(gene, "flutter") and String(a).begins_with("fly_"): continue
		if String(gene.fx) == "bloom" and String(a) == "sprout": continue   # (the legend says it)
		var fn := SpecFossil.gene_name(a, gene.get("fossil", {}))
		if String(a).begins_with("sk_"): fn = SpecSkull.gene_name(a, SpecSkull.genes(int(so.seed), gene.get("skull", {})))
		# butterflies by kind, how many of it: "Apollo ×2"
		if String(a).begins_with("fly_"): fn = SpecButterfly.label(String(a).substr(4), (gene.get("fly_kinds", []) as Array).count(String(a).substr(4)))
		# (a skull's crystals are its species: "pyrope crown", not "crystal crown")
		# a pseudomorph says what it replaced, an association who it grew with
		# (a pseudomorph by its look: "cuprite-shaped" — the collector's "after cuprite" read as "later than cuprite")
		if a == "pseudo" and String(gene.get("pseudo", "")) != "": fn = String(Data.SP[gene.pseudo].n).to_lower() + "-shaped"
		if a == "assoc" and String(gene.get("assoc", "")) != "": fn = "with " + String(Data.SP[gene.assoc].n).to_lower()
		if a in ["sk_crown", "sk_eyes", "sk_fangs"]:
			var cn := fn if fn != "" else String(SpecGenome.ACC_N.get(a, a))
			fn = cn.replace("crystal", String(Data.SP[s.sid].n).to_lower())
		genes[a] = [fn if fn != "" else SpecFungi.NAMES[int(gene.shroom)] if a == "mushrooms" else SpecFlora.NAMES[int(gene.get("flora", 0))] if a == "flowers" else SpecGenome.ACC_N.get(a, a), false]
	# (mended with gold by a kintsugi stone: CardKintsugi)
	if s.get("mended", false): genes["mended"] = ["mended with gold", true]
	# dearest first (Worth: the badges are what the price was paid for): the living effect, a skull's skin, then by points
	var traits: Array = s.get("traits", [])
	var order: Array = genes.keys()
	order.sort_custom(func(x: String, y: String) -> bool: return Worth.rank(x, gene) > Worth.rank(y, gene))
	if chips_max > 0:
		for id: String in order.slice(chips_max): genes.erase(id)
		order = order.slice(0, chips_max)
	# a badge for each gene; the first CHIPS_MAX hold their place while the stone builds, the rest wait hidden: once it
	# is built, what did not grow goes and the next ones move up, so the card always names the five dearest that are
	# really there. The callouts are those same five (26.11: nine threads across a skull named what nobody could see)
	var chips := {}
	var badged := []
	for id: String in order:
		var rare: bool = genes[id][1] or (not id in traits and id != "fx" and Worth.rank(id, gene) >= 2.0)
		var c := chip(genes[id][0], rare, not (id in traits) and id != "fx", true)
		c.modulate.a = 0.0
		c.visible = badged.size() < CHIPS_MAX
		chips[id] = c
		badged.append(id)
		flow.add_child(c)
	# (22.12) always in its place under the figures, hidden while empty: a find with no gene of ours got the row only once
	# built — after the buttons, under them
	flow.visible = flow.get_child_count() > 0
	v.add_child(flow)
	# then only what really grew on it stays (a gene the stone's form had no room for is not named),
	# and a tap on a badge (or on the stone) draws threads from name plates to where each grew
	view.built.connect(func(p: Node3D) -> void:
		var grown: Dictionary = p.get_meta("grown", {})
		# what grew on it says how rare it is: the card takes its metal (23.12)
		var an0: Dictionary = p.get_meta("astra_genes", {})
		if not s.has("name_as") and Stones.regrade(s, (an0 if s.has("astra") else grown).keys().filter(func(k: String) -> bool: return grown.has(k) or grown.is_empty())):
			Save.note_price(s)
			if s in Save.d.coll: Save.persist()
			wear(card, METALS[Stones.frame_tier(s)])
		# (astra experiment) its own genes: the root's meta astra_genes {id: name}, where each grew in `grown`
		if s.has("astra"):
			for c0 in chips.values(): (c0 as Label).queue_free()
			chips.clear()
			order.clear()
			genes.clear()
			var an: Dictionary = p.get_meta("astra_genes", {})
			Awards.saw_astra(s, p)
			# (22.12: the worthiest five, brightest first — they stood as she built them, our butterflies last of all)
			var ranked := AstraSpecies.ranked(s, an, grown)
			# (23.12: the rarest, lit, always stands first)
			var lit0 := GeneGlow.pick(s, ranked.map(func(e: Array) -> String: return e[0]))
			if lit0.size():
				for i in range(1, ranked.size()):
					if ranked[i][0] == lit0.id: ranked.push_front(ranked.pop_at(i))
			for e: Array in ranked:
				var id := String(e[0])
				if is_skull and id == "mineral": continue   # (23.12, the owner: the title says it)
				var bright := float(e[1]) >= 1.99
				genes[id] = [String(an[id]), bright]
				order.append(id)
				var ac := chip(String(an[id]), bright, float(e[1]) < 1.2, true)
				ac.modulate.a = 0.0
				chips[id] = ac
				flow.add_child(ac)
			flow.visible = order.size() > 0
		else:
			Awards.saw_grown(s, grown)
		var list := []
		var shown := 0
		for id: String in order:
			var c: Label = chips.get(id)
			if not grown.has(id):
				if c:
					chips.erase(id)
					c.queue_free()
				continue
			if c:
				if shown < CHIPS_MAX:
					c.visible = true
					c.create_tween().tween_property(c, "modulate:a", 1.0, 0.3)
					shown += 1
				else:
					chips.erase(id)
					c.queue_free()
					continue
			list.append({id = id, name = genes[id][0], rare = genes[id][1], pts = grown[id],
				forks = (p.get_meta("grown_forks", {}) as Dictionary).get(id, [])})
		# (23.12, the user) the rarest gene of the find in its own light
		var lit := GeneGlow.pick(s, chips.keys())
		if lit.size():
			flow.move_child(chips[lit.id], 0)   # (and first in the row, the user)
			GeneGlow.put(chips[lit.id], int(lit.tier))
		var own_fx := String(ASTRA_FX.get(String(s.get("astra_fx", "")), ""))
		if own_fx != "":
			flow.visible = true
			flow.add_child(chip(own_fx, true, false, true))
			flow.move_child(flow.get_child(-1), 0)
		# (a test key, `chips_drop`: only the first badge stays — the card must follow its content down, Ov.card)
		if OS.get_cmdline_user_args().has("chips_drop"):
			for id: String in chips.keys().slice(1):
				(chips[id] as Label).queue_free()
				chips.erase(id)
		if list.is_empty():
			if own_fx == "": flow.queue_free()
			return
		var co := SpecCallouts.attach(view)
		co.top_clear = TITLE_H - 10.0
		co.bottom_clear = INFO_R
		co.setup(list)
		var close := func() -> void:
			co.hide_all()
		co.plate_tapped.connect(func(_id: String) -> void: close.call())
		# a tap on the stone opens them all (none picked) or puts them away
		# (an alexandrite's tap is its lamp, SpecView._lamp: its callouts open from the chips only; one already open closes)
		view.tapped.connect(func() -> void:
			if co.open: co.hide_all()
			elif not (is_instance_valid(view.live) and (view.live.get_meta("astra_tap", false) or view.live.get_meta("alex", false) or view.live.get_meta("sprout", false) or view.live.get_meta("wolfmoon", false) or view.live.get_meta("fox_tap", false) or view.live.get_meta("deer_tap", false) or view.live.get_meta("bull_tap", false) or view.live.get_meta("steed_tap", false) or view.live.get_meta("rex_tap", false) or view.live.get_meta("roar_tap", false) or view.live.get_meta("den_tap", false) or view.live.get_meta("lurk_tap", false) or view.live.get_meta("spring_tap", false) or view.live.get_meta("amber_tap", false) or view.live.get_meta("yaga_tap", false) or view.live.get_meta("ff_tap", false) or view.live.get_meta("candle_tap", false) or view.live.get_meta("deathless_tap", false))): co.show_all())
		for it: Dictionary in list:
			var id: String = it.id
			if not chips.has(id): continue
			var c: Label = chips[id]
			c.mouse_filter = Control.MOUSE_FILTER_STOP
			c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			c.gui_input.connect(func(e: InputEvent) -> void:
				if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
					return
				c.accept_event()
				var tw := c.create_tween()
				c.pivot_offset = c.size * 0.5
				tw.tween_property(c, "scale", Vector2(0.92, 0.92), 0.05)
				tw.tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				if not co.open:
					co.show_all(id)
				elif co.sel == id:
					co.hide_all()
				else:
					co.select(id))
		if auto_callouts != "":
			co.show_all.call_deferred("" if auto_callouts == "1" else auto_callouts)
	, CONNECT_ONE_SHOT)
	return view

static var auto_callouts := ""   # for screenshots: open the callouts once built ("1": none picked)

## the middle line of that ribbon in the space the two rects are in (card's and info panel's): up the card's rim on
## either side, round the panel's top corners outside them, across (a heat or a light laid on the band follows it)
const RIM_OUT := 5.0 / 3.6     # the frame's rim strip (rule.png's rows) starts this far in from the card's edge
const RIM_WIDE := 20.0 / 3.6   # and is this wide
const RIM_UP := 46.0           # how far up the card's rim the ribbon fades in
static func rim_path(cg: Rect2, ig: Rect2) -> PackedVector2Array:
	var top := ig.position.y
	var R := INFO_R
	var mid := R + RIM_WIDE / 2.0                      # the ribbon's middle line: just outside the panel's corner
	var cl := Vector2(ig.position.x + R, top + R)      # the corners' centres
	var cr := Vector2(ig.end.x - R, top + R)
	var xl := cg.position.x + RIM_OUT + RIM_WIDE / 2.0  # down the sides: right over the card's own rim
	var xr := cg.end.x - RIM_OUT - RIM_WIDE / 2.0
	var path := PackedVector2Array()
	path.append(Vector2(xl, top + R + RIM_UP))
	path.append(Vector2(xl, top + R))
	for k in 17:
		var a := PI - k * (PI / 2.0) / 16.0
		path.append(cl + Vector2(cos(a) * (cl.x - xl), -sin(a) * mid))
	for k in 17:
		var a := PI / 2.0 - k * (PI / 2.0) / 16.0
		path.append(cr + Vector2(cos(a) * (xr - cr.x), -sin(a) * mid))
	path.append(Vector2(xr, top + R + RIM_UP))
	return path

## a band of colour laid exactly over that ribbon (its legs fading in up the card's rim, as the ribbon's do)
static func draw_on_rim(ci: CanvasItem, cg: Rect2, ig: Rect2, col: Color, wide := RIM_WIDE) -> void:
	var path := rim_path(cg, ig)
	var low := ig.position.y + INFO_R + RIM_UP
	for i in range(path.size() - 1):
		var p0 := path[i]
		var p1 := path[i + 1]
		var n0 := (path[mini(path.size() - 1, i + 1)] - path[maxi(0, i - 1)]).normalized().orthogonal()
		var n1 := (path[mini(path.size() - 1, i + 2)] - path[i]).normalized().orthogonal()
		var f0 := clampf((low - p0.y) / RIM_UP, 0.0, 1.0)
		var f1 := clampf((low - p1.y) / RIM_UP, 0.0, 1.0)
		var c0 := Color(col, col.a * f0 * f0)
		var c1 := Color(col, col.a * f1 * f1)
		# (13.12) a quad as it is: draw_polygon triangulated each one and failed on a degenerate piece — an error a
		# frame, the steed's card spending ~4 ms a frame on it
		if p0.distance_squared_to(p1) < 0.0001: continue
		ci.draw_primitive(PackedVector2Array([p0 - n0 * wide / 2.0, p1 - n1 * wide / 2.0, p1 + n1 * wide / 2.0, p0 + n0 * wide / 2.0]),
			PackedColorArray([c0, c1, c1, c0]), PackedVector2Array())

## The rim includes both junctions with the sides. Keep it in card coordinates
## even while the opening tween scales the card.
static func _info_rim(card: Control, info: Control) -> Control:
	var rim := Control.new()
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.set_meta("metal", metal)
	rim.set_meta("find_rim", true)
	rim.draw.connect(func():
		var band := _worn(rim, "divider")
		var ig: Rect2 = rim.get_global_transform().affine_inverse() * info.get_global_transform() * Rect2(Vector2.ZERO, info.size)
		var origin := ig.position - Vector2(CARD_PAD, CARD_PAD)
		rim.draw_texture_rect(band, Rect2(origin, Vector2(ig.size.x + 2 * CARD_PAD, band.get_height() / 3.0)), false))
	info.item_rect_changed.connect(rim.queue_redraw)
	card.resized.connect(rim.queue_redraw)
	return rim

## The case and its inset buttons share a baked finish (art/astra/find_frame.py).
const BUTTON_TRAVEL := 2.0
static var _price_coin: ImageTexture

static func _find_box(kind: String, pad: float, tint := Color.WHITE) -> KitBox:
	var b := KitBox.new()
	b.tex = Kit.tex("find/%s/%s" % [metal, kind])
	b.margin = Vector4.ONE * (78.0 if kind == "frame" else 42.0)
	b.s = 3.0
	b.tile = false
	b.modulate = tint
	b.set_content_margin_all(pad)
	if kind != "frame":
		var offset := BUTTON_TRAVEL - 1 if kind.ends_with("_down") else -1.0
		b.content_margin_top += offset
		b.content_margin_bottom -= offset
	return b

static func find_button(text: String, kind: String, font_size := 17) -> Button:
	var b := Button.new()
	b.set_meta("metal", metal)
	b.set_meta("find_kind", kind)
	b.text = text
	b.add_theme_font_override("font", UI.display)
	b.add_theme_font_size_override("font_size", UI.step(font_size))
	var ink := Color("#211606") if kind == "gold" else Color("#fff3da")
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, ink)
	b.add_theme_color_override("font_disabled_color", Color("#94928b"))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.42))
	b.add_theme_constant_override("outline_size", 0 if kind == "gold" else 2)
	var plate := _find_box(kind, 10)
	var down := _find_box(kind + "_down", 10)
	b.add_theme_stylebox_override("normal", plate)
	b.add_theme_stylebox_override("hover", plate)
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("hover_pressed", down)
	b.add_theme_stylebox_override("disabled", _find_box("dark", 10, Color(0.72, 0.72, 0.72, 0.42)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Sfx.buzz(8)
		Sfx.play("click"))
	if text.contains(UI.COIN):
		# Filter the fine engraving at text size. Darken transparent edge pixels
		# before averaging so the magenta fringe stays out of the gold.
		if not _price_coin:
			var coin := Kit.tex("icons/coin").get_image()
			coin.premultiply_alpha()
			coin.generate_mipmaps()
			_price_coin = ImageTexture.create_from_image(coin)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# Kit measures the coin from the normal margins. Sink it with the lettering.
		b.draw.connect(func():
			var inset := b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED, BaseButton.DRAW_DISABLED]
			if inset: b.draw_set_transform(Vector2(0, BUTTON_TRAVEL))
			Kit._coin_in(b, _price_coin)
			if inset: b.draw_set_transform(Vector2.ZERO))
	return b

## a quiet ✕ over the stone or in a window's corner: the bare glyph (23.12: it had a ring on a dark disc)
static func thin_close(on_find := false) -> Button:
	var b := Button.new()
	b.size = Vector2(44, 44) if on_find else Vector2(34, 34)
	b.custom_minimum_size = b.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.set_meta("metal", metal if on_find else "gold")
	b.draw.connect(func(): _find_disc(b, 0))
	b.set_meta("thin_close", true)   # (CardDeathless: it falls with the rest, a copy drawn the same way)
	b.pressed.connect(func():
		Sfx.buzz(8)
		Sfx.play("click"))
	return b

## The 36 pt cells (a bare glyph each) sit in 44 pt hit areas. The three glyphs share one strip.
static func _find_disc(b: Button, index: int) -> void:
	var tex := _worn(b, "controls")
	var px := tex.get_height()
	var dst := Rect2(b.size * 0.5 - Vector2(18, 18), Vector2(36, 36))
	var tint := Color(0.7, 0.7, 0.7) if b.button_pressed else Color.WHITE
	b.draw_texture_rect_region(tex, dst, Rect2(index * px, 0, px, px), tint)

## the favourite heart beside the ✕: same circle and rim, a heart outline; on, the heart is filled in the rim colour
static func thin_heart(find: Dictionary) -> Button:
	# (the atlas and the awards show their own copy of the record: the heart is the kept stone's)
	var s := find
	for st: Dictionary in Save.d.coll:
		if int(st.get("id", -1)) == int(find.get("id", -2)): s = st
	var b := Button.new()
	b.size = Vector2(44, 44)
	b.custom_minimum_size = b.size
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.set_meta("metal", metal)
	b.draw.connect(func(): _find_disc(b, 2 if s.get("fav", false) else 1))
	b.pressed.connect(func():
		s.fav = not bool(s.get("fav", false))
		Sfx.buzz(8)
		Sfx.play("click")
		Save.persist()
		b.queue_redraw())
	return b

## two quiet buttons side by side: [left] [right]
static func action_row(left: Button, on_left: Callable, right: Button, on_right: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for pair in [[left, on_left], [right, on_right]]:
		var b: Button = pair[0]
		b.custom_minimum_size = Vector2(0, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pair[1])
		h.add_child(b)
	return h

## a golden frame for legendary finds: light running round it, sparks of colour, like a golden card
static func legend_frame() -> ColorRect:
	var fr := ColorRect.new()
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;
void fragment(){
	vec2 d = min(UV, 1.0 - UV);
	float e = min(d.x, d.y);
	float band = 1.0 - smoothstep(0.0, 0.035, e);
	float ang = atan(UV.y - 0.5, UV.x - 0.5) / 6.2832;
	float run = pow(0.5 + 0.5 * sin((ang - TIME * 0.35) * 6.2832 * 2.0), 8.0);
	vec3 gold = vec3(1.0, 0.75, 0.3);
	vec3 hue = 0.5 + 0.5 * cos(6.2832 * (ang * 2.0 + TIME * 0.2 + vec3(0.0, 0.33, 0.67)));
	vec3 c = mix(gold, hue, 0.35) * (0.55 + 1.6 * run);
	float glow = (1.0 - smoothstep(0.0, 0.12, e)) * 0.35 * (0.6 + 0.4 * run);
	COLOR = vec4(c * 1.4, clamp(band + glow, 0.0, 1.0));
}
"
	var m := ShaderMaterial.new()
	m.shader = sh
	fr.material = m
	return fr

static func _row(box: VBoxContainer, k: String, val: String, col := UI.INK) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var a := UI.label(k, 15, UI.body, UI.MUTED)
	a.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(a)
	# a long value (three growths, a legendary effect) wraps onto more lines instead of pushing the card off screen
	var b := UI.label(val, 15, UI.body_bold, col)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(60, 0)
	h.add_child(b)
	box.add_child(h)

## one figure under the specimen: a small muted caption over a bold value
static func _stat(box: HBoxContainer, k: String, val: String, col := UI.INK) -> Label:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_constant_override("separation", 0)
	var out: Label = null
	for l in [UI.label(k, 12, UI.body, UI.MUTED), UI.label(val, 17, UI.body_bold, col)]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		out = l
	box.add_child(c)
	return out

## A gene over its brass bar with notched tails (the kit's own, 23.12: the owner likes it better than facets).
## GeneGlow runs 2.5 pt above the label's bottom.
static func chip(t: String, rare := false, growth := false, on_find := false) -> Label:
	var dim := Color("#b5bfca") if on_find else Kit.DIM
	var l := Kit.label(UI.sentence(t), 13, UI.body_bold, Kit.AMBER if rare else dim if growth else Kit.CREAM)
	l.set_meta("chip", true)    # (a butterfly off the card may sit on its bar: CardFlies)
	l.add_theme_constant_override("outline_size", 2 if on_find else 3)
	var st := StyleBoxEmpty.new()
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 1
	st.content_margin_bottom = 7
	l.add_theme_stylebox_override("normal", st)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.set_meta("metal", metal if on_find else "gold")
	var tint := Color.WHITE if rare else Color(0.4, 0.37, 0.33, 0.55) if growth else Color(0.85, 0.8, 0.74, 0.85)
	if on_find and growth and not rare: tint = Color(0.62, 0.6, 0.58, 0.75)   # (its word is lighter here too)
	l.draw.connect(func():
		const H := 6.0
		var tex := _worn(l, "underline") if on_find else Kit.tex("underline")
		var ts := tex.get_size()
		var ep := H * 4.0 / 8.0            # one end, its notched tail, in points
		var e := ts.y * ep / H
		var y := l.size.y - H + 0.5
		var w := l.size.x
		l.draw_texture_rect_region(tex, Rect2(0, y, ep, H), Rect2(0, 0, e, ts.y), tint)
		l.draw_texture_rect_region(tex, Rect2(ep, y, w - ep * 2, H), Rect2(e, 0, ts.x - e * 2, ts.y), tint)
		l.draw_texture_rect_region(tex, Rect2(w - ep, y, ep, H), Rect2(ts.x - e, 0, e, ts.y), tint))
	return l
