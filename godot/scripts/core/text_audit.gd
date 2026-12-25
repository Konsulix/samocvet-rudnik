class_name TextAudit
## A look at every word on the screen (25.12): `-- ... shot=user://a.png text_audit` prints a line for each label or button
## whose words do not fit: CUT (an ellipsis or clipped), WIDE / TALL (longer than its own box), OUT (past the plate or window
## it stands on), EDGE (past the screen), and with text_audit=all every word with its font and size.

static func run(root: Node, all := false) -> void:
	var view := root.get_viewport().get_visible_rect()
	var n := 0
	for c: Control in root.find_children("*", "Control", true, false):
		if not (c is Label or c is Button) or not c.is_visible_in_tree(): continue
		var txt: String = c.get("text")
		if txt.strip_edges() == "": continue
		var alpha := 1.0
		var p: Node = c
		while p is CanvasItem:
			alpha *= (p as CanvasItem).modulate.a
			p = p.get_parent()
		if alpha < 0.05: continue
		n += 1
		var font: Font = c.get_theme_font("font")
		var fs: int = c.get_theme_font_size("font_size")
		var fam := font.get_font_name()
		var bad := []
		var r := c.get_global_rect()
		var words := r
		if c is Label:
			var l := c as Label
			var wrap := l.autowrap_mode != TextServer.AUTOWRAP_OFF
			var w := 0.0
			for line in txt.split("\n"): w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
			if not wrap and w > l.size.x + 1.0:
				bad.append("CUT" if l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING else "WIDE")
			if wrap and l.get_visible_line_count() < l.get_line_count(): bad.append("CUT")
			var h := float(l.get_line_count()) * l.get_line_height()
			if h > l.size.y + 2.0: bad.append("TALL")
			if not wrap:
				var k := l.get_global_transform().get_scale().x
				var x0 := r.position.x
				if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: x0 += (r.size.x - w * k) / 2.0
				elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT: x0 += r.size.x - w * k
				words = Rect2(Vector2(x0, r.position.y), Vector2(w * k, r.size.y))
		else:
			var b := c as Button
			var sb := b.get_theme_stylebox("normal")
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
			if w > b.size.x + 1.0: bad.append("CUT" if b.clip_text else "WIDE")
		var scrolls := false
		var q := c.get_parent()
		while q is Control:
			if q is ScrollContainer: scrolls = true
			if q is PanelContainer or q is Panel or q is Button:
				var pr := (q as Control).get_global_rect().grow(-1.0)
				if words.position.x < pr.position.x or words.end.x > pr.end.x or (not scrolls and (words.position.y < pr.position.y - 4.0 or words.end.y > pr.end.y + 4.0)): bad.append("OUT")
				break
			q = q.get_parent()
		if not scrolls and (words.position.x < view.position.x or words.end.x > view.end.x): bad.append("EDGE")
		var up := c.get_parent()
		while up:
			if up is ScrollContainer or up is AtlasPages: scrolls = true
			up = up.get_parent()
		if not scrolls and (words.position.y < view.position.y - 2.0 or words.end.y > view.end.y + 2.0): bad.append("EDGE")
		if not fs in [UI.TINY, UI.NOTE, UI.TEXT, UI.FIGURE, UI.TITLE, UI.NAME] and fs < 30: bad.append("SIZE")
		if fam.begins_with("Alegreya") and fs < UI.TINY: bad.append("SMALL")
		if all or not bad.is_empty():
			print("TEXT %s | %s %d | %s | %s" % [",".join(bad) if bad.size() else "ok", fam, fs, txt.replace("\n", " / ").left(70), root.get_path_to(c)])
	print("TEXT total %d" % n)

## every screen and window in one run, each looked over and shot: `-- save=<copy> quiet text_tour=home|cards|level` →
## user://tour_<name>.png
static func tour(m: Node, which: String) -> void:
	var tree := m.get_tree()
	var steps: Array = []
	var home := func(a: int) -> void:
		Save.d.area = a
		m.call("go", "home")
	if which == "home":
		for a in 5: steps.append(["mine%d" % a, home.bind(a)])
		steps.append(["next", func(): m.get("screen").call("_open_next")])
		steps.append(["level", func(): m.get("screen").call("_level_panel", 3, [])])
		steps.append(["boss", func(): m.get("screen").call("_boss_panel", [])])
		steps.append(["settings", Chrome.settings])
		steps.append(["story_card", Chrome.story_card])
		steps.append(["arc", func(): m.get("screen").call("_arc_told")])
		steps.append(["win", func(): m.call("_win_card", {n = 143, coins = 12152, mined = {iron = 11, ore = 9}})])
		for a in 5: steps.append(["replay%d" % a, func(): m.call("_replay_card", a, 1, 2, 1250)])
		for t in ["", "faces", "frames", "titles"]: steps.append(["prof_" + t, func():
			if t == "": ProfileCard._build()
			else:
				ProfileCard.tab = t
				ProfileCard._edit()])
		steps.append(["frame", func(): ProfileCard.award_frame(1)])
		steps.append(["toast", func(): Ov.toast("Back in Whalebone Cove · leftover ore sold for 1,250 coins")])
		steps.append(["map", func(): m.call("go", "map")])
	elif which == "cards":
		steps.append(["stones", func(): m.call("go", "stones")])
		steps.append(["cut", func(): m.get("screen").call("_cut_first")])
		for k in 4: steps.append(["card%d" % k, func():
			var st := Stones.roll(700 + k, 3, 2.0, 3)
			st.merge([{sid = "realgar", kind = "crystal", form = "skull", beast = "longhorn"}, {sid = "petrified_wood", kind = "fossil"},
				{sid = "smoky", kind = "druse"}, {sid = "nativecu", kind = "nugget"}][k], true)
			m.get("screen").call("_open_stone", st)])
		steps.append(["cabinet", func(): m.call("go", "museum")])
		steps.append(["jewels", func():
			m.call("go", "stones")
			m.get("screen").call("_jewels")])
		steps.append(["shop", func():
			for sc: ScrollContainer in m.get("screen").find_children("*", "ScrollContainer", true, false): sc.scroll_vertical = 99999])
		for t: Array in Awards.TABS:
			steps.append(["aw_" + String(t[0]), func():
				Awards.tab = String(t[0])
				m.call("go", "awards")])
		steps.append(["aw_sheet", func(): m.get("screen").call("_open_first")])
		for a in 5: steps.append(["atlas%d" % a, func():
			Atlas.start_area = -1
			m.call("go", "atlas")
			for n in m.get("screen").find_children("*", "AtlasPages", true, false): n.call("go_to", a)])
	elif which == "level":
		var lv := func(a: int, dl: int, boss: bool) -> void:
			Save.d.area = a
			m.call("show_level", 143, [], dl, LevelGen.boss_fight(a) if boss else LevelGen.make(a, dl, 7, true, 3))
		for a in 5: steps.append(["play%d" % a, lv.bind(a, 5, false)])
		steps.append(["out", func(): m.get("screen").call("_out_of_moves")])
		steps.append(["leave", func(): m.get("screen").call("_on_quit")])
		steps.append(["buy", func(): m.get("screen").call("_buy_booster", Data.BOOSTS[1])])
		for a in 5: steps.append(["fight%d" % a, lv.bind(a, 9, true)])
	for s: Array in steps:
		Ov.close(false)
		(s[1] as Callable).call()
		await tree.create_timer(3.0 if which == "level" and String(s[0]).left(4) in ["play", "figh"] else 1.6).timeout
		await RenderingServer.frame_post_draw
		print("== ", s[0])
		run(tree.root, OS.get_cmdline_user_args().has("text_audit=all"))
		m.get_viewport().get_texture().get_image().save_png("user://tour_%s.png" % s[0])
	tree.quit()
