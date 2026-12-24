extends Node
## (23.12) The first arc's levels as the smart bot plays them, a JSON row each: what the level needed against the moves it
## gave (the bot plays on past them, SimEconomy.over), its shape and beat, what a win brought. Timed: stops after `secs`.
##   godot --headless --path godot res://tests/arc_levels.tscn -- save=x smart area=1 seed=1 [secs=48] [gifts=0|3|6|10] [sloppy=0.3] [sh=eyes,zig: only these shapes]
## rows: "ROW {...}"; tests/arc_report.py reads them
const LVL := [[1, 34], [35, 90], [91, 170], [171, 290], [291, 400]]   # the level numbers a mine is played at
func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var area := int(a.get("area", 0))
	var sd := int(a.get("seed", 1))
	var end := Time.get_ticks_msec() + int(float(a.get("secs", 48)) * 1000)
	Save.d.area = area
	Save.d.reached = area
	SimEconomy.gifts = int(a.get("gifts", 0))
	SimEconomy.over = 2.5
	var nd: int = Data.depths(area).size()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 7907 + area
	var only := PackedStringArray(String(a.sh).split(",")) if a.has("sh") else PackedStringArray()
	var i := 0
	while Time.get_ticks_msec() < end:
		var beat: String = ["normal", "hard", "easy", "super"][i % 4]
		var dl := (i / 4 * 4 + i % 4 * 2 + sd * 5) % nd
		var n := roundi(lerpf(LVL[area][0], LVL[area][1], (dl + rng.randf()) / nd))
		var rich := rng.randf() < 0.17
		var def := LevelGen.make(area, dl, sd * 100003 + i * 7919, rich, rng.randi_range(0, 7), beat)
		if only.size() and not String(def.get("scheme", "")) in only:
			i += 1
			continue
		var r := SimEconomy.play(n, dl, sd * 7777 + i, def, area)
		print("ROW ", JSON.stringify({a = area, dl = dl, n = n, b = beat, rich = int(rich), sh = String(def.get("scheme", "")), f = def.get("feats", []), gi = SimEconomy.gifts,
			sl = float(a.get("sloppy", 0)), g = r.given, u = r.used, w = int(r.won), fe = int(r.mined.iron), ore = int(r.mined.ore), c = int(r.coins_won), left = r.left, goal0 = r.goal0,
			fo = int(r.find_on), fd = int(r.find_done), q = r.find_integ, go = r.geos, gd = r.geos_open, picked = int(only.size() > 0), s = "%d.%d" % [sd, i]}))
		i += 1
	get_tree().quit()
