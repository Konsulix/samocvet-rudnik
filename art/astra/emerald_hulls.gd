## Exercise the same seed at all damage thresholds. An isolated geometry test.
extends SceneTree

const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Cluster := preload("res://scripts/astra/emerald_cluster.gd")

var joins := 0

func _joint(gem: RefCounted,p: Vector3) -> bool:
    var local: Vector3=gem.frame.transposed()*(p-gem.center)/gem.radius
    for side: Plane in gem.body.planes:
        if side.distance_to(local)>0.00001: return false
    return true

func _joined(c: Cluster) -> bool:
    var pair := c.bodies
    var lead := pair[0]
    match c.plan.form:
        Recipe.Form.SCROLL:
            for j in range(1,pair.size()-1):
                var p := pair[j].world(Vector3.UP*(0.51-pair[j].half))
                if not _joint(pair[j-1],p) or not _joint(pair[j],p): return false
                joins+=1
        Recipe.Form.SCEPTER:
            var p := lead.world(Vector3.UP*(0.1-lead.half))
            if not _joint(lead,p) or not _joint(pair[1],p): return false
            joins+=1
        Recipe.Form.FREE:
            for j in range(1,pair.size()):
                var p := pair[j].world(Vector3.DOWN*pair[j].half)
                if not _joint(lead,p): return false
                joins+=1
    return true

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := 0
    var best := 0.0
    var maximum := 0
    var found := {}
    for sd in range(1,1+int(args[0])):
        var recipe := Recipe.new(sd,{})
        if args.has("joins") and recipe.form not in [Recipe.Form.SCROLL,Recipe.Form.SCEPTER,Recipe.Form.FREE]: continue
        var before := INF
        for integ in [88,87,69,49]:
            var tic := Time.get_ticks_usec()
            var stone := Cluster.new(recipe,integ)
            if not _joined(stone):
                print("DETACHED ",sd," at ",integ)
                quit(1)
                return
            var volume := stone.glass.volume()
            var ms := 0.001*(Time.get_ticks_usec()-tic)
            best=maxf(best,ms)
            var tris := stone.glass.positions.size()/3
            if stone.bed:
                tris+=stone.bed.slab.positions.size()/3
                if stone.bed.slab.volume()<0.1 or stone.bed.sites.size()<20:
                    print("BAD GROUND ",sd)
                    quit(1)
                    return
            maximum=maxi(maximum,tris)
            if volume<=0.0 or not is_finite(volume) or volume>before+0.00005:
                print("BAD VOLUME ",sd," ",integ," ",volume," ",before)
                quit(1)
                return
            before=volume
            for body in stone.bodies:
                if body.hull.size()<4 or not body.pin()[0].is_finite():
                    print("BAD HULL ",sd)
                    quit(1)
                    return
            if not found.has(recipe.form):
                found[recipe.form]=sd
                print(Recipe.LAYOUT[recipe.form]," ",sd," bodies ",stone.bodies.size()," tris ",tris," ms ",ms)
            total+=1
    print("HULLS ",total," JOINTS ",joins," worst ms ",best," max tris ",maximum)
    quit()
