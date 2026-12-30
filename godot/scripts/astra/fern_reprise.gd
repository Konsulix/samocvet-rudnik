## A rigid turn of the sealed Osmunda scan about the point at which its
## petiole enters the slab. The imprint and shadow use its original UVs.
extends RefCounted

const Surface = preload("res://scripts/astra/fern_surface.gd")
const Bedding = preload("res://scripts/astra/fern_bedding.gd")
var cast := Surface.new()
var pin := []
var metal_pin := []

func grow(bed: Bedding, rng: RandomNumberGenerator, mat: ShaderMaterial) -> void:
    var record := bed.specimens[0]
    var anchor := record.scan.frond[0]
    for v in record.scan.frond:
        if v.x<anchor.x: anchor = v
    var foot := record.frame*Vector2(anchor.x,anchor.y)
    var base := bed.at(foot,-0.022)
    var side := bed.guide.cross(bed.shore)
    var turn := side*rng.randf_range(0.82,1.08)
    var pitch := rng.randf_range(0.26,0.44)
    var normal := bed.normal(foot)
    var align := Basis(Quaternion(Vector3.BACK,normal))
    var axis := bed.guide.rotated(turn).orthogonal()
    var swing := Basis(Vector3(axis.x,axis.y,0),pitch)*Basis(Vector3.BACK,turn)
    var rotation := align*swing
    var x := rotation*Vector3(record.frame.x.x,record.frame.x.y,0)
    var y := rotation*Vector3(record.frame.y.x,record.frame.y.y,0)
    var z := rotation.z*0.92
    var pose := Transform3D(Basis(x,y,z),base-x*anchor.x-y*anchor.y-z*anchor.z)
    var tip := -INF
    var mid := -INF
    for v in record.scan.frond:
        var pt := pose*v
        var t := clampf(v.x,0.0,1.0)
        cast.point(pt,Vector2(v.x,v.y),Vector2(t,smoothstep(0.02,0.48,t)),Color.WHITE)
        var rank := 0.29*pt.z-absf(t-0.79)-absf(v.y-0.47)*0.46
        if rank>tip:
            tip = rank
            pin = [pt,rotation.z]
        rank = 0.30*pt.z-absf(t-0.40)-absf(v.y-0.59)*0.48
        if rank>mid:
            mid = rank
            metal_pin = [pt,rotation.z]
    # The source projection exchanged X and Y. Restore outward winding
    # after that exchange and the optional reflection in the bed.
    var ids := record.scan.faces
    var flip := pose.basis.determinant()>0.0
    for i in range(0,ids.size(),3):
        cast.triangles.append(ids[i])
        cast.triangles.append(ids[i+(2 if flip else 1)])
        cast.triangles.append(ids[i+(1 if flip else 2)])
    var source := pose*Vector3(0,0,anchor.z)
    var origin := _project(bed,source)
    var shadow := Transform2D(_project(bed,source+x)-origin,_project(bed,source+y)-origin,origin)
    var inv := shadow.affine_inverse()
    mat.set_shader_parameter("shade_u",Vector3(inv.x.x,inv.y.x,inv.origin.x))
    mat.set_shader_parameter("shade_v",Vector3(inv.x.y,inv.y.y,inv.origin.y))

func _project(bed: Bedding, v: Vector3) -> Vector2:
    var p := Vector2(v.x,v.y)
    var light := Vector2(0.46,-0.63)
    return p+light*((v.z-bed.height(p))/(1.0+light.dot(bed.tilt)))
