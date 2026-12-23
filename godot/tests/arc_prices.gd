extends Node
## (23.12) What a find costs when rolled and once its stone is built (Stones.settle: her genes, the model's weight), over a
## mine's finds as the board rolls them. Timed. "PR {...}" a stone: r — rolled, t — an Astra stone by the table of known
## seeds (MineGuests), p — built (Pristine is not in it: ×1.15).
##   godot --headless --path godot res://tests/arc_prices.tscn -- save=x area=0 seed=1 [secs=45] [skull]
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var area := int(a.get("area", 0))
	var end := Time.get_ticks_msec() + int(float(a.get("secs", 45)) * 1000)
	Save.d.area = area
	Save.d.reached = area
	var nd: int = Data.depths(area).size()
	var i := 0
	while Time.get_ticks_msec() < end:
		var dl := i % nd
		i += 1
		var st := Stones.roll(700000 + int(a.get("seed", 1)) * 1000003 + i * 7919, area, 0.25 + dl * 0.35, dl)
		if a.has("skull") and String(st.get("form", "")) != "skull": continue
		st.area = area
		var r0 := int(st.value)
		if not Save.d.has("astra_g"): Save.d.astra_g = {}
		var t := -1
		if st.has("astra") and String(st.astra) != "skull":
			var c := st.duplicate()
			MineGuests._known_seed(c)
			var rec := {}
			for k: String in MineGuests.genes_at(String(c.astra), int(c.astra_seed)): rec["planet" if k.begins_with("planet:") else k] = k
			Save.d.astra_g[str(int(c.id))] = rec
			t = Stones.price(c, area, dl)
			Save.d.astra_g.erase(str(int(c.id)))
		var root := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
		Stones.settle(st, root)
		root.free()
		print("PR ", JSON.stringify({a = area, dl = dl, sid = st.sid, k = st.kind, leg = int(bool(st.legend)), sk = String(st.get("skin", "")) if st.has("form") else "", astra = int(st.has("astra")), r = r0, t = t, p = int(st.value)}))
	get_tree().quit()
