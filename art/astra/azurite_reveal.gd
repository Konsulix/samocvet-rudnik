## Load after autoloads are ready. No new game keys or modified UI.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ: int, mode: String, pins: bool) -> Dictionary:
    var bridge = load("res://scripts/astra/our_life.gd")
    bridge.forced=mode!="r"
    bridge.kinds=["moss","lichen","fern","flowers","fungi","flies"] if mode in ["r","l"] else []
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.astra="azurite"
    st.astra_seed=sd
    st.sid="azurite"
    st.kind="crystal"
    st.test=true
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.erase("form")
    st.integ=integ
    st.name_as="Azurite"
    # Each reveal must evaluate its genes afresh in the isolated gallery,
    # even when checking four conditions of a single find.
    if Save.d.has("astra_g"): Save.d.astra_g.erase(str(int(st.id)))
    Reveal.auto_callouts="1" if pins else ""
    Reveal.new().show_stone(st)
    return st

static func check_card(st: Dictionary, labels: Dictionary) -> bool:
    var credit := Stones.astra_points(st)
    var pair := "pair:azurite+malachite" in Awards._astra_genes(st)
    print("VALUE ",st.astra_seed," points ",credit," pair ",pair)
    if pair!=labels.has("malachite") or (not labels.is_empty() and credit<=0.0):
        push_error("Unexpected points or mineral pair on card "+str(st.astra_seed))
        return false
    return true
