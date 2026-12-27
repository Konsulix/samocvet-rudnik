## An orientation-independent proof that the free nucleus never bumps
## the inner lip. Every triangle lies in the half-space beyond the least
## of its three projections on the direction of its centroid.
extends SceneTree

const Stone := preload("res://scripts/astra/aragonite.gd")

func _init() -> void:
    var count := 0
    var least := INF
    var worst := 0
    var fail := 0
    var end := int(OS.get_cmdline_user_args()[0])
    for sd in range(1,end+1):
        if Stone.roll(sd).form!="cradle": continue
        count+=1
        var item := Stone.build(sd)
        var outside := 0.0
        var inside := 100.0
        var moving: MeshInstance3D
        for part: MeshInstance3D in item.get_children():
            var v: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            if part.name=="InnerSun":
                moving=part
                for p in v: outside=maxf(outside,p.length())
            else:
                for i in range(0,v.size(),3):
                    var ray := (v[i]+v[i+1]+v[i+2]).normalized()
                    inside=minf(inside,minf(ray.dot(v[i]),minf(ray.dot(v[i+1]),ray.dot(v[i+2]))))
        var gap: float = inside-outside-item.travel
        if gap<least:
            worst=sd
            least=gap
        var first := moving.basis
        for i in 120: item.call("_process",1.0/60)
        if gap<=0.0 or item.travel<0.035 or first.is_equal_approx(moving.basis) or not is_equal_approx(moving.basis.determinant(),1.0):
            print("BUMP ",sd," ",gap)
            fail+=1
        item.free()
    print("GAP tested ",count," worst ",worst," minimum clearance ",snappedf(least,0.0001)," bad ",fail)
    quit(1 if fail or not count else 0)
