## Loaded after the game autoloads, in the dedicated test save.
extends RefCounted

static func close() -> void:
    Ov.close()

static func reveal(sd: int, labels: bool, integ := 100) -> void:
    var find := Stones.roll(sd,0,0.8,1)
    find.astra = "hematite"
    find.astra_seed = sd
    find.name_as = "Hematite"
    find.kind = "crystal"
    find.test = true
    find.legend = false
    find.traits = []
    find.integ = integ
    find.erase("fx")
    find.erase("form")
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(find)
