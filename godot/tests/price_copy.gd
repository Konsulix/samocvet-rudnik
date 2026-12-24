## An Astra stone's price is by its genes whichever of its copies is opened first (the atlas' or its own):
## godot --headless --path godot res://tests/price_copy.tscn -- save=x
extends Node

func _ready() -> void:
	var bad := 0
	for sd in [52, 44, 22]:
		var st := {id = sd, sid = "gold", kind = "nugget", gi = 2, traits = [], legend = false, g = 20, tier = 1, dl = 1, area = 0, integ = 100}
		Stones.astra_mark(st)
		Save.d.astra_g = {}
		st.value = Stones.price(st, 0, 1)
		var first := int(st.value)
		var copy := st.duplicate(true)
		var root: Node3D = (load("res://scripts/astra/gold.gd") as GDScript).build(int(st.astra_seed))
		Stones.settle(copy, root)
		var stuck := st.duplicate(true)   # (as the old code left it: weighed, its price of no genes)
		stuck.merge({g = copy.g, gm = true}, true)
		Stones.settle(st, root)
		Stones.settle(stuck, root)
		var again := int(st.value)
		Stones.settle(st, root)
		var ok: bool = st.value == copy.value and stuck.value == copy.value and st.value == again
		if not ok: bad += 1
		print("PRICE gold %d: before its card %d, copy %d, stone %d, mended %d %s" % [sd, first, copy.value, st.value, stuck.value, "ok" if ok else "BAD"])
		root.free()
	print("PRICE bad ", bad)
	get_tree().quit()
