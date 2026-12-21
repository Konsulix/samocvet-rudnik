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
    st.erase("fx")
    st.erase("gm")
    st.integ=integrity
    st.name_as="Emerald"
    Reveal.auto_callouts="1" if labels else ""
    Reveal.new().show_stone(st)

static func close() -> void:
    Ov.close(false)
