## Loaded only after Godot has installed the autoloads, as in the
## other Astra card fixtures. The game makes the find and draws the UI.
extends RefCounted

static func show(seed_v: int, labels: bool, condition := 100) -> void:
    var stone := Stones.roll(seed_v, 0, 0.8, 1)
    stone.astra = "fern"
    stone.astra_seed = seed_v
    stone.traits = []
    stone.legend = false
    stone.erase("fx")
    stone.integ = condition
    stone.name_as = "Fossil Fern"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(stone)

static func close() -> void:
    Ov.close(false)
