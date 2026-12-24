class_name GeneGlow
extends ColorRect
## (23.12, the user: "let the player see that a gene is truly rare — a light, not another colour") the light behind a rare
## gene's badge on the find's card: under the word, over the slate. One a card, the rarest (Reveal). RARE — a spark running
## along the brass bar; SUPER — a dawn rising out of it (the user's choice of four, art/gene_glow_variants).
## How rare: the share of Astra's stones of that species that carry the gene (assets/astra/gene_rarity.json, baked off
## gene_index.json: bake()); the older mines' finds by the short lists here.

enum {NONE, RARE, SUPER}
const RARE_P := 5.0          # % of the species' stones: under this
const SUPER_P := 3.0
const TABLE := "res://assets/astra/gene_rarity.json"
## by hand: the butterflies that come once in a hundred stones (LifeFlight.RARE); a planet (each kind far under 1%)
const SUPER_IDS := ["planet", "king", "fx", "life_fly_bluetiger", "life_fly_hawkmoth", "life_fly_bluebottle", "life_fly_silkmoth",
	"life_fly_spangle", "fly_bluetiger", "fly_hawkmoth", "fly_bluebottle", "fly_silkmoth", "fly_spangle"]
## no light for these, however seldom they fall: small growths, colours, a stone's plain build
const PLAIN := ["bubbles", "crust", "coral", "tufts", "druzy", "clear", "silver", "floater", "atypical", "mineral"]
## ours (the mines Astra has not reached): what is seldom there and worth a look
const OURS := ["sprout", "anomaly", "aurora", "enhydro", "scepter", "trapiche", "cats_eye", "tm_paraiba", "tm_blue_cap", "ob_rainbow", "inner_light"]
const PAD := Vector2(38, 26)

static var _table := {}

## s: the find; id: its gene's key on the card. [NONE | RARE | SUPER, its share in % (100: not known)]
static func tier(s: Dictionary, id: String) -> Array:
	if id in SUPER_IDS: return [SUPER, 0.5]
	if not s.has("astra"):
		if id.begins_with("sea:swim_"): return [SUPER, 0.5]
		return [RARE, 3.0] if id in OURS else [NONE, 100.0]
	if id in PLAIN or id.begins_with("life_"): return [NONE, 100.0]
	if _table.is_empty(): _table = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	var p := float((_table.get(String(s.astra), {}) as Dictionary).get(id, 100.0))
	if p < SUPER_P: return [SUPER, p]
	if p < RARE_P or AstraSpecies.MISTRESS.has(id): return [RARE, p]
	return [NONE, p]

## how high these genes lift their find's tier (Stones.regrade): 3 — one of the very rare, 2 — a rare one, 1 — a seldom one
const SELDOM_P := 12.0   # (24.12: was 7 - hardly a silver frame, once the frame told the gene alone)
static func grade(s: Dictionary, ids: Array) -> int:
	var out := 0
	for id: String in ids:
		var t := tier(s, id)
		out = maxi(out, 3 if int(t[0]) == SUPER else 2 if int(t[0]) == RARE else 1 if float(t[1]) < SELDOM_P else 0)
	# (a find of ours has no table of shares: what its price is paid for — an ammonite's fire, a pearl oyster by a trilobite)
	if not s.has("astra") and out < 2 and String(s.get("form", "")) != "skull":
		var gene := SpecGenome.of(Spec.of_stone(s))
		for id: String in ids:
			if id in ["fx", "mended"]: continue
			var w := Worth.rank(id, gene)
			out = maxi(out, 2 if w >= 3.5 else 1 if w >= 2.0 else 0)   # (2.0: its word is bright on the card, Reveal)
	return out

## the one gene of these to be lit: {id, tier}, or {} — the rarest
static func pick(s: Dictionary, ids: Array) -> Dictionary:
	var out := {}
	var least := 1e9
	for id: String in ids:
		var t := tier(s, id)
		if int(t[0]) == NONE: continue
		var k := float(t[1]) - 100.0 * int(t[0])
		if k < least:
			least = k
			out = {id = id, tier = int(t[0])}
	return out

## the small table the cards read, off the admin's big index: after every census (tests/astra_census)
static func bake() -> void:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/astra/gene_index.json"))
	var out := {}
	for sp: String in all:
		if sp.begins_with("skull"): continue
		var row := {}
		for k: String in all[sp].genes:
			if k.begins_with("life_") or ":" in k: continue
			var p := 100.0 * float(all[sp].genes[k].count) / float(all[sp].get("seeds", 1500))
			if p < 15.0: row[k] = snappedf(p, 0.1)
		out[sp] = row
	var f := FileAccess.open(TABLE, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))

## its light is of the card's metal, as the bar it runs along (23.12, the user; Reveal.wear)
const TINT := {bronze = Vector3(1.0, 0.62, 0.42), silver = Vector3(0.72, 0.82, 1.0), gold = Vector3(1.0, 0.72, 0.34),
	rose = Vector3(1.0, 0.6, 0.48), oxide = Vector3(0.68, 0.76, 0.92)}
func take_metal() -> void:
	var c: Vector3 = TINT[get_meta("metal", "gold")]
	(material as ShaderMaterial).set_shader_parameter("tint", c)

## chip: the badge (Reveal.chip)
static func put(chip: Label, t: int) -> GeneGlow:
	var g := GeneGlow.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gene_glow.gdshader")
	m.set_shader_parameter("dawn", t == SUPER)
	m.set_shader_parameter("seed", float(chip.text.hash() % 97) * 0.13)
	m.set_shader_parameter("shown", 0.0)
	g.material = m
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.show_behind_parent = true
	g.set_meta("metal", chip.get_meta("metal", "gold"))
	g.take_metal()
	chip.add_child(g)
	var fit := func() -> void:
		g.position = -PAD
		g.size = chip.size + PAD * 2.0
		m.set_shader_parameter("size", g.size)
		m.set_shader_parameter("half_word", chip.size * 0.5)
		m.set_shader_parameter("bar_y", chip.size.y * 0.5 - 2.5)
	chip.resized.connect(fit)
	fit.call_deferred()
	# it comes with a short flash, then burns quietly
	var tw := g.create_tween()
	tw.tween_interval(0.35)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter("shown", k), 0.0, 1.0, 0.35)
	tw.parallel().tween_method(func(k: float) -> void: m.set_shader_parameter("flash", sin(k * PI)), 0.0, 1.0, 1.1)
	return g
