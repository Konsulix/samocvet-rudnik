## Topology of an isolated prism. Run --headless --path godot -s <path> -- 1 2000.
extends SceneTree

const Roll := preload("res://scripts/astra/aquamarine_roll.gd")
const Prism := preload("res://scripts/astra/aquamarine_prism.gd")
const Batch := preload("res://scripts/astra/batch.gd")

func _init() -> void:
    var args:=OS.get_cmdline_user_args()
    var errors:=0
    var checks:=0
    for sd in range(int(args[0]),int(args[1])+1):
        var recipe:=Roll.new(sd)
        var previous:=INF
        for grade in 4:
            var rng:=Roll.stream(sd,0x93d8f6)
            var gem:=Prism.new(rng,recipe,Vector3.ZERO,Vector3(0.33,1.0,0.3),
                2.2,0.48,rng.randf()*6,0,recipe.form==Roll.Form.FREE)
            gem.chip(rng,grade,recipe.hand)
            var b:=Batch.new()
            gem.emit(b,0)
            var volume:=b.volume()
            if volume<=0.0 or not is_finite(volume) or volume>previous+0.0001:
                print("VOLUME ",sd," ",grade," ",volume," ",previous)
                errors+=1
            previous=volume
            var edges:={}
            for i in range(0,b.positions.size(),3):
                for j in 3:
                    var a:=b.positions[i+j]
                    var c:=b.positions[i+(j+1)%3]
                    if a==c: continue
                    if not edges.erase([c,a]):
                        if edges.has([a,c]):
                            print("DUPLICATE ",sd," ",grade)
                            errors+=1
                        edges[[a,c]]=true
            if not edges.is_empty():
                errors+=1
                print("OPEN ",sd," ",grade," ",edges.size()," ",edges.keys().slice(0,4))
            checks+=1
    print("PRISMS tests=",checks," errors=",errors)
    quit(int(errors>0))
