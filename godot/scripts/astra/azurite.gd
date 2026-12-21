## Azurite of Copper Mountain. The roll is pure, including the two
## collector forms. Condition only cuts away material after the roll.
extends RefCounted

const TITLE := "Azurite"
const INCLUDE_MALACHITE := true
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

enum Habit { LODE, SHEAF, BOOKS, ROSES, POCKET, FORK, SUN, SPINDLE }
const HABITS := ["lode","sheaf","books","rosettes","pocket","fork","sun","spindle"]
const SHARED := {
    "limonite":{"chance":0.144,"tint":Vector3(1.09,0.84,0.63),"density":0.92,"height":1.12},
    "druzy":{"chance":0.149,"scale":1.23,"density":-0.045,"slope":-0.14,"front":0.10,
        "tint":Vector3(0.82,0.95,1.08),"bounce":0.42}
}

static func rock_share(seed_v: int) -> Dictionary:
    return RockShare.roll(seed_v ^ 0x41c05b3,Vector3(0.24,0.46,0.65))

static func habit(seed_v: int) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x67a184e
    var u := rng.randf()
    if u<0.223: return Habit.LODE
    if u<0.395: return Habit.SHEAF
    if u<0.535: return Habit.BOOKS
    if u<0.692: return Habit.ROSES
    if u<0.795: return Habit.POCKET
    if u<0.94: return Atypical.choose(u,0.795,0.065,[Habit.FORK],Habit.SUN)
    return Habit.SPINDLE

# One key on the pair, exactly the companion species id used by Awards.
# "irid" gets its measured percentage only once we know the face areas.
static func genes(seed_v: int) -> Dictionary:
    var out := {}
    var form := habit(seed_v)
    match form:
        Habit.SUN: out["azurite_sun"]="Azurite sun"
        Habit.SPINDLE: out["azurite_spindle"]="Mistress' spindle"
        Habit.FORK: out[Atypical.KEY]=Atypical.LABEL
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_v ^ 0x72aef65
    var ink := rng.randf()
    if ink<0.144: out["azurite_ink"]="Imperial indigo"
    elif ink<0.285: out["azurite_petrol"]="Prussian azure"
    var pair := rng.randf()<0.302
    if INCLUDE_MALACHITE and pair: out["malachite"]="Malachite"
    # The suspended weave needs two tall shoulders. The other memories
    # are independent of habit. Leave the sun's fine radii uncovered.
    var weave := rng.randf()
    if form in [Habit.LODE,Habit.SHEAF,Habit.BOOKS,Habit.FORK] and weave<0.188:
        out["azurite_loom"]="Sky loom"
    var hour := rng.randf()<0.154
    if hour and form!=Habit.SUN: out["azurite_hour"]="Blue hour"
    if out.size()<5 and rng.randf()<0.119: out["azurite_spring"]="Indigo spring"
    if out.size()<5 and rng.randf()<0.167: out["irid"]="Rainbow film"
    if out.size()<5 and not hour and rng.randf()<0.18: out["zoned"]="Zoned"
    rng.seed = seed_v ^ 0x312f56
    for key in Inclusions.draw(rng,SHARED,0.0,Vector3.ZERO,false):
        if out.size()>=5: break
        if key=="limonite": out[key]="Limonite stains"
        elif not form in [Habit.SUN,Habit.ROSES,Habit.SPINDLE]: out[key]="Druzy coat"
    return out
