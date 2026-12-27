## Loaded after the game autoloads, only in the card capture harness.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show(sd: int, labels: bool, condition := 100) -> void:
    var st := Stones.roll(sd,0,0.8,1)
    st.astra = "fulgurite"
    st.astra_seed = sd
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.erase("gm")
    st.integ = condition
    st.name_as = "Fulgurite"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(st)
