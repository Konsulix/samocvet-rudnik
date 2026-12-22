## Do the flowers and mushrooms on Astra's stones grow through one another? For every plant: the share of its surface points that
## lie at another plant's surface (closer than 0.008 of the find). godot --headless --path godot res://tests/astra_crowd.tscn
## -- save=x sp=calcite [n=20] [from=1] [seeds=458,…] — over n stones that have both; prints the worst, and how many plants grew
extends Node

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var pts: Dictionary = (load("res://assets/astra/life/clouds.res") as Resource).get_meta("points")
	for sp: String in String(a.get("sp", "calcite")).split(","):
		var bad := {}
		var n := 0
		var plants := {flowers = 0, mushrooms = 0}
		var on := {flowers = 0, mushrooms = 0}
		var wants := {flowers = 0, mushrooms = 0}
		var sd := int(a.get("from", 1)) - 1
		var list: Array = Array(String(a.seeds).split(",")).map(func(x: String) -> int: return int(x)) if a.has("seeds") else []
		var pairs := 0
		var ms := 0
		while n < int(a.get("n", 20)) if list.is_empty() else n < list.size():
			sd = sd + 1 if list.is_empty() else int(list[n])
			var k: Array = OL.call("roll", sd)
			if list.is_empty() and not ("fungi" in k and "flowers" in k): continue
			n += 1
			var t0 := Time.get_ticks_msec()
			var r := SpecimenBuilder.build(Spec.of_stone({id = sd, sid = "quartz", kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, astra = sp, astra_seed = sd, integ = 100}))
			ms += Time.get_ticks_msec() - t0
			var span: float = r.get_meta("mass").span
			var cell := span * 0.008
			var stand: Array = []
			for part in r.find_children("*", "MultiMeshInstance3D", true, false):
				var gene := String(part.get_meta("gene", ""))
				if not gene in ["flowers", "mushrooms"] or not part.has_meta("ibuf"): continue
				var key := String(part.multimesh.mesh.resource_path.get_file().get_basename())
				if not pts.has(key): key = String(part.multimesh.mesh.get_meta("key", ""))
				if not pts.has(key): continue
				var b: PackedFloat32Array = part.get_meta("ibuf")
				for j in range(0, b.size(), 16):
					var xf := Transform3D(Basis(Vector3(b[j], b[j + 4], b[j + 8]), Vector3(b[j + 1], b[j + 5], b[j + 9]), Vector3(b[j + 2], b[j + 6], b[j + 10])), Vector3(b[j + 3], b[j + 7], b[j + 11]))
					stand.append([gene, xf * (pts[key] as PackedVector3Array)])
			for g: String in on:
				var c := stand.filter(func(x: Array) -> bool: return x[0] == g).size()
				plants[g] += c
				on[g] += int(c > 0)
			for i in stand.size():
				for j in i:
					var hits := 0
					var P: PackedVector3Array = stand[i][1]
					var Q: PackedVector3Array = stand[j][1]
					var box := AABB(Q[0], Vector3.ZERO)
					for q in Q: box = box.expand(q)
					box = box.grow(cell)
					for p in P:
						if not box.has_point(p): continue
						for q in Q:
							if p.distance_squared_to(q) < cell * cell:
								hits += 1
								break
					var share := hits / float(P.size())
					var kind := "%s-%s" % ([stand[i][0], stand[j][0]] if stand[i][0] < stand[j][0] else [stand[j][0], stand[i][0]])
					if share > 0.06:
						pairs += 1
						if not bad.has(kind): bad[kind] = []
						bad[kind].append("%d:%d%%" % [sd, roundi(share * 100)])
			r.free()
		print("CROWD %s: %d stones, %d ms each; flowers on %d (%d), mushrooms on %d (%d); pairs grown through one another %d: %s" % [sp, n, ms / maxi(1, n), on.flowers, plants.flowers, on.mushrooms, plants.mushrooms, pairs, str(bad.keys().map(func(k: String) -> String: return k + " " + str(bad[k].size()) + " " + str(bad[k].slice(0, 6))))])
	get_tree().quit()
