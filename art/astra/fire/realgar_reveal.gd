## Loaded only after the game is running. Use the same reveal path for
## each subsequent stone, preserving the game's own rolled companions.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int) -> void:
    var stone := Stones.roll(sd,0,0.8,1)
    stone.astra = "realgar"
    stone.traits = []
    stone.legend = false
    stone.erase("fx")
    stone.integ = 100
    stone.name_as = "Realgar"
    Reveal.new().show_stone(stone)
