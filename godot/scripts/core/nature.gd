class_name Nature
## What lives by each mine (24.12, the owner: "divide the flowers, the mushrooms and the butterflies by the mines" - any
## stone of Astra's grew any of them, and the collections for the whole game were full in the first mine): the kinds that
## grow and fly on a find go by the mine of its mineral. A mine's own are [the common one, the seldom one]; now and then
## (OLD_P) a kind of a mine before it. The mines past the first arc have all of them mixed. How richly a stone is
## overgrown (moss, ferns, lichen) is not decided here.
## The seed decides, on a stream of its own: nothing else of the stone moves.

## SpecFlora.KINDS: violet 0, gentian 1, tiger lily 2, wild rose 3, daisy 4, golden daisy 5, azalea 6, iris 7
const FLOWERS := [[0, 4], [1, 3], [7], [5, 2], [6]]
## SpecFungi.KINDS: fly agaric 0, chanterelle 1, bolete 2, mycena 3, honey fungus 4 (on petrified wood alone), morel 5,
## blue oyster 6, panther cap 7
const MUSHROOMS := [[2, 0], [1, 5], [6], [7], [3]]
## SpecButterfly.KINDS
const FLIES := [["peacock", "swallowtail"], ["apollo", "chestnut"], ["bluebottle", "monarch"], ["hawkmoth", "bluetiger"], ["silkmoth", "spangle"]]
const OLD_P := 0.2
const SELDOM_P := 0.28

## a find's mine: of its mineral (-1: of none — every kind)
static func area_of(sid: String) -> int:
	return SpecButterfly.area_of(sid)

static func flower(area: int, sd: int) -> int: return int(_pick(FLOWERS, area, sd, 0x2f6b))
static func mushroom(area: int, sd: int) -> int: return int(_pick(MUSHROOMS, area, sd, 0x51d3))
static func fly(area: int, sd: int, k := 0) -> String: return String(_pick(FLIES, area, sd, 0x7a19 + k * 977))

static func _pick(of: Array, area: int, sd: int, salt: int) -> Variant:
	var r := Rng32.new((absi(sd) * 2654435761 + salt) % 4294967296)
	r.next()
	if area < 0 or area >= of.size():
		var all: Array = []
		for m: Array in of: all.append_array(m)
		return all[mini(int(r.next() * all.size()), all.size() - 1)]
	if area > 0 and r.next() < OLD_P: area = mini(int(r.next() * area), area - 1)
	var own: Array = of[area]
	return own[1] if own.size() > 1 and r.next() < SELDOM_P else own[0]

## the mines a kind is at home in (Awards' hints)
static func homes(of: Array, kind: Variant) -> Array:
	var out: Array = []
	for a in of.size():
		if (of[a] as Array).has(kind): out.append(a)
	return out
