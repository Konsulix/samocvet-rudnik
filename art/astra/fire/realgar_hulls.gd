## Independent geometry audit. Run headless after import, before the studio.
extends SceneTree

const Habit := preload("res://scripts/astra/realgar_habit.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")

func _init() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 75161
    var failures := 0
    var open := 0
    var tris := 0
    var peak := 0.0
    var start := Time.get_ticks_usec()
    for i in 512:
        var batch := Batch.new()
        var thick := rng.randf_range(0.35, 1.07)
        var length_v := rng.randf_range(1.45, 6.01)
        var prism := Habit.new(Vector3.ZERO, Basis.IDENTITY, 1.0, length_v, thick)
        var lattice := Vector3(rng.randf_range(-0.49, 0.49), rng.randf_range(-0.4, 0.33),
                rng.randf_range(-0.25, 0.25))
        prism.grow(rng, lattice, rng.randf(), 0.37)
        prism.emit(batch, 0)
        var edges := {}
        var excess := 0.0
        var mid := Vector3.UP * 0.5 * length_v
        var bad := 0
        var verts := batch.positions
        var ids := batch.indices
        for j in range(0, ids.size(), 3):
            if (verts[ids[j]]-mid).dot(batch.normals[ids[j]]) < -0.0001:
                bad += 1
            for k in 3:
                var a := verts[ids[j+k]]
                var b := verts[ids[j+(k+1)%3]]
                if not a.is_finite(): bad += 1
                for plane in prism.planes:
                    excess = maxf(excess, plane.distance_to(a))
                var key := [a,b] if a < b else [b,a]
                edges[key] = int(edges.get(key, 0)) + (1 if a < b else -1)
        var holes := 0
        for key in edges:
            if edges[key] != 0: holes += 1
        if holes > 0: open += 1
        peak = maxf(peak, excess)
        tris += ids.size()
        if bad or holes or excess > 0.0005 or verts.is_empty() or batch.volume() < thick*length_v:
            if failures < 10:
                print("HULL ", i, " bad=", bad, " unpaired=", holes, " outside=", excess)
            failures += 1
    print("HULLS 512, failures=", failures, " open=", open, " max excess=", peak,
            " avg tris=", tris/1536.0, " full audit ms=", 0.001*(Time.get_ticks_usec()-start))
    quit(1 if failures else 0)
