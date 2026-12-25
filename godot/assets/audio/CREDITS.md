# Музыка и звуки

Всё — под лицензией CC0 (общественное достояние): можно использовать без ограничений и без указания авторства.

## Музыка (`music/`)

MintoDog, серия «For Puzzle Game», [OpenGameArt](https://opengameart.org/content/for-puzzle-game-mintodogs-music):

- `home.ogg` — [Cozy Puzzle Stage Select](https://opengameart.org/content/cozy-puzzle-stage-select) (главный экран, депо, музей)
- `level1.ogg` — [Cozy Puzzle In-Game 1](https://opengameart.org/content/cozy-puzzle-in-game-1) (уровни, по очереди со вторым)
- `level2.ogg` — [Cozy Puzzle In-Game 2](https://opengameart.org/content/cozy-puzzle-in-game-2)

Все три зациклены (`loop` ставится в `Sfx.music`).

## Звуки (`sfx/`)

[Kenney](https://kenney.nl), пакеты [Impact Sounds](https://kenney.nl/assets/impact-sounds),
[Interface Sounds](https://kenney.nl/assets/interface-sounds), [Casino Audio](https://kenney.nl/assets/casino-audio)
и [Music Jingles](https://kenney.nl/assets/music-jingles). Какой звук на что — таблица `SAMPLES` в `scripts/autoload/sfx.gd`.
Ракета, молния и газ по-прежнему синтезируются, а под взрывом синтезированный удар лежит вторым слоем.

- `music/boss_poloz.mp3` — «Crystal Mine Serpent», тема боя с Великим Полозом; сделана владельцем проекта.
- `music/boss_mistress.mp3` — «The Green Stone», тема боя с Хозяйкой Медной горы (женский вокал); сделана владельцем проекта.
- `music/home_adit.ogg` — «Deep Mine Drones», главный экран рудника 1 (Old Adit); сделана владельцем проекта (Suno).
  Зациклена `prototype/tools/music_loop.py`: вступление один раз, петля с 11,7 с (`Sfx.LOOP_AT`), концовка срезана.
- `music/home_copper.ogg` — «Spirit of the Deep», главный экран рудника 2 (Copper Mountain); сделана владельцем проекта (Suno).
  Петля с 19,3 с, так же.
- `music/home_cove.ogg` — «Buoy Call», главный экран и уровни рудника 3 (Whalebone Cove); сделана владельцем проекта (Suno).
  Петля с 48,25 с, конец на 162,7 с.
- `music/boss_kraken.ogg` — «tempest mariana», тема боя с Кракеном; сделана владельцем проекта (Suno). Петля с 57,65 с, конец на 162,65 с.
- `music/home_fire.ogg` — «Eolo Sotterraneo», главный экран и уровни рудника 4 (Fire Horizon); сделана владельцем проекта (Suno). Петля с 49,35 с, конец на 127,7 с (тихое начало и щелчок записи срезаны).

## Звуки рудника 2 и Хозяйки (`sfx/`, CC0, OpenGameArt)

- `bfh1_*` — rubberduck, [75 CC0 breaking / falling / hit sfx](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx):
  корка, почка, обвал.
- `bug_*`, `breath_02`, `weird_*`, `roar_*` — rubberduck, [80 CC0 creature SFX #2](https://opengameart.org/content/80-cc0-creture-sfx-2):
  ящерки, шипение Хозяйки, смена фазы.
- `magical_*` — JaggedStone, [Magic Spell SFX](https://opengameart.org/content/magic-spell-sfx): цветение каменного цветка.

## Звуки главного экрана (`amb/`, CC0, OpenGameArt)

Нарезаны и переведены в моно `prototype/tools/amb_kit.py`; глушение и эхо — шина `Amb` в игре (`Sfx.amb_bus`).

- `cave.ogg` — JaggedStone, [Loopable Dungeon Ambience](https://opengameart.org/content/loopable-dungeon-ambience) (первые 60 с, шов сведён).
- `crickets.ogg` — Wolfgang_ (в примечании — Ted Kerr), [Crickets Ambient Noise - loopable](https://opengameart.org/content/crickets-ambient-noise-loopable).
- `winch_0/1.ogg` — bart, [Chain winch sounds](https://opengameart.org/content/chain-winch-sounds).
- `cart_0/1.ogg` — синтезированы (гул, стук на стыках рельсов, скрип) тем же скриптом.
- Кирка — те же Kenney `impactMining_*`, что и на поле.

## Кнопки, окна, резонатор, газ (`sfx/`, CC0) — вместо синтезированных и «цифровых» щелчков

Нарезаны `prototype/tools/sfx_cut.py`.

- `bookPlace1..3`, `bookFlip1` — Kenney, [RPG Audio / 50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects): кнопки и окна.
- `bowl_ping` — Joseph Sardin, [BigSoundBank #1109 «Tibetan bowl singing»](https://bigsoundbank.com/tibetan-bowl-singing-s1109.html): резонатор (3 с установившегося звона).
- `gas_0..2` — бульканье (rubberduck, [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx);
  BMacZero, [Bubble Sound Effects](https://opengameart.org/content/bubble-sound-effects)) поверх приглушённого шипения
  (bart, [Steam release sounds](https://opengameart.org/content/steam-release-sounds)).
- `win_geode`, `lose_rockfall` — конец уровня вместо саксофонных джинглов Kenney, собраны в `sfx_cut.py` из звуков игры:
  победа — раскалывается жеода (`bfh1_rock_breaking_03`, `impactGlass_light_*` по нарастающей, `magical_5`, `bowl_ping` выше),
  поражение — обвал (`bfh1_rock_falling_07/04`, `bowl_ping` на октаву ниже и глуше, `impactBell_heavy_000` вдвое медленнее).
  Неудачный ход `bad` — те же камни, что при перестановке, ниже и тише, плюс мягкий синтезированный удар (вместо `error_006`).
- `reveal_0..4` — открытие находки вместо саксофонных `jingles_SAX10/16`: звоны `impactGlass_light_*` вверх по пентатонике
  (чем реже, тем больше), `magical_5`, высокий `bowl_ping`, у легендарной — медленный `impactBell_heavy_000`. `build_knock` —
  стройка вместо цифрового `confirmation_002`: доска и два удара молотка (`impactPlank_medium_000`) + латунная защёлка
  `metalLatch` (Kenney RPG Audio). Всё собрано в `sfx_cut.py`.

## Звуки экрана рудника 2 Copper Mountain (`amb/copper/`, CC0)

Собраны `prototype/tools/amb_copper.py`, играются `CopperSounds` через приглушённую шину `Amb`.

- `falls` — водопад у мельницы: ручей rubberduck (`loop_water_02`, [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx)) + синтезированный гул падающей воды.
- `furnace` — домна: PagDev, [Fireplace sound loop](https://opengameart.org/content/fireplace-sound-loop) + синтезированный низкий гул пламени.
- `chuff_0..2` — пар машины: bart, [Steam release sounds](https://opengameart.org/content/steam-release-sounds).
- `creak_0..2`, `wings_0..1`, `rivet_0..2` — Kenney RPG Audio (`creak1..3` ниже, `cloth1/3` быстрее — взмахи крыльев, `metalPot1..3` — клёпка).
- `crow_0..2` — zeroisnotnull, [crow caw](https://opengameart.org/content/crow-caw), три высоты.
- `meow` — IgnasD, [Meow](https://opengameart.org/content/meow).
- `bell` — колокол башни: `sfx/impactBell_heavy_000` медленнее и глуше.
- `coo_0..2` — голуби: mary905, [Dove cooing](https://commons.wikimedia.org/wiki/File:Dove_cooing.ogg) (Wikimedia Commons, общественное достояние), три фразы.
- `neigh_0..2`, `snort_0..1`, `hoof_0..1`, `wings_2` — Joseph Sardin, BigSoundBank (CC0): ржание #1/#3/#5
  ([#0284](https://bigsoundbank.com/neighing-of-a-horse-1-s0284.html), [#0863](https://bigsoundbank.com/horse-neighing-3-s0863.html), [#1542](https://bigsoundbank.com/horse-neighing-5-s1542.html)),
  дыхание #3/#4 ([#0287](https://bigsoundbank.com/breath-horse-3-s0287.html), [#1543](https://bigsoundbank.com/breath-horse-4-s1543.html)),
  копыта ([#0289](https://bigsoundbank.com/horses-s0289.html)), взлёт голубя ([#0840](https://bigsoundbank.com/flight-of-a-pigeon-s0840.html)).

## Звуки экрана рудника 3 Whalebone Cove — записи (`amb/sea/`)

Нарезаны `prototype/tools/amb_sea_rec.py` (заменили синтезированные прибой, удары волн и чаек; гул и хлюпанье Кракена — синтез `amb_sea.py`).

- `surf`, `crash_0..2` — Joseph Sardin, BigSoundBank (CC0): [Sea: Waves #0266](https://bigsoundbank.com/sea-waves-s0266.html), волны о скалу «Cliff #1» #2570.
- `gull_0..4` — [Gull 1](https://commons.wikimedia.org/wiki/File:Gull_1.ogg) (Wikimedia Commons, общественное достояние); `gull_5..6` — дальние, из [Gulls on the Harbor #2573](https://bigsoundbank.com/detail-2573-gulls-on-the-harbor.html) (CC0).
- `horn` — туманный горн маяка: [Original foghorn at East Brother Island Lighthouse](https://commons.wikimedia.org/wiki/File:Original_foghorn_at_East_Brother_Island_Lighthouse.ogg) (CC0).
- `lap` — лодка у причала: [Boat by a wharf 3](https://commons.wikimedia.org/wiki/File:Boat_by_a_wharf_3.ogg) (общественное достояние).
- `under` — море в разрезе: те же волны глухо + `loop_bubbles_02` rubberduck (CC0); `bubble_0..2` — пузыри водолаза (rubberduck `bubble_01..03`).
- `tryworks` — салотопня: `amb/copper/furnace` + `loop_bubbles_1` (rubberduck).
- `thunder_near_0..1`, `thunder_far_0..2` — гром: Joseph Sardin, BigSoundBank (CC0), одиночные удары без дождя
  [#1](https://bigsoundbank.com/thunder-s2718.html), #3, #4, [#5](https://bigsoundbank.com/thunder-5-s3116.html), [#7](https://bigsoundbank.com/thunder-7-s3180.html)
  (`prototype/tools/amb_storm_rec.py`, у близкого удара сверху короткий синтезированный треск); огни святого Эльма `elmo` — синтез `amb_storm.py`.

## Звуки экрана рудника 4 Fire Horizon — записи (`amb/fire/`)

Нарезаны `prototype/tools/amb_fire_rec.py` (вместо синтеза `amb_fire.py`; синтезом остался только холодный ветер `wind`).
Joseph Sardin и Pablo Bergel, BigSoundBank (CC0):

- `hammer_0..2`, `ring` — наковальня [Anvil #1](https://bigsoundbank.com/anvil-1-s3589.html), [Anvil #2](https://bigsoundbank.com/anvil-2-s3590.html), замедлены ×0,45 / ×0,62 (молот великана, ворота кузни).
- `cicadas` — [Cicada 1, long](https://bigsoundbank.com/detail-2397-cicada-1-long.html).
- `stream` — [Forest and stream #2](https://bigsoundbank.com/sound-2714-forest-and-stream-2.html); `drip` — [Drops of water #1](https://bigsoundbank.com/drops-of-water-1-s1384.html).
- `donkey_0..1` — [Donkeys, braying](https://bigsoundbank.com/sound-1548-donkeys-braying.html), Donkey braying #3 (#1551).
- `goat_0..1` — [Bleating Goat #1](https://bigsoundbank.com/detail-0279-bleating-goat-1.html), [#2](https://bigsoundbank.com/detail-0280-bleating-goat-2.html).
- `burn`, `sparks` — огонь PagDev ([Fireplace sound loop](https://opengameart.org/content/fireplace-sound-loop)) + синтезированный гул; `river` — пузыри rubberduck замедленные + гул;
  `steam` — bart, [Steam release sounds](https://opengameart.org/content/steam-release-sounds).

## Звуки экрана рудника 5 Proval (`amb/ice/`)

Нарезаны `prototype/tools/amb_proval.py` из записей Wikimedia Commons:

- `wind`, `gust_0..2` — [Howling wind.ogg](https://commons.wikimedia.org/wiki/File:Howling_wind.ogg) (CC0).
- `howl_0..1` — [Jem howls.ogg](https://commons.wikimedia.org/wiki/File:Jem_howls.ogg) (public domain).
- `piano` — Шопен, ноктюрн op. 27 № 1, [Chopin Nocturne Op.27 No.1.oga](https://commons.wikimedia.org/wiki/File:Chopin_Nocturne_Op.27_No.1.oga) (public domain), приглушён «сквозь стены».
- `accordion` — [Accordion registers.ogg](https://commons.wikimedia.org/wiki/File:Accordion_registers.ogg) (public domain).
- `crack_0..2` — [Bones breaking wood fire ice crackling.ogg](https://commons.wikimedia.org/wiki/File:Bones_breaking_wood_fire_ice_crackling.ogg) (public domain).
- `hum` (генератор ТЭЦ), `heart` (двойной удар сердца снизу), `gate` (стон гномьих врат) — синтез.

## Whispering Seam (`amb/seam`, `prototype/tools/amb_seam.py`)

- `canary_0..5`, `cheep` — песни домашней канарейки M1: Giraudon, Trouvain, Cazala, Del Negro, Hinaut, «Labeled songs of domestic canary M1 (Serinus canaria)», Zenodo 2021, [doi:10.5281/zenodo.4736597](https://zenodo.org/records/4736597) (CC BY 4.0); вырезаны фразы, срезан гул камеры.
- `cough_0..2` — [old man cough](https://opengameart.org/content/old-man-cough), AntumDeluge, OpenGameArt (CC0): приступ, его начало, мелкое покашливание; ниже тоном, с эхом штрека.
- `knock` — три удара `impactPlank_medium_000` (Kenney, CC0, уже в игре) с эхом.
- `hiss` (газ), `flame` (вспышка газа), `bell` (сигнальный колокол), `whistle` (гудок парохода) — синтез.
- `maiden_laugh_0..1` — Joseph Sardin, [BigSoundBank #1660 «Laughter of children»](https://bigsoundbank.com/laughter-of-children-s1660.html) (CC0): два смешка девочки (0,10–0,48 и 2,76–3,13 с), смех Огневушки (`prototype/tools/maiden_laugh.py`).

- `amb/sea/whale_0..7.ogg` — whale calls cut from NOAA PMEL Acoustics Program hydrophone recordings (Alaska humpback; blue whales of the NE Pacific, W Pacific, Atlantic and S Pacific and the "52 Hz" whale, sped up 10x by NOAA), https://www.pmel.noaa.gov/acoustics/whales/sounds/ — US government work, public domain. Cut by `prototype/tools/amb_whale_rec.py`.

- `sfx/cham_wings.ogg` — шорох крыльев стрекозы (охота хамелеона): синтез, шум 1,2–6 кГц с биением 28 Гц, петля 2 с.

## amb/wolf (27.11, the wolf's moon: CardMoon)
- `howl_0..1`, `far_0..1` — [Wolf howls.ogg](https://commons.wikimedia.org/wiki/File:Wolf_howls.ogg), U.S. Fish and Wildlife Service (public domain, PD-USGov-FWS). Cut at 7.7–12.9 s and 20.2–26.0 s (one wolf), 0–3.5 s and 13.6–19.4 s (several together; for the pack far off: low-passed and echoed).

## sfx/cham_* (27.11, the chameleon: CardChameleon) — BigSoundBank, CC0
- `cham_wings` — [Fly and Glass](https://bigsoundbank.com/fly-and-glass-s0759.html), a big fly's steady flight at 10.3–16.9 s, looped (crossfaded), played lower.
- `cham_tongue` — the sharpest of [Tongue clicks](https://bigsoundbank.com/tongue-clicks-s1038.html), with the start of [Licking #1](https://bigsoundbank.com/licking-1-s0238.html) after it.
- `cham_catch` — [Licking #2](https://bigsoundbank.com/licking-2-s0239.html), its wet start.

## amb/fox (2.12, the kitsune fire: CardFox)
- `laugh_0` — [HyenaLaugh2.wav](https://freesound.org/people/sounagix/sounds/680845/), sounagix (CC0). Played higher in the game (×1.4).

## amb/bull (2.12, the bull's and the musk ox's thunder horns: CardBull)
- `bellow` — [Bovines - Cattle; Loud Bellow from Hereford Bull](https://freesound.org/people/TheKingOfGeeks360/sounds/827111/), TheKingOfGeeks360 (CC0).
- `huff_0..2` — [Bovines - American Bison; Nasal Huffs, Close Perspective](https://freesound.org/people/TheKingOfGeeks360/sounds/867549/), TheKingOfGeeks360 (CC0). Cut into three (0, 1.3, 2.5 s).

## amb/horse (2.12, the steed: CardSteed)
- `flame` — a second and a half cut from `amb/fire/burn` (its source above), faded.

## amb/rex (2.12, the tyrannosaur waking: CardRex)
- `roar_0`, `roar_1`, `growl` — [T-Rex Calls](https://freesound.org/people/CaveboyTup/sounds/529462/), CaveboyTup (CC0; made by its author from CC0 samples of an alligator, a lion and an elk). Cut: 4.2–8.1 s, 10.4–14.3 s, 19.6–21.9 s, faded.

## amb/yaga (10.12, Baba Yaga's laugh: CardYaga)
- `laugh_0` … `laugh_4` — [Witch Laughter/Cackle.wav](https://freesound.org/people/tedboothinnit/sounds/707058/), tedboothinnit (CC0): its five takes, cut 0.25–4.95, 5.75–10.1, 11.25–15.15, 16.5–19.35, 20.65–24.6 s, faded, levelled. `laugh_env.json` — each take's loudness, 30 a second (works the skull's jaw).

## amb/bear
- `roar_0..2`, `growl`, `huff` — гризли, [Grizzly Bear's Roar](https://www.nps.gov/subjects/bears/sounds.htm) (Служба национальных парков США, Йеллоустон, общественное достояние); нарезаны ffmpeg (срез ниже 55 Гц, громкость −16 LUFS).

## amb/lion
- `roar_0..2`, `growl_0..1` — львы, [G12-47-Lions Roaring](https://freesound.org/people/craigsmith/sounds/437980/) (Freesound, craigsmith, CC0); нарезаны ffmpeg (срез ниже 45 Гц, −16 LUFS).

## Станок огранщика (`sfx/lap_*`, CC0, Freesound)
Собраны `prototype/tools/lap_sounds_rec.py` (круг — вариант 1, шлифовка — вариант 2).
- `lap_run` — маховик печатного станка: kyles, [printing press spinning wheel](https://freesound.org/s/637769/).
- `lap_grind` — нож по точильному камню: martian, [knife sharpen whet stone](https://freesound.org/s/759963/).

## Раскрутка звёздного неба (`sfx/sky_*`, CC0, Freesound; выбраны пользователем)
Нарезаны `prototype/tools/sky_sounds.py`.
- `sky_wind` — ветер, пока небо крутится: sleepCircle, [wind.ogg](https://freesound.org/people/sleepCircle/sounds/22331/).
- `sky_rise` — нарастание перед срывом: martian, [magical rising wind or sea](https://freesound.org/people/martian/sounds/403003/).
- `sky_slam`, `sky_land` — удар и падение звезды (ниже и глуше): AudioPapkin, [Big impact](https://freesound.org/people/AudioPapkin/sounds/430977/).
- `sky_star` — полёт большой звезды: humanoide9000, [meteor flyby](https://freesound.org/people/humanoide9000/sounds/329029/).
