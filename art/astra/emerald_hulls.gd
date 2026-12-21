## Exercise the same seed at all damage thresholds. An isolated geometry test.
extends SceneTree

const Recipe := preload("res://scripts/astra/emerald_recipe.gd")
const Cluster := preload("res://scripts/astra/emerald_cluster.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := 0
    var best := 0.0
    var maximum := 0
    var found := {}
    for sd in range(1,1+int(args[0])):
        var recipe := Recipe.new(sd,{})
        var before := INF
        for integ in [88,87,69,49]:
            var tic := Time.get_ticks_usec()
            var stone := Cluster.new(recipe,integ)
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
    print("HULLS ",total," worst ms ",best," max tris ",maximum)
    quit()
