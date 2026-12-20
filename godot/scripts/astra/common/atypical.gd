## One probability budget across all odd habits. Use a reserved interval
## of the species layout roll so unaffected seeds retain their old form.
extends RefCounted

const KEY := "atypical"
const LABEL := "Atypical habit"

static func choose(roll: float, start: float, chance: float, odd: Array, ordinary: int) -> int:
    if odd.is_empty() or roll<start or roll>=start+chance: return ordinary
    var u := (roll-start)/chance
    return odd[mini(floori(u*odd.size()),odd.size()-1)]
