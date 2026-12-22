## (22.12) What butterflies, flowers and mushrooms add to the price of Astra's stones: priced with them at 0.4 a gene (till then)
## and as now. godot --headless --path godot res://tests/astra_life_price.tscn -- save=x sp=quartz,gold [n=30]
extends Node
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	for sid: String in String(a.get("sp", "quartz")).split(","):
		var sum := [0.0, 0.0]
		var alive := [0, 0.0, 0.0]
		var ex: Array = []
		var bad: Array = []
		var n := int(a.get("n", 30))
		for sd in range(1, n + 1):
			var st := {id = 700000 + sd, sid = sid, kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 50, area = 0, dl = 1, test = true, integ = 100}
			Stones.astra_mark(st)
			st.astra_seed = sd
			var r := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
			Save.d.astra_g = {}
			Awards.saw_astra(st, r)
			r.free()
			var rec: Dictionary = Save.d.astra_g[str(int(st.id))]
			var now := Stones.price(st, 0, 1)
			var was_rec := rec.duplicate()
			for k: String in rec:
				if k.begins_with("life_fly_") or k in ["life_flowers", "life_mushrooms"]:
					was_rec.erase(k)
					was_rec["life_was_" + k] = "x"   # (0.4 each)
			Save.d.astra_g[str(int(st.id))] = was_rec
			var was := Stones.price(st, 0, 1)
			sum[0] += was
			sum[1] += now
			if str(rec) == str(was_rec):
				if was != now: bad.append(sd)
				continue
			alive[0] += 1
			alive[1] += was
			alive[2] += now
			if now <= was: bad.append(sd)
			if ex.size() < 3: ex.append("%d: %d → %d (%s)" % [sd, was, now, ", ".join(rec.keys().filter(func(k: String) -> bool: return k.begins_with("life_")).map(func(k: String) -> String: return String(rec[k])))])
		print("PRICE %s: all %.0f → %.0f (%+.0f%%); %d of %d with them %.0f → %.0f; bad %s | %s" % [sid, sum[0] / n, sum[1] / n, 100.0 * (sum[1] / sum[0] - 1.0), alive[0], n, alive[1] / maxf(1, alive[0]), alive[2] / maxf(1, alive[0]), str(bad), "; ".join(ex)])
	get_tree().quit()
