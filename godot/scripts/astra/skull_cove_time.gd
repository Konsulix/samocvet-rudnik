## Test wrapper for res://tests/astra_time.gd. Pass mineral=... beast=... after --.
extends RefCounted

const Skull := preload("res://scripts/astra/skull.gd")

static func build(seed_v: int) -> Node3D:
    var opts := {}
    for arg in OS.get_cmdline_user_args():
        var key := arg.get_slice("=",0)
        if key in ["mineral","beast"]: opts[key]=arg.get_slice("=",1)
    if opts.get("beast")=="human": opts.beast=""
    return Skull.build(seed_v,opts)
