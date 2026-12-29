## An opalised lightning strike. The leader and its small stepped forks
## run along four different, oblique fractures, meeting at three actual
## points on the same trunk. Only coverage goes into the texture.
extends RefCounted

const WIDTH := 896
const HEIGHT := 1024
const SCALE := HEIGHT/2.54
const ORIGIN := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var paths := PackedByteArray()
var fronts := PackedVector4Array()
var main := PackedVector2Array()

func _init(sd: int, side: float) -> void:
    rng.seed=sd ^ 0x01483d67
    paths.resize(WIDTH*HEIGHT*4)
    var head := rng.randf_range(-0.383,-0.096)
    var trunk := rng.randf_range(-0.142,0.193)
    var tip := rng.randf_range(0.122,0.347)
    main.append(Vector2(side*head,1.147))
    main.append(Vector2(side*(head+0.157),rng.randf_range(0.728,0.943)))
    main.append(Vector2(side*(trunk-0.158),rng.randf_range(0.511,0.677)))
    main.append(Vector2(side*(trunk+0.116),rng.randf_range(0.257,0.436)))
    main.append(Vector2(side*(trunk-0.09),rng.randf_range(0.089,0.218)))
    main.append(Vector2(side*rng.randf_range(0.014,0.267),rng.randf_range(-0.235,-0.079)))
    main.append(Vector2(side*rng.randf_range(-0.148,0.073),rng.randf_range(-0.412,-0.267)))
    main.append(Vector2(side*tip,rng.randf_range(-0.632,-0.53)))
    main.append(Vector2(side*(tip-0.12),rng.randf_range(-0.829,-0.674)))
    main.append(Vector2(side*tip,-1.152))
    fronts.append(Vector4(rng.randf_range(-0.243,0.24),rng.randf_range(-0.152,0.149),rng.randf_range(-0.046,0.085),0.0))
    fracture()

func on_fault(q: Vector2, j: int) -> Vector3:
    var g := fronts[j]
    return Vector3(q.x,q.y,g.z+q.x*g.x+q.y*g.y)

# Store coverage only. No colour, lighting or camera projection is baked.
func trace(a: Vector2, b: Vector2, r: float, j: int) -> void:
    var dir := b-a
    var steps := maxi(1,ceili(dir.length()*SCALE))
    var pixel := (a-ORIGIN)*SCALE+0.5*Vector2(WIDTH,HEIGHT)
    var stride := dir*SCALE/steps
    var spread := r*SCALE+0.603
    var strength := lerpf(69.0,226.0,smoothstep(0.0,0.94,r*SCALE))
    for i in steps+1:
        var left := maxi(0,ceili(pixel.x-spread))
        var right := mini(WIDTH-1,floori(pixel.x+spread))
        var low := maxi(0,ceili(pixel.y-spread))
        var high := mini(HEIGHT-1,floori(pixel.y+spread))
        for y in range(low,high+1):
            var slot := (y*WIDTH+left)*4+j
            var vertical := (y-pixel.y)*(y-pixel.y)
            for x in range(left,right+1):
                var d := sqrt((x-pixel.x)*(x-pixel.x)+vertical)
                var value := clampi(roundi((spread-d)*strength),0,255)
                paths[slot]=maxi(paths[slot],value)
                slot+=4
        pixel+=stride

func broken(a: Vector2, b: Vector2, jag: float, steps: int, out: PackedVector2Array) -> void:
    if steps==0:
        out.append(b)
        return
    var split := a.lerp(b,rng.randf_range(0.32,0.68))
    split+=(b-a).orthogonal()*rng.randf_range(-jag,jag)
    broken(a,split,jag*0.89,steps-1,out)
    broken(split,b,jag*0.89,steps-1,out)

func twig(start: Vector2, arm: Vector2, j: int, r: float, levels: int) -> void:
    var line := PackedVector2Array([start])
    broken(start,start+arm,0.387,levels+3,line)
    for k in range(1,line.size()):
        var t := float(k)/line.size()
        trace(line[k-1],line[k],r*(1.0-0.84*t),j)
    if levels>0:
        var s := 1.0 if rng.randf()<0.5 else -1.0
        for k in (3 if levels>1 else 2):
            var off := rng.randi_range(1,line.size()-2)
            var length := rng.randf_range(0.217,0.611)
            var direction := arm.rotated(s*rng.randf_range(0.29,1.12))
            twig(line[off],direction*length,j,r*0.49,levels-1)
            s*=-1

func fracture() -> void:
    for j in range(1,4):
        var start := on_fault(main[j*2],0)
        var a := rng.randf_range(-0.61,0.611)
        var b := rng.randf_range(-0.49,0.47)
        fronts.append(Vector4(a,b,start.z-a*start.x-b*start.y,0.0))
    for j in range(1,main.size()):
        var line := PackedVector2Array([main[j-1]])
        broken(main[j-1],main[j],0.321,6,line)
        for k in range(1,line.size()):
            var width := 0.0058+0.0021*sin(9.7*line[k].y)+rng.randf_range(-0.00171,0.00218)
            trace(line[k-1],line[k],width,0)
        if j==main.size()-1: break
        var index := floori(j/2.0) if j%2==0 and j<8 else 0
        for sign_x in [-1,1]:
            if index==0 and rng.randf()<0.46: continue
            var large := index>0
            var x := float(sign_x)*rng.randf_range(0.39,0.792)
            var y := rng.randf_range(-0.57,0.231)
            var spread := 1.0 if large else 0.59
            twig(main[j],Vector2(x,y)*spread,index,rng.randf_range(0.0027,0.0065)*spread,3 if large else 2)

func expose(mat: ShaderMaterial) -> void:
    var data := Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8,paths)
    data.generate_mipmaps()
    mat.set_shader_parameter("channels",ImageTexture.create_from_image(data))
    mat.set_shader_parameter("faults",fronts)
    mat.set_shader_parameter("chart_origin",ORIGIN)
    mat.set_shader_parameter("chart_size",Vector2(WIDTH,HEIGHT)/SCALE)
