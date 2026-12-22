## (22.12) The guests from the mines behind (Guests) over a player's road, by the game's own code: every find of every mine
## to Proval rolled as the board and its geodes roll it (Stones.roll, MineGuests.instead, Awards.pity_roll), noted as a card
## notes it (Save.count_find, note_find, the genes seen). A stone of ours has its genes from its genome; a local stone of
## Astra's is not built — it gets a seed of the known table (Guests), as good as any other.
## godot --headless --path godot res://tests/guests_sim.tscn -- save=gsim_x [runs=6] [off] [keeper] [seed=1]
extends Node

const WINS := {seller = [22, 33, 42, 105, 92], keeper = [33, 64, 96, 160, 150]}
const RATE := [0.4 / 0.79 + 0.13 / 0.79, 0.6 / 0.85 + 0.01, 0.53 / 0.81 + 0.18, 0.57 / 0.81 + 0.18, 0.43 / 0.72 + 0.37]

func _ready() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1] if kv.size() > 1 else ""
	seed(int(a.get("seed", 1)))
	var runs := int(a.get("runs", 6))
	var wins: Array = WINS.keeper if a.has("keeper") else WINS.seller
	var oa: Array = Data.AREAS[0].pool.keys()
	var all := {}      # every gene of Old Adit's species that falls at 1 seed in 200 or more
	for sid: String in oa:
		var n := {}
		var rows: Array = MineGuests._rows(String(Stones.ASTRA_OF[sid]))
		for g: Array in rows:
			for k in g: n[k] = int(n.get(k, 0)) + 1
		all[sid] = n.keys().filter(func(k: String) -> bool: return int(n[k]) >= rows.size() / 200.0)
	var tot := 0
	for sid in all: tot += (all[sid] as Array).size()
	var blank: Dictionary = Save.d.duplicate(true)
	var sums: Array = []
	for m in Data.CHAIN: sums.append({n = 0.0, after = 0.0, guest = 0.0, fresh = 0.0, human = 0.0, old = 0.0, sp = 0.0, gv = 0.0, lv = 0.0, ln = 0.0, early = 0.0, us = 0.0, worst = 0.0})
	var log: Array = []
	for r in runs:
		Save.d = blank.duplicate(true)
		Save.tell("s_sister_meet")
		for m in Data.CHAIN:
			Save.d.area = m
			Save.d.reached = m
			var q: Dictionary = sums[m]
			var nd: int = Data.depths(m).size()
			var n := roundi(float(wins[m]) * float(RATE[m]))
			for i in n:
				var dl := mini(nd - 1, i * nd / n)
				var luck := 0.25 + dl * 0.35
				var st := Stones.roll(Save.next_uid(), m, luck, dl)
				var t := Time.get_ticks_usec()
				if not a.has("off"): st = MineGuests.instead(st, m, luck, dl)
				t = Time.get_ticks_usec() - t
				if not st.has("guest"): st = Awards.pity_roll(st, m, luck, dl)
				var g := st.has("guest")
				q.n += 1
				if i < MineGuests.LOCAL_FIRST: q.early += int(g)
				else: q.after += 1
				if g:
					q.guest += 1
					q.us += t
					q.worst = maxf(q.worst, t)
					if String(st.get("form", "")) == "skull" and not st.has("beast"): q.human += 1
					q.fresh += int(MineGuests.news(st) > 0)
				# its card: an Astra stone's genes, by its seed in the table; its price once they are known
				if st.has("astra") and String(st.astra) != "skull":
					MineGuests._known_seed(st)
					var rec := {}
					for k: String in MineGuests.genes_at(String(st.astra), int(st.astra_seed)):
						if k.begins_with("planet:"): rec.planet = k.substr(7)
						else: rec[k] = k
					if not Save.d.has("astra_g"): Save.d.astra_g = {}
					Save.d.astra_g[str(int(st.id))] = rec
					Save.note_genes(String(st.sid), rec)
					st.value = Stones.price(st, m, dl)
				if not bool(st.get("legend", false)):
					if g: q.gv += int(st.value)
					else:
						q.lv += int(st.value)
						q.ln += 1
				if g and m == 1 and r == 0: log.append("%s seed %s %s guest %d value %d news" % [String(st.sid), str(st.get("astra_seed", st.id)), String(st.get("beast", st.get("form", ""))), int(st.guest), int(st.value)])
				Save.count_find(m)
				Save.note_find(st, m, dl)
			var have := 0
			for sid: String in oa:
				var seen: Dictionary = Save.seen_genes(sid)
				have += (all[sid] as Array).filter(func(k: String) -> bool: return seen.has(k)).size()
				q.sp += int(Save.d.atlas.has(sid))
			q.old += float(have) / tot
	print("GUESTS %s%s, %d runs, Old Adit has %d genes" % ["keeper" if a.has("keeper") else "seller", ", no guests" if a.has("off") else "", runs, tot])
	for m in Data.CHAIN:
		var q: Dictionary = sums[m]
		print("  mine %d: finds %.0f, guests among the first six %d, after them %.0f%%, of them new %.0f%%; men's skulls %.1f (1 in %.0f); Old Adit: %.1f species, %.0f%% genes; price guest %d local %d; a guest's choice %.1f ms, worst %.1f" % [m + 1,
			q.n / runs, int(q.early), 100.0 * q.guest / maxf(q.after, 1), 100.0 * q.fresh / maxf(q.guest, 1), q.human / runs, q.n / maxf(q.human, 0.01),
			q.sp / runs, 100.0 * q.old / runs, q.gv / maxf(q.guest, 1), q.lv / maxf(q.ln, 1), q.us / maxf(q.guest, 1) / 1000.0, q.worst / 1000.0])
	for l in log.slice(0, 14): print("  ", l)
	get_tree().quit()
