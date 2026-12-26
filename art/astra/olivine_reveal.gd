## Loaded once the game's autoloads are in place, to show successive
## pristine Astra finds without starting another copy of the game.
extends RefCounted

static func show_card(sd: int) -> void:
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.kind="crystal"
    st.astra="olivine"
    st.astra_seed=sd
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.integ=100
    st.name_as="Olivine"
    st.value=Stones.price(st,Save.area(),1)
    Reveal.new().show_stone(st)

static func close() -> void:
    Ov.close()

static func busy() -> bool:
    for label: Label in Ov.root.find_children("*","Label",true,false):
        if label.is_visible_in_tree() and label.text.to_lower().contains("award:"): return true
    return false
