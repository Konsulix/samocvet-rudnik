## An Astra find's price takes its condition (Stones.dug → settle), stays in the inventory as the card had it, and a stone
## found before 22.12 (no `worth_k`) is not priced again. godot --headless --path godot res://tests/astra_worth.tscn -- save=x
extends Node

func _card(st: Dictionary) -> Node3D:
	return SpecimenBuilder.build(Spec.of_stone(st))

func _ready() -> void:
	var bad := 0
	var n := 0
	for sid: String in Stones.ASTRA_OF.keys() + ["skull"]:
		var vals := []
		var skull := sid == "skull"
		for integ: int in [100, 76, 62, 35]:
			var st := {id = 5000, sid = "quartz" if skull else sid, kind = "druse" if skull else "nugget" if sid == "gold" else "crystal", gi = 2, traits = [],
				legend = false, g = 900 if skull else 300, tier = 1, dl = 1, area = 0}
			if skull: st.merge({form = "skull", skin = "bone"})
			Stones.astra_mark(st)
			st.value = Stones.price(st, 0, 1)
			Stones.dug(st, integ)
			Save.d.astra_g = {}
			var r := _card(st)
			Stones.settle(st, r)
			var want := roundi(Stones.price(st, 0, 1) * float(Stones.condition(integ)[2]))
			vals.append(int(st.value))
			n += 1
			if int(st.value) != want:
				bad += 1
				print("BAD ", sid, " ", integ, " ", st.value, " want ", want)
			# kept, through the save's JSON, opened again
			var kept: Dictionary = JSON.parse_string(JSON.stringify(Reveal.kept_entry(st, {value = st.value})))
			Stones.settle(kept, r)
			if int(kept.value) != int(st.value):
				bad += 1
				print("BAD kept ", sid, " ", kept.value, " was ", st.value)
			# one found before: its price as it stood
			var old := st.duplicate()
			old.erase("worth_k")
			old.value = 777
			Stones.settle(old, r)
			if int(old.value) != 777:
				bad += 1
				print("BAD old ", sid, " ", old.value)
			r.free()
		print("WORTH %-12s Pristine %d  Fine %d  Chipped %d  Damaged %d" % ([sid] + vals))
	print("WORTH stones %d bad %d" % [n, bad])
	get_tree().quit()
