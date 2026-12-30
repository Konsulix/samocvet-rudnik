## Dynamically loaded after game autoloads, the same reward presentation
## for all subsequent seeds. The test save is separate from other runs.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, labels: bool, integ := 100) -> void:
    var stone := Stones.roll(sd,0,0.8,1)
    stone.astra = "sulphur"
    stone.astra_seed = sd
    stone.traits = []
    stone.legend = false
    stone.erase("fx")
    stone.integ = integ
    stone.name_as = "Sulphur"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(stone)
