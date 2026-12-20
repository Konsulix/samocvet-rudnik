## --headless --path godot -s <absolute path> -- [number of seeds]
## Read the final CPU buffers, including every individual in a clump.
extends SceneTree

var minima := {}
var counts := {}
var specimens := {}

func _init() -> void:
    run.call_deferred()

func run() -> void:
    var life = load("res://scripts/astra/our_life.gd")
    life.kinds=["moss","fern","flowers","fungi","lichen","flies"]
    var quartz = load("res://scripts/astra/quartz.gd")
    var flora = load("res://scripts/specimen/spec_flora.gd")
    var fungi = load("res://scripts/specimen/spec_fungi.gd")
    var scans = load("res://scripts/specimen/spec_plants.gd").meshes("fern")
    var args := OS.get_cmdline_user_args()
    var seeds := int(args[0]) if args.size() else 48
    for sd in range(1,seeds+1):
        var obj: Node3D = quartz.build(sd)
        life.grow(obj,sd)
        for node in obj.get_children():
            var gene: String = node.get_meta("gene","")
            if gene not in ["fronds","flowers","mushrooms"]: continue
            var mm: MultiMesh = node.multimesh
            if not mm.instance_count: continue
            var fern := gene=="fronds"
            var source = flora if gene=="flowers" else fungi
            var index: int = scans.find(mm.mesh) if fern else sd%source.KINDS.size()
            var name := "fern%d"%index if fern else String(source.KINDS[index].looks[0][0]).get_slice("_",0)
            var key := "%s/%d %s" % [gene,index,name]
            var buf: PackedFloat32Array = node.get_meta("mmbuf" if fern else "ibuf")
            var span: float = obj.get_meta("mass").span
            var box := mm.mesh.get_aabb()
            var length := box.get_longest_axis_size() if fern else box.size.y
            for j in range(0,buf.size(),16):
                var scale_v := Vector3(buf[j+1],buf[j+5],buf[j+9]).length()
                var size := 100.0*length*scale_v/span
                var scan := mm.mesh.resource_path.get_file()
                print("PLANT ",key," ",sd," ",scan," ",size," ",length," ",buf[j+3]," ",buf[j+7]," ",buf[j+11])
                if not minima.has(key) or size<minima[key][0]:
                    minima[key]=[size,sd,scan]
                counts[key]=counts.get(key,0)+1
                if not specimens.has(key): specimens[key]={}
                specimens[key][sd]=true
        obj.free()
    var keys := minima.keys()
    keys.sort()
    for key in keys:
        print("MIN %s %.4f%% seed=%d %s instances=%d stones=%d" % [key,minima[key][0],minima[key][1],minima[key][2],counts[key],specimens[key].size()])
    quit()
