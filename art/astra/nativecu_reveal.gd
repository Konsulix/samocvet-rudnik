## Load this after autoloads, so Stones, Reveal and Ov are available.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int,integ: int,labels: bool) -> void:
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.sid="nativecu"
    st.kind="nugget"
    st.astra="nativecu"
    st.astra_seed=sd
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.integ=integ
    st.name_as="Native Copper"
    # On a repeated id, Awards has already recorded the chips. Give
    # settle() the current price of this kind before weighing it again.
    st.value=Stones.price(st,Save.area(),int(st.get("dl",1)))
    Reveal.auto_callouts="1" if labels else ""
    Reveal.new().show_stone(st)

static func check_card(sd: int,badges: Dictionary) -> bool:
    var st := {id=sd,sid="nativecu",astra="nativecu",astra_seed=sd}
    var collection := Awards.genes_of(st)
    var points := Stones.astra_points(st)
    print("COLLECTION ",sd," ",collection," points=",points)
    if badges.has("cuprite") and not collection.has("pair:cuprite+nativecu"): return false
    for key: String in badges:
        if key.begins_with("nativecu_") and points<=0: return false
    return true
