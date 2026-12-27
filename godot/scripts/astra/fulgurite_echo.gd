## Afterbolt. A branching electrum whisker holds the shape of the
## discharge in the empty bore, even through the gaps in Stillfall.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")
const Shell := preload("res://scripts/astra/fulgurite_shell.gd")
const Bed := preload("res://scripts/astra/fulgurite_bed.gd")
const Batch := preload("res://scripts/astra/batch.gd")
const Fields := preload("res://assets/astra/fulgurite_flow.png")
static var alloy_shader := load("res://shaders/astra/fulgurite_echo.gdshader") as Shader
var rng := RandomNumberGenerator.new()
var metal := Batch.new()
var rock: Bed
var tint := Vector3.ZERO
var path := PackedVector4Array()

func xyz(p: Vector4) -> Vector3:
    return Vector3(p.x,p.y,p.z)

func wirepoint(p: Vector3, r: float) -> Vector4:
    return Vector4(p.x,p.y,p.z,r)

func _init(sd: int, strike: Stroke, shell: Shell, bed: Bed) -> void:
    rng.seed = sd ^ 0x644d31
    rock = bed
    tint = Vector3(1.0,0.53,0.127) if strike.hue!=1 else Vector3(0.75,0.87,1.0)
    var broken := strike.form==Stroke.Form.STILL
    var body := shell.routes[0].duplicate()
    if broken:
        body.append_array(shell.routes[1])
        body.append_array(shell.routes[2])
    elif strike.form==Stroke.Form.NEGATIVE:
        var cut := strike.voids[0]
        for i in range(1,cut.size()-1): body.append(cut[i])
        body.append_array(shell.routes[1])
    path = discharge(body,1.0,true)
    var start := 3 if broken else 1
    if strike.form==Stroke.Form.NEGATIVE: start = 2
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
    var view := Vector3(0,0.19,1.0).normalized()
    if rock and rock.broad: view = rock.frame.transposed()*view
    # The filament often passes through the very fork labelled by the
    # composition. Move along the exposed strand until both pins read.
    var pin := Vector3.ZERO
    var best := -INF
    for i in range(2,path.size()-2):
        var t := float(i)/(path.size()-1)
        if t<0.24 or t>0.72: continue
        var here := xyz(path[i])
        var clearance := 0.39
        for key: String in strike.pins:
            if key=="fulgurite_echo": continue
            var delta: Vector3 = here-strike.pins[key][0][0]
            clearance = minf(clearance,delta.slide(view).length())
        var score := clearance-0.42*absf(t-0.43)+path[i].w
        if score>best:
            best = score
            pin = here
    strike.pins["fulgurite_echo"] = Shell.anchor(metal.positions,metal.normals,pin,view,0,metal.positions.size())

func discharge(knots: PackedVector4Array, scale: float, crown: bool) -> PackedVector4Array:
    var points := PackedVector4Array()
    var width := rng.randf_range(0.015,0.022)*scale
    for i in knots.size():
        var node := knots[i]
        var r := node.w
        var target := xyz(node)
        var thickness := minf(width,r*0.153)
        var dir := (xyz(knots[mini(i+1,knots.size()-1)])-xyz(knots[maxi(i-1,0)])).normalized()
        var side := dir.cross(Vector3.BACK).normalized()
        var n := side.cross(dir)
        if i==0 and crown:
            target += side*(r*0.54)+n*(r*0.136)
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
        var second := knee+delta*0.12+p*rng.randf_range(0.29,0.56)
        whisker(PackedVector4Array([wirepoint(knee,r*0.45),wirepoint(second,r*0.18),
                wirepoint(second+delta*0.31,r*0.06)]))

# Twisted, uneven facets carry the reflections, including on the thin
# offshoots. The shock has left one side of each filament slightly flat.
func whisker(bones: PackedVector4Array) -> void:
    const FACES := 7
    var line := PackedVector4Array([bones[0]])
    for i in range(1,bones.size()):
        var a := bones[i-1]
        var b := bones[i]
        var dir := xyz(b-a)
        var span := dir.cross(Vector3.BACK).normalized()
        var depth := span.cross(dir).normalized()
        var len_v := dir.length()
        var cuts := clampi(roundi(len_v/0.049),2,8)
        var amp := minf(0.024,len_v*0.14)
        var knot := rng.randi_range(1,cuts-1)
        for k in range(1,cuts):
            var point := a.lerp(b,float(k)/cuts)
            var shift := rng.randf_range(-1.0,1.0)*amp
            var skew := rng.randf_range(-0.54,0.54)*amp
            var thickness := rng.randf_range(0.51,1.15)*point.w
            if k==knot: thickness *= 1.24
            line.append(wirepoint(xyz(point)+span*shift+depth*skew,thickness))
        line.append(b)
        if a.w>0.009 and len_v>0.13 and rng.randf()<0.45:
            var tap := line[-cuts]
            var needle := xyz(tap)+dir*0.34+span*rng.randf_range(-0.062,0.066)
            var tip := needle+dir*rng.randf_range(0.09,0.31)+depth*0.017
            whisker(PackedVector4Array([wirepoint(xyz(tap),0.005),wirepoint(needle,0.0035),
                    wirepoint(tip,0.00052)]))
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
        var spin := rng.randf_range(-0.21,0.21)+float(i)*0.18
        for k in FACES:
            var angle := TAU*float(k)/FACES+spin
            var spoke := side*cos(angle)+front*sin(angle)*0.72
            ring.append(c+spoke*line[i].w*rng.randf_range(0.84,1.15))
        if i>0:
            for k in FACES:
                var n := ring[k]+ring[k-1]-2.0*c
                var color := Color(rng.randf_range(0.59,1.0),rng.randf(),minf(line[i].w*51.0,1.0),1)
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
    mat.set_shader_parameter("fields",Fields)
    metal.finish(root,"Afterbolt",mat,"fulgurite_echo")
    var points := PackedVector4Array()
    var count := mini(17,path.size())
    for i in count:
        points.append(path[roundi(float(i)*(path.size()-1)/(count-1))])
    points.resize(17)
    glass.set_shader_parameter("wire",points)
    glass.set_shader_parameter("wire_count",count)
    glass.set_shader_parameter("metal",tint)
