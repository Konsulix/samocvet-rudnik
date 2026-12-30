## Two generations of manganese dendrites nucleating along a bedding
## plane. Each channel records only the density above the seam. Distortion,
## slope, depth and mineral colours are evaluated by the timber shader.
extends RefCounted

const W := 864
const H := 320
var rng := RandomNumberGenerator.new()
var values := PackedByteArray()

func _deposit(a: Vector2, b: Vector2, radius: float, density: int, band: int) -> void:
    var steps := maxi(1,ceili(a.distance_to(b)))
    var extent := radius+0.61
    var m := 1.0/(extent*extent)
    for k in steps:
        var p := a.lerp(b,float(k)/steps)
        for y in range(maxi(0,ceili(p.y-extent)),mini(H,1+floori(p.y+extent))):
            var dy := p.y-y
            var row := y*W
            for x in range(maxi(0,ceili(p.x-extent)),mini(W,1+floori(p.x+extent))):
                var d := (dy*dy+(x-p.x)*(x-p.x))*m
                var at := 2*(row+x)+band
                if d<1.0:
                    values[at] = maxi(values[at],roundi(density*minf(1.0,1.52-1.51*d)))

func _plume(x: float, length: float, band: int) -> void:
    var tilt := rng.randf_range(-0.15,0.14)
    var splay := rng.randf_range(0.094,0.236)
    var thickness := rng.randf_range(0.009,0.023)
    var nodes := clampi(roundi(length/4.7),6,33)
    # Carry every stem into the seam, including the subpixel footholds
    # of the remote, smaller generation.
    var here := Vector2(x,0.0)
    var density := rng.randi_range(202,255)
    for step in range(1,nodes+1):
        var f := float(step)/nodes
        var root := Vector2(x+tilt*f*length+rng.randf_range(-1.0,1.0),0.63+f*length)
        var thick := 0.41+length*thickness*(1.0-f)
        _deposit(here,root,thick,density,band)
        if f>0.11 and step<nodes:
            for side in [-1,1]:
                if rng.randf()<0.13:
                    continue
                var extent := length*splay*pow(1.0-f,0.81)*rng.randf_range(0.51,1.26)
                var end := root + Vector2(side*extent,extent*rng.randf_range(-0.58,0.29))
                var elbow := root.lerp(end,0.55)+Vector2(0,-rng.randf_range(0.0,2.3))
                _deposit(root,elbow,thick*0.92,density,band)
                _deposit(elbow,end,thick*0.76,density,band)
                if extent>3.0:
                    for m in clampi(roundi(extent*0.45),2,8):
                        var at := (m+rng.randf())/maxf(2.0,minf(8.0,extent*0.45))
                        var bud := root.lerp(end,at)
                        var point := bud+Vector2(side*rng.randf_range(0.7,3.8),rng.randf_range(-2.2,0.47*extent))
                        _deposit(bud,point,0.2+thick*0.56,rng.randi_range(97,249),band)
        here = root

func field(sd: int, sun: float) -> ImageTexture:
    values.resize(W*H*2)
    rng.seed = sd
    # Unequal plumes emerge in clumps, leaving a gap over the low pass.
    var stand := (0.50-signf(sun)*rng.randf_range(0.15,0.235))*W
    for band in 2:
        var count := 106 if band==0 else 158
        for i in count:
            var x := W*rng.randf_range(0.085,0.915)
            var cluster := 0.63+0.29*cos(0.035*x+0.7*band)+0.13*cos(0.096*x)
            var span := absf((x-W*0.5)/W-sun/1.82)
            var high := 0.13+0.90*smoothstep(0.031,0.336,span)
            var height := rng.randf_range(17.0,101.0)*cluster*high+5.0
            if band==1:
                height *= 0.54
            _plume(x,height,band)
    for i in 4:
        var x := stand+float(i-1)*rng.randf_range(19.0,43.0)
        _plume(x,rng.randf_range(143.0,192.0) if i==1 else rng.randf_range(68.0,131.0),0)
    var image := Image.create_from_data(W,H,false,Image.FORMAT_RG8,values)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)
