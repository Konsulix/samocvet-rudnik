## The game's non-fossil bubble recipe from SpecimenBuilder._growths.
## Substitute a surveyed rock point for pick(), preserving the air column.
extends RefCounted

static func grow(root: Node3D, sd: int, sites: Array, unit: float) -> Array:
    if sites.is_empty(): return []
    var rng := Rng32.new(sd ^ 0x2703bd)
    var made := []
    var place := func(_k: int) -> Array:
        var row: Array = sites[mini(sites.size()-1,int(rng.next()*sites.size()))]
        var p: Vector3 = row[0]
        p.y += rng.next()*0.5*unit
        var radius := minf((0.015+rng.next()*0.05)*unit,row[2])
        made.append([radius,p])
        return [Transform3D(Basis.from_scale(Vector3.ONE*radius),p),Color.WHITE]
    var material := SpecMat.make({col=Color(0.95,0.97,1.0),glass=true,thick=2.0,prio=2})
    SpecUtil.inst(Geo.sphere(1,16,12),material,40,place,root)
    var node := root.get_child(-1)
    node.set_meta("gene","bubbles")
    node.set_meta("our_life",true)
    made.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
    var pins := []
    for bead: Array in made.slice(0,6):
        pins.append([bead[1]+Vector3.BACK*bead[0],Vector3.BACK])
    return pins
