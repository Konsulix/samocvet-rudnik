## One cheap roll serves the collection, the mesh builder and the census.
## No growth test can silently remove a selected feature.
extends RefCounted

const Tufts := preload("res://scripts/astra/common/tufts.gd")
const Atypical := preload("res://scripts/astra/common/atypical.gd")
const RockShare := preload("res://scripts/astra/common/rock_share.gd")
const Inclusions := preload("res://scripts/astra/common/inclusions.gd")

enum Habit { SUMMIT, BANK, CUBES, SADDLE, TERRACE, SCREW, CASKET }
const NAMES := ["summit", "bank", "cubes", "saddle", "terrace", "screw", "casket"]
const TONES := ["cuprite_carmine", "cuprite_steel", "cuprite_cochineal"]
const LABELS := ["Carmine cuprite", "Steely cuprite", "Cochineal ore"]
const STAINS := {"limonite":{"chance":0.137, "tint":Vector3(1.13,0.96,0.66), "density":0.86, "height":0.77}}

var habit: Habit
var tone: int
var badges := {}
var limonite := false
var wear: float
var phase: float
var hand: float

static func rock_share(sd: int) -> Dictionary:
    return RockShare.roll(sd ^ 0x32bc7d21,Vector3(0.273,0.433,0.596))

func _init(sd: int, copper: bool, malachite: bool) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x399ad7b
    var u := rng.randf()
    if u<0.24: habit = Habit.SUMMIT
    elif u<0.414: habit = Habit.BANK
    elif u<0.57: habit = Habit.CUBES
    elif u<0.712: habit = Habit.SADDLE
    elif u<0.859: habit = Habit.TERRACE
    else: habit = Atypical.choose(u,0.859,0.068,[Habit.SCREW],Habit.CASKET) as Habit
    var v := rng.randf()
    tone = 0 if v<0.57 else (1 if v<0.795 else 2)
    var age := rng.randf()
    wear = rng.randf_range(0.19,0.68)
    if age<0.046: wear *= 0.10
    elif age>0.81: wear = rng.randf_range(0.68,0.95)
    phase = rng.randf()
    hand = -1.0 if rng.randf()<0.5 else 1.0

    # Competing effects either need a broad reflector or an open edge.
    # Roll *before* applying flags so disabling a companion doesn't reroll
    # the host, the shape of the matrix or its optical properties.
    rng.seed = sd ^ 0x5b18fc6
    var rift := rng.randf()<0.113
    var face := rng.randf()
    var tide := rng.randf()<0.112
    var velvet := rng.randf()<0.153
    var pair := rng.randf()
    var stain := Inclusions.draw(rng,STAINS,wear,Vector3.ZERO,false)
    if habit==Habit.CASKET:
        badges["cuprite_casket"] = "Keeper's casket"
    elif habit==Habit.SCREW:
        badges[Atypical.KEY] = Atypical.LABEL
    elif rift:
        badges["cuprite_fault"] = "Unfallen cleft"
    if face<0.147:
        if habit!=Habit.CASKET: badges["cuprite_rind"] = "Malachite mantle"
    elif face<0.27:
        if habit!=Habit.CASKET: badges["malachite_mirage"] = "Malachite mirage"
    elif face<0.401:
        badges["irid"] = "Rainbow film"
    elif face<0.53:
        badges["zoned"] = "Zoned"
    if tide: badges["living_tide"] = "Living tide"
    if velvet: badges[Tufts.KEY] = Tufts.LABEL
    # Preserve the old four slots after the colour roll, including which
    # ironstones were stained. Thin only existing guests on a separate stream.
    var had_copper := pair<0.232 and badges.size()<4
    var slots := badges.size()+int(had_copper)
    var had_malachite := pair>=0.191 and pair<0.409 and slots<4
    limonite = "limonite" in stain and slots+int(had_malachite)<4
    rng.seed = sd ^ 0x17c04ed
    var keep_copper := rng.randf()<0.76
    var keep_malachite := rng.randf()<0.76
    if had_copper and keep_copper and copper: badges["nativecu"] = "Native copper"
    if had_malachite and keep_malachite and malachite: badges["malachite"] = "Malachite"
