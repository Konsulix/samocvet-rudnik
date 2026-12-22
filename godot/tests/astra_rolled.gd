## Old Adit's finds as the game rolls them (Stones.roll, the finds' own ids, the mine's own mix of species): how many show
## an anomaly — by the scene. godot --headless --path godot res://tests/astra_rolled.tscn -- save=x n=200 [seed=1] [old]
extends Node
const Scene := preload("res://tests/astra_scene.gd")

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	(load("res://scripts/astra/common/inclusions.gd") as GDScript).set("thin", not a.has("old"))
	seed(int(a.get("seed", 1)))
	var uid := 1000 + randi() % 5000000
	var by := {}
	var hit := 0
	var n := int(a.get("n", 200))
	for i in n:
		uid += 1 + randi() % 9973
		var st := Stones.roll(uid, 0, 0.8, i % 6)
		var k := String(st.sid) + (" skull" if String(st.get("form", "")) == "skull" else "") if st.has("astra") else "ours"
		var e: Array = by.get_or_add(k, [0, 0])
		e[0] += 1
		if not st.has("astra"): continue
		var r: Node3D = SpecimenBuilder.build(Spec.of_stone(st))
		if Scene.drawn(r):
			e[1] += 1
			hit += 1
		r.free()
	print("ROLLED n=%d anomaly %d = %.1f%%  %s" % [n, hit, 100.0 * hit / n, str(by)])
	get_tree().quit()
