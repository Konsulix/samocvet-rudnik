## --headless --path godot --script <absolute path> -- 0 255
## Optional third argument: comma-separated seeds in the contact sheet.
extends SceneTree

const Garnet := preload("res://scripts/astra/garnet.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Kind := Garnet.Mica.Kind
const EXTRAS := {"kyanite":Kind.KYANITE, "rose":Kind.ROSE, "points":Kind.POINTS}
const VIEW := Vector3(0,0.215,1)
var seed_id := 0
var failures := 0
var occluded := 0
var pairs := 0
var total := 0
var linked := 0
var pins := 0
var found := {}
var roster := {}
var selected := {}
var max_gap := 0.0
var count := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, issue: String) -> void:
    if not ok:
        print("CHECK FAIL ",seed_id," ",issue)
        failures += 1

func inside(g: Crystal, p: Vector3) -> bool:
    var q := g.frame.transposed()*(p-g.center)/g.radius
    for plane in g.planes:
        if plane.distance_to(q)>-0.007:
            return false
    return true

# Require a real triangle vertex inside a crystal with a margin for the
# bevel. A raised crystal must connect to one that has already passed.
func touches(g: Crystal, points: PackedVector3Array) -> bool:
    var limit := g.radius*g.radius*g.cut*g.cut*0.25
    for p in points:
        if p.distance_squared_to(g.center)<limit and inside(g,p):
            return true
    return false

func inspect_contacts(specimen: Garnet, cells: Array[PackedVector3Array]) -> void:
    var attached: Array[int] = []
    var pending: Array[int] = []
    for i in cells.size():
        if touches(specimen.gems[i],specimen.bed.rock.positions):
            attached.append(i)
        else:
            pending.append(i)
    var head := 0
    while head<attached.size():
        var i := attached[head]
        for j: int in pending.duplicate():
            if touches(specimen.gems[j],cells[i]) or touches(specimen.gems[i],cells[j]):
                pending.erase(j)
                attached.append(j)
                linked += 1
        head += 1
    for j in pending:
        check(false,"unproven contact for gem %s" % j)
    total += cells.size()
    if specimen.genes.has("pair"):
        pairs += 1
        var a := specimen.gems[0]
        var b := specimen.gems[1]
        check(touches(a,cells[1]) or touches(b,cells[0]),"unproven intergrowth")

func pin_gap(pin: Vector3, n: Vector3, vs: PackedVector3Array) -> float:
    var gap := INF
    for i in range(0,vs.size(),3):
        var hit: Variant = Geometry3D.ray_intersects_triangle(pin+0.07*n,-n,vs[i],vs[i+1],vs[i+2])
        if hit != null:
            gap = minf(gap,pin.distance_to(hit))
    return gap

func blocks(g: Crystal, p: Vector3) -> bool:
    if inside(g,p):
        return true
    var inv := g.frame.transposed()
    var start := inv*(p-g.center+0.005*VIEW)/g.radius
    var end := start+inv*(4.0*VIEW)/g.radius
    return not Geometry3D.segment_intersects_convex(start,end,g.planes).is_empty()

func inspect(specimen: Garnet, root_node: Node3D) -> void:
    var garnets := root_node.get_node("Garnets") as MeshInstance3D
    var matrix := root_node.get_node("Mica") as MeshInstance3D
    var data := garnets.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var ids: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var cells: Array[PackedVector3Array] = []
    for i in specimen.gems.size():
        cells.append(PackedVector3Array())
    for i in vs.size():
        var id := roundi(ids[i].x)
        if id>=0:
            cells[id].append(vs[i])
    inspect_contacts(specimen,cells)
    var material := garnets.mesh.surface_get_material(0) as ShaderMaterial
    check(specimen.gems.size()<=Garnet.LIMIT,"too many optical volumes")
    for key in ["cores","spins","habit","chips"]:
        var packed: PackedVector4Array = material.get_shader_parameter(key)
        var expected := Garnet.LIMIT*(Crystal.MAX_SCARS if key=="chips" else 1)
        check(packed.size()==expected,"invalid array size "+key)
    for key in ["growth","bed_profile","relief","stone","fibres"]:
        var tex := material.get_shader_parameter(key) as Texture2D
        if key=="fibres" and not specimen.genes.has("horsetail"):
            continue
        check(tex!=null and tex.get_width()>0 and tex.get_width()<=1024 and tex.get_height()>0 and tex.get_height()<=1024,"texture "+key)
    var genes: Dictionary = root_node.get_meta("astra_genes")
    var grown: Dictionary = root_node.get_meta("grown")
    check(genes.size()<=5 and genes.size()==grown.size(),"badge count")
    for key: String in genes:
        found[key] = found.get(key,0)+1
        if selected.has(seed_id):
            roster[key] = true
        var pin: Vector3 = grown[key][0][0]
        var n: Vector3 = grown[key][0][1]
        var owner := 1 if key=="seam" or key=="pair" else 0
        check(pin.is_finite() and n.is_normalized(),"invalid pin "+key)
        var points := PackedVector3Array()
        if EXTRAS.has(key):
            owner = -1
            var extra := matrix.mesh.surface_get_arrays(0)
            var slots: PackedVector2Array = extra[Mesh.ARRAY_TEX_UV]
            var vertices: PackedVector3Array = extra[Mesh.ARRAY_VERTEX]
            for i in range(0,slots.size(),3):
                if roundi(slots[i].x)==EXTRAS[key]:
                    points.append(vertices[i])
                    points.append(vertices[i+1])
                    points.append(vertices[i+2])
        else:
            points = cells[owner]
        var gap := pin_gap(pin,n,points)
        max_gap = maxf(max_gap,gap)
        check(gap<0.015,key+" pin off target %.5f" % gap)
        for i in cells.size():
            if i!=owner and blocks(specimen.gems[i],pin):
                print("CHECK HIDDEN ",seed_id," ",key," by ",i)
                occluded += 1
                break
        pins += 1
    count += 1

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds: Array[int] = []
    for i in range(int(args[0]),int(args[1])+1):
        seeds.append(i)
    if args.size()>=3:
        for id in args[2].split(","):
            selected[int(id)] = true
            if int(id) not in seeds:
                seeds.append(int(id))
    for sd in seeds:
        seed_id = sd
        var specimen := Garnet.new()
        var node := specimen._make(sd)
        inspect(specimen,node)
        node.free()
        if count%32==0:
            print("CHECK through ",seed_id)
    if not selected.is_empty():
        check(roster.size()==12,"gene coverage of contact sheet")
    print("CHECK ",count," finds, ",total," garnets, ",linked," linked via a neighbour, ",pairs," pairs, ",pins," pins, max gap %.6f" % max_gap)
    print("CHECK genes ",found)
    print("CHECK selected ",roster.keys())
    print("CHECK ",failures," failures, ",occluded," pins behind another garnet")
    quit(1 if failures>0 or occluded>0 else 0)
