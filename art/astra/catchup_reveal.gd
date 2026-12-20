## Loaded after the game autoloads, like the normal astra= reveal.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, species: String) -> void:
    var st := Stones.roll(sd,0,0.8,1)
    st.astra=species
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.integ=100
    st.name_as=species.capitalize()
    Reveal.new().show_stone(st)
