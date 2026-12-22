## Loaded once the game's autoloads are ready. Mirrors the astra= reveal
## in main.gd, with an explicit condition for the four damage photographs.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ: int) -> void:
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.sid = "chrysocolla"
    st.astra = "chrysocolla"
    st.astra_seed = sd
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.integ = integ
    st.name_as = "Chrysocolla"
    Reveal.new().show_stone(st)
