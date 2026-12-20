## --headless --path godot -s <absolute path to life_time.gd> -- name=quartz seeds=1-48
## astra_time runs in _init, before the game autoloads needed by life exist.
## Install it on this SceneTree after startup, with an in-memory build adapter.
extends SceneTree

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var adapter := GDScript.new()
    adapter.source_code="""
extends RefCounted
const Quartz := preload("res://scripts/astra/quartz.gd")
const Bridge := preload("res://scripts/astra/our_life.gd")
static func build(sd: int) -> Node3D:
    var specimen := Quartz.build(sd)
    Bridge.grow(specimen,sd)
    return specimen
"""
    if adapter.reload()!=OK:
        quit(1)
        return
    load("res://scripts/astra/our_life.gd").kinds=["moss","fern","flowers","fungi","lichen","flies"]
    root.set_meta("timer_adapter",adapter)
    adapter.take_over_path("res://scripts/astra/quartz.gd")
    set_script.call_deferred(load("res://tests/astra_time.gd"))
