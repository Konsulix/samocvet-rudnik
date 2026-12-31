class_name Admin
extends RefCounted
## The tester's panel (Settings → Admin, or hold the gear → Diagnostics → Admin): jump into any depth of any mine, the boss fight
## or its hoard; hand out ore, coins, lives and gear; put any kind of find into the collection; open the whole mine at
## once or start over. Not for players.

## the find to make: species ("" any), kind ("" as it falls), legendary effect ("" none, "?" any), rare traits
static var f_sid := ""
static var f_kind := ""
static var f_fx := ""
## (the traits: [] as they fall, ["?"] one to three at random, or the very ones to give)
static var f_traits: Array = []
## a tie between minerals (a paragenesis): "" as it falls, "assoc" another species grown beside it, "perch" a metal
## grown on its crystal, "pseudo" the species in another's crystals
static var f_tie := ""
const TIES := [["", "as it falls"], ["assoc", "with a partner"], ["perch", "metal on the crystal"], ["pseudo", "pseudomorph"]]
const KINDS := ["", "crystal", "druse", "geode", "skull"]
## the minerals that have no mine yet (docs/showy-minerals.md)
const SHOWY := ["wulfenite", "vanadinite", "crocoite", "cavansite", "dioptase", "erythrite", "smithsonite", "bismuth", "tourmaline"]
## the species list adds a find at every tap (instead of choosing the species), and how many it has added this visit
static var add_now := false
static var _added := {}
## crystals a skull grows when the species is "any" or a nugget/fossil (SpecSkull, docs/skulls.md)
const SKULL_SP := ["amethyst", "venom", "morion", "cinnabar", "celestine", "smoky", "quartz", "fluorite"]

static func main() -> Node:
	return Engine.get_main_loop().current_scene

## the panel's scroller, and where it stood: a button reopens the panel, which then comes back to the same place
static var _sc: ScrollContainer
static var _keep := 0

static func open() -> void:
	var a := Save.area()
	var card := Ov.card(360)
	# the title with a ✕ (an empty slot on the left keeps it centred), the rest scrolls inside the screen
	var head := HBoxContainer.new()
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(36, 0)
	head.add_child(pad)
	var title := UI.title("Admin", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Kit.icon_button("close", 36)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(func():
		Ov.close()
		_refresh())
	head.add_child(x)
	card.add_child(head)
	# which build this is (22.11): to tell at a glance whether the phone has the latest
	var ver := Kit.label("build " + Diag.build_label(), 12, UI.body_bold, Kit.DIM)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(ver)
	var sc := UI.scroller()
	sc.custom_minimum_size = Vector2(0, maxf(300.0, card.get_viewport_rect().size.y - 300.0))
	card.add_child(sc)
	_sc = sc
	if _keep > 0:
		# (after the content is laid out, or the scroller clamps it to 0)
		_scroll_back(sc, _keep)
		_keep = 0
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	v.add_child(Ov.text("%s · open to %d m · iron %d · %s %d · %s" % [Data.AREAS[a].n, Data.depth_m(a, int(Save.d.depth[a])),
		int(Save.d.fe), String(Data.ore(a).n).to_lower(), int(Save.d.ore), UI.coins(Save.d.coins)], 12))
	v.add_child(_head("Cabinet weather · one visit"))
	var nights := _row()
	for sky: String in Cabinet3D.Weather.NAMES:
		var choice := sky
		nights.add_child(_btn(choice.capitalize(), false, func():
			Ov.close()
			main().open_cabinet(choice)))
	v.add_child(nights)
	# the mine
	v.add_child(_head("Mine"))
	var mines := _row()
	for i in Data.AREAS.size():
		var k := i
		mines.add_child(_btn(String(Data.AREAS[i].n), i == a, func():
			if k != Save.area(): Save.open_mine(k)
			Save.persist()
			_reopen()))
	v.add_child(mines)
	# a level at any depth: the depth opens up to there
	v.add_child(_head("Play a level at"))
	var depths := _row()
	for k in Data.depths(a).size():
		var dl := k
		depths.add_child(_btn("%d m" % Data.depth_m(a, k), false, func(): _play(dl)))
	v.add_child(depths)
	var lv := _row()
	lv.add_child(_btn("Next is rich: %s" % ("yes" if Save.d.lrich else "no"), bool(Save.d.lrich), func():
		Save.d.lrich = not bool(Save.d.lrich)
		Save.persist()
		_reopen()))
	lv.add_child(_btn("Another level", false, func():
		Save.d.lseed = 1 + randi() % 999999
		Save.persist()
		Ov.toast("A new level is waiting")))
	v.add_child(lv)
	# the boss
	if Data.AREAS[a].has("boss"):
		var B: Dictionary = Data.AREAS[a].boss
		v.add_child(_head("Boss · %s" % B.n))
		var br := _row()
		br.add_child(_btn("Fight", false, func(): _play(Data.depths(a).size())))
		br.add_child(_btn("Open the hoard", false, func():
			Ov.close()
			var s := await Hoard.pick(Save.area())
			var rv := Reveal.new()
			rv.show_stone(s)))
		br.add_child(_btn("Beaten: %s" % ("yes" if Save.d.boss_won[a] else "no"), bool(Save.d.boss_won[a]), func():
			Save.d.boss_won[a] = not bool(Save.d.boss_won[a])
			Save.persist()
			_reopen()))
		v.add_child(br)
	# what to hand out
	v.add_child(_head("Give"))
	var give := _row()
	give.add_child(_btn("+100 iron", false, func(): _give("fe", 100)))
	give.add_child(_btn("+100 %s" % String(Data.ore(a).n).to_lower(), false, func(): _give("ore", 100)))
	give.add_child(_btn("+5000 coins", false, func(): _give("coins", 5000)))
	give.add_child(_btn("Full lives", false, func():
		Save.d.lives = Save.MAX_LIVES
		Save.d.life_at = 0
		_saved()))
	give.add_child(_btn("Lens %d → %d" % [int(Save.d.eq.lens), (int(Save.d.eq.lens) + 1) % 5], false, func():
		Save.d.eq.lens = (int(Save.d.eq.lens) + 1) % 5
		_saved()))
	v.add_child(give)
	# finds into the collection, to look at them on the phone
	v.add_child(_head("Finds → collection"))
	# what to make: each opens a list of everything there is to choose from (no stepping through them one by one)
	var sp := _row()
	sp.add_child(_btn("Species: %s  ▸" % (Data.SP[f_sid].n if f_sid != "" else "any"), f_sid != "", func():
		_leave()
		_added = {}
		pick_species()))
	sp.add_child(_btn("Legend: %s  ▸" % ("no" if f_fx == "" else "any" if f_fx == "?" else fx_label(f_fx)), f_fx != "", func():
		_leave()
		pick_legend()))
	sp.add_child(_btn("Rare traits: %s  ▸" % _traits_word(), f_traits.size() > 0, func():
		_leave()
		pick_traits()))
	v.add_child(sp)
	var kd := _row()
	kd.add_child(_word("Kind"))
	for kn: String in KINDS:
		var kk := kn
		kd.add_child(_btn(kk if kk != "" else "any", f_kind == kk, func():
			f_kind = kk
			_reopen()))
	v.add_child(kd)
	var td := _row()
	td.add_child(_word("Ties"))
	for te: Array in TIES:
		var tk := String(te[0])
		td.add_child(_btn(String(te[1]), f_tie == tk, func():
			f_tie = tk
			_reopen()))
	v.add_child(td)
	var mk := _row()
	mk.add_child(_btn("+1 like this", false, func(): _finds(1)))
	mk.add_child(_btn("+5 like this", false, func(): _finds(5)))
	v.add_child(mk)
	# whole sets at once
	mk = _row()
	mk.add_child(_btn("+1 of each in %s" % Data.AREAS[a].n, false, func(): _each((Data.AREAS[a].get("pool", {}) as Dictionary).keys(), String(Data.AREAS[a].n))))
	mk.add_child(_btn("+1 of each showy mineral", false, func(): _each(SHOWY, "the showy minerals")))
	mk.add_child(_btn("+1 of each classic pair", false, func(): _pairs()))
	mk.add_child(_btn("+1 of each pseudomorph", false, func(): _pseudos()))
	mk.add_child(_btn("+8 ammonites, every kind", false, func(): _ammonites()))
	# the living sea floor (SpecReef): a slab for every model of a group, to see them all and close its achievement
	for rg: Array in [["coral", "coral"], ["star", "star"], ["shell", "shell"], ["crab", "crab"], ["swim", "swimmer"]]:
		mk.add_child(_btn("+1 slab per %s" % String(rg[1]), false, func(): _reef_set(String(rg[0]), String(rg[1]))))
	mk.add_child(_btn("+16 beast skulls, one each", false, func(): _beast_set()))
	var hers := legend_cards()
	mk.add_child(_btn("+%d new legends, one each" % hers.size(), false, func(): _legend_set()))
	v.add_child(mk)
	# (21.12) Astra's minerals on their own: a species, then her genes on it (seeds from assets/astra/gene_index.json)
	v.add_child(_head("Astra's minerals"))
	mk = _row()
	mk.add_child(_btn("Species and genes  ▸", false, func():
		_leave()
		pick_astra()))
	for asp: Array in ASTRA_SP:
		mk.add_child(_btn("+6 %s" % String(asp[2]), false, func(): _astra(String(asp[0]), String(asp[1]), [])))
	# (24.12) stones with plants on them, as they fall in the game — to look at their sizes
	for pl: Array in PLANTS:
		mk.add_child(_btn("+8 with %s" % String(pl[1]), false, func():
			plants_add(String(pl[0]), 8, randi())
			_saved()))
	# on: the panel's finds count as found in a mine (genes, the atlas, achievements); off: only into the inventory
	var counts: bool = Save.d.get("adm_count", false)
	mk.add_child(_btn("Finds count for awards: %s" % ("yes" if counts else "no"), counts, func():
		Save.d.adm_count = not counts
		_saved()))
	# (11.12) the watching eyes' great eye is rare in play (12% per 15 s of not touching): here, on every card, 5 s in
	mk.add_child(_btn("Great eye: %s" % ("every card, 5 s" if CardEyes.admin_great else "rare (as in play)"), CardEyes.admin_great, func():
		CardEyes.admin_great = not CardEyes.admin_great
		_reopen()))
	mk.add_child(_btn("Remove test finds", false, func():
		Save.d.coll = Save.d.coll.filter(func(c: Dictionary) -> bool: return not c.get("test", false))
		_saved()))
	v.add_child(mk)
	# the whole mine at once, or from the very start
	v.add_child(_head("Progress"))
	var pr := _row()
	pr.add_child(_btn("Open all depths and jobs", false, func():
		var A: Dictionary = Data.AREAS[Save.area()]
		Save.d.depth[Save.area()] = Data.depths(Save.area()).size() - 1
		Save.d.built[Save.area()] = A.tasks.map(func(t): return t[0])
		_saved()))
	pr.add_child(_btn("Start over", false, func():
		Ov.close()
		Ov.panel("Start over?", "The whole save is wiped: progress, coins, the collection.", [
			["Wipe it", "red", func():
				Save.reset()
				Ov.close()
				main().show_home()],
			["Keep it", "glass", func(): Ov.close()]])))
	# a reinstall: everything the game keeps on the phone gone, and the game from its loading screen — the prologue,
	# the first-launch shader note, the guide's and the coach's first lines, all again
	pr.add_child(_btn("Fresh install", false, func():
		Ov.close()
		Ov.panel("As if reinstalled?", "Everything goes: the save and its backups, the stones' pictures, every tip already seen. The game starts again from the loading screen and the prologue.", [
			["Wipe everything", "red", func():
				Ov.close()
				Save.wipe_all()
				main().get_tree().reload_current_scene()],
			["Keep it", "glass", func(): Ov.close()]])))
	v.add_child(pr)
	# (22.11) a jump: the save of a player who has come through the mines before honestly — a collector (Jump.career) —
	# and a point to come back to
	v.add_child(_head("Start at a mine (as a collector who played the ones before)"))
	var jr := _row()
	for ja in range(1, mini(5, Data.AREAS.size())):
		var jn := String(Data.AREAS[ja].n)
		jr.add_child(_btn(jn, false, func():
			Ov.close()
			Ov.panel("Start at %s?" % jn, "Your save is replaced: a career through every mine before %s is played out — the levels the game would make, kept what is new, sold the rest, jobs built, bosses beaten, awards claimed. Put your save by first (below) to come back to it." % jn, [
				["Start", "green", func():
					Ov.close()
					Ov.toast("Playing the mines before %s…" % jn)
					await main().get_tree().create_timer(0.2).timeout
					var lg := Jump.career(ja)
					Diag.note("jump to %s: %d levels, %d won, %d kept, %d sold, %d awards, %d ms" % [jn, int(lg.levels), int(lg.wins), int(lg.kept), int(lg.sold), (lg.claimed as Array).size(), int(lg.ms)])
					main().get_tree().reload_current_scene()],
				["Cancel", "glass", func(): Ov.close()]])))
	v.add_child(jr)
	# (26.11) the first sure legendary: a newcomer's save at 24 wins in Old Adit — the next find is the legendary one
	var jl := _row()
	jl.add_child(_btn("24 wins: next find legendary", false, func():
		Ov.close()
		Ov.panel("24 wins in Old Adit?", "Your save is replaced: a new player's Old Adit played out to 24 wins (the levels the game would make, kept what is new, sold the rest). The next level's find is the first sure legendary. Put your save by first (below) to come back to it.", [
			["Start", "green", func():
				Ov.close()
				Ov.toast("Playing 24 wins in Old Adit…")
				await main().get_tree().create_timer(0.2).timeout
				var lg := Jump.career(1, randi() % 1000 + 1, Stones.LEGEND_FIRST - 1)
				# (a legendary that fell on its own on the way: the count as if it had not, so the next is the sure one)
				Save.d.leg_any = false
				Save.d.leg_lv = Stones.LEGEND_FIRST - 1
				Save.persist()
				Diag.note("jump to 24 wins: %d levels, %d won, %d kept, %d sold, %d ms" % [int(lg.levels), int(lg.wins), int(lg.kept), int(lg.sold), int(lg.ms)])
				main().get_tree().reload_current_scene()],
			["Cancel", "glass", func(): Ov.close()]])))
	v.add_child(jl)
	var pt := _row()
	pt.add_child(_btn("Put this point by", false, func():
		Jump.save_point()
		Ov.toast("Saved: you can come back to this point")))
	if Jump.has_point():
		pt.add_child(_btn("Back to the point", false, func():
			Ov.close()
			if Jump.load_point(): main().get_tree().reload_current_scene()))
	v.add_child(pt)
	# the mine screen with everything that moves on it: all jobs built, every depth open and lived in (crews come after
	# two wins), a stone on every pedestal; and its rare events on demand
	v.add_child(_head("Mine screen"))
	var ms := _row()
	ms.add_child(_btn("All animations on", false, func(): _alive()))
	var evs: Array = (MINE_EVENTS[a] if a < MINE_EVENTS.size() else []) as Array
	for ev in evs:
		ms.add_child(_btn("Event: " + ev, false, func():
			# (the Fire Maiden comes with the next event, ~10-16 s)
			if ev == "maiden": MineView.force_maiden = true
			else: MineView.force_event = ev
			Ov.close()
			_refresh()))
	v.add_child(ms)
	v.add_child(Ov.btn("Close", "glass", func():
		Ov.close()
		_refresh()))

## into a level at depth dl (one past the last: the boss), the depth opened as far as that
static func _play(dl: int) -> void:
	var a := Save.area()
	var last := Data.depths(a).size() - 1
	Save.d.depth[a] = maxi(int(Save.d.depth[a]), mini(dl, last))
	Save.d.depth_sel[a] = mini(dl, last)
	Save.persist()
	Ov.close()
	main().show_level(Save.d.level, [], dl, LevelGen.current(dl))

## n finds as the panel says, into the collection (marked as test finds, so they can be cleared at once)
static func _finds(n: int) -> void:
	var names := []
	for k in n:
		var st := _find(1 + randi() % 999999, f_sid, f_fx) if f_tie == "" else _tie_find(f_sid, f_fx, f_tie)
		if st.is_empty(): continue
		_add(st)
		names.append(_told(st))
	Save.persist()
	Ov.toast("Added: " + ", ".join(names) if names.size() else "No such find: this species does not take that tie (try another species, kind or traits)")
	_reopen()

## A find with a tie between minerals. The tie is the seed's own (SpecLooks.assoc_of, pseudo_of — the genome takes
## no pin for it from a stone), so seeds are tried until one brings it. sid "": any species that can have it, of this
## mine first; mate: the very species wanted beside it or replaced ("" any). {} when no seed brings it
static func _tie_find(sid: String, fx: String, tie: String, mate := "") -> Dictionary:
	var hosts: Array = [sid] if sid != "" else tie_hosts(tie)
	if hosts.is_empty(): return {}
	var sd := 1 + randi() % 900000
	for k in 8000:
		sd += 1
		var s: String = hosts[randi() % hosts.size()]
		# (the seed's own streams first: cheap, and most seeds bring no tie)
		if tie == "pseudo":
			var was := SpecLooks.pseudo_of(sd, s, "crystal")
			if was == "" or (mate != "" and was != mate): continue
		elif SpecLooks.assoc_of(sd, s) == "": continue
		var st := _find(sd, s, fx)
		var g := SpecGenome.of(Spec.of_stone(st))
		var got := String(g.get("pseudo" if tie == "pseudo" else "assoc", ""))
		if got == "" or (mate != "" and got != mate): continue
		if tie == "perch" and not SpecLooks.perches(sd, got, String(g.form), String(g.lustre)): continue
		return st
	return {}

## the species that can have a tie: those of this mine, or of any when it has none
static func tie_hosts(tie: String) -> Array:
	var ok := func(s: String) -> bool:
		if tie == "pseudo": return SpecLooks.PSEUDO.has(s)
		if s in SpecLooks.ASSOC_LONE or String(Data.HABIT.get(s, "prism")) in ["fossil", "obsidian"]: return false
		var ms := SpecLooks.mates(s)
		return ms.any(func(m: String) -> bool: return m in SpecLooks.PERCH) if tie == "perch" else ms.size() > 0
	var out: Array = (Data.AREAS[Save.area()].get("pool", {}) as Dictionary).keys().filter(ok)
	if out.is_empty(): out = Data.minable().filter(ok) + SHOWY.filter(ok)
	return out

## " with pyrite" / ", azurite-shaped" for the toast
static func _tie_word(st: Dictionary) -> String:
	var g := SpecGenome.of(Spec.of_stone(st))
	if String(g.get("pseudo", "")) != "": return ", " + String(Data.SP[g.pseudo].n).to_lower() + "-shaped"
	if String(g.get("assoc", "")) != "": return " with " + String(Data.SP[g.assoc].n).to_lower()
	return ""

## one find of every classic pair (SpecLooks.PAIRS: gold on quartz, malachite beside azurite, galena with sphalerite…)
static func _pairs() -> void:
	var n := 0
	var none := []
	for host: String in SpecLooks.PAIRS:
		for mate: String in (SpecLooks.PAIRS[host] as Dictionary):
			if not mate in SpecLooks.mates(host): continue
			var st := _tie_find(host, "", "assoc", mate)
			if st.is_empty():
				none.append("%s + %s" % [host, mate])
				continue
			_add(st)
			n += 1
	Save.persist()
	Ov.toast("Added %d pairs" % n + ("; none found for " + ", ".join(none) if none.size() else ""))
	_reopen()

## one find of every pseudomorph (SpecLooks.PSEUDO: malachite after azurite, gold after pyrite…)
static func _pseudos() -> void:
	var n := 0
	for sid: String in SpecLooks.PSEUDO:
		for e: Array in (SpecLooks.PSEUDO[sid].after as Array):
			var st := _tie_find(sid, "", "pseudo", String(e[0]))
			if st.is_empty(): continue
			_add(st)
			n += 1
	Save.persist()
	Ov.toast("Added %d pseudomorphs" % n)
	_reopen()

## the effects that are one body's alone: asked for, the find is that body whatever the panel's species says
const FX_SID := {dragonfire = "ammonite", discharge = "fulgurite", spring = "fern", awaken = "trilobite", hunter = "trilobite",
	glow = "trilobite", moon = "trilobite"}
## the effects of a few species only (Proval's polar night): asked of another, one of these is taken
const FX_SIDS := {borealis = ["siderite", "barite", "galena", "sphalerite", "chalcedony", "rhodochrosite"],
	frost = ["siderite", "barite", "galena", "sphalerite", "chalcedony", "rhodochrosite"]}
const FX_SKULL := ["yaga", "candle", "watching", "deathless"]

## (9.12) a beast asked for by name ("breath@horse"): its skull, not any beast's that can carry the effect
static var _beast := ""
## the beasts whose legend is their own, with its head and its card (SpecBeastFx.GHOST_IN): listed one by one,
## for a shared effect (beast's breath, living lightning) rolls the skull of a beast without them
const OWN_BEASTS := ["wolf", "fox", "deer", "longhorn", "musk_ox", "horse", "trex", "triceratops", "lion", "bear", "alligator"]

const BEAST_N := {longhorn = "Bull", musk_ox = "Musk ox", trex = "T-rex"}

static func fx_label(fx: String) -> String:
	if fx == "": return "no"
	if fx == "?": return "any"
	if "@" in fx:
		var b := fx.get_slice("@", 1)
		return "%s — %s" % [String(BEAST_N.get(b, b.capitalize())), String(SpecLegend.FX_N.get(fx.get_slice("@", 0), ""))]
	if SpecLegend.PAIRS.has(fx): return String(SpecLegend.PAIR_N[fx])
	return String(SpecLegend.FX_N.get(fx, fx))

## the beasts whose skull can carry an effect (SpecBeastFx.pool); [] for an effect that is no beast's own
static func fx_beasts(fx: String) -> Array:
	if fx in FX_SKULL or fx in (FX_GROUPS[0][1] as Array): return []
	return SpecSkull.BEASTS.filter(func(b: String) -> bool: return fx in SpecBeastFx.pool(b))

## the effect a find will really show (its genome's: one its body cannot carry was swapped for one it can)
static func fx_of(st: Dictionary) -> String:
	if st.has("astra_fx") and st.has("fx"): return String(st.fx)
	return SpecLegend.id_of(SpecGenome.of(Spec.of_stone(st)))   # (a pair by its own name)

## (10.12) a pair of legends asked for: the body is made as for its leading half (the storm's thunder on a bull)
const PAIR_BODY := {storm = "thunder", kinheart = "kintsugi", kinlava = "kintsugi", polar = "borealis", springtide = "blossom", fireice = "frost", snack = "chameleon", witch = "yaga", summer = "flutter", kinbolt = "kintsugi", magnet = "lightning", deep = "starry", lavaheart = "heart", swamp = "lurker", cambrian = "awaken"}

## A find as the panel says. (7.12) An effect asked for by name is the one the find has: the body is made to fit it —
## a beast's own legend makes that beast's skull, a skull's a skull, a fossil's its fossil — and seeds are tried until
## the genome keeps it (it swaps an effect the body cannot carry: a glass effect on a dark or metal stone, the hunter
## on a rolled-up trilobite). If the panel's species can never carry it, another species is taken; `swapped` on the
## find then says so, for the toast
static func _find(sd: int, sid: String, fx: String) -> Dictionary:
	_beast = ""
	if "@" in fx:
		_beast = fx.get_slice("@", 1)
		fx = fx.get_slice("@", 0)
	var st := _make(sd, sid, fx)
	if fx != "" and fx != "?":
		var want := SpecLegend.one(fx)
		var k := 0
		while SpecLegend.one(fx_of(st)) != want and k < 500:
			k += 1
			# (the panel's species first; then any)
			st = _make(1 + randi() % 999999, sid if k < 250 else "", fx)
			if k >= 250 and sid != "": st.swapped = true
		if SpecLegend.one(fx_of(st)) != want: st.missed = true
	if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
	return st

static func _make(sd: int, sid: String, fx: String) -> Dictionary:
	var a := Save.area()
	var st := Stones.roll(sd, a, 1.5, 3)
	var pair_fx := fx
	fx = String(PAIR_BODY.get(fx, fx))
	var beasts := fx_beasts(fx)
	var own := true
	if FX_SID.has(fx): sid = String(FX_SID[fx])
	elif FX_SIDS.has(fx) and not sid in (FX_SIDS[fx] as Array):
		own = sid == ""
		sid = String((FX_SIDS[fx] as Array)[randi() % (FX_SIDS[fx] as Array).size()])
	if sid != "":
		st.sid = sid
		# (its kind as the species itself grows — the roll's was another species')
		if sid in Data.NUGGETY: st.kind = "nugget"
		elif Data.HABIT.get(sid, "") == "fossil": st.kind = "fossil"
		else: st.kind = String(Stones.pick_w(SpecLooks.kinds(sid), Rng32.new(sd)))
	if not own: st.swapped = true
	if (f_kind == "skull" or fx in FX_SKULL or beasts.size() > 0) and not FX_SID.has(fx) and not FX_SIDS.has(fx):
		# a skull of Koschei's barrow: its genes come from the seed (SpecSkull.genes)
		if sid == "" or st.kind in ["nugget", "fossil"]: st.sid = SKULL_SP[randi() % SKULL_SP.size()]
		st.kind = "druse"
		st.form = "skull"
		# (a beast's own legend: the skull of a beast that has it)
		if _beast != "": st.beast = _beast
		elif beasts.size() > 0: st.beast = String(beasts[randi() % beasts.size()])
	elif f_kind != "" and not (st.kind in ["nugget", "fossil"]):
		st.kind = f_kind
	if f_traits == ["?"]:
		var pool: Array = Data.TRAITS.map(func(t: Dictionary) -> String: return t.id)
		pool.shuffle()
		st.traits = pool.slice(0, 1 + randi() % 3)
	elif f_traits.size():
		st.traits = f_traits.duplicate()
	if fx != "":
		st.legend = true
		if fx != "?": st.fx = pair_fx
	st.tier = Stones.tier_of(st.sid, int(st.gi), bool(st.legend))
	st.area = a
	st.dl = randi() % Data.depths(a).size()
	st.test = true
	# made a skull or legendary after its roll: named and priced for what it now is
	if st.get("form", "") == "skull":
		st.skin = Stones.skin_of(st)
		st.tier = maxi(int(st.tier), int(Stones.SKULL_TIER.get(st.skin, 1)))
	# (21.12) Astra builds it as the game would (Stones.astra_mark); ours, if the panel asked for what only ours draws
	# — a legend, rare traits by hand
	st.erase("astra")
	st.erase("astra_seed")
	st.erase("astra_fx")
	if f_traits.is_empty(): Stones.astra_mark(st)
	st.value = Stones.price(st, a, int(st.dl))
	return st

## what was added, for the toast: its name, its tie, the effect it really has
static func _told(st: Dictionary) -> String:
	var s := String(Stones.name_of(st)) + _tie_word(st)
	if st.get("legend", false):
		s += " · " + fx_label(fx_of(st))
		if st.get("missed", false): s += " (no body here takes the effect asked for)"
		elif st.get("swapped", false): s += " (the species asked for cannot carry it)"
	return s

## an animal's skull of every kind (SpecSkull.BEASTS), one each; the skins and crystals vary, so every new look shows
## (bone, lapis, feathers, sugar druse, rhodochrosite, gilt...), the open-mouthed ones with a druse in the maw
static func _beast_set() -> void:
	for st: Dictionary in beast_stones():
		_add(st)
		if not st.sid in Save.d.seen: Save.d.seen.append(st.sid)
	Save.persist()
	Ov.toast("Added 16 beast skulls, one of each")
	_reopen()

## the 16 beast skulls of the admin's button (also spec_gallery adm_beasts): one of each, coats and crystals varied
static func beast_stones() -> Array:
	var out := []
	var skins := ["bone", "lapis", "bone", "feathers", "sugar", "bone", "rhodo", "gilt", "bone", "kintsugi", "nacre", "bone", "gold", "agate", "bone", "opal"]
	var sps := ["amethyst", "venom", "celestine", "morion", "quartz", "fluorite", "cinnabar", "smoky"]
	for k in SpecSkull.BEASTS.size():
		var sd := 96000 + k * 17
		var st := Stones.roll(sd, 0, 1.5, 3)
		st.id = sd
		st.sid = sps[k % sps.size()]
		st.kind = "druse"
		st.gi = 2 + k % 3
		st.traits = []
		st.legend = false
		st.erase("fx")
		st.form = "skull"
		st.beast = SpecSkull.BEASTS[k]
		st.skin = skins[k % skins.size()]
		if st.beast in ["wolf", "alligator", "trex"]: st.maw = true
		st.tier = maxi(Stones.tier_of(st.sid, int(st.gi), false), int(Stones.SKULL_TIER.get(st.skin, 1)))
		st.value = Stones.price(st, 0, 3)
		st.area = 0
		st.dl = 0
		st.test = true
		out.append(st)
	return out

## eight ammonites, one of each look: sawn, a matched pair, crystal-lined chambers, a brood, crushed in shale, a
## heteromorph, dragon fire, jellyfish — seeds found that grow each
## a sea slab for every model of a living-floor group (SpecReef.group: coral — corals and anemones, star — stars and the
## urchin, shell, crab, swim): trilobites and ammonites in turn, each a seed whose slab holds that model (the floor is
## the seed's own, its own stream: seeds are tried, ~100 for a swimmer — genes only, quick)
static func _reef_set(g: String, word: String) -> void:
	var keep_kind := f_kind
	var keep_traits := f_traits
	f_kind = ""
	f_traits = []
	var n := 0
	var sd := 1 + randi() % 900000
	var models := SpecReef.group(g)
	for i in models.size():
		var m: String = models[i]
		var host := "trilobite" if i % 2 == 0 else "ammonite"
		for t in 20000:
			sd += 1
			var st := _find(sd, host, "")
			var ge := SpecTrilobite.genes(sd, st.get("traits", [])) if host == "trilobite" else SpecFossil.genes(sd, "ammonite", st.get("traits", []))
			var slab := String(ge.get("show", "")) in (["matrix", "mass"] if host == "trilobite" else ["matrix"])
			if slab and ("sea:" + m) in SpecReef.accents(ge.get("reef", {})):
				_add(st)
				n += 1
				break
	f_kind = keep_kind
	f_traits = keep_traits
	Save.persist()
	Ov.toast("Added %d slabs, a %s on each" % [n, word])
	_reopen()

static func _ammonites() -> void:
	var want := [
		func(g: Dictionary) -> bool: return g.show == "split" and not g.pair and float(g.hollow) == 0.0,
		func(g: Dictionary) -> bool: return g.pair,
		func(g: Dictionary) -> bool: return float(g.hollow) > 0.0,
		func(g: Dictionary) -> bool: return int(g.brood) > 0,
		func(g: Dictionary) -> bool: return g.crushed,
		func(g: Dictionary) -> bool: return String(g.hetero) != "",
		func(g: Dictionary) -> bool: return g.show == "split",
		func(g: Dictionary) -> bool: return g.show != "split" and String(g.hetero) == ""]
	var fxs := ["", "", "", "", "", "", "dragonfire", "jellyfish"]
	var sd := 1 + randi() % 900000
	for k in want.size():
		while not (want[k] as Callable).call(SpecFossil.genes(sd, "ammonite", [])): sd += 1
		_add(_find(sd, "ammonite", fxs[k]))
		sd += 1
	Save.persist()
	Ov.toast("Added 8 ammonites")
	_reopen()

## the whole mine alive: every depth open, every job built, three wins on each depth (its people come), and a test
## find on each pedestal that has none (the boss is left unbeaten: the finale's door keeps breathing)
static func _alive() -> void:
	var a := Save.area()
	var n := Data.depths(a).size()
	Save.d.depth[a] = n - 1
	Save.d.built[a] = (Data.AREAS[a].tasks as Array).map(func(t): return t[0])
	for k in n:
		if k < Save.d.dwins.size(): Save.d.dwins[k] = maxi(int(Save.d.dwins[k]), 3)
	var has := {}
	for s in Save.d.coll:
		if int(s.get("area", -1)) == a and s.has("dl"): has[int(s.dl)] = true
	for k in n:
		if not has.has(k):
			var st := _find(1 + randi() % 999999, "", "")
			st.dl = k
			_add(st)
	# straight to the mine: the panel closes so the screen can be watched
	Save.persist()
	Ov.close()
	_refresh()
	Ov.toast("The whole mine is alive")

## a panel's find into the inventory; with "Finds count for awards" on, noted as a find in a mine too (Save.note_find:
## its genes, the atlas, the achievements a find brings)
static func _add(st: Dictionary) -> void:
	Save.d.coll.append(st)
	if Save.d.get("adm_count", false):
		Save.note_find(st, int(st.get("area", Save.area())), int(st.get("dl", 0)))

static func _give(key: String, n: int) -> void:
	Save.d[key] = int(Save.d[key]) + n
	_saved()

static func _saved() -> void:
	Save.persist()
	Ov.toast("Done")
	_reopen()

static func _scroll_back(sc: ScrollContainer, at: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i in 2:
		await tree.process_frame
		if is_instance_valid(sc): sc.scroll_vertical = at

static func _reopen() -> void:
	_keep = _sc.scroll_vertical if is_instance_valid(_sc) else 0
	_refresh()
	open()

## the screen under the panel shows the new numbers
static func _refresh() -> void:
	var m := main()
	if m.screen is Home: m.show_home()

## each mine screen's own events (MineView.force_event), as its view knows them
const MINE_EVENTS := [
	["hole", "coil", "eyes", "bat", "lizard", "maiden"],
	["lizard", "reflection", "window", "brine"],
	["ink", "bubbles", "tip", "compass", "sulphur", "bolt_far", "bolt_near", "sheet", "bolt_rod", "elmo", "gull"],
	["etna", "sparks", "vent", "shadow", "herald"],
	["brother", "lantern", "heart", "signs", "dwarf", "bear"],
	["monk", "eyes", "thread", "skitter", "web", "tug"],
	["chest", "hand", "shadow", "horse", "hare", "duck", "egg", "coin"],
	["cough", "knock", "gas", "flame", "rats", "shubin", "eyes", "whistle", "jackdaws"]]

static func _head(t: String) -> Label:
	return UI.label(t, 13, UI.body_bold, UI.GOLD)

static func _row() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	return f

static func _btn(t: String, on: bool, fn: Callable) -> Button:
	var b := UI.button(t, "gold" if on else "glass", 13)
	b.custom_minimum_size = Vector2(0, 36)
	b.pressed.connect(fn)
	return b

# ---------------------------------------------------------------- the lists to choose from

## the panel is left for a list: it comes back where it stood
static func _leave() -> void:
	_keep = _sc.scroll_vertical if is_instance_valid(_sc) else 0

static func _word(t: String) -> Label:
	var l := UI.label(t, 13, UI.body_bold, Color("#cbbfa6"))
	l.custom_minimum_size = Vector2(0, 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

static func _traits_word() -> String:
	if f_traits.is_empty(): return "as they fall"
	if f_traits == ["?"]: return "1–3 at random"
	var names: Array = []
	for t: Dictionary in Data.TRAITS:
		if f_traits.has(String(t.id)): names.append(String(t.n))
	return ", ".join(names) if names.size() <= 2 else "%d chosen" % names.size()

## a list's card: the title with a ✕ back to the panel, a line of what a tap does, and a scroller (kept where it stood
## while the same list is rebuilt)
static var _psc: ScrollContainer
static func _picker(title_t: String, note: String) -> VBoxContainer:
	var at := _psc.scroll_vertical if is_instance_valid(_psc) and _psc.is_inside_tree() else 0
	var card := Ov.card(360)
	var head := HBoxContainer.new()
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(36, 0)
	head.add_child(pad)
	var title := UI.title(title_t, 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Kit.icon_button("close", 36)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(open)
	head.add_child(x)
	card.add_child(head)
	if note != "": card.add_child(Ov.text(note, 12))
	var sc := UI.scroller()
	sc.custom_minimum_size = Vector2(0, maxf(300.0, card.get_viewport_rect().size.y - 330.0))
	card.add_child(sc)
	_psc = sc
	if at > 0: _scroll_back(sc, at)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)
	card.add_child(Ov.btn("Back to Admin", "glass", open))
	return v

## every species there is, by the mine it is found in: [[title, [species ids]], ...]; those with no mine last
static func species_groups() -> Array:
	var out: Array = []
	var used := {}
	for a in Data.AREAS.size():
		var ids: Array = ((Data.AREAS[a].get("pool", {}) as Dictionary).keys() as Array).filter(func(id: String) -> bool: return Data.SP.has(id))
		for id: String in ids: used[id] = true
		out.append(["%d · %s" % [a + 1, Data.AREAS[a].n], ids])
	var rest: Array = (Data.SP.keys() as Array).filter(func(id: String) -> bool: return not used.has(id))
	if rest.size(): out.append(["No mine yet", rest])
	return out

## the species, all of them at once. Two ways to use it: choose one (for "+1 like this"), or add a find at every tap
static func pick_species() -> void:
	var v := _picker("Species", "A tap adds a find of that species, made as the panel says (kind, legend, traits)." if add_now
		else "A tap chooses the species for “+1 like this”.")
	var top := _row()
	top.add_child(_btn("Choose", not add_now, func():
		add_now = false
		pick_species()))
	top.add_child(_btn("Add at every tap", add_now, func():
		add_now = true
		pick_species()))
	if not add_now:
		top.add_child(_btn("Any species", f_sid == "", func():
			f_sid = ""
			open()))
	v.add_child(top)
	for grp: Array in species_groups():
		var ids: Array = grp[1]
		var gname := String(grp[0])
		var hr := HBoxContainer.new()
		var hl := _head(gname)
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hr.add_child(hl)
		if add_now:
			hr.add_child(_btn("+1 of each", false, func():
				for id: String in ids: _one(id)
				Save.persist()
				Ov.toast("Added %d: %s" % [ids.size(), gname])
				pick_species()))
		v.add_child(hr)
		var row := _row()
		for id: String in ids:
			var sid := id
			var nm := String(Data.SP[sid].n)
			if add_now and _added.has(sid): nm += " ×%d" % int(_added[sid])
			row.add_child(_btn(nm, (add_now and _added.has(sid)) or (not add_now and f_sid == sid), func():
				if add_now:
					Ov.toast("Added: " + _one(sid))
					Save.persist()
					pick_species()
				else:
					f_sid = sid
					open()))
		v.add_child(row)

## one find of a species into the collection, as the panel says
static func _one(sid: String) -> String:
	var st := _find(1 + randi() % 999999, sid, f_fx)
	_add(st)
	_added[sid] = int(_added.get(sid, 0)) + 1
	return _told(st)

## one of each of these species (a mine's eight, the showy nine)
## (astra experiment) finds built by res://scripts/astra/<script>.gd, filed under species sid; no seeds — 6 random
## (22.12) her skulls as the game finds them ("skull" — a man's, "skull@wolf", "skull@other" — any other beast): what is King or Prince goes by the seed and the beast (skull.gd rank), the bone and the
## crystals' mineral are any
static func skull_add(who: String, seeds: Array) -> int:
	var Sk := load("res://scripts/astra/skull.gd") as GDScript
	if seeds.is_empty():
		for i in 6: seeds.append(1 + randi() % 999999)
	for sd: int in seeds:
		var beast := who.get_slice("@", 1) if who.contains("@") else ""
		if beast == "other": beast = String(skull_others().pick_random())
		# (a garnet makes no crown: the index's royal seeds are any other mineral's)
		var sid := String(Stones.ASTRA_OF.keys().filter(func(k: String) -> bool: return k != "garnet" and AstraSpecies.on_skull(k)).pick_random())
		var st := Stones.roll(sd, 0, 0.8, 1)
		for k: String in ["astra", "astra_seed", "beast", "fx", "maw"]: st.erase(k)
		st.merge({id = Save.next_uid(), sid = sid, kind = "druse", form = "skull", traits = [], legend = false, integ = 100, area = 0, dl = 1, test = true,
			skin = "bone" if randf() < 0.5 else String((Sk.SKINS as Array).pick_random())}, true)
		if beast != "": st.beast = beast
		Stones.astra_mark(st)
		st.astra_seed = sd
		st.value = Stones.price(st, 0, 1)
		Save.d.coll.append(st)
	Save.persist()
	return seeds.size()

static func skull_others() -> Array:
	return SpecSkull.BEASTS.filter(func(b: String) -> bool: return not b in ["wolf", "trex", "alligator", "triceratops"])

static func astra_add(script: String, sid: String, seeds: Array, integ := 100) -> int:
	if script.get_slice("@", 0) == "skull": return skull_add(script, seeds)
	var asc := load("res://scripts/astra/%s.gd" % script) as GDScript
	if asc == null: return 0
	var title := String(asc.get_script_constant_map().get("TITLE", script.capitalize()))
	if seeds.is_empty():
		for i in 6: seeds.append(1 + randi() % 999999)
	for sd: int in seeds:
		var ast := Stones.roll(sd, 0, 0.8, 1)
		ast.sid = sid
		ast.kind = "crystal"
		ast.astra = script
		ast.astra_seed = sd
		ast.astra_n = title
		ast.traits = []
		ast.legend = false
		ast.erase("fx")
		ast.erase("form")
		ast.integ = integ
		ast.area = 0
		ast.dl = 1
		ast.id = Save.next_uid()
		ast.test = true
		Save.d.coll.append(ast)
	Save.persist()
	return seeds.size()

const PLANTS := [["fern", "ferns"], ["flowers", "flowers"], ["fungi", "mushrooms"]]
## `n` of Astra's stones whose own seed grows that plant (scripts/astra/our_life.gd roll), a species after another
static func plants_add(kind: String, n: int, from: int) -> int:
	var life := load("res://scripts/astra/our_life.gd") as GDScript
	var sids := ["quartz", "azurite", "calcite", "aquamarine", "amethyst", "malachite", "garnet", "emerald", "smoky", "fluorite", "cuprite", "chrysocolla"]
	var sd := absi(from) % 900000 + 1
	var chip: String = {fern = "life_ferns", flowers = "life_flowers", fungi = "life_mushrooms"}[kind]
	for i in n:
		var sid := String(sids[(i + absi(from)) % sids.size()])
		var script := String(AstraSpecies.LIST[sid].script)
		# (only where it did grow: a stone without rock has no room for it)
		for t in 6:
			while not kind in (life.call("roll", sd) as Array): sd += 1
			var r := SpecimenBuilder.build({seed = sd, astra = script, integ = 100})
			var grew: bool = r != null and (r.get_meta("grown", {}) as Dictionary).has(chip)
			if r: r.free()
			if grew: break
			sd += 1
		astra_add(script, sid, [sd])
		print("PLANT ", kind, " ", script, ":", sd)
		sd += 1
	return n

## (21.12) Astra's builders (AstraSpecies): [her script, our species id, plural] — and her skulls by whose they are
static var ASTRA_SP: Array = AstraSpecies.LIST.keys().map(func(sid: String) -> Array:
	return [String(AstraSpecies.LIST[sid].script), sid, String(AstraSpecies.LIST[sid].many)]) + [
	["skull", "", "human skulls"], ["skull@wolf", "", "wolf skulls"], ["skull@trex", "", "T. rex skulls"],
	["skull@alligator", "", "alligator skulls"], ["skull@other", "", "other beasts' skulls"]]
static var a_sp := "quartz"
static var a_genes: Array = []
static var a_bolt := ""        # the colour of her lightning (CardLightning.TONES; "" - by the stone)
static var a_fx := ""          # her own legendary effect for the stones added (Reveal.ASTRA_FX)
static var _gidx: Dictionary = {}

## which seeds carry which of her genes (tests/astra_census.tscn writes it)
static func gene_index() -> Dictionary:
	if _gidx.is_empty() and FileAccess.file_exists("res://assets/astra/gene_index.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/astra/gene_index.json"))
		if d is Dictionary: _gidx = d
	return _gidx

## the seeds of a species that carry every one of these genes
static func astra_seeds(script: String, genes: Array) -> Array:
	var sp: Dictionary = gene_index().get(script, {})
	var g: Dictionary = sp.get("genes", {})
	var out: Array = []
	for i in genes.size():
		var e: Dictionary = g.get(String(genes[i]), {})
		var s: Array = e.get("seeds", [])
		out = s.duplicate() if i == 0 else out.filter(func(x) -> bool: return s.has(x))
	return out

static func _astra_sid(script: String) -> String:
	for e: Array in ASTRA_SP:
		if String(e[0]) == script: return String(e[1])
	return script

## the species, then her genes on it: tick one or more, add a stone that carries them all
static func pick_astra() -> void:
	var v := _picker("Astra's minerals", "Tick genes, then add: a stone of hers that carries them all. The share is how often a gene falls.")
	var top := _row()
	for e: Array in ASTRA_SP:
		var sc := String(e[0])
		top.add_child(_btn(String(e[2]).capitalize(), a_sp == sc, func():
			a_sp = sc
			a_genes = []
			pick_astra()))
	v.add_child(top)
	v.add_child(_head("Her legendary effect"))
	var frow := _row()
	for f: Array in [["", "None"]] + Reveal.ASTRA_FX.keys().map(func(k: String) -> Array: return [k, Reveal.ASTRA_FX[k]]):
		var fk := String(f[0])
		frow.add_child(_btn(String(f[1]), a_fx == fk, func():
			a_fx = fk
			pick_astra()))
	v.add_child(frow)
	if a_fx == "lightning":
		v.add_child(_head("Its colour"))
		var brow := HFlowContainer.new()
		brow.add_theme_constant_override("h_separation", 6)
		brow.add_theme_constant_override("v_separation", 6)
		for bk: String in [""] + (load("res://scripts/astra/card_lightning.gd") as GDScript).get_script_constant_map().TONES.keys():
			brow.add_child(_btn(bk.capitalize() if bk != "" else "By the stone", a_bolt == bk, func():
				a_bolt = bk
				pick_astra()))
		v.add_child(brow)
	var any := _row()
	any.add_child(_btn("+1 stone, any genes", false, func():
		_astra_fx(astra_add(a_sp, _astra_sid(a_sp), [1 + randi() % 999999]))
		Ov.toast("Added one" + (" with " + String(Reveal.ASTRA_FX[a_fx]).to_lower() if a_fx != "" else ""))))
	v.add_child(any)
	var sp: Dictionary = gene_index().get(a_sp, {})
	if sp.is_empty():
		v.add_child(Ov.text("No gene index for this species yet (tests/astra_census.tscn).", 12))
		return
	var g: Dictionary = sp.get("genes", {})
	var n := maxi(int(sp.get("seeds", 1)), 1)
	var act := _row()
	var both := astra_seeds(a_sp, a_genes) if a_genes.size() else []
	act.add_child(_btn("+1 with these (%d seeds)" % both.size() if a_genes.size() else "+1 with these", a_genes.size() > 0, func():
		if both.is_empty():
			Ov.toast("No seed carries all of these")
			return
		_astra_fx(astra_add(a_sp, _astra_sid(a_sp), [both[randi() % both.size()]]))
		Ov.toast("Added one: " + ", ".join(a_genes.map(func(k): return String((g[k] as Dictionary).n))))
		pick_astra()))
	act.add_child(_btn("+1 of each gene", false, func():
		var seeds: Array = []
		for k: String in g:
			var s: Array = (g[k] as Dictionary).seeds
			if s.size(): seeds.append(s[randi() % s.size()])
		_astra_fx(astra_add(a_sp, _astra_sid(a_sp), seeds))
		Ov.toast("Added %d, one per gene" % seeds.size())
		pick_astra()))
	act.add_child(_btn("Clear ticks", false, func():
		a_genes = []
		pick_astra()))
	v.add_child(act)
	var own: Array = []
	var life: Array = []
	for k: String in g:
		(life if k.begins_with("life_") else own).append(k)
	own.sort_custom(func(x, y) -> bool: return int(g[x].count) < int(g[y].count))
	for part: Array in [["Her genes (rarest first)", own], ["Our life layer", life]]:
		v.add_child(_head(String(part[0])))
		var row := _row()
		for k: String in part[1]:
			var key := k
			var e: Dictionary = g[key]
			row.add_child(_btn("%s · %.1f%%" % [String(e.n), 100.0 * float(e.count) / n], a_genes.has(key), func():
				if a_genes.has(key): a_genes.erase(key)
				else: a_genes.append(key)
				pick_astra()))
		v.add_child(row)

## the last `n` stones added take her effect ticked in the panel
static func _astra_fx(n: int) -> void:
	if a_fx == "": return
	# (30.12) the den lives in a bear's skull only, the phoenix (31.12) on three birds': that is what is given, whatever
	# was ticked
	if a_fx in Stones.ASTRA_SKULL_FX:
		for i in n: Save.d.coll.pop_back()
		for i in n: Save.d.coll.append(_find(1 + randi() % 999999, "", "den@bear" if a_fx == "den" else a_fx))
		Save.persist()
		return
	for i in n:
		var st: Dictionary = Save.d.coll[-1 - i]
		st.astra_fx = a_fx
		if a_fx == "lightning" and a_bolt != "": st.bolt = a_bolt
		st.tier = 4
	Save.persist()

## the new legendary effects the game gives (Stones.ASTRA_LEGENDS): her card -> our effect, each card once
static func legend_cards() -> Dictionary:
	var out := {}
	for fx: String in Stones.ASTRA_LEGENDS:
		if not out.has(Stones.ASTRA_LEGENDS[fx]): out[Stones.ASTRA_LEGENDS[fx]] = fx
	return out

## (31.12) a find with each of them, on different species while there are enough; the panel's own kind and traits do not
## matter here. A new effect joins by its line in Stones.ASTRA_LEGENDS
static func _legend_set() -> void:
	var was := [f_kind, f_traits]
	f_kind = ""
	f_traits = []
	var names := []
	var used := {}
	var cards := legend_cards()
	var sids: Array = Stones.ASTRA_OF.keys().filter(func(s: String) -> bool: return Data.SP.has(s))
	for card: String in cards:
		var fx: String = cards[card]
		var ask := "den@bear" if fx == "den" else fx
		var best := {}
		var built := 0
		for k in 60:
			var st := _find(1 + randi() % 999999, "" if fx in Stones.ASTRA_SKULL_FX else String(sids[randi() % sids.size()]), ask)
			if String(st.get("astra_fx", "")) != card: continue
			if used.has(st.sid) and k < 30: continue
			if card == "lava" and built < 8:
				# (her lava needs a rock, known only once built: without one it would turn into the star heart)
				built += 1
				var root := SpecimenBuilder.build(Spec.of_stone(st))
				var ok: bool = (load("res://scripts/astra/card_lava.gd") as GDScript).call("has_rock", root)
				root.free()
				if not ok: continue
			best = st
			break
		if best.is_empty(): continue
		used[best.sid] = true
		_add(best)
		names.append(String(Reveal.ASTRA_FX.get(card, card)))
	f_kind = was[0]
	f_traits = was[1]
	Save.persist()
	Ov.toast("Added %d: %s" % [names.size(), ", ".join(names)])
	_reopen()

static func _astra(script: String, sid: String, seeds: Array) -> void:
	var n := astra_add(script, sid, seeds)
	Ov.toast("Added %d of Astra's finds" % n)
	_reopen()

static func _each(ids: Array, what: String) -> void:
	var n := 0
	for id: String in ids:
		if not Data.SP.has(id): continue
		_add(_find(1 + randi() % 999999, id, f_fx))
		n += 1
	Save.persist()
	Ov.toast("Added %d: one of each in %s" % [n, what])
	_reopen()

## the living effects, by what carries them (an effect the body cannot carry is swapped for one it can)
const FX_GROUPS := [
	["Any stone", ["lava", "heart", "fluor", "levitate", "chameleon", "lightning", "starry", "opal", "kintsugi", "jellyfish", "borealis", "frost", "bloom", "fireflies", "flutter"]],
	["Fossils and their kin", ["dragonfire", "discharge", "awaken", "spring"]],
	["Skulls", ["yaga", "candle", "watching", "deathless"]],
	["Skulls of beasts", ["blossom", "thunder", "foxfire", "wolfmoon", "breath", "phoenix", "lavaborn", "amberdrop", "roar", "den", "lurker"]]]

static func pick_legend() -> void:
	var v := _picker("Legendary effect", "The effect the next finds are made with. The find is made to fit it: a beast's legend makes that beast's skull, a skull's a skull, a fossil's its fossil.")
	var top := _row()
	top.add_child(_btn("Not legendary", f_fx == "", func():
		f_fx = ""
		open()))
	top.add_child(_btn("Any effect", f_fx == "?", func():
		f_fx = "?"
		open()))
	v.add_child(top)
	var listed := {}
	var groups: Array = FX_GROUPS.duplicate()
	for grp: Array in groups:
		for id: String in grp[1]: listed[id] = true
	# (merged into others — moon pearl, the hunter, deep-sea glow into awakened, raven's eye into the watching eyes,
	# starlit horns into the starry sky — and the beast's ghost, which nobody carries: not offered)
	var rest: Array = (SpecLegend.FX_N.keys() as Array).filter(func(id: String) -> bool: return not listed.has(id) and id != "ghost" and not SpecLegend.SAME.has(id))
	if rest.size(): groups.append(["Other", rest])
	v.add_child(_head("Beasts' own (head and card)"))
	var own := _row()
	for b: String in OWN_BEASTS:
		var key := "%s@%s" % [String(SpecBeastFx.GHOST_IN[b]), b]
		own.add_child(_btn(fx_label(key), f_fx == key, func():
			f_fx = key
			open()))
	v.add_child(own)
	# (10.12) pairs of legends: two in one (SpecLegend.PAIRS)
	v.add_child(_head("Pairs"))
	var prow := _row()
	for pid: String in SpecLegend.PAIRS:
		var key := pid
		prow.add_child(_btn(String(SpecLegend.PAIR_N[key]).capitalize(), f_fx == key, func():
			f_fx = key
			open()))
	v.add_child(prow)
	for grp: Array in groups:
		v.add_child(_head(String(grp[0])))
		var row := _row()
		for id: String in grp[1]:
			if not SpecLegend.FX_N.has(id): continue
			var fx := id
			row.add_child(_btn(String(SpecLegend.FX_N[fx]).capitalize(), f_fx == fx, func():
				f_fx = fx
				open()))
		v.add_child(row)

## the rare traits: as they fall, a few at random, or the very ones ticked here
static func pick_traits() -> void:
	var v := _picker("Rare traits", "Tick the traits the next finds are given; a species shows only those its body can.")
	var top := _row()
	top.add_child(_btn("As they fall", f_traits.is_empty(), func():
		f_traits = []
		open()))
	top.add_child(_btn("1–3 at random", f_traits == ["?"], func():
		f_traits = ["?"]
		open()))
	v.add_child(top)
	v.add_child(_head("These ones"))
	var row := _row()
	for t: Dictionary in Data.TRAITS:
		var id := String(t.id)
		row.add_child(_btn(String(t.n).capitalize(), f_traits.has(id), func():
			if f_traits == ["?"]: f_traits = []
			if f_traits.has(id): f_traits.erase(id)
			else: f_traits.append(id)
			pick_traits()))
	v.add_child(row)
