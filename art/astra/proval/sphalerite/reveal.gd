## Loaded after the game autoloads, in the dedicated test save only.
extends RefCounted

static func close() -> void:
    Ov.close(false)

static func show(sd: int, labels: String, condition := 100) -> void:
    var s := Stones.roll(sd,0,.8,1)
    s.astra="sphalerite"
    s.astra_seed=sd
    s.traits=[]
    s.legend=false
    s.erase("fx")
    s.integ=condition
    s.name_as="Sphalerite"
    Reveal.auto_callouts=labels
    Reveal.new().show_stone(s)
