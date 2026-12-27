## Loaded once the game's own autoloads are available.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, labels: bool, condition := 100) -> void:
    var item := Stones.roll(sd,0,0.8,1)
    item.astra = "rhodochrosite"
    item.astra_seed = sd
    item.traits = []
    item.legend = false
    item.erase("fx")
    item.integ = condition
    item.name_as = "Rhodochrosite"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(item)
