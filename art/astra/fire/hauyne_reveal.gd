## Access game autoloads only from the offline card harness, after startup.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int) -> void:
    var item := Stones.roll(sd,0,0.8,1)
    item.astra = "hauyne"
    item.name_as = "Haüyne"
    item.traits = []
    item.legend = false
    item.erase("fx")
    item.integ = 100
    Reveal.new().show_stone(item)
