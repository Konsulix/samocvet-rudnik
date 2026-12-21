## The Sky loom. Incompatible growth axes on separate tablets continue
## across the air as a single pleated weave. All the threads are solids,
## fixed at both ends. Only their reflections move as the stone turns.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Sites := preload("res://scripts/astra/azurite_sites.gd")
const SEGMENTS := 31

var rng := RandomNumberGenerator.new()
var mesh := Batch.new()
var goal: Vector3
var top := -INF
var span: float
var cloth: Array[PackedVector3Array] = []

func _init(sd: int, sites: Sites, end: int) -> void:
    rng.seed = sd ^ 0x210b37f
    for i in range(0,end,3): top=maxf(top,sites.body.positions[i].y)
    var side := -1.0 if rng.randf()<0.5 else 1.0
    var first := _hold(sites,end,side,0.86)
    var last := _hold(sites,end,-side,_f(0.24,0.47),first)
    if first.is_empty() or last.is_empty(): return
    var a: Vector3 = first[0]-first[1]*0.018
    var b: Vector3 = last[0]-last[1]*0.018
    var direction := (b-a).normalized()
    var perp := direction.cross(Vector3.BACK).normalized()*side
    var width := _f(0.073,0.147)
    var twist := _f(6.7,10.38)
    var sag := _f(-0.16,0.044)
    var skew := _f(-0.39,-0.23)
    span = clampf(a.distance_to(b),0.57,1.43)
    var forward := 0.19
    # Push the crest out in front of intervening blades.
    for i in range(1,8):
        var t := i/8.0
        var sample := a.lerp(b,t)+Vector3.UP*(skew*(t-0.5)-sag)*span*sin(t*PI)
        var v := Vector3.BACK*3.0
        var hit := sites.cover.intersect_segment((sample+v)*Sites.SCALE,sample*Sites.SCALE)
        if not hit.is_empty():
            forward=maxf(forward,(hit.position.z/Sites.SCALE-sample.z+0.096)/sin(t*PI))
    forward=minf(forward,0.82)
    var count := rng.randi_range(9,14)
    for i in count:
        var row := PackedVector3Array()
        var offset := 2.0*i/(count-1.0)-1.0
        var shift := _f(-0.24,0.27)
        var drift := _f(-0.036,0.035)
        var depth := _f(-0.036,0.039)
        var left := a.lerp(first[3] if offset<0.0 else first[4],absf(offset)*0.51)
        var right := b.lerp(last[4] if offset<0.0 else last[3],absf(offset)*0.67)
        for j in range(SEGMENTS+1):
            var t := float(j)/SEGMENTS
            var lift := sin(PI*t)
            var k := twist*t+offset*0.52+shift
            var draw := left.lerp(right,t)+Vector3.BACK*(forward+depth)*lift
            draw+=span*lift*Vector3.UP*(-sag+skew*(t-0.5)+drift)
            draw+=(perp*cos(k)+Vector3.BACK*sin(k))*offset*width*lift
            draw+=perp*0.009*sin(t*11.7+4.0*i)*lift
            row.append(draw)
        cloth.append(row)
        var r := _f(0.0027,0.0058) if i%4 else _f(0.0091,0.0155)
        _thread(row,r,i)
    goal=cloth[count/2][SEGMENTS/2]
    # Subordinate, short intergrowths follow the folds and end inside
    # neighbouring strands. No floating dust or points of light.
    for j in range(4,SEGMENTS-3):
        if rng.randf()>0.21: continue
        var cross := PackedVector3Array()
        for i in count: cross.append(cloth[i][j+int(i/6)])
        _thread(cross,_f(0.0016,0.0031),count+j)
    for i in 4:
        var row := cloth[rng.randi_range(0,count-1)]
        var mid := rng.randi_range(6,23)
        for j in rng.randi_range(3,8):
            var k := mid+rng.randi_range(-2,2)
            _flake(row[k],row[k+1]-row[k],_f(0.008,0.032),100+i)

func _f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func _hold(sites: Sites, end: int, side: float, fraction: float, other := []) -> Array:
    var best := -INF
    var choice := []
    for i in range(0,end,3):
        var n := sites.body.normals[i]
        if n.dot(Sites.VIEW)<0.14: continue
        var points := sites.body.positions
        var p := points[i]*0.48+(points[i+1]+points[i+2])*0.26
        var id := sites.body.coords[i].x
        var score := p.x*side-1.84*absf(p.y-top*fraction)+0.33*p.z+0.12*n.z
        if not other.is_empty():
            if id==other[2]: score-=1.5
            score+=minf(0.91,p.distance_to(other[0]))*0.7
        if score>best and sites.visible(p+n*0.0007):
            choice=[p,n,id,points[i+1],points[i+2]]
            best=score
    return choice

func _flake(center: Vector3, tangent: Vector3, r: float, id: int) -> void:
    var w := tangent.normalized()
    var u := w.cross(Vector3.UP if absf(w.y)<0.89 else Vector3.RIGHT).normalized().rotated(w,_f(-PI,PI))
    var v := w.cross(u)
    var cap := center+(w*2.7+u*1.6)*r
    var foot := center-w*r*1.17
    var rim := [u*r,v*r*0.52,-u*r,-v*r*0.57]
    var shade := Color(_f(0.13,0.73),rng.randf(),0.14)
    for j in 4:
        mesh.triangle(center+rim[j],center+rim[j-1],cap,w,shade,Vector2(id,0.4))
        mesh.triangle(center+rim[j],center+rim[j-1],foot,-w,shade,Vector2(id,0.6))

func _thread(path: PackedVector3Array, radius: float, id: int) -> void:
    var prev := PackedVector3Array()
    var shade := Color(_f(0.17,0.96),_f(0.0,1.0),rng.randf())
    var across := Vector3.ZERO
    var last := Vector3.ZERO
    for i in path.size():
        var p := path[i]
        var tangent := (path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
        # Transport the section along the fold. A fixed world reference
        # flips the ribbon at a tight turn towards the viewer.
        if i==0:
            across=tangent.cross(Vector3.BACK if absf(tangent.z)<0.94 else Vector3.UP).normalized()
        else:
            across=(Quaternion(last,tangent)*across).slide(tangent).normalized()
        last=tangent
        var t := float(i)/(path.size()-1)
        var turn := 1.3*sin(t*5.2+shade.g)+id*0.41
        var x := across.rotated(tangent,turn)
        var y := tangent.cross(x)
        var r := radius*(0.78+0.42*sin(t*PI))*_f(0.88,1.15)
        var row := PackedVector3Array([p+x*r,p+y*r*0.59,p-x*r,p-y*r*0.59])
        var uv := Vector2(id,t)
        for j in 4:
            if i>0:
                var n := row[j-1]+row[j]-2.0*p
                mesh.triangle(prev[j-1],prev[j],row[j],n,shade,uv)
                mesh.triangle(prev[j-1],row[j],row[j-1],n,shade,uv)
            if not i or i==path.size()-1:
                mesh.triangle(row[j],p,row[j-1],-tangent if not i else tangent,shade,uv)
        prev=row

func finish(root: Node3D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=preload("res://shaders/astra/azurite_loom.gdshader")
    mat.set_shader_parameter("silk",preload("res://assets/astra/pyrite_etch.png"))
    mesh.finish(root,"Loom",mat,"azurite_loom")
