class_name MineGuests
## (22.12) Guests from the mines behind: Old Adit's twenty-five levels show a sixth of its genes, and the player never met
## them again. From the second mine on, a find (on the board or out of its geode) is now and then a stone of any mine
## before this one, with all that mine's bottom holds — and it comes to bring something new: a species the atlas has not,
## else a gene of its species not seen yet, else a beast's skull not found yet. A few rolls, the first that does so; the
## rarest is not looked for (that would hand the jackpots out). It is priced as a find of this mine and depth; its atlas
## page, record and awards are its own species'.
##
## What an Astra stone will grow is known only once it is built (a third of a second each), so a guest of hers is given a
## seed out of a table of seeds whose genes are known (assets/astra/seed_genes.json, tests/astra_census `seeds=`).

const SHARE := 0.30        # of the finds, a man's skull among them
const SKULL_SHARE := 1.0 / 60.0
const LOCAL_FIRST := 6     # a mine's first finds are its own (Save.finds_in: counted once, going back does not start over)
const TRIES := 12

static var _tab := {}      # her script -> [genes of seed 1, of seed 2, …], unpacked when first asked for
static var _raw: Variant = null

## the find rolled for the board or a geode, or a guest in its place. A sure or lucky legendary, a picked stone and a
## mine off the road stay as they are
static func instead(stone: Dictionary, area: int, luck: float, dl: int) -> Dictionary:
	if area <= 0 or area >= Data.CHAIN or bool(stone.get("legend", false)) or stone.has("picked") or stone.has("first_of"): return stone
	if Save.finds_in(area) < LOCAL_FIRST: return stone
	var x := randf()
	if x >= SHARE: return stone
	return _settled(skull(area, luck) if x < SKULL_SHARE else pick(area, luck), area, dl)

## of TRIES rolls in the mines behind, the first that brings something new, the dearer kind of news first
static func pick(area: int, luck: float) -> Dictionary:
	var first := {}
	var best := {}
	var rank := 0
	for i in TRIES:
		var m := randi() % area
		var st := Stones.roll(Save.next_uid(), m, luck, Data.depths(m).size() - 1)
		if bool(st.get("legend", false)): continue   # (legendaries stay the dice's own jackpot)
		st.guest = m
		_known_seed(st)
		if first.is_empty(): first = st
		var r := news(st)
		if r > rank:
			rank = r
			best = st
			if r == 3: break
	if first.is_empty(): return pick(area, luck)
	return best if rank > 0 else first

## 3 — a species new to the atlas, 2 — a gene of it not seen, 1 — a beast's skull not found, 0 — nothing new
static func news(st: Dictionary) -> int:
	if String(st.get("form", "")) == "skull": return 0 if Save.d.atlas.has(Stones.atlas_id(st)) else 1
	if not Save.d.atlas.has(String(st.sid)): return 3
	if st.has("astra"):
		var seen: Dictionary = Save.seen_genes(String(st.sid))
		return 2 if genes_at(String(st.astra), int(st.astra_seed)).any(func(k: String) -> bool: return not seen.has(k)) else 0
	return 2 if Awards.genes_of(st).any(func(t: String) -> bool: return not (Save.d.genes as Array).has(t)) else 0

## what a man's skull can be cast in here: [skin, weight]
static func skins() -> Array:
	return Stones.BEAST_SKIN.filter(func(e: Array) -> bool: return String(e[0]) in Stones.ASTRA_SKINS and String(e[0]) != "feathers")

## a man's skull, crowned with a mineral of the mines behind that Astra's skull can grow
static func skull(area: int, luck: float) -> Dictionary:
	var of: Array = []
	for m in area:
		for sid: String in Data.AREAS[m].pool:
			if AstraSpecies.on_skull(sid): of.append([sid, m])
	var w: Array = of[randi() % of.size()]
	var st := Stones.roll(Save.next_uid(), int(w[1]), luck, Data.depths(int(w[1])).size() - 1)
	for k: String in ["astra", "astra_seed", "beast", "fx"]: st.erase(k)
	var rng := Rng32.new((int(st.id) * 2654435761 + 7) % 4294967296)
	st.merge({sid = w[0], kind = "druse", form = "skull", skin = Stones.pick_w(skins(), rng),
		traits = [], legend = false, guest = int(w[1])}, true)
	st.g = roundi(900.0 * (1.0 + rng.next() * 0.8) * (1.0 + int(st.dl) * Stones.DEPTH_G * 0.5))
	st.tier = maxi(Stones.tier_of(String(st.sid), int(st.gi), false), int(Stones.SKULL_TIER[st.skin]))
	Stones.astra_mark(st)
	return st

## a guest stands at this mine's depth: its size as a find's here, its price in this mine's coin
static func _settled(st: Dictionary, area: int, dl: int) -> Dictionary:
	st.g = maxi(1, roundi(float(st.g) * (1.0 + dl * Stones.DEPTH_G) / (1.0 + int(st.dl) * Stones.DEPTH_G)))
	st.dl = dl
	st.value = Stones.price(st, area, dl)
	return st

static func _known_seed(st: Dictionary) -> void:
	if not st.has("astra") or String(st.astra) == "skull": return
	var n := _rows(String(st.astra)).size()
	if n > 0: st.astra_seed = 1 + posmod(hash(int(st.id)), n)

## her genes on this seed (a planet as "planet:Mars"), from the table; [] past it or for a species not in it
static func genes_at(script: String, sd: int) -> Array:
	var rows := _rows(script)
	return rows[sd - 1] if sd >= 1 and sd <= rows.size() else []

static func _rows(script: String) -> Array:
	if _tab.has(script): return _tab[script]
	if _raw == null:
		_raw = JSON.parse_string(FileAccess.get_file_as_string("res://assets/astra/seed_genes.json"))
		if not _raw is Dictionary: _raw = {}
	var out: Array = []
	if (_raw as Dictionary).has(script):
		var e: Dictionary = _raw[script]
		var keys: Array = e.keys
		for line: String in String(e.rows).split("|"):
			var g: Array = []
			for i: String in line.split(" ", false): g.append(String(keys[int(i)]))
			out.append(g)
	_tab[script] = out
	return out
