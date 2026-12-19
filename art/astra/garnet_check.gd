## --headless --path godot --script <absolute path> -- 0 255
## Optional third argument is a comma-separated seed list for the six new genes.
## Use "-" to skip the list. Optional fourth argument is the integrity.
extends SceneTree

const Garnet := preload("res://scripts/astra/garnet.gd")
const Crystal := preload("res://scripts/astra/garnet_crystal.gd")
const Kind := Garnet.Mica.Kind
const EXTRAS := {"kyanite":Kind.KYANITE, "rose":Kind.ROSE, "points":Kind.POINTS,
    "druzy":Kind.DRUZY, "silver":Kind.SILVER}
const COMMON := ["druzy","chlorite","limonite","anomaly","enhydro","silver"]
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
var rock_faces := 0
var dendrites := 0
var eclipses := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, issue: String) -> void:
    if not ok:
        print("CHECK FAIL ",seed_id," ",issue)
        failures += 1

# Test the triangle soup after construction. A closed rock needs exactly
# one copy of each directed edge and one with the opposite winding.
func inspect_rock(points: PackedVector3Array) -> void:
    var ids := {}
    var edges := {}
    var bad := 0
    for i in range(0,points.size(),3):
        rock_faces += 1
        for j in 3:
            var a := points[i+j]
            var b := points[i+(j+1)%3]
            if not ids.has(a):
                ids[a] = ids.size()
            if not ids.has(b):
                ids[b] = ids.size()
            var e := Vector2i(ids[a],ids[b])
            if edges.has(e):
                bad += 1
            edges[e] = true
    for e: Vector2i in edges:
        if not edges.has(Vector2i(e.y,e.x)):
            bad += 1
    check(bad==0,"%s repeated or open rock edges" % bad)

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

func blocks(vs: PackedVector3Array, p: Vector3) -> bool:
    var start := p+0.0005*VIEW
    for i in range(0,vs.size(),3):
        if Geometry3D.ray_intersects_triangle(start,VIEW,vs[i],vs[i+1],vs[i+2]) != null:
            return true
    return false

# In the pocket's own coordinates the water is a unit sphere. Test the
# actual neighbouring grains, rock, and broken glass, including triangle
# interiors whose three vertices all lie outside the cavity.
func sealed(vs: PackedVector3Array, center: Vector3, axes: Vector3) -> bool:
    var lo := center-axes
    var hi := center+axes
    for i in range(0,vs.size(),3):
        var a := vs[i]
        var b := vs[i+1]
        var c := vs[i+2]
        var left := a.min(b).min(c)
        var right := a.max(b).max(c)
        if left.x>hi.x or left.y>hi.y or left.z>hi.z or right.x<lo.x or right.y<lo.y or right.z<lo.z:
            continue
        a = (a-center)/axes
        b = (b-center)/axes
        c = (c-center)/axes
        var n := (a-b).cross(c-b).normalized()
        if absf(n.dot(b))>=1.0:
            continue
        if Geometry3D.segment_intersects_triangle(n,-n,a,b,c)!=null:
            return false
        var prev := c
        for next: Vector3 in [a,b,c]:
            if Geometry3D.get_closest_point_to_segment(Vector3.ZERO,prev,next).length_squared()<1.0:
                return false
            prev = next
    return true

func inspect_optics(specimen: Garnet, glass: ShaderMaterial, mica: ShaderMaterial, grains: Array) -> void:
    var active := specimen.genes.has("anomaly")
    var shift: Variant = glass.get_shader_parameter("anomaly")
    check(active==(shift!=null and shift>=0.0),"anomaly material and badge disagree")
    if active:
        check(shift!=null and is_equal_approx(shift,specimen.anomaly) and shift<=1.0,"anomaly roll")
    var branching := specimen.branch_axis!=Vector2.ZERO
    var pattern := glass.get_shader_parameter("branches") as Texture2D
    check((pattern!=null)==branching,"dendrite field bound to wrong material")
    if branching:
        var axis: Variant = glass.get_shader_parameter("branch_axis")
        check(active and axis is Vector2 and axis.is_normalized(),"missing dendrite axis")
        check(pattern!=null and pattern.get_width()==768 and pattern.get_height()==768,"dendrite field size")
        dendrites += 1
    elif active:
        eclipses += 1
    var tint: Variant = mica.get_shader_parameter("reflected_glass")
    var silver := specimen.genes.has("silver")
    check(silver==(tint is Vector3 and tint!=Vector3.ZERO),"missing or stray reflection tint")
    if not silver:
        return
    var coords: PackedVector2Array = grains[Mesh.ARRAY_TEX_UV]
    var tints: PackedColorArray = grains[Mesh.ARRAY_COLOR]
    var exposed := false
    var dark := false
    var wire := false
    for i in coords.size():
        if roundi(coords[i].x)==Kind.SILVER:
            exposed = exposed or tints[i].a>0.85
            dark = dark or tints[i].a<0.13
            wire = wire or coords[i].y>0.94
    check(exposed and dark,"silver missing ridge or hollow")
    check(wire,"silver missing threads")

func inspect(specimen: Garnet, root_node: Node3D) -> void:
    var garnets := root_node.get_node("Garnets") as MeshInstance3D
    var matrix := root_node.get_node("Mica") as MeshInstance3D
    var data := garnets.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var ids: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var extra := matrix.mesh.surface_get_arrays(0)
    var slots: PackedVector2Array = extra[Mesh.ARRAY_TEX_UV]
    var vertices: PackedVector3Array = extra[Mesh.ARRAY_VERTEX]
    var cells: Array[PackedVector3Array] = []
    for i in specimen.gems.size():
        cells.append(PackedVector3Array())
    for i in vs.size():
        var id := roundi(ids[i].x)
        if id>=0:
            cells[id].append(vs[i])
    inspect_rock(specimen.bed.rock.positions)
    inspect_contacts(specimen,cells)
    var material := garnets.mesh.surface_get_material(0) as ShaderMaterial
    inspect_optics(specimen,material,matrix.mesh.surface_get_material(0) as ShaderMaterial,extra)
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
    for item in specimen.common:
        check(genes.has(item),"missing "+item)
    for item: String in ["kyanite","rose","points"]:
        check(not genes.has(item),"disabled companion "+item)
    if genes.has("enhydro"):
        var lead := specimen.gems[0]
        check(lead.wear<=0.61,"water in opaque stone")
        check(specimen.axes.y*specimen.axes.y/specimen.axes.x>0.47*specimen.axes.y,"gas curvature")
        var center := lead.center+lead.radius*specimen.pocket
        var size := lead.radius*specimen.axes
        check(sealed(vs,center,size),"glass enters pocket")
        check(sealed(vertices,center,size),"matrix grain enters pocket")
        check(sealed(specimen.bed.rock.positions,center,size),"rock enters pocket")
        for face in lead.planes:
            var axis := lead.frame*face.normal
            var gap := face.d-axis.dot(specimen.pocket)-(axis*specimen.axes).length()
            check(gap>=0.04,"unsealed water inclusion")
    check(specimen.sites.life.size()>=20 and specimen.sites.life.size()<=60,"life_spots count")
    check(not specimen.sites.slot.is_empty() and specimen.sites.slot.size>0.0,"companion_slot missing")
    for key: String in genes:
        found[key] = found.get(key,0)+1
        if selected.has(seed_id):
            roster[key] = true
        var pin: Vector3 = grown[key][0][0]
        var n: Vector3 = grown[key][0][1]
        var owner := specimen.gems.find(specimen.anchors[key][0]) if specimen.anchors.has(key) else 0
        check(pin.is_finite() and n.is_normalized() and n.dot(VIEW)>0.0,"invalid or back-facing pin "+key)
        var points := PackedVector3Array()
        if EXTRAS.has(key):
            for i in range(0,slots.size(),3):
                if roundi(slots[i].x)==EXTRAS[key]:
                    points.append(vertices[i])
                    points.append(vertices[i+1])
                    points.append(vertices[i+2])
        else:
            points = cells[owner]
        var gap := pin_gap(pin,n,points)
        max_gap = maxf(max_gap,gap)
        check(gap<0.0001,key+" pin off target %.6f" % gap)
        if blocks(vs,pin) or blocks(vertices,pin) or blocks(specimen.bed.rock.positions,pin):
            print("CHECK HIDDEN ",seed_id," ",key)
            occluded += 1
        pins += 1
    count += 1

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var seeds: Array[int] = []
    for i in range(int(args[0]),int(args[1])+1):
        seeds.append(i)
    var integrity := int(args[3]) if args.size()>=4 else 100
    if args.size()>=3 and args[2]!="-":
        for id in args[2].split(","):
            selected[int(id)] = true
            if int(id) not in seeds:
                seeds.append(int(id))
    for sd in seeds:
        seed_id = sd
        var specimen := Garnet.new()
        var node := specimen._make(sd,{"integ":integrity})
        inspect(specimen,node)
        node.free()
        if count%32==0:
            print("CHECK through ",seed_id)
    if not selected.is_empty():
        for item: String in COMMON:
            check(roster.has(item),"missing "+item+" in sheet")
    print("CHECK ",count," finds, ",total," garnets, ",linked," linked via a neighbour, ",pairs," pairs, ",pins," pins, max gap %.6f" % max_gap)
    print("CHECK rock faces ",rock_faces)
    print("CHECK genes ",found)
    print("CHECK anomalies ",eclipses," eclipses, ",dendrites," dendrites")
    print("CHECK selected ",roster.keys())
    print("CHECK ",failures," failures, ",occluded," pins blocked by the finished meshes")
    quit(1 if failures>0 or occluded>0 else 0)
