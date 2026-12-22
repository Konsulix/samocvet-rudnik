extends Node
## A species' way through the game, headless: rolled as finds of its mine, built, weighed, priced, its genes put in the
## awards' tags, its life grown. godot --headless --path godot res://tests/port_check.tscn -- save=<own> area=1 n=60
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	assert(a.has("save"))
	var area := int(a.get("area", 1))
	var only: PackedStringArray = String(a.get("sp", "")).split(",", false)
	var by := {}
	var i := 0
	var tries := 0
	while i < int(a.get("n", 60)) and tries < 20000:
		tries += 1
		var dl := tries % Data.depths(area).size()
		var st := Stones.roll(Save.next_uid(), area, 0.4, dl)
		if only.size() and not String(st.sid) in only: continue
		i += 1
		var sid := String(st.sid) + ("/skull" if String(st.get("form", "")) == "skull" else "")
		var e: Dictionary = by.get_or_add(sid, {n = 0, astra = 0, v0 = 0, v1 = 0, ms = 0, worst = 0, life = {}, tags = {}, g = 0, chips = 0})
		e.n += 1
		e.v0 += int(st.value)
		if not st.has("astra"): continue
		e.astra += 1
		if a.has("v"): print("BUILD ", i, " ", sid, " seed ", st.astra_seed)
		var t := Time.get_ticks_msec()
		var r: Node3D = SpecimenBuilder.build(Spec.of_stone(st))
		t = Time.get_ticks_msec() - t
		e.ms += t
		if a.has("v"): print("  built ", t, " ms")
		e.worst = maxi(e.worst, t)
		for k: String in r.get_meta("astra_genes", {}):
			if k.begins_with("life_"): e.life[k] = int(e.life.get(k, 0)) + 1
			else: e.chips += 1
		Stones.settle(st, r)
		e.v1 += int(st.value)
		e.g += int(st.g)
		for tg in Awards.genes_of(st): e.tags[String(tg)] = 1
		var gc := Stones.gem_colour(st)
		if not gc is Color: print("BAD gem ", sid)
		r.free()
	for sid: String in by:
		var e: Dictionary = by[sid]
		var m := maxi(1, int(e.astra))
		print("PORT %s: %d finds, hers %d | %d ms, worst %d | %d g | price rolled %d built %d | chips %.1f | life %s" % [sid, e.n, e.astra, e.ms / m, e.worst, e.g / m, e.v0 / int(e.n), e.v1 / m, float(e.chips) / m, str(e.life)])
		print("   tags ", e.tags.keys())
	get_tree().quit()
