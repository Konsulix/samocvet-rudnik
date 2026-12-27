## A brittle, light-struck sheet opening along one real prism face.
## Work in the unrolled face so flakes, colour and tears follow the fold.
extends RefCounted

const Group := preload("res://scripts/astra/realgar_group.gd")
const Batch := preload("res://scripts/astra/realgar_mesh.gd")
const Relief := preload("res://scripts/astra/realgar_relief.gd")
const COLS := 34
const ROWS := 80
const ROW := COLS+1
const SIDE := ROW*(ROWS+1)
const EYE := Vector3(0,0.18,1)
static var crust: Shader = load("res://shaders/astra/realgar_molt.gdshader")

var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var batch := Batch.new()
var pins: Array[Array] = []
var sight: Relief
var eye := EYE.normalized()
var pivot: Vector3

func r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _init(plan: Group) -> void:
    rng.seed = hash([plan.sd,"moult"])
    noise.seed = rng.randi_range(0,2147483646)
    noise.frequency = 1.0
    noise.fractal_octaves = 3
    var host := plan.bodies[0]
    var z := host.depth
    # Intersect the actual bevels on both edges of the +Z pinacoid.
    var left := host.planes[7]
    var right := host.planes[9]
    var x0 := (left.d-left.normal.z*z)/left.normal.x
    var x1 := (right.d-right.normal.z*z)/right.normal.x
    var h := host.high*host.radius
    var lift := h*r(0.586,0.718)
    var peel := r(0.252,0.385)
    var bend := r(2.06,2.96)
    var hang := r(0.38,0.78)
    var bias := r(-0.21,0.29)
    var gauge := r(0.058,0.098)
    var ribs := r(4.3,7.3)
    var steps := rng.randi_range(3,5)
    var drift := r(-0.48,0.27)
    var tears := PackedVector4Array()
    for i in rng.randi_range(3,6):
        tears.append(Vector4(r(0.04,0.96),r(0.017,0.067),r(0.115,0.46),r(-0.21,0.21)))
    var base := PackedVector3Array()
    var coat := PackedVector3Array()
    var sample := PackedColorArray()
    var unwrap := PackedVector2Array()
    for row in ROWS+1:
        var t := float(row)/ROWS
        var torn := smoothstep(0.68,1.0,t)
        var fringe := noise.get_noise_1d(t*6.4)*0.043
        for col in COLS+1:
            var u := float(col)/COLS
            var trace := Vector2(u,t)
            var grain := noise.get_noise_2dv(trace*Vector2(7.5,16.0))
            var grit := noise.get_noise_2dv(trace*Vector2(23.0,41.0))
            var scar := 0.0
            for cut in tears:
                var width := absf(u-cut.x)
                scar = maxf(scar,cut.z*maxf(0.0,1.0-width/cut.y))
            var along := lerpf(x0,x1,u)*host.radius
            var root := lift-h*0.358
            var drop := along*host.lines.x+host.lines.y*z*host.radius
            var arc := peel+bias*along
            var tip := hang+0.11*noise.get_noise_1d(5.83*u)+0.4*along*plan.hand
            var len := t*(root+arc*bend+maxf(0.036,tip-scar))
            var loose := len-root
            var phi := clampf(loose/arc,0.0,bend)
            var end := maxf(loose-arc*bend,0.0)
            # Flat cleavage panels meet at short radiused hinges.
            var angle := bend/steps
            var a0 := minf(steps-1.0,floorf(phi/angle))*angle
            var a1 := a0+angle
            var start := Vector2(sin(a0),1.0-cos(a0))
            var finish := Vector2(sin(a1),1.0-cos(a1))
            var axis := start.lerp(finish,(phi-a0)/angle)
            var tangent := Vector2(cos(phi),sin(phi))
            var edge := Vector2(-tangent.y,tangent.x)
            var shift := Vector2(lift-drop,z*host.radius)+axis*arc+tangent*(minf(0,loose)+end)
            var lip := absf(2.0*u-1.0)
            var seat := smoothstep(-0.3,0.16,loose)
            var x := along+(fringe*(u-0.5)+0.009*grit)*pow(lip,4.0)+drift*end
            # Thin at cross fractures on the stretched, convex face.
            var band := len*ribs+0.43*u+0.07*grain
            var crack := 1.0-smoothstep(0.0,0.18,absf(fposmod(band,1.0)-0.5))
            crack *= seat*(0.45+0.55*sin(phi))
            var rough := 0.008*grain+0.003*grit+0.007*crack
            var thick := gauge*(1.0+0.11*grain+0.083*grit-0.37*crack-0.14*torn)
            shift += edge*(rough+0.013*lip*lip-(1.0-seat)*gauge*0.27)
            var p := host.origin+host.axes*Vector3(x,shift.x,shift.y)
            var n := host.axes*Vector3(0,edge.x,edge.y)
            base.append(p-n*thick*0.5)
            coat.append(p+n*thick*0.5)
            sample.append(Color(0.0,t,clampf(crack,0.0,1.0),clampf(thick*8.0,0.0,1.0)))
            unwrap.append(Vector2(along,len))
    for layer in 2:
        var points := base if layer==0 else coat
        for j in ROWS+1:
            for i in COLS+1:
                var a := j*ROW+i
                var dx := points[a+int(i<COLS)]-points[a-int(i>0)]
                var dy := points[a+ROW*int(j<ROWS)]-points[a-ROW*int(j>0)]
                var normal := dx.cross(dy).normalized()
                if layer==0:
                    normal = -normal
                var dye := sample[a]
                dye.r = float(layer)
                batch.vertex(points[a],normal,dye,unwrap[a])
                if i<COLS and j<ROWS:
                    var k := a+layer*SIDE
                    _quad(k,k+1,k+ROW,k+ROW+1,layer==1)
    # Give the broken perimeter its own normal and a real red section.
    for col in COLS:
        _side(col,col+1)
        _side(SIDE-1-col,SIDE-2-col)
    for row in ROWS:
        _side(row*ROW+COLS,row*ROW+COLS+ROW)
        _side((row+1)*ROW,row*ROW)
    _inspect()

func _quad(a: int,b: int,c: int,d: int,front: bool) -> void:
    if front:
        batch.indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
    else:
        batch.indices.append_array(PackedInt32Array([a,b,c,b,d,c]))

func _side(a: int,b: int) -> void:
    var first := batch.positions.size()
    var across := batch.positions[b]-batch.positions[a]
    var thick := batch.positions[a+SIDE]-batch.positions[a]
    var n := across.cross(thick).normalized()
    for i: int in [a,b,a+SIDE,b+SIDE]:
        var tone := batch.tints[i]
        tone.r = 0.39
        var uv := batch.coords[i]
        if i>=SIDE:
            uv.y += 0.05
        batch.vertex(batch.positions[i],n,tone,uv)
    _quad(first,first+1,first+2,first+3,true)

# Map the curved sheet along the same sight line as the card pins.
func _project(p: Vector3) -> Vector3:
    var v := p-pivot
    return Vector3(v.x,v.dot(eye),v.y*eye.z-v.z*eye.y)

func occludes(p: Vector3) -> bool:
    var q := _project(p)
    return sight.sample_y(q)>q.y+0.017

func _inspect() -> void:
    pivot = batch.positions[SIDE>>1]
    var projected := PackedVector3Array()
    for p in batch.positions:
        projected.append(_project(p))
    sight = Relief.new(Vector3.ONE*1.12)
    sight.raster(projected,batch.indices)
    for j in range(41,76,3):
        for i in range(5,COLS-4,4):
            var k: int = j*ROW+i
            if batch.normals[k].dot(eye)<0.2:
                k += SIDE
            var n := batch.normals[k]
            var p := batch.positions[k]
            if n.dot(eye)>0.21 and not occludes(p):
                pins.append([p,n])

func mount(root: Node3D, fields: Texture2D) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = crust
    mat.set_shader_parameter("fields",fields)
    batch.finish(root,"Pararealgar",mat,"realgar_molt")
