## (22.12) Astra's butterflies: how many and which on n stones that have them, and a minute of their flight — do two ever come
## close, does each sit. godot --headless --path godot res://tests/astra_flock.tscn -- save=x sp=quartz [n=20] [s=40] [index]
## index: only rewrite the kinds in assets/astra/gene_index.json (they go by the seed alone)
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var Fl := load("res://scripts/astra/life_flight.gd") as GDScript
	if a.has("index"):
		_index(OL)
		return
	for sp: String in String(a.get("sp", "quartz")).split(","):
		var many := [0, 0, 0, 0]
		var asked := [0, 0, 0, 0]
		var kinds := {}
		var near := INF
		var near_at := 0
		var close := 0
		var steps := 0
		var legs := {}   # what they were at when close (Flight: 0 cruise, 1 down, 2 perched, 3 up)
		var never: Array = []
		var bad: Array = []
		var got := 0
		var sd := 0
		while got < int(a.get("n", 20)):
			sd += 1
			if not "flies" in OL.call("roll", sd): continue
			got += 1
			asked[(Fl.call("flock", sd) as Array).size()] += 1
			var r := SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, astra = sp, astra_seed = sd, integ = 100}))
			add_child(r)
			var fs := r.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool: return x.has_method("sway_perch"))
			many[fs.size()] += 1
			var want := {}
			for f in fs: want["life_fly_" + String(f.fly.kind)] = true
			var have := (r.get_meta("astra_genes") as Dictionary).keys().filter(func(k) -> bool: return String(k).begins_with("life_fly_") or String(k) == "life_butterflies")
			if have.size() != want.size() or not have.all(func(k) -> bool: return want.has(k) and (r.get_meta("grown") as Dictionary).has(k)): bad.append(sd)
			for k in have:
				var nm := String(r.get_meta("astra_genes")[k])
				kinds[nm] = int(kinds.get(nm, 0)) + 1
			var sat := {}
			for i in int(a.get("s", 40)) * 30:
				for f in fs:
					f.update_pose(1.0 / 30.0)
					if f.fly.state == f.fly.SIT: sat[f] = true
				for x in fs.size():
					for y in x:
						steps += 1
						var d: float = fs[x].fly.pos.distance_to(fs[y].fly.pos) / fs[x].wings
						if d < 0.7: close += 1
						if d < 0.7:
							var key := "legs %d+%d" % [mini(fs[x]._leg, fs[y]._leg), maxi(fs[x]._leg, fs[y]._leg)]
							legs[key] = int(legs.get(key, 0)) + 1
						if d < near:
							near = d
							near_at = sd
			if sat.size() < fs.size(): never.append("%d (%d perches)" % [sd, fs[0].sites.size()])
			r.free()
		print("FLOCK %s: stones %d; planned 1/2/3 — %d/%d/%d, on the stone 0/1/2/3 — %s; nearest %.2f wingspans (seed %d), under 0.7 — %.2f%% of the time; one never sat: %s; chips wrong: %s" % [sp, got, asked[1], asked[2], asked[3], str(many), near, near_at, 100.0 * close / maxi(1, steps), str(never), str(bad)])
		print("  ", kinds, " ", legs)
	get_tree().quit()

func _index(OL: GDScript) -> void:
	var C := (load("res://tests/astra_census.gd") as GDScript).new() as Node
	var p := "res://assets/astra/gene_index.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p))
	for sp: String in all:
		var g: Dictionary = all[sp].genes
		g.erase("life_flies")
		for sd in range(1, int(all[sp].seeds) + 1):
			if "flies" in OL.call("roll", sd): C.call("_life", g, OL, "flies", sd)
	C.free()
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t", false))
	f.close()
	print("INDEX done")
	get_tree().quit()
