## --headless --path godot -s <absolute>/hematite_census.gd -- [list]
extends SceneTree

const Stone := preload("res://scripts/astra/hematite.gd")
const Roll := preload("res://scripts/astra/hematite_plan.gd")

func _init() -> void:
    var finds := {}
    var names := {}
    var shapes := {}
    var rocks := {}
    var totals := PackedInt32Array([0,0,0,0,0,0])
    var list := OS.get_cmdline_user_args().has("list")
    var start := Time.get_ticks_usec()
    for sd in range(1,2001):
        var plan := Roll.new(sd)
        var genes := Stone.genes(sd)
        var shape: String = Roll.NAMES[plan.form]
        shapes.get_or_add(shape,[]).append(sd)
        rocks[plan.rock.kind] = rocks.get(plan.rock.kind,0)+1
        totals[genes.size()] += 1
        for key in genes:
            names[key] = genes[key]
            finds.get_or_add(key,[]).append(sd)
        if list: print("FIND ",sd," ",shape," ",plan.host," ",plan.rock.kind," ",",".join(genes.keys()))
    print("CENSUS 2000 · ",Time.get_ticks_usec()-start," us · chips 0–5 ",totals)
    print("ROCK ",rocks)
    for k: String in finds:
        var n: int = finds[k].size()
        print("GENE %s %s %d %.2f%% %s" % [k,names[k],n,n*0.05,finds[k].slice(0,12)])
    for k: String in shapes:
        var n: int = shapes[k].size()
        print("HABIT %s %d %.2f%% %s" % [k,n,n*0.05,shapes[k].slice(0,6)])
    quit()
