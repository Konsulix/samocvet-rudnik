## Beads of glass-clear air hanging over surveyed rock. Each row gives the surface point,
## its normal and the radius of a clear vertical cylinder.
extends RefCounted

const COUNT := 40

static func place(root: Node3D, sd: int, width: float) -> Array:
    var sites := []
    for row: Array in root.get_meta("life_spots",[]):
        if row[2]>=0.009*width: sites.append(row)
    if sites.is_empty(): return []
    var bead: Dictionary = load("res://assets/astra/life/bubbles.res").get_meta("parts")[0]
    return grow(root,sd,sites,width/2.5,bead)

# The nearest bead's surface, in its own radii: how freely another would hang here.
static func _room(p: Vector3, radius: float, made: Array) -> float:
    var room := INF
    for bead: Array in made:
        room=minf(room,p.distance_to(bead[1])-1.15*(radius+bead[0]))
    return room

static func grow(root: Node3D, sd: int, sites: Array, unit: float, sample: Dictionary) -> Array:
    if sites.is_empty() or unit<=0.0: return []
    var rng := Rng32.new(sd ^ 0x2703bd)
    # (22.12, owner: "they hung in the air, spread round the find" - from 21.12 they lay in one patch on a ledge.)
    # Beads of air at every height over the whole of the open rock, all round the crystals. Each of several tries takes
    # a clear shaft of its own; the one with most room about it stays, so they never gather in a heap.
    var open := []
    for row: Array in sites+root.get_meta("life_area",[]):
        if row.size()>2 and row[2]>=0.018*unit: open.append(row)
    if open.is_empty(): return []
    var made := []
    for i in COUNT:
        var best := 0.0
        var bead := []
        for k in 7:
            var row: Array = open[mini(open.size()-1,int(rng.next()*open.size()))]
            var radius := minf((0.02+0.055*rng.next())*unit,row[2])
            var p: Vector3 = row[0]
            p.y += radius+(0.02+0.52*rng.next())*unit
            var room := _room(p,radius,made)
            if room>best:
                best=room
                bead=[radius,p]
        if not bead.is_empty(): made.append(bead)
    if made.is_empty(): return []
    var mm := MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=sample.mesh
    mm.use_colors=true
    mm.instance_count=made.size()
    for i in mm.instance_count:
        var radius: float = made[i][0]
        var p: Vector3 = made[i][1]
        mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*radius),p))
        mm.set_instance_color(i,Color.WHITE)
    var node := MultiMeshInstance3D.new()
    node.multimesh=mm
    node.material_override=sample.material
    root.add_child(node)
    root.set_meta("life_bubbles",made.size())
    node.set_meta("gene","bubbles")
    node.set_meta("our_life",true)
    if root.has_meta("life_geometry"):
        var bounds := []
        for bead: Array in made:
            bounds.append(AABB(bead[1]-Vector3.ONE*bead[0],Vector3.ONE*2.0*bead[0]))
        root.set_meta("life_beads",bounds)
    made.sort_custom(func(a: Array,b: Array) -> bool: return a[0]>b[0])
    var pins := []
    for bead: Array in made.slice(0,6):
        pins.append([bead[1]+Vector3.BACK*bead[0],Vector3.BACK])
    return pins
