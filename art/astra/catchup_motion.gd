## --headless --path godot -s <absolute path> -- species seed [seed ...]
extends SceneTree

const Enhydro := preload("res://scripts/astra/common/enhydro.gd")
func _init() -> void:
    run.call_deferred()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var species := load("res://scripts/astra/%s.gd"%args[0]) as GDScript
    var failures := 0
    for sd in args.slice(1):
        for integ in [100,37]:
            var stone := species.call("build",int(sd),{"integ":integ}) as Node3D
            if not stone:
                quit(2)
                return
            var genes: Dictionary = stone.get_meta("astra_genes")
            if genes.size()!=stone.get_meta("grown").size(): failures+=1
            if stone is Enhydro:
                root.add_child(stone)
                stone.set_process(false)
                var rest: Vector3 = stone.offset
                var excursion := 0.0
                for frame in 240:
                    stone.rotation.y = 0.08*minf(32.0,frame)
                    stone._process(1.0/60)
                    excursion = maxf(excursion,rest.distance_to(stone.offset))
                    for facet: Plane in stone.channel:
                        if facet.distance_to(stone.offset)>0.0001: failures+=1
                print(sd," ",integ," axial=",stone.axial," travel=",excursion," final=",rest.distance_to(stone.offset))
                if excursion<0.001 or rest.distance_to(stone.offset)>0.0001: failures+=1
            elif integ==100:
                failures+=1
            stone.free()
    print("FAILURES ",failures)
    quit(int(failures>0))
