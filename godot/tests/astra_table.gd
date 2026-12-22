## (22.12) The genes by group, on the built stones (docs/astra-gene-matrix.md): what must not be there is not, in the badges and
## in the scene; the seed table says what is built; a record from before is read again, its price stays.
## godot --headless --path godot res://tests/astra_table.tscn -- save=x sp=gold,pyrite n=120 [from=1]
extends Node
const Scene := preload("res://tests/astra_scene.gd")
const NEVER := {gold = ["anomaly", "irid", "phantom", "enhydro", "iris_veil", "inkspots"], pyrite = ["anomaly", "phantom", "enhydro", "iris_veil", "inkspots"],
	alexandrite = ["crust"], fluorite = ["crust", "rutile"], quartz = ["crust"]}

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	var from := int(a.get("from", 1))
	for sp: String in String(a.get("sp", "gold")).split(","):
		var sid := String(Stones.ASTRA_OF.find_key(sp))
		var A := load("res://scripts/astra/%s.gd" % sp) as GDScript
		var bad: Array = []
		var tab: Array = []
		var rec: Array = []
		var n := {}
		for sd in range(from, from + int(a.get("n", 100))):
			var r: Node3D = A.call("build", sd)
			var g: Dictionary = r.get_meta("astra_genes", {})
			for k in g: n[String(k)] = int(n.get(String(k), 0)) + 1
			if g.keys().any(func(k) -> bool: return String(k) in (NEVER.get(sp, []) as Array)) or Scene.drawn(r) != g.has("anomaly"): bad.append(sd)
			var want: Array = []
			for k in g:
				if not Stones.astra_plain(sid, String(k)): want.append("planet:" + String(g[k]) if String(k) == "planet" else String(k))
			if sd <= 800 and str(want) != str(MineGuests.genes_at(sp, sd).map(func(k) -> String: return String(k))): tab.append(sd)
			# an old record, all the retired badges on it
			if sd % 10 == 0:
				var st := {id = 900000 + sd, sid = sid, kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 777, gm = true,
					area = 0, dl = 1, astra = sp, astra_seed = sd}
				Save.d.astra_g = {str(st.id): {"anomaly": "Anomaly", "irid": "Rainbow film 9%", "phantom": "Phantom", "crust": "Crystal crust", "_seen": 1}}
				Stones.settle(st, r)
				Awards.saw_astra(st, r)
				var now: Array = (Save.d.astra_g[str(st.id)] as Dictionary).keys().filter(func(k: String) -> bool: return not k.begins_with("_"))
				if str(now) != str(g.keys().map(func(k) -> String: return String(k))) or int(st.value) != 777: rec.append([sd, now, st.value])
			r.free()
		var sh := []
		for k in ["irid", "living_tide", "anomaly", "phantom", "zoned", "crust"]: sh.append("%s %d" % [k, int(n.get(k, 0))])
		print("TABLE %s: bad %s, table differs %s, old records %s | %s" % [sp, str(bad), str(tab), str(rec), ", ".join(sh)])
	get_tree().quit()
