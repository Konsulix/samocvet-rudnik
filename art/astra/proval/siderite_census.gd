## Enumerate the deterministic recipe without instantiating the meshes.
## Godot --headless --path godot -s <absolute path> -- 2000
extends SceneTree

const Siderite := preload("res://scripts/astra/siderite.gd")

func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var total := int(args[0]) if not args.is_empty() else 2000
    var frequency := {}
    for i in range(1,total+1):
        var v := Siderite.recipe(i)
        var row := "FIND " + str(i)
        for key in v:
            var id := str(key)+"="+str(v[key])
            row += " "+id
            frequency[id] = frequency.get(id,0)+1
        print(row)
    print("CENSUS ",total," ",frequency)
    quit()
