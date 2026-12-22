## Bakes assets/astra/life/clouds.res: a scatter of points on every flower's and mushroom's surface (in the scan's own space), by
## which the plants on a stone keep out of one another (scripts/astra/life_plants.gd, crowded). Run again after a new scan:
## godot --headless --path godot res://tests/astra_clouds.tscn -- save=x
extends Node

const N := 170

func _ready() -> void:
	var hulls: Dictionary = (load("res://assets/astra/life/hulls.res") as Resource).get_meta("vertices")
	var out := {}
	for key: String in hulls:
		var mesh: Mesh = null
		for dir: String in [SpecFlora.DIR, SpecFungi.DIR]:
			if ResourceLoader.exists(dir + key + ".obj"): mesh = load(dir + key + ".obj")
		if mesh == null:
			print("CLOUD no scan for ", key)
			continue
		var f := mesh.get_faces()
		var sum := PackedFloat32Array()
		var total := 0.0
		for i in range(0, f.size(), 3):
			total += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length()
			sum.append(total)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(key)
		var pts := PackedVector3Array()
		for k in N:
			var t := sum.bsearch((k + rng.randf()) / N * total) * 3
			var u := rng.randf()
			var v := rng.randf()
			if u + v > 1.0:
				u = 1.0 - u
				v = 1.0 - v
			t = mini(t, f.size() - 3)
			pts.append(f[t] + (f[t + 1] - f[t]) * u + (f[t + 2] - f[t]) * v)
		out[key] = pts
	var r := Resource.new()
	r.set_meta("points", out)
	print("CLOUD ", out.size(), " scans, saved ", ResourceSaver.save(r, "res://assets/astra/life/clouds.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()
