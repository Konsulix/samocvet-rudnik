class_name Stones
extends RefCounted
## Rolling a mineral find: species from the mine's pool, kind, quality, rare traits, weight and price.
## Same formulas and seeds as the prototype.

const LEGEND_P := 0.004  # how often a find is legendary, × (1 + luck): a jackpot, kept, but rare (was 0.02, playtest 31.10; 0.002 until 10.12)
## (23.11) …but never more than this many levels won without one: a level's find then is legendary for certain
## (BoardModel; Save.d.leg_lv counts the wins since the last legendary find came to hand — Save.note_find)
const LEGEND_EVERY := 100   # (150 until 10.12)
## …and the very first one sooner: by the 25th win, near the end of Old Adit before the Serpent — a player should know
## such stones are there before the first mine is behind him (at 150 most would leave Old Adit without seeing one)
const LEGEND_FIRST := 25
const VALUE_K := 1.9     # the grade's old average worth, folded into every price when the grade went (playtest 31.10)

## how well it came out of the rock (BoardModel.find.integ, 0..100): the only quality there is now - the old random
## grade is gone (it was a letter nobody could read). [least integrity, name, worth]
## (20.11, playtest: one touch of a special — 88..91 — cost the Pristine of a whole stone: one slip is forgiven now)
const CONDITION := [[88, "Pristine", 1.15], [70, "Fine", 1.0], [50, "Chipped", 0.7], [0, "Damaged", 0.45]]
static func condition(integ: int) -> Array:
	for c: Array in CONDITION:
		if integ >= int(c[0]): return c
	return CONDITION[-1]

## a find out of the rock this whole: its price takes its condition (extra: what else the dig added). `worth_k` keeps that
## share: an Astra stone is priced afresh once built, by its genes, and takes it again (22.12: a Damaged one cost as a
## Pristine). A stone found before has none: its price stays as it was
static func dug(st: Dictionary, integ: int, extra := 1.0) -> void:
	st.integ = integ
	st.worth_k = float(condition(integ)[2]) * extra
	st.value = roundi(float(st.value) * float(st.worth_k))

static func pick_w(entries: Array, rng: Rng32) -> Variant:
	var total := 0.0
	for e in entries:
		total += e[1]
	var r := rng.next() * total
	for e in entries:
		r -= e[1]
		if r <= 0.0:
			return e[0]
	return entries[-1][0]

## the deeper, the finer the finds (11.11): a find's price is the stone alone — not where it was dug — but deeper
## stones grow bigger (DEPTH_G a depth: price by size, Stones.price) and carry more rare traits (TRAIT_DEPTH a depth)
const DEPTH_G := 0.62
const TRAIT_DEPTH := 0.25

## rare traits: each one changes the look and the price
static func roll_traits(id: int, legend: bool, gi: int, dl := 0) -> Array:
	var rng := Rng32.new(id * 7919 + 13)
	var luck: float = 1.3 + Save.d.lab * 0.1 + (1.2 if legend else 0.0) + dl * TRAIT_DEPTH
	var out := []
	for t in Data.TRAITS:
		if rng.next() < t.p * luck:
			out.append(t.id)
	return out.slice(0, 4)

## a find's price above a mine's ceiling grows slowly (a soft cap): the jackpot stays, but one stone no longer buys a
## whole mine (playtest 31.10: 14 602 for an emerald when a drill cost 1–2 thousand)
const CAP := 1500.0       # the first mine's (×0.6 with Worth.PRICE, 15.11); each next one ×(1 + CAP_AREA × mine)
const CAP_AREA := 0.6
static func capped(v: float, area: int) -> float:
	var c := CAP * (1.0 + CAP_AREA * area)
	return v if v <= c else c * (1.0 + log(v / c))

## the depth each species of a mine starts to turn up at (playtest 31.10: every species from the first level filled the
## atlas in two depths): the commonest three from the top, then one more each depth, the rarest (r 2+) not before the
## last two; they add up, the old ones stay
static func opens_at(area: int) -> Dictionary:
	var A: Dictionary = Data.AREAS[mini(area, Data.AREAS.size() - 1)]
	var pool: Dictionary = A.pool
	var ids: Array = pool.keys()
	ids.sort_custom(func(x, y): return int(Data.SP[x].r) < int(Data.SP[y].r) or (int(Data.SP[x].r) == int(Data.SP[y].r) and float(pool[x]) > float(pool[y])))
	var last := maxi(0, Data.depths(area).size() - 1)
	var out := {}
	var mid := ids.size() - 4          # between the first three and the rarest: spread over depths 1 .. last-2
	for i in ids.size():
		var d := 0
		if i == ids.size() - 1 and ids.size() > 3: d = maxi(1, last - 1)
		elif i >= 3: d = 1 + (roundi(float(i - 3) * float(maxi(0, last - 3)) / float(maxi(1, mid - 1))) if mid > 1 else 0)
		out[ids[i]] = mini(d, last)
	return out

## a mine's species that can turn up at depth dl, [id, weight]: the one new here twice as often, so it is met
static func pool_at(area: int, dl: int) -> Array:
	var pool: Dictionary = Data.AREAS[mini(area, Data.AREAS.size() - 1)].pool
	var at := opens_at(area)
	var out := []
	for s in pool:
		if int(at[s]) <= dl:
			out.append([s, float(pool[s]) * (2.0 if int(at[s]) == dl and dl > 0 else 1.0)])
	return out

## Skulls of Koschei's barrow (SpecSkull, docs/skulls.md): there about every fourth find is a skull, the barrow's
## crystal growing out of it. What it is cast in, by depth (the tale's layers): plain bone near the top, nacre, gold leaf
## and the mosaic further down, glass by the duck's lake, cast gold, silver and copper only in the hoard — rare, so a
## golden skull stays an event. Its own random stream: the rest of the find rolls as before.
## the beasts' skulls of each mine (11.11, two a mine, by the place's own tale): area → [beasts]; a find of a species
## that can crown one (BEAST_HABITS) turns into a skull of one of them now and then, from a third of the way down
## (BEAST_FROM) — the crystal stays the find's species, the skin its own draw (BEAST_SKIN). The atlas page shows
## them as a row under the mine's 8 species (AtlasPages).
##   Old Adit — the Ural forest's wolf and bear; Copper Mountain — the Mistress's lizard grown huge, the mountain sheep;
##   Whalebone Cove — the fossil shore's tyrant lizard, a wading bird; Fire Horizon — Polyphemus's ram and bull;
##   Proval — the polar musk ox and fox; Spider Hollow — the yatagarasu raven, a hornbill; the barrow — its horses and
##   the Scythian stag; Whispering Seam — the cave lion of the Don steppe and the chalk's horned dinosaur
const BEAST_AREAS := {0: ["wolf", "bear"], 1: ["alligator", "mouflon"], 2: ["trex", "spoonbill"], 3: ["ram", "longhorn"],
	4: ["musk_ox", "fox"], 5: ["raven", "hornbill"], 6: ["horse", "deer"], 7: ["lion", "triceratops"]}
const BEAST_P := 0.15       # of the finds that can be one
const BEAST_FROM := 0.34    # of the mine's depths
const BEAST_HABITS := ["prism", "blade", "scaleno", "cube", "dodeca", "octa", "rhomb", "tetra", "dipyr"]
const BEAST_NOT := ["needle", "ember", "japan_quartz", "millerite"]   # (the legends of a mine, a twin, a spray of hairs)

## the depth a mine's beasts turn up from
static func beast_from(area: int) -> int:
	return int(Data.depths(area).size() * BEAST_FROM)
const BEAST_SKIN := [["bone", 6.0], ["lapis", 1.0], ["feathers", 0.9], ["sugar", 1.2], ["rhodo", 0.9], ["gilt", 1.0], ["nacre", 1.0],
	["agate", 0.6], ["opal", 0.4], ["gold", 0.35], ["silver", 0.2], ["copper", 0.15]]
const SKULL_AREAS := {6: 0.36}   # (of the finds that can be one: about every fourth find in all)
const SKULL_SP := ["vivianite", "apatite", "morion", "pyrope", "venom"]   # (prisms and garnets grow a crown; not the needle)
const SKULL_SKINS := ["bone", "pyrite", "agate", "nacre", "gilt", "geode", "kintsugi", "opal", "glass", "gold", "silver", "copper"]
const SKULL_N := {bone = "Bone Skull", nacre = "Nacre Skull", gilt = "Gilded Skull", kintsugi = "Kintsugi Skull", glass = "Crystal Skull",
	gold = "Golden Skull", silver = "Silver Skull", copper = "Copper Skull", agate = "Agate Skull", opal = "Opal Skull", pyrite = "Pyrite Skull",
	geode = "Geode Skull", lapis = "Lapis Skull", feathers = "Feathered Skull", sugar = "Sugared Skull", rhodo = "Rhodochrosite Skull"}
const SKULL_V := {agate = 2.8, opal = 4.2, pyrite = 2.2, geode = 3.0, bone = 1.6, nacre = 2.4, gilt = 2.6, kintsugi = 3.2, glass = 3.8, gold = 5.5, silver = 4.5, copper = 4.0,
	lapis = 3.6, feathers = 3.0, sugar = 2.6, rhodo = 2.9}
const SKULL_TIER := {agate = 2, opal = 3, pyrite = 2, geode = 3, bone = 1, nacre = 2, gilt = 2, kintsugi = 3, glass = 3, gold = 3, silver = 3, copper = 3, lapis = 3, feathers = 3, sugar = 2, rhodo = 2}
const SKULL_COL := {bone = Color("#cfc2a4"), nacre = Color("#9fb6c9"), gilt = Color("#d9b25a"), kintsugi = Color("#c9744f"),
	glass = Color("#bfe3ef"), gold = Color("#e8c35a"), silver = Color("#d8dbe2"), copper = Color("#d0805a"), agate = Color("#c27a45"),
	opal = Color("#6f7fd0"), pyrite = Color("#bfa452"), geode = Color("#8a62c4"), lapis = Color("#3a5fc8"), feathers = Color("#3f9a6a"),
	sugar = Color("#9fd36a"), rhodo = Color("#e07a9c")}
## the skins at each depth of the barrow (index = depth): [skin, weight]
const SKULL_AT := [
	[["bone", 1.0]], [["bone", 1.0]],
	[["bone", 70.0], ["pyrite", 8.0], ["agate", 6.0], ["nacre", 10.0], ["gilt", 6.0]],
	[["bone", 65.0], ["pyrite", 6.0], ["agate", 8.0], ["nacre", 12.0], ["gilt", 8.0]],
	[["bone", 62.0], ["pyrite", 6.0], ["agate", 8.0], ["nacre", 12.0], ["gilt", 8.0], ["geode", 3.0]],
	[["bone", 55.0], ["nacre", 10.0], ["gilt", 6.0], ["glass", 15.0], ["geode", 6.0], ["agate", 4.0]],
	[["bone", 55.0], ["nacre", 12.0], ["gilt", 10.0], ["geode", 8.0], ["opal", 4.0]],
	[["bone", 50.0], ["nacre", 10.0], ["gilt", 15.0], ["gold", 8.0], ["silver", 5.0], ["copper", 4.0]],
	[["bone", 55.0], ["nacre", 12.0], ["gilt", 8.0], ["glass", 7.0], ["opal", 6.0], ["geode", 4.0]]]

## the very first find in a mine with skulls is one picked by eye (the seed and genes as `spec_gallery -- area=6
## sp=pyrope form=skull base=700 skin=bone moss=cap tree_kind=blossom stream=1 wine=1` draws its second): a dark skull,
## a crown of pyrope, moss, a scarlet spring from the eye, three blue butterflies — the mine shows what it holds at once. Null if already found.
const FIRST_SKULL := {6: {seed = 708, sid = "pyrope", gi = 3, skin = "bone", moss = "cap", tree_kind = "blossom", stream = true, wine = true, flies = 3, fly_kind = "bluetiger"}}
static func first_find(area: int, luck: float, dl: int) -> Variant:
	if not FIRST_SKULL.has(area) or Save.told("first_find_%d" % area): return null
	var f: Dictionary = FIRST_SKULL[area]
	var st := roll(int(f.seed), area, luck, dl)
	st.id = int(f.seed)
	st.sid = f.sid
	st.kind = "druse"
	st.gi = int(f.gi)
	st.traits = []
	st.legend = false
	st.erase("fx")
	st.form = "skull"
	for k in ["skin", "moss", "tree_kind", "stream", "wine", "flies", "fly_kind"]: st[k] = f[k]
	st.value = price(st, area, dl)
	st.tier = maxi(tier_of(st.sid, st.gi, false), int(SKULL_TIER[f.skin]))
	st.first_of = area
	return st

## (22.11) two finds of Old Adit picked by eye, so the first minutes show that stones here are alive (the plain rolls at
## the top of the mine are single crystals): the old man's "gold" — his pyrite with mountain violets at its foot and a
## peacock butterfly — and the first stone the newcomer digs up himself (it brings the Scholar, "sister_meet"): an
## amethyst sceptre with moss agate, gold flecks and fly agarics. Their shared layer is pinned (accents, Spec.of_stone)
const PICKED := {
	gift = {seed = 73, sid = "pyrite", kind = "druse"},
	first_own = {seed = 89, sid = "amethyst", kind = "crystal"}}
## (21.12) the seeds are Astra's builds picked by eye (pyrite 73: cubes with flowers, moss and a butterfly; amethyst 89:
## a sceptre on a mossy bed with yellow mushrooms and violets); before her port the gift was our pyrite 164 (Save.is_gift knows it)
static func picked(which: String, area: int, luck: float, dl: int) -> Dictionary:
	var f: Dictionary = PICKED[which]
	var st := roll(int(f.seed), area, luck, dl)
	for k: String in f:
		if k != "seed": st[k] = f[k]
	st.legend = false
	st.erase("fx")
	st.erase("form")
	st.erase("skin")
	st.erase("beast")
	# (its roll may have been another species: Astra's builder is the picked one's)
	st.erase("astra")
	astra_mark(st)
	st.value = price(st, area, dl)
	st.tier = tier_of(String(st.sid), int(st.gi), false)
	st.picked = which
	if which == "gift": st.gift = true
	return st

## a find's name: the species; a skull is whose it is - "Wolf Skull", "Skull" (26.11: what its bone is made of is a
## gene on its card, "agate bone", not a word of its name; the card's title adds its mineral, Reveal: "Wolf Skull with
## Rock Crystal"). The atlas's pages of the barrow's skulls keep their kinds' names (SKULL_N)
static func name_of(s: Dictionary) -> String:
	if s.has("astra_n"): return String(s.astra_n)   # (astra experiment)
	if String(s.get("form", "")) == "skull" and String(s.get("beast", "")) != "":
		return "%s Skull" % String(SpecSkull.BEAST_N.get(String(s.beast), "Beast"))
	if String(s.get("form", "")) == "skull" and s.has("skin"): return "Skull"
	return String(Data.SP[s.sid].n)

## the page of the atlas (and the pile in the inventory) a find belongs to: its species, or skull_<kind>
static func atlas_id(s: Dictionary) -> String:
	# (an animal's skull: one page / pile per animal, whatever it is dressed in)
	if String(s.get("form", "")) == "skull" and String(s.get("beast", "")) != "": return "beast_" + String(s.beast)
	if String(s.get("form", "")) == "skull" and s.has("skin"): return "skull_" + String(s.skin)
	return String(s.sid)

## the Fire Maiden's gift (Level._maiden_end): native gold where she danced, glowing like embers - a legendary with
## the lava effect, from the first seed past `seed_id` that rolls gold in Old Adit
static func maiden_gold(seed_id: int) -> Dictionary:
	for i in 2000:
		var s := roll(seed_id + i * 7919, 0, 3.0, 5)
		if String(s.sid) != "gold": continue
		s.legend = true
		s.fx = "lava"
		astra_again(s)
		s.value = price(s, 0, 5)
		s.tier = tier_of(String(s.sid), int(s.gi), true)
		s.maiden = true
		return s
	return roll(seed_id, 0, 3.0, 5)

## (26.11) the first sure legendary (LEGEND_FIRST, the 25th win) is always the living lightning — on a crystal the bolt
## inside it, on a fulgurite its discharge, on an animal's skull the thunder between its horns: the card it breaks out
## onto, its price that jumps, the first time a player sees what a living stone is. Not one stone picked: the find is
## rolled as ever, and only rolled again while its body cannot carry the lightning
const LIGHTNING := ["lightning", "discharge", "thunder"]

static func first_legend(stone: Dictionary, area: int, luck: float, dl: int) -> Dictionary:
	for t in 60:
		var s: Dictionary = stone if t == 0 else roll(Save.next_uid(), area, luck, dl, true)
		if not s.get("legend", false): continue
		var want := "lightning"
		if String(s.sid) == "fulgurite": want = "discharge"
		elif String(s.get("beast", "")) != "": want = "thunder"
		s.fx = want
		var g := SpecGenome.of(Spec.of_stone(s))
		if String(g.get("fx", "")) in LIGHTNING:
			s.fx = String(g.fx)
			astra_again(s)
			s.value = price(s, area, dl)
			return s
		s.erase("fx")
	return stone

## (26.11) A fluorescent stone's secret (CardFluor): a way of five or six swipes, its own (by its id), shown on its
## card's back as the plan of a working — each step [rows down, columns right], never straight back, never over
## its own track (the plan must read). Played as a level's first moves at the depth the stone was found at, in any
## mine, it brings a rare geode (Level._code_step). Empty: not such a stone
static func code_of(st: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var astra_uv: bool = st.get("astra_fx", "") == "fluor"
	if not astra_uv and not bool(st.get("legend", false)): return out
	var fx := "fluor" if astra_uv else String(st.get("fx", ""))
	if fx == "": fx = String(SpecGenome.of(Spec.of_stone(st)).get("fx", ""))
	if fx != "fluor": return out
	var rng := RandomNumberGenerator.new()
	rng.seed = int(st.get("id", 1)) * 2654435761 + 97
	var n := 5 + rng.randi() % 2
	const DIRS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	for tries in 40:
		out.clear()
		var at := Vector2i.ZERO
		var seen := {at: true}
		while out.size() < n:
			var free := DIRS.filter(func(d: Vector2i) -> bool: return not seen.has(at + d))
			if free.is_empty(): break
			var d: Vector2i = free[rng.randi() % free.size()]
			out.append(d)
			at += d
			seen[at] = true
		if out.size() == n: break
	return out

## the stones kept whose secret is still unsolved and can be played at this depth: [{id, code}]
static func codes_for(dl: int) -> Array:
	var out := []
	for st: Dictionary in Save.d.coll:
		if not bool(st.get("legend", false)) and st.get("astra_fx", "") != "fluor": continue
		if bool(st.get("code_done", false)) or bool(st.get("gulp", false)): continue
		if int(st.get("dl", 0)) != dl: continue
		var c := code_of(st)
		if not c.is_empty(): out.append({id = int(st.get("id", -1)), code = c})
	return out

static func roll(seed_id: int, area: int, luck: float, dl: int = 0, sure_legend := false) -> Dictionary:
	var rng := Rng32.new((seed_id * 2246822519) % 4294967296)
	var entries := []
	for e: Array in pool_at(area, dl):
		entries.append([e[0], float(e[1]) * pow(1.0 + luck * 0.8, Data.SP[e[0]].r)])
	var sid: String = pick_w(entries, rng)
	var kind: String = "nugget" if sid in Data.NUGGETY else "fossil" if Data.HABIT.get(sid, "") == "fossil" else pick_w(depth_kinds(SpecLooks.kinds(sid), dl), rng)
	var ge := []
	for k in Data.GR.size():
		ge.append([k, Data.GR[k].w * pow(1.0 + luck * 0.5, k * 0.6)])
	var gi: int = pick_w(ge, rng)
	# `gi` is now only how clear the stone is (SpecimenBuilder: milkier below 2), rolled as the grade was so the
	# stones look as they did; it no longer touches the price or the rarity
	var legend := rng.next() < LEGEND_P * (1.0 + luck) or sure_legend
	var traits := roll_traits(seed_id, legend, gi, dl)
	# the traits a species rolls more often (amethyst's sceptres, rock crystal's phantoms): their own stream
	var more: Dictionary = SpecLooks.of(sid).get("more", {})
	if more.size():
		var mr := Rng32.new((seed_id * 3266489917 + 101) % 4294967296)
		for t: String in more:
			if mr.next() < float(more[t]) and not t in traits and traits.size() < 4:
				traits.append(t)
	# the species' say over the shared traits (SpecLooks.AFFINITY): the loved ones rolled again on their own stream,
	# and none it never takes — nor any its body cannot show (a phantom in gold, a twin on an ammonite)
	var lv := SpecLooks.love(sid)
	if lv.size():
		var lr := Rng32.new((seed_id * 3266489917 + 303) % 4294967296)
		for t: Dictionary in Data.TRAITS:
			if lv.has(t.id):
				if lr.next() < float(t.p) * (float(lv[t.id]) - 1.0) and not t.id in traits and traits.size() < 4:
					traits.append(t.id)
	var nv := SpecLooks.never(sid)
	traits = traits.filter(func(t: String) -> bool: return not t in nv)
	# now and then a layout not the species' own (SpecLooks.odd), its own stream: a little rarity for the collector,
	# and where the generator's lesser-used shapes live on
	if kind in ["crystal", "druse"] and SpecLooks.odd(sid).size() and not "floater" in traits:
		if Rng32.new((seed_id * 2654435761 + 409) % 4294967296).next() < SpecLooks.ATYPICAL_P:
			traits.append("atypical")
	var g := roundi(base_g(kind, sid) * pow(6.0, rng.next()) * (3.0 if legend else 1.0) * (1.0 + dl * DEPTH_G))
	# the barrow: now and then a skull (see SKULL_AREAS)
	var skull := ""
	if SKULL_AREAS.has(area) and sid in SKULL_SP:
		var sr := Rng32.new((seed_id * 2654435761 + 7) % 4294967296)
		if sr.next() < float(SKULL_AREAS[area]):
			var at: Array = SKULL_AT[clampi(dl, 0, SKULL_AT.size() - 1)]
			skull = pick_w(at, sr)
			kind = "druse"
			traits.erase("atypical")   # (a skull is its own form)
			g = roundi(900.0 * (1.0 + sr.next() * 0.8) * (1.0 + dl * DEPTH_G * 0.5))
	var beast := ""
	# (22.12, owner) and any mineral Astra's skull can grow — gold, malachite, copper — though it has no crystals to crown one with
	if BEAST_AREAS.has(area) and skull == "" and dl >= beast_from(area) and not sid in BEAST_NOT \
			and ((AstraSpecies.on_skull(sid) and (kind != "fossil" or not legend)) \
				or (kind not in ["nugget", "fossil"] and String(Data.HABIT.get(sid, "prism")) in BEAST_HABITS)):
		var br := Rng32.new((seed_id * 2246822519 + 13) % 4294967296)
		if br.next() < BEAST_P:
			beast = String((BEAST_AREAS[area] as Array)[int(br.next() * (BEAST_AREAS[area] as Array).size())])
			skull = pick_w(BEAST_SKIN, br)
			kind = "druse"
			traits.erase("atypical")
			g = roundi(700.0 * (1.0 + br.next() * 1.4) * (1.0 + dl * DEPTH_G * 0.5))
	# the price is its beauty (Worth): the body by species, squeezed, and every gene's points on top — the same on any
	# body, so a common stone rich in genes outprices a plain rare one. The genes are read as the builder will grow them.
	var go := {seed = seed_id, sid = sid, kind = kind, gi = gi, traits = traits, legend = legend, dl = dl}
	if skull != "":
		go.form = "skull"
		go.skin = skull
		if beast != "": go.beast = beast
	var gene := SpecGenome.of(go)
	# (27.11) a kintsugi skull is only ever the kintsugi legend (SpecSkull.genes): the skull takes the mosaic
	if skull != "" and String(gene.fx) == "kintsugi":
		skull = "kintsugi"
		go.skin = skull
	# what this body cannot show is not rolled at all (a twin on a skull, rainbow film on metal); a fossil keeps its
	# traits (they make its own genes: rainbow film is its ammolite) — they are only not priced twice
	if kind != "fossil" and (gene.lost as Array).size():
		traits = traits.filter(func(t: String) -> bool: return not t in gene.lost)
	var out := {id = seed_id, sid = sid, kind = kind, gi = gi, traits = traits, legend = legend, g = g, tier = tier_of(sid, gi, legend), dl = dl}
	if skull != "":
		out.form = "skull"
		out.skin = skull
		if beast != "": out.beast = beast
		out.tier = maxi(int(out.tier), int(SKULL_TIER[skull]))
	astra_mark(out)
	out.value = price(out, area, dl)
	return out

## (21.12) Old Adit's species are built by GPT-6.3 Astra's builders (scripts/astra/), and so are the skulls whose crystals
## are one of them (scripts/astra/skull.gd): our species id → her builder. A cut gem, a swallowed one, the old-body test
## stones and the legends not in ASTRA_LEGENDS keep our builder
static var ASTRA_OF: Dictionary = AstraSpecies.scripts()   # our species id -> her script (AstraSpecies.LIST)
## the bones her skull knows (skull.gd SKINS + feathers); ours she has not (lapis, sugar, rhodo) become bone
const ASTRA_SKINS := ["bone", "nacre", "gilt", "kintsugi", "glass", "agate", "opal", "pyrite", "geode", "copper", "silver",
	"gold", "feathers"]

## (30.12) the legends the owner has accepted from Astra (docs/astra-legends.md): our effect -> her card
## (scripts/astra/card_<id>.gd). The others, the pairs and the other skulls are still ours. A new one is added here, and its
## finds kept before move over once (Save._astra_legends)
const ASTRA_LEGENDS := {lightning = "lightning", discharge = "lightning", lava = "lava", heart = "heart",
	levitate = "levitation", frost = "frost", kintsugi = "kintsugi", den = "den",
	fluor = "fluor", phoenix = "phoenix", borealis = "aurora", starry = "starry"}
## those of them that live on a beast's skull (the bear's; the raven's, spoonbill's and hornbill's): the others never do
const ASTRA_SKULL_FX := ["den", "phoenix"]

## a legend set by hand on a rolled find: its body is chosen again (astra_mark)
static func astra_again(st: Dictionary) -> void:
	for k: String in ["astra", "astra_seed", "astra_fx"]: st.erase(k)
	astra_mark(st)

## her lava comes up out of the rock, and a few of her stones have none (seen only once built): such a one has the star
## heart instead, a legend of the same price
static func lava_needs_rock(s: Dictionary, root: Node3D) -> void:
	if String(s.get("astra_fx", "")) != "lava" or not bool(s.get("legend", false)): return
	if (load("res://scripts/astra/card_lava.gd") as GDScript).call("has_rock", root): return
	s.astra_fx = "heart"
	s.fx = "heart"

## marks a find to be built by Astra (st.astra, st.astra_seed); true if it now is
static func astra_mark(st: Dictionary) -> bool:
	if st.has("astra"): return false
	var sid := String(st.get("sid", ""))
	if not ASTRA_OF.has(sid): return false
	if String(st.get("cut", "")) != "" or st.get("gulp", false) or st.has("jewel"): return false
	var own := ""
	if bool(st.get("legend", false)) or st.has("fx"):
		# (30.12) a legend whose card Astra has made anew stands on her stone; the rest keep our builder
		var gene := SpecGenome.of(Spec.of_stone(st))
		# (of the skulls' legends only these are hers yet)
		if (String(st.get("form", "")) == "skull") != (String(gene.fx) in ASTRA_SKULL_FX): return false
		if String(gene.fx) in ASTRA_SKULL_FX and not AstraSpecies.on_skull(sid): return false
		own = String(ASTRA_LEGENDS.get(String(gene.fx), "")) if String(gene.get("pair", "")) == "" else ""
		if own == "": return false
		st.fx = String(gene.fx)      # (pinned: the genome chose it by our body, and prices it)
		st.astra_fx = own
	# (27.12) her fulgurite and fern are rolled as fossils: hers are priced by their genes and weighed by their model, as
	# any crystal (settle, price) — ours, the legends, stay fossils
	if String(st.get("kind", "")) == "fossil": st.kind = "crystal"
	if String(st.get("form", "")) == "skull":
		if not AstraSpecies.on_skull(sid): return false   # (her skull has not this mineral yet: ours)
		st.astra = "skull"
		var sk := String(st.get("skin", "bone"))
		if not sk in ASTRA_SKINS or (sk == "feathers" and not st.has("beast")): st.skin = "bone"
		if own == "phoenix": st.skin = "feathers"   # (its own cloak, as SpecSkull.genes has it)
	else:
		st.astra = String(ASTRA_OF[sid])
		st.traits = []   # (her own genes are its genes now: Save.d.astra_g once built)
	st.astra_seed = int(st.id)
	st.erase("gm")      # (weighed again by her model, Stones.settle)
	return true

## (22.12, owner) a colour is a gene only when it is another colour, told at sight (morion, a demantoid, every fluorite);
## a shade and the species' everyday colour are not, nor is limonite's rust: they stay on the stone, with no badge, no
## callout and no price. Our species id → her keys of such shades; her colour's name is kept in the root's `astra_tint`
## (Save.d.astra_g: "_tint") — the gem's colour (gem_colour) goes by it
const NO_GENE := ["limonite"]

static func astra_plain(sid: String, key: String) -> bool:
	return key in NO_GENE or key in AstraSpecies.shades(sid)

## her built stone (script: her builder) without the badges that are no genes
static func astra_strip(root: Node3D, script: String) -> void:
	var sid: Variant = ASTRA_OF.find_key(script)
	if sid == null: return
	if root.has_meta("astra_palette"): root.set_meta("astra_tint", String(root.get_meta("astra_palette")))
	for m: String in ["astra_genes", "grown"]:
		var rec: Dictionary = (root.get_meta(m, {}) as Dictionary).duplicate()
		for k: String in rec.keys():
			if astra_plain(String(sid), k): rec.erase(k)
		root.set_meta(m, rec)

## (21.12) a gem cut from her stone keeps her stone's colour (Lapidary): her colour and variety chips → its body colour
## (sRGB); a stone without one is its species' colour
static func gem_colour(st: Dictionary) -> Color:
	var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(st.get("id", 0))))
	if rec is Dictionary:
		for k: String in rec:
			if not rec[k] is String: continue
			var nm := String(rec[k])
			var tn: Variant = AstraSpecies.tint(String(st.sid), nm)
			if tn != null: return tn
	return Data.sp_color(String(st.sid))

## (22.12, owner: «genes like the horsetail should live on in the gem») what grew INSIDE her crystal and shows through the
## facets: key → its badge. What was on it (moss, druse, silver) and its form (twin, scepter) stay behind at the wheel
static func gem_inner(st: Dictionary) -> Dictionary:
	var out := {}
	var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(st.get("id", 0))))
	if rec is Dictionary:
		var gi := preload("res://scripts/astra/gem_inside.gd")
		for k: String in gi.KEYS:
			if rec.get(k) is String and not k in gi.SKIP.get(String(st.sid), []): out[k] = String(rec[k])
		# (its colour, when that is a gene of its own — a demantoid, a wild rose fluorite: the gem has it already, only its badge)
		for k: String in rec:
			if not out.has(k) and not k.begins_with("_") and rec[k] is String and not astra_plain(String(st.sid), k) \
				and AstraSpecies.tint(String(st.sid), String(rec[k])) != null: out[k] = String(rec[k])
	return out

## her genes' worth, once the stone was built (Awards.saw_astra keeps them): our points where the gene is ours
## (Worth.TRAIT / ACC), a planet as a rare trait, the rest — her own genes, colours — as a small own gene
const ROYAL := {king = 15.9, prince = 3.08}   # (22.12: a skull's crown, crystal sockets and teeth — all three, any two; "Bite down", 0.8, is in it)
static func astra_points(st: Dictionary) -> float:
	var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(st.get("id", 0))))
	if not rec is Dictionary: return 0.0
	var pts := 0.0
	var flies: Array = []
	for k: String in rec:
		if k.begins_with("_") or astra_plain(String(st.get("sid", "")), k): continue
		if k == "planet": pts += 3.0
		elif ROYAL.has(k): pts += float(ROYAL[k])
		elif k == "chlorite": pts += float(Worth.TRAIT.phantom)   # (her chlorite garden, called Phantom till 22.12: our own, 0.3, barely showed)
		elif Worth.TRAIT.has(k): pts += float(Worth.TRAIT[k])
		elif Worth.ACC.has(k): pts += float(Worth.ACC[k])
		elif k.begins_with("life_fly_"): flies.append(float(Worth.FLY.get(k.trim_prefix("life_fly_"), 1.4)) + (0.3 if "×" in String(rec[k]) else 0.0))
		elif k == "life_flowers": pts += float(Worth.ACC.flowers)
		elif k == "life_mushrooms": pts += float(Worth.ACC.mushrooms)
		elif k.begins_with("life_"): pts += 0.4
		else: pts += 0.8
	# (22.12, owner: priced as the badges stand — a butterfly, a flower, a mushroom were 0.4 each) the dearest butterfly in
	# full, any other kind on the same stone +0.5
	if flies.size(): pts += float(flies.max()) + 0.5 * (flies.size() - 1)
	return pts

## a find's price (Worth: its beauty): the body by species, squeezed — a skull's by what it is cast in — and every gene's
## points on top, the same on any body, a living effect by its spectacle; then the depth. One place for every find:
## rolled, the admin's, a story's gift — a stone changed after its roll (made a skull, made legendary) is priced again here
## (23.11, «a legendary amethyst from the first level is worth pennies two mines on») the living effect's share of the
## price is in the coin of the furthest mine the player has reached (reach; -1: Save.reached()), not of the mine it was
## found in: it cannot be farmed (one find in five hundred, the same odds in any mine — an old mine gives it no
## cheaper), so it keeps its worth as the player goes on. The rest of the price stays in its own mine's coin
static func price(st: Dictionary, area: int, dl := 0, reach := -1) -> int:
	var sid := String(st.sid)
	var kind := String(st.get("kind", "crystal"))
	var traits: Array = st.get("traits", [])
	var kind_m := 1.4 if kind == "druse" else 1.6 if kind == "geode" else 1.0
	var fm := fossil_m(int(st.id), sid, traits) if kind == "fossil" else 1.0
	if String(st.get("form", "")) == "skull":
		kind_m = float(SKULL_V.get(skin_of(st), 1.6)) * (1.15 if st.has("beast") else 1.0)
	var gene := SpecGenome.of(Spec.of_stone(st))
	var pts := Worth.gene_points(traits, gene) + 2.0 * log(maxf(fm, 1.0))
	if st.has("astra") and not st.has("astra_n"): pts = astra_points(st)   # (her genes, not our genome's: 21.12)
	var value: float = (Worth.body(sid) * kind_m + Worth.UNIT * pts) * VALUE_K
	var fx := 0.0
	if bool(st.get("legend", false)) and String(gene.fx) != "":
		fx = Worth.fx_value(String(st.fx) if st.has("astra_fx") and st.has("fx") else SpecLegend.id_of(gene))
		value += fx
	# a bigger stone is dearer (the square root of its weight against its kind's middle size): deeper ones grow bigger
	value *= 1.3 * size_k(st) * Worth.PRICE
	# (the mine's coin, Data.mine_k: a find of a further mine is worth more, as everything there costs more)
	var share := fx * 1.3 * size_k(st) * Worth.PRICE / maxf(value, 0.001)
	var far := maxi(area, Save.reached() if reach < 0 else reach)
	var coin := lerpf(Data.mine_k(area), Data.mine_k(far), share)
	return roundi(capped(value, area) * coin * Data.depth_bend(area, dl))

## a mine reached for the first time (Save.open_mine): the legendary finds kept grow in worth with it (price: their
## effect's share in the coin of the furthest mine) — each its price now over its price then, so what else moved it
## (its weight, a cut, a lightning's swing) stays in it. [how many, the coins they gained]
## (was -1: each from its own mine — the finds priced before 23.11, once, Save.load)
static func reprice_legends(was: int, now: int) -> Array:
	var n := 0
	var gain := 0
	if was >= 0 and now <= was: return [0, 0]
	for st: Dictionary in Save.d.coll:
		if not bool(st.get("legend", false)) or st.get("gulp", false): continue
		var a := int(st.get("area", 0))
		var dl := int(st.get("dl", 0))
		var p0 := price(st, a, dl, was if was >= 0 else a)
		var p1 := price(st, a, dl, now)
		if p0 <= 0 or p1 <= p0: continue
		var v0 := int(st.get("value", p0))
		st.value = maxi(1, roundi(float(v0) * float(p1) / float(p0)))
		gain += int(st.value) - v0
		n += 1
	return [n, gain]

## the toast for it, a moment after the mine's own
static func tell_legends(node: Node) -> void:
	var lg: Array = Save.legend_gain
	Save.legend_gain = [0, 0]
	if int(lg[0]) <= 0 or not node.is_inside_tree(): return
	node.get_tree().create_timer(2.6).timeout.connect(func() -> void:
		var t := ("Your legendary find is worth more here: +%s" % UI.coins(int(lg[1]))) if int(lg[0]) == 1 			else ("Your %d legendary finds are worth more here: +%s" % [int(lg[0]), UI.coins(int(lg[1]))])
		Ov.toast(t))

## (20.11, playtest: «no tie between a find's weight and its look») the deeper, the bigger and more crowded a find:
## near the top mostly lone crystals and small heaps, below druses on slabs and geodes. `deep` 0..1 — how far down
## the mine (DEEP_DL depths and below: all the way). The draw stays one draw: only the odds move
const DEEP_DL := 6.0
static func deep_of(dl: int) -> float:
	return clampf(dl / DEEP_DL, 0.0, 1.0)

static func depth_kinds(kinds: Array, dl: int) -> Array:
	var f := deep_of(dl)
	return kinds.map(func(e: Array) -> Array:
		var k := 1.8 - 1.4 * f if e[0] == "crystal" else 0.5 + 1.3 * f if e[0] == "druse" else 0.4 + 1.2 * f if e[0] == "geode" else 1.0
		return [e[0], float(e[1]) * k])

## the layouts by depth, the same way: lone ones above, crowded ones below (SpecGenome; -1 — not known: as they were)
const LONE := ["single", "pile", "floater"]
const CROWDED := ["cluster", "columnar", "hopper", "radial", "slabs", "spray", "platestack"]
static func depth_forms(opts: Array, dl: int) -> Array:
	if dl < 0: return opts
	var f := deep_of(dl)
	return opts.map(func(e: Array) -> Array:
		var k := 1.8 - 1.4 * f if e[0] in LONE else 0.4 + 1.6 * f if e[0] in CROWDED else 1.0
		return [e[0], float(e[1]) * k])

## a find's weight from its model (20.11): what was built of it — rock at 2.7 g/cm³, the mineral at its own density —
## so a crystal on a big rock is heavy, a lone one on a pebble light, gold heavy, amber light. Set when the stone is
## first built (its card), the price moved with it by the same ratio (condition and the rest stay in it): `gm` marks it.
## Fossils and skulls keep the rolled weight (their models carry seas, swimmers, crowns)
const DENSITY := {gold = 19.3, nativecu = 8.9, acanthite = 7.2, galena = 7.5, cinnabar = 8.1, cuprite = 6.1, proustite = 5.6,
	pyrite = 5.0, marcasite = 4.9, hematite = 5.3, chalcopyrite = 4.2, millerite = 5.4, bismuth = 9.8, stibnite = 4.6, wulfenite = 6.8,
	vanadinite = 6.9, crocoite = 6.0, barite = 4.5, celestine = 4.0, sphalerite = 4.0, malachite = 4.0, azurite = 3.8, siderite = 3.9,
	smithsonite = 4.4, garnet = 4.1, pyrope = 3.7, ruby = 4.0, sapphire = 4.0, diamond = 3.5, fluorite = 3.2, apatite = 3.2,
	tourmaline = 3.1, olivine = 3.3, dioptase = 3.3, jadeite = 3.3, erythrite = 3.1, rhodochrosite = 3.7, vivianite = 2.7,
	amber = 1.1, simetite = 1.1, opal = 2.1, hyalite = 2.1, sulphur = 2.07, gypsum = 2.3, chrysocolla = 2.2, obsidian = 2.4,
	cavansite = 2.3, natrolite = 2.2, whewellite = 2.2, realgar = 3.5, hauyne = 2.45}
const ROCK_D := 2.7
## grams a unit of the model's mass (tests/mass_calib: the mean price of the finds at each depth stays as it was)
const MASS_K := 570.0
## a model-weighed find's price goes by its weight against the mean of its kind (as the rolled weight did against
## base_g × 2.79): tests/mass_calib, the model's grams without the depth's growth
const MODEL_REF := {crystal = 485.0, druse = 500.0, geode = 1400.0, nugget = 650.0}

static func settle(s: Dictionary, root: Node3D) -> bool:
	lava_needs_rock(s, root)
	# (a cut gem is not its specimen: weighed in carats at the wheel — Lapidary)
	# (21.12) an Astra find: what her stone grew is its genes — kept the first time it is built, and priced by them
	var astra_new := s.has("astra") and not s.has("astra_n") and Awards.saw_astra(s, root)
	# (24.12: the atlas' and the profile's copy of a stone, opened before it, took this first time for itself, and the stone
	# kept for good its price of no genes: `ap` — priced by its genes; one without it far under its worth is priced now)
	if s.has("astra") and not s.has("astra_n") and not astra_new and not s.get("ap", false) and String(s.get("cut", "")) == "" and not s.get("gulp", false):
		if not s.get("gm", false) and String(s.get("form", "")) != "skull": astra_new = true
		else:
			var due := maxi(1, roundi(price(s, int(s.get("area", Save.area())), int(s.get("dl", 0))) * float(s.get("worth_k", 1.0))))
			s.ap = true
			if int(s.get("value", 0)) < due * 0.6:
				s.value = due
				return true
	if astra_new: s.ap = true
	if s.get("gm", false) or String(s.get("cut", "")) != "" or String(s.get("kind", "")) == "fossil" or String(s.get("form", "")) == "skull" or s.get("gulp", false):
		if astra_new:
			s.value = maxi(1, roundi(price(s, int(s.get("area", Save.area())), int(s.get("dl", 0))) * float(s.get("worth_k", 1.0))))
			return true
		return false
	var m: Dictionary = root.get_meta("mass", {})
	if m.is_empty() or float(m.rock) + float(m.min) <= 0.0: return false
	var dl := int(s.get("dl", 0))
	var area := int(s.get("area", Save.area()))
	var sid := String(s.sid)
	var d := float(DENSITY.get(sid, 2.7))
	# (a nugget's model is mostly the quartz it sits in, the metal threads through it: not all of it gold)
	if String(s.get("kind", "")) == "nugget": d = 2.65 + 0.15 * (d - 2.65)
	# (by how much of its frame it fills: SpecimenBuilder.mass_of span — a card shows every find the same size)
	var mass := (float(m.rock) * ROCK_D + float(m.min) * d) / pow(float(m.get("span", 1.0)), 3.0)
	# a little of its own on top (two stones of one look are not to the gram), and deeper finds bigger, as they were
	var vary := pow(1.5, Rng32.new((int(s.id) * 2654435761 + 77) % 4294967296).next() - 0.5)
	var was := price(s, area, dl)
	var g0 := int(s.get("g", 0))
	var v0 := int(s.get("value", 0))
	s.g = maxi(1, roundi(MASS_K * mass * vary * (3.0 if bool(s.get("legend", false)) else 1.0) * (1.0 + dl * DEPTH_G)))
	s.gm = true
	var now := price(s, area, dl)
	if astra_new: s.value = maxi(1, roundi(now * float(s.get("worth_k", 1.0))))   # (its first build: priced afresh by her genes and her model's weight, in its condition)
	elif was > 0: s.value = maxi(1, roundi(float(s.get("value", was)) * float(now) / float(was)))
	Diag.note("weighed by its model: %s %d g -> %d g, %d -> %d coins" % [sid, g0, int(s.g), v0, int(s.value)])
	return true

## a find's usual weight before its size and depth (grams)
static func base_g(kind: String, sid: String) -> float:
	if sid == "pearl": return 30.0   # its oyster, mostly
	return 400.0 if kind == "druse" else 900.0 if kind == "geode" else 20.0 if kind == "nugget" else 250.0 if kind == "fossil" else 60.0

## how much its size adds: √(weight / the middle weight of its kind), the middle of the top depth's sizes ×1
static func size_k(st: Dictionary) -> float:
	var ref := base_g(String(st.get("kind", "crystal")), String(st.sid)) * 2.79
	if st.get("gm", false): ref = float(MODEL_REF.get(String(st.get("kind", "crystal")), ref))
	if String(st.get("form", "")) == "skull": ref = 900.0 * 1.4 if not st.has("beast") else 700.0 * 1.7
	return clampf(sqrt(float(st.get("g", ref)) / ref), 0.5, 3.5)

## what a skull is cast in: its pinned skin, or the one its genes draw (SpecSkull.genes)
static func skin_of(st: Dictionary) -> String:
	if st.has("skin"): return String(st.skin)
	var o := {fx = String(st.get("fx", ""))}
	if st.has("beast"): o.beast = st.beast
	return String(SpecSkull.genes(int(st.id), o).skin)

## a fossil's own worth (ammolite, a rare form, a pair, opal, a trilobite's kind...): a multiplier, turned into points by price
static func fossil_m(seed_id: int, sid: String, traits: Array) -> float:
	var fm := 1.0
	# a shell nearly all ammolite is worth many plain ones
	var fg := SpecFossil.genes(seed_id, sid, traits)
	fm *= 1.0 + 8.0 * pow(float(fg.get("nacre", 0.0)), 3.0)
	# and blue or violet fire is rarer, so dearer — the more nacre there is to show it
	var fire_m: float = {red = 1.0, green = 1.3, blue = 2.0, violet = 2.6}.get(fg.get("fire", "red"), 1.0)
	fm *= 1.0 + (fire_m - 1.0) * float(fg.get("nacre", 0.0))
	# a matched pair, a brood on one slab, a rare uncoiled form
	if fg.get("pair", false): fm *= 1.6
	fm *= 1.0 + 0.25 * int(fg.get("brood", 0))
	if String(fg.get("hetero", "")) != "": fm *= 3.0
	# wood: opal in it, a crystal heart
	fm *= 1.0 + 6.0 * pow(float(fg.get("opal", 0.0)), 2.0)
	if String(fg.get("heart", "")) != "": fm *= 1.8
	# trilobites: spiny kinds are rare and hard to prepare; pyrite, legs, a moult, a bite, a whole plate
	if sid == "trilobite":
		fm *= {dicranurus = 2.5, walliserops = 3.0, asaphus = 1.8, phacops = 1.2}.get(fg.get("genus", ""), 1.0)
		if int(fg.get("pal", 0)) == 4: fm *= 1.6
		if fg.get("soft", false): fm *= 4.0
		if fg.get("moult", false): fm *= 1.4
		if fg.get("bite", false): fm *= 1.3
		if fg.get("show", "") == "mass": fm *= 1.0 + 0.2 * int(fg.get("mass", 1))
		if fg.get("show", "") == "nodule": fm *= 1.5
		if int(fg.get("pal", 0)) == 6: fm *= 5.0
		fm *= 1.0 + 0.8 * int(fg.get("oysters", 0))
		# and how well it kept
		fm *= 0.4 + 0.8 * float(fg.get("keep", 1.0))
	# fossil leaves: gold or silver film, both halves of the split, a ginkgo
	if sid == "fern":
		fm *= [1.0, 1.9, 1.4, 1.1, 1.0, 1.3, 1.2, 2.4, 2.8][int(fg.get("film", 0))]
		if String(fg.get("crystals", "")) != "": fm *= 1.5
		if fg.get("pair", false): fm *= 1.6
		fm *= {ginkgo = 1.2, palm = 1.4, annularia = 1.1, lepido = 1.1}.get(fg.get("plant", ""), 1.0)
		# a split ironstone nodule; a dragonfly or a fish on the same slab
		if fg.get("show", "") == "nodule": fm *= 1.3
		fm *= {dragonfly = 2.2, fish = 1.8}.get(fg.get("guest", ""), 1.0)
	# pearls: the body (conch and melo are the rarest), roundness, luster, more than one
	if sid == "pearl":
		fm *= {tahitian = 1.5, golden = 1.4, south_sea = 1.3, conch = 3.0, melo = 2.5}.get(fg.get("body", ""), 1.0)
		fm *= {round = 1.3, baroque = 0.8, circled = 0.8}.get(fg.get("shape", ""), 1.0)
		fm *= 0.6 + float(fg.get("luster", 0.5))
		if int(fg.get("count", 1)) > 1: fm *= 1.5
	return fm

## how rare a find is, 0..4, its body and its genes together (sorting, sounds, a geode's light; the card's frame and the
## stroke under its name tell the two apart: frame_tier, body_tier). A legendary find
## is always the top one, whatever its body. (23.12) The species by its share of its own mine's finds — by the old `r` of
## the data three finds of four in the cove were of one tier; its genes raise it once they are known (regrade)
static func tier_of(sid: String, _gi: int, legend: bool) -> int:
	if legend: return 4
	if not _sp_tier.has(sid):
		var p := 0.0
		for A: Dictionary in Data.AREAS:
			if not (A.pool as Dictionary).has(sid): continue
			var sum := 0.0
			for w: Variant in (A.pool as Dictionary).values(): sum += float(w)
			p = maxf(p, 100.0 * float(A.pool[sid]) / sum)
		_sp_tier[sid] = mini(3, int(Data.SP[sid].r)) if p == 0.0 else 0 if p > 15.0 else 1 if p > 6.0 else 2 if p > 2.0 else 3
	return int(_sp_tier[sid])
static var _sp_tier := {}

## the find's tier with its genes (ids: what really grew on it): the rarer of the body and its rarest gene. True if it moved
static func regrade(s: Dictionary, ids: Array) -> bool:
	var t := tier_of(String(s.sid), int(s.get("gi", 0)), bool(s.get("legend", false)))
	if String(s.get("form", "")) == "skull": t = maxi(t, int(SKULL_TIER.get(String(s.get("skin", "bone")), 1)))
	if s.has("astra_fx"): t = 4     # (Astra's own legend on her stone: the tester's panel only, Reveal.ASTRA_FX)
	var g := 4
	if t < 4:
		g = GeneGlow.grade(s, ids)
		t = maxi(t, g)
	if int(s.get("tier", -1)) == t and int(s.get("gt", -1)) == g: return false
	s.tier = t
	s.gt = g
	return true

## (24.12, the owner: "one tells the stone's rarity, the other the gene's") the metal of the card's frame, 0..4: the rarest
## gene that grew on the find (`gt`, regrade; plain until the stone is built), a skull's material among them - the card
## names it with the genes; a legendary effect always the top one
static func frame_tier(s: Dictionary) -> int:
	if s.get("legend", false) or int(s.get("tier", 0)) >= 4: return 4
	var t := int(s.get("gt", 0))
	if String(s.get("form", "")) == "skull" and String(s.get("skin", "bone")) != "bone": t = maxi(t, int(SKULL_TIER.get(String(s.skin), 0)))
	return clampi(t, 0, 4)

## and the stroke under its name: the mineral itself, by its share of its mine's finds, whatever grew on it
static func body_tier(s: Dictionary) -> int:
	var t := tier_of(String(s.get("sid", "")), int(s.get("gi", 0)), false)
	return maxi(t, int(SKULL_TIER.bone)) if String(s.get("form", "")) == "skull" else t

## the genes of a kept find as far as they are known without building it (regrade: Save, once, for finds of before 23.12)
static func known_genes(s: Dictionary) -> Array:
	if s.has("astra"):
		var had: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(s.get("id", 0))))
		return (had as Dictionary).keys().filter(func(k: String) -> bool: return not k.begins_with("_")) if had is Dictionary else []
	return (s.get("traits", []) as Array) + (SpecGenome.of(Spec.of_stone(s)).get("accents", []) as Array)

static func fmt_weight(g: int) -> String:
	if g >= 1000:
		return "%.2f kg" % (g / 1000.0)
	return "%d g" % g
