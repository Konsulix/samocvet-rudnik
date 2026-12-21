extends RefCounted

const Skull := preload("res://scripts/astra/skull.gd")
static var options := {}

static func build(seed_v: int) -> Node3D:
    return Skull.build(seed_v,options)

