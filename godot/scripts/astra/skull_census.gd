## Headless distribution audit, no meshes.
extends SceneTree

const Skull := preload("res://scripts/astra/skull.gd")

func _init() -> void:
    for seed_v in range(1,2001):
        var g := Skull.genes(seed_v)
        g.seed = seed_v
        print(JSON.stringify(g))
    quit()
