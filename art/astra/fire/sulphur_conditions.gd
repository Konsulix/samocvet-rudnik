## Headless boundary, weight and placement regression across all habitats.
extends SceneTree
const S := preload("res://scripts/astra/sulphur.gd")
const Growth := preload("res://scripts/astra/sulphur_growth.gd")

var faults := 0

func expect(ok: bool, sd: int, reason: String) -> void:
    if ok: return
    faults+=1
    print("FAULT ",sd," ",reason)

func _init() -> void:
    var film := RandomNumberGenerator.new()
    for sd in range(1,2001):
        film.seed = sd ^ 0x7f491ad
        if film.randf()<Growth.FILM_CHANCE and film.randf()<Growth.FULL_FILM:
            print("FULL ",sd," ",S.genes(sd))
    for sd in [1,8,9,29,42,59,25,41,95,23,48,111,63,69,57,123,49,323,158,484]:
        var base := S.genes(sd)
        for i in [0,49,50,69,70,87,88,100]:
            expect(Growth.new(sd,i).condition==(3 if i<50 else (2 if i<70 else (1 if i<88 else 0))),sd,"condition")
        var previous := INF
        var rock := -1.0
        var actual := []
        for i in [88,87,69,49]:
            var stone := S.build(sd,{integ=i})
            var m: Dictionary = stone.get_meta("mass")
            var badges: Dictionary = stone.get_meta("astra_genes")
            expect(badges.keys()==base.keys(),sd,"changed genes")
            expect(stone.get_meta("grown").size()==badges.size(),sd,"missing pin")
            expect(m.units<previous and m.units>0.0,sd,"nondecreasing volume at "+str(i))
            expect(rock<0 or is_equal_approx(rock,m.rock),sd,"different matrix")
            previous = m.units
            rock = m.rock
            actual.append(m.units)
            stone.free()
        print("WEAR ",sd," ",actual)
    print("CONDITIONS faults ",faults)
    quit(1 if faults else 0)
