## Secondary checks, ring shakes and healed seams in fibre space.
## Rasterise line work only. The dormant pixels never visit a script loop.
extends RefCounted

const N := 672
const STEP := N*0.466
var rng := RandomNumberGenerator.new()
var bytes := PackedByteArray()

func _stroke(a: Vector2, b: Vector2, width: float, channel: int, force: float) -> void:
    var start := a*STEP+Vector2.ONE*(N*0.5)
    var stop := b*STEP+Vector2.ONE*(N*0.5)
    var extent := stop-start
    var steps := maxi(1,ceili(maxf(absf(extent.x),absf(extent.y))))
    var span := width+0.74
    var scale := 1.0/(span*span)
    for k in steps:
        var p := start+extent*(float(k)/steps)
        var x0 := maxi(0,ceili(p.x-span))
        var x1 := mini(N-1,floori(p.x+span))
        for y in range(maxi(0,ceili(p.y-span)),mini(N,1+floori(p.y+span))):
            var dy := p.y-y
            var row := y*N
            for x in range(x0,x1+1):
                var dx := p.x-x
                var weight := 1.0-(dx*dx+dy*dy)*scale
                if weight>0:
                    var index := (row+x)*2+channel
                    bytes[index] = maxi(bytes[index],roundi(force*weight))

func _break(a: Vector2, b: Vector2, width: float, channel: int, strength: float, variation: float) -> void:
    if a.distance_squared_to(b)<0.00027:
        _stroke(a,b,width,channel,strength)
        return
    var mid := a.lerp(b,rng.randf_range(0.39,0.61))
    mid += (b-a).orthogonal()*rng.randf_range(-variation,variation)
    _break(a,mid,width*rng.randf_range(0.81,1.07),channel,strength,variation)
    _break(mid,b,width*rng.randf_range(0.88,1.12),channel,strength,variation)

func _branch(a: Vector2, b: Vector2, width: float, channel: int) -> void:
    var p := a
    var dir := b-a
    var force := rng.randf_range(134.0,251.0)
    var scatter := rng.randf_range(0.046,0.179)
    var curve := rng.randf_range(-0.14,0.14)
    for k in range(1,8):
        var t := k/7.0
        var next := a.lerp(b,t)+dir.orthogonal()*(sin(t*PI)*curve+rng.randf_range(-0.018,0.018))
        var w := width*(0.39+0.62*sin(t*2.7))
        _break(p,next,w,channel,force,scatter)
        if k<7 and rng.randf()<0.37:
            var turn := rng.randf_range(0.33,1.17)*(-1 if rng.randf()<0.5 else 1)
            var end := next+dir.rotated(turn)*rng.randf_range(0.15,0.43)
            _break(next,end,w*0.42,channel,force*0.76,scatter*1.14)
        p = next

func field(sd: int, centre: Vector2, weather: float) -> ImageTexture:
    rng.seed = sd
    bytes.resize(N*N*2)
    var count := rng.randi_range(4,8)+roundi(5.0*weather)
    var start := rng.randf()*TAU
    for i in count:
        var angle := start+(i+rng.randf_range(-0.43,0.43))*TAU/count
        var d := Vector2.from_angle(angle)
        var reach := rng.randf_range(0.32,0.88)
        var tip := centre.lerp(d,reach)
        _branch(tip,d*1.056,rng.randf_range(0.39,1.29),0)
        if rng.randf()<0.32:
            # A shake separates part of a year's wood along the fibres.
            var arc := rng.randf_range(-1.28,1.28)
            for k in range(1,9):
                var p := centre.lerp(d.rotated(arc*k/8.0),reach)
                _break(tip,p,rng.randf_range(0.21,0.72),0,146.0,0.096)
                tip = p
    # Groundwater entered the older splits before the final replacement.
    for i in rng.randi_range(1,3):
        var d := Vector2.from_angle(rng.randf()*TAU)
        var origin := d.orthogonal()*rng.randf_range(-0.74,0.74)
        _branch(origin-d*rng.randf_range(0.12,0.98),origin+d*1.08,rng.randf_range(0.67,1.94),1)
    var image := Image.create_from_data(N,N,false,Image.FORMAT_RG8,bytes)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)
