extends Node
## a mine's finds by species: how many, mean and median price, mean weight, the dearest — to spot a species priced off.
##   godot --headless --path godot res://tests/species_price.tscn -- [area=3] [n=1500] [legend=0|1]
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var area := int(args.get("area", "3"))
	var n := int(args.get("n", "1500"))
	var leg := String(args.get("legend", ""))
	var by := {}
	for i in n:
		var dl := i % 9
		var s := Stones.roll(900000 + i * 7919, area, 0.4 + dl * 0.3, dl, leg == "1")
		if leg == "0" and s.legend: continue
		var k := String(s.sid)
		if not by.has(k): by[k] = []
		by[k].append(s)
	for k in by:
		var a: Array = by[k] as Array
		var vs := a.map(func(s): return int(s.value))
		vs.sort()
		var gs := 0.0
		var sum := 0
		var top: Dictionary = a[0]
		for s in a:
			sum += int(s.value)
			gs += float(s.g)
			if int(s.value) > int(top.value): top = s
		var g := SpecGenome.of(Spec.of_stone(top))
		print("SP %-14s n %4d  mean %6d  median %6d  max %6d  mean g %6d   top: %s g %d dl %d %s fx=%s acc=%s" % [k, a.size(), sum / a.size(), vs[vs.size() / 2], vs[-1], gs / a.size(),
			"LEG" if top.legend else "", int(top.g), int(top.dl), str(top.traits), String(g.fx), str(g.accents)])
	get_tree().quit()
