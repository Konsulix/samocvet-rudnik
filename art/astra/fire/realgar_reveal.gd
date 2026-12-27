## Loaded only after the game is running. Use the same reveal path for
## each subsequent stone, preserving the game's own rolled companions.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ := 100, with_life := true) -> void:
    # Disable the optional decoration pass only for the mineral study.
    # The life examples use the game's own species and butterfly rolls.
    var life := load("res://scripts/astra/our_life.gd") as GDScript
    life.set("forced",not with_life)
    if not with_life:
        life.set("kinds",[])
    else:
        life.set("kinds",[
                "moss","lichen","fern","flowers","fungi","flies"])
    var stone := Stones.roll(sd,0,0.8,1)
    stone.astra = "realgar"
    stone.traits = []
    stone.legend = false
    stone.erase("fx")
    stone.integ = integ
    stone.name_as = "Realgar"
    Reveal.new().show_stone(stone)
