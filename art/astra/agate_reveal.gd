## Loaded after the game autoloads. Keep the valid rolled item for the
## price and weight displays, just as on the command-line Astra reveal.
extends RefCounted

static func close() -> void:
    Ov.close()

static func open(sd: int, integ: int, life: bool) -> void:
    var st := Stones.roll(sd, 0, 0.8, 1)
    st.astra = "agate"
    st.astra_seed = sd
    st.name_as = "Svalbard Agate"
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.integ = integ
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced = true
    bridge.kinds = ["moss", "fern", "flowers", "fungi", "lichen", "flies"] if life else []
    Reveal.new().show_stone(st)
