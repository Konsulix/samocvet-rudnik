## Worker / contract regression test. Run with --headless --path godot -s
## <absolute path of this script> -- [additional seeds separated by commas].
## Only the harness inspects the finished surfaces, after the worker joins.
extends SceneTree

const Generator := preload("res://scripts/astra/olivine.gd")
const Plan := preload("res://scripts/astra/olivine_plan.gd")

var ids := {}
var failures := 0
var worst := 0
var count := 0
var slowest := 0
const EXAMPLES := [365,63,33,170,81,561,84,554,359]

func _init() -> void:
    run.call_deferred()

func verify(ok: bool, sd: int, reason: String) -> void:
    if ok: return
    failures+=1
    print("FAIL ",sd," ",reason)

func run() -> void:
    check_coils(3072)
    check_wonders(3072)
    var seeds := range(1,49)
    seeds.append_array([0,-1,2147483647,4294967297])
    var picks := {}
    for arg in OS.get_cmdline_user_args():
        for label in arg.split(",",false):
            var sd := int(label)
            if not seeds.has(sd): seeds.append(sd)
            picks.merge(Generator.genes(sd))
    for sd in range(1,2001):
        var available := Generator.genes(sd)
        if available.keys().any(func(k: String) -> bool: return not picks.has(k)):
            if not seeds.has(sd): seeds.append(sd)
            picks.merge(available)
    for sd in EXAMPLES:
        if not seeds.has(sd): seeds.append(sd)
        picks.merge(Generator.genes(sd))
    print("PICKS ",picks.size(),"/",Plan.LABEL.size()," ",picks.keys())
    verify(picks.size()==Plan.LABEL.size(),0,"incomplete selection")
    var results := {}
    for pass_id in 2:
        for sd in seeds:
            var worker := Thread.new()
            var start := Time.get_ticks_msec()
            if worker.start(Generator.build.bind(sd))!=OK:
                quit(2)
                return
            # The renderer and shared resources may answer the worker
            # from the main loop, just as on the reveal screen.
            while worker.is_alive():
                await process_frame
            var stone := worker.wait_to_finish() as Node3D
            var elapsed := Time.get_ticks_msec()-start
            slowest=maxi(slowest,elapsed)
            count+=1
            if not stone:
                verify(false,sd,"null root")
                continue
            var key := examine(sd,stone,pass_id==0)
            if pass_id==0 and sd in EXAMPLES:
                print("TIMED ",sd," ",elapsed," ms")
            if pass_id==0: results[sd]=key
            else: verify(results.get(sd)==key,sd,"mesh, parameter or metadata mismatch")
            stone.free()
        seeds.reverse()
    verify(ids.size()==Plan.LABEL.size(),0,"not all badges tested")
    print("CHECK ",count," builds, ",ids.size()," badges, max ",worst,
            " triangles, ",slowest," ms, ",failures," failures")
    quit(1 if failures>0 else 0)

func examine(sd: int,stone: Node3D,detail: bool) -> int:
    var badges: Dictionary=stone.get_meta("astra_genes")
    var pins: Dictionary=stone.get_meta("grown")
    var mass: Dictionary=stone.get_meta("mass")
    verify(stone.name==Generator.TITLE and not stone.is_inside_tree(),sd,"root")
    verify(badges==Generator.genes(sd) and badges.size()<=5,sd,"badges")
    verify(pins.size()==badges.size(),sd,"pin count")
    verify(stone.get_meta("rock_share")==Generator.rock_share(sd),sd,"share")
    verify(stone.get_meta("palette") in Plan.PALETTE,sd,"shade")
    if badges.has("irid"):
        var area: float=stone.get_meta("irid_area",0.0)
        verify(area>0.0 and area<=1.0,sd,"surface coverage")
    ids.merge(badges)
    var signature := [badges,pins,mass,stone.get_meta("glow")]
    var bounds := AABB()
    var total := 0
    var has_crystal := false
    for child in stone.get_children():
        if not child is MeshInstance3D: continue
        var part := child as MeshInstance3D
        has_crystal=has_crystal or part.has_meta("crystal")
        var mesh := part.mesh
        var box := part.transform*part.get_aabb()
        verify(box.is_finite() and box.has_volume(),sd,"bounds")
        bounds=bounds.merge(box) if bounds.has_volume() else box
        verify(mesh and mesh.get_surface_count()==1,sd,"batch")
        var arrays := mesh.surface_get_arrays(0)
        var pts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
        verify(pts.size()==normals.size() and pts.size()%3==0,sd,"triangles")
        total+=floori(pts.size()/3.0)
        if detail:
            for i in pts.size():
                if not pts[i].is_finite() or not normals[i].is_normalized():
                    verify(false,sd,"invalid vertex / normal")
                    break
        for array in arrays:
            if array!=null: signature.append(hash(array))
        var mat := mesh.surface_get_material(0) as ShaderMaterial
        verify(mat and mat.shader!=null,sd,"material")
        if detail and part.name in [&"Peridot",&"DrawnGlass"]:
            check_variant(sd,mat,badges)
        signature.append(mat.shader.resource_path)
        for uniform in mat.shader.get_shader_uniform_list():
            var arg: Variant=mat.get_shader_parameter(uniform.name)
            if arg is Texture2D:
                verify(arg.get_width()<=1024 and arg.get_height()<=1024,sd,"texture size")
                signature.append([arg.resource_path,arg.get_size()])
            elif arg!=null: signature.append(hash(arg))
    for k in badges:
        verify(pins.has(k) and pins[k].size()==1,sd,"missing pin "+k)
        var pair: Array=pins[k][0]
        var p: Vector3=pair[0]
        var n: Vector3=pair[1]
        verify(p.is_finite() and bounds.grow(0.003).has_point(p),sd,"point "+k)
        verify(n.is_normalized(),sd,"normal "+k)
    verify(has_crystal and total>0 and total<200000,sd,"mesh budget")
    verify(mass.min>0 and mass.rock>=0 and mass.units>0 and
            is_equal_approx(mass.span,bounds.get_longest_axis_size()),sd,"mass")
    worst=maxi(worst,total)
    if detail and sd in EXAMPLES: print("GEOMETRY ",sd," ",total," triangles")
    return hash(signature)

func check_variant(sd: int,mat: ShaderMaterial,badges: Dictionary) -> void:
    var file := "olivine"
    for kind in ["bloom","tide"]:
        if badges.has("ol_"+kind): file+="_"+kind
    verify(mat.shader.resource_path.get_file()==file+".gdshader",sd,"glass variant")
    if badges.has("ol_bloom"):
        var shells: PackedVector4Array=mat.get_shader_parameter("film_shell")
        var films: int=mat.get_shader_parameter("film_count")
        verify(films>=10 and films<=15 and shells.size()==15,sd,"fracture count")
        for i in films:
            var s := shells[i]
            var r := Vector3(s.x,s.y,s.z).length()
            verify(r>0.0 and is_equal_approx(r,s.w),sd,"fracture misses chromite")

# Sufficient test for physical contact. At least one earlier crystal
# must overlap this one on the line joining their two centres, even
# allowing for the bevels. Child buds are stored after all terraces.
func check_coils(limit: int) -> void:
    var families := 0
    var links := 0
    for sd in range(1,limit+1):
        var plan := Plan.new(sd)
        if plan.form!=Plan.Form.VOLUTE: continue
        var group := Generator.Group.new(plan)
        families+=1
        for i in range(1,group.gems.size()):
            var a := group.gems[i]
            var joined := false
            for j in i:
                var b := group.gems[j]
                var gap := b.centre-a.centre
                if gap.length()>a.size.length()+b.size.length(): continue
                var ra := -a.solid.entry(Vector3.ZERO,a.axes.transposed()*(-gap)/a.size)
                var rb := -b.solid.entry(Vector3.ZERO,b.axes.transposed()*gap/b.size)
                if is_finite(ra+rb) and ra+rb>=1.02:
                    joined=true
                    break
            verify(joined,sd,"detached terrace or bud "+str(i))
            links+=1
    print("COILS ",families," families, ",links," links")

# For the torn sheet, project the buried ends onto its two-sided
# iron and glass caps. The mid-plane is solid under each of those caps.
func check_wonders(limit: int) -> void:
    var tides := 0
    var pulled := 0
    for sd in range(1,limit+1):
        var plan := Plan.new(sd)
        if not plan.tide: continue
        var sheet := Generator.Tide.new(plan)
        tides+=1
        verify(not sheet.gems.is_empty() and sheet.gems.size()<=64,sd,"bridge count")
        var pigments := {}
        for j in range(0,sheet.glass.positions.size(),3):
            var cell := (int(sheet.glass.optical[4*j+3])-1)>>1
            var shade := sheet.glass.tints[j].r
            verify(pigments.get(cell,shade)==shade,sd,"split grain tint")
            pigments[cell]=shade
        for gem in sheet.gems:
            pulled+=1
            for sign_y: float in [-1.0,1.0]:
                var p := gem.world(Vector3.UP*sign_y*0.97)
                var local := sheet.frame.transposed()*p
                var v := Vector2(local.x,local.y)
                verify(absf(local.z)<sheet.depth*0.94 and
                        (_covered(sheet.iron,sheet.frame,v) or _covered(sheet.glass,sheet.frame,v)),
                        sd,"glass outside the lip "+str(v))
    print("WONDERS ",tides," meteorites, ",pulled*2," ends")

func _covered(batch: Generator.Batch,axes: Basis,v: Vector2) -> bool:
    var inverse := axes.transposed()
    var points := batch.positions
    for j in range(0,points.size(),3):
        if axes.z.dot(batch.normals[j])<0.24: continue
        var a := inverse*points[j]
        var b := inverse*points[j+1]
        var c := inverse*points[j+2]
        if Geometry2D.point_is_inside_triangle(v,Vector2(a.x,a.y),Vector2(b.x,b.y),Vector2(c.x,c.y)):
            return true
    return false
