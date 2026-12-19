## --headless --path godot --script <absolute path> -- 0 127 [integrity]
## Inspect final vertex data independently of the placement algorithm.
extends SceneTree

const Garnet := preload("res://scripts/astra/garnet.gd")
const STEP := 0.114
var queries := {}
var origins := {}
var seed_id := 0
var count := 0
var total := 0
var fails := 0
var small := INF
var large := 0.0
var least := 999
var most := 0
var axes := PackedVector3Array()
var base: Vector3
var radius: float
var high: Vector3
var low: Vector3

func _init() -> void:
    run.call_deferred()

func fail(reason: String) -> void:
    if fails<96:
        print("HOOK FAIL ",seed_id," ",reason)
    fails += 1

func cell(p: Vector3) -> Vector2i:
    return Vector2i(floori(p.x/STEP),floori(p.z/STEP))

func include(p: Vector3, n: Vector3) -> void:
    if not p.is_finite() or not n.is_normalized() or n.y<0.31:
        fail("bad frame")
    if origins.has(p):
        fail("duplicate location")
    origins[p] = n
    var key := cell(p)
    if not queries.has(key):
        queries[key] = []
    queries[key].append(p)

# Exact triangle vs capsule test. An interior minimum of the distance
# lies either on an edge, at one segment end, or at an intersection.
func occupied(a: Vector3, b: Vector3, c: Vector3) -> bool:
    var r := radius-0.00015
    var n := (b-a).cross(c-a).normalized()
    for tip in axes:
        if Geometry3D.segment_intersects_triangle(base,tip,a,b,c)!=null:
            return true
        for p: Vector3 in [base,tip]:
            var d := n.dot(p-a)
            if absf(d)<r and Geometry3D.segment_intersects_triangle(p+n*r,p-n*r,a,b,c)!=null:
                return true
        var prev := c
        for next: Vector3 in [a,b,c]:
            var pair := Geometry3D.get_closest_points_between_segments(base,tip,prev,next)
            if pair[0].distance_squared_to(pair[1])<r*r:
                return true
            prev = next
    return false

func scan(mesh: MeshInstance3D) -> void:
    var data := mesh.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var rock := mesh.name=="Schist"
    var hit := false
    for i in range(0,vs.size(),3):
        var a := vs[i]
        var b := vs[i+1]
        var c := vs[i+2]
        if rock:
            var centre := (a+b+c)/3.0
            if origins.has(centre):
                if ns[i].dot(origins[centre])<0.999:
                    fail("incorrect rock normal")
                origins.erase(centre)
        var lo := a.min(b).min(c)
        var hi := a.max(b).max(c)
        if not rock and not hit and lo.x<high.x and lo.y<high.y and lo.z<high.z \
                and hi.x>low.x and hi.y>low.y and hi.z>low.z and occupied(a,b,c):
            fail("occupied slot "+str(mesh.name)+" kind "+str(uv[i].x))
            hit = true
        var first := cell(lo)
        var last := cell(hi)
        for z in range(first.y,last.y+1):
            for x in range(first.x,last.x+1):
                var key := Vector2i(x,z)
                if not queries.has(key):
                    continue
                for p: Vector3 in queries[key]:
                    if hi.y<=p.y+0.0002 or p.x<lo.x or p.x>hi.x or p.z<lo.z or p.z>hi.z:
                        continue
                    if Geometry3D.ray_intersects_triangle(p+Vector3.UP*0.0002,Vector3.UP,a,b,c)!=null:
                        fail("covered spot "+str(mesh.name)+" kind "+str(uv[i].x))
                        return

func inspect(node: Node3D) -> void:
    queries.clear()
    origins.clear()
    var slot: Dictionary = node.get_meta("companion_slot")
    base = slot.pos
    radius = slot.size
    var axis: Vector3 = slot.normal
    if radius<=0.0 or not is_finite(radius):
        fail("invalid radius")
    small = minf(small,radius)
    large = maxf(large,radius)
    axes = PackedVector3Array([base+axis*2.1*radius,base+Vector3.UP*2.1*radius])
    high = base.max(axes[0]).max(axes[1])+Vector3.ONE*radius
    low = base.min(axes[0]).min(axes[1])-Vector3.ONE*radius
    include(base,axis)
    var life: Array = node.get_meta("life_spots")
    if life.size()<20 or life.size()>60:
        fail("life count")
    most = maxi(most,life.size())
    least = mini(least,life.size())
    total += life.size()
    for pair: Array in life:
        var p: Vector3 = pair[0]
        for tip in axes:
            if Geometry3D.get_closest_point_to_segment(p,base,tip).distance_to(p)<radius+0.01:
                fail("life inside companion")
        include(p,pair[1])
    for part in node.get_children():
        if part is MeshInstance3D:
            scan(part)
    if not origins.is_empty():
        fail("not on rock "+str(origins.size()))
    count += 1

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var integrity := int(args[2]) if args.size()>=3 else 100
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        var node := Garnet.build(sd,{"integ":integrity})
        inspect(node)
        node.free()
        if count%32==0:
            print("HOOK through ",sd," errors ",fails)
    print("HOOK ",count," specimens, ",total," life spots (",least,"..",most,") slot radius ",small,"..",large," errors ",fails)
    quit(1 if fails else 0)
