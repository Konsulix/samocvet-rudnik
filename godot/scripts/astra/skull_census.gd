## Headless distribution audit, no meshes.
extends SceneTree

const Skull := preload("res://scripts/astra/skull.gd")

func _init() -> void:
    for seed_v in range(1,2001):
        print(JSON.stringify(Skull.genes(seed_v)))
    quit()

