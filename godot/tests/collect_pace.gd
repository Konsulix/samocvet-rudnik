## how fast the collections of what lives on the finds fill (Nature: each mine its own flowers, mushrooms, butterflies): a
## player's way through the five mines, so many finds in each: godot --headless --path godot res://tests/collect_pace.tscn --
## save=x [finds=30,45,60,90,70] [runs=40]
extends Node

func _ready() -> void:
	var finds := [30, 45, 60, 90, 70]
	var runs := 40
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("finds="): finds = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return int(x))
		if a.begins_with("runs="): runs = int(a.get_slice("=", 1))
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var Flight := load("res://scripts/astra/life_flight.gd") as GDScript
	var sum := {}
	var full := {flora = 0, shroom = 0, fly = 0}
	var share := {}
	for run in runs:
		var got := {flora = {}, shroom = {}, fly = {}}
		for area in finds.size():
			var last := Data.depths(area).size()
			for i in int(finds[area]):
				var s := Stones.roll(1000000 + run * 1000003 + area * 10007 + i, area, 0.6, mini(last - 1, i * last / int(finds[area])))
				var tags: Array = []
				if s.has("astra"):
					var home := Nature.area_of(String(s.sid))
					var sd := int(s.astra_seed)
					for k: String in OL.call("roll", sd):
						if k == "flowers": tags.append("flora:%d" % Nature.flower(home, sd))
						elif k == "fungi": tags.append("shroom:%d" % Nature.mushroom(home, sd))
						elif k == "flies":
							for f: String in Flight.call("flock", sd, home): tags.append("fly:" + f)
				else: tags = Awards.genes_of(s)
				for t: String in tags:
					var c := t.get_slice(":", 0)
					if not got.has(c): continue
					(got[c] as Dictionary)[t] = true
					share["%d %s" % [area, c]] = int(share.get("%d %s" % [area, c], 0)) + 1
			for c: String in got: sum["%d %s" % [area, c]] = float(sum.get("%d %s" % [area, c], 0.0)) + (got[c] as Dictionary).size()
		for c: String in got: if (got[c] as Dictionary).size() >= {flora = 8, shroom = 8, fly = 10}[c]: full[c] += 1
	for area in finds.size():
		print("PACE after %-16s flowers %.1f/8  mushrooms %.1f/8  butterflies %.1f/10   on finds here %%: %s" % [Data.AREAS[area].n, sum["%d flora" % area] / runs, sum["%d shroom" % area] / runs, sum["%d fly" % area] / runs,
			["flora", "shroom", "fly"].map(func(c: String) -> int: return roundi(100.0 * float(share.get("%d %s" % [area, c], 0)) / (runs * int(finds[area]))))])
	print("FULL by the end, % of players: ", full.keys().map(func(c: String) -> String: return "%s %d" % [c, 100 * int(full[c]) / runs]))
	get_tree().quit()
