extends Node
## (23.12) what stood on the boards of arc_levels' rows (LevelGen's count), made again from their seeds without playing them:
## "CNT {s, a, gi, sl, c}". godot --headless --path godot res://tests/arc_counts.tscn -- save=x rows=<file of arc_report pack>
const LVL := [[1, 34], [35, 90], [91, 170], [171, 290], [291, 400]]
func _ready() -> void:
	var file := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("rows="): file = s.substr(5)
	var by := {}
	for l in FileAccess.get_file_as_string(file).split("\n"):
		if not l.begins_with("ROW "): continue
		var r: Dictionary = JSON.parse_string(l.substr(4))
		if float(r.sl) > 0.0 or int(r.gi) > 0: continue
		var k := "%d|%s" % [int(r.a), String(r.s).get_slice(".", 0)]
		if not by.has(k): by[k] = []
		(by[k] as Array).append(r)
	for k: String in by:
		var area := int(k.get_slice("|", 0))
		var sd := int(k.get_slice("|", 1))
		Save.d.area = area
		var nd: int = Data.depths(area).size()
		var rng := RandomNumberGenerator.new()
		rng.seed = sd * 7907 + area
		for i in (by[k] as Array).size():
			var beat: String = ["normal", "hard", "easy", "super"][i % 4]
			var dl := (i / 4 * 4 + i % 4 * 2 + sd * 5) % nd
			rng.randf()
			var rich := rng.randf() < 0.17
			var def := LevelGen.make(area, dl, sd * 100003 + i * 7919, rich, rng.randi_range(0, 7), beat)
			var r: Dictionary = by[k][i]
			if String(def.get("scheme", "")) != String(r.sh) or int(def.moves) != int(r.g): print("MISMATCH ", k, " ", i)
			print("CNT ", JSON.stringify({s = r.s, a = area, c = def.count}))
	get_tree().quit()
