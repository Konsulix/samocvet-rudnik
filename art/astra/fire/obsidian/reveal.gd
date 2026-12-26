## Loaded only in the isolated gallery after the game's autoloads are ready.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, pins: bool) -> void:
    # Keep the optional game-wide insect and plant roll out of this
    # species sheet. The generator and the player's save are untouched.
    var life=load("res://scripts/astra/our_life.gd")
    life.forced=true
    life.kinds=[]
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.astra="obsidian"
    st.astra_seed=sd
    st.sid="obsidian"
    st.kind="crystal"
    st.test=true
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.erase("gm")
    st.erase("form")
    st.integ=100
    st.name_as="Obsidian"
    if Save.d.has("astra_g"): Save.d.astra_g.erase(str(int(st.id)))
    Reveal.auto_callouts="1" if pins else ""
    Reveal.new().show_stone(st)
