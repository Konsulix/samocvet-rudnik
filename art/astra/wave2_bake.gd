## Bake the exact non-fossil bubble mesh and glass after game autoloads
## are ready. Run via --headless --path godot -s <absolute path>.
extends SceneTree

func _init() -> void:
    bake.call_deferred()

func bake() -> void:
    var builder = load("res://scripts/specimen/specimen_builder.gd").new()
    var root_node := Node3D.new()
    builder.root=root_node
    builder.rng=Rng32.new(87)
    builder.seed0=12
    builder.boxes=[]
    builder.keep_out=[]
    var pick := func() -> Vector3: return Vector3.ZERO
    var normal := func(_p: Vector3) -> Vector3: return Vector3.UP
    var st := {rocky=true, rock=root_node, pick=pick, nrm=normal, pick_any=pick, hollows=[], hollows_all=[], irk=0.0}
    builder.gene_m={accents=["bubbles"],scale=1.0,fx="",lustre="glass"}
    builder.dt={local=true,h=-100.0}
    builder._growths(null,null,Color.WHITE,["bubbles"],"single","quartz",st,false)
    var node := root_node.get_child(0) as MultiMeshInstance3D
    assert(node.multimesh.instance_count==40 and node.material_override.shader!=null)
    var sample := Resource.new()
    sample.set_meta("parts",[{mesh=node.multimesh.mesh,material=node.material_override}])
    print("BUBBLES ",node.multimesh.mesh," ",node.material_override," ",node.multimesh.use_colors)
    var result := ResourceSaver.save(sample,"res://assets/astra/life/bubbles.res",ResourceSaver.FLAG_COMPRESS)
    print("BAKE ",error_string(result))
    root_node.free()
    quit(result)
