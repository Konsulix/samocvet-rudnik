## (22.12) Shades and limonite are no genes: for n stones of each of Astra's species, through the card's stage
## (SpecStudio.seat) — no badge of them, the gem cut from the stone keeps the colour it had by the badge, the price by
## what it lost; then a stone of an old save (its colour kept as a badge) reads the same.
## godot --headless --path godot res://tests/astra_tint.tscn -- save=tint_x [n=20] [sp=smoky,garnet]
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(a.get("n", 20))
	var bad := 0
	for sp: String in (String(a.sp).split(",") if a.has("sp") else Stones.ASTRA_OF.values()):
		var sid := String(Stones.ASTRA_OF.find_key(sp))
		var A := load("res://scripts/astra/%s.gd" % sp) as GDScript
		var plain := 0
		var tints := {}
		var kept := {}
		var v0 := 0
		var v1 := 0
		for i in n:
			var id := 900000 + i * 7919
			var st := {id = id, sid = sid, kind = "nugget" if sid == "gold" else "crystal", gi = 2, traits = [], legend = false, g = 300, dl = 1, area = 0, integ = 100}
			Stones.astra_mark(st)
			Save.d.astra_g = {}
			# as it was: every badge of the builder a gene
			var raw: Node3D = A.call("build", id, {integ = 100})
			var old := {}
			for k: String in raw.get_meta("astra_genes"): old[k] = String((raw.get_meta("astra_genes") as Dictionary)[k])
			raw.free()
			var was := {}
			for k: String in old:
				if not k.begins_with("life_"): was[k] = old[k]
			Save.d.astra_g[str(id)] = was.duplicate()
			var c0 := Stones.gem_colour(st)
			var g0 := Awards._astra_genes(st)
			# (what the old points were: astra_plain keys paid too)
			var lost := was.keys().filter(func(k: String) -> bool: return Stones.astra_plain(sid, k))
			v1 += Stones.price(st, 0, 1)
			var st0 := st.duplicate()
			Save.d.astra_g[str(id)] = {}
			for k: String in was: Save.d.astra_g[str(id)][k + "_x" if k in lost else k] = was[k]
			v0 += Stones.price(st0, 0, 1)
			# now: built as the game builds it
			Save.d.astra_g = {}
			var p := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
			Awards.saw_astra(st, p)
			var rec: Dictionary = Save.d.astra_g[str(id)]
			var names: Dictionary = p.get_meta("astra_genes")
			for k: String in names:
				if Stones.astra_plain(sid, k): bad += 1
			for k: String in lost:
				if names.has(k) or (p.get_meta("grown") as Dictionary).has(k): bad += 1
				kept[k] = int(kept.get(k, 0)) + 1
			if Stones.gem_colour(st) != c0:
				bad += 1
				print("COLOUR ", sid, " ", id, " ", was, " -> ", rec)
			var g1 := Awards._astra_genes(st).filter(func(t: String) -> bool: return t.begins_with("pal:"))
			if g1 != g0.filter(func(t: String) -> bool: return t.begins_with("pal:")) or g0.has("tr:limonite"):
				bad += 1
				print("AWARD ", sid, " ", id, " ", g0, " -> ", g1)
			if rec.has("_tint"): tints[rec._tint] = int(tints.get(rec._tint, 0)) + 1
			plain += int(rec.has("_rock"))
			p.free()
		print("TINT %s: n=%d no longer genes %s, colours %s, rock known %d, mean price %d -> %d" % [sid, n, str(kept), str(tints), plain, v0 / n, v1 / n])
	print("TINT bad: ", bad)
	get_tree().quit()
