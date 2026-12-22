## astra_time.gd -- name=skull_alligator_mountain mineral=azurite seeds=1-12
extends RefCounted

const Skull := preload("res://scripts/astra/skull.gd")
const TITLE := Skull.TITLE

static func build(seed_v: int) -> Node3D:
    var ore := "azurite"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("mineral="): ore=arg.get_slice("=",1)
    return Skull.build(seed_v,{beast="alligator",mineral=ore})
