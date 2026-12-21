## Resolve the real game autoloads only after the SceneTree has started.
extends RefCounted

const Bridge := preload("res://scripts/astra/our_life.gd")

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
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.integ=integ
    st.name_as="Malachite"
    Reveal.auto_callouts="1" if labels else ""
    Reveal.new().show_stone(st)
