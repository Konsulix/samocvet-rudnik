## --headless --path godot --script <absolute path> -- 1 48
## Inspect the construction in root space, separately from GPU timing.
extends SceneTree

const Seam := preload("res://scripts/astra/calcite_seam.gd")
const Habit := preload("res://scripts/astra/calcite_habit.gd")
var failures := 0
var seed_id := 0
var stones := 0
var crystals := 0

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        print("CALCITE FAIL ",seed_id," ",message)
        failures += 1

func touches(g: Habit, p: PackedVector3Array) -> bool:
    var limit := g.footprint*g.footprint
    for v in p:
        if v.distance_squared_to(g.center)<limit and g.contains(v,-0.009):
            return true
    return false

func contacts(seam: Seam) -> void:
    var attached: Array[int] = []
    var pending: Array[int] = []
    var samples: Array[PackedVector3Array] = []
    for i in seam.gems.size():
        var gem := seam.gems[i]
        var points := PackedVector3Array([gem.center])
        var faces := 0
        for j in gem.faces.size():
            var poly := gem.faces[j]
            if poly.size()<3:
                continue
            faces += 1
            var mid := Vector3.ZERO
            for k in poly.size():
                var p := poly[k]
                mid += p
                check(absf(gem.planes[j].distance_to(p))<0.0001,"off-plane vertex")
                check(gem.contains(gem.to_root(p),0.0001),"vertex outside hull")
                points.append(gem.to_root(p))
                points.append(gem.to_root(p.lerp(poly[k-1],0.5)))
            points.append(gem.to_root(mid/poly.size()))
        check(faces>=4 and gem.frame.determinant()>0.999,"invalid hull %d" % i)
        samples.append(points)
        if touches(gem,seam.bed.points):
            attached.append(i)
        else:
            pending.append(i)
    for i in attached:
        for j in pending.duplicate():
            if touches(seam.gems[i],samples[j]) or touches(seam.gems[j],samples[i]):
                attached.append(j)
                pending.erase(j)
    check(pending.is_empty(),"floating %s" % str(pending))

func topology(seam: Seam) -> void:
    var edges := {}
    var indices := seam.bed.indices
    var bad := 0
    for k in range(0,indices.size(),3):
        for j in 3:
            var e := Vector2i(indices[k+j],indices[k+(j+1)%3])
            if edges.has(e):
                bad += 1
            edges[e] = true
    for e: Vector2i in edges:
        if not edges.has(Vector2i(e.y,e.x)):
            bad += 1
    check(bad==0,"open or duplicate rock edges %d" % bad)

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var begin := int(args[0])
    var end := int(args[1])
    for sd in range(begin,end+1):
        seed_id = sd
        var start := Time.get_ticks_usec()
        var seam := Seam.new(sd)
        var ms := (Time.get_ticks_usec()-start)*0.001
        stones += 1
        crystals += seam.gems.size()
        print("CALCITE %d | %s | %s | %s | %s | rock %d | %.2f wear | %d gems | %.2f ms" % [
            sd,Seam.Group.keys()[seam.group],Seam.Body.keys()[seam.body],
            Seam.Deposit.keys()[seam.deposit],Seam.Companion.keys()[seam.companion],
            seam.bed.rock_type,seam.wear,seam.gems.size(),ms])
        check(seam.gems.size()<=Seam.MAX_GEMS,"uniform capacity")
        if not args.has("list"):
            contacts(seam)
            if sd==begin or sd==end or args.has("all"):
                topology(seam)
    print("CALCITE %d stones, %d crystals, %d failures." % [stones,crystals,failures])
    quit(1 if failures>0 else 0)
