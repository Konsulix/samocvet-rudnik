## Independent audit of the envelope before microscopic vertex wear.
## Each prism must meet the matrix or connect through another prism.
## For Stopped time only the deliberately suspended sections are exempt.
extends SceneTree

const Group := preload("res://scripts/astra/realgar_group.gd")
const Bed := preload("res://scripts/astra/realgar_bed.gd")
const Guest := preload("res://scripts/astra/realgar_guest.gd")
const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Sites := preload("res://scripts/astra/realgar_sites.gd")
const Molt := preload("res://scripts/astra/realgar_molt.gd")

var checked := 0
var loose := 0
var loose_seeds := 0
var invalid := 0
var buried := 0
var pins := 0
var hidden := 0
var sections := 0
var fused := 0
var max_bodies := 0
var ends := 0
var heel_points := 0

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var list: Array = []
    if args.size() and args[0].contains(","):
        for key in args[0].split(",",false):
            list.append(int(key))
    else:
        list = range(1,(int(args[0]) if args.size() else 48)+1)
    for sd: int in list:
        var plan := Group.new(sd)
        var bed := Bed.new(plan)
        var guest: Guest
        if plan.guest:
            guest = Guest.new(plan,bed.profile)
        var shell := Molt.new(plan) if plan.shape==Group.Form.MOLT else null
        Sites.new().locate(plan,guest,shell)
        if shell:
            _inspect_molt(plan,shell)
        var old := loose
        _inspect(plan,bed,shell)
        if loose > old:
            loose_seeds += 1
    print("CHECK seeds=",list.size()," prisms=",checked," peak=",max_bodies," loose=",loose,
            " seeds_with_loose=",loose_seeds," invalid=",invalid," hidden=",hidden,
            "/",pins," buried=",buried," fused=",fused,"/",sections,
            " rind_ends=",ends," chips=",heel_points)
    quit(1 if invalid+loose+fused else 0)

func _inspect_molt(plan: Group, shell: Molt) -> void:
    if not plan.pins["realgar_molt"][0] in shell.pins:
        print("MISSING MOLT ",plan.sd)
        invalid += 1
    var host := plan.bodies[0]
    var vertices := shell.batch.positions
    for start in range(0,vertices.size(),Molt.LEAF):
        for offset: int in [0,Molt.ROW*Molt.ROWS]:
            var inside := false
            for i in Molt.ROW:
                var p := vertices[start+offset+i]
                var local := host.axes.transposed()*(p-host.origin)/host.radius
                var gap := -INF
                for plane in host.planes:
                    gap = maxf(gap,plane.distance_to(local))
                if gap < -0.035:
                    inside = true
                    break
            ends += 1
            if not inside:
                print("DETACHED MOLT ",plan.sd," ",start," ",offset)
                invalid += 1

func _inspect(plan: Group, bed: Bed, shell: Molt) -> void:
    var sets: Array[Array] = []
    var boxes: Array[AABB] = []
    var connected := {}
    var count := plan.bodies.size()
    checked += count
    max_bodies = maxi(max_bodies,count)
    for i in count:
        var body := plan.bodies[i]
        var pl: Array[Plane] = []
        for face in body.planes:
            var n := body.axes*face.normal
            pl.append(Plane(n,face.d*body.radius+n.dot(body.origin)))
        var pts := Geometry3D.compute_convex_mesh_points(pl)
        if pts.size()<4:
            print("INVALID ",plan.sd," ",i)
            invalid += 1
        sets.append(pl)
        var box := AABB()
        if pts.size():
            box = AABB(pts[0],Vector3.ZERO)
        var low := 0
        for p in pts:
            box = box.expand(p)
            if p.y < bed.profile.sample_y(p)+0.002:
                low += 1
                if p.y > bed.profile.sample_y(p,true)-0.002:
                    connected[i] = true
        for u: float in [0.07,0.27,0.52,0.79]:
            var p := body.spot(Vector3.UP*body.high*u)
            if p.y <= bed.profile.sample_y(p) and p.y>=bed.profile.sample_y(p,true):
                connected[i]=true
        if low == pts.size():
            buried += 1
        if plan.shape==Group.Form.TIME and i>0 and i<=plan.hero:
            sections += 1
            connected[i]=true
            if _touch(pl,sets[i-1]):
                print("JOIN ",plan.sd," ",i)
                fused += 1
        if i in plan.shards:
            connected[i] = true
        if shell and i >= count-shell.roots.size():
            var point := shell.batch.positions[shell.roots[i-count]]
            var gap := -INF
            for face in pl:
                gap = maxf(gap,face.distance_to(point))
            if gap < -0.0001:
                heel_points += 1
                connected[i] = true
            else:
                print("DETACHED SCALE ",plan.sd," ",i)
                invalid += 1
        boxes.append(box)
    # Reject by slabs before the exact convex test.
    var pending := true
    var tested := {}
    while pending:
        pending = false
        for i in count:
            if connected.has(i):
                continue
            for j: int in connected.keys():
                if not boxes[i].intersects(boxes[j]):
                    continue
                var key := Vector2i(i,j)
                if tested.has(key):
                    continue
                tested[key] = true
                if _touch(sets[i],sets[j]):
                    connected[i] = true
                    pending = true
                    break
    for i in count:
        if not connected.has(i):
            loose += 1
            var role := "primary" if i<plan.major else ("step" if i<plan.rooted else "sprout")
            print("LOOSE ",plan.sd," ",Group.FORM[plan.shape]," ",role," ",i," ",boxes[i])
    var look := Vector3(0,0.18,1).normalized()
    for key in plan.pins:
        var point: Vector3 = plan.pins[key][0][0]
        var normal: Vector3 = plan.pins[key][0][1]
        pins += 1
        if not point.is_finite() or not normal.is_normalized():
            invalid += 1
            continue
        for planes in sets:
            var start := 0.008
            var end := 4.0
            for face: Plane in planes:
                var speed := face.normal.dot(look)
                if absf(speed)<0.000001:
                    if face.is_point_over(point):
                        end = -1
                elif speed>0:
                    end = minf(end,-face.distance_to(point)/speed)
                else:
                    start = maxf(start,-face.distance_to(point)/speed)
                if end<=start:
                    break
            if start<end:
                print("HIDDEN ",plan.sd," ",key)
                hidden+=1
                break

func _touch(a: Array, b: Array) -> bool:
    var pl: Array[Plane] = []
    pl.append_array(a)
    pl.append_array(b)
    return not Geometry3D.compute_convex_mesh_points(pl).is_empty()
