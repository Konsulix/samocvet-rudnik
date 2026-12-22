## (22.12) Which genes of Astra's stones get one of the card's five badges: in the order she built them and by AstraSpecies.rank.
## godot --headless --path godot res://tests/astra_badges.tscn -- save=x sp=quartz,gold [n=40] [from=1]
extends Node
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var full := 0
	var built := 0
	var out := {}   # gene name → [on stones with more than five, hidden before, hidden now]
	var ex: Array = []
	for sid: String in String(a.get("sp", "quartz")).split(","):
		for sd in range(int(a.get("from", 1)), int(a.get("from", 1)) + int(a.get("n", 40))):
			var st := {id = sd, sid = sid, kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 50, area = 0, dl = 1, test = true, integ = 100, gm = true}
			Stones.astra_mark(st)
			var r := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
			var an: Dictionary = r.get_meta("astra_genes", {})
			var grown: Dictionary = r.get_meta("grown", {})
			var was: Array = an.keys().filter(func(k: String) -> bool: return grown.has(k))
			var by := AstraSpecies.ranked(st, an, grown).map(func(e: Array) -> String: return String(e[0]))
			r.free()
			built += 1
			if was.size() <= Reveal.CHIPS_MAX: continue
			full += 1
			for k: String in was:
				var nm := "a butterfly" if k.begins_with("life_fly_") else k
				if not out.has(nm): out[nm] = [0, 0, 0]
				out[nm][0] += 1
				if was.find(k) >= 5: out[nm][1] += 1
				if by.find(k) >= 5: out[nm][2] += 1
			if by.slice(0, 5) != was.slice(0, 5) and ex.size() < 5: ex.append("%s %d: %s | hid %s" % [sid, sd, ", ".join(by.slice(0, 5).map(func(k: String) -> String: return "%s %.1f" % [an[k], AstraSpecies.rank(st, k, an[k])])), ", ".join(by.slice(5).map(func(k: String) -> String: return String(an[k])))])
	print("BADGES %d stones, %d with more than five" % [built, full])
	for k: String in out: if int(out[k][1]) + int(out[k][2]) > 0: print("  %s %s" % [k, str(out[k])])
	for e in ex: print("  e.g. ", e)
	get_tree().quit()
