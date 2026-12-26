## Afterbolt. A branching electrum whisker holds the shape of the
## discharge in the empty bore, even through the gaps in Stillfall.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
static var alloy_shader := load("res://shaders/astra/fulgurite_echo.gdshader") as Shader
var rng := RandomNumberGenerator.new()
var metal := Batch.new()
var rock: Bed
var pin := Vector3.ZERO
var tint := Vector3.ZERO
var path := PackedVector4Array()

func xyz(p: Vector4) -> Vector3:
    return Vector3(p.x,p.y,p.z)

func wirepoint(p: Vector3, r: float) -> Vector4:
    return Vector4(p.x,p.y,p.z,r)

func _init(sd: int, strike: Stroke, shell: Shell, bed: Bed) -> void:
    rng.seed = sd ^ 0x644d31
    rock = bed
    tint = Vector3(1.0,0.55,0.147) if strike.hue!=1 else Vector3(0.81,0.895,1.0)
    var broken := strike.form==Stroke.Form.STILL
    var body := shell.routes[0].duplicate()
    if broken:
        body.append_array(shell.routes[1])
        body.append_array(shell.routes[2])
    path = discharge(body,1.0,true)
    pin = xyz(path[maxi(2,roundi(path.size()*0.43))])
    var start := 3 if broken else 1
    for j in range(start,shell.routes.size()):
        var bolt := strike.bolts[j]
        if bolt.size<0.09 or bolt.cleft.z<=0.0: continue
        if j>start and rng.randf()>0.51: continue
        var lateral := shell.routes[j].duplicate()
        if not bolt.mouth: lateral[0] = bolt.knots[0]
        if j==1 and strike.form==Stroke.Form.RETURN: lateral[-1] = bolt.knots[-1]
        discharge(lateral,0.69,bolt.mouth)
    if rock and rock.broad:
        for i in metal.positions.size():
            var p := metal.positions[i]
            metal.positions[i].z += rock.height(p.x,-p.y)
        for i in path.size():
            path[i].z += rock.height(path[i].x,-path[i].y)
        pin.z += rock.height(pin.x,-pin.y)
    strike.pins["fulgurite_echo"] = [[pin,Vector3.BACK]]

func discharge(knots: PackedVector4Array, scale: float, crown: bool) -> PackedVector4Array:
    var points := PackedVector4Array()
    var width := rng.randf_range(0.018,0.024)*scale
    for i in knots.size():
        var node := knots[i]
        var r := node.w
        var target := xyz(node)
        var thickness := minf(width,r*0.153)
        var dir := (xyz(knots[mini(i+1,knots.size()-1)])-xyz(knots[maxi(i-1,0)])).normalized()
        var side := dir.cross(Vector3.BACK).normalized()
        var n := side.cross(dir)
        if i==0 and crown:
            target += side*(r*0.47)+n*(r*0.11)
            thickness *= 0.39
        else:
            target += r*(side*rng.randf_range(-0.25,0.25)+n*rng.randf_range(-0.11,0.15))
        if i>0:
            var before := points[-1]
            var delta := target-xyz(before)
            var across := delta.cross(Vector3.BACK).normalized()
            var drift := minf(0.28*delta.length(),0.53*(r+knots[i-1].w)*0.5)
            var sign_p := 1.0 if rng.randf()<0.5 else -1.0
            var middle := xyz(before)+delta*rng.randf_range(0.36,0.59)+sign_p*across*drift
            middle.z += rng.randf_range(-0.61,0.61)*drift
            points.append(wirepoint(middle,lerpf(before.w,thickness,0.61)*1.12))
            if r>0.065 and rng.randf()<0.91:
                var branch := -sign_p*across*minf(0.21,1.09*r)+0.23*delta
                branch.z += rng.randf_range(-0.39,0.41)*r
                sprout(middle,branch,thickness*0.6)
        var size := thickness*rng.randf_range(0.72,1.18)
        if i==knots.size()-1: size *= 0.41
        points.append(wirepoint(target,size))
    if crown:
        var opening := xyz(knots[0])
        var axis := (xyz(knots[1])-opening).normalized()
        var span := axis.cross(Vector3.BACK).normalized()
        var front := span.cross(axis)
        var radius := knots[0].w
        var p := opening+axis*radius*0.11-span*radius*0.20
        var middle := points[1]
        var crest := PackedVector4Array([middle,wirepoint(p,0.013*scale),
                wirepoint(p-span*0.23*radius+front*radius*0.15,0.008*scale),
                wirepoint(opening-span*radius*0.64+front*radius*0.064,0.002)])
        whisker(crest)
        sprout(p,(front*0.61+span*0.09)*radius,0.008*scale)
    whisker(points)
    return points

func sprout(a: Vector3, delta: Vector3, r: float) -> void:
    var p := delta.cross(Vector3.BACK)
    var tip := a+delta
    var knee := a+delta*0.57+p*rng.randf_range(-0.38,0.38)
    var end := a+delta*0.75-p*0.095
    whisker(PackedVector4Array([wirepoint(a,r),wirepoint(knee,r*0.72),
            wirepoint(end,r*0.46),wirepoint(tip,r*0.12)]))
    if r>0.007:
        var second := knee+delta*0.12+p*rng.randf_range(0.38,0.66)
        whisker(PackedVector4Array([wirepoint(knee,r*0.45),wirepoint(second,r*0.086)]))

# Twisted, uneven facets carry the reflections, including on the thin
# offshoots. The shock has left one side of each filament slightly flat.
func whisker(line: PackedVector4Array) -> void:
    const FACES := 7
    var previous := PackedVector3Array()
    var front := Vector3.BACK
    for i in line.size():
        var a := xyz(line[maxi(0,i-1)])
        var b := xyz(line[mini(i+1,line.size()-1)])
        var c := xyz(line[i])
        var axis := (b-a).normalized()
        front = front.slide(axis).normalized()
        var side := axis.cross(front)
        var ring := PackedVector3Array()
        var spin := rng.randf_range(-0.33,0.33)
        for k in FACES:
            var angle := TAU*float(k)/FACES+spin
            var spoke := side*cos(angle)+front*sin(angle)*0.72
            ring.append(c+spoke*line[i].w*rng.randf_range(0.84,1.15))
        if i>0:
            for k in FACES:
                var n := ring[k]+ring[k-1]-2.0*c
                var color := Color(rng.randf_range(0.61,1.0),0,0,1)
                metal.triangle(previous[k-1],previous[k],ring[k],n,color)
                metal.triangle(previous[k-1],ring[k],ring[k-1],n,color)
        if i==0 or i==line.size()-1:
            for k in FACES:
                metal.triangle(c,ring[k-1],ring[k],axis if i else -axis,Color.WHITE)
        previous = ring

func finish(root: Node3D, glass: ShaderMaterial) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = alloy_shader
    mat.set_shader_parameter("tint",tint)
    metal.finish(root,"Afterbolt",mat,"fulgurite_echo")
    var points := PackedVector4Array()
    var count := mini(17,path.size())
    for i in count:
        points.append(path[roundi(float(i)*(path.size()-1)/(count-1))])
    points.resize(17)
    glass.set_shader_parameter("wire",points)
    glass.set_shader_parameter("wire_count",count)
    glass.set_shader_parameter("metal",tint)
