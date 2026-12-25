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
		if all or not bad.is_empty():
			print("TEXT %s | %s %d | %s | %s" % [",".join(bad) if bad.size() else "ok", fam, fs, txt.replace("\n", " / ").left(70), root.get_path_to(c)])
	print("TEXT total %d" % n)
