## Condition boundaries, missing material and compatibility of the one-
## and two-argument worker entry points. Run with -- first last.
extends SceneTree

const Fluorite := preload("res://scripts/astra/fluorite.gd")
var failures := 0
var seed_id := 0
var samples := 0
var checked_steps := 0
var peaks := [0.0,0.0,0.0]
var minima := [1.0,1.0,1.0]
var totals := [0.0,0.0,0.0]
var stages := [100,80,60,30]

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        print("CONDITION FAIL ",seed_id," ",message)
        failures += 1

func snapshot(opts: Dictionary, use_default: bool = false) -> PackedByteArray:
    var node := Fluorite.build(seed_id) if use_default else Fluorite.build(seed_id,opts)
    var sha := HashingContext.new()
    sha.start(HashingContext.HASH_SHA256)
    for key in ["astra_genes","grown","glow","companion_slot","life_spots"]:
        sha.update(var_to_bytes(node.get_meta(key)))
    for part in node.get_children():
        sha.update(var_to_bytes(part.mesh.surface_get_arrays(0)))
    node.free()
    return sha.finish()

func thresholds() -> void:
    var pristine := snapshot({},true)
    check(pristine==snapshot({}),"empty options changed original")
    for group in [[88,100,150],[70,80,87],[50,60,69],[-1,0,30,49]]:
        var stamp := pristine
        if group[0]!=88: stamp = snapshot({"integ":group[0]})
        for i in group:
            check(snapshot({"integ":i})==stamp,"unexpected change at %d" % i)

func pinned(points: PackedVector3Array, anchor: Array) -> bool:
    var p: Vector3 = anchor[0]*64.0
    var n: Vector3 = anchor[1]*16.0
    for i in range(0,points.size(),3):
        var hit: Variant = Geometry3D.segment_intersects_triangle(
                p+n,p-n,points[i]*64,points[i+1]*64,points[i+2]*64)
        if hit != null and p.distance_to(hit)<0.0001*64.0: return true
    return false

func volume(f: Fluorite) -> float:
    var head := f.cells[1] if f.habit == f.Habit.STAIR else f.cells[0]
    var batch := Fluorite.Batch.new()
    head.draw(batch,0)
    # A broken corner can cut across several recessed terraces. The
    # callout must move to the remaining lip or floor (e.g. 120 at 60).
    if f.hopper:
        check(pinned(batch.positions,f.grown["hopper"][0]),"Hopper anchor over empty space")
        checked_steps += 1
    var pts := batch.optical
    var value := 0.0
    # Signed volume in the primary crystal's frame. The vertices are
    # clockwise in Godot, including the inward-facing walls of a hopper.
    for i in range(0,pts.size(),12):
        var a := Vector3(pts[i],pts[i+1],pts[i+2])
        var b := Vector3(pts[i+4],pts[i+5],pts[i+6])
        var c := Vector3(pts[i+8],pts[i+9],pts[i+10])
        value += a.dot(c.cross(b))
    return value/6.0

func inspect() -> void:
    var genes := {}
    var original := 0.0
    var last := 0.0
    for i in stages.size():
        var f := Fluorite.new()
        f._arrange(seed_id,stages[i])
        var v := volume(f)
        check(v>0.0,"nonpositive volume")
        if i==0:
            genes = f.genes
            original = v
        else:
            check(genes==f.genes,"condition changed traits")
            check(v<last-0.000001,"volume failed to decrease at %d (%f -> %f)" % [stages[i],last,v])
            var loss := 1.0-v/original
            totals[i-1] += loss
            peaks[i-1] = maxf(peaks[i-1],loss)
            minima[i-1] = minf(minima[i-1],loss)
        last = v
    samples += 1

func run() -> void:
    var args := OS.get_cmdline_user_args()
    for sd: int in [96,120,124,205,234]:
        seed_id = sd
        thresholds()
    for sd in range(int(args[0]),int(args[1])+1):
        seed_id = sd
        if args.has("hopper"):
            var candidate := Fluorite.new()
            candidate._arrange(sd)
            if not candidate.hopper: continue
        inspect()
    for i in 3:
        print("CONDITION ",stages[i+1]," min/mean/max loss ",minima[i]," ",totals[i]/samples," ",peaks[i])
    print("CONDITION ",samples," finds, ",checked_steps," hopper anchors, ",failures," failures")
    quit(1 if failures else 0)
