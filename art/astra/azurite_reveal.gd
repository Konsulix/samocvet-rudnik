## Load after autoloads are ready. No new game keys or modified UI.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ: int, mode: String, pins: bool) -> void:
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced=mode!="r"
    bridge.kinds=["moss","lichen","fern","flowers","fungi","flies"] if mode in ["r","l"] else []
    var st := Stones.roll(sd,0,0.8,1)
    st.astra="azurite"
    st.astra_seed=sd
    st.sid="azurite"
    st.kind="crystal"
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.erase("form")
    st.integ=integ
    st.name_as="Azurite"
    Reveal.auto_callouts="1" if pins else ""
    Reveal.new().show_stone(st)
