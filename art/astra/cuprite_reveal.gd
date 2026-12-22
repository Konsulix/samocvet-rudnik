## Loaded after the game autoloads, for an isolated screenshot save.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show(sd: int, integ: int, callouts: String, life: String) -> void:
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced = life!="roll"
    bridge.kinds = [] if life=="off" else bridge.ROLL.keys()
    var s := Stones.roll(sd,1,0.8,1)
    s.area = 1
    s.dl = 1
    s.sid = "cuprite"
    s.kind = "crystal"
    s.astra = "cuprite"
    s.astra_seed = sd
    s.traits = []
    s.legend = false
    s.test = true
    s.erase("fx")
    s.erase("form")
    s.erase("astra_n")
    s.integ = integ
    s.tier = Stones.tier_of(s.sid,int(s.gi),false)
    s.name_as = "Cuprite"
    Reveal.auto_callouts = callouts
    Reveal.new().show_stone(s)
