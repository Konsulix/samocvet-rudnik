class_name Awards
extends Control
## The achievements screen (docs/achievements.md §5–8), opened from the cups in the cabinet. PROTOTYPE: the list is the
## draft table of the doc; progress is real where the save already knows it (skulls and species in the atlas, bosses),
## made up (`got`) elsewhere. Pieces: art/ui_redesign/awards (gen_parts.sh → cut_parts.py → assets/awards/).
## A strip: the guide's parchment, the ink emblem, a rule, the name and under it the reward, and on the right a row
## of stone niches - the things collected (muted, like the stones in a mine's niches) or '?'. More than three: the edge
## of the fourth peeks out and the row slides sideways. Tap a strip: its sheet with every item and the teaser.

signal go(screen: String)

const DIR := "res://assets/awards/"
## (the script, not the autoload: Save notes finds while loading, before the Spec autoload exists)
const SPEC := preload("res://scripts/autoload/spec.gd")
const INK := Color("#2b2218")
const INK_SOFT := Color("#6a5238")
const SIDE := 10.0          # the screen's margin
const STRIP_H := 72.0
const ICON := 44.0
const CARD := 40.0
const GAP := 5.0
const PEEK := 12.0          # how much of the fourth card shows
const TABS := [["tales", "Tales", "t_tales"], ["coll", "Finds", "t_coll"], ["mines", "Mines", "t_mines"],
	["boss", "Bosses", "t_boss"], ["mastery", "Mastery", "t_mastery"], ["secrets", "Secrets", "t_secrets"]]

## the draft list. items: sp:<atlas id> (a find), i:<icon> (a drawing), kit:<kit icon>, res:<picture>; got: made-up
## progress for items the save does not know; one: no collection, the card is the reward; opens: opens a series
static var LIST := [
	{tab = "tales", icon = "three_skulls", n = "Three Kingdoms", t = "Copper, silver, gold. Every kingdom keeps its king's head.", r = "Copper Kingdom", opens = true,
		items = ["sp:skull_copper", "sp:skull_silver", "sp:skull_gold"]},
	{tab = "tales", icon = "fire_maiden", n = "Where She Danced", t = "Wherever she lands, the rock turns to gold.", r = "The Fire Maiden", opens = true,
		# (22.12: by the ways Astra's gold grows, all six; ours kept three of them)
		tags = ["gold:dendrite", "gold:leaf", "gold:wire", "gold:crystal", "gold:nugget", "gold:vein"], names = ["Gold tree", "Leaf gold", "Gold wire", "Gold crystals", "Nugget", "Gold in quartz"]},
	{tab = "tales", icon = "egg_needle", n = "Koschei's Secret", t = "The needle's in the egg, the egg's in the duck, the duck's in the hare…", r = "Koschei's Needle",
		items = ["i:casket", "i:egg_needle", "sp:needle", "i:moon", "i:crowned_skull"], evs = ["", "", "sp:needle", "", ""]},
	{tab = "tales", icon = "pyrite", n = "Fool's Gold", t = "Not everything that glitters. But some of it does.", r = "a workshop recipe",
		items = ["sp:pyrite", "sp:gold"]},
	{tab = "tales", icon = "casket", n = "The Mistress's Casket", t = "She gives only to those who don't grab.", r = "malachite board frame",
		# (22.12: her own things, one on each species of Copper Mountain — till then any malachite and any emerald)
		tags = ["mistress:gaze", "mistress:spindle", "mistress:scroll", "mistress:loop", "mistress:mantle", "mistress:coffer", "mistress:loom"],
		names = ["Gaze", "Spindle", "Scroll", "Loop", "Mantle", "Coffer", "Loom"]},
	{tab = "tales", icon = "nested", n = "Hopper", t = "A stone inside a stone inside a stone.", r = "a geode",
		tags = ["hopper:fluorite", "hopper:gold", "hopper:aquamarine"], names = ["Hopper fluorite", "Hopper gold", "Hopper aquamarine"]},
	{tab = "tales", icon = "halves", n = "Reunited", t = "Split a hundred million years ago. Together again.", r = "a geode", items = ["i:halves"], one = true, ev = ""},
	{tab = "tales", icon = "footsteps", n = "Brother's Footsteps", t = "He was here before you. Every time.", r = "the brother's trail",
		items = ["i:scroll", "i:scroll", "i:scroll", "i:scroll"], evs = ["tut:s_notebook", "tut:s_poloz_after", "tut:s_proval_arrive", "tut:s_proval_gate"]},
	{tab = "tales", icon = "atlas_book", n = "The Scholar's Atlas", t = "She can't write as fast as you dig.", r = "Fifty species in the atlas", one = true, ev = "atlas50", give = {coins = 1500, geode = 1}, items = ["i:book"]},
	{tab = "tales", icon = "hunt_spit", n = "Never Let Go", t = "Six fights in a row, not one lost: he never got the chance to swim off with it.", r = "Win the plesiosaur hunt without a single loss",
		one = true, ev = "hunt_clean", give = {coins = 900, geode = 2}, items = ["i:hunt_spit"]},
	{tab = "tales", icon = "tsar", n = "Tsar's Stone", t = "Green by day, red by candlelight: the colours of the Tsar's army.", r = "Light a lamp over an alexandrite",
		one = true, ev = "tsar_stone", give = {coins = 350, geode = 1}, items = ["sp:alexandrite"]},
	# (10.12) a pair of legends (SpecLegend.PAIRS): the first one found. Not all five — one pair in some thousand wins,
	# a collection of them nobody would finish
	{tab = "tales", icon = "legend_pair", n = "Better Together", t = "Some legends are never told alone.", r = "Find a stone with two legends in one",
		one = true, ev = "legend_pair", give = {coins = 900, geode = 2}, items = ["i:legend_pair"]},

	{tab = "coll", icon = "butterfly", n = "Pinned by Nature", t = "They landed on the stone and never left.", r = "butterfly board frame",
		tags = ["fly:monarch", "fly:apollo", "fly:peacock", "fly:swallowtail", "fly:bluetiger", "fly:hawkmoth", "fly:chestnut", "fly:bluebottle", "fly:silkmoth", "fly:spangle"],
		names = ["Monarch", "Apollo", "Peacock", "Swallowtail", "Blue tiger", "Hawk-moth", "Chestnut tiger", "Bluebottle", "Oak silkmoth", "Spangle"]},
	{tab = "coll", icon = "mushrooms", n = "Fairy Ring", t = "Something grows down here. Several somethings.", r = "the mushroom world", opens = true,
		tags = ["shroom:0", "shroom:1", "shroom:2", "shroom:3", "shroom:4", "shroom:5", "shroom:6", "shroom:7"],
		names = ["Fly agaric", "Chanterelle", "Bolete", "Mycena", "Honey fungus", "Morel", "Blue oyster", "Panther cap"]},
	{tab = "coll", icon = "rock_garden", n = "Rock Garden", t = "Nobody planted it. Nobody waters it. It blooms anyway.", r = "coins and a rare geode", give = {coins = 900, geode = 2},
		tags = ["flora:0", "flora:1", "flora:2", "flora:3", "flora:4", "flora:5", "flora:6", "flora:7"],
		names = ["Mountain violet", "Gentian", "Tiger lily", "Wild rose", "Daisy", "Golden daisy", "Azalea", "Crested iris"]},
	{tab = "coll", icon = "moss_stone", n = "A Rolling Stone", t = "Gathers no moss. Yours did.", r = "coins and a geode",
		# (26.11: eight growths, not four - the two finds every newcomer is handed, Stones.PICKED, carried half of it)
		tags = ["tr:moss", "acc:lichen", "acc:fronds", "acc:flowers", "acc:straw", "acc:pompom", "acc:needles", "acc:crust"],
		names = ["Moss", "Lichen", "Fern fronds", "Flowers", "Golden strands", "Fibre puffs", "Needles", "Crystal crust"]},
	{tab = "coll", icon = "star_crystal", n = "Once in a Blue Moon", t = "Some stones are alive. Find every one of them.", r = "the Hall of Legends", opens = true, legends = true},
	{tab = "coll", icon = "trilobite", n = "Crystal Eyes", t = "They saw the world through stone lenses. Some of them are still staring.", r = "trilobite portrait",
		tags = ["trilobite:slab", "trilobite:free", "trilobite:nursery", "trilobite:enrolled", "trilobite:rising", "trilobite:split_nodule"], names = ["Slab", "Free specimen", "Nursery", "Enrolled", "Rising", "Split nodule"]},
	{tab = "coll", icon = "amber_fly", n = "Stuck in Time", t = "Came for the resin. Stayed forty million years.", r = "amber gems",
		tags = ["bug:wasp_hornet", "bug:wasp_carpenter", "bug:spider_argiope", "bug:spider_scorpion", "bug:spider_scorpion_b", "bug:beetle_longhorn", "bug:beetle_fruit", "bug:beetle_tiger", "bug:beetle_stag", "bug:beetle_diving", "bug:beetle_eudicella", "bug:beetle_dynastes", "bug:beetle_cerambyx", "bug:cicada_kaempfer", "bug:cicada_locust", "bug:dragonfly_demoiselle", "bug:dragonfly_darner", "bug:mantis_korean", "bug:mantis_stick", "bug:other_centipede", "bug:other_bug", "bug:other_snail"],
		names = ["Black-tailed hornet", "Carpenter bee", "Wasp spider", "Forest scorpion", "Scorpion", "Blue longhorn beetle", "Fruit chafer", "Tiger beetle", "Stag beetle", "Diving beetle", "Flower beetle", "Rhinoceros beetle", "Longhorn beetle", "Cicada", "Migratory locust", "Demoiselle", "Dragonfly nymph", "Mantis nymph", "Stick insect", "Centipede", "Leaf-footed bug", "Snail"]},
	{tab = "coll", icon = "amber_wings", n = "Wings in Amber", t = "They flew into the light of a sunny pine. The light set hard.", r = "coins", give = {coins = 700},
		tags = ["bug:moth_fritillary", "bug:moth_tiger", "bug:moth_sphinx", "bug:moth_morpho", "bug:moth_luna", "bug:moth_silk"],
		names = ["Fritillary caterpillar", "Tiger moth", "Sphinx moth", "Blue morpho", "Luna moth", "Silk moth"]},
	{tab = "coll", icon = "amber_forest", n = "A Forest in a Drop", t = "A whole spring wood went into the resin, a leaf at a time.", r = "coins", give = {coins = 700},
		tags = ["sprig:flower_camellia", "sprig:flower_azalea", "sprig:flower_lotus", "sprig:flower_plum", "sprig:flower_magnolia", "sprig:leaf_fern", "sprig:leaf_oak", "sprig:leaf_oak_b", "sprig:leaf_pine"],
		names = ["Camellia sprig", "Azalea", "Lotus", "Plum blossom", "Magnolia", "Fern frond", "Oak leaf", "Acorns", "Pine cones"]},
	# the living sea floor of the sea finds (SpecReef): eight of each, scans
	{tab = "coll", icon = "sea_coral", n = "Coral Garden", t = "Nobody planted it either. It took a few million years to grow.", r = "coins", give = {coins = 700},
		tags = ["sea:coral_organ", "sea:coral_blue", "sea:coral_staghorn", "sea:coral_pocillopora", "sea:coral_rosebrain", "sea:anemone_elegant"],
		names = ["Organ pipe coral", "Blue coral", "Staghorn coral", "Cauliflower coral", "Rose brain coral", "Elegant anemone"]},
	{tab = "coll", icon = "sea_star", n = "Fallen Stars", t = "Five arms, no hurry. They lie where the tide left them.", r = "coins", give = {coins = 700},
		tags = ["sea:star_bat", "sea:star_brittle", "sea:star_brittle_b", "sea:star_sand", "sea:star_cushion", "sea:star_sea", "sea:star_sunflower", "sea:urchin_purple"],
		names = ["Bat star", "Brittle star", "Banded brittle star", "Sand star", "Cushion star", "Ochre star", "Sunflower star", "Purple urchin"]},
	{tab = "coll", icon = "sea_shell", n = "She Sells Seashells", t = "By the seashore. Or four hundred metres under it.", r = "coins", give = {coins = 700},
		tags = ["sea:shell_tun", "sea:shell_triton", "sea:shell_tridacna", "sea:shell_moon", "sea:shell_noble", "sea:shell_cone"],
		names = ["Giant tun", "Knobbed triton", "Giant clam", "Moon scallop", "Noble scallop", "Marbled cone"]},
	{tab = "coll", icon = "sea_crab", n = "Sideways", t = "Every one of them walked here. Not one of them walked straight.", r = "coins", give = {coins = 700},
		tags = ["sea:crab_lobster", "sea:crab_hermit_b", "sea:crab_hermit_c", "sea:crab_fiddler", "sea:crab_frog", "sea:crab_elbow", "sea:crab_mantis", "sea:crab_isopod"],
		names = ["Fan lobster", "Hermit crab", "Mediterranean hermit", "Fiddler crab", "Red frog crab", "Elbow crab", "Mantis shrimp", "Giant isopod"]},
	{tab = "coll", icon = "sea_swim", n = "Here Be Monsters", t = "They circled the stone for a hundred million years. Now they circle yours.", r = "coins and a rare geode", give = {coins = 1200, geode = 2},
		tags = ["sea:swim_cretoxyrhina", "sea:swim_octopus", "sea:swim_mosasaurus", "sea:swim_ophthalmosaurus", "sea:swim_styxosaurus", "sea:swim_tylosaurus", "sea:swim_dallasaurus"],
		names = ["Ginsu shark", "Giant octopus", "Mosasaur", "Ichthyosaur", "Plesiosaur", "Tylosaurus", "Dallasaurus"]},
	# (the small fish that school round a sea find: the sea's butterflies, ten kinds)
	{tab = "coll", icon = "sea_fish", n = "Plenty of Fish", t = "A stone on the sea floor is never alone for long.", r = "coins and a rare geode", give = {coins = 900, geode = 2},
		tags = ["sea:swim_coelacanth", "sea:fish_parrot", "sea:fish_stingray", "sea:fish_puffer", "sea:fish_bream", "sea:fish_balloon", "sea:fish_coralfish", "sea:fish_goatfish", "sea:fish_gurnard", "sea:fish_squid"],
		names = ["Coelacanth", "Steephead parrotfish", "Red stingray", "Striped puffer", "Crimson sea bream", "Balloonfish", "Pennant coralfish", "Whitesaddle goatfish", "Red gurnard", "Flying squid"]},
	{tab = "coll", icon = "obsidian", n = "Fifty Shades of Black", t = "Black is never just black.", r = "coins",
		tags = ["ob:black", "ob:snowflake", "ob:mahogany", "ob:rainbow", "ob:tears"], names = ["Jet black", "Snowflake", "Mahogany", "Rainbow", "Apache tears"]},
	{tab = "coll", icon = "flame", n = "Dragon's Palette", t = "Every shell burns with its own fire. One colour is only a rumour.", r = "a geode",
		tags = ["fire:red", "fire:green", "fire:blue", "fire:violet"], names = ["Red fire", "Green fire", "Blue fire", "Violet fire"]},
	{tab = "coll", icon = "flower_drop", n = "Frozen Bouquet", t = "Picked before the ice age. Still in bloom.", r = "quartz board frame",
		tags = ["quartz:flower_camellia", "quartz:flower_azalea", "quartz:flower_lotus", "quartz:flower_plum", "quartz:flower_magnolia"],
		names = ["Camellia sprig", "Azalea", "Lotus", "Plum blossom", "Magnolia"]},
	{tab = "coll", icon = "fern", n = "The Stone Herbarium", t = "Pressed by the weight of a mountain.", r = "coins",
		tags = ["plant:fern", "plant:ginkgo", "plant:redwood", "plant:horsetail", "plant:palm", "plant:annularia", "plant:lepido"], names = ["Tree fern", "Ginkgo", "Dawn redwood", "Horsetail", "Palm", "Annularia", "Lepidodendron"]},
	{tab = "coll", icon = "crowned_skull", n = "Alas, Poor Yorick", t = "I knew him well. In every skin he ever wore.", r = "the title Curator",
		items = ["sp:skull_bone", "sp:skull_nacre", "sp:skull_gilt", "sp:skull_kintsugi", "sp:skull_glass", "sp:skull_agate", "sp:skull_opal", "sp:skull_pyrite", "sp:skull_geode", "sp:skull_copper", "sp:skull_silver", "sp:skull_gold"]},
	{tab = "coll", icon = "bestiary", n = "Noah's Ark", t = "Two of every kind, from every mine. Only the bones came back.", r = "Every beast's skull, two from each mine",
		give = {coins = 3000, geode = 2, unlock = "the title Naturalist"}, items = ["sp:beast_wolf", "sp:beast_bear", "sp:beast_alligator", "sp:beast_mouflon", "sp:beast_trex", "sp:beast_spoonbill", "sp:beast_ram", "sp:beast_longhorn", "sp:beast_musk_ox", "sp:beast_fox", "sp:beast_raven", "sp:beast_hornbill", "sp:beast_horse", "sp:beast_deer", "sp:beast_lion", "sp:beast_triceratops"]},
	{tab = "coll", icon = "beast_spirit", n = "Spirits of the Wild", t = "The beasts are gone. Something of them stayed in the bone.", r = "a rare geode",
		tags = ["fx:blossom", "fx:thunder", "fx:foxfire", "fx:wolfmoon", "fx:breath", "fx:phoenix", "fx:lavaborn", "fx:amberdrop", "fx:roar", "fx:den", "fx:lurker"],
		names = ["Blossoming horns", "Thunder horns", "Kitsune fire", "Wolf's moon", "Beast's breath", "Phoenix feathers", "Lava awakening", "Amber drop", "The lion's roar", "The cave bear's den", "The lurker"]},
	{tab = "coll", icon = "feather", n = "Birds of a Feather", t = "Five birds lent their coats to the dead. None of them asked for it back.", r = "coins",
		tags = ["feather:0", "feather:1", "feather:2", "feather:3", "feather:4"], names = ["Magpie", "Starling", "Pheasant", "Peacock", "Owl"]},
	{tab = "coll", icon = "maw", n = "Bite Down", t = "It died with its mouth full. Of amethyst.", r = "A beast's skull with crystals in its jaws", one = true, ev = "maw", give = {geode = 1}, items = ["i:maw"]},
	{tab = "coll", icon = "fledged", n = "Fully Fledged", t = "Not a bone showing. Will it fly?", r = "A skull three-quarters cloaked in feathers", one = true, ev = "fledged", give = {coins = 500}, items = ["i:feather"]},
	{tab = "coll", icon = "pearls", n = "String of Pearls", t = "Every sea grows its own colour. Thread them on one string.", r = "a necklace recipe",
		tags = ["pearl:akoya", "pearl:south_sea", "pearl:golden", "pearl:tahitian"], names = ["Akoya", "South Sea", "Golden", "Tahitian"]},
	{tab = "coll", icon = "twin_peaks", n = "Twin Peaks", t = "Two stones, one recipe. The mountain repeats itself.", r = "Two finds of a kind with the same genes", one = true, ev = "twin_genes", give = {geode = 1}, items = ["i:twins"]},
	{tab = "coll", icon = "odd_one", n = "The Odd One", t = "A museum would sell its roof for this.", r = "A find with seven genes at once", one = true, ev = "five_genes", give = {coins = 600}, items = ["kit:coin"]},
	# (15.11: a collection of the five that grow on a rock of their own mineral — one alone was a third of Old Adit's finds)
	{tab = "coll", icon = "own_rock", n = "Glass Half Full", t = "It grew from its own kind.", r = "coins", give = {coins = 250},
		# (21.12: Astra's rocks — her quartzes stand on quartz-rich gneiss and granite, not quartzite; calcite on its kin)
		tags = ["own:quartz", "own:amethyst", "own:smoky", "own:calcite", "own:selenite"], names = ["Quartz on gneiss", "Amethyst on quartzite", "Smoky quartz on granite", "Calcite on limestone or dolomite", "Selenite on gypsum"]},
	{tab = "coll", icon = "moth", n = "Moth to a Flame", t = "They know better. They come anyway.", r = "Butterflies on a skull that burns", one = true, ev = "moth_flame", give = {geode = 1}, items = ["i:butterfly"]},
	{tab = "coll", icon = "overgrown", n = "Nature Takes Over", t = "Moss, mushrooms and flowers. Is there a stone under there?", r = "Moss, a mushroom and flowers on one find", one = true, ev = "overgrown", give = {coins = 350}, items = ["i:moss_stone"]},
	{tab = "coll", icon = "fluorite", n = "Rainbow in a Cube", t = "It can't decide what colour to be. Neither will you.", r = "coins",
		tags = ["pal:fluorite:0", "pal:fluorite:1", "pal:fluorite:2", "pal:fluorite:3", "pal:fluorite:4", "pal:fluorite:5"], names = ["Green", "Violet", "Blue", "Honey", "Clear", "Wild rose"]},
	# the showy minerals and the genes that tie two minerals together (docs/showy-minerals.md): the species have no mine yet
	{tab = "coll", icon = "paintbox", n = "Paintbox", t = "Orange panes, red barrels, blue suns. The mountain ran out of crystals and started on the paints.", r = "Eight minerals that grow as anything but a crystal",
		give = {coins = 2400, geode = 2, unlock = "the title Colourist"}, items = ["sp:wulfenite", "sp:vanadinite", "sp:crocoite", "sp:cavansite", "sp:dioptase", "sp:erythrite", "sp:smithsonite", "sp:bismuth"]},
	{tab = "coll", icon = "pencils", n = "Pencil Case", t = "Eight colours, sharpened by a mountain.", r = "tourmaline gems",
		tags = ["acc:tm_watermelon", "acc:tm_bicolour", "acc:tm_tricolour", "acc:tm_blue_cap", "acc:tm_rubellite", "acc:tm_indicolite", "acc:tm_verdelite", "acc:tm_paraiba"],
		names = ["Watermelon", "Bicolour", "Tricolour", "Blue cap", "Rubellite", "Indicolite", "Verdelite", "Paraiba"]},
	{tab = "coll", icon = "slice", n = "A Slice of Summer", t = "Pink heart, green rind. Do not bite.", r = "A tourmaline sawn across and polished", one = true, ev = "tm_slice", give = {coins = 350}, items = ["i:slice"]},
	{tab = "coll", icon = "impostor", n = "Body Snatchers", t = "It took the shape. It took the place. The first owner left no forwarding address.", r = "a rare geode",
		tags = ["pseudo:malachite", "pseudo:chrysocolla", "pseudo:nativecu", "pseudo:gold", "pseudo:goethite", "pseudo:chalcedony", "pseudo:opal", "pseudo:smithsonite"],
		names = ["Malachite", "Chrysocolla", "Copper", "Gold", "Bog iron", "Agate", "Opal", "Smithsonite"]},
	{tab = "coll", icon = "fool_right", n = "The Fool Was Right", t = "Brassy cubes. Everyone laughed. This time it really is gold.", r = "Real gold, with the old man's pyrite still kept", one = true, ev = "gold_pyrite", give = {coins = 900}, items = ["i:fool_right"]},
	{tab = "coll", icon = "old_friends", n = "Old Friends", t = "Some stones are never found alone.", r = "coins and a geode", give = {coins = 900, geode = 1},
		tags = ["pair:gold+quartz", "pair:emerald+pyrite", "pair:azurite+malachite", "pair:cuprite+nativecu", "pair:galena+sphalerite", "pair:cinnabar+stibnite", "pair:dogtooth+marcasite", "pair:vanadinite+wulfenite"],
		names = ["Gold & quartz", "Emerald & pyrite", "Azurite & malachite", "Copper & cuprite", "Galena & sphalerite", "Cinnabar & stibnite", "Marcasite & dogtooth", "Wulfenite & vanadinite"]},
	{tab = "coll", icon = "midas", n = "Midas Touch", t = "Everything he touched. This crystal, for one.", r = "Gold grown together with another mineral's crystal", one = true, ev = "perched_gold", give = {geode = 1}, items = ["i:midas"]},
	{tab = "coll", icon = "matchmaker", n = "Matchmaker", t = "You keep introducing them. They keep getting on.", r = "Ten different pairs of minerals on one rock", one = true, ev = "pairs", need = 10, give = {coins = 1200, geode = 1}, items = ["i:matchmaker"]},

	{tab = "mines", icon = "adit", n = "Every Stone of the Hill", t = "The old man knows them all. Do you?", r = "an artifact stand", items = ["mine:0"]},
	{tab = "mines", icon = "serpent", n = "The Serpent Sleeps", t = "Gold doesn't come for free here.", r = "a trophy", one = true, boss = 0, items = ["i:serpent"]},
	{tab = "mines", icon = "glow_stone", n = "Legend of the Adit", t = "One stone here is not like the others.", r = "a rare geode", one = true, legend = 0, items = ["i:glow_stone"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Old Adit", t = "Every wheel turns, every lamp burns.", r = "Fit out every job of Old Adit", one = true, ev = "rigged:0", mine = 0, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Copper Mountain", t = "The furnace roars, the wheel turns, the hall is open.", r = "Fit out every job of Copper Mountain", one = true, ev = "rigged:1", mine = 1, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Whalebone Cove", t = "The light is lit, the bell rings, the cove is yours.", r = "Fit out every job of Whalebone Cove", one = true, ev = "rigged:2", mine = 2, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Fire Horizon", t = "Every stair cut, every kiln alight.", r = "Fit out every job of Fire Horizon", one = true, ev = "rigged:3", mine = 3, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Proval", t = "Down the pit, all the way to the gate.", r = "Fit out every job of Proval", one = true, ev = "rigged:4", mine = 4, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Spider Hollow", t = "The galleries are swept and the threads are cut.", r = "Fit out every job of Spider Hollow", one = true, ev = "rigged:5", mine = 5, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Deathless Barrow", t = "Every hall of the mound lit up.", r = "Fit out every job of Deathless Barrow", one = true, ev = "rigged:6", mine = 6, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "headframe", n = "Rigged: Whispering Seam", t = "The pumps run and the bird sings.", r = "Fit out every job of Whispering Seam", one = true, ev = "rigged:7", mine = 7, give = {coins = 500, boost = {pick = 1, bore_h = 1}}, items = ["kit:coin"]},
	{tab = "mines", icon = "eye", n = "Eye of the Miner", t = "The mine moves when you're not looking. Catch it moving.", r = "a portrait frame",
		items = ["i:serpent", "i:serpent", "i:eye", "i:lizard"], evs = ["ev:0:hole", "ev:0:coil", "ev:0:eyes", "ev:0:lizard"]},

	{tab = "mines", icon = "glimpse", n = "Glimpses of the Deep", t = "The mines hide their masters. Sometimes they slip - catch them at it.", r = "a portrait frame",
		items = ["i:lizard", "i:tentacle", "i:lightning", "i:moon", "i:twins"], evs = ["ev:1:reflection", "ev:2:eel", "ev:3:shadow", "ev:4:dwarf", "ev:4:brother"]},
	{tab = "mines", icon = "worked_out", n = "Not a Crumb Left", t = "Iron and ore, down to the last crumb the rock will give.", r = "Work a depth's veins out", one = true, ev = "worked_out", give = {coins = 300, boost = {pick = 1}}, items = ["i:worked_out"]},
	{tab = "mines", icon = "night_watch", n = "Night Watch", t = "Sit still long enough and the mine forgets you're there.", r = "Watch a mine for three minutes", one = true, ev = "night_watch", give = {lives = 2}, items = ["kit:heart"]},

	{tab = "boss", icon = "serpent", n = "Snake Charmer", t = "He bit. You didn't flinch.", r = "Win against the Serpent first try", one = true, ev = "boss:0:first", give = {geode = 2}, items = ["kit:gold"]},
	{tab = "boss", icon = "lizard", n = "Keep Your Greens", t = "Not one stone for the lizards.", r = "No green stolen by the lizards", one = true, ev = "boss:1:greens", give = {geode = 2}, items = ["kit:copper"]},
	{tab = "boss", icon = "tentacle", n = "Hold Fast", t = "Nothing goes overboard.", r = "The tentacle drags no stone", one = true, ev = "boss:2:hold", give = {geode = 2}, items = ["kit:ammonite"]},
	{tab = "boss", icon = "lightning", n = "Thunderstruck", t = "Even a giant needs to sit down.", r = "Stun Brontes 3 times", one = true, ev = "boss:3:daze", need = 3, give = {geode = 2}, items = ["kit:sulphur"]},
	{tab = "boss", icon = "apprentice", n = "Brother's Keeper", t = "Four shards, one try. She got him back.", r = "Win against the Apprentice first try", one = true, ev = "boss:4:first", give = {geode = 2}, items = ["kit:coal"]},
	{tab = "boss", icon = "canary", n = "Sing, Little Bird", t = "She never stopped singing.", r = "The canary never falls silent", one = true, ev = "boss:7:song", give = {geode = 2}, items = ["kit:flint"]},
	{tab = "boss", icon = "snake_eyes", n = "Snake Eyes", t = "Look him in the eye. Then blow it up.", r = "Finish the Serpent with a special stone", one = true, ev = "boss:0:special", give = {boost = {pick = 2}}, items = ["i:serpent"]},
	{tab = "boss", icon = "kind_lizard", n = "The Kindly Mistress", t = "She likes a gift. Just the one.", r = "Let the lizards take exactly one green", one = true, ev = "boss:1:one", give = {geode = 1}, items = ["i:lizard"]},
	{tab = "boss", icon = "kraken_eye", n = "Eye to Eye", t = "Three times before it blinks.", r = "Hit the Kraken's eye three times in a row", one = true, ev = "boss:2:eye3", give = {geode = 1}, items = ["i:eye"]},
	{tab = "boss", icon = "lightning_rod", n = "Lightning Rod", t = "The bolt was aimed. It never came.", r = "Stun Brontes while his bolt is aimed", one = true, ev = "boss:3:rod", give = {geode = 1}, items = ["i:lightning"]},
	{tab = "boss", icon = "serpent", n = "The Serpent Returns", t = "Each time he wakes, he wakes angrier.", r = "Beat him three times, harder each time", give = {geode = 2}, items = ["i:serpent", "i:serpent", "i:serpent"], evs = ["tier:0:1", "tier:0:2", "tier:0:3"]},
	{tab = "boss", icon = "lizard", n = "Stone Heart", t = "She never forgives. She only waits.", r = "Beat her three times, harder each time", give = {geode = 2}, items = ["i:lizard", "i:lizard", "i:lizard"], evs = ["tier:1:1", "tier:1:2", "tier:1:3"]},
	{tab = "boss", icon = "tentacle", n = "Back to the Deep", t = "It sank. It always comes back up.", r = "Beat it three times, harder each time", give = {geode = 2}, items = ["i:tentacle", "i:tentacle", "i:tentacle"], evs = ["tier:2:1", "tier:2:2", "tier:2:3"]},
	{tab = "boss", icon = "lightning", n = "Forged Thrice", t = "Steel is struck three times.", r = "Beat him three times, harder each time", give = {geode = 2}, items = ["i:lightning", "i:lightning", "i:lightning"], evs = ["tier:3:1", "tier:3:2", "tier:3:3"]},
	{tab = "boss", icon = "apprentice", n = "Four Shards", t = "Every shard pulled out, three times over.", r = "Beat him three times, harder each time", give = {geode = 2}, items = ["i:apprentice", "i:apprentice", "i:apprentice"], evs = ["tier:4:1", "tier:4:2", "tier:4:3"]},
	{tab = "boss", icon = "lord_below", n = "Lord Below", t = "Every master of the deep, at its worst. Bowed.", r = "Every boss beaten at its hardest", give = {coins = 6000, geode = 2, unlock = "golden gems"}, lords = true, items = []},
	{tab = "boss", icon = "axe_crown", n = "Giant Slayer", t = "Every legend underground has met you.", r = "the title Slayer",
		items = ["i:serpent", "i:lizard", "i:tentacle", "i:lightning", "i:apprentice", "i:canary"], evs = ["won:0", "won:1", "won:2", "won:3", "won:4", "won:7"]},

	{tab = "mastery", icon = "hourglass", n = "By a Hair", t = "Last move. Last chance. Done.", r = "Win a hard level on the last move", one = true, ev = "last_move", give = {boost = {pick = 3}}, items = ["res:res://assets/board/boosters/pick.png"]},
	{tab = "mastery", icon = "rockfall", n = "Avalanche", t = "One stone moved. Then all of them.", r = "A cascade of %d" % Level.AVALANCHE, one = true, ev = "avalanche", give = {boost = {bore_h = 2, bore_v = 2}}, items = ["res:res://assets/board/boosters/bore_h.png"]},
	{tab = "mastery", icon = "keg", n = "Powder Party", t = "Boom. Boom boom boom boom.", r = "Five kegs in one chain", one = true, ev = "kegs5", give = {coins = 500}, items = ["kit:coin"]},
	{tab = "mastery", icon = "domino", n = "Domino", t = "You lit one. They did the rest.", r = "Three kegs in one move", one = true, ev = "domino", give = {boost = {bore_h = 1, bore_v = 1}}, items = ["kit:coin"]},
	{tab = "mastery", icon = "lights_out", n = "Lights Out", t = "Darkness, gone in a single breath.", r = "Light six dark cells in one move", one = true, ev = "lights_out", give = {coins = 350}, items = ["kit:coin"]},
	{tab = "mastery", icon = "conveyor", n = "Conveyor Chef", t = "Sit back. The belt is cooking.", r = "Three conveyor baskets broken in one move", one = true, ev = "belt3", give = {coins = 350}, items = ["kit:coin"]},
	{tab = "mastery", icon = "overkill", n = "Overkill", t = "It was already beaten. You made sure.", r = "Win with a resonator and another special together", one = true, ev = "overkill", give = {boost = {pan = 2}}, items = ["res:res://assets/board/boosters/pan.png"]},
	{tab = "mastery", icon = "lazy", n = "Lazy Miner", t = "The bottom of the board? Never heard of it.", r = "Win without a move in the lower half", one = true, ev = "lazy", give = {lives = 2}, items = ["kit:heart"]},
	{tab = "mastery", icon = "flask", n = "Mad Alchemist", t = "What happens if you mix these two?", r = "Rough stones for the board", give = {unlock = "new gems look"},
		items = ["i:flask", "i:flask", "i:flask", "i:flask", "i:flask", "i:flask", "i:flask", "i:flask", "i:flask", "i:flask"],
		evs = ["mix:rocket+rocket", "mix:bomb+rocket", "mix:orb+rocket", "mix:drill+rocket", "mix:bomb+bomb", "mix:bomb+orb", "mix:bomb+drill", "mix:orb+orb", "mix:drill+orb", "mix:drill+drill"]},
	{tab = "mastery", icon = "hands", n = "Bare Hands", t = "Who needs tools?", r = "A hard level without boosters", one = true, ev = "bare_hands", give = {lives = 3}, items = ["kit:heart"]},
	{tab = "mastery", icon = "bonfire", n = "On Fire", t = "Ten in a row. The mine is listening.", r = "Ten wins in a row", one = true, ev = "streak10", give = {boost = {pan = 3}}, items = ["res:res://assets/board/boosters/pan.png"]},
	{tab = "mastery", icon = "crystal", n = "Not a Scratch", t = "Out of the rock in one piece.", r = "A find without a single chip", one = true, ev = "clean_find", give = {geode = 1}, items = ["i:crystal"]},
	{tab = "mastery", icon = "scales", n = "Jackpot", t = "Someone will pay a fortune for that.", r = "A stone worth 6 000", one = true, ev = "jackpot", give = {coins = 1200}, items = ["kit:coin"]},

	{tab = "secrets", icon = "broken_heart", n = "What Have You Done", t = "Someone will buy it. Someone always does.", r = "Sold a legendary stone", one = true, hide = true, ev = "sold_legend", give = {coins = 300}, items = ["kit:coin"]},
	{tab = "secrets", icon = "cracked", n = "Butterfingers", t = "It was a nice stone. It was.", r = "A find dug out in pieces", one = true, hide = true, ev = "broken_find", give = {coins = 200}, items = ["i:cracked"]},
	{tab = "tales", icon = "mended", n = "Golden Joinery", t = "The break is part of its story now.", r = "Mended a broken stone with gold", one = true, ev = "mended", give = {coins = 350}, items = ["i:mended"]},
	{tab = "secrets", icon = "candle_song", icon_k = 1.45, n = "The Wax Choir", t = "They had been singing it all along.", r = "Lit the candles in the skull's own tune", one = true, hide = true, ev = "candle_song", give = {coins = 350}, items = ["i:candle_choir"]},
	{tab = "secrets", icon = "stared_down", icon_k = 1.25, n = "He Blinked First", t = "You stared it down.", r = "Out-stared the great eye of a skull with watching eyes", one = true, hide = true, ev = "stared_down", give = {coins = 350, geode = 1}, items = ["i:stared_down"]},
	{tab = "secrets", icon = "leo_paw", n = "Velvet Paws", t = "He let you count his stars.", r = "Found the stars of Leo in a lion's pelt without making it roar", one = true, hide = true, ev = "leo_calm", give = {coins = 350, geode = 1}, items = ["i:star_crystal"]},
	{tab = "secrets", icon = "needle_snap", n = "Death in a Needle", t = "He gathered himself. Slowly.", r = "Broke the needle that fell out of a deathless skull", one = true, hide = true, ev = "deathless_needle", give = {coins = 350}, items = ["i:egg_needle"]},
	{tab = "secrets", icon = "duster", n = "What Did You Expect?", t = "Fifteen shakes. Still a rock.", r = "Shook the dust off one find fifteen times", one = true, hide = true, ev = "duster", give = {coins = 50}, items = ["i:duster"]},
	{tab = "secrets", icon = "star_shaker", n = "Star Shaker", t = "You shook one loose.", r = "Whirled the sky till a star fell", one = true, hide = true, ev = "star_shaker", give = {coins = 350}, items = ["i:star_shaker"]},
	{tab = "secrets", icon = "cage", n = "Don't Poke the Bird", t = "She's working. Let her work.", r = "Ten taps on the canary's cage", one = true, hide = true, ev = "poke_bird", give = {coins = 200}, items = ["i:canary"]},
	{tab = "secrets", icon = "moon", n = "Night Shift", t = "Miners don't sleep. Apparently, neither do you.", r = "Played between midnight and four", one = true, hide = true, ev = "night", give = {lives = 2}, items = ["i:moon"]},
	{tab = "secrets", icon = "unlucky", n = "Unlucky Charm", t = "Legendary. Shattered. Legendarily shattered.", r = "A legendary find dug out Damaged", one = true, hide = true, ev = "unlucky", give = {geode = 1}, items = ["i:cracked"]},
	{tab = "secrets", icon = "old_gold", n = "Old Man's Gold", t = "He gave it to you. You sold it. He knows.", r = "Sold the old man's gift", one = true, hide = true, ev = "sold_gift", give = {coins = 50}, items = ["i:pyrite"]},
	{tab = "secrets", icon = "pet_rock", n = "Pet Rock", t = "You two have something special.", r = "Kept one single stone for thirty days", one = true, hide = true, ev = "pet_rock", give = {geode = 2}, items = ["i:crystal"]},
	{tab = "secrets", icon = "hoarder", n = "Hoarder", t = "Every drawer, every chest, every pocket.", r = "A hundred stones kept at once", one = true, hide = true, ev = "hoarder", give = {coins = 1800}, items = ["kit:coin"]},
	{tab = "secrets", icon = "second", n = "Second Thoughts", t = "Sold it. Missed it. Dug it up again.", r = "Find a species a minute after selling one", one = true, hide = true, ev = "second", give = {coins = 200}, items = ["kit:coin"]},
	{tab = "secrets", icon = "patience", n = "Patience", t = "It was worth the look.", r = "Look at a find for two minutes", one = true, hide = true, ev = "patience", give = {coins = 200}, items = ["kit:coin"]},
	{tab = "secrets", icon = "twins", n = "Déjà Vu", t = "Haven't we met?", r = "The same species three times in a row", one = true, hide = true, ev = "twins", give = {coins = 200}, items = ["i:twins"]},
]

## the scholar's word on the big ones, once she is met (StoryScene: [mood, line]); claimed, she says it
const SAY := {
	"Three Kingdoms": ["shock", "Copper, silver, gold - a crown for each. Someone ruled down there. Three someones."],
	"Where She Danced": ["curious", "Gold where every step landed. Grandmothers told of a girl of fire. I wrote it off as a fairy tale."],
	"Koschei's Secret": ["worry", "The needle. If the tale is right, his death is in your pocket. Don't drop it."],
	"Fool's Gold": ["smile", "Now you can tell them apart. Most miners never learn."],
	"The Mistress's Casket": ["calm", "Her loom, her spindle, her mantle... Seven of her own things. She keeps what she likes best for herself."],
	"Hopper": ["curious", "A stone grown around a stone grown around a stone. Patience is a mineral too."],
	"Pinned by Nature": ["smile", "Every wing on the bones. I'd pin them in a case, but they're already in one."],
	"Fairy Ring": ["worry", "They grow in a ring where no light reaches. Something feeds them. I'd rather not know what."],
	"A Rolling Stone": ["smile", "Moss, lichen, fronds, flowers. A garden that never saw the sun."],
	"Rock Garden": ["smile", "Violets in the scree, a lily in a crack. Give a seed a pinch of dust and it asks for nothing more."],
	"Once in a Blue Moon": ["shock", "Every living stone. They shouldn't exist - and here they are, on my table."],
	"Crystal Eyes": ["curious", "Calcite lenses. They looked at the sea through stone before anything had eyes like ours."],
	"Stuck in Time": ["calm", "Every one of them came for a drop of resin. Bad luck lasts forty million years."],
	"Wings in Amber": ["smile", "A morpho, still blue after forty million years. Nothing else down here keeps its colour so well."],
	"A Forest in a Drop": ["calm", "Acorns, a fern, a sprig of plum in flower. The resin kept the spring they fell in."],
	"Fifty Shades of Black": ["smile", "Volcanic glass in every mood. My brother called it all just 'black'."],
	"Dragon's Palette": ["shock", "Violet ammolite. I'd have bet my atlas it was a rumour."],
	"Frozen Bouquet": ["sad", "Flowers nobody will ever smell. Still, they're the prettiest thing in my atlas."],
	"The Stone Herbarium": ["calm", "A forest older than the dinosaurs, pressed flat between two pages of slate."],
	"Alas, Poor Yorick": ["worry", "Twelve kinds of skull. I'm not sure the barrow wanted them dug up."],
	"Noah's Ark": ["shock", "Sixteen beasts. Wolves, lions, a tyrant lizard... Whatever lived above these mines, it all ended up below."],
	"Spirits of the Wild": ["worry", "The bones remember being alive. I've stopped writing it off as the lamps."],
	"Birds of a Feather": ["smile", "Magpie, starling, pheasant, peacock, owl. A whole aviary, and not one of them sings."],
	"String of Pearls": ["smile", "Each sea paints its own. Now you have them all on one thread."],
	"Rainbow in a Cube": ["curious", "One mineral, every colour. Fluorite never makes up its mind."],
	"Paintbox": ["smile", "Not one of them looks like a crystal, and every one of them is. I had to redraw half my atlas."],
	"Pencil Case": ["curious", "One mineral, eight colours, sometimes three in a single crystal. It can't decide - and I love it for that."],
	"Body Snatchers": ["worry", "A mineral in another's shape. The first dissolved grain by grain and something else moved in. Nobody noticed for a million years."],
	"Old Friends": ["calm", "Find one and the other is never far. Miners knew that long before we had a word for it."],
	"Every Stone of the Hill": ["resolve", "Every kind the hill gives up. The old man's list is finished - mine isn't."],
	"Giant Slayer": ["resolve", "All of them. And still no sign of him. Keep digging."],
}

static var tab := "tales"
static var start_scroll := 0

var scroll: ScrollContainer
var list: VBoxContainer
var sticky: Control
var tabs_at := 0.0

## the genes a find carries, as the achievements count them: "fx:lava", "shroom:2", "fly:morpho", "genus:phacops",
## "ob:snowflake", "fire:blue", "bug:moth_luna", "sprig:leaf_oak", "quartz:flower_lotus", "plant:ginkgo", "pearl:golden", "pal:fluorite:3",
## "tr:moss", "acc:lichen"... Read from the genome alone (no meshes): cheap enough for every find
static func genes_of(s: Dictionary) -> Array:
	if s.has("astra"): return _astra_genes(s)
	var o := SPEC.of_stone(s)
	var g := SpecGenome.of(o)
	var out: Array = []
	var seed_v := maxi(1, int(o.get("seed", 1)))
	var sid := String(o.get("sid", ""))
	for f: String in SpecLegend.both(g): out.append("fx:" + f)   # (a pair counts as both its halves)
	# (10.12: and a pair of legends as itself — Better Together; "pair:" is the classic mineral pairs')
	if String(g.get("pair", "")) != "": out.append("lpair:" + String(g.pair))
	if int(g.shroom) >= 0: out.append("shroom:%d" % int(g.shroom))
	for t in s.get("traits", []): out.append("tr:" + String(t))
	# (the living sea floor's scans are their own: "sea:coral_red", SpecReef)
	for a in g.accents: out.append(("" if String(a).begins_with("sea:") else "acc:") + String(a))
	# (which flowers, where it grows any: SpecFlora)
	if (g.accents as Array).has("flowers"): out.append("flora:%d" % int(g.get("flora", 0)))
	var f: Dictionary = g.fossil
	match sid:
		"trilobite":
			out.append("genus:" + String(f.genus))
			for p in f.get("pearls", []): out.append("pearl:" + String(p.body))
		"obsidian": out.append("ob:" + String(f.kind))
		"ammonite":
			if float(f.get("nacre", 0.0)) > 0.0: out.append("fire:" + String(f.fire))
		"amber", "simetite", "flower_quartz":
			# (every model its own: the insects, the butterflies, the plants in amber; the flowers in quartz apart)
			if String(f.get("content", "")) == "insect": out.append("bug:" + String(f.bug))
			if f.has("sprig"): out.append(("quartz:" if sid == "flower_quartz" else "sprig:") + String(f.sprig))
		"fern": out.append("plant:" + String(f.plant))
		"petrified_wood":
			if f.get("fungi", false): out.append("shroom:4")    # honey fungus grows only on the wood    # honey fungus grows only on the wood
	if sid == "gold": out.append("gold:" + String(g.form))     # the Fire Maiden's gold: nugget, vein, tree
	# Hopper: fluorite's hopper crystals, stepped cube frames one inside the next
	if sid == "fluorite" and String(g.form) == "hopper": out.append("hopper:fluorite")
	# Glass Half Full: a crystal on a rock of its own mineral (quartz on quartzite, calcite on limestone...)
	if OWN_ROCK.has(sid) and String(g.rock) == String(OWN_ROCK[sid]): out.append("own:" + sid)
	# the butterflies, of any find (a skull's or a stone's)
	for k in g.get("fly_kinds", []):
		if not "fly:" + String(k) in out: out.append("fly:" + String(k))
	# an animal's skull: the bird its feathers came from ("feather:3" a peacock's), and "fledged" when they cloak three quarters of it
	if String(o.get("form", "")) == "skull" and String(o.get("beast", "")) != "":
		var sk_o := {}
		for k in SpecSkull.KEYS:
			if o.has(k): sk_o[k] = o[k]
		sk_o.fx = g.fx
		var sk := SpecSkull.genes(seed_v, sk_o)
		if String(sk.skin) == "feathers":
			out.append("feather:%d" % (int(sk.feather_pal) % 5))
			if float(sk.feather_k) >= 0.75: out.append("fledged")
	# a pseudomorph: who took the shape ("pseudo:malachite") and whose it was ("pseudo:gold:pyrite")
	var ps := String(g.get("pseudo", ""))
	if ps != "":
		out.append("pseudo:" + sid)
		out.append("pseudo:%s:%s" % [sid, ps])
	# an association: the pair, whichever is the host ("pair:gold+quartz"); a metal grown on the crystal itself ("perched:gold")
	var mate := String(g.get("assoc", ""))
	if mate != "":
		var pr: Array = [sid, mate]
		pr.sort()
		out.append("pair:%s+%s" % pr)
		if SpecLooks.perches(seed_v, mate, String(g.form), String(g.lustre)): out.append("perched:" + mate)
	var look := SpecLooks.of(sid)
	if look.has("palette"):
		var pal: Array = look.palette
		var ws: Array = []
		for i in pal.size(): ws.append([i, float(pal[i][2])])
		out.append("pal:%s:%d" % [sid, int(Stones.pick_w(ws, Rng32.new((seed_v * 1597334677 + 31) % 4294967296)))])
	# what the stone really grew, once a card of it was built (saw_grown): a growth its body had no room for is not
	# counted (a bare nugget is promised lichen and fronds by its genome, and grows none)
	var gr: Variant = (Save.d.get("grown", {}) as Dictionary).get(str(int(s.get("id", 0))))
	if gr is Array:
		out = out.filter(func(t: String) -> bool:
			var gid := _growth_id(t)
			return gid == "" or (gr as Array).has(gid))
	return out

## (21.12) Astra's stones: our genome from the seed knows nothing of them (a pink fluorite of hers read "Colourless").
## Their genes are what her stone grew — kept when its card is first built (saw_astra) — put in our tags.
const ASTRA_PAL := {"fluorite": {"Green": 0, "Violet": 1, "Blue": 2, "Honey": 3, "Clear": 4, "Wild rose": 5}}
const ASTRA_PLANT := ["fern", "fern", "fern", "fern", "ginkgo", "redwood", "horsetail", "palm", "annularia", "lepido"]   # (fern.gd HABITS)
const ASTRA_OB := {"obsidian_snow": "snowflake", "obsidian_mahogany": "mahogany", "irid": "rainbow", "obsidian_tears": "tears"}
const ASTRA_LIFE := {"life_moss": "tr:moss", "life_lichen": "acc:lichen", "life_ferns": "acc:fronds", "life_flowers": "acc:flowers"}
static func _astra_genes(s: Dictionary) -> Array:
	var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(s.get("id", 0))))
	if not rec is Dictionary: return []
	var tags := _record_tags(s, rec)
	if s.get("legend", false) and s.has("fx"): tags.append("fx:" + String(s.fx))   # (30.12: her legends in the game)
	return tags

## does an achievement collect this gene of her stone (AstraSpecies.rank)
static func collects(s: Dictionary, key: String, name: String) -> bool:
	if s.get("astra", "") == "trilobite" and key in ["trilo_pair", "trilo_roll", "trilo_arch", "trilo_split"]: return true
	return _record_tags(s, {key: name}).any(func(t: String) -> bool: return tracked().has(t))

const EYES_WAS := ["elrathia", "phacops", "asaphus", "dicranurus", "walliserops", "isotelus"]
const EYES := ["slab", "free", "nursery", "enrolled", "rising", "split_nodule"]

# Retain the old first finds, even after sale. Never replace a newer first specimen.
static func port_eyes(d: Dictionary) -> void:
	for i in EYES.size():
		var old := "genus:" + String(EYES_WAS[i])
		var tag := "trilobite:" + String(EYES[i])
		if old in d.genes or d.gfirst.has(old):
			if not tag in d.genes: d.genes.append(tag)
			if d.gfirst.has(old) and not d.gfirst.has(tag): d.gfirst[tag] = d.gfirst[old].duplicate(true)

static func _record_tags(s: Dictionary, rec: Dictionary) -> Array:
	var sid := String(s.get("sid", ""))
	var traits := {}
	for t: Dictionary in Data.TRAITS: traits[String(t.id)] = true
	var pal: Dictionary = ASTRA_PAL.get(sid, {})
	var out: Array = []
	if s.get("form", "") != "skull":
		match sid:
			"amber":
				var tag: String = (load("res://scripts/astra/amber.gd") as GDScript).call("collection_tag", rec)
				if not tag.is_empty(): out.append(tag)
			"ammonite":
				var fire := String(rec.get("_fire", ""))
				if fire.is_empty() and rec.has("ammolite"):
					fire = String(rec.ammolite).get_slice(" · ", 1).get_slice(" ", 0).to_lower()
				if fire in ["red", "green", "blue", "violet"]: out.append("fire:" + fire)
			"trilobite":
				if rec.get("_layout", "") in EYES: out.append("trilobite:" + String(rec._layout))
	for k: String in rec:
		if k.begins_with("_") or Stones.astra_plain(sid, k): continue
		var nm := String(rec[k])
		if sid == "obsidian" and ASTRA_OB.has(k): out.append("ob:" + String(ASTRA_OB[k]))   # (Fifty Shades of Black)
		if k == "planet": out.append("planet:" + nm)
		elif pal.has(nm): out.append("pal:%s:%d" % [sid, int(pal[nm])])
		elif ASTRA_LIFE.has(k): out.append(String(ASTRA_LIFE[k]))
		elif traits.has(k) or k == "living_tide": out.append("tr:" + k)   # (gold's film till 22.12: a gene of The Odd One as it was)
		elif k == "pseudo":   # ("azurite-shaped": Body Snatchers)
			out.append("pseudo:" + sid)
			out.append("pseudo:%s:%s" % [sid, nm.trim_suffix("-shaped").to_lower()])
		elif AstraSpecies.HOPPERS.has(k): out.append("hopper:" + sid)
		elif AstraSpecies.MISTRESS.has(k): out.append("mistress:" + String(AstraSpecies.MISTRESS[k]))
		elif SpecGenome.ACC_N.has(k): out.append("acc:" + k)                      # (crust, … — A Rolling Stone)
		elif Data.SP.has(k) and k != sid and not traits.has(k) and not k in ["morion", "smoky", "amber"]:                                         # (a companion: Old Friends, Matchmaker)
			var pr: Array = [sid, k]
			pr.sort()
			out.append("pair:%s+%s" % pr)
	if sid == "obsidian" and not rec.keys().any(func(k: String) -> bool: return ASTRA_OB.has(k)): out.append("ob:black")
	if sid == "fern" and s.has("astra"):   # (The Stone Herbarium: which plant, by her seed)
		out.append("plant:" + ASTRA_PLANT[int((load("res://scripts/astra/fern.gd") as GDScript).call("recipe", int(s.get("astra_seed", s.get("id", 0)))).plan.x)])
	# what our life layer grew on it — which flower, which mushroom, which butterfly: by its seed, as the bridge picks
	# them (life_plants.gd, life_flight.gd) — Rock Garden, Fairy Ring, Pinned by Nature
	var sd := int(s.get("astra_seed", s.get("id", 0)))
	var home := Nature.area_of(sid)
	if home >= 0:
		if rec.has("life_flowers"): out.append("flora:%d" % Nature.flower(home, sd))
		if rec.has("life_mushrooms"): out.append("shroom:%d" % Nature.mushroom(home, sd))
	for k: String in rec:
		if k.begins_with("life_fly_"): out.append("fly:" + k.trim_prefix("life_fly_"))
	# a skull: the bird its feathers came from, three quarters cloaked, crystals in its jaws (Birds of a Feather,
	# Fully Fledged, Bite Down)
	if rec.has("_feather_pal"):
		out.append("feather:%d" % (int(rec._feather_pal) % 5))
		if float(rec.get("_feather_k", 0.0)) >= 0.75: out.append("fledged")
	if rec.get("_maw", false): out.append("acc:sk_maw")
	# her tufts by form (A Rolling Stone): fan — golden strands, needles, puff — fibre puffs
	for f in rec.get("_tufts", []):
		var acc := String({"fan": "acc:straw", "needles": "acc:needles", "puff": "acc:pompom"}.get(String(f), ""))
		if acc != "" and not acc in out: out.append(acc)
	# a crystal on a rock of its own kind (Glass Half Full) — her rocks (21.12)
	if String(rec.get("_rock", "")) in AstraSpecies.own_rock(sid): out.append("own:" + sid)
	# gold grown with another mineral's crystal (Midas Touch); The Fool Was Right — find_marks
	if rec.has("_form"): out.append("gold:" + String(rec._form))   # (Where She Danced)
	if sid == "gold":
		if out.any(func(t: String) -> bool: return t.begins_with("pair:")): out.append("perched:gold")
	return out

## (21.12) an Astra stone is built for the first time: what it grew becomes its genes (once) — the chips' names, and for
## a skull its feathers and its crystal-filled jaws — and they count for the collections as a find's do (Save.note_find)
static func saw_astra(s: Dictionary, root: Node3D) -> bool:
	if root == null or not s.has("id") or int(s.id) == 0: return false
	if not String(s.get("cut", "")) in ["", "broken"]: return false   # (a gem has none of them on it: what the stone had stays known)
	if not Save.d.has("astra_g"): Save.d.astra_g = {}
	var key := str(int(s.id))
	var had: Variant = (Save.d.astra_g as Dictionary).get(key)
	var cove: bool = s.sid in ["ammonite", "trilobite", "amber"] and s.get("form", "") != "skull"
	var version := 6 if cove else 5
	if had is Dictionary and int((had as Dictionary).get("_seen", 0)) >= version: return false
	var an: Dictionary = root.get_meta("astra_genes", {})
	var grown: Dictionary = root.get_meta("grown", {})
	var rec := {}
	for id: String in an:
		if grown.has(id) or grown.is_empty(): rec[id] = String(an[id])
	var sk: Dictionary = root.get_meta("skull_genes", {})
	if sk.has("feather_pal"): rec["_feather_pal"] = int(sk.feather_pal)
	if sk.has("feather_k"): rec["_feather_k"] = float(sk.feather_k)
	if bool(sk.get("maw", false)): rec["_maw"] = true
	# (her metas for the collections: which tufts grew, what the rock is made of)
	if root.has_meta("astra_tint"): rec["_tint"] = String(root.get_meta("astra_tint"))
	if root.has_meta("tuft_forms"): rec["_tufts"] = (root.get_meta("tuft_forms") as Array).duplicate()
	if root.has_meta("rock_mineral"): rec["_rock"] = String(root.get_meta("rock_mineral"))
	# (22.12: the card's stage did not pass these metas on — SpecStudio.seat — so a stone seen before lacks its rock, its
	# tufts' forms, its skull's feathers and jaws, its colour: they are added once; its genes and its price stay)
	# (2: and its genes read again by the table agreed 22.12 — a coloured core is no Phantom, metals have no Anomaly)
	# (3: its butterflies by kind)
	# (4: a skull's crown, sockets and teeth by name — King, Prince)
	# (5: how gold grew, the names reviewed)
	rec["_seen"] = version
	if cove and s.sid == "trilobite": rec._layout = String(root.get_meta("composition", ""))
	if cove and s.sid == "ammonite": rec._fire = String(root.get_meta("fire", ""))
	if String(s.sid) == "gold" and AstraSpecies.GOLD_FORMS.has(String(root.get_meta("composition", ""))):
		rec["_form"] = String(AstraSpecies.GOLD_FORMS[String(root.get_meta("composition"))])
	if had is Dictionary:
		for id: String in had:
			if id.begins_with("_") and not rec.has(id): rec[id] = (had as Dictionary)[id]
	Save.d.astra_g[key] = rec
	_gof.erase(int(s.id))
	_kept = {}
	# its genes count now (at the find they were not known yet): as Save.note_find does
	if not s.get("test", false) or Save.d.get("adm_count", false):
		if String(s.get("form", "")) != "skull": Save.note_genes(String(s.sid), rec)
		var gs := genes_of(s)
		for t in gs:
			if not (Save.d.genes as Array).has(t):
				Save.d.genes.append(t)
				if String(t).begins_with("pair:"): Save.d.aw_ev.pairs = int(Save.d.aw_ev.get("pairs", 0)) + 1   # (Matchmaker)
			if not (Save.d.gfirst as Dictionary).has(t): Save.d.gfirst[t] = summary(s, int(s.get("area", 0)), int(s.get("dl", 0)))
		for mk in find_marks(s, gs):
			if String(mk) in ["maw", "fledged", "perched_gold", "gold_pyrite"]: once(String(mk))
	Save.persist()
	return not had is Dictionary

## the id a gene's growth is marked by on the built stone (SpecimenBuilder "grown"), for the genes that may fail to
## grow: traits, the shared growths, butterflies, mushrooms ("" — part of the body, always there)
static func _growth_id(t: String) -> String:
	if t.begins_with("tr:"): return t.substr(3)
	if t.begins_with("fly:"): return "fly_" + t.substr(4)
	if t.begins_with("shroom:") and t != "shroom:4": return "mushrooms"
	if t.begins_with("flora:"): return "flowers"
	if t.begins_with("sea:"): return t
	if t.begins_with("acc:") and t.substr(4) in ODD_ACC: return t.substr(4)
	return ""

## a card of the stone was built (Reveal.stone_card): what grew on it is kept (Save.d.grown), and a gene it was
## counted for at its finding but never grew is taken back — unless another kept stone shows it; the events it
## alone brought (eight genes, overgrown) too, if not claimed
static func saw_grown(s: Dictionary, grown: Dictionary) -> void:
	if not s.has("id") or int(s.id) == 0: return
	var id := int(s.id)
	var key := str(id)
	if not Save.d.has("grown"): Save.d.grown = {}
	if (Save.d.grown as Dictionary).has(key): return
	var before := genes_of(s)
	var marks0 := find_marks(s, before)
	Save.d.grown[key] = grown.keys()
	_gof.erase(id)
	_kept = {}
	var after := genes_of(s)
	var marks1 := find_marks(s, after)
	for t: String in before:
		if after.has(t): continue
		var first: Dictionary = (Save.d.gfirst as Dictionary).get(t, {})
		if not first.is_empty() and int(first.get("id", -1)) != id: continue
		var other: Dictionary = {}
		for o in Save.d.coll:
			if int(o.get("id", 0)) != id and genes_of(o).has(t):
				other = o
				break
		if other.is_empty():
			Save.d.genes.erase(t)
			Save.d.gfirst.erase(t)
		else:
			Save.d.gfirst[t] = summary(other, int(other.get("area", 0)), int(other.get("dl", 0)))
	for m: String in marks0:
		if not marks1.has(m) and n(m) == 1 and not _claimed_by(m): Save.d.aw_ev.erase(m)
	Save.persist()

## whether an achievement of this event was claimed already (then it stays)
static func _claimed_by(ev: String) -> bool:
	for e: Dictionary in LIST:
		if String(e.get("ev", "")) == ev and (Save.d.aw_got as Array).has(String(e.n)): return true
	return false

## the achievements a find brings by itself (Save.note_find): eight genes, a crystal on its own rock, butterflies on a
## burning skull, a find overgrown — read from its genes and genome, no meshes
## The Odd One counts only the genes a find gets by chance and shows as such — its traits, a legend, fungi, butterflies
## and the growths any find may carry; not what the species' body is made of (an ammonite's nacre and sutures, a
## fulgurite's sand and glass, a wood's bark and rings) nor its variety (genus, palette, fire colour)
const ODD_ACC := ["pompom", "straw", "lichen", "needles", "crust", "dust", "inkspots", "clouds", "fronds", "flowers",
	"celestine", "sulphur", "orpiment", "rockcrystal", "barite", "lilies", "moss"]
const ODD_N := 7   # (22.12: 8 till then; most of Astra's species carry seven at most)
static func odd_genes(gs: Array) -> Array:
	return gs.filter(func(t: String) -> bool:
		if t.begins_with("tr:") and t.substr(3) in Stones.NO_GENE: return false
		if t.begins_with("tr:") or t.begins_with("fx:") or t.begins_with("shroom:") or t.begins_with("fly:"): return true
		return t.begins_with("acc:") and t.trim_prefix("acc:") in ODD_ACC)

const OWN_ROCK := {selenite = "gypsum", calcite = "limestone", quartz = "quartzite", amethyst = "quartzite", smoky = "quartzite"}
static func find_marks(s: Dictionary, gs: Array) -> Array:
	var out: Array = []
	if odd_genes(gs).size() >= ODD_N: out.append("five_genes")
	var sid := String(s.get("sid", ""))
	if gs.has("fx:yaga") and gs.any(func(t: String) -> bool: return t.begins_with("fly:")): out.append("moth_flame")
	var moss := gs.has("tr:moss") or gs.has("acc:moss") or gs.has("acc:lichen")
	if moss and gs.any(func(t: String) -> bool: return t.begins_with("shroom:")) and gs.has("acc:flowers"): out.append("overgrown")
	if gs.has("acc:sk_maw"): out.append("maw")
	if gs.has("fledged"): out.append("fledged")
	if gs.has("acc:tm_slice"): out.append("tm_slice")
	if gs.has("pseudo:gold:pyrite"): out.append("gold_pyrite")
	# (21.12, Astra's gold) real gold found while the old man's pyrite is still kept
	elif s.has("astra") and String(s.get("sid", "")) == "gold" and (Save.d.coll as Array).any(func(o: Dictionary) -> bool: return Save.is_gift(o)):
		out.append("gold_pyrite")
	if gs.has("perched:gold"): out.append("perched_gold")
	if gs.any(func(t: String) -> bool: return t.begins_with("lpair:")): out.append("legend_pair")
	return out

## the luck of the collector: a collection begun is never left to the dice alone. Every find that brings nothing new to
## a collection already begun (one piece in hand, not finished) counts a miss (Save.d.aw_ev.pity, note_pity); after
## PITY misses the next find on the board is chosen among the mine's own rolls (same mine, same depth, PITY_MS at
## most) for one that brings a missing piece (pity_roll) — so the rare pieces come, but only from where they live,
## and never a legendary (the living effects stay a jackpot)
static var PITY := 6   # (a var: tests/award_pity tries others, pity_n=N)
const PITY_MS := 200
const PITY_TRIES := 400

## the pieces still missing from the collections begun: "g:<gene tag>" or "sp:<atlas id>" -> true
static func wanted() -> Dictionary:
	var out := {}
	for e: Dictionary in LIST:
		if e.get("one", false) or e.has("evs") or e.get("lords", false): continue
		if not (e.has("tags") or e.get("legends", false) or e.has("items")): continue
		var got := _got(e)
		var have := got.filter(func(x: Array) -> bool: return bool(x[1])).size()
		if have == 0 or have >= got.size(): continue
		for x: Array in got:
			var it := String(x[0])
			if not bool(x[1]) and (it.begins_with("g:") or it.begins_with("sp:")): out[it] = true
	return out

## the wanted pieces a find brings
static func brought(s: Dictionary, want: Dictionary, gs: Array = []) -> Array:
	var out: Array = []
	if want.is_empty(): return out
	if want.has("sp:" + Stones.atlas_id(s)): out.append("sp:" + Stones.atlas_id(s))
	for t in (gs if gs.size() else genes_of(s)):
		if want.has("g:" + String(t)): out.append("g:" + String(t))
	return out

static func brings(s: Dictionary, want: Dictionary, gs: Array = []) -> bool:
	return brought(s, want, gs).size() > 0

## a find noted (Save.note_find, before its genes are kept): a miss for the collector's luck, or the count starts again
static func note_pity(s: Dictionary, gs: Array) -> void:
	var want := wanted()
	if want.is_empty() or brings(s, want, gs): Save.d.aw_ev.pity = 0
	else: Save.d.aw_ev.pity = int((Save.d.aw_ev as Dictionary).get("pity", 0)) + 1

## the find on the board, once the misses have run out: of the mine's rolls (a fresh id each) in PITY_MS, one that
## brings the piece that turned up least among them — the rare ones get their turn, not only a common skull — or the
## one rolled if none brings anything (the count stays, the next find tries again)
static func pity_roll(stone: Dictionary, area: int, luck: float, dl: int) -> Dictionary:
	if int((Save.d.aw_ev as Dictionary).get("pity", 0)) < PITY: return stone
	if bool(stone.get("legend", false)): return stone   # (a legendary — the dice's or the hundredth level's — is kept)
	var want := wanted()
	if want.is_empty() or brings(stone, want): return stone
	var t0 := Time.get_ticks_msec()
	var seen := {}       # piece -> how many rolls brought it
	var cands: Array = []
	for i in PITY_TRIES:
		if Time.get_ticks_msec() - t0 > PITY_MS: break
		var st := Stones.roll(Save.next_uid(), area, luck, dl)
		# (never a legendary: those stay the dice's own jackpot)
		if bool(st.get("legend", false)): continue
		var br := brought(st, want)
		if br.is_empty(): continue
		for t in br: seen[t] = int(seen.get(t, 0)) + 1
		cands.append([st, br])
	var best: Dictionary = stone
	var bk := 1 << 30
	for c: Array in cands:
		for t in c[1]:
			if int(seen[t]) < bk:
				bk = int(seen[t])
				best = c[0]
	return best

## what is kept of a find to show it again (the same fields as the atlas's best): enough to build it and to tell
## whether it is still in the inventory (id)
static func summary(s: Dictionary, a: int, dl: int) -> Dictionary:
	# (18.11: the whole find — its integrity, a beast's genes, whatever was pinned on it — not a list of fields)
	var b: Dictionary = s.duplicate(true)
	b.kind = s.get("kind", "crystal")
	b.traits = s.get("traits", [])
	b.legend = s.get("legend", false)
	b.area = a
	b.dl = dl
	return b

## for each gene, the finest stone that shows it among those kept now (tag -> the stone); built once a render
static var _kept: Dictionary = {}

## the genes the achievements' collections show (tag -> its name there), as _got lists them
static var _tracked: Dictionary = {}
static func tracked() -> Dictionary:
	if _tracked.is_empty():
		for e: Dictionary in LIST:
			if not (e.has("tags") or e.get("legends", false)): continue
			var tags: Array = e.tags if e.has("tags") else SpecLegend.kinds().map(func(k: String) -> String: return "fx:" + k)
			var names: Array = e.names if e.has("names") else SpecLegend.kinds().map(func(k: String) -> String: return String(SpecLegend.FX_N[k]).capitalize())
			for i in tags.size(): _tracked[String(tags[i])] = String(names[i]) if i < names.size() else String(tags[i])
		# (a fulgurite's living lightning is the same effect: its last example kept as the crystal's is)
		for k: String in SpecLegend.SAME:
			if not _tracked.has("fx:" + k): _tracked["fx:" + k] = String(SpecLegend.FX_N[k]).capitalize()
	return _tracked

## (23.12) the genes a kept stone can be SHOWN by now. genes_of is what it was found with, and that counts for the achievements
## for good; a gem cut from it left its mushrooms, moss and rock at the wheel: it shows only what is seen through its facets —
## the genes its own card names (Stones.gem_inner) — and is no last example, picture or keeper of the rest
static func shows(s: Dictionary) -> Array:
	if String(s.get("cut", "")) in ["", "broken"]: return genes_of(s)
	if String(s.get("form", "")) == "skull": return []   # (the old cutting table makes a plain gem of it)
	if s.has("astra"): return _record_tags(s, Stones.gem_inner(s)) if s.has("facets") else []
	return genes_of(s).filter(func(t: String) -> bool:
		if t.get_slice(":", 0) in ["shroom", "flora", "fly", "own", "pair", "perched", "sea"] or t in ["tr:moss", "tr:coral", "tr:silver", "tr:druzy", "tr:bubbles"]: return false
		return not (t.begins_with("acc:") and t.substr(4) in ODD_ACC and not t in ["acc:inkspots", "acc:clouds"]))

## worked out once per stone, and again once it is cut (genes_of builds its genome)
static var _gof: Dictionary = {}
static func _shows_cached(s: Dictionary) -> Array:
	var id := int(s.get("id", 0))
	var cut := String(s.get("cut", ""))
	if not _gof.has(id) or String(_gof[id][0]) != cut: _gof[id] = [cut, shows(s)]
	return _gof[id][1]

## the achievements' genes that no kept stone would show once this one is cut (the question before the wheel: Museum)
static func lost_by_cut(s: Dictionary) -> PackedStringArray:
	var gem := s.duplicate()
	gem.cut = "brilliant"
	if Lapidary.can_cut(s): gem.facets = []
	var stay := shows(gem)
	return last_genes(s, stay)

## ids of the stones that keep an achievement's gene in the inventory (selling duplicates leaves them): a gene that a
## stone staying anyway shows (`safe`: ids — the best of its species, legendary, cut…) needs no other; otherwise the
## finest stone with it stays
static func keepers(safe: Dictionary = {}) -> Dictionary:
	var best := {}
	var covered := {}
	var tr := tracked()
	for o in Save.d.coll:
		for t in _shows_cached(o):
			if not tr.has(t): continue
			if safe.has(int(o.get("id", 0))): covered[t] = true
			elif not best.has(t) or int(o.value) > int(best[t].value): best[t] = o
	var out := {}
	for t in best:
		if not covered.has(t): out[int(best[t].id)] = true
	return out

## the genes an achievement shows that no other kept stone has: sold, the achievement's picture of them turns grey.
## The card hangs a green ribbon for it (RecordRibbon, last_of), names them, and Sell warns.
static func last_genes(s: Dictionary, but: Array = []) -> PackedStringArray:
	var out := PackedStringArray()
	if not s.has("id"): return out
	var mine := int(s.id)
	var kept := false
	for o in Save.d.coll:
		if int(o.get("id", 0)) == mine: kept = true
	if not kept: return out
	var tr := tracked()
	for t in _shows_cached(s):
		if not tr.has(t) or but.has(t): continue
		var other := false
		for o in Save.d.coll:
			if int(o.get("id", 0)) != mine and _shows_cached(o).has(t):
				other = true
				break
		# (a pseudomorph by the stone itself, "Chrysocolla, cuprite-shaped": the achievement's own line, "Chrysocolla",
		# read as the species)
		var nm := String(tr[t])
		if t.begins_with("pseudo:"):
			for g2: String in _shows_cached(s):
				if g2.begins_with(t + ":"):
					nm = "%s, %s-shaped" % [String(Data.SP[t.substr(7)].n), String(Data.SP[g2.substr(t.length() + 1)].n).to_lower()]
		if not other and not out.has(nm): out.append(nm)
	return out

static func kept_best() -> Dictionary:
	if _kept.is_empty():
		_kept = {none = true}
		for s in Save.d.coll:
			for t in _shows_cached(s):
				if not _kept.has(t) or int(s.value) > int(_kept[t].value): _kept[t] = s
	return _kept

## the stone a found item is shown by: [summary, kept now]. A gene: the finest kept stone that shows it, else the
## last one with it that was sold (grey, as the atlas greys a species whose best stone was sold); a species: the atlas's best
func _shown(item: String) -> Array:
	if item.begins_with("g:"):
		var tag := item.trim_prefix("g:")
		var k: Dictionary = kept_best()
		# (living lightning: shown by any of its bodies)
		var alts := [tag]
		for kk: String in SpecLegend.SAME:
			if "fx:" + String(SpecLegend.SAME[kk]) == tag: alts.append("fx:" + kk)
		for t: String in alts:
			if k.has(t):
				var s: Dictionary = k[t]
				return [summary(s, int(s.get("area", 0)), int(s.get("dl", 0))), true]
		for t: String in alts:
			var f: Dictionary = (Save.d.get("gfirst", {}) as Dictionary).get(t, {})
			if not f.is_empty(): return [f, false]
		return [{}, false]
	if item.begins_with("sp:"):
		var id := item.trim_prefix("sp:")
		return [(Save.d.atlas.get(id, {}) as Dictionary).get("best", {}), Atlas.best_kept(id)]
	return [{}, true]

## the genes of every find kept before the achievements came: read once (gver 3: the first finds as summaries,
## so a tap can open their card)
static func backfill() -> void:
	if int(Save.d.get("gver", 0)) >= 14: return
	_by_mine()
	# (gver 13: the Mistress's things, the hoppers and gold's ways of growing, off the records of Astra's stones already kept)
	for s: Dictionary in Save.d.coll:
		var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(s.get("id", 0))))
		if String(s.get("sid", "")) != "gold" or String(s.get("form", "")) == "skull" or not rec is Dictionary or rec.has("_form"): continue
		var tr: Dictionary = (load("res://scripts/astra/gold.gd") as GDScript).call("traits", int(s.get("astra_seed", s.get("id", 0))))
		rec["_form"] = ["dendrite", "leaf", "wire", "crystal", "nugget", "vein"][int(tr.habit)]
		if tr.hopper and not rec.has("hopper"): rec["hopper"] = "Hopper"
	var seen: Array = Save.d.get("genes", [])
	var first: Dictionary = Save.d.get("gfirst", {})
	for s in Save.d.coll:
		for t in genes_of(s):
			if not seen.has(t): seen.append(t)
			if not first.has(t) or not (first[t] as Dictionary).has("value"):
				first[t] = summary(s, int(s.get("area", 0)), int(s.get("dl", 0)))
	Save.d.genes = seen
	Save.d.gfirst = first
	# (gver 6: the marks a kept find brings by itself — the beasts' ones came after the first finds)
	for s in Save.d.coll:
		for mk in find_marks(s, genes_of(s)):
			if String(mk) in ["maw", "fledged", "tm_slice", "gold_pyrite", "perched_gold"]: once(String(mk))
	# (gver 7: pseudomorphs and pairs; the pairs seen so far, counted for Matchmaker)
	Save.d.aw_ev.pairs = seen.filter(func(t: String) -> bool: return t.begins_with("pair:")).size()
	# (gver 8: hopper fluorite for Matryoshka; gver 9: the kinds of flowers for Rock Garden; gver 10: every model held
	# in amber and quartz — bug:, sprig:, quartz:; gver 11: the living sea floor — sea:; gver 12: its small fish)
	Awards.port_eyes(Save.d)
	Save.d.gver = 14
	Save.persist()

## (gver 14, 24.12) the flowers, mushrooms and butterflies are of the find's mine now (Nature): what was collected of them
## before is forgotten and read again off the stones kept, and the records of Astra's stones say what grows on them now
static func _by_mine() -> void:
	var gone := func(t: String) -> bool: return t.get_slice(":", 0) in ["flora", "shroom", "fly"]
	Save.d.genes = (Save.d.get("genes", []) as Array).filter(func(t: String) -> bool: return not gone.call(t))
	var first: Dictionary = Save.d.get("gfirst", {})
	for t: String in first.keys():
		if gone.call(t): first.erase(t)
	var OL := load("res://scripts/astra/our_life.gd") as GDScript
	var Flight := load("res://scripts/astra/life_flight.gd") as GDScript
	for s: Dictionary in Save.d.coll:
		var rec: Variant = (Save.d.get("astra_g", {}) as Dictionary).get(str(int(s.get("id", 0))))
		var home := Nature.area_of(String(s.get("sid", "")))
		if not rec is Dictionary or home < 0: continue
		var r := rec as Dictionary
		var sd := int(s.get("astra_seed", s.get("id", 0)))
		if r.has("life_flowers"): r.life_flowers = OL.call("kind_name", "flowers", sd, home)
		if r.has("life_mushrooms"): r.life_mushrooms = OL.call("kind_name", "mushrooms", sd, home)
		var flew := false
		for k: String in r.keys():
			if k.begins_with("life_fly_") or k == "life_butterflies":
				r.erase(k)
				flew = true
		if not flew: continue
		var many := {}
		for k: String in Flight.call("flock", sd, home): many[k] = int(many.get(k, 0)) + 1
		for k: String in many: r["life_fly_" + k] = UI.sentence(SpecButterfly.label(k, many[k]))

## one award's sheet alone, over another screen (the mine screen's medallions, AwardsRail): no list behind it.
## closed: the sheet went (claimed or not); the host lays itself out again
signal closed
var only_sheet := false

static func sheet_over(host: Control, e: Dictionary, bar: Control) -> Awards:
	var aw := Awards.new()
	aw.only_sheet = true
	aw._bar = bar
	aw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(aw)
	aw._sheet(e)
	return aw

var over_cabinet := false

func _ready() -> void:
	size = get_viewport_rect().size
	if only_sheet: return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("atab="): tab = a.substr(5)    # for a look: `-- screen=awards atab=coll`
	backfill()
	if not over_cabinet:
		var bg := Atlas.SlateBg.new()
		bg.size = size
		bg.name = "Bg"
		add_child(bg)
	render()

var _bar: Control

func render() -> void:
	_kept = {}
	var keep := scroll.scroll_vertical if scroll else 0
	for ch in get_children():
		if ch.name != "Bg": ch.queue_free()
	var root := VBoxContainer.new()
	root.size = size
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var done := 0
	for e in LIST: if _state(e) in ["done", "ready"]: done += 1
	var under := Chrome.list_under_bar(self, root, SIDE, Kit.head_plate("Awards", "%d of %d" % [done, LIST.size()]), func(): go.emit("museum"))
	scroll = under.scroll
	_bar = under.bar
	root.add_child(Chrome.nav_bar("museum", func(id: String): go.emit(id)))
	var m: MarginContainer = under.box
	m.add_theme_constant_override("margin_bottom", 18)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	m.add_child(list)
	var w := size.x - SIDE * 2
	# no "almost there" block (it fought the title and the tabs, 8.11): inside a tab the strips go ready first, then
	# the nearest to done, the sealed ones at the end; an opened pass is played from its sheet
	var tb := _tabs(w)
	list.add_child(tb)
	var rows: Array = []
	for e in LIST:
		if String(e.tab) != tab: continue
		var c := _count(e)
		var k: float = {ready = 3.0, open = 1.0 + float(c.x) / maxf(1.0, c.y), hidden = 0.5, done = 0.0}[_state(e)]
		rows.append([k, rows.size(), e])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	for r in rows: list.add_child(_strip(r[2], w))
	# the tabs stick under the top bar once they would scroll away
	sticky = _tabs(w)
	sticky.position = Vector2(SIDE, float(under.top))
	sticky.visible = false
	add_child(sticky)
	# (the parchment is light: behind the stuck tabs it has to go into the dark, or it shows in every gap between them)
	var dark := TextureRect.new()
	dark.texture = (under.shade as TextureRect).texture.duplicate(true)
	var dg: Gradient = (dark.texture as GradientTexture2D).gradient
	dg.set_color(0, Color(0.03, 0.025, 0.02, 0.97))
	dg.set_color(1, Color(0.03, 0.025, 0.02, 0.95))
	dg.set_offset(1, 0.84)
	dg.set_color(2, Color(0.03, 0.025, 0.02, 0.0))
	dark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.size = Vector2(size.x, float(under.top) + 92.0)
	dark.visible = false
	add_child(dark)
	move_child(dark, (under.shade as Control).get_index())
	await get_tree().process_frame
	if not is_instance_valid(tb): return
	# how far the list goes before its own tabs reach the stuck ones' place: there the two swap, never both on show
	# (24.12, the user: a second row of tabs peeped out behind the stuck one)
	var gap := maxf(0.0, tb.global_position.y - global_position.y + scroll.scroll_vertical - float(under.top))
	scroll.get_v_scroll_bar().value_changed.connect(func(v: float):
		var stuck := v > gap
		sticky.visible = stuck
		tb.modulate.a = 0.0 if stuck else 1.0
		dark.visible = stuck
		dark.modulate.a = clampf((v - gap) / 20.0, 0.0, 1.0))
	scroll.scroll_vertical = keep if keep > 0 else start_scroll   # (start_scroll: the test key aw_scroll=N)

func _label(t: String) -> Control:
	var c := CenterContainer.new()
	c.custom_minimum_size = Vector2(0, 30)
	c.add_child(Kit.title_plate(t))
	return c

# ---------------------------------------------------------------- progress

## how many of the items are in hand. Where the save itself knows (genes, the atlas, bosses beaten) it is read from
## there; the rest are events the game marks as they happen (Awards.mark: the board, the fights, the mine screens)
static func _got(e: Dictionary) -> Array:
	# a collection of genes: seen on any find ever kept (Save.d.genes, filled by Save.note_find)
	if e.has("tags") or e.get("legends", false):
		var tags: Array = e.tags if e.has("tags") else SpecLegend.kinds().map(func(k: String) -> String: return "fx:" + k)
		var names: Array = e.names if e.has("names") else SpecLegend.kinds().map(func(k: String) -> String: return String(SpecLegend.FX_N[k]).capitalize())
		var seen: Array = Save.d.get("genes", [])
		var out: Array = []
		for i in tags.size():
			# (the living stones: living lightning seen in any of its bodies — a crystal, a fulgurite, a beast's horns)
			var got := seen.has(tags[i]) or (not e.has("tags") and SpecLegend.SAME.keys().any(func(k: String) -> bool: return SpecLegend.SAME[k] == String(tags[i]).trim_prefix("fx:") and seen.has("fx:" + k)))
			out.append(["g:" + String(tags[i]), got, String(e.icon), String(names[i])])
		return out
	var items: Array = e.items
	if e.get("lords", false):
		# every boss that exists, beaten at its worst
		var out: Array = []
		for a in Data.AREAS.size():
			if (Data.AREAS[a].get("boss", {}) as Dictionary).is_empty(): continue
			out.append(["i:" + String(BOSS_ICON.get(String(Data.AREAS[a].boss.get("id", "")), "axe_crown")), tier_of(a) >= TIERS])
		return out
	if items.size() == 1 and String(items[0]).begins_with("mine:"):
		var a := int(String(items[0]).trim_prefix("mine:"))
		items = []
		for id in Data.AREAS[a].pool: items.append("sp:" + String(id))
	var has: Array = []
	for i in items.size():
		var s := String(items[i])
		var ok := false
		if e.get("one", false):
			if e.has("boss"): ok = _won(int(e.boss))
			elif e.has("legend"):
				for id in Data.AREAS[int(e.legend)].pool:
					if Save.d.atlas.has(id) and bool(Save.d.atlas[id].get("legend", false)): ok = true
			else: ok = n(String(e.get("ev", ""))) >= int(e.get("need", 1))
		elif e.has("evs"):
			ok = n(String(e.evs[i])) > 0
		elif s.begins_with("sp:"):
			ok = Save.d.atlas.has(s.trim_prefix("sp:"))
		has.append([s, ok])
	return has

static func _count(e: Dictionary) -> Vector2i:
	var g := _got(e)
	var k := 0
	for x in g: if bool(x[1]): k += 1
	return Vector2i(k, g.size())

## hidden · open · ready (all in hand, not claimed) · done (claimed: sealed)
static func _state(e: Dictionary) -> String:
	if (Save.d.aw_got as Array).has(String(e.n)): return "done"   # (claimed stays claimed, a collection grown since too: 22.12)
	var c := _count(e)
	if c.x >= c.y and c.y > 0: return "ready"
	if e.get("hide", false): return "hidden"
	if e.has("mine") and int(e.mine) > Save.reached(): return "hidden"   # a mine not reached yet keeps its name
	return "open"

## a boss fought again gets harder: the first win is tier 1, each replay won the next, up to TIERS
const TIERS := 3
const TIER_N := ["", "", "Furious", "Undying"]
const BOSS_ICON := {poloz = "serpent", mistress = "lizard", kraken = "tentacle", brontes = "lightning", apprentice = "apprentice", shubin = "canary", koschei = "crowned_skull"}

static func tier_of(a: int) -> int:
	var t: Array = Save.d.get("boss_tier", [])
	var k: int = int(t[a]) if a < t.size() else 0
	return maxi(k, 1 if _won(a) else 0)

static func _won(a: int) -> bool:
	return a < Save.d.boss_won.size() and bool(Save.d.boss_won[a])

# ---------------------------------------------------------------- events, notices, rewards

## how far an event has come: a count the game keeps (Save.d.aw_ev), or read straight from the save —
## "tut:<id>" a guide's line told, "sp:<id>" a species in the atlas, "gene:<tag>" a gene seen, "won:<mine>" a boss beaten
static func n(ev: String) -> int:
	if ev == "": return 0
	if ev.begins_with("tut:"): return 1 if Save.told(ev.substr(4)) else 0
	if ev.begins_with("sp:"): return 1 if Save.d.atlas.has(ev.substr(3)) else 0
	if ev.begins_with("gene:"): return 1 if (Save.d.genes as Array).has(ev.substr(5)) else 0
	if ev.begins_with("won:"): return 1 if _won(int(ev.substr(4))) else 0
	if ev.begins_with("tier:"): return 1 if tier_of(int(ev.get_slice(":", 1))) >= int(ev.get_slice(":", 2)) else 0
	return int((Save.d.aw_ev as Dictionary).get(ev, 0))

## the game tells that something happened (by: how many times); kept at once, noticed on the next check
static func mark(ev: String, by := 1) -> void:
	Save.d.aw_ev[ev] = int((Save.d.aw_ev as Dictionary).get(ev, 0)) + by
	Save.persist()

## once only: set, never counted up again
static func once(ev: String) -> void:
	if n(ev) == 0: mark(ev)

## what the save shows by itself, latched as events (a streak ends, an achievement doesn't)
static func _latch() -> void:
	if int(Save.d.streak) >= 10: once("streak10")
	for id in Save.d.atlas:
		if int(Save.d.atlas[id].get("max_v", 0)) >= 6000: once("jackpot")   # (×0.6 with the prices, 15.11)
	var h := Time.get_datetime_dict_from_system().hour as int
	if h < 4: once("night")
	if Save.d.atlas.size() >= 50: once("atlas50")
	var coll: Array = Save.d.coll
	if coll.size() >= 100: once("hoarder")
	# one single stone kept for thirty days (the day it became the only one, by its id)
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	if coll.size() == 1:
		var id := int(coll[0].id)
		if n("pet_id") != id:
			Save.d.aw_ev.pet_id = id
			Save.d.aw_ev.pet_day = day
		elif day - n("pet_day") >= 30: once("pet_rock")
	elif n("pet_id") != 0: Save.d.aw_ev.pet_id = 0
	# every job of a mine built to its last step (one award a mine, 18.11: the reward of the old "fitted out" window)
	for a in mini(Data.AREAS.size(), (Save.d.built as Array).size()):
		var jobs: Array = Data.AREAS[a].get("tasks", [])
		if jobs.size() and jobs.all(func(t: Array) -> bool: return (Save.d.built[a] as Array).has(t[0])): once("rigged:%d" % a)
	# a depth of the mine worked to its floor, iron and ore both (the veins keep only the current mine's)
	if n("worked_out") == 0:
		var vs: Array = Save.d.get("vein", [])
		for dl in vs.size():
			if (vs[dl] as Array).size() < 2: continue
			var out := true
			for i in 2:
				var stock := Level.vein_stock(dl, i)
				if stock <= 0 or int(vs[dl][i]) > BoardModel.vein_floor(stock): out = false
			if out:
				once("worked_out")
				break

## the achievements just completed: noticed once each (a toast now; the strip waits on the screen to be claimed).
## quiet: noticed without a word (the save's first look, so the old ones don't all speak at once)
static func check(quiet := false) -> Array:
	backfill()
	_latch()
	var fresh: Array = []
	for e in LIST:
		var c := _count(e)
		if c.y == 0 or c.x < c.y or (Save.d.aw_seen as Array).has(String(e.n)): continue
		Save.d.aw_seen.append(String(e.n))
		fresh.append(e)
	if fresh.size():
		if not quiet: Save.queue_lanterns()
		Save.persist()
		if not quiet:
			Sfx.play("reveal_2")
			var e: Dictionary = fresh[0]
			var head := "Secret award" if e.get("hide", false) else "Award"
			Ov.toast("%s: %s" % [head, e.n] if fresh.size() == 1 else "%d new awards — see the cabinet" % fresh.size())
	return fresh

## the awards with a word of the scholar's (SAY) complete now, by name
static func said_ready() -> Array:
	var out: Array = []
	for e in LIST:
		if not SAY.has(String(e.n)): continue
		var c := _count(e)
		if c.y > 0 and c.x >= c.y: out.append(String(e.n))
	return out

## the scholar speaks as the card of the find that completed an award closes (Hopper: the fluorite's), not
## later at its claim, when the stone is long gone from the screen. before: said_ready() as the card opened
static func say_after_find(before: Array) -> void:
	if Coach.off or not Save.told("s_sister_meet"): return
	for n: String in said_ready():
		if n in before or Save.told("say:" + n) or (Save.d.aw_got as Array).has(n): continue
		Save.tell("say:" + n)
		var l: Array = SAY[n]
		await StoryScene.say((Engine.get_main_loop() as SceneTree).root, [["sister", String(l[0]), String(l[1])]]).finished

## the awards shown at the side of the mine screen (AwardsRail), n at most: those waiting to be claimed, in the
## list's order — one still being gathered is not shown there
static func rail(n: int) -> Array:
	_latch()
	var out: Array = []
	for e in LIST:
		if out.size() < n and _state(e) == "ready": out.append(e)
	return out

## how many wait to be claimed (the cups in the cabinet light up)
static func waiting() -> int:
	_latch()
	var k := 0
	for e in LIST:
		if _state(e) == "ready": k += 1
	return k

## what an achievement gives: {coins, geode (0 plain, 1 good, 2 rare), boost {id: n}, lives, unlock (a name: a series,
## a frame, a title — kept for when it exists)}. Spelt out in `give`, else read from the reward's words
static func give_of(e: Dictionary) -> Dictionary:
	if e.has("give"): return e.give
	var r := String(e.r)
	var out := {}
	if r.begins_with("coins"): out.coins = int(e.get("coins", roundi(60.0 * maxi(3, _count(e).y) / 50.0) * 50))   # (×0.6 with the finds' prices, in fifties, 15.11)
	if r.ends_with("geode"): out.geode = 2 if r.contains("rare") else 1
	if out.is_empty(): out.unlock = r
	return out

## what is asked for, where `r` says that: beside a `give` it does, unless it names the reward itself (24.12: "coins and a
## rare geode" stood over "Reward: 900 + Rare geode")
static func _task(e: Dictionary) -> String:
	return String(e.r) if e.has("give") and not String(e.r).begins_with("coins") else ""

## the reward handed over: kept in the save at once (so a crash halfway never pays twice), then the geode opened
static func claim(e: Dictionary) -> void:
	if _state(e) != "ready": return
	var gv := give_of(e)
	Diag.note("claim %s" % String(e.n))
	Save.d.aw_got.append(String(e.n))
	Save.d.coins += int(gv.get("coins", 0))
	Save.d.lives += int(gv.get("lives", 0))
	var bo: Dictionary = gv.get("boost", {})
	for id in bo: Save.d.boost[id] = int(Save.d.boost.get(id, 0)) + int(bo[id])
	if gv.has("unlock") and not (Save.d.unlocks as Array).has(String(gv.unlock)): Save.d.unlocks.append(String(gv.unlock))
	var st := {}
	if gv.has("geode"):
		# a geode of the mine you're in, from its deepest open depth: the better the reward, the luckier
		var dl := int(Save.d.depth[Save.area()])
		st = Stones.roll(Save.next_uid(), Save.area(), [0.6, 1.2, 2.2][clampi(int(gv.geode), 0, 2)], dl)
		Save.owe(st)   # (claimed: closed on its geode, the stone is not lost)
	Save.persist()
	if String(gv.get("unlock", "")) == BoardSprites.PRIZE_UNLOCK: Ov.toast("Rough stones: put them on in Settings")
	if gv.has("coins"): Sfx.play("coin")
	if not st.is_empty(): await GeodeOpen.run([st], {title = String(e.n), short = true})
	elif gv.has("unlock"): Ov.toast("%s · %s — on its way in an update" % [e.n, gv.unlock])
	else: Ov.toast("%s · claimed" % e.n)

## the strips nearest to done (and an opened pass on top)
func _near() -> Array:
	var out: Array = []
	for e in LIST:
		if e.get("opens", false) and _state(e) == "done": out.append(e)
	var best: Array = []
	for e in LIST:
		if e.get("one", false) or _state(e) in ["done", "hidden"]: continue
		var c := _count(e)
		if c.y < 2: continue
		best.append([float(c.x) / c.y + (1.0 if _state(e) == "ready" else 0.0), e])
	best.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for i in mini(2, best.size()): out.append(best[i][1])
	return out

# ---------------------------------------------------------------- pieces

func _tex(name: String) -> Texture2D:
	return Kit.tex_at(DIR + name + ".png")

func _pic(name: String, sz: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(sz, sz)
	t.custom_minimum_size = Vector2(sz, sz)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# (11.12) He Blinked First's badge is alive: it looks about, follows a finger, blinks (AwardEye)
	if name == "stared_down": AwardEye.dress(t)
	return t

func _parchment(hidden: bool) -> Control:
	if hidden:
		var np := NinePatchRect.new()
		np.texture = _tex("strip_hidden")
		for s in [SIDE_LEFT, SIDE_RIGHT]: np.set_patch_margin(s, 40)
		for s in [SIDE_TOP, SIDE_BOTTOM]: np.set_patch_margin(s, 28)
		np.modulate = Color(0.62, 0.55, 0.48)    # a crumpled sheet in the dark: not yet yours
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return np
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Kit.box("bubble", 0.0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

## a stone niche (find_frame.py) with the thing in it (muted) or '?'
func _niche(it: Array, sz: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	c.size = Vector2(sz, sz)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := _pic("niche", sz)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	c.add_child(bg)
	var s := String(it[0])
	if not bool(it[1]):
		var q := UI.label("?", int(sz * 0.46), UI.display, Color(Kit.AMBER, 0.42))
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		q.size = Vector2(sz, sz)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(q)
		return c
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k := 0.16 if s.begins_with("i:") else 0.12
	img.position = Vector2(sz * k, sz * k)
	img.size = Vector2(sz * (1.0 - 2.0 * k), sz * (1.0 - 2.0 * k))
	img.modulate = Color(0.82, 0.8, 0.76)
	c.add_child(img)
	if s.begins_with("g:") or s.begins_with("sp:"):
		# the finest stone kept now; grey once none is (as the atlas)
		img.material = _fade(not bool(_shown(s)[1]))
		img.modulate = Color.WHITE    # (the shader mutes it)
	if s.begins_with("g:"):
		var o: Dictionary = _shown(s)[0]
		if o.is_empty(): img.texture = _tex(String(it[2]))
		else: Atlas.cutout(Spec.of_stone(o) if o.has("value") else o, func(t: Texture2D): if is_instance_valid(img): img.texture = t, img)
	elif s.begins_with("i:"):
		img.texture = _tex(s.trim_prefix("i:"))
		pass   # the drawings are coloured: shown as they are, muted like the finds
	elif s.begins_with("kit:"):
		img.texture = Kit.tex("icons/" + s.trim_prefix("kit:"))
	elif s.begins_with("res:"):
		img.texture = Kit.tex_at(s.trim_prefix("res:"))
	elif s.begins_with("sp:"):
		var id := s.trim_prefix("sp:")
		var e: Dictionary = Save.d.atlas.get(id, {})
		Atlas.cutout(Spec.of_stone(e.best) if e.has("best") else Atlas._sample(id), func(t: Texture2D): if is_instance_valid(img): img.texture = t, img)
	return c

static var _fade_m: Array = [null, null]

## a find's picture fading into its niche (shaders/niche_fade.gdshader); grey: no longer kept
static func _fade(grey := false) -> ShaderMaterial:
	var i := 1 if grey else 0
	if _fade_m[i] == null:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/niche_fade.gdshader")
		m.set_shader_parameter("grey", float(i))
		_fade_m[i] = m
	return _fade_m[i]

## one achievement
func _strip(e: Dictionary, w: float) -> Control:
	var st := _state(e)
	var hidden := st == "hidden"
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, STRIP_H)
	s.size = Vector2(w, STRIP_H)
	if st == "ready":
		var glow := Control.new()
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.size = s.size
		glow.draw.connect(func():
			# (one soft light, not six rings of it)
			var sh := _round(Color(1.0, 0.7, 0.25, 0.5), 12.0)
			sh.shadow_color = Color(1.0, 0.7, 0.25, 0.5)
			sh.shadow_size = 13
			glow.draw_style_box(sh, Rect2(Vector2.ZERO, s.size)))
		s.add_child(glow)
		var tw := glow.create_tween().set_loops()
		tw.tween_property(glow, "modulate:a", 0.45, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	var p := _parchment(hidden)
	p.size = s.size
	s.add_child(p)
	if st == "ready":
		# done, waiting for its claim: the parchment itself warms and brightens with the glow
		p.modulate = Color(1.12, 1.02, 0.82)
		var pt := p.create_tween().set_loops()
		pt.tween_property(p, "modulate", Color(1.2, 1.08, 0.86), 1.1).set_trans(Tween.TRANS_SINE)
		pt.tween_property(p, "modulate", Color(1.12, 1.02, 0.82), 1.1).set_trans(Tween.TRANS_SINE)
	elif st == "done":
		p.modulate = Color(0.78, 0.74, 0.7)
	# (icon_k: a tall drawing — it fits its square by its height and came out small; it may stand out of the square
	# into the strip's free room, its centre where it was)
	var isz := ICON * (1.0 if hidden else float(e.get("icon_k", 1.0)))
	var ic := _pic("question" if hidden else String(e.icon), isz)
	ic.position = Vector2(9 + (ICON - isz) / 2.0, (STRIP_H - isz) / 2.0)
	if hidden: ic.modulate = Color(1, 1, 1, 0.45)
	s.add_child(ic)
	var rule := ColorRect.new()
	rule.color = Color(INK, 0.28)
	rule.size = Vector2(1.5, STRIP_H - 26)
	rule.position = Vector2(ICON + 16, 13)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(rule)
	# the cards: three slots right-aligned on one column for every strip; a fourth peeks out at the edge
	var g := _got(e)
	var x3 := w - 8.0 - PEEK - GAP - (3.0 * CARD + 2.0 * GAP)    # where the first of three cards starts
	var tx := ICON + 22.0
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.position = Vector2(tx, 6)
	# (the words run on over the card slots a strip leaves empty: a strip of one card has two free)
	var free := 3 - mini(3, 0 if hidden else g.size())
	t.size = Vector2(x3 + free * (CARD + GAP) - tx - 6, STRIP_H - 12)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(t)
	var nl := UI.label("???" if hidden else String(e.n), UI.NOTE, UI.display, INK)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size = Vector2(t.size.x, 0)
	nl.add_theme_constant_override("line_spacing", -4)
	t.add_child(nl)
	if not hidden:
		var c := _count(e)
		# no "3/8": the niches show how far it is, the names stay secret until found
		if _task(e) != "":
			t.add_child(Marquee.wrap(UI.label(_task(e), UI.TINY, UI.speech, INK_SOFT), t.size.x, false))
		else: t.add_child(_reward(e, UI.TINY, t.size.x))
	if st == "ready":
		# ready to claim: a warm rim right on the parchment's edge, breathing
		var rim := Control.new()
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.size = s.size
		rim.draw.connect(func():
			var sb := StyleBoxFlat.new()
			sb.draw_center = false
			sb.border_color = Color(1.0, 0.8, 0.4, 0.9)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(11)
			sb.anti_aliasing = true
			rim.draw_style_box(sb, Rect2(Vector2(2, 2), s.size - Vector2(4, 4))))
		s.add_child(rim)
		var tw2 := rim.create_tween().set_loops()
		tw2.tween_property(rim, "modulate:a", 0.35, 1.1).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(rim, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
	if not hidden:
		var order: Array = g.filter(func(x: Array) -> bool: return bool(x[1])) + g.filter(func(x: Array) -> bool: return not bool(x[1]))
		var row := _row(order, w - 8.0 - x3)
		row.position = Vector2(x3, (STRIP_H - CARD) / 2.0)
		s.add_child(row)
		if st == "done":
			row.modulate = Color(0.72, 0.69, 0.65)
			ic.modulate = Color(0.78, 0.74, 0.7)
			t.modulate = Color(1, 1, 1, 0.7)
			# a small seal stamped on the strip's bottom right corner, over its edge
			var seal := _pic("seal", 34)
			seal.position = Vector2(w - 26.0, STRIP_H - 30.0)
			seal.pivot_offset = Vector2(17, 17)
			seal.rotation = 0.18
			s.add_child(seal)
	s.gui_input.connect(func(ev: InputEvent): if Atlas._tapped(ev):
		Sfx.play("open")
		_sheet(e))
	return s

## the cards of a strip, right-aligned to the third slot; with more than three the row slides sideways
func _row(items: Array, w: float) -> Control:
	var clip := Control.new()
	clip.clip_contents = true
	clip.size = Vector2(w, CARD)
	clip.mouse_filter = Control.MOUSE_FILTER_PASS
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", int(GAP))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(h)
	for it in items: h.add_child(_niche(it, CARD))
	var n := items.size()
	if n < 3: h.position.x = (3 - n) * (CARD + GAP)
	if n > 3:
		var span := n * CARD + (n - 1) * GAP - (w - PEEK - GAP) - PEEK
		var drag := {on = false, dir = 0}
		clip.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton or ev is InputEventScreenTouch:
				drag.on = ev.pressed
				drag.dir = 0
			elif (ev is InputEventMouseMotion and drag.on) or ev is InputEventScreenDrag:
				var rel: Vector2 = ev.relative
				if int(drag.dir) == 0 and rel.length() > 2.0: drag.dir = 1 if absf(rel.x) > absf(rel.y) else 2
				if int(drag.dir) == 1:
					h.position.x = clampf(h.position.x + rel.x, -span - PEEK, 0.0)
					clip.accept_event())
	return clip

## an opened pass: a wide card with Play
func _pass_card(e: Dictionary) -> Control:
	var w := size.x - SIDE * 2
	var s := Control.new()
	s.custom_minimum_size = Vector2(w, STRIP_H + 6)
	var p := _parchment(false)
	p.size = Vector2(w, STRIP_H + 6)
	s.add_child(p)
	var ic := _pic(String(e.icon), ICON + 8)
	ic.position = Vector2(8, (STRIP_H + 6 - ICON - 8) / 2.0)
	s.add_child(ic)
	var l := UI.label("Opened:\n" + String(e.r), 16, UI.display, INK)
	l.add_theme_constant_override("line_spacing", -4)
	l.position = Vector2(ICON + 26, 14)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(l)
	var b := Kit.button("Play", "btn_green", 18)
	b.size = Vector2(108, 46)
	b.position = Vector2(w - 118, (STRIP_H + 6 - 46) / 2.0)
	b.pressed.connect(func(): Ov.toast("%s: coming soon" % e.r))
	s.add_child(b)
	return s

func _tabs(w: float) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.custom_minimum_size = Vector2(w, 72)
	var tw := (w - 5 * 4.0) / 6.0
	for t in TABS:
		var id: String = t[0]
		var on := id == tab
		var b := Control.new()
		b.custom_minimum_size = Vector2(tw, 72)
		var bg := TextureRect.new()
		bg.texture = _tex("tab_on" if on else "tab")
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.size = Vector2(tw, 72)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bg)
		var ic := _pic(String(t[2]), 24)
		ic.position = Vector2((tw - 24) / 2.0, 7)
		if on: b.position.y = -3
		b.add_child(ic)
		var done := 0
		var all := 0
		var ready := 0
		for e in LIST:
			if String(e.tab) != id: continue
			all += 1
			var es := _state(e)
			if es in ["done", "ready"]: done += 1
			if es == "ready": ready += 1
		if ready:
			# something to claim in it: the tab glows warm behind and breathes
			var gl := Control.new()
			gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gl.size = Vector2(tw, 72)
			gl.show_behind_parent = true
			# (24.12, the user: along its own outline, point and all — art/astra/find_frame.py, tab_glow: 56 px round the tab's picture)
			var gx := _tex("tab_glow")
			var ts := _tex("tab").get_size()
			gl.draw.connect(func():
				var k := Vector2(tw, 72) / ts
				gl.draw_texture_rect(gx, Rect2(-k * 56.0, gx.get_size() * k), false, Color(1.0, 0.70, 0.26, 0.9)))
			b.add_child(gl)
			b.move_child(gl, 0)
			var gt := gl.create_tween().set_loops()
			gt.tween_property(gl, "modulate:a", 0.35, 1.1).set_trans(Tween.TRANS_SINE)
			gt.tween_property(gl, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
			bg.modulate = Color(1.25, 1.08, 0.85)
		var col := Kit.AMBER if on else Kit.CREAM
		if on: bg.modulate = Color(1.08, 1.0, 0.9)
		var nl := UI.label(String(t[1]), 9, UI.body_bold, col)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.position = Vector2(0, 32)
		nl.size = Vector2(tw, 12)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nl)
		var cl := UI.label("%d/%d" % [done, all], 10, UI.figure, Color(col, 0.8))
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.position = Vector2(0, 44)
		cl.size = Vector2(tw, 12)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cl)
		b.gui_input.connect(func(ev: InputEvent): if Atlas._tapped(ev) and not on:
			Sfx.play("tab")
			tab = id
			render())
		h.add_child(b)
	return h

static func _round(c: Color, r: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r))
	s.anti_aliasing = true
	return s

# ---------------------------------------------------------------- the sheet

## every item of an achievement on a parchment sheet: the teaser, the reward, what is still missing
func _sheet(e: Dictionary) -> void:
	var hidden := _state(e) == "hidden"
	var lay := Control.new()
	lay.set_anchors_preset(Control.PRESET_FULL_RECT)
	lay.size = size
	lay.z_index = 5
	add_child(lay)
	# (alone over another screen: closing the sheet closes it all; a claim closes it itself, after its seal)
	if only_sheet: lay.tree_exiting.connect(func():
		if not _busy and not is_queued_for_deletion():
			closed.emit()
			queue_free())
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.size = size
	lay.add_child(dim)
	var w := minf(size.x - 40, 340)
	var p := PanelContainer.new()
	var bx := Kit.box("parchment_tall", 0.0)
	bx.content_margin_left = 22
	bx.content_margin_right = 22
	bx.content_margin_top = 20
	bx.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", bx)
	p.custom_minimum_size = Vector2(w, 0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP   # a tap on the sheet itself keeps it open
	lay.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var ic := _pic("question" if hidden else String(e.icon), 76)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var c := _count(e)
	var tl := UI.label("???" if hidden else String(e.n), 22, UI.display, INK)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tl)
	if not hidden and _task(e) != "":
		var cn := UI.label(_task(e), 15, UI.speech, INK)
		cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cn.custom_minimum_size = Vector2(w - 44, 0)
		v.add_child(cn)
	if not hidden:
		var rw := _reward(e, 15, w - 44, "Reward: ")
		rw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(rw)
	var g := _got(e)
	# the teaser; a tap on a '?' puts a hint of where to look in its place
	var tz := UI.label("A secret. You'll know it when it happens." if hidden else String(e.t), 16, UI.speech, INK)
	tz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tz.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tz.custom_minimum_size = Vector2(w - 44, 0)
	# (a long collection — every legend — scrolls inside the sheet, which keeps to the screen)
	var gs: DragScroll = null
	if not hidden and not e.get("one", false):
		var grid := GridContainer.new()
		grid.columns = 3 if g.size() <= 6 or g.size() == 9 else 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var cs := minf(68.0, (w - 44 - (grid.columns - 1) * 8.0) / grid.columns)
		for it in g:
			var ni := _niche(it, cs)
			# found: its card (grey if sold); not yet: a hint where to look, in the teaser's place
			ni.mouse_filter = Control.MOUSE_FILTER_STOP
			ni.gui_input.connect(func(ev: InputEvent): if Atlas._tapped(ev):
				if bool(it[1]):
					if String(it[0]).begins_with("g:") or String(it[0]).begins_with("sp:"): _open_find(it)
				else:
					Sfx.play("tab")
					tz.text = _where(e, String(it[0]))
					tz.modulate = Color(0.55, 0.32, 0.12))
			if (it as Array).size() < 4:
				grid.add_child(ni)
				continue
			# a gene: its name under the niche once found; until then a secret
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", 1)
			cell.add_child(ni)
			var nm := UI.label(String(it[3]) if bool(it[1]) else "?", 10, UI.body_bold, INK if bool(it[1]) else Color(INK_SOFT, 0.7))
			cell.add_child(Marquee.wrap(nm, cs))
			grid.add_child(cell)
		gs = DragScroll.new()
		gs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		gs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		gs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		gs.custom_minimum_size = grid.get_combined_minimum_size()
		gs.add_child(grid)
		v.add_child(gs)
	v.add_child(tz)
	if _state(e) == "ready":
		var cb := Kit.button("Claim", "btn_green", 20, 6.0)
		cb.custom_minimum_size = Vector2(0, 56)
		cb.pressed.connect(func():
			if _busy: return
			cb.disabled = true
			_claim(e, p, lay, cb))
		v.add_child(cb)
	if e.get("opens", false) and _state(e) == "done":
		var wait := 0
		if String(e.n) == "Where She Danced":
			wait = maxi(0, int(Save.d.maiden_day) + 7 - int(Time.get_unix_time_from_system() / 86400.0))
		var b := Kit.button(("Play: " + String(e.r)) if wait == 0 else "She dances again in %d day%s" % [wait, "" if wait == 1 else "s"], "btn_green" if wait == 0 else "btn_dark", 17)
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(func():
			if String(e.n) == "Where She Danced":
				if wait == 0:
					lay.queue_free()
					go.emit("maiden")
			else: Ov.toast("%s: coming soon" % e.r))
		v.add_child(b)
	await get_tree().process_frame
	var room := size.y - 24.0
	if gs and p.size.y > room:
		gs.custom_minimum_size.y = maxf(120.0, gs.custom_minimum_size.y - (p.size.y - room))
		p.reset_size()
		await get_tree().process_frame
	p.position = (size - p.size) / 2.0
	# closed by the ✕ in its corner or by a tap anywhere outside it
	var close := func() -> void:
		if not lay.is_queued_for_deletion() and not _busy:
			Sfx.play("tab")
			lay.queue_free()
	var x := _ink_close()
	x.position = p.position + Vector2(p.size.x - 34 - 12, 12)
	x.pressed.connect(close)
	lay.add_child(x)
	dim.gui_input.connect(func(ev: InputEvent): if Atlas._tapped(ev): close.call())

## what an achievement gives, as it reads: coins and geodes as their picture with a number, the rest (a series,
## a frame, a title…) in words — those names are a lure of their own. A condition (Bosses, Mastery) stays words too
func _reward(e: Dictionary, fs: int, w: float, lead := "") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.custom_minimum_size = Vector2(0, fs + 4)
	var fell := UI.speech
	var gv := give_of(e)
	var r := String(gv.get("unlock", ""))
	if lead == "": r = UI.sentence(r)
	var parts: Array = []
	var coins := gv.has("coins")
	if coins: parts.append(["res://assets/ui/kit/icons/coin.png", UI.fmt(int(gv.coins))])
	if gv.has("geode"): parts.append(["res://assets/ui/geode/whole.png", ["Geode", "Fine geode", "Rare geode"][clampi(int(gv.geode), 0, 2)]])
	var bo: Dictionary = gv.get("boost", {})
	for id in bo: parts.append(["res://assets/board/boosters/%s.png" % id, "×%d" % int(bo[id])])
	if gv.has("lives"): parts.append(["res://assets/ui/kit/icons/heart.png", "×%d" % int(gv.lives)])
	if parts.size() and r != "":
		# a thing to come and pictures: the thing in words first
		h.add_child(UI.label(lead + r + " +", fs, fell, INK_SOFT))
		lead = ""
	if lead != "" and parts.size(): h.add_child(UI.label(lead, fs, fell, INK_SOFT))
	if parts.is_empty():
		var l := UI.label(lead + r, fs, fell, INK_SOFT)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.custom_minimum_size = Vector2(w, 0)
		if lead != "": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(l)
		return h
	for i in parts.size():
		if i: h.add_child(UI.label(" +", fs, fell, INK_SOFT))
		var ic := TextureRect.new()
		ic.texture = Kit.tex_at(String(parts[i][0]))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(fs + 4, fs + 4)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		h.add_child(UI.label(String(parts[i][1]), fs, UI.body_bold if coins and i == 0 else fell, INK_SOFT))
	return h

## the species a gene shows on (for the hint of where to look)
const GENE_SP := {hopper = ["fluorite"], gold = ["gold"], trilobite = ["trilobite"], pearl = ["trilobite"], ob = ["obsidian"], fire = ["ammonite"],
	bug = ["amber", "simetite"], sprig = ["amber", "simetite"], quartz = ["flower_quartz"], plant = ["fern"]}

## a hint for a '?': which mine (named only once opened) and among what to look — not the name of the thing itself
func _where(e: Dictionary, item: String) -> String:
	var sids: Array = []
	if item.begins_with("g:"):
		var tag := item.trim_prefix("g:")
		var kind := tag.get_slice(":", 0)
		if kind == "fx" and tag.trim_prefix("fx:") in SpecBeastFx.ALL: return "Only a legendary beast's skull has it. Dig deep."
		if kind == "fx": return "Only a legendary find has it. Every mine keeps a few."
		if kind == "fly":
			return _in_mines([], "It lands on the finds %s.", Nature.homes(Nature.FLIES, tag.trim_prefix("fly:")))
		if kind == "feather": return "A bird lends its coat to a beast's skull now and then, in any mine. Dig deep."
		if tag == "shroom:4": return "It feeds on old wood. Look at the petrified kind."
		if tag.begins_with("acc:tm_"): return _in_mines(["tourmaline"], "A tourmaline's colour runs along it, a different way each time. Look %s.")
		if kind == "flora": return _in_mines([], "It flowers on the rock around the finds %s.", Nature.homes(Nature.FLOWERS, int(tag.get_slice(":", 1))))
		if kind == "shroom": return _in_mines([], "It grows on the rock around the finds %s.", Nature.homes(Nature.MUSHROOMS, int(tag.get_slice(":", 1))))
		if kind in ["tr", "acc"]: return "It grows on the rock around a find. Damp, deep places suit it."
		if kind == "pal" or kind == "pseudo": sids = [tag.get_slice(":", 1)]
		elif kind == "pair": sids = Array(tag.get_slice(":", 1).split("+"))
		else: sids = GENE_SP.get(kind, [])
		if kind == "pearl": return _in_mines(sids, "Something on the old sea floor guards it, %s.")
		if kind == "sea":
			if tag.begins_with("sea:fish_") or tag == "sea:swim_coelacanth": return _in_mines(["ammonite", "trilobite"], "Now and then a few of them school round a slab of the old sea floor %s.")
			if tag.begins_with("sea:swim_"): return _in_mines(["ammonite", "trilobite"], "Now and then it passes far behind a slab of the old sea floor %s.")
			return _in_mines(["ammonite", "trilobite"], "It lives on the slabs of the old sea floor %s, round what lies on them.")
	elif item.begins_with("sp:"):
		var id := item.trim_prefix("sp:")
		if id.begins_with("skull_"):
			return _in_mines([], "Dig among the bones %s." , Stones.SKULL_AREAS.keys())
		if id.begins_with("beast_"):
			var ba: Array = []
			for a in Stones.BEAST_AREAS:
				if (Stones.BEAST_AREAS[a] as Array).has(id.trim_prefix("beast_")): ba.append(a)
			return _in_mines([], "Its bones lie deep %s, under a crystal crown.", ba)
		sids = [id]
	elif e.has("evs"):
		match String(e.icon):
			"flask": return "Swap two special stones into each other. Not every pair has met yet."
			"scroll": return "The guide has more to say. Keep building and digging deeper."
			"eye": return "Stay a while on the screen of Old Adit. The mine moves when it's quiet."
			"axe_crown": return "A giant you haven't beaten yet."
		return String(e.t)
	else:
		return String(e.t)
	var names: Array = []
	for sid in sids: if Data.SP.has(sid) and not names.has(Data.SP[sid].n): names.append(String(Data.SP[sid].n))
	return _in_mines(sids, "Look closely at %s %s." % [" and ".join(names) if names.size() else "the finds", "%s"])

## "…in Whalebone Cove" / "…in a mine you haven't opened yet"
func _in_mines(sids: Array, line: String, areas: Array = []) -> String:
	if areas.is_empty():
		for a in Data.AREAS.size():
			for sid in sids:
				if (Data.AREAS[a].pool as Dictionary).has(sid) and not areas.has(a): areas.append(a)
	var open: Array = []
	for a in areas: if Atlas.is_open(int(a)): open.append(String(Data.AREAS[int(a)].n))
	var where := ("in " + " or ".join(open)) if open.size() else "in a mine you haven't opened yet"
	return line % where

## a found item: its find's card, as in the atlas — in colour while the stone is kept, grey once sold
func _open_find(it: Array) -> void:
	var s := String(it[0])
	var sh := _shown(s)
	var best: Dictionary = sh[0]
	var kept: bool = sh[1]
	if not best.has("value"):
		Ov.toast(String(it[3]) if it.size() > 3 else "Found")
		return
	Sfx.play("open")
	var v := Ov.find_card()
	var view := Reveal.stone_card(v, best, 380, func(): Ov.close(), kept)
	if not kept: view.hold_grey()
	var ba := int(best.get("area", 0))
	var t := ("%s · " % it[3]) if it.size() > 3 else ""
	t += "%s, %d m" % [Data.AREAS[ba].n, Data.depth_m(ba, int(best.get("dl", 0)))]
	if not kept: t += "\nSold. Keep another stone with it to bring it back to colour."
	var l := Kit.label(t, 12, UI.body_bold, Kit.CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)

## a ready achievement: the reward is handed over, the seal stamped
## (from its sheet: the seal comes down on the sheet, the coins fly up to the bar, then the sheet goes)
func _claim(e: Dictionary, sheet: Control, lay: Control, from: Control) -> void:
	if _busy: return
	_busy = true
	# (14.11: a small neat seal in the sheet's free top left corner — big over the middle it hid the text and the button)
	await _stamp(sheet, Vector2(30.0, 30.0), 2.0)   # (a little over the frame's edge)
	var gv := give_of(e)
	if gv.has("coins"): await coins_fly(self, _bar, from.get_global_rect().get_center(), int(gv.coins))
	lay.queue_free()
	await Awards.claim(e)
	# (said already when the find that completed it was closed — say_after_find — not again at the claim)
	if SAY.has(String(e.n)) and Save.told("s_sister_meet") and not Save.told("say:" + String(e.n)):
		Save.tell("say:" + String(e.n))
		var l: Array = SAY[String(e.n)]
		await StoryScene.say(self, [["sister", String(l[0]), String(l[1])]]).finished
	_busy = false
	if only_sheet:
		closed.emit()
		queue_free()
		return
	render()

var _busy := false

## the wax seal comes down on the strip's corner: from a little above, a thud, a jolt of the strip, a ring of light
func _stamp(strip: Control, at: Vector2, big := 1.0) -> void:
	var seal := _pic("seal", 34)
	seal.pivot_offset = Vector2(17, 17)
	seal.position = at - Vector2(17, 17)
	seal.scale = Vector2(1.9, 1.9) * big
	seal.rotation = -0.6
	seal.modulate.a = 0.0
	seal.z_index = 2
	# (out of the strip's layout: the sheet is a container, and it stretched the seal over its whole middle — it goes
	# on the first ancestor that lays nothing out, at the strip's corner)
	var host: Control = strip
	while host is Container and host.get_parent() is Control: host = host.get_parent()
	var at_h := strip.get_global_rect().position - host.get_global_rect().position + at
	seal.position = at_h - Vector2(17, 17)
	host.add_child(seal)
	var tw := seal.create_tween().set_parallel()
	tw.tween_property(seal, "modulate:a", 1.0, 0.12)
	tw.tween_property(seal, "scale", Vector2.ONE * big, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(seal, "rotation", -0.22, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Sfx.play("build")
	Sfx.buzz(30)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = at_h
	host.add_child(ring)
	var kk := big
	var k := [0.0]
	ring.draw.connect(func():
		ring.draw_arc(Vector2.ZERO, (14.0 + 30.0 * k[0]) * kk, 0, TAU, 32, Color(1.0, 0.8, 0.45, 0.8 * (1.0 - k[0])), 3.0, true))
	var rt := ring.create_tween()
	rt.tween_method(func(x: float):
		k[0] = x
		ring.queue_redraw(), 0.0, 1.0, 0.35)
	var x0 := strip.position.x
	var jt := strip.create_tween()
	jt.tween_property(strip, "position:x", x0 + 3.0, 0.04)
	jt.tween_property(strip, "position:x", x0 - 2.0, 0.05)
	jt.tween_property(strip, "position:x", x0, 0.05)
	await get_tree().create_timer(0.45).timeout

## the coins of a reward fly up from the Claim button into the coins' capsule of the bar, chinking as they land
## (on: the screen they fly over — this one, or the mine screen claiming from its rail; bar: its top bar)
static func coins_fly(on: Control, bar: Control, from: Vector2, n: int) -> void:
	var hooks: Array = bar.get_meta("hooks", []) if is_instance_valid(bar) else []
	if hooks.is_empty(): return
	var to: Vector2 = (hooks[0] as Control).get_global_rect().get_center()
	var tex := Kit.tex_at("res://assets/ui/kit/icons/coin.png")
	var count := clampi(n / 50, 5, 14)
	var o := on.get_global_rect().position
	for i in count:
		var c := TextureRect.new()
		c.texture = tex
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c.size = Vector2(26, 26)
		c.pivot_offset = Vector2(13, 13)
		c.z_index = 10
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.position = from - o - Vector2(13, 13)
		on.add_child(c)
		var mid := from - o + Vector2(randf_range(-70, 70), randf_range(-60, 10))
		var end := to - o - Vector2(13, 13)
		var tw := c.create_tween()
		tw.tween_property(c, "position", mid - Vector2(13, 13), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position", end, 0.42 + i * 0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(c, "scale", Vector2(0.7, 0.7), 0.42)
		tw.tween_callback(func():
			Sfx.play("coin")
			c.queue_free())
		await on.get_tree().create_timer(0.05).timeout
	await on.get_tree().create_timer(0.7).timeout

## for screenshots: ui=open_ready opens the sheet of an achievement waiting for its claim (and switches to its tab)
func _open_ready() -> void:
	for e in LIST:
		if _state(e) == "ready":
			if tab != String(e.tab):
				tab = String(e.tab)
				await render()
			_sheet(e)
			return

## the sheet's ✕: two thin strokes of ink in a faint ink ring, drawn on the parchment (as the stone card's thin ✕,
## Reveal.thin_close, is drawn for the dark)
func _ink_close() -> Button:
	var b := Button.new()
	b.size = Vector2(34, 34)
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.draw.connect(func():
		var c := b.size / 2
		var k := 0.6 if b.button_pressed else 1.0
		b.draw_arc(c, 13.0, 0, TAU, 40, Color(INK_SOFT, 0.45 * k), 1.0, true)
		var d := 5.0
		for v2: Vector2 in [Vector2(d, d), Vector2(d, -d)]:
			b.draw_line(c - v2, c + v2, Color(INK, 0.85 * k), 1.6, true))
	return b

## for screenshots: ui=open_legends opens Once in a Blue Moon (the longest collection: its grid scrolls in the sheet)
func _open_legends() -> void:
	for e in LIST:
		if e.get("legends", false):
			if tab != String(e.tab):
				tab = String(e.tab)
				await render()
			_sheet(e)
			return

## for screenshots: ui=open_first opens the sheet of the first strip of the tab
func _open_first() -> void:
	# (the one nearest to done, as it heads the tab)
	var best: Dictionary = {}
	var bk := -1.0
	for e in LIST:
		if String(e.tab) != tab or _state(e) != "open": continue
		var c := _count(e)
		if float(c.x) / maxf(1.0, c.y) > bk:
			bk = float(c.x) / maxf(1.0, c.y)
			best = e
	if not best.is_empty(): _sheet(best)

