## The game's non-fossil bubble recipe from SpecimenBuilder._growths.
## Substitute a surveyed rock point for pick(), preserving the air column.
extends RefCounted

static func place(root: Node3D, sd: int, width: float) -> Array:
    var sites := []
    for row: Array in root.get_meta("life_spots",[]):
        if row[2]>=0.009*width: sites.append(row)
    if sites.is_empty(): return []
    var bead: Dictionary = load("res://assets/astra/life/bubbles.res").get_meta("parts")[0]
    var pins := grow(root,sd,sites,width/2.5,bead)
    root.set_meta("life_bubbles",true)
    return pins

static func grow(root: Node3D, sd: int, sites: Array, unit: float, sample: Dictionary) -> Array:
    if sites.is_empty(): return []
    var rng := Rng32.new(sd ^ 0x2703bd)
    var made := []
    var mm := MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=sample.mesh
    mm.use_colors=true
    mm.instance_count=40
    for i in mm.instance_count:
        var row: Array = sites[mini(sites.size()-1,int(rng.next()*sites.size()))]
        var p: Vector3 = row[0]
        p.y += rng.next()*0.5*unit
        var radius := minf((0.015+rng.next()*0.05)*unit,row[2])
        made.append([radius,p])
        mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*radius),p))
        mm.set_instance_color(i,Color.WHITE)
    var node := MultiMeshInstance3D.new()
    node.multimesh=mm
    node.material_override=sample.material
    root.add_child(node)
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
