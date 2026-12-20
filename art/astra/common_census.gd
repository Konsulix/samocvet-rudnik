## --headless --path godot --script <absolute path> -- <output.tsv>
## Record badge rolls before meshing. Exercise the actual layout retries.
extends SceneTree

const F := preload("res://scripts/astra/fluorite.gd")
const G := preload("res://scripts/astra/garnet.gd")
const COMMON := ["enhydro","anomaly","druzy","chlorite","limonite","silver"]
var rows: Array[String] = []

func measure(i: int) -> void:
    var sd := i+1
    var f := F.new()
    f._arrange(sd)
    var g := G.new()
    g._layout(sd)
    g._palette()
    g._inclusions()
    g._common(sd)
    var fluor := f.genes.keys()
    var garn := g.genes.keys()
    for key in g.common:
        if key not in garn: garn.append(key)
    rows[i] = "%d\t%s\t%s" % [sd, ",".join(fluor), ",".join(garn)]

func _init() -> void:
    rows.resize(4096)
    var task := WorkerThreadPool.add_group_task(measure,rows.size(),8)
    WorkerThreadPool.wait_for_group_task_completion(task)
    var out := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
    var totals := [{},{}]
    for row in rows:
        assert(not row.is_empty())
        out.store_line(row)
        for j in 2:
            for key in row.split("\t")[1+j].split(",",false):
                if key not in COMMON:
                    totals[j][key] = totals[j].get(key,0)+1
    print("CENSUS ",totals)
    quit()
