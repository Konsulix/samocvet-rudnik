## A chunk of bedded limestone or shale. A ring of clipping planes sets
## the major breaks. The rim splits into layers on the way to the back.
extends RefCounted

const Surface = preload("res://scripts/astra/trilobite_mesh.gd")
const ROWS := 52
const SECTORS := 4*ROWS
const SIZE := 192
const UV_SCALE := 0.214
const PALETTE := [
    ["bc9f7e","70503a","cfbca3"], # weathered buff limestone
    ["4d555e","29242c","778181"], # blue shale
    ["934e32","562f23","bf8257"]  # ferruginous silt
]

var pose := Transform3D.IDENTITY
var r := Vector2(1.05,1.66)
var center := Vector2.ZERO
var thickness := 0.49
var host := 0
var lift := 0.0
var plane := PackedVector3Array()
var offset := Vector2.ZERO
var noise := FastNoiseLite.new()
var rock := Surface.new()
var tilt := Vector2.ZERO
var fault := Vector2.ZERO
var strike := Vector2.RIGHT
var grain := Vector2.ZERO
var core := false
var seam := Vector4.ZERO
var cross_plane := Vector3.ZERO
var tangent := Vector3.ZERO

func configure(rng: RandomNumberGenerator, colour: int) -> void:
    host = colour
    thickness = rng.randf_range(0.35,0.61)
    noise.seed = rng.randi()
    noise.frequency = 1.0
    noise.fractal_octaves = 3
    noise.fractal_lacunarity = 2.45
    var turns := rng.randi_range(6,10)
    var start := rng.randf()*TAU
    for i in turns:
        var a := start+TAU*(i+rng.randf_range(-0.19,0.19))/turns
        plane.append(Vector3(cos(a),sin(a),rng.randf_range(0.865,1.075)))
    tilt = Vector2.from_angle(start)*rng.randf_range(0.05,0.14)
    strike = Vector2.from_angle(rng.randf()*TAU)
    fault = Vector2.from_angle(start+1.3)*rng.randf_range(0.045,0.113)
    grain = Vector2(rng.randf()*9.0,rng.randf()*9.0)
    offset = Vector2(rng.randf_range(-0.066,0.066),rng.randf_range(-0.079,0.079))

func outline(d: Vector2) -> Vector2:
    var dist := 1.85
    for plane_n in plane:
        var proj := d.x*plane_n.x+d.y*plane_n.y
        if proj>0.0: dist = minf(dist,plane_n.z/proj)
    return d*r*dist

func rough(q: Vector2, scale: float) -> float:
    return noise.get_noise_2dv(q*scale)

# Each cell has a fresh break plane underneath its weathered outer cap.
func front(q: Vector2) -> float:
    var crack := q.dot(strike)+0.063*rough(q,2.1)
    var shift := smoothstep(0.42,0.45,crack)
    var step := smoothstep(-0.63,-0.61,crack)
    var base := 0.026*(shift+step-1.0) + 0.038*rough(q,1.46) + 0.024*rough(q,7.8)
    return base + lift*maxf(0.0,q.y-0.18)

func bottom(q: Vector2) -> float:
    var a := q.dot(strike)
    var b := q.dot(strike.orthogonal())
    var ledge := 0.061*smoothstep(-0.15,-0.11,a+0.12*rough(q,2.7))
    return -thickness + q.dot(tilt) + ledge + maxf(-0.068,0.23*absf(b)-0.201) + 0.066*rough(q,1.4) + 0.031*rough(q,8.0) + absf(a*0.058-0.017)

# Cross-section of a square grid projected onto the broken polygon.
# Keeping cells close to square avoids a pinched fan at the middle of
# either face. Perimeter samples are shared with the cut in the side.
func edge_direction(i: int) -> Vector2:
    var t := 2.0*float(i%ROWS)/ROWS-1.0
    if i<ROWS: return Vector2(t,1.0)
    if i<ROWS*2: return Vector2(1.0,-t)
    if i<ROWS*3: return Vector2(-t,-1.0)
    return Vector2(-1.0,t)

func cap(path: PackedVector2Array, back: bool) -> void:
    for j in ROWS+1:
        for i in ROWS+1:
            var u := Vector2(i,j)*(2.0/ROWS)-Vector2.ONE
            var f := maxf(absf(u.x),absf(u.y))
            var k := 0.0
            if f>0.0001:
                if u.y>=absf(u.x): k = 1.0+u.x/f
                elif u.x>=absf(u.y): k = 3.0-u.y/f
                elif -u.y>=absf(u.x): k = 5.0-u.x/f
                else: k = 7.0+u.y/f
            k *= ROWS*0.5
            if f>0.999: k = roundf(k)
            var index := int(k)%SECTORS
            var edge := path[index].lerp(path[(index+1)%SECTORS],k-floorf(k))
            var v := (u*r*0.80).lerp(f*edge,smoothstep(0.06,0.93,f))
            var q := v+offset+center
            if back:
                var z := minf(bottom(q),-0.155)
                rock.add(Vector3(q.x,q.y,z),Color(0.78,0.56+0.57*rough(q,1.07),0.0,0.72))
            else:
                var z := front(q)
                var rim := smoothstep(0.63,1.0,f)
                var chip := smoothstep(0.046,0.095,absf(rough(v,1.63)))
                z += rim*(0.059*rough(v,4.0)-0.02*(1.0-chip))
                var streak := 0.39+0.38*rough(v,1.45)+0.13*rim
                rock.add(Vector3(q.x,q.y,z),Color(0.83+0.14*chip,streak,1.0,0.0))
    rock.patch(ROWS+1,ROWS+1,back)

func sculpt() -> void:
    rock.pose = pose
    var path := PackedVector2Array()
    var rear := PackedVector2Array()
    var top := PackedVector2Array()
    var heel := PackedVector2Array()
    var shoulder := PackedVector2Array()
    var bevel := PackedFloat32Array()
    for i in SECTORS:
        var v := outline(edge_direction(i))
        var block := rough(v,0.86)
        var notch := pow(maxf(0.0,1.0-absf(v.dot(strike)+rough(v,1.58)*0.12)*7.0),2.0)
        var drift := 0.008*rough(v,14.0)+0.021*rough(v,4.73)
        var border := v*(1.0+block*0.053+drift-0.088*notch)
        var ledge := smoothstep(-0.2,0.35,rough(v-tilt,0.948))
        var cut := maxf(0.0,0.18-absf(v.dot(strike.orthogonal())-0.31))
        var loss := 0.018+0.147*ledge+0.71*cut
        var deep := 0.033+0.36*smoothstep(-0.38,0.48,block+0.37*rough(v,2.1))
        bevel.append(deep)
        path.append(border)
        top.append(border*(1.0-loss+0.025*rough(v,3.8)))
        shoulder.append(border*(1.0-loss*0.12) - tilt*0.14)
        heel.append(border*(1.00+0.115*rough(v+tilt,1.01)) + fault)
        rear.append(border*(0.79+0.22*rough(v+tilt,0.94)) + fault*1.1)

    cap(top,false)
    cap(rear,true)
    var depths := [0.0,0.05,0.14,0.26,0.31,0.34,0.38,0.51,0.71,0.74,0.81,0.88,1.0]
    for j in depths.size():
        for i in SECTORS:
            var d: float = depths[j]
            var v := path[i]
            var recess := smoothstep(0.03,0.52,rough(v-fault,1.54))
            var q := v.lerp(heel[i],smoothstep(0.24,0.87,d))
            if j<=2:
                q = top[i].lerp(shoulder[i],d/0.14)
                d = bevel[i]*d/0.14
            else:
                d = lerpf(bevel[i],1.0,(d-0.14)/0.86)
            if j==4: q *= 0.994
            if j==5: q *= 0.978 - recess*0.048
            if j==6: q *= 1.0-0.022*recess
            if j==9: q *= 0.956+0.039*recess
            if j==11: q = heel[i].lerp(rear[i],recess*0.53)
            if j==12: q = rear[i]
            if j>0 and j<12:
                q *= 1.0+0.012*rough(v+Vector2(d*0.45,0),12.0)
            q += offset+center
            var bias := 0.071*rough(v,1.81)+v.dot(tilt)*0.59
            d += (bias + 0.026*rough(v+Vector2(d,0),4.0))*sin(d*PI)
            var h := front(q)+0.059*rough(top[i],4.0)-0.02*(1.0-smoothstep(0.046,0.095,absf(rough(top[i],1.63))))
            var z := lerpf(h,minf(bottom(q),-0.155),d)
            var shade := 0.46 if j==5 else (0.53 if j==9 else 0.88)
            var rind := 0.41+0.67*rough(v+Vector2(0,d),1.3)+0.33*recess
            var fresh := clampf(1.05-rind*0.57+0.23*rough(v,1.4),0.0,1.0)
            rock.add(Vector3(q.x,q.y,z),Color(shade,rind,1.0-smoothstep(0.02,0.31,d),fresh))
    rock.patch(SECTORS,depths.size(),false,true)

# The enrolled animal retained a compressed plug of sediment. Its two
# broken, nearly planar ends are exposed between the pleurae.
func nodule(radius: float, half_width: float) -> void:
    core = true
    rock.pose = pose
    var steps := 42
    for side in [1,-1]:
        for j in steps+1:
            var y := sin((float(j)/steps-0.5)*PI)
            for i in steps+1:
                var x := sin((float(i)/steps-0.5)*PI)
                var disk := Vector2(x*sqrt(1.0-0.5*y*y),y*sqrt(1.0-0.5*x*x))
                var cut := rough(disk+offset,1.8)
                var d := disk.length()
                var v := radius*disk*(0.932+0.052*cut+0.051*smoothstep(0.65,0.96,d))
                var plane_n := v.dot(strike)+rough(v,4.14)*0.043
                var ledge := smoothstep(0.046,0.063,plane_n)*0.04
                var wide := half_width+0.055*rough(v+offset*side,3.8)+0.029*rough(v,16.0)-ledge
                var z := signf(side)*wide*sqrt(maxf(0.0,1.0-pow(d,9.0)))
                if i==0 or i==steps or j==0 or j==steps: z = 0.0
                var edge := smoothstep(0.61,1.0,d)
                var shade := 0.75-0.43*edge+0.08*rough(v,9.0)
                rock.add(Vector3(v.x,v.y,z),Color(shade,0.51+0.41*cut,0.0,0.46*edge))
        rock.patch(steps+1,steps+1,side<0)

# Bake the two scales of occlusion from the actual shell vertices, including
# the cheek spines, double heads and the small juvenile. No screen read.
func footprint(skin: Surface) -> ImageTexture:
    if core:
        var blank := Image.create_empty(8,8,false,Image.FORMAT_L8)
        blank.generate_mipmaps()
        return ImageTexture.create_from_image(blank)
    var field := PackedByteArray()
    field.resize(SIZE*SIZE)
    var undo := pose.affine_inverse()
    for vertex in skin.p:
        var local := undo*vertex
        var x := int((local.x*UV_SCALE+0.5)*SIZE)
        var y := int((local.y*UV_SCALE+0.5)*SIZE)
        if x<1 or y<1 or x>=SIZE-2 or y>=SIZE-2: continue
        var k := x+y*SIZE
        var value := clampi(264-int(maxf(local.z,0)*238.0),66,255)
        field[k] = maxi(field[k],value)
        field[k+1] = maxi(field[k+1],value)
        field[k+SIZE] = maxi(field[k+SIZE],value)
        field[k+SIZE+1] = maxi(field[k+SIZE+1],value)
    var image := Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_L8,field)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)

# A small throw on a common plane through the matrix and the exoskeleton.
# The two surfaces share the same coordinates for the spar infill.
func split(skin: Surface, mat: ShaderMaterial, anchor: Vector3, rng: RandomNumberGenerator) -> void:
    var sign_x := -1 if rng.randf()<0.5 else 1
    var angle := rng.randf_range(0.26,0.79)*sign_x
    seam = Vector4(anchor.x,anchor.y,anchor.z,rng.randf_range(0.016,0.029))
    cross_plane = pose.basis * Vector3(sin(angle),cos(angle),rng.randf_range(-0.19,0.21)).normalized()
    tangent = pose.basis * Vector3(cos(angle),-sin(angle),0)
    var shift := tangent*rng.randf_range(0.010,0.020)
    for mesh in [skin,rock]:
        for i in mesh.p.size():
            var point: Vector3 = mesh.p[i]
            var h := (point-anchor).dot(cross_plane)
            mesh.p[i] = point + shift*clampf(h/0.042,-1.0,1.0)
    bind_seam(mat)

func bind_seam(mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("seam",seam)
    mat.set_shader_parameter("cross_plane",cross_plane)
    mat.set_shader_parameter("tangent_axis",tangent)

func emit(root: Node3D, skin: Surface, label := "Matrix") -> void:
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/astra/trilobite_bed.gdshader")
    material.set_shader_parameter("boulder",load("res://assets/textures/rock_boulder_cracked/rock_boulder_cracked_diff_1k.jpg"))
    material.set_shader_parameter("sediment",load("res://assets/textures/rock_face_03/rock_face_03_diff_1k.jpg"))
    material.set_shader_parameter("spar",load("res://assets/astra/trilobite_spar.png"))
    material.set_shader_parameter("contact",footprint(skin))
    material.set_shader_parameter("undo",pose.affine_inverse())
    material.set_shader_parameter("uv_scale",UV_SCALE)
    material.set_shader_parameter("grain",grain)
    material.set_shader_parameter("strike",strike)
    material.set_shader_parameter("rock",Color(PALETTE[host][0]))
    material.set_shader_parameter("oxide",Color(PALETTE[host][1]))
    material.set_shader_parameter("fresh",Color(PALETTE[host][2]))
    if seam.w>0.0: bind_seam(material)
    rock.emit(root,label,material)
    root.get_child(-1).set_meta("base",true)
