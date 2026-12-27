## Loaded once the game's autoloads are in place, to show successive
## pristine Astra finds without starting another copy of the game.
extends RefCounted

const Life := preload("res://scripts/astra/our_life.gd")

# The catalogue's plain pages isolate the stone, the last two screens
# use the game's seed roll with the full life bridge.
static func mineral_only() -> void:
    Life.forced=true
    Life.kinds=[]

static func show_card(sd: int, integ: int) -> void:
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.kind="crystal"
    st.astra="olivine"
    st.astra_seed=sd
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.integ=integ
    st.name_as="Olivine"
    st.value=Stones.price(st,Save.area(),1)
    Reveal.new().show_stone(st)

static func close() -> void:
    Ov.close()

static func busy() -> bool:
    for label: Label in Ov.root.find_children("*","Label",true,false):
        if label.is_visible_in_tree() and label.text.to_lower().contains("award:"): return true
    return false
