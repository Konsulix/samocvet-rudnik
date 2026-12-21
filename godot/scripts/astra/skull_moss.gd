extends RefCounted

const Moss := preload("res://scripts/astra/life_moss.gd")
const Survey := preload("res://scripts/astra/life_survey.gd")

# A patch on a steep temple can lie directly under a crown. Test local
# 3D clearance instead of reserving the whole column below each crystal.
class Pocket extends Survey.Mask:
    var blocks: Array[AABB] = []
    var local: Array[AABB] = []

    func _init(parts: Array) -> void:
        super(Survey.Field.new(),Vector3.ZERO,1.0)
        for i in range(2,parts.size()):
            var vertices: PackedVector3Array = parts[i]
            for j in range(0,vertices.size(),24):
                var box := AABB(vertices[j],Vector3.ZERO)
                for k in range(j+1,mini(j+24,vertices.size())): box=box.expand(vertices[k])
                blocks.append(box.grow(0.003))

    func select(p: Vector3) -> bool:
        local.clear()
        var area := AABB(p-Vector3.ONE*0.21,Vector3.ONE*0.42)
        for box in blocks:
            if not area.intersects(box): continue
            if p.distance_squared_to(p.clamp(box.position,box.end))<0.00072: return false
            local.append(box)
        return true

    func clear(low: Vector3,high: Vector3) -> bool:
        var cell := AABB(low,high-low)
        for box in local:
            if box.intersects(cell): return false
        return true

# Fit one small chart in the tangent frame of a bare suture or orbit.
# Use the bridge's own bed, edge, shoots, pigment and landing obstacles.
static func patch(root: Node3D,sd: int,moss: Moss,lichen: bool) -> void:
    var parts: Array = root.get_meta("life_geometry")
    var mask := Pocket.new(parts)
    var bone := TriangleMesh.new()
    const MAG := 64.0
    bone.create_from_faces(Transform3D.IDENTITY.scaled(Vector3.ONE*MAG)*parts[0])
    moss.rng=Rng32.new(sd*7+3)
    moss.remaining=4600
    moss.width=0.68
    var noise := FastNoiseLite.new()
    noise.seed=sd
    noise.frequency=27
    const N := Moss.N
    moss.surface.resize(N*N)
    moss.normals.resize(N*N)
    moss.texture_uv.resize(N*N)
    moss.damp.resize(N*N)
    var sites: Array = root.get_meta("life_spots",[])
    for site: Array in sites:
        var p: Vector3 = site[0]
        var n: Vector3 = site[1]
        if not mask.select(p): continue
        var view := Vector3(0,0.22,1)
        if not bone.intersect_segment((p+view*0.006)*MAG,(p+view*2)*MAG).is_empty(): continue
        moss.field_mask=mask
        moss.chart=Basis(Quaternion(Vector3.UP,n))
        moss.surface.fill(Vector3.INF)
        var count := 0
        for z in range(-14,15):
            for x in range(-14,15):
                var u := Vector2(x,z)/14
                if u.length_squared()>1.0: continue
                var q := p+moss.chart*Vector3(u.x,0,u.y)*0.127
                var hit := bone.intersect_segment((q+n*0.064)*MAG,(q-n*0.047)*MAG)
                if hit.is_empty() or hit.normal.dot(n)<0.42: continue
                var v: Vector3 = hit.position/MAG
                if not mask.clear(v,v): continue
                var i := N*(N/2+z)+N/2+x
                moss.surface[i]=v
                moss.normals[i]=hit.normal
                moss.texture_uv[i]=u*0.55
                moss.damp[i]=noise.get_noise_3dv(v)*0.55
                count+=1
        if count<36: continue
        moss.focus=PackedVector3Array([p])
        moss.scales=PackedFloat32Array([0.092])
        if lichen:
            moss.lichens=moss.bed(root,0,1,SpecAccents.LICHEN[posmod(sd,SpecAccents.LICHEN.size())],true)
        else:
            var tint: Color = SpecAccents.MOSS[posmod(sd,SpecAccents.MOSS.size())]
            moss.patches=moss.bed(root,0,1,tint)
            if moss.patches: moss.scatter(root,tint)
        if moss.lichens or moss.patches: break
