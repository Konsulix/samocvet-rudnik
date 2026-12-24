## Which seeds of Astra's builders carry which of their genes: the admin's "Astra's minerals" spawns by it.
## godot --headless --path godot res://tests/astra_census.tscn -- sp=quartz,smoky n=1500 [from=1] out=user://census_a.json
## `quick` — by the builder's own genes(seed), no building (seconds instead of minutes; only for species astra_check passes)
## `seeds=` instead of `merge=`: only the table seed -> genes (res://assets/astra/seed_genes.json), from parts of any length:
## a guest from an older mine (Guests) is given one of these seeds, so what it brings is known before it is built
## Merge the parts: -- merge=user://census_a.json,user://census_b.json  -> res://assets/astra/gene_index.json
extends Node

const Scene := preload("res://tests/astra_scene.gd")
const Inc := preload("res://scripts/astra/common/inclusions.gd")
const KEEP := 60   # seeds kept per gene (the admin picks among them at random)

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	if a.has("names"):
		_names()
		GeneGlow.bake()
		get_tree().quit()
		return
	if a.has("skulls"):
		var p := "res://assets/astra/gene_index.json"
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p))
		all.merge(skulls(), true)
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(JSON.stringify(all, "\t", false))
		f.close()
		get_tree().quit()
		return
	if a.has("merge"):
		_merge(String(a.merge).split(","))
		GeneGlow.bake()   # (how rare each gene is, for the badges' light)
		get_tree().quit()
		return
	if a.has("seeds"):
		_seeds(String(a.seeds).split(","))
		get_tree().quit()
		return
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var out := {}
	var n := int(a.get("n", 1500))
	var from := int(a.get("from", 1))
	for sp: String in String(a.get("sp", "quartz")).split(","):
		var A := load("res://scripts/astra/%s.gd" % sp) as GDScript
		var quick := a.has("quick") and A.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "genes")
		var genes := {}
		var t0 := Time.get_ticks_msec()
		# (22.12) the anomaly by the scene, not by the badge: what the stone's material draws; `cut` — the seeds that lost it
		# (Inclusions.KEEP), so what it was before = drawn + cut
		var drawn := 0
		var cut := 0
		var odd: Array = []
		var rows: Array = []   # every seed's genes, in order (assets/astra/seed_genes.json: Guests)
		for sd in range(from, from + n):
			if quick:   # (genes(seed) agrees with the build: astra_check)
				var qg: Dictionary = A.call("genes", sd)
				var qrow: Array = []
				for k in qg.keys():
					var qk := "planet:" + String(qg[k]) if String(k) == "planet" else String(k)
					if not Stones.astra_plain(String(Stones.ASTRA_OF.find_key(sp)), String(k)): qrow.append(qk)
					_note(genes, qk, String(qg[k]), sd)
				rows.append(qrow)
				for lk: String in OL.call("roll", sd): _life(genes, OL, lk, sd, Nature.area_of(AstraSpecies.sid_of(sp)))
				continue
			var r: Node3D = A.call("build", sd)
			var g: Dictionary = r.get_meta("astra_genes", {})
			var an := Scene.drawn(r)
			drawn += int(an)
			if an != g.has("anomaly"): odd.append(sd)
			if not an and not Inc.kept(sd, sp):
				Inc.thin = false
				var was: Node3D = A.call("build", sd)
				Inc.thin = true
				cut += int((was.get_meta("astra_genes", {}) as Dictionary).has("anomaly"))
				was.free()
			var row: Array = []
			for k in g.keys():
				if not Stones.astra_plain(String(Stones.ASTRA_OF.find_key(sp)), String(k)):
					row.append("planet:" + String(g[k]) if String(k) == "planet" else String(k))
			rows.append(row)
			for k in g.keys():
				# (each body of the planets gene is its own collection id)
				_note(genes, "planet:" + String(g[k]) if String(k) == "planet" else String(k), String(g[k]), sd)
			r.free()
			for lk: String in OL.call("roll", sd):
				_life(genes, OL, lk, sd, Nature.area_of(AstraSpecies.sid_of(sp)))
		out[sp] = {"seeds": n, "genes": genes, "from": from, "rows": rows}
		print("ANOMALY %s: n=%d before %.1f%% now %.1f%%, scene and badge differ: %s" % [sp, n, 100.0 * (drawn + cut) / n, 100.0 * drawn / n, str(odd)])
		print("CENSUS %s: %d seeds, %d genes, %d s" % [sp, n, genes.size(), (Time.get_ticks_msec() - t0) / 1000])
	var f := FileAccess.open(String(a.get("out", "user://census.json")), FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	get_tree().quit()

## `names`: the index's names as the badges say them now (AstraSpecies.label), its life rows afresh, gold's Hopper added to it and
## to the seed table — what needs no build
func _names() -> void:
	var p := "res://assets/astra/gene_index.json"
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p))
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var Gold := load("res://scripts/astra/gold.gd") as GDScript
	for sp: String in all:
		var g: Dictionary = all[sp].genes
		if sp.begins_with("skull"):
			for k: String in g: g[k].n = AstraSpecies.label("skull", k, String(g[k].n))
			continue
		for k: String in g.keys():
			if k.begins_with("life_"): g.erase(k)
			else: g[k].n = AstraSpecies.label(sp, k, String(g[k].n))
		for sd in range(1, int(all[sp].seeds) + 1):
			for lk: String in OL.call("roll", sd): _life(g, OL, lk, sd, Nature.area_of(AstraSpecies.sid_of(sp)))
		if sp == "gold":
			g.erase("hopper")
			for sd in range(1, int(all[sp].seeds) + 1):
				if Gold.traits(sd).hopper: _note(g, "hopper", "Hopper", sd)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t", false))
	f.close()
	var q := "res://assets/astra/seed_genes.json"
	var tab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(q))
	if not (tab.gold.keys as Array).has("hopper"):
		tab.gold.keys.append("hopper")
		var h := str((tab.gold.keys as Array).size() - 1)
		var rows := String(tab.gold.rows).split("|")
		for i in rows.size():
			if Gold.traits(i + 1).hopper: rows[i] = (h + " " + rows[i]).strip_edges()
		tab.gold.rows = "|".join(rows)
		f = FileAccess.open(q, FileAccess.WRITE)
		f.store_string(JSON.stringify(tab, "\t"))
		f.close()
	print("NAMES done")

## her skulls (no build: their genes go by the seed and the beast, skull.gd _roll) — the admin's human, wolf… skulls.
## `skulls` alone: only them, the rest of the index stays
func skulls(n := 1500) -> Dictionary:
	var Sk := load("res://scripts/astra/skull.gd") as GDScript
	var out := {}
	for e: Array in Admin.ASTRA_SP:
		if String(e[0]).get_slice("@", 0) != "skull": continue
		var who := String(e[0]).get_slice("@", 1) if String(e[0]).contains("@") else ""
		if who == "other": who = String(Admin.skull_others()[0])
		var genes := {}
		for sd in range(1, n + 1):
			var g: Dictionary = Sk.genes(sd, {beast = who, mineral = "quartz"})
			var royal: String = Sk.rank(sd, {beast = who, mineral = "quartz"})
			if royal != "": _note(genes, royal, royal.capitalize(), sd)
			elif g.maw: _note(genes, "maw", "Crystal maw", sd)
			if g.pulse: _note(genes, "pulse", "Marrow pulse", sd)
			if g.tide: _note(genes, "tide", "Inner tide", sd)
		out[e[0]] = {"seeds": n, "genes": genes, "from": 1}
		print("SKULLS ", e[0], " ", genes.keys().map(func(k: String) -> String: return "%s %.1f%%" % [k, 100.0 * genes[k].count / n]))
	return out

## butterflies by kind, each of the flock
func _life(genes: Dictionary, OL: GDScript, lk: String, sd: int, area: int) -> void:
	if lk in ["flowers", "fungi"]:   # (by kind: each a row of its own)
		_note(genes, "life_%s_%d" % [lk, int((load("res://scripts/astra/life_plants.gd") as GDScript).call("our_kind", "flowers" if lk == "flowers" else "mushrooms", sd, area))], String(OL.call("kind_name", lk, sd, area)) + " (life)", sd)
		return
	if lk != "flies":
		_note(genes, "life_" + lk, String(OL.get("CHIP").get(lk, lk.capitalize())) + " (life)", sd)
		return
	var done := {}
	for kind: String in (load("res://scripts/astra/life_flight.gd") as GDScript).call("flock", sd, area):
		if not done.has(kind): _note(genes, "life_fly_" + kind, SpecButterfly.label(kind, 1).substr(0, 1).to_upper() + SpecButterfly.label(kind, 1).substr(1) + " (life)", sd)
		done[kind] = true

func _note(genes: Dictionary, k: String, name: String, sd: int) -> void:
	if not genes.has(k):
		var re := RegEx.create_from_string(" \\d+%$")
		genes[k] = {"n": re.sub(name, ""), "count": 0, "seeds": []}
	var e: Dictionary = genes[k]
	e.count = int(e.count) + 1
	if (e.seeds as Array).size() < KEEP: (e.seeds as Array).append(sd)

## {species: {keys: [gene…], rows: "3 7|0|…"}}: row i — seed i + 1, its genes by their numbers in keys
func _seeds(parts: PackedStringArray) -> void:
	var all := _kept("res://assets/astra/seed_genes.json")   # (the species not in these parts stay)
	for p: String in parts:
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		for sp: String in d:
			assert(int(d[sp].from) == 1)
			var keys: Array = []
			var lines: PackedStringArray = []
			for row: Array in (d[sp].rows as Array).slice(0, 800):
				var ns: PackedStringArray = []
				for k: String in row:
					if not keys.has(k): keys.append(k)
					ns.append(str(keys.find(k)))
				lines.append(" ".join(ns))
			all[sp] = {"keys": keys, "rows": "|".join(lines)}
			print("SEEDS %s: %d seeds, %d genes" % [sp, lines.size(), keys.size()])
	var f := FileAccess.open("res://assets/astra/seed_genes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t"))

func _kept(path: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary else {}

func _merge(parts: PackedStringArray) -> void:
	var all := _kept("res://assets/astra/gene_index.json")
	for p: String in parts:
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary: all.merge(d, true)
	for sp: String in all.keys():
		if sp.begins_with("skull"): all.erase(sp)   # (counted anew below)
	# (22.12: a shade and limonite are no genes — Stones.astra_strip)
	for sp: String in all:
		for k: String in (all[sp].genes as Dictionary).keys():
			if Stones.astra_plain(String(Stones.ASTRA_OF.find_key(sp)), k): (all[sp].genes as Dictionary).erase(k)
	# (an older part: planets under one key — split them by Planet.genes, which agrees with the build)
	var P := load("res://scripts/astra/common/planet.gd") as GDScript
	for sp: String in all:
		var g: Dictionary = all[sp].genes
		if not g.has("planet"): continue
		g.erase("planet")
		for sd in range(1, int(all[sp].seeds) + 1):
			var pg: Dictionary = P.call("genes", sd, sp)
			if pg.has("planet"): _note(g, "planet:" + String(pg.planet), String(pg.planet), sd)
	# (the life layer rolls from the seed alone: recount it, so a change of its chances needs no new census)
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	for sp: String in all:
		var g: Dictionary = all[sp].genes
		for k: String in g.keys():
			if k.begins_with("life_"): g.erase(k)
		for sd in range(1, int(all[sp].seeds) + 1):
			for lk: String in OL.call("roll", sd):
				_life(g, OL, lk, sd, Nature.area_of(AstraSpecies.sid_of(sp)))
	for sp: String in all: (all[sp] as Dictionary).erase("rows")   # (those go to seed_genes.json)
	all.merge(skulls(), true)
	var f := FileAccess.open("res://assets/astra/gene_index.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(all, "\t"))
	print("CENSUS merged %d species" % all.size())
