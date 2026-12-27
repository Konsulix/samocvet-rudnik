## Reprise raises the scanned, sealed 3D frond from its own impression.
## No second flat stamp or reconstructed pinnae.
extends RefCounted

const Surface = preload("res://scripts/astra/fern_surface.gd")
const Bedding = preload("res://scripts/astra/fern_bedding.gd")
var cast := Surface.new()
var pin := []
var shadow: Vector2

func grow(bed: Bedding, rng: RandomNumberGenerator) -> void:
    var record := bed.specimens[0]
    var sweep := rng.randf_range(0.63,0.93)
    var lift := rng.randf_range(0.39,0.68)
    var right := bed.shore
    var drift := right*sweep-bed.guide*0.23
    shadow = drift+Vector2(0.35,-0.45)*lift
    var score := -INF
    for v in record.scan.frond:
        var uv := Vector2(v.x,v.y)
        var original := record.frame*uv
        var t := clampf(uv.x,0.0,1.0)
        var rise := smoothstep(0.015,0.76,t)
        var p := original+drift*(t*t*0.54+t*0.46)
        var depth := v.z*(0.34+0.36*rise)
        var clearance := (lift*rise+0.19*t-0.032+depth
            + (uv.y-0.51)*rise*0.26)
        var pt := bed.at(p,clearance)
        cast.point(pt,uv,Vector2(t,rise),Color.WHITE)
        var rank := 0.36*pt.z-absf(t-0.65)-absf(uv.y-0.43)*0.45
        if rank>score:
            score = rank
            pin = [pt,bed.normal(p)]
    # OBJ was projected with (u,v) = (y,x). Undo that exchange unless
    # the material frame itself has negative parity.
    var ids := record.scan.faces
    var flip := record.frame.determinant()>0.0
    for i in range(0,ids.size(),3):
        cast.triangles.append(ids[i])
        cast.triangles.append(ids[i+(2 if flip else 1)])
        cast.triangles.append(ids[i+(1 if flip else 2)])
