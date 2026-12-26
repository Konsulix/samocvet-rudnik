## Loaded after the game autoloads, like the standard astra test shot.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, pins: bool) -> void:
    var st := Stones.roll(sd,0,0.8,1)
    st.astra="aragonite"
    st.astra_seed=sd
    st.kind="crystal"
    st.test=true
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.erase("form")
    st.integ=100
    st.name_as="Aragonite"
    if Save.d.has("astra_g"): Save.d.astra_g.erase(str(int(st.id)))
    Reveal.auto_callouts="1" if pins else ""
    Reveal.new().show_stone(st)
