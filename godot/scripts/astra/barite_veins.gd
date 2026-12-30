## Two fissures fed from one mineralising pocket. This is a growth
## simulation in cleavage coordinates, independent of the camera.
extends RefCounted

const W := 320
const H := 512
const CENTER := Vector2(160,218)
var rng: RandomNumberGenerator
var pixels := PackedByteArray()
var offset := 0
var count := 0


# R is the depth of precipitate, G the travel time of the solution,
# B the grain of the deposit, A its diffuse alteration halo.
func _deposit(point: Vector2, width: float, age: float, grain: float) -> void:
    var radius := ceili(width+2.6)
    var arrival := clampi(roundi(age*0.78),0,255)
    var x := roundi(point.x)
    var y := roundi(point.y)
    for j in range(y-radius,y+radius+1):
        for i in range(x-radius,x+radius+1):
            var d := Vector2(i,j).distance_to(point)-width
            if d>2.55: continue
            var k := ((j*2+offset)*W+i)*4
            var height := roundi(255.0*smoothstep(-0.74,0.65,-d))
            if height>pixels[k]:
                pixels[k] = height
                # Weighted ages survive the sampler's mip filter at the
                # narrow tips. Divide by the filtered coverage in the ray.
                pixels[k+1] = roundi(arrival*height/255.0)
                pixels[k+2] = roundi(grain*height)
            pixels[k+3] = maxi(pixels[k+3],roundi(255.0*smoothstep(-2.55,0.23,-d)))


# Competing arms take different paths. Branching is episodic, and
# broad growth fronts end in small isolated pockets of metal salt.
func _advance(start: Vector2, angle: float, reach: float, radius: float, age: float, rank: int) -> void:
    var at := start
    var bearing := angle
    var drift := rng.randf_range(-0.004,0.004)
    var next := rng.randf_range(3.0,12.0)
    var step := 0.0
    var grain := rng.randf()
    while step<reach and count<6000:
        var frac := step/reach
        if rng.randf()<0.16:
            bearing += rng.randf_range(-0.37,0.37)
            grain = rng.randf()
        bearing += (angle-bearing)*0.085+drift
        var spur := bearing+rng.randf_range(-0.51,0.51)
        at += Vector2.from_angle(spur)*1.28
        if ((at-Vector2(160,256))/Vector2(146,239)).length_squared()>1.0: break
        var width := radius*(1.0-frac*0.75)*rng.randf_range(0.55,1.31)
        _deposit(at,maxf(0.35,width),age+step,grain)
        count += 1
        if step>=next:
            var side := 1.0 if rng.randf()<0.5 else -1.0
            next = step+rng.randf_range(5.4,21.0)
            var direction := bearing+side*rng.randf_range(0.57,1.64)
            if rank>0 and frac<0.92:
                var length := reach*rng.randf_range(0.17,0.61)*(1.08-0.60*frac)
                _advance(at,direction,length,maxf(radius*0.62,0.69),age+step,rank-1)
            else:
                var speck := at+Vector2.from_angle(direction)*rng.randf_range(1.0,4.0)
                _deposit(speck,rng.randf_range(0.43,1.55),age+step,rng.randf())
        step += 1.28


func culture(random: RandomNumberGenerator) -> ImageTexture:
    rng = random
    pixels.resize(W*2*H*4)
    for layer in 2:
        offset = layer
        count = 0
        var arms := rng.randi_range(5,7) if layer==0 else rng.randi_range(3,5)
        var lean := rng.randf_range(-0.54,0.54)
        for j in arms:
            var angle := PI*0.5+lean+TAU*(j+rng.randf_range(-0.24,0.24))/arms
            var reach := rng.randf_range(128.0,222.0)*(1.0+sin(angle)*0.27)
            var width := rng.randf_range(2.1,4.1)
            if layer==1:
                reach *= 0.79
                width *= 0.67
            _advance(CENTER,angle,reach,width,0.0,3)
    var field := Image.create_from_data(2*W,H,false,Image.FORMAT_RGBA8,pixels)
    field.generate_mipmaps()
    return ImageTexture.create_from_image(field)
