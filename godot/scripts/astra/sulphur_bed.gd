## A broken, tectonically offset limestone fragment. The actual upper and
## lower breaks are rasterised into a small column map for planting and light.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Habit := preload("res://scripts/astra/sulphur_habit.gd")
const MAP := 128
const BANK := [
    [Color("4b545b"),Color("24282e"),Color("6c6555")],
    [Color("a29a8c"),Color("574939"),Color("907654")],
    [Color("674739"),Color("392722"),Color("875039")]
]

var batch := Batch.new()
var size: Vector3
var slope: Vector2
var vent: float
var width: float
var profile: Image
var columns: ImageTexture
var shelf := PackedFloat32Array()
var contact_map := PackedFloat32Array()
var shift: Vector2
var kind: int
var rng := RandomNumberGenerator.new()
var wear := FastNoiseLite.new()
var steps := FastNoiseLite.new()
var grain := FastNoiseLite.new()
var joint: Vector3
var strata: Vector3
var yaw: Basis
var skirt: Vector3
var corners := {}
var cuts := PackedVector3Array()
var skin := PackedFloat32Array()

func setup(seed_v: int, shape: Vector3, tilt: Vector2, palette: int, hollow: float) -> void:
    size = shape
    slope = tilt
    kind = palette
    vent = hollow
    rng.seed = seed_v ^ 0x397ce72
    wear.seed = seed_v ^ 0x458243
    wear.frequency = rng.randf_range(2.1,3.8)
    wear.fractal_octaves = 3
    wear.fractal_gain = 0.48
    steps.seed = seed_v ^ 0x74e249
    steps.frequency = rng.randf_range(1.63,2.4)
    steps.fractal_octaves = 2
    steps.noise_type = FastNoiseLite.TYPE_SIMPLEX
    grain.seed = seed_v ^ 0x455b963
    grain.frequency = 10.3
    grain.fractal_octaves = 2
    grain.noise_type = FastNoiseLite.TYPE_PERLIN
    shift = Vector2(rng.randf(),rng.randf())
    joint = Vector3(rng.randf_range(0.55,1.14),rng.randf_range(-0.65,0.8),rng.randf_range(-0.7,0.86))
    strata = Vector3(rng.randf_range(-0.33,0.36),1,rng.randf_range(-0.28,0.32))
    yaw = Basis(Vector3.UP,rng.randf_range(-0.21,0.19))
    skirt = Vector3(rng.randf_range(-0.38,0.38),0,rng.randf_range(-0.21,0.26))
    width = maxf(size.x,size.z)*3.1
    _carve()
    _skin()
    _columns()

func _limit(plane: Vector3, rind: float) -> void:
    cuts.append(plane)
    skin.append(rind)

func _carve() -> void:
    _limit(Vector3.UP,0.92)
    _limit(Vector3(rng.randf_range(-0.43,0.51),-1,rng.randf_range(-0.44,0.5)),0.0)
    var sides := rng.randi_range(7,11)
    var first := rng.randf_range(-0.31,0.34)
    for i in sides:
        var a := first + TAU*(i+rng.randf_range(-0.26,0.26))/float(sides)
        var v := Vector3(cos(a),0,sin(a))
        var d := rng.randf_range(0.84,1.11)
        # One nearly vertical cliff and a second fresh cut under it.
        _limit((v+Vector3.UP*rng.randf_range(-0.15,0.17))/d,rng.randf_range(0.12,0.81))
        var low := v.rotated(Vector3.UP,rng.randf_range(-0.29,0.29))
        _limit((low-Vector3.UP*rng.randf_range(0.37,0.98))/(d+rng.randf_range(0.02,0.34)),
                rng.randf_range(0.0,0.27))
        if rng.randf()<0.72:
            var plane := v.rotated(Vector3.UP,rng.randf_range(-0.42,0.42))
            var lift := rng.randf_range(0.28,0.89)
            _limit((plane+Vector3.UP*lift)/(d+lift-rng.randf_range(0.04,0.34)),
                    rng.randf_range(0.42,0.93))

func _place(q: Vector3) -> Vector3:
    var p := yaw*((q+skirt*maxf(0.0,-q.y))*size)
    p.y += p.x*slope.x+p.z*slope.y-size.y
    return p

# Store and reuse displaced points on shared edges, including internal
# subdivision edges. Fresh faces use less surface erosion than the cap.
func _corner(v: Vector3) -> Vector4:
    var key := Vector3i((v*32768.0).round())
    if corners.has(key): return corners[key]
    var g := wear.get_noise_3dv(v)
    var w := steps.get_noise_3dv(v)
    var tooth := grain.get_noise_3dv(v)
    var h := v.y-v.x*slope.x-v.z*slope.y
    var slab := smoothstep(-0.29,-0.01,h)
    var t := joint.dot(v)+0.085*w+0.042*g
    var z := strata.dot(v)+0.056*w+0.018*g
    var split := smoothstep(-0.02,0.024,t-0.18)
    var crevice := 1.0-smoothstep(0.002,0.058,absf(t-0.18))
    var ledge := 1.0-smoothstep(0.005,0.048,absf(z+size.y*0.92))
    var cut := smoothstep(0.04,0.37,absf(w))
    # Leave cleavage planes large and quiet. Two displaced beds and a
    # low broken seam supply silhouette relief rather than spikes.
    var offset := 0.026*w+0.018*g-0.032*crevice-0.026*ledge-0.013*(1.0-cut)
    offset += 0.012*tooth*(0.68+0.34*slab+0.19*cut)
    var radial := Vector3(v.x/size.x,h/size.y+1.0,v.z/size.z)
    var n := radial.normalized().lerp(Vector3.UP,slab*0.76)
    var p := v+n*offset
    p += Vector3(0.051,-0.119,0.037)*(split-0.41)
    p.y += (0.027*w+0.016*g+0.005*tooth)*(0.55+0.45*slab)
    var slip := joint.dot(Vector3(v.z,v.x,v.y))-0.58*w+0.19*g
    var under := (1.0-slab)*smoothstep(-0.141,-0.09,slip)
    p += Vector3(-0.038,0.075,0.027)*under
    if vent>0.0:
        var r := Vector2(v.x/size.x,v.z/size.z).length() + 0.094*w+0.036*g
        var rim := smoothstep(0.19,0.58,r)*(1.0-smoothstep(0.64,1.18,r))
        var sinking := (1.0-smoothstep(0.17,0.51,r))*lerpf(0.085,0.35,slab)
        p.y += vent*((0.24-0.14*v.z/size.z)*rim*(0.18+0.82*slab)-sinking-0.092*v.z/size.z)
    var result := Vector4(p.x,p.y,p.z,clampf(0.79+0.23*g+0.13*tooth-0.48*crevice-0.36*ledge-0.14*(1.0-cut),0.03,1.0))
    corners[key] = result
    return result

func _skin() -> void:
    for i in cuts.size():
        var poly := Habit.section(cuts,i)
        if poly.size()<3: continue
        var center := Vector3.ZERO
        for j in poly.size():
            poly[j] = _place(poly[j])
            center += poly[j]
        center /= float(poly.size())
        var n := yaw*(cuts[i]/size)
        n = Vector3(n.x-slope.x*n.y,n.y,n.z-slope.y*n.y).normalized()
        for j in poly.size():
            _tess(center,poly[j-1],poly[j],n,skin[i])
    corners.clear()

func _tess(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, rind: float) -> void:
    var ab := a.distance_squared_to(b)
    var bc := b.distance_squared_to(c)
    var ca := c.distance_squared_to(a)
    var length2 := maxf(maxf(ab,bc),ca)
    if length2>0.00355:
        if length2==ab:
            var m := (a+b)*0.5
            _tess(a,m,c,outward,rind)
            _tess(m,b,c,outward,rind)
        elif length2==bc:
            var m := (b+c)*0.5
            _tess(a,b,m,outward,rind)
            _tess(a,m,c,outward,rind)
        else:
            var m := (c+a)*0.5
            _tess(a,b,m,outward,rind)
            _tess(m,b,c,outward,rind)
        return
    var u := _corner(a)
    var v := _corner(b)
    var w := _corner(c)
    var p := Vector3(u.x,u.y,u.z)
    var q := Vector3(v.x,v.y,v.z)
    var r := Vector3(w.x,w.y,w.z)
    var normal := (q-p).cross(r-p)
    if normal.length_squared()<1e-16: return
    var winding := (b-a).cross(c-a).dot(outward)
    if winding<0:
        normal = -normal
        var temp := q
        q = r
        r = temp
        var t := v
        v = w
        w = t
    var n := normal.normalized().lerp(outward,0.68-0.17*rind).normalized()
    var grain_uv := Vector2(outward.x*outward.x,outward.z*outward.z)
    batch.vertex(p,n,Color(u.w,rind,_rim(a),1),grain_uv)
    batch.vertex(r,n,Color(w.w,rind,_rim(b if winding<0 else c),1),grain_uv)
    batch.vertex(q,n,Color(v.w,rind,_rim(c if winding<0 else b),1),grain_uv)

# Measure exposure before warping the vent. The overhanging sides need
# their own darkness, independent of which texel is above the cliff.
func _rim(v: Vector3) -> float:
    return smoothstep(-0.82*size.y,0.0,v.y-slope.dot(Vector2(v.x,v.z)))

func _columns() -> void:
    var peaks := PackedFloat32Array()
    var foot := PackedFloat32Array()
    peaks.resize(MAP*MAP)
    foot.resize(MAP*MAP)
    peaks.fill(-3.0)
    foot.fill(3.0)
    var mesh := batch.positions
    var origin := Vector2.ONE*(MAP*0.5-0.5)
    var scale := MAP/width
    for i in range(0,mesh.size(),3):
        var a := mesh[i]
        var b := mesh[i+1]-a
        var c := mesh[i+2]-a
        var p := Vector2(a.x,a.z)*scale+origin
        var u := Vector2(b.x,b.z)*scale
        var v := Vector2(c.x,c.z)*scale
        var det := u.cross(v)
        if absf(det)<0.0001: continue
        var i0 := maxi(0,ceili(p.x+minf(0,minf(u.x,v.x))))
        var i1 := mini(MAP-1,floori(p.x+maxf(0,maxf(u.x,v.x))))
        var j0 := maxi(0,ceili(p.y+minf(0,minf(u.y,v.y))))
        var j1 := mini(MAP-1,floori(p.y+maxf(0,maxf(u.y,v.y))))
        for z in range(j0,j1+1):
            for x in range(i0,i1+1):
                var local := Vector2(x,z)-p
                var s := local.cross(v)/det
                var t := u.cross(local)/det
                if s<0 or t<0 or s+t>1.0: continue
                var h := a.y+s*b.y+t*c.y
                var k := x+z*MAP
                peaks[k] = maxf(peaks[k],h)
                foot[k] = minf(foot[k],h)
    shelf = peaks
    contact_map.resize(MAP*MAP)
    profile = Image.create_empty(MAP,MAP,false,Image.FORMAT_RGBAH)
    var dirs := PackedInt32Array([1,-1,MAP,-MAP,MAP+1,-MAP-1,MAP-1,-MAP+1])
    var scale_inv := width/MAP
    for j in MAP:
        for i in MAP:
            var k := i+j*MAP
            var y := peaks[k]
            var shelter := 0.0
            if y> -2.0 and i>=11 and j>=11 and i<MAP-11 and j<MAP-11:
                # Local horizon in eight directions. A broad depression
                # and a fresh millimetre-scale split should both catch shade.
                for step in dirs:
                    var dy := maxf((peaks[k+2*step]-y)/2.0,(peaks[k+5*step]-y)/5.0)
                    dy = maxf(dy,(peaks[k+11*step]-y)/11.0)
                    shelter += smoothstep(0.12,1.84,dy/scale_inv)
            var ambient := pow(maxf(0.17,1.0-shelter*0.114),1.44)
            profile.set_pixel(i,j,Color(y,foot[k],ambient,0.0))

func finish_map() -> void:
    for k in contact_map.size():
        if contact_map[k]==0.0: continue
        var j := floori(float(k)/MAP)
        var col := profile.get_pixel(k%MAP,j)
        col.a = contact_map[k]
        profile.set_pixel(k%MAP,j,col)
    columns = ImageTexture.create_from_image(profile)

# Footprint of the young crystals. This is the same map the refracted
# rays see, so the colour of the contact changes beneath clear edges.
func print_shadow(pos: Vector3, r: float, density: float) -> void:
    var scale := MAP/width
    var x := pos.x*scale+MAP*0.5-0.5
    var z := pos.z*scale+MAP*0.5-0.5
    var s := r*scale*1.35+0.78
    for j in range(maxi(0,ceili(z-s)),mini(MAP,floori(z+s)+1)):
        for i in range(maxi(0,ceili(x-s)),mini(MAP,floori(x+s)+1)):
            var k := j*MAP+i
            var dx := i-x
            var dz := j-z
            var dy := (shelf[k]-pos.y)*scale
            var w := 1.0-(dx*dx+dz*dz+0.45*dy*dy)/(s*s)
            if w<=0.0: continue
            var v := density*w*w
            if absf(v)>absf(contact_map[k]): contact_map[k] = v

func height(pos: Vector2) -> float:
    var uv := (pos/width+Vector2.ONE*0.5)*MAP
    if uv.x<0 or uv.y<0 or uv.x>=MAP or uv.y>=MAP: return -3.0
    return shelf[int(uv.x)+int(uv.y)*MAP]

func bottom(pos: Vector2) -> float:
    if (pos/Vector2(size.x,size.z)).length()>0.86: return -3.0
    var uv := (pos/width+Vector2.ONE*0.5)*MAP
    var col := profile.get_pixel(int(uv.x),int(uv.y))
    return col.g if col.r-col.g>0.109 else -3.0

# The map contains the exact intersection at each texel centre. Offsets
# smaller than a texel can otherwise leave a seed stranded beside a cliff.
func on_sample(pos: Vector2) -> Vector2:
    return ((pos*MAP/width).floor()+Vector2.ONE*0.5)*(width/MAP)

func bind(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("map_width",width)
    mat.set_shader_parameter("bed",columns)
    mat.set_shader_parameter("tilt",slope)
    mat.set_shader_parameter("rock",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    mat.set_shader_parameter("offset_uv",shift)
    var tint: Color = BANK[kind][0].srgb_to_linear()
    mat.set_shader_parameter("fresh",Vector3(tint.r,tint.g,tint.b))

func finish(root: Node3D, contacts: PackedVector4Array) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = load("res://shaders/astra/sulphur_bed.gdshader")
    bind(mat)
    mat.set_shader_parameter("blocks",load("res://assets/textures/marble_cliff_05/marble_cliff_05_diff_1k.jpg"))
    mat.set_shader_parameter("chisel",load("res://assets/textures/rock_face_03/rock_face_03_nor_gl_1k.jpg"))
    mat.set_shader_parameter("centers",contacts)
    mat.set_shader_parameter("count",contacts.size())
    mat.set_shader_parameter("strata",strata)
    mat.set_shader_parameter("bowl",vent)
    mat.set_shader_parameter("radii",Vector2(size.x,size.z))
    var crust: Color = BANK[kind][1].srgb_to_linear()
    var rind: Color = BANK[kind][2].srgb_to_linear()
    mat.set_shader_parameter("crust",Vector3(crust.r,crust.g,crust.b))
    mat.set_shader_parameter("rust",Vector3(rind.r,rind.g,rind.b))
    batch.finish(root,"Wall",mat,"base")
