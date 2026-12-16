extends Node
## (16.12) builds the test plant prints of the `ferns=N` key one by one, on this thread, printing how long each took —
## a build that never ends shows as the last "start" with no "done":
## godot --headless --path godot res://tests/fern_build_check.tscn -- [n=10] [from=0]

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	var n := int(args.get("n", "10"))
	var from := int(args.get("from", "0"))
	for i in range(from, n):
		var fn := Stones.roll(4000 + i * 37, 4, 0.8, 2)
		fn.sid = "fern"
		fn.kind = "fossil"
		fn.legend = false
		fn.fx = ""
		fn.id = 900000 + i
		var o := Spec.of_stone(fn)
		# acc=a,b: build with only these accents (acc= none) — to see which one is slow
		if args.has("acc"): o.accents = Array(String(args.acc).split(",")) if args.acc != "" else []
		print("start ", i, " seed ", fn.get("seed", "?"))
		var t0 := Time.get_ticks_msec()
		var r: Node3D = SpecimenBuilder.build(o)
		print("done ", i, " ", Time.get_ticks_msec() - t0, " ms")
		if r: r.free()
	get_tree().quit()
