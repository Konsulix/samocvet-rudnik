## Loaded once the game's autoloads are ready. Mirrors the astra= reveal
## in main.gd, with an explicit condition for the four damage photographs.
extends RefCounted

static var active: Reveal

static func setup(callouts: bool) -> void:
    Reveal.auto_callouts = "1" if callouts else ""

static func close() -> void:
    Ov.close()
    if active:
        # A test capture leaves without pressing either button. The
        # one-shot row factory captures this Reveal through its signals.
        active._row_make = Callable()
        active = null

static func show_card(sd: int, integ: int) -> void:
    var st := Stones.roll(sd,Save.area(),0.8,1)
    st.sid = "chrysocolla"
    st.kind = "crystal"
    st.astra = "chrysocolla"
    st.astra_seed = sd
    st.traits = []
    st.legend = false
    st.erase("fx")
    st.integ = integ
    st.name_as = "Chrysocolla"
    # roll() quoted a different species. On a repeated id the real card
    # applies its weight adjustment to the quote instead of replacing it.
    st.value = Stones.price(st,Save.area(),int(st.dl))
    active = Reveal.new()
    active.show_stone(st)
