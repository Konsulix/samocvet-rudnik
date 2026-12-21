## A patch of beads on surveyed rock. Each row gives the surface point,
## its normal and the radius of a clear vertical cylinder.
extends RefCounted

static func place(root: Node3D, sd: int, width: float) -> Array:
    var sites := []
    for row: Array in root.get_meta("life_spots",[]):
        if row[2]>=0.009*width: sites.append(row)
    if sites.is_empty(): return []
    var bead: Dictionary = load("res://assets/astra/life/bubbles.res").get_meta("parts")[0]
    return grow(root,sd,sites,width/2.5,bead)

static func _fits(p: Vector3, radius: float, made: Array) -> bool:
    for bead: Array in made:
        var delta: Vector3 = p-bead[1]
        var gap: float = 1.12*(radius+bead[0])
        if delta.x*delta.x+delta.z*delta.z<gap*gap: return false
    return true

static func grow(root: Node3D, sd: int, sites: Array, unit: float, sample: Dictionary) -> Array:
    if sites.is_empty() or unit<=0.0: return []
    var rng := Rng32.new(sd ^ 0x2703bd)
    # Favour a roomy ledge facing the card. Nearby dense samples let even
    # a single sparse site have satellites without inventing rock heights.
    var best := -INF
    var center := Vector3.ZERO
    for row: Array in sites:
        var p: Vector3 = row[0]
        var score := p.z+0.32*p.y+5.0*minf(row[2],0.07*unit)+rng.next()*0.18*unit
        if score>best:
            best=score
            center=p
    var candidates := []
    for row: Array in sites+root.get_meta("life_area",[]):
        if row.size()<3 or row[2]<0.018*unit: continue
        var distance := center.distance_to(row[0])
        if distance>0.52*unit: continue
        candidates.append([distance*(0.6+rng.next()),row])
    candidates.sort_custom(func(a: Array,b: Array) -> bool: return a[0]<b[0])
    var made := []
    var limit := mini(20,sites.size()+4)
    for candidate: Array in candidates:
        var row: Array = candidate[1]
        var p: Vector3 = row[0]
        var floating := made.size()%6==4
        var radius := (0.024+0.042*rng.next())*unit
        if made.is_empty(): radius=0.07*unit
        if floating: radius*=0.5
        radius=minf(radius,row[2])
        if not _fits(p,radius,made): continue
        p.y += radius*0.94/clampf(row[1].y,0.65,1.0)
        if floating: p.y += (0.055+0.075*rng.next())*unit
        made.append([radius,p])
        if made.size()>=limit: break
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
