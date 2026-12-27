## Fast geometry check for the optical dipyramid, including the two
## extremes of truncation and the orientation of the bevel triangles.
extends SceneTree
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const Batch := preload("res://scripts/astra/batch.gd")

func _init() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 190487
    var failures := 0
    var max_polys := 0
    var error := 0.0
    for j in 128:
        var axes := Basis(Vector3.UP, rng.randf()*TAU)
        var crystal := Habit.new(Vector3.ZERO,axes,1.0)
        var b := rng.randf_range(0.52,0.96)
        var height := rng.randf_range(0.72,1.82)
        var belt := rng.randf_range(0.02,0.45)
        crystal.shape(height,belt,b,(belt+height)*rng.randf_range(0.47,1.0),
                rng.randf_range(0.67,1.0),b*rng.randf_range(0.45,0.92),rng.randf_range(1.02,1.24))
        crystal.finish(rng,rng.randf())
        var mesh := Batch.new()
        crystal.emit(mesh,j)
        if mesh.volume()<0.13: failures+=1
        for i in crystal.cuts.size():
            for p in crystal.faces[i]:
                for q in crystal.cuts: error = maxf(error,p.dot(q)-1)
        for i in range(0,mesh.positions.size(),3):
            var p := mesh.positions[i]
            var n := mesh.normals[i]
            if n.dot(p)<-0.01 or not n.is_finite(): failures+=1
        max_polys = maxi(max_polys,mesh.positions.size()/3)
    print("SULPHUR 128 hulls, max plane error ",error,", max tris ",max_polys,", failures ",failures)
    quit(1 if error>0.0001 or failures else 0)
