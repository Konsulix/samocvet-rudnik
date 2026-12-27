## Loaded after the game's autoloads, in the separate astra_barite save.
extends RefCounted

static func show_card(sd: int, labels: bool) -> void:
    var st := Stones.roll(sd,0,0.8,1)
    st.astra = "barite"
    st.astra_seed = sd
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.integ = 100
    st.name_as = "Barite"
    Reveal.auto_callouts = "1" if labels else ""
    Reveal.new().show_stone(st)


static func close() -> void:
    Ov.close(false)
