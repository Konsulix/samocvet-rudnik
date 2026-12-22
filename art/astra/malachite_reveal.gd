## Resolve the real game autoloads only after the SceneTree has started.
extends RefCounted

const Bridge := preload("res://scripts/astra/our_life.gd")

static var current: Dictionary

static func set_life(enabled: bool) -> void:
    Bridge.forced=true
    Bridge.kinds=["moss","fern","flowers","fungi","lichen","flies"] if enabled else []

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ: int, live: bool, labels: bool) -> void:
    set_life(live)
    var st := Stones.roll(sd,1,0.8,1)
    st.sid="malachite"
    st.kind="crystal"
    st.astra="malachite"
    st.astra_seed=sd
    # Discard attributes from the original species roll. A repeated seed
    # already has a saved Astra record, so price it via the game's own
    # routine before the model is weighed again.
    st.traits=[]
    st.accents=[]
    st.legend=false
    st.area=1
    st.test=true
    for key in ["fx","form","skin","beast","gm"]: st.erase(key)
    st.integ=integ
    st.name_as="Malachite"
    st.tier=Stones.tier_of(st.sid,st.gi,false)
    st.value=Stones.price(st,1,1)
    current=st
    Reveal.auto_callouts="1" if labels else ""
    Reveal.new().show_stone(st)

static func verify(obj: Node3D) -> bool:
    var names: Dictionary = obj.get_meta("astra_genes")
    var points := Stones.astra_points(current)
    var pair := "pair:azurite+malachite" in Awards.genes_of(current)
    var expected := Stones.price(current,1,1)
    print("SETTLED ",current.id," ",current.integ," ",current.g," g ",current.value,
            " coins, expected ",expected," points ",points," pair ",pair)
    return current.get("gm",false) and int(current.value)==expected and pair==names.has("azurite")
