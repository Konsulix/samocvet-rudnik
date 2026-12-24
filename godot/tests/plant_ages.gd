## (24.12) How big the plants on Astra's stones are, a find a line (flowers, mushrooms, fronds, rolled shoots), and the time they take:
## godot --headless --path godot res://tests/plant_ages.tscn -- quartz calcite azurite
extends Node
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var t0 := Time.get_ticks_msec()
	var ms: Array = []
	for i in 400:
		if Time.get_ticks_msec() - t0 > 62000: break
		var sp: String = a[i % a.size()]
		var sd := 3 + i
		var r: Node3D = (load("res://scripts/astra/%s.gd" % sp) as GDScript).call("build", sd, {integ = 100})
		var kinds: Array = [["flowers"], ["fungi"], ["fern"], ["moss", "fern", "flowers", "fungi"]][(i / a.size()) % 4]
		var t := Time.get_ticks_usec()
		OL.call("grow", r, sd, kinds)
		ms.append((Time.get_ticks_usec() - t) / 1000.0)
		var out := {}
		for n: Node in r.find_children("*", "MultiMeshInstance3D", true, false):
			var g := String(n.get_meta("gene", ""))
			if not g in ["flowers", "mushrooms", "fronds"]: continue
			var mm: MultiMesh = n.multimesh
			var buf: PackedFloat32Array = n.get_meta("ibuf") if n.has_meta("ibuf") else n.get_meta("mmbuf", PackedFloat32Array())
			var h := maxf(mm.mesh.get_aabb().size.y, mm.mesh.get_aabb().size.z) if g == "fronds" else mm.mesh.get_aabb().size.y
			var fid := "fiddle" in mm.mesh.resource_path
			for j in range(0, buf.size(), 16):
				var key := "shoots" if fid else g
				if not out.has(key): out[key] = []
				out[key].append(snappedf(Vector3(buf[j+1], buf[j+5], buf[j+9]).length() * h, 0.001))
		print("M|", sp, "|", sd, "|", "+".join(kinds), "|", JSON.stringify(out))
		r.free()
	ms.sort()
	print("MS median ", ms[ms.size() / 2], " p90 ", ms[ms.size() * 9 / 10], " n ", ms.size())
	get_tree().quit()
