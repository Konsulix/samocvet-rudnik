## UV2.x is the radial coordinate on each face fan. A contour at t
## covers t² of every triangle. Measure the nominal area before feathering.
extends RefCounted

var pin := []
var area := 0.0

# Keep the raw fraction for valuation. Round only the text shared by both card views.
func label() -> String:
    return "Rainbow film %d%%" % roundi(area*100.0)

func coat(sd: int, batch: RefCounted, chance: float, blaze: float, bevel_bit := false, bevel_min := 0.8) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = sd ^ 0x7f491ad
    if rng.randf()>=chance: return
    var full := rng.randf()<blaze
    var ratio := rng.randf_range(0.06,0.22) if rng.randf()<0.83 else rng.randf_range(0.32,0.84)
    var faces := {}
    var total := 0.0
    var best := -INF
    var lead: Vector4i
    var pos: PackedVector3Array = batch.positions
    for i in range(0,pos.size(),3):
        var n: Vector3 = batch.normals[i]
        var size := (pos[i+1]-pos[i]).cross(pos[i+2]-pos[i]).length()
        total += size
        # Smoky stores the bevel flag in the low bit of UV.x and damage in blue.
        if bevel_bit:
            if roundi(batch.coords[i].x)%2: continue
        elif batch.tints[i].b>bevel_min: continue
        var id := Vector4i(roundi(batch.coords[i].x),roundi(n.x*200),roundi(n.y*200),roundi(n.z*200))
        if not faces.has(id):
            faces[id] = {tris=[], size=0.0, weight=rng.randf_range(0.64,1.25)}
        var face: Dictionary = faces[id]
        face.tris.append(i)
        face.size += size
        var score: float = face.weight*face.size*(n.z+0.29*n.y)*(1.0+pos[i].z*0.52)
        if score>best:
            best=score
            lead=id
            pin=[pos[i],n]
    if pin.is_empty(): return
    if full:
        area=1.0
        return
    var mask := PackedVector2Array()
    mask.resize(pos.size())
    for id in faces:
        if id!=lead and rng.randf()>ratio: continue
        var face: Dictionary = faces[id]
        var radius := rng.randf_range(0.55,0.91) if ratio<0.3 else rng.randf_range(0.78,1.0)
        if id==lead: radius=maxf(radius,0.81)
        area += face.size*radius*radius/total
        for i: int in face.tris:
            mask[i]=Vector2(0,radius)
            mask[i+1]=Vector2(1,radius)
            mask[i+2]=Vector2(1,radius)
    batch.film=mask
