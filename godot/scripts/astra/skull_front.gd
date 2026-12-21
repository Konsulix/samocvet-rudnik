## Arrival of a mineral through the scan. One distance field for all pieces,
## including the open jaw. Changing the share advances the same front.
extends RefCounted

const Growth := preload("res://scripts/astra/skull_growth.gd")
const Scan := preload("res://scripts/astra/skull_scan.gd")
const SCALE := 512.0
const BINS := 2048

static func spread(growth: Growth, light: Dictionary, share: float) -> Dictionary:
    var noise := FastNoiseLite.new()
    noise.seed = growth.seed_v ^ 0x7cc82
    noise.frequency = 2.85
    noise.fractal_octaves = 3
    var eye: Array = growth.lm.get("eye_front",Scan.FRILL_EYE if growth.g.beast=="triceratops" else [0.18,0.066,0.50])
    var socket := Vector3(growth.hand*eye[0],eye[1],eye[2])
    var temple := growth.crown+Vector3(growth.hand*growth.width,-0.23,-0.10)
    var origin := growth.basis.transposed()*growth.fault
    match growth.g.skin:
        "opal","nacre","glass": origin = socket
        "geode": origin = temple
        "kintsugi": origin = temple.lerp(socket,0.42)
        # Foil is thin. Start on the exposed cheek rather than under the crown.
        "gilt": origin = socket+Vector3(growth.hand*0.065,0.012,0.113)
        "agate","silver": origin = socket.lerp(temple,0.54)
        "gold": origin = socket.lerp(growth.crown,0.48)
    var hist := PackedFloat64Array()
    hist.resize(BINS)
    var total := 0.0
    var fields := {}
    for key: String in growth.parts:
        var part: Scan = growth.parts[key]
        var uv := PackedVector2Array()
        var detail: PackedByteArray = light[key]
        var bed: PackedFloat32Array = growth.crust[key]
        for i in part.verts.size():
            var p := part.verts[i]
            var d := p.distance_to(origin)+0.20*noise.get_noise_3dv(p)
            # Recesses fill first. Capillaries also run ahead along broken beds.
            d += 0.11*(detail[i*2+1]/255.0-0.5)-0.115*bed[i]
            uv.append(Vector2(d,0))
        fields[key] = uv
        # Three equal-weight samples per face. Counting vertices would give
        # dense dental detail much more influence than the broad vault.
        var f := part.faces
        var v := part.verts
        for i in range(0,f.size(),3):
            var a := f[i]
            var b := f[i+1]
            var c := f[i+2]
            var area := (v[b]-v[a]).cross(v[c]-v[a]).length()
            var mid := (uv[a].x+uv[b].x+uv[c].x)/3.0
            hist[clampi(int((mid+uv[a].x+1.0)*0.5*SCALE),0,BINS-1)] += area
            hist[clampi(int((mid+uv[b].x+1.0)*0.5*SCALE),0,BINS-1)] += area
            hist[clampi(int((mid+uv[c].x+1.0)*0.5*SCALE),0,BINS-1)] += area
            total += area*3.0
    var left := total*share
    var threshold := 0.0
    for i in BINS:
        if left<=hist[i]:
            threshold = (i+left/maxf(hist[i],1e-10))/SCALE-0.5
            break
        left -= hist[i]
    for uv: PackedVector2Array in fields.values():
        for i in uv.size():
            uv[i].x = threshold-uv[i].x
    return fields
