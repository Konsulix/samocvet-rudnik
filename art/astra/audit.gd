## Run twice per seed on individual workers and compare outputs before animation.
## godot --headless --path godot --script <absolute path> -- amethyst 0,1,-1,12
extends SceneTree

var failures := 0
var seed_id := 0
var reference := {}
var all_genes := {}
var textures := {}
var count := 0
var max_ms := 0.0
var max_triangles := 0
var max_surfaces := 0
var checked_growth := 0
var bubble_groups := {}
var scr: GDScript
var condition := -1

func _init() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        print("AUDIT FAIL ", seed_id, " ", message)
        failures += 1

func make(sd: int) -> Dictionary:
    var start := Time.get_ticks_usec()
    var node: Node3D
    if condition >= 0:
        node = scr.call("build",sd,{"integ":condition})
    else:
        node = scr.call("build",sd)
    return {"node":node, "ms":(Time.get_ticks_usec() - start) / 1000.0}

func inspect_material(mat: ShaderMaterial, sha: HashingContext) -> void:
    var shader := mat.shader
    check(shader != null and shader.resource_path.begins_with("res://shaders/astra/"),"unexpected shader")
    sha.update(shader.resource_path.to_utf8_buffer())
    # Uniform reflection can be empty in a headless renderer. Read the actual
    # per-instance parameters, including the texture paths, without GPU readback.
    for key in ["stone", "veils", "bed", "phase", "grape", "zone", "oxide", "nucleus", "emitter", "spill",
            "rock_map", "bases", "axes", "count", "geode", "incline", "contacts", "contact_count",
            "moss_color", "moss_normal", "tissue", "pigment", "relief",
            "cores", "spins", "habit", "shelf", "water", "rim", "pearl", "lead", "bounce", "terraces",
            "inclusion", "sheet", "dendrites", "bed_profile", "high_cut", "low_cut",
            "layer_origin", "strata", "carbonate", "fissure", "bedding", "softness", "pale",
            "hopper", "chlorite", "limonite", "cavity", "bubble", "pocket_basis", "pocket_origin",
            "wet_planes", "anomaly", "flank", "growth", "chips", "extinction", "fibres", "reflected_glass"]:
        var value: Variant = mat.get_shader_parameter(key)
        if value == null:
            continue
        if value is Texture2D:
            var texture := value as Texture2D
            var size := Vector2i(texture.get_width(),texture.get_height())
            check(size.x > 0 and size.y > 0 and size.x <= 1024 and size.y <= 1024,"texture size")
            var label: String = texture.resource_path if not texture.resource_path.is_empty() else key
            textures[label] = size
            value = [texture.resource_path,size]
        elif value is float:
            check(is_finite(value),"non-finite shader value")
        elif value is Vector3 or value is Vector4:
            check(value.is_finite(),"non-finite shader vector")
        elif value is PackedVector4Array:
            for item in value:
                check(item.is_finite(),"non-finite shader array")
        sha.update(var_to_bytes([key,value]))

# Test the badge against the actual static mesh, and the plant / bubble
# vertices against the same large-prism capsules the optics receive.
func inspect_growth(node: Node3D, genes: Dictionary, grown: Dictionary) -> void:
    var count := 0
    var both := genes.has("moss") and genes.has("mushrooms")
    for key: String in ["moss","fern","mushrooms","bubbles"]:
        if not genes.has(key):
            continue
        count += 1
        var part := "Understory" if both and key=="moss" else "Garden"
        var garden := node.get_node_or_null(part) as MeshInstance3D
        check(garden != null and grown.has(key),"garden and badge disagree")
        if garden and grown.has(key):
            inspect_patch(node,garden,key,grown)
    check(count <= (2 if both else 1),"unexpected growth combination")
    check(node.has_node("Garden") == (count>0),"unlabelled garden")
    check(node.has_node("Understory") == both,"unlabelled moss")

func inspect_patch(node: Node3D, garden: MeshInstance3D, key: String, grown: Dictionary) -> void:
    var vs := PackedVector3Array()
    for surface in garden.mesh.get_surface_count():
        vs.append_array(garden.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
    var anchor: Vector3 = grown[key][0][0]
    var nearest := INF
    for p in vs:
        nearest = minf(nearest,p.distance_squared_to(anchor))
    check(nearest < 0.06*0.06,"callout is away from its growth")
    var quartz := node.get_node_or_null("Quartz") as MeshInstance3D
    if not quartz:
        check(false,"missing quartz")
        return
    var mat := quartz.mesh.surface_get_material(0) as ShaderMaterial
    var bases: PackedVector4Array = mat.get_shader_parameter("bases")
    var axes: PackedVector4Array = mat.get_shader_parameter("axes")
    var active: int = mat.get_shader_parameter("count")
    check(active>0 and active<=12 and axes.size()==12 and bases.size()==12,"invalid optical proxies")
    for j in active:
        var a := axes[j]
        var b := bases[j]
        var axis := Vector3(a.x,a.y,a.z)
        var foot := Vector3(b.x,b.y,b.z)
        var r := b.w*1.106
        for p in vs:
            var delta := p-foot
            delta -= axis*clampf(delta.dot(axis)*a.w,0.0,1.0)
            if delta.length_squared()<r*r-0.00001:
                check(false,"growth inside quartz safety margin")
                return
    if key == "bubbles":
        inspect_bubbles(garden,bases,axes,active)
    checked_growth += 1

# Recover every ball from its rest position, radius and normal. The check
# uses the entire sphere plus the sway envelope, even between mesh vertices.
func inspect_bubbles(garden: MeshInstance3D, bases: PackedVector4Array, axes: PackedVector4Array, active: int) -> void:
    var data := garden.mesh.surface_get_arrays(0)
    var vs: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var ns: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
    var group := PackedVector4Array()
    var last := Vector3.INF
    var on_rock := 0
    var highest := -INF
    for i in vs.size():
        var r := uvs[i].x
        var center := vs[i]-r*ns[i]
        if center.distance_squared_to(last)<0.000001:
            continue
        last = center
        var resting := uvs[i].y>0.5
        if resting:
            on_rock += 1
        highest = maxf(highest,center.y)
        var shell := r+(0.0 if resting else 0.03)
        for j in active:
            var v := Vector3(axes[j].x,axes[j].y,axes[j].z)
            var d := center-Vector3(bases[j].x,bases[j].y,bases[j].z)
            d -= v*clampf(d.dot(v)*axes[j].w,0.0,1.0)
            check(d.length()>=shell+bases[j].w*1.106-0.0001,"bubble reaches a prism")
        for b in group:
            check(center.distance_to(Vector3(b.x,b.y,b.z))>=b.w+shell-0.0001,"touching gas spheres")
        group.append(Vector4(center.x,center.y,center.z,shell))
    check(group.size()>=30 and group.size()<=40,"number of bubbles")
    check(on_rock>=12 and group.size()-on_rock>=5,"bad distribution of gas")
    if not bubble_groups.has(seed_id):
        bubble_groups[seed_id] = [group.size(),on_rock]
        print("AUDIT gas ",seed_id," ",group.size()," balls / ",on_rock," on rock / top %.2f" % highest)

func inspect(node: Node3D) -> String:
    check(node.has_meta("astra_genes") and node.has_meta("grown"),"missing gene metadata")
    var genes: Dictionary = node.get_meta("astra_genes",{})
    var grown: Dictionary = node.get_meta("grown",{})
    var glow: Color = node.get_meta("glow",Color.BLACK)
    check(genes.size() <= 5 and genes.size() == grown.size(),"bad gene count")
    for key in genes:
        all_genes[key] = genes[key]
        check(genes[key] is String and not genes[key].is_empty(),"empty badge")
        check(grown.has(key) and grown[key] is Array and not grown[key].is_empty(),"missing pin")
        for place in grown[key]:
            check(place.size() == 2 and place[0] is Vector3 and place[1] is Vector3,"pin shape")
            check(place[0].is_finite() and place[1].is_normalized(),"invalid pin")
    if node.name == "Amethyst":
        inspect_growth(node,genes,grown)
    var sha := HashingContext.new()
    sha.start(HashingContext.HASH_SHA256)
    sha.update(var_to_bytes([genes,grown,glow]))
    if node.name in [&"Fluorite",&"Garnet"]:
        check(node.has_meta("life_spots") and node.has_meta("companion_slot"),"missing placement data")
        sha.update(var_to_bytes([node.get_meta("life_spots"),node.get_meta("companion_slot")]))
    var triangles := 0
    var surfaces := 0
    for part in node.find_children("*","Node3D",true,false):
        var n := part as Node3D
        check(n.transform.is_finite(),"non-finite transform")
        sha.update(var_to_bytes([n.name,n.transform]))
        if n is MeshInstance3D:
            var m := (n as MeshInstance3D).mesh
            check(m != null and m.get_aabb().is_finite(),"missing mesh or bad bounds")
            for si in m.get_surface_count():
                var arr := m.surface_get_arrays(si)
                var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
                var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
                check(ns.size() == vs.size(),"missing normals")
                for i in vs.size():
                    if not vs[i].is_finite() or not ns[i].is_finite() or ns[i].length_squared() < 0.98:
                        check(false,"non-finite geometry or invalid normal")
                        break
                var indices: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
                triangles += floori((vs.size() if indices.is_empty() else indices.size()) / 3.0)
                surfaces += 1
                sha.update(var_to_bytes(arr))
                var mat := m.surface_get_material(si)
                check(mat != null,"missing material")
                if mat is ShaderMaterial:
                    inspect_material(mat as ShaderMaterial,sha)
    check(triangles > 0 and triangles <= 200000,"triangle budget")
    max_triangles = maxi(max_triangles,triangles)
    max_surfaces = maxi(max_surfaces,surfaces)
    return sha.finish().hex_encode()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    scr = load("res://scripts/astra/%s.gd" % args[0])
    if not scr:
        quit(1)
        return
    var seeds := args[1].split(",")
    if args.size()>2: condition = int(args[2])
    for pass_id in 2:
        for item in seeds:
            seed_id = int(item)
            var thread := Thread.new()
            var err := thread.start(make.bind(seed_id))
            if err != OK:
                print("AUDIT FAIL could not start worker ",err)
                quit(1)
                return
            while thread.is_alive():
                await process_frame
            var res: Dictionary = thread.wait_to_finish()
            var node: Node3D = res.node
            check(is_instance_valid(node) and not node.is_inside_tree(),"worker build")
            var stamp := inspect(node)
            node.free()
            max_ms = maxf(max_ms, res.ms)
            check(res.ms < 1000.0, "time budget")
            count += 1
            if pass_id == 0:
                reference[seed_id] = stamp
            else:
                check(stamp == reference[seed_id],"non-deterministic mesh or metadata")
        seeds.reverse()
    var distinct := {}
    for value in reference.values():
        distinct[value] = true
    check(distinct.size() == reference.size(),"duplicate geometry and metadata for different seeds")
    print("AUDIT ",args[0]," ",count," worker builds, ",distinct.size()," unique, max %.1f ms" % max_ms,
            ", max ",max_triangles," triangles, max ",max_surfaces," surfaces, ",failures," failures")
    if checked_growth:
        print("AUDIT growth ",checked_growth," verified meshes and pins")
    print("AUDIT traits ",all_genes)
    print("AUDIT textures ",textures)
    quit(0 if failures == 0 else 1)
