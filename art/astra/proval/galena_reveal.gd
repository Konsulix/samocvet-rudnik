## Loaded only after the game autoloads, on a separate test save.
extends RefCounted

static func close() -> void:
    Ov.close()

static func reveal(sd: int, labels: bool, integ := 100) -> void:
    var st := Stones.roll(sd,0,.8,1)
    st.astra = "galena"
    st.astra_seed = sd
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.erase("gm")
    st.integ = integ
    st.name_as = "Galena"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(st)
