## Shared accessory geometry on a curved articulated shell. The footprint
## is the shell's damage mask (druzy) or two exposed rib ribbons (silver).
extends RefCounted

const Fossil = preload("res://scripts/astra/trilobite_shell.gd")
const Batch = preload("res://scripts/astra/batch.gd")
const Druzy = preload("res://scripts/astra/common/druzy.gd")
const Facets = preload("res://scripts/astra/common/facets.gd")
const Silver = preload("res://scripts/astra/common/silver.gd")
const Grains = preload("res://scripts/astra/common/grains.gd")
const VIEW := Vector3(0,0.215,1)

static func grow(root: Node3D, shell: Fossil, sd: int, mat: ShaderMaterial, labels: Dictionary, sites: Dictionary) -> float:
    if not labels.has("druzy") and not labels.has("silver"): return 0.0
    var quartz := {tint=Vector3(1.11,1.31,1.53),bounce=0.16}
    var metal := {shine=1.03,bounce=0.17,scale=0.38,clusters=1}
    var coat := Grains.material(PackedVector4Array(),Vector3(0.61,0.51,0.37),quartz,metal)
    coat.set_shader_parameter("strata",Basis.IDENTITY)
    coat.set_shader_parameter("stone",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    coat.set_shader_parameter("relief",load("res://assets/astra/trilobite_spar.png"))
    var units := 0.0
    var free := func(_p: Vector3,_r: float) -> bool: return false
    var clear := func(_p: Vector3) -> bool: return true
    if labels.has("druzy"):
        var grains := Batch.new()
        # The common facet sampler expects plane faces. Here every foot
        # is already an exact fracture vertex after bending and shearing.
        var planes: Array[Facets] = []
        var growth := Druzy.new(sd,grains,planes,{},quartz,free,clear)
        var rng := RandomNumberGenerator.new()
        rng.seed = sd ^ 0x6439bb
        for k in shell.fractures:
            var n := shell.skin.n[k]
            if n.dot(VIEW)<-0.18: continue
            var point := shell.skin.p[k]
            var tangent := n.cross(Vector3.UP if absf(n.y)<0.91 else Vector3.RIGHT).normalized()
            var along := tangent.rotated(n,rng.randf_range(-PI,PI))
            var r := rng.randf_range(0.008,0.019)
            growth._grain(point,n.rotated(along,rng.randf_range(-0.49,0.49)),along,r,true)
        # On an extreme arch the visible row can face away at the
        # default angle. Preserve an attached grain for the side view.
        if grains.positions.is_empty():
            var foot := shell.fractures[0]
            var normal := shell.skin.n[foot]
            var axis := normal.cross(Vector3.UP if absf(normal.y)<0.91 else Vector3.RIGHT).normalized()
            growth._grain(shell.skin.p[foot],normal,axis,0.016,true)
        var best := -INF
        var pick := 0
        for i in range(0,grains.positions.size(),3):
            if grains.coords[i].y<0.92: continue
            var score := grains.positions[i].dot(VIEW)+0.23*grains.normals[i].dot(VIEW)
            if score>best:
                best = score
                pick = i
        sites.druzy = [[grains.positions[pick],grains.normals[pick]]]
        Grains.finish(root,grains,coat)
        units += grains.volume()*2.65
    if labels.has("silver"):
        var skin := shell.skin
        var best := -INF
        var pick := 0
        for k in shell.inlays:
            var score := skin.p[k].dot(VIEW)+0.28*skin.n[k].dot(VIEW)
            if score>best:
                best = score
                pick = k
        var center := skin.p[pick]
        var n := skin.n[pick]
        var along := (skin.p[pick+Fossil.RIB.size()]-skin.p[pick-Fossil.RIB.size()]).normalized()
        var z := n.cross(along).normalized()
        var frame := Basis(n,along,z).orthonormalized()
        var facets := Batch.new()
        # Move the seam origin to an exposed region rather than the
        # planet's origin, then return the deposit to the specimen frame.
        for k in shell.seams:
            facets.positions.append(skin.p[k]-center)
            facets.normals.append(skin.n[k])
        var ore := Batch.new()
        var vein := func(point: Vector3,_r: float) -> bool: return point.length_squared()>0.083
        Silver.new(sd,ore,metal,facets,frame,0.054,0.16,0.0,vein,clear)
        units += ore.volume()*10.49
        for i in ore.positions.size(): ore.positions[i] += center
        Grains.finish(root,ore,coat)
        mat.set_shader_parameter("silver_origin",Vector4(center.x,center.y,center.z,0.34))
        mat.set_shader_parameter("silver_axis",along)
        sites.silver = [[center,n]]
    return units
