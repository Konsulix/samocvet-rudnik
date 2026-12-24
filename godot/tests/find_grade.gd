extends Node
## how often each tier of a find falls (Stones.tier_of + regrade: the metal of its card, the stroke under its name), mine by
## mine: finds rolled as in the game, an Astra stone's genes off the seeds' table (assets/astra/seed_genes.json)
##   godot --headless --path godot res://tests/find_grade.tscn -- save=x [n=1000]
func _ready() -> void:
	var n := 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("n="): n = int(a.get_slice("=", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for a in 5:
		var c := [0, 0, 0, 0, 0]
		var fr := [0, 0, 0, 0, 0]
		var bo := [0, 0, 0, 0, 0]
		for i in n:
			var s := Stones.roll(700000 + a * 10000 + i, a, 0.6, i % 6)
			var ids: Array = Stones.known_genes(s)
			if s.has("astra"):
				ids = MineGuests.genes_at(String(s.astra), 1 + rng.randi() % 800).map(func(k: String) -> String: return k.get_slice(":", 0))
			Stones.regrade(s, ids)
			c[int(s.tier)] += 1
			fr[Stones.frame_tier(s)] += 1
			bo[Stones.body_tier(s)] += 1
		for row: Array in [["both", c], ["frame", fr], ["stroke", bo]]:
			print("GRADE %-15s %-6s %s" % [Data.AREAS[a].n, row[0], range(5).map(func(k: int) -> String: return "%s %.1f%%" % [Reveal.METALS[k], 100.0 * row[1][k] / n])])
	get_tree().quit()
