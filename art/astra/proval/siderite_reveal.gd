## Same reward used by catchup_reveal, with an explicit condition.
## Loaded on demand, after game autoloads have started.
extends RefCounted

static func close() -> void:
    Ov.close()

static func show_card(sd: int, integ: int) -> void:
    var st := Stones.roll(sd,0,.8,1)
    st.astra="siderite"
    st.traits=[]
    st.legend=false
    st.erase("fx")
    st.integ=integ
    st.name_as="Siderite"
    Reveal.new().show_stone(st)
