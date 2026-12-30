extends Node
## Sounds and music. Most effects are recorded samples (Kenney, CC0: assets/audio/CREDITS.md), picked at random
## from a few takes and nudged in pitch so repeats do not sound mechanical; the rest are synthesised once at
## start-up (the prototype's WebAudio recipes). Background music: one loop on the home screens, two
## alternating ones in the levels, cross-faded. Also the phone's haptics.

const RATE := 22050
const SFX := "res://assets/audio/sfx/"
## name -> takes, volume (dB), pitch step per arg (a cascade climbs), synth layer underneath
const SAMPLES := {
	field_swap = {f = ["impactGlass_light_001"], db = -20.0, pitch = 1.08},
	field_pop = {f = ["impactGlass_medium_001"], db = -14.0},
	field_cascade = {f = ["impactGlass_medium_001"], db = -19.0, step = 0.065},
	swap = {f = ["impactGlass_light_000", "impactGlass_light_001", "impactGlass_light_002"], db = -8.0},
	pop = {f = ["impactGlass_medium_000", "impactGlass_medium_001", "impactGlass_medium_002"], db = -6.0, step = 0.06},
	# a swap that does not match: the two stones clack back into place, low and dull, over a soft thud of rock
	# (the old digital error beep was out of place, like the old clicks)
	bad = {f = ["impactGlass_light_000", "impactGlass_light_001", "impactGlass_light_002"], db = -12.0, pitch = 0.6, synth = true},
	rock = {f = ["impactMining_000", "impactMining_001", "impactMining_002", "impactMining_003"], db = -3.0},
	crack = {f = ["impactMining_001", "impactMining_003"], db = -2.0, step = 0.12},
	boom = {f = ["impactPunch_heavy_000", "impactPunch_heavy_001"], db = -2.0, pitch = 0.7, synth = true},
	special = {f = ["glass_002"], db = -4.0},
	# the Fire Maiden (docs/fire-maiden.md): a leap is a crackle of sparks, the landing a little chime, her laugh a run of
	# small bells going down (MaidenView.giggle), caught - a puff of flame and a bright ping
	mdn_hop = {f = ["amb/fire/sparks"], db = -9.0, pitch = 1.5},
	# lightning leaping out of a find into its card's rim (CardBolt): a short electric crackle
	card_arc = {f = ["amb/sea/elmo"], db = -10.0, pitch = 1.25},
	# its whole storm (22.11, "it wants strikes, thunder"): the build-up (a crackle rising), the strike (the cove's own
	# near thunder: a crack and its roll), the charge running the rim, the price struck, and the price settling up / down
	bolt_build = {f = ["amb/fire/sparks"], db = -15.0, pitch = 1.9},
	bolt_crack = {f = ["amb/sea/thunder_near_0", "amb/sea/thunder_near_1"], db = -3.0, pitch = 1.08},
	bolt_rim = {f = ["amb/fire/sparks"], db = -10.0, pitch = 1.3},
	bolt_price = {f = ["amb/sea/elmo"], db = -7.0, pitch = 1.7},
	price_up = {f = ["chips-stack-1", "chips-stack-2"], db = -5.0, pitch = 1.15},
	price_down = {f = ["chips-collide-1"], db = -7.0, pitch = 0.72},
	mdn_land = {f = ["magical_1", "magical_5"], db = -14.0, pitch = 1.7},
	mdn_giggle = {f = ["bowl_ping"], db = -20.0, pitch = 2.9, step = -0.045},
	# her own laugh: a girl's giggle (BigSoundBank #1660, CC0; prototype/tools/maiden_laugh.py), a little higher
	mdn_laugh = {f = ["maiden_laugh_0", "maiden_laugh_1"], db = -4.0, pitch = 1.18},
	mdn_caught = {f = ["amb/fire/burn", "magical_6"], all = true, db = -6.0, pitch = 1.4},
	# the Mines sky whirled round (SkyWhirl plays its wind itself; prototype/tools/sky_sounds.py): the blow, the great
	# star's flight, its landing. (The music sinks under them: duck)
	sky_slam = {f = ["sky_slam"], db = -1.0, exact = true},
	sky_star = {f = ["sky_star"], db = -4.0, exact = true},
	sky_land = {f = ["sky_land"], db = -1.0, exact = true},
	sky_chime = {f = ["bowl_ping"], db = -7.0, pitch = 2.0},
	coin = {f = ["chips-stack-1", "chips-stack-2", "chips-collide-1"], db = -6.0},
	# a step of building: a plank set down, two hammer knocks, a brass latch (sfx_cut.py; was a digital ding)
	build = {f = ["build_knock"], db = 0.0},
	# the lapidary's bench (Lapidary; recordings, Freesound CC0 — prototype/tools/lap_sounds_rec.py): a stone ground, a chip flying
	lap_grind = {f = ["lap_grind"], db = -20.0},
	lap_chip = {f = ["lap_chip", "bfh1_glass_breaking_05"], db = -6.0, all = true},
	# the 3D geode (GeodeOpen): a blow on the rind — a dull knock of stone with chips skittering, heavier with every
	# tap (arg = the tap); the light inside rings a little higher each time; the burst — rock splitting, glass shattering
	geo_hit = {f = ["impactMining_001", "impactPunch_heavy_000", "chips-collide-1"], all = true, db = -3.0, pitch = 0.78, step = -0.06},
	geo_ring = {f = ["impactGlass_light_001"], db = -14.0, pitch = 0.9, step = 0.12},
	geo_charge = {f = ["bfh1_rock_falling_04", "magical_5"], all = true, db = -9.0, pitch = 0.6},
	geo_burst = {f = ["bfh1_rock_breaking_02", "impactPunch_heavy_001", "bfh1_glass_breaking_05"], all = true, db = 0.0, pitch = 0.8},
	# the end of a level, put together from the game's own stones and crystals (prototype/tools/sfx_cut.py):
	# won — a geode splits and its crystals ring out over the singing bowl; lost — rock comes down over a low hum
	# and a slow heavy bell
	win = {f = ["win_geode"], db = 0.0},
	lose = {f = ["lose_rockfall"], db = 0.0},
	# a find comes out: crystals ring up, more of them the rarer it is (reveal_<tier>, 0..4; sfx_cut.py)
	reveal_0 = {f = ["reveal_0"], db = 0.0},
	reveal_1 = {f = ["reveal_1"], db = 0.0},
	reveal_2 = {f = ["reveal_2"], db = 0.0},
	reveal_3 = {f = ["reveal_3"], db = 0.0},
	reveal_4 = {f = ["reveal_4"], db = 0.0},
	# Copper Mountain and its Mistress (OpenGameArt, CC0: rubberduck's breaking/falling and creature packs, JaggedStone's
	# magic spell sfx): a malachite crust and a nodule breaking, rock dropped on the board, her lizards, her hiss,
	# a new phase, the stone flower in bloom
	crust = {f = ["bfh1_glass_breaking_02", "bfh1_glass_breaking_05"], db = -8.0},
	# Proval's ice over a stone cracking (the same glass, higher and brighter)
	ice = {f = ["bfh1_glass_breaking_02", "bfh1_glass_hit_01", "bfh1_glass_hit_02"], db = -7.0, pitch = 1.3},
	# (11.12) the frost bloom's card (CardFrost): the freeze crackling out over it, its thaw dripping
	frost_snap = {f = ["amb/ice/crack_0", "amb/ice/crack_1", "amb/ice/crack_2"], db = -9.0, pitch = 1.25},
	frost_tick = {f = ["bfh1_glass_hit_01", "bfh1_glass_hit_02"], db = -20.0, pitch = 1.9},
	steam_hiss = {f = ["amb/fire/steam"], db = -9.0, pitch = 1.2},
	frost_drip = {f = ["amb/fire/drip"], db = -17.0, pitch = 1.15},
	nodule = {f = ["bfh1_rock_breaking_03", "bfh1_glass_hit_01", "bfh1_glass_hit_02"], db = -5.0, step = 0.08},
	rockfall = {f = ["bfh1_rock_falling_04", "bfh1_rock_falling_06", "bfh1_rock_falling_07", "bfh1_rock_falling_08"], db = -4.0},
	lizards = {f = ["bug_05", "bug_08", "bug_09", "bug_12", "bug_13"], db = -10.0},
	hiss = {f = ["breath_02", "weird_08", "weird_09"], db = -6.0},
	phase = {f = ["roar_04", "roar_05", "roar_06"], db = -4.0},
	bloom = {f = ["magical_1", "magical_5", "magical_6"], db = -5.0},
	# story scenes (StoryScene): knocking somewhere in the rock, far off; the mountain's breath rumbling under the boots
	knock = {f = ["impactMining_000", "impactMining_002"], db = -6.0, pitch = 0.55},
	# the star heart's card (CardHeart): a dull double thud, quiet — the lub and its softer echo
	heart_lub = {f = ["impactPunch_heavy_000"], db = -15.0, pitch = 0.5},
	heart_dub = {f = ["impactPunch_heavy_001"], db = -19.0, pitch = 0.44},
	rumble = {f = ["bfh1_rock_falling_04", "bfh1_rock_falling_07"], db = -2.0, pitch = 0.45},
	# the gallery's works on the board: the dark lit (a soft bowl note, higher as the light runs on), a stone dropped
	# into a cart, a full cart rumbling off, a keg's fuse hissing, the belt's gravel rattle
	light = {f = ["bowl_ping"], db = -17.0, pitch = 1.9, step = 0.05},
	cart_load = {f = ["impactMining_000", "impactMining_002"], db = -10.0, pitch = 1.35, step = 0.02},
	cart_go = {f = ["bfh1_rock_falling_06", "bfh1_rock_falling_07"], db = -5.0, pitch = 0.8},
	fuse = {f = ["gas_0", "gas_1"], db = -10.0, pitch = 2.2},
	belt = {f = ["bfh1_rock_falling_06", "bfh1_rock_falling_07"], db = -15.0, pitch = 0.75},
	# the gold pan: gravel rattling round it
	pan = {f = ["bfh1_rock_falling_06", "bfh1_rock_falling_07"], db = -8.0, pitch = 1.5},
	# a big swimmer rams the card's glass from inside (GlassCrack): a heavy knock and the glass cracking, lower; an
	# ichthyosaur's poke - a light tap on it
	glass_ram = {f = ["bfh1_glass_breaking_02", "impactMining_000"], all = true, db = -10.0, pitch = 0.72},
	# the old seas' swimmers on a find's card (SpecReef.Swim's sea_call): a call as one passes — real whales, NOAA's
	# hydrophone recordings cut into single calls (prototype/tools/amb_whale_rec.py; public domain) — the water driven
	# before a charging one, its roar as the jaws open
	sea_song = {f = ["amb/sea/whale_0", "amb/sea/whale_1", "amb/sea/whale_2", "amb/sea/whale_3", "amb/sea/whale_4", "amb/sea/whale_5", "amb/sea/whale_6", "amb/sea/whale_7"], db = -8.0},
	# (its jaws shutting on a find: a heavy low knock and the rush of water after it — the wet squelch tried first was silly)
	sea_gulp = {f = ["impactMining_002", "amb/sea/crash_0"], all = true, db = -7.0, pitch = 0.5},
	# (a shower over an opal egg: SpecView._wet — the cove's rattle of water, soft and quick)
	opal_rain = {f = ["amb/sea/crash_1"], db = -16.0, pitch = 1.6},
	sea_rush = {f = ["amb/sea/crash_1", "amb/sea/bubble_1"], all = true, db = -13.0, pitch = 0.6},
	sea_roar = {f = ["roar_04", "roar_05", "roar_06"], db = -10.0, pitch = 0.42},
	# (26.11) the chameleon (CardChameleon): its tongue's wet slap, the catch, a soft chime as its colour turns (the wings'
	# whirr is its own looped player there)
	# (27.11, «all its sounds are awful»: a sea squelch pitched up, a chime) recordings, BigSoundBank CC0 (CREDITS):
	# the tongue a sharp click of a tongue and a wet lick after it; the catch a wet lick. The colour's change: no sound
	# (a chameleon's is silent — the chime read as a game's, not the animal's)
	cham_tongue = {f = ["cham_tongue"], db = -8.0},
	cham_catch = {f = ["cham_catch"], db = -12.0},
	# (11.12) the watching eyes' card (CardEyes): a lid parting wet, a blink, an eye flinching shut, all of them turning
	# at once, a whisper, the great eye opening — from what the game has (not listened to)
	eye_open = {f = ["eye_open"], db = -24.0},   # (12.12, chosen by the user: the chameleon's tongue, lower and softer)
	eye_blink = {f = ["cham_tongue"], db = -28.0, pitch = 1.8},
	eye_shut = {f = ["cham_catch"], db = -18.0, pitch = 1.4},
	eye_stare = {f = ["amb/barrow/heart"], db = -10.0, pitch = 0.7},
	eye_whisper = {f = ["breath_02", "weird_09"], all = true, db = -14.0, pitch = 0.62},
	# (the storm when Sell is reached for: a soft breath alone, low — the whisper on every word was unpleasant)
	eye_murmur = {f = ["breath_02"], db = -20.0, pitch = 0.55},
	eye_crack = {f = ["bfh1_rock_breaking_02", "amb/sea/squelch"], all = true, db = -10.0, pitch = 0.7},
	eye_great = {f = ["amb/sea/squelch", "amb/barrow/heart"], all = true, db = -8.0, pitch = 0.4},
	# the wolf's moon (CardMoon): a real wolf's howl (27.11, «the sounds came out very bad» — they were a dog's, lowered):
	# US Fish and Wildlife Service, public domain (amb/wolf, CREDITS); the pack far off — where several howl together,
	# dulled and echoing
	wolf_howl = {f = ["amb/wolf/howl_0", "amb/wolf/howl_1"], db = -6.0},
	wolf_far = {f = ["amb/wolf/far_0", "amb/wolf/far_1"], db = -15.0},
	# (2.12) the kitsune (CardFox) laughs as it plays its trick: a hyena's laugh, pitched up — as it was it was «too
	# bassy» for a fox (Freesound CC0, CREDITS; real
	# foxes' calls were tried — «a rasp», «recordings with noise, far off»: a clean, uncanny laugh was wanted)
	fox_call = {f = ["amb/fox/laugh_0"], db = -9.0, pitch = 1.4},
	# (2.12) the deer's blossoming horns (CardDeer): a gust takes the petals; the deer's head comes in a soft chime
	# (the Proval's gust, pitched up, was «a strange sound»: a soft breath and a rustle of pages now)
	deer_gust = {f = ["breath_02", "bookFlip1"], all = true, db = -11.0, pitch = 0.75},
	deer_bloom = {f = ["magical_1", "magical_6"], db = -17.0, pitch = 0.8},
	# (2.12) the bull and the musk ox (CardBull): teased, it snorts (Copper Mountain's pony, lower); its butt on the card
	# (recordings now, Freesound CC0, CREDITS: a bison's huffs, a Hereford bull's bellow — the pony pitched down was a
	# stand-in)
	bull_snort = {f = ["amb/bull/huff_0", "amb/bull/huff_1", "amb/bull/huff_2"], db = -6.0},
	bull_bellow = {f = ["amb/bull/bellow"], db = -10.0},
	bull_butt = {f = ["impactPunch_heavy_000", "impactPunch_heavy_001"], db = -5.0, pitch = 0.7},
	# (2.12) the steed (CardSteed): its hooves far and near, its neigh, its blowing (Copper Mountain's pony), the fire
	# the triceratops's amber (CardAmber): a rap on it, its thaw, its call, the resin setting
	amber_knock = {f = ["impactGlass_medium_000", "impactGlass_medium_001", "impactGlass_medium_002"], db = -9.0, pitch = 0.62},
	amber_thaw = {f = ["amb/sea/squelch"], db = -14.0, pitch = 0.55},
	amber_call = {f = ["amb/bull/bellow", "amb/sea/whale_3"], all = true, db = -6.0, pitch = 0.66},
	amber_set = {f = ["impactGlass_light_000", "impactGlass_light_002"], all = true, db = -14.0, pitch = 0.5},
	# (7.12: the melt made anew — a heavy drop lands, the skull shakes the resin off, time is pulled back)
	amber_plop = {f = ["amb/sea/squelch", "impactPunch_heavy_000"], all = true, db = -8.0, pitch = 0.45},
	amber_shake = {f = ["cham_catch", "amb/bull/huff_1"], all = true, db = -8.0, pitch = 0.85},
	amber_drip = {f = ["amb/sea/squelch"], db = -15.0, pitch = 0.95},
	amber_rewind = {f = ["amber_rewind"], db = -9.0},
	# the tyrannosaur waking (CardRex): its steps, heavier each, and its roar
	rex_step_0 = {f = ["impactPunch_heavy_000", "bfh1_rock_falling_04"], all = true, db = -13.0, pitch = 0.45},
	rex_step_1 = {f = ["impactPunch_heavy_001", "bfh1_rock_falling_07"], all = true, db = -8.0, pitch = 0.42},
	rex_step_2 = {f = ["impactPunch_heavy_000", "bfh1_rock_falling_04"], all = true, db = -3.0, pitch = 0.38},
	rex_roar = {f = ["amb/rex/roar_0", "amb/rex/roar_1"], db = -4.0},
	rex_bite = {f = ["impactPunch_heavy_001", "bfh1_rock_falling_07", "impactMining_002"], all = true, db = -2.0, pitch = 0.75},
	rex_growl = {f = ["amb/rex/growl"], db = -10.0},
	# (12.12) the lion (CardRoar) and the cave bear (CardDen): the tyrannosaur's calls (made of a lion's, an alligator's
	# and an elk's) higher for the lion, lower for the bear; claws on stone
	# (12.12) a real lion: «G12-47-Lions Roaring», Freesound, craigsmith, CC0
	lion_roar = {f = ["amb/lion/roar_0", "amb/lion/roar_1", "amb/lion/roar_2"], db = -4.0, pitch = 0.95},
	lion_growl = {f = ["amb/lion/growl_0", "amb/lion/growl_1"], db = -10.0, pitch = 0.9},
	# (12.12) stroked with the grain it purrs: the grizzly's low growl, slower and softer, a rumble
	lion_purr = {f = ["amb/lion/growl_1"], db = -22.0, pitch = 0.6},
	lion_swipe = {f = ["impactMining_002", "bfh1_rock_falling_04"], all = true, db = -6.0, pitch = 1.35},
	# (12.12) a real grizzly's roar (NPS, Yellowstone, public domain), a little lower: a cave bear was bigger
	bear_growl = {f = ["amb/bear/roar_0", "amb/bear/roar_1", "amb/bear/roar_2"], db = -5.0, pitch = 0.9},
	bear_lurk = {f = ["amb/bear/growl"], db = -15.0, pitch = 0.85},
	bear_claw = {f = ["impactMining_002", "bfh1_rock_falling_07"], all = true, db = -4.0, pitch = 0.85},
	# (12.12) the den's own: its heavy breath out (a bison's huff, lower), its steps out of the dark, the torches roaring
	# up in the draught of its growl, the claws scraping stone, a hand's ochre blown («pff»), its paw pressed on the
	# wall, water dripping somewhere in the cave
	den_huff = {f = ["amb/bear/huff", "amb/bull/huff_0", "amb/bull/huff_2"], db = -9.0, pitch = 0.7},
	den_step = {f = ["impactPunch_heavy_000", "bfh1_rock_falling_04"], all = true, db = -16.0, pitch = 0.5},
	den_torch = {f = ["amb/horse/flame"], db = -13.0, pitch = 0.75},
	den_scrape = {f = ["amb/ice/crack_1", "bfh1_rock_falling_06"], all = true, db = -9.0, pitch = 1.3},
	den_spray = {f = ["breath_02"], db = -15.0, pitch = 1.55},
	den_paw = {f = ["impactMining_002", "amb/bull/huff_1"], all = true, db = -12.0, pitch = 0.55},
	den_drip = {f = ["amb/fire/drip"], db = -21.0, pitch = 1.0},
	# (9.12) Yaga's fire (CardYaga): its gaze sets a word alight, the word sizzles, the ash comes back; the fence of her
	# hut rises with a rattle of chains, its eyes kindle one by one, the skull blazes up
	# (9.12) the candles' card (CardCandle): a draught (a breath and a rustle, low), a candle blown out (a soft breath),
	# a wick catching (a flame's hiss, high), a flame taken on a finger
	candle_gust = {f = ["breath_02", "bookFlip1"], all = true, db = -9.0, pitch = 0.55},
	candle_out = {f = ["breath_02"], db = -20.0, pitch = 1.6},
	candle_light = {f = ["amb/seam/flame"], db = -14.0, pitch = 1.7},
	candle_take = {f = ["amb/seam/flame"], db = -18.0, pitch = 2.0},
	yaga_ignite = {f = ["amb/seam/flame"], db = -9.0, pitch = 1.25},
	# (and it laughs before it looks: Koschei's barrow laugh, higher)
	# (9.12) the fireflies' card (CardFlies): a soft high chime on each beat of their concert
	ff_chime = {f = ["bowl_ping", "magical_5"], all = true, db = -22.0, pitch = 2.3},
	yaga_laugh = {f = ["amb/yaga/laugh_0", "amb/yaga/laugh_1", "amb/yaga/laugh_2", "amb/yaga/laugh_3", "amb/yaga/laugh_4"], db = -6.0, pick = true, exact = true},
	yaga_clack = {f = ["impactMining_002"], db = -16.0, pitch = 1.8},
	yaga_sizzle = {f = ["amb/fire/sparks"], db = -13.0},
	yaga_mend = {f = ["amber_rewind"], db = -17.0, pitch = 1.35},
	# (12.12) deathless: its card falls apart (a rattle of bone), knocks, gathers itself, clicks into place
	dl_fall = {f = ["bfh1_rock_falling_04", "bfh1_rock_falling_07"], db = -13.0, pitch = 1.35},
	dl_clack = {f = ["impactMining_000", "impactMining_002"], db = -17.0, pitch = 1.7},
	dl_mend = {f = ["amber_rewind"], db = -15.0, pitch = 0.85},
	dl_snap = {f = ["impactMining_002"], db = -12.0, pitch = 2.3},
	dl_break = {f = ["impactGlass_light_000", "impactGlass_light_001"], db = -6.0, pitch = 1.5},
	yaga_rise = {f = ["amb/barrow/chain_0", "amb/barrow/chain_1"], all = true, db = -9.0, pitch = 0.8},
	yaga_kindle = {f = ["amb/seam/flame"], db = -15.0, pitch = 1.6},
	yaga_blaze = {f = ["amb/seam/flame", "roar_06"], all = true, db = -6.0, pitch = 0.6},
	steed_hoof = {f = ["amb/copper/hoof_0", "amb/copper/hoof_1"], db = -6.0, pitch = 0.7},
	steed_hoof_far = {f = ["amb/copper/hoof_0", "amb/copper/hoof_1"], db = -19.0, pitch = 0.8},
	# (lower, and a roar under it: a scream, not a pony's whinny)
	steed_neigh = {f = ["amb/copper/neigh_0", "roar_05"], all = true, db = -8.0, pitch = 0.68},
	# (`amb/fire/burn` is a fifteen-second bed: played at every blow it never stopped — «a noise like surf, all the
	# time»; a second and a half cut from it now, `amb/horse/flame`)
	steed_blow = {f = ["amb/copper/snort_0", "amb/horse/flame", "roar_06"], all = true, db = -8.0, pitch = 0.7},
	fox_fires = {f = ["amb/seam/flame"], db = -15.0, pitch = 1.5},
	# (27.12) the cabinet under a finger (CabinetLife, CabinetBook): from what the game has
	cab_page = {f = ["bookFlip1"], db = -5.0},
	cab_touch = {f = ["cab_touch"], db = -8.0},
	cab_owl = {f = ["cab_owl"], db = -22.0},
	cab_creak = {f = ["amb/copper/creak_0", "amb/copper/creak_1", "amb/copper/creak_2"], db = -25.0},
	cab_drip = {f = ["cab_drip"], db = -11.0, exact = true},
	cab_fire = {f = ["amb/horse/flame", "amb/seam/flame"], all = true, db = -9.0, pitch = 0.9},
	cab_lamp = {f = ["amb/barrow/chain_0", "amb/barrow/chain_1"], db = -17.0, pitch = 1.5},
	cab_log = {f = ["impactPlank_medium_000", "chips-collide-1"], all = true, db = -9.0, pitch = 0.75},
	cab_switch = {f = ["switch_002"], db = -8.0, pitch = 1.1},
	cab_iron = {f = ["metalLatch"], db = -12.0, pitch = 1.15},
	cab_wood = {f = ["bookPlace1", "bookPlace2", "bookPlace3"], db = -10.0, pitch = 0.85},
	cab_cloth = {f = ["bookFlip1"], db = -15.0, pitch = 0.6},
	cab_leaf = {f = ["bookFlip1"], db = -20.0, pitch = 1.7},
	cab_door = {f = ["impactPlank_medium_000"], db = -8.0, pitch = 0.6},
	cab_drawer = {f = ["bookPlace2"], db = -7.0, pitch = 0.6},
	cab_glass = {f = ["bfh1_glass_hit_01", "bfh1_glass_hit_02"], db = -20.0, pitch = 1.3},
	cab_geode = {f = ["reveal_1"], db = -14.0, pitch = 0.9},
	glass_tap = {f = ["bfh1_glass_hit_01", "bfh1_glass_hit_02"], db = -18.0, pitch = 1.5},
	# (2.12) the surge of the dragon fire (CardDragon): a bowl note and a glitter of chimes over it, soft
	dragon_ring = {f = ["bowl_ping", "magical_5"], all = true, db = -16.0, pitch = 1.3},
	# buttons and windows: a book set down, a page turned (Kenney RPG Audio) — the old digital clicks were out of place
	click = {f = ["bookPlace1", "bookPlace2", "bookPlace3"], db = -10.0},
	tab = {f = ["switch_002"], db = -8.0},
	open = {f = ["bookFlip1"], db = 1.0},
	# the resonator rings like a singing bowl (BigSoundBank #1109); gas gurgles over a muffled hiss (bubbles + steam, CC0)
	zap = {f = ["bowl_ping"], db = -8.0},
	gas = {f = ["gas_0", "gas_1", "gas_2"], db = -8.0},
	# the Kraken (Whalebone Cove): the sea's own recordings (amb/sea, a path with "/" is under assets/audio/) and the
	# creature roars taken deeper; "all" plays the takes together
	# Shubin (Whispering Seam): his cough (a recording, amb/seam), the gas's hiss, three knocks, the canary
	sh_cough = {f = ["amb/seam/cough_0", "amb/seam/cough_1", "amb/seam/cough_2"], db = -2.0},
	sh_sigh = {f = ["amb/seam/hiss"], db = -6.0, pitch = 0.8},
	sh_knock = {f = ["amb/seam/knock"], db = -2.0},
	sh_flame = {f = ["amb/seam/flame"], db = -3.0},
	sh_song = {f = ["amb/seam/canary_0", "amb/seam/canary_1", "amb/seam/canary_2", "amb/seam/canary_3", "amb/seam/canary_4", "amb/seam/canary_5"], db = -10.0},
	sh_cheep = {f = ["amb/seam/cheep"], db = -6.0},
	sh_wake = {f = ["amb/seam/cough_0", "roar_05"], all = true, db = -2.0, pitch = 0.6},
	kr_roar = {f = ["roar_04", "roar_05", "roar_06"], db = -3.0, pitch = 0.62},
	kr_phase = {f = ["amb/sea/crash_0", "roar_05"], all = true, db = -2.0, pitch = 0.8},
	kr_rise = {f = ["amb/sea/crash_1", "amb/sea/crash_2"], db = -3.0, pitch = 0.85},
	kr_tentacle = {f = ["amb/sea/squelch"], db = -3.0, pitch = 0.8},
	kr_cut = {f = ["amb/sea/squelch"], db = -6.0, pitch = 1.35},
	kr_drag = {f = ["amb/sea/squelch", "amb/sea/bubble_0"], all = true, db = -4.0, pitch = 0.7},
	kr_ink = {f = ["gas_0", "gas_1", "gas_2"], db = -5.0, pitch = 0.6},
	kr_tide = {f = ["amb/sea/crash_0", "amb/sea/crash_1"], db = -7.0, pitch = 1.1},
	kr_maelstrom = {f = ["amb/sea/bubble_0", "amb/sea/bubble_1", "amb/sea/bubble_2"], db = -8.0, pitch = 0.55},
	kr_suck = {f = ["amb/sea/bubble_0", "amb/sea/squelch"], all = true, db = -5.0, pitch = 0.5},
	kr_eye = {f = ["weird_08", "weird_09"], db = -3.0, pitch = 0.6},
	kr_gulls = {f = ["amb/sea/gull_1", "amb/sea/gull_2", "amb/sea/gull_4"], all = true, db = -6.0},
	# (14.12) the lurker (CardLurker): a word dragged under — a wet gulp and the water closing over it (the only sound
	# it has: the user wanted none, then «without one at all it is bad» for this one moment)
	lurk_gulp = {f = ["amb/sea/squelch", "amb/sea/bubble_0"], all = true, db = -9.0, pitch = 0.8},
	kr_drown = {f = ["amb/sea/deep", "amb/sea/bubble_0"], all = true, db = -2.0, pitch = 0.8},
	# Brontes (Fire Horizon): the mine's own forge recordings (amb/fire: his hammer, the anvil's ring, burning sulphur,
	# steam), the storm's thunder for his bolt, the creature roars taken low for a giant
	br_roar = {f = ["roar_04", "roar_05", "roar_06"], db = -3.0, pitch = 0.5},
	br_phase = {f = ["amb/fire/hammer_1", "roar_05"], all = true, db = -1.0, pitch = 0.6},
	br_hammer = {f = ["amb/fire/hammer_0", "amb/fire/hammer_2", "impactPunch_heavy_000"], all = true, db = 0.0, pitch = 0.9},
	br_clang = {f = ["amb/fire/ring"], db = -6.0, pitch = 1.25, step = 0.1},
	br_anvil = {f = ["amb/fire/ring", "impactMining_001"], all = true, db = -4.0, pitch = 0.8},
	br_bellows = {f = ["amb/fire/steam", "breath_02"], all = true, db = -5.0, pitch = 0.7},
	br_pour = {f = ["amb/fire/burn", "gas_1"], all = true, db = -5.0, pitch = 0.8},
	br_run = {f = ["gas_0", "gas_2"], db = -9.0, pitch = 0.7},
	br_take = {f = ["amb/fire/ring", "amb/fire/sparks"], all = true, db = -7.0, pitch = 0.6},
	br_bolt = {f = ["amb/sea/thunder_near_0", "amb/sea/thunder_near_1"], db = 0.0},
	br_daze = {f = ["amb/fire/ring", "magical_5"], all = true, db = -3.0, pitch = 0.55},
	# the apprentice (Proval): the ice cracks when he is hurt; a shard torn out of him - the heart's beat under the gate's groan
	ap_hurt = {f = ["amb/ice/crack_0", "amb/ice/crack_1", "amb/ice/crack_2"], db = -3.0, pitch = 0.8},
	ap_phase = {f = ["amb/ice/heart", "amb/ice/gate"], all = true, db = -1.0},
}
const MUSIC := {home = ["res://assets/audio/music/home.ogg"], level = ["res://assets/audio/music/level1.ogg", "res://assets/audio/music/level2.ogg"],
	# a mine's own: "<track>_<area>" wins over "<track>"
	# for now one theme per mine, at home and in its levels
	home_0 = ["res://assets/audio/music/home_adit.ogg"], level_0 = ["res://assets/audio/music/home_adit.ogg"],
	home_1 = ["res://assets/audio/music/home_copper.ogg"], level_1 = ["res://assets/audio/music/home_copper.ogg"],
	home_2 = ["res://assets/audio/music/home_cove.ogg"], level_2 = ["res://assets/audio/music/home_cove.ogg"],
	home_3 = ["res://assets/audio/music/home_fire.ogg"], level_3 = ["res://assets/audio/music/home_fire.ogg"],
	home_4 = ["res://assets/audio/music/home_proval.ogg"], level_4 = ["res://assets/audio/music/home_proval.ogg"],
	home_5 = ["res://assets/audio/music/home_hollow.ogg"], level_5 = ["res://assets/audio/music/home_hollow.ogg"],
	home_6 = ["res://assets/audio/music/home_barrow.ogg"], level_6 = ["res://assets/audio/music/home_barrow.ogg"],
	home_7 = ["res://assets/audio/music/home_seam.ogg"], level_7 = ["res://assets/audio/music/home_seam.ogg"],
	# a boss's own theme: "boss_<id>"
	boss_poloz = ["res://assets/audio/music/boss_poloz.mp3"],
	boss_mistress = ["res://assets/audio/music/boss_mistress.mp3"],
	boss_kraken = ["res://assets/audio/music/boss_kraken.ogg"]}
## where a Suno track's loop starts (s): its intro plays once (prototype/tools/music_loop.py finds the cut)
const LOOP_AT := {"res://assets/audio/music/home_adit.ogg": 11.7, "res://assets/audio/music/home_copper.ogg": 19.3, "res://assets/audio/music/home_cove.ogg": 48.25,
	"res://assets/audio/music/boss_kraken.ogg": 57.65, "res://assets/audio/music/home_fire.ogg": 49.35,
	"res://assets/audio/music/home_proval.ogg": 55.05, "res://assets/audio/music/home_hollow.ogg": 51.9,
	"res://assets/audio/music/home_barrow.ogg": 55.95, "res://assets/audio/music/home_seam.ogg": 57.55}
const MUSIC_DB := -14.0
## the home screen's ambience (MineAmb): far off and behind rock — muffled, a little cave reverb, well under the music
const AMB_BUS := "Amb"
const AMB_DB := -15.0

var _cache := {}
var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: Array[AudioStreamPlayer] = []
var _fade: Tween
var _cur := 0
var _track := ""
var _level_i := 0
var _click_at := -1.0

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)

func play(sfx_name: String, arg := 0, gain_db := 0.0) -> void:
	if Save.d.get("mute", false): return
	if sfx_name == "reveal": sfx_name = "reveal_%d" % clampi(arg, 0, 4)
	# a press sounds as the book set down, even when it opens a window: the window's page turn is only for
	# windows that come up by themselves (a win, a loss, a find)
	var now := Time.get_ticks_msec() / 1000.0
	if sfx_name == "click": _click_at = now
	elif sfx_name == "open" and now - _click_at < 0.25: return
	if SAMPLES.has(sfx_name):
		var d: Dictionary = SAMPLES[sfx_name]
		var takes: Array = d.f
		# («pick»: the caller names the take — a jaw is kept in step with it; «exact»: no shake of pitch, nor of its pace)
		var pick: Array = takes if d.get("all", false) else [takes[(arg if d.get("pick", false) else randi()) % takes.size()]]
		for f in pick:
			var p := _player()
			p.stream = _sample(f)
			p.volume_db = d.get("db", 0.0) + gain_db
			p.pitch_scale = float(d.get("pitch", 1.0)) * (1.0 + float(d.get("step", 0.0)) * mini(arg, 10)) * randf_range(0.96, 1.04)
			if d.get("exact", false): p.pitch_scale = float(d.get("pitch", 1.0))
			p.play()
		if not d.get("synth", false):
			return
	var key := "%s%d" % [sfx_name, arg]
	if not _cache.has(key):
		_cache[key] = _make(sfx_name, arg)
	var sp := _player()
	sp.stream = _cache[key]
	sp.volume_db = gain_db
	sp.pitch_scale = 1.0
	sp.play()

## (14.12) every recorded sound, read now (the loading screen) — not off disk the first time it plays, in the middle
## of an effect
func request_all() -> void:
	for f in _sample_files():
		if not _streams.has(f): ResourceLoader.load_threaded_request(_sample_path(f), "", true)

func preload_all() -> void:
	for f in _sample_files():
		if _streams.has(f): continue
		var path := _sample_path(f)
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE: _sample(f)
		else: _streams[f] = ResourceLoader.load_threaded_get(path)

func _sample_files() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in SAMPLES.values():
		for f in (d.f as Array):
			if not out.has(String(f)): out.append(String(f))
	return out

func _sample_path(f: String) -> String:
	return ("res://assets/audio/" if "/" in f else SFX) + f + ".ogg"

func _player() -> AudioStreamPlayer:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	return p

func _sample(f: String) -> AudioStream:
	if not _streams.has(f):
		_streams[f] = load(("res://assets/audio/" if "/" in f else SFX) + f + ".ogg")
	return _streams[f]

## background music for "home" or "level": cross-fades to it (levels alternate between their two loops)
var _in_cabinet := false
func music(track: String, cabinet := false) -> void:
	if Reveal.chips_max > 0: return   # the showcase's recordings: only the game's sounds, the film brings its own music
	var balance_changed := _in_cabinet != cabinet
	_in_cabinet = cabinet
	var own := "%s_%d" % [track, Save.area()]
	if MUSIC.has(own): track = own
	if track == _track and _music[_cur].playing:
		if balance_changed: duck(0., .75)
		return
	_track = track
	var list: Array = MUSIC[track]
	var path: String = list[_level_i % list.size()]
	if track.begins_with("level"): _level_i += 1
	# the same theme on both screens plays on without a restart
	if _music[_cur].playing and _music[_cur].stream and _music[_cur].stream.resource_path == path:
		if balance_changed: duck(0., .75)
		return
	var st: AudioStream = load(path)
	st.set("loop", true)   # Ogg and MP3 both loop
	st.set("loop_offset", LOOP_AT.get(path, 0.0))
	var old := _music[_cur]
	_cur = 1 - _cur
	var nw := _music[_cur]
	nw.stream = st
	nw.volume_db = -40.0
	nw.play()
	# a cross-fade still running would stop the player this one starts
	if _fade and _fade.is_valid(): _fade.kill()
	var tw := create_tween().set_parallel(true)
	_fade = tw
	tw.tween_property(nw, "volume_db", _music_db(), 1.2)
	tw.tween_property(old, "volume_db", -60.0, 0.9)
	tw.chain().tween_callback(old.stop)

## the music dies away to silence (a boss's theme as it falls); the next music() starts afresh
func music_fade(sec: float) -> void:
	var p := _music[_cur]
	_track = ""
	if _fade and _fade.is_valid(): _fade.kill()
	var tw := create_tween()
	_fade = tw
	# eased out: most of the drop comes late, the theme seems to sink rather than switch off
	tw.tween_property(p, "volume_db", -60.0, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.stop)

## the music sunk under something louder for a while: by so many decibels, 0 - back
func duck(db: float, sec := 0.4) -> void:
	if music_off() or not _music[_cur].playing: return
	if _fade and _fade.is_valid(): _fade.kill()
	_music[1 - _cur].stop()
	_fade = create_tween()
	_fade.tween_property(_music[_cur], "volume_db", _music_db() - db, sec)

## the music off ("effects only" in the settings, or `nomusic` for a test run - not saved)
var no_music := false
func music_off() -> bool:
	return no_music or Save.d.get("mute", false) or Save.d.get("no_music", false)

func _music_db() -> float:
	return -80.0 if music_off() else MUSIC_DB - (8. if _in_cabinet else 0.)

## sound switched on or off, or the music alone
func apply_mute() -> void:
	if _fade and _fade.is_valid(): _fade.kill()
	_music[_cur].volume_db = _music_db()
	var b := AudioServer.get_bus_index(AMB_BUS)
	if b >= 0: AudioServer.set_bus_mute(b, Save.d.get("mute", false))

## the "Amb" bus, made on first use: low-pass + reverb, sent to Master
func amb_bus() -> void:
	if AudioServer.get_bus_index(AMB_BUS) >= 0: return
	AudioServer.add_bus()
	var b := AudioServer.bus_count - 1
	AudioServer.set_bus_name(b, AMB_BUS)
	AudioServer.set_bus_send(b, "Master")
	AudioServer.set_bus_volume_db(b, AMB_DB)
	AudioServer.set_bus_mute(b, Save.d.get("mute", false))
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 2200.0
	AudioServer.add_bus_effect(b, lp)
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.7
	rv.damping = 0.6
	rv.spread = 0.8
	rv.dry = 0.8
	rv.wet = 0.3
	AudioServer.add_bus_effect(b, rv)

## one take of the pick striking rock (shared with the board's "rock")
func pick_stream() -> AudioStream:
	var takes: Array = SAMPLES.rock.f
	return _sample(takes[randi() % takes.size()])

## light taps for hits, a longer thump for blasts.
## On iPhone every call starts its own haptic player; a burst of overlapping ones (a cascade of blasts) now and then
## left one running for good, until the app was put away. So: one at a time, never longer than BUZZ_MAX
const BUZZ_MAX := 120
var _buzz_until := 0

## a tap of the phone's haptics. Off with the game's own Vibration switch (Settings); the phone's own settings rule
## too — iOS plays no app haptics with Accessibility → Touch → Vibration off, and none at all in Low Power Mode
## (an app cannot read those switches: the system just stays still). (19.11: the sound's mute no longer silences it —
## the two are separate switches now)
func buzz(ms := 20) -> void:
	if Save.d.get("no_buzz", false): return
	var now := Time.get_ticks_msec()
	if now < _buzz_until: return
	ms = clampi(ms, 1, BUZZ_MAX)
	_buzz_until = now + ms + 40
	Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- synth

func _make(n: String, k: int) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	buf.resize(int(RATE * 1.3))
	buf.fill(0.0)
	match n:
		"swap": _noise(buf, 0.08, 1800, 0.08, "band")
		"bad":
			_tone(buf, 140, 0, 0.14, 0.05, "sine", 0.6)
			_noise(buf, 0.07, 450, 0.08, "low")
		"pop":
			var f := 520.0 * pow(1.12, mini(10, k))
			_tone(buf, f, 0, 0.12, 0.07, "triangle", 1.6)
			_tone(buf, f * 2, 0.02, 0.08, 0.03, "sine")
		"rock":
			_noise(buf, 0.15, 600, 0.25, "low")
			_tone(buf, 110, 0, 0.1, 0.06, "square", 0.6)
		"boom":
			_noise(buf, 0.6, 160, 0.5, "low")
			_tone(buf, 70, 0, 0.4, 0.12, "saw", 0.5)
		"rocket": _noise(buf, 0.35, 2600, 0.15, "high")
		"special":
			for i in 3: _tone(buf, [660, 880, 1320][i], i * 0.05, 0.18, 0.05, "triangle")
		"coin":
			_tone(buf, 1568, 0, 0.08, 0.06, "square")
			_tone(buf, 2093, 0.06, 0.12, 0.05, "square")
		"crack":
			_noise(buf, 0.18, 2600 + k * 500, 0.4, "high")
			_tone(buf, 300 - k * 40, 0, 0.08, 0.06, "square")
	# trim the silent tail and convert to 16-bit PCM
	var last := buf.size() - 1
	while last > 0 and absf(buf[last]) < 0.0005: last -= 1
	var data := PackedByteArray()
	data.resize((last + 1) * 2)
	for i in last + 1:
		data.encode_s16(i * 2, int(clampf(buf[i] * 2.2, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _env(t: float, dur: float) -> float:
	if t < 0.008: return t / 0.008
	return pow(0.0001, (t - 0.008) / maxf(0.001, dur - 0.008))

func _tone(buf: PackedFloat32Array, f: float, at: float, dur: float, vol: float, type := "sine", slide := 0.0) -> void:
	var i0 := int(at * RATE)
	var nsamp := int(dur * RATE)
	var phase := 0.0
	for i in nsamp:
		if i0 + i >= buf.size(): break
		var t := i / float(RATE)
		var freq := f * pow(slide, t / dur) if slide > 0.0 else f
		phase = fmod(phase + freq / RATE, 1.0)
		var s := 0.0
		match type:
			"sine": s = sin(phase * TAU)
			"triangle": s = 1.0 - 4.0 * absf(phase - 0.5)
			"square": s = 1.0 if phase < 0.5 else -1.0
			"saw": s = 2.0 * phase - 1.0
		buf[i0 + i] += s * vol * _env(t, dur)

func _noise(buf: PackedFloat32Array, dur: float, freq: float, vol: float, type: String) -> void:
	var nsamp := int(dur * RATE)
	var a_lo := 1.0 - exp(-TAU * freq * (1.4 if type == "band" else 1.0) / RATE)
	var a_hi := 1.0 - exp(-TAU * freq * (0.7 if type == "band" else 1.0) / RATE)
	var lo := 0.0
	var hi_lo := 0.0
	for i in nsamp:
		if i >= buf.size(): break
		var x := (randf() * 2.0 - 1.0) * pow(1.0 - i / float(nsamp), 2.0)
		var y := 0.0
		match type:
			"low":
				lo += a_lo * (x - lo)
				y = lo
			"high":
				hi_lo += a_hi * (x - hi_lo)
				y = x - hi_lo
			"band":
				hi_lo += a_hi * (x - hi_lo)
				var h := x - hi_lo
				lo += a_lo * (h - lo)
				y = lo * 2.0
		buf[i] += y * vol
