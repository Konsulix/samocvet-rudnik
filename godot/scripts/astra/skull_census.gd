## Headless distribution audit, no meshes.
extends SceneTree

const Skull := preload("res://scripts/astra/skull.gd")

func _init() -> void:
    var opts := {}
    for arg in OS.get_cmdline_user_args():
        opts[arg.get_slice("=",0)] = arg.get_slice("=",1)
    for seed_v in range(1,2001):
        var g := Skull.genes(seed_v,opts)
        g.seed = seed_v
        print(JSON.stringify(g))
    quit()
