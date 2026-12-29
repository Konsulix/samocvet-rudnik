## Ice grows along three families of sixty-degree steps. This is a field of
## prism thicknesses on three separate cleavage planes, in trunk units.
## The fourth channel contains seeds of gas caught in the frozen sap.
extends RefCounted

const N := 1024
const SCALE := N/1.82
const MID := Vector2.ONE*(N*0.5)
const SIXTH := TAU/6.0

var rng := RandomNumberGenerator.new()
var values := PackedByteArray()
var centre: Vector2
var azimuth: float

# Rasterise narrow tilted ridges with a tent cross section. Walk only
# across the short span of each facet, even for the longest needles.
func _facet(a: Vector2, b: Vector2, width: float, taper: float, strength: float, layer: int) -> void:
    var start := a*SCALE+MID
    var delta := (b-a)*SCALE
    var flip := absf(delta.y)>absf(delta.x)
    if flip:
        start = Vector2(start.y,start.x)
        delta = Vector2(delta.y,delta.x)
    if absf(delta.x)<0.31:
        return
    var radius := width*SCALE*delta.length()/absf(delta.x)
    var stop := start.x+delta.x
    var lo := maxi(0,ceili(minf(start.x,stop)-0.52))
    var hi := mini(N-1,floori(maxf(start.x,stop)+0.52))
    for x in range(lo,hi+1):
        var t := clampf((x-start.x)/delta.x,0.0,1.0)
        var r := radius*lerpf(1.0,taper,t)
        var y0 := start.y+t*delta.y
        var fade := strength*minf(1.0,1.38*r)
        for y in range(maxi(0,ceili(y0-r-0.64)),mini(N,1+floori(y0+r+0.64))):
            var index := (x*N+y if flip else y*N+x)*4+layer
            var roof := 1.0-absf(y-y0)/(r+0.65)
            values[index] = maxi(values[index],roundi(fade*roof*(1.60-0.60*roof)))

func _bubble(p: Vector2, radius: float, opacity: float) -> void:
    var xy := p*SCALE+MID
    var r := radius*SCALE+0.54
    var k := 1.0/(r*r)
    for y in range(maxi(0,ceili(xy.y-r)),mini(N,1+floori(xy.y+r))):
        for x in range(maxi(0,ceili(xy.x-r)),mini(N,1+floori(xy.x+r))):
            var d2 := xy.distance_squared_to(Vector2(x,y))*k
            if d2<1.0:
                var index := (y*N+x)*4+3
                values[index] = maxi(values[index],roundi(opacity*(1.0-d2)))

func _twig(start: Vector2, dir: Vector2, length: float, radius: float, layer: int, depth: int) -> void:
    var a := start+dir*length*0.68
    var b := start+dir*length
    var force := rng.randf_range(173.0,254.0)
    _facet(start-dir*radius*0.43,a,radius,0.76,force,layer)
    _facet(a,b,radius*0.76,0.05,force,layer)
    if depth<1 or length<0.022:
        return
    var count := clampi(roundi(length*53.0),2,8)
    for i in count:
        var t := (i+rng.randf_range(0.65,1.15))/(count+0.42)
        var root := start.lerp(b,t)
        for side in [-1,1]:
            if rng.randf()<0.26:
                continue
            var span := (1.0-t)*length*rng.randf_range(0.21,0.54)
            var aim := dir.rotated(side*SIXTH+rng.randf_range(-0.038,0.038))
            _twig(root,aim,span,radius*rng.randf_range(0.24,0.54),layer,depth-1)

func _crystal(at: Vector2, size: float, angle: float, layer: int) -> void:
    # Each arm remembers the same changes of temperature, but only
    # available space and local impurities decide which buds survive.
    var major := layer==0
    var count := rng.randi_range(10,15) if major else 7
    var length_at := PackedFloat32Array()
    for i in count:
        var t := (i+1.0)/(count+1.0)
        var limit := minf(1.03*t,(1.0-t)*0.84)
        length_at.append(limit*rng.randf_range(0.26,1.0))
    var habit := rng.randf_range(0.033,0.050)
    for j in 6:
        var dir := Vector2.from_angle(angle+SIXTH*j+rng.randf_range(-0.028,0.028))
        var length := size*rng.randf_range(0.81,1.12)
        # The ice nucleates against one side of the pith. A warm band
        # stunts the backward-facing tips, long fans cross the centre.
        if major:
            length *= clampf(0.85-0.65*at.normalized().dot(dir),0.27,1.24)
        else:
            length *= rng.randf_range(0.21,1.08)
        var thick := (size*0.41+length*0.59)*habit
        var elbow := at+dir*length*rng.randf_range(0.68,0.83)
        var end := at+dir*length
        _facet(at,elbow,thick,0.52,248.0,layer)
        _facet(elbow,end,thick*0.54,0.055,237.0,layer)
        for i in count:
            var t := (i+rng.randf_range(0.82,1.18))/(count+1.0)
            var bud := at.lerp(end,t)
            var base := length_at[i]*length
            for sign_a in [-1,1]:
                if rng.randf()<0.09:
                    continue
                var branch := dir.rotated(sign_a*SIXTH+rng.randf_range(-0.051,0.051))
                var long := base*rng.randf_range(0.71,1.48)
                var radius := thick*rng.randf_range(0.24,0.54)*(1.08-0.29*t)
                _twig(bud,branch,long,radius,layer,2 if major else 0)

func field(sd: int) -> ImageTexture:
    rng.seed = sd
    values.resize(N*N*4)
    centre = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.093,0.247)
    azimuth = rng.randf()*TAU
    _crystal(centre,rng.randf_range(0.49,0.60),azimuth,0)
    # Smaller colonies on the cold wall and in front of the large crystal.
    for i in 21:
        var a := (i+rng.randf())*TAU/21
        var p := Vector2.from_angle(a)*rng.randf_range(0.53,0.68)
        var forward := Vector2.from_angle(a+PI+rng.randf_range(-0.81,0.81))
        var span := rng.randf_range(0.097,0.335)
        for j in 2:
            _twig(p,forward.rotated((j-0.5)*SIXTH),span*rng.randf_range(0.49,1.0),0.008,1,2)
    for i in rng.randi_range(1,3):
        var a := azimuth+0.48+(2*i)*SIXTH
        var p := Vector2.from_angle(a)*rng.randf_range(0.32,0.53)
        _crystal(p,rng.randf_range(0.124,0.224),a+0.27,2)
    for i in 31:
        var p := Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.12,0.61)
        var dir := p.orthogonal().normalized()
        for j in rng.randi_range(4,22):
            p += dir*rng.randf_range(0.003,0.012)+Vector2.from_angle(rng.randf()*TAU)*0.009
            var radius := rng.randf_range(0.001,0.0054)
            _bubble(p,radius,rng.randf_range(95.0,235.0))
    var data := Image.create_from_data(N,N,false,Image.FORMAT_RGBA8,values)
    data.generate_mipmaps()
    return ImageTexture.create_from_image(data)
