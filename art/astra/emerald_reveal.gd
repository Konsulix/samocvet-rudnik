## Loaded after the game's autoloads, in a dedicated development save.
extends RefCounted

static func show_card(sd: int,integrity: int,life: bool,labels: bool) -> void:
    var bridge := load("res://scripts/astra/our_life.gd") as GDScript
    bridge.set("forced",true)
    bridge.set("kinds",["moss","lichen","fern","flowers","fungi","flies"] if life else [])
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.sid="emerald"
    st.kind="crystal"
    st.astra="emerald"
    st.astra_seed=sd
    st.traits=[]
    st.legend=false
    for key in ["form","skin","beast","fx","gm"]: st.erase(key)
    st.tier=Stones.tier_of(st.sid,int(st.gi),false)
    st.area=Save.area()
    st.integ=integrity
    # Match the game's condition fixtures. A repeated ID (the four
    # stages of one find) already has its gene record on the next reveal.
    st.value=roundi(Stones.price(st,st.area,st.dl)*float(Stones.condition(integrity)[2]))
    st.name_as="Emerald"
    Reveal.auto_callouts="1" if labels else ""
    Reveal.new().show_stone(st)

static func close() -> void:
    Ov.close(false)
