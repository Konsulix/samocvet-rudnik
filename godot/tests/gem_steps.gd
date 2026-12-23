extends Node
## every cut at every mine: how many steps, each plane ground exactly once, no step without a way to face the wheel
##   godot --headless --path godot res://tests/gem_steps.tscn
func _ready() -> void:
	var bad := 0
	for c: Array in GemCuts.LIST:
		var id := String(c[0])
		var d := GemCuts.make(id)
		var line := ""
		for tier in 5:
			var gs := GemCuts.steps(id, tier, d.rings)
			var seen := {}
			for g: Array in gs:
				for st: Array in g[1]:
					if st.is_empty() or st.size() > 24: bad += 1
					var f := Vector3.ZERO
					for i: int in st:
						seen[i] = int(seen.get(i, 0)) + 1
						f += Vector3(d.planes[i].x, d.planes[i].y, d.planes[i].z)
					if f.length() < 0.01 and g[0] != "Girdle":
						bad += 1
						print("no facing: ", id, " ", tier, " ", g[0])
			if seen.size() != (d.planes as Array).size() or seen.values().max() > 1:
				bad += 1
				print("planes: ", id, " ", tier, " ", seen.size(), " of ", d.planes.size())
			line += "  %d" % GemCuts.count(gs)
		print("STEPS %s%s" % [id, line])
	print("BAD ", bad)
	get_tree().quit()
