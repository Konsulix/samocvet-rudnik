## (23.12) The green ribbon, the awards' pictures and the duplicates' keepers once a stone is cut: a gem shows only what is in it.
## godot --headless --path godot res://tests/gem_flag.tscn -- save=x
extends Node
func _stone(sid: String, sd: int, id: int) -> Dictionary:
	var st := {id = id, sid = sid, kind = "crystal", gi = 2, traits = [], legend = false, g = 300, tier = 1, value = 100 + id, area = 0, dl = 1, integ = 100, gm = true}
	Stones.astra_mark(st)
	st.astra_seed = sd
	var r := SpecStudio.seat(SpecimenBuilder.build(Spec.of_stone(st)))
	Awards.saw_astra(st, r)
	r.free()
	Save.d.coll.append(st)
	return st
func _cut(s: Dictionary) -> void:
	s.cut = "brilliant"
	s.facets = [[0.0, 1.0, 0.0, 0.3, 1]]
	Awards._kept = {}
func _ready() -> void:
	Save.d.coll = []; Save.d.astra_g = {}; Save.d.genes = []; Save.d.gfirst = {}
	for x: Array in [["amethyst", 15], ["fluorite", 2], ["aquamarine", 20], ["quartz", 8]]:
		Save.d.coll = []; Save.d.astra_g = {}
		Awards._gof = {}; Awards._kept = {}
		var a := _stone(x[0], x[1], 1)
		print("FLAG %s:%d stone %s | cutting loses %s" % [x[0], x[1], str(Awards.last_genes(a)), str(Awards.lost_by_cut(a))])
		var had: int = (Save.d.genes as Array).size()
		_cut(a)
		print("   gem: badges %s, ribbon %s, pictures %s, genes kept %s" % [str(Stones.gem_inner(a).values()), str(Awards.last_genes(a)), str(Awards.kept_best().keys()), str(had == Save.d.genes.size())])
		var b := _stone(x[0], x[1], 2)   # (a twin of it, uncut: now it is the last with the growths, and duplicates keep it)
		b.value = 1
		print("   an uncut twin: ribbon %s, kept from the duplicates %s" % [str(Awards.last_genes(b)), str(Awards.keepers({1: true}).has(2))])
	get_tree().quit()
