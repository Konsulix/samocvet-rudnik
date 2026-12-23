extends Node
## how many finds carry a lit badge (GeneGlow), species by species, off the seeds' genes; `bake` — writes the table first
##   godot --headless --path godot res://tests/gene_glow.tscn -- save=x [bake]
func _ready() -> void:
	if "bake" in OS.get_cmdline_user_args(): GeneGlow.bake()
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/astra/seed_genes.json"))
	var sum := [0, 0, 0]
	for sp: String in t:
		var keys: Array = (t[sp].get("keys", []) as Array).map(func(k: String) -> String: return k.get_slice(":", 0))
		if keys.is_empty() or sp.begins_with("skull"): continue
		var c := [0, 0, 0]
		var names := {}
		for row: String in String(t[sp].rows).split("|"):
			var ids := []
			for i: String in row.split(" ", false): ids.append(keys[int(i)])
			var g := GeneGlow.pick({astra = sp}, ids)
			c[int(g.get("tier", 0))] += 1
			if g.size(): names[g.id] = int(names.get(g.id, 0)) + 1
		var n := float(c[0] + c[1] + c[2])
		for i in 3: sum[i] += c[i]
		print("GLOW %-12s rare %4.1f%%  super %4.1f%%  %s" % [sp, 100.0 * c[1] / n, 100.0 * c[2] / n, names])
	var all := float(sum[0] + sum[1] + sum[2])
	print("GLOW all: rare %.1f%%, super %.1f%%" % [100.0 * sum[1] / all, 100.0 * sum[2] / all])
	get_tree().quit()
