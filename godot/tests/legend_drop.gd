## Astra's legends as the game gives them (Stones.ASTRA_LEGENDS): rolls sure legendaries of every mine, checks the mark.
## godot --headless --path godot res://tests/legend_drop.tscn -- save=legdrop n=400 [build=N] [keep]
## build=N: also builds N finds of each (settle: price, the rock under the lava); keep: leaves some in the profile's inventory
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(a.get("n", 400))
	var bad := 0
	var by := {}
	for area in Data.AREAS.size():
		var c := {}
		for i in n:
			var st := Stones.roll(1 + area * 100003 + i * 7919, area, 0.9, i % 6, true)
			var g := SpecGenome.of(Spec.of_stone(st))
			var mine := String(st.get("astra_fx", ""))
			var fx := String(st.fx) if st.has("fx") else String(g.fx)
			var k := fx + (" (hers)" if mine != "" else " (skull)" if st.has("form") else " (pair)" if String(g.pair) != "" else " (ours)")
			c[k] = int(c.get(k, 0)) + 1
			if mine != "":
				if String(g.fx) != fx or not st.has("astra") or not st.legend or int(st.value) <= 0: bad += 1; print("BAD ", st, " genome ", g.fx)
				if not by.has(mine): by[mine] = []
				st.area = area
				by[mine].append(st)
		var line: Array = []
		for k: String in c:
			if k.begins_with("lightning") or k.begins_with("discharge") or k.begins_with("lava ") or k.begins_with("heart") or k.begins_with("fluor") or k.begins_with("phoenix") or k.begins_with("borealis") or k.begins_with("starry"): line.append("%s %d" % [k, c[k]])
		print("DROP %d %s: of %d legends - %s" % [area, Data.AREAS[area].n, n, ", ".join(line)])
	for i in 40:
		var f := Stones.first_legend(Stones.roll(Save.next_uid(), 0, 0.5, 2, true), 0, 0.5, 2)
		if String(f.get("astra_fx", "")) != "lightning": bad += 1; print("BAD first ", f)
	var mg := Stones.maiden_gold(12345)
	print("MAIDEN ", mg.sid, " ", mg.get("astra_fx", "-"), " ", mg.get("astra", "-"))
	for mine: String in by:
		var list: Array = by[mine]
		for i in mini(int(a.get("build", 0)), list.size()):
			var st: Dictionary = list[i * maxi(1, list.size() / maxi(1, int(a.build)))% list.size()]
			var v := int(st.value)
			var r := SpecimenBuilder.build(Spec.of_stone(st))
			Stones.settle(st, r)
			var tags := Awards.genes_of(st)
			if not "fx:" + String(st.fx) in tags: bad += 1; print("BAD tags ", tags)
			print("BUILT %s -> %s %s: %d -> %d coins, %d g" % [mine, st.astra_fx, st.sid, v, st.value, st.g])
			r.free()
			if a.has("keep"): Save.d.coll.append(st)
	if a.has("keep"): Save.persist()
	print("LEGEND_DROP bad ", bad)
	get_tree().quit()
