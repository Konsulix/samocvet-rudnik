## Loaded after the main scene and autoloads, following main.gd's astra= path.
extends RefCounted

static func close() -> void:
    Ov.close()

static func award_visible() -> bool:
    for label: Label in Ov.root.find_children("*","Label",true,false):
        if label.is_visible_in_tree() and label.text.to_lower().contains("award:"): return true
    return false

static func show_card(sd: int, condition: int) -> void:
    var st:=Stones.roll(sd,Save.area(),0.8,1)
    st.sid="aquamarine"
    st.kind="crystal"
    st.astra="aquamarine"
    st.astra_seed=sd
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.integ=condition
    st.name_as="Aquamarine"
    # A previous shot may have registered this id with Awards. Start
    # from its current valuation, then let the card settle its new mass.
    st.value=Stones.price(st,Save.area(),1)
    Reveal.new().show_stone(st)
