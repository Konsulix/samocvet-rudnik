## Consume vertical clearance once, before the optional life pass.
extends RefCounted

static func take(root: Node3D, wanted: float, minimum: float, visible := Callable()) -> Array:
    var best := 0.0
    var choice := []
    for row: Array in root.get_meta("life_area",[]):
        var room := minf(wanted,row[2])
        if room<minimum: continue
        var p: Vector3 = row[0]
        var score := room*maxf(0.1,1.0+1.85*p.z+0.29*p.y)
        if score>best and (not visible.is_valid() or visible.call(p,room)):
            best=score
            choice=[p,row[1],room]
    if choice.is_empty(): return []
    reserve(root,choice[0],choice[2])
    return choice

static func reserve(root: Node3D, center: Vector3, radius: float) -> void:
    for key in ["life_area","life_spots"]:
        var free := []
        for row: Array in root.get_meta(key,[]):
            var delta: Vector3 = row[0]-center
            var left := Vector2(delta.x,delta.z).length()-radius
            if left<=0.0: continue
            var remaining := [row[0],row[1],minf(row[2],left)]
            if row.size()>3: remaining.append(minf(row[3],left))
            free.append(remaining)
        root.set_meta(key,free)
