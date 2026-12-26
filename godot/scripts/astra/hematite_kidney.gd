## Reniform iron. A succession of radial growth fronts becomes one
## lobed surface. Cutting a nodule exposes a second mesh of broken fibres,
## joined to the original surface along the actual ruptured rim.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
var cut: Cut
var rng := RandomNumberGenerator.new()
var hills := FastNoiseLite.new()
var grains := FastNoiseLite.new()
var axis := Basis.IDENTITY
var radius := Vector3.ONE
var core := Vector3.ZERO
var poles := PackedVector3Array()
var speeds := PackedFloat32Array()
var bulges := PackedFloat32Array()
var density := 1.0
var ridge := 0.0
var texture_offset := Vector3.ZERO
var skin := PackedVector3Array()
var normals := PackedVector3Array()
var shading := PackedFloat32Array()
var slices := 0
var rings := 0
var sample_count := 0
var centre := Vector3.ZERO
var normal := Vector3.BACK

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    rng.seed = sd ^ 0x228d97bd
    hills.seed = rng.randi()
    hills.noise_type = FastNoiseLite.TYPE_SIMPLEX
    hills.frequency = 2.45
    hills.fractal_octaves = 3
    grains.seed = rng.randi()
    grains.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    grains.frequency = 8.5
    grains.fractal_octaves = 3

func f(lo: float, hi: float) -> float:
    return rng.randf_range(lo,hi)

func grow() -> void:
    var s := cut.roll.hand
    var cant := f(-0.3,0.34)
    var base := Basis(Vector3.BACK,cant*s).rotated(Vector3.RIGHT,f(0.13,0.51))
    var size := f(0.47,0.61)
    var facing := (base*Vector3(s*f(-0.38,0.35),-1.0,f(-0.08,0.17))).normalized()
    var iris := 1.0 if cut.roll.peacock else 0.0
    var anchor := Vector3(s*f(-0.31,-0.05),f(0.03,0.17),f(0.14,0.28))
    var centers: Array[Vector3] = [
        anchor,
        Vector3(s*f(0.37,0.53),f(-0.1,0.13),0.17),
        Vector3(-s*f(0.55,0.72),f(-0.14,0.06),-0.09),
        Vector3(s*f(-0.33,0.03),f(0.16,0.34),-0.34),
        Vector3(s*f(0.24,0.51),f(0.1,0.24),-0.29)]
    var sizes := [size,f(0.35,0.49),f(0.27,0.39),f(0.38,0.53),f(0.34,0.48)]
    var foundation := f(-0.56,-0.42)
    for i in centers.size():
        var p := base*centers[i]
        var r: float = sizes[i]
        var downhill := facing.rotated(base.z,f(-0.21,0.17)).rotated(base.x,f(-0.12,0.17))
        var frame := Cut.facing(downhill,base.z).rotated(downhill,f(-0.38,0.23))
        var height := r*f(0.68,1.02)
        var dims := Vector3(r*1.11,r*f(0.82,1.03),height)
        var reach := (centers[i].y-foundation)*f(0.65,1.1)
        var lip := minf(f(0.03,0.48),reach*0.52/height)
        nodule(p,frame,dims,92 if i==0 else 60,lip,iris*f(0.76,1.0),0.76,reach)
        if i==0:
            centre = p-downhill*height*0.52+base.z*r*0.67
            normal = (base.z-downhill).normalized()
        var parent := skin.duplicate()
        var faces := normals.duplicate()
        var around := slices
        var rows := rings
        var count := rng.randi_range(5,11)
        var offset := rng.randf()
        for j in count:
            var a := f(-0.31,0.31)+j
            var k := posmod(roundi(around*(offset+a/count)),around)
            var row := roundi(rows*f(0.07,0.64))
            var site := parent[k+around*row]
            var n := faces[k+around*row]
            var rr := r*f(0.19,0.48)
            var location := site-n*rr*f(0.41,0.87)
            var heading := Cut.facing(n,frame.z).rotated(n,f(0,PI))
            var bud := Vector3(rr,rr*f(0.68,1.58),rr*f(0.82,1.15))
            nodule(location,heading,bud,28 if rr>0.14 else 20,1.0,iris*f(0.46,0.91),0.81)
            if j%3==0:
                for m in rng.randi_range(2,5):
                    var x := Vector3(f(-1,1),f(-1,1),f(0.05,0.35)).normalized()
                    var rad := rr*f(0.22,0.49)
                    nodule(location+heading*(x*bud)*0.84,heading,Vector3(1,1,0.92)*rad,
                            12,1.0,iris*0.38,0.23)

func _kernels(count: int) -> void:
    poles.clear()
    speeds.clear()
    bulges.clear()
    for i in count:
        var z := f(-0.97,1)
        var lateral := sqrt(1.0-z*z)
        var a := f(-PI,PI)
        poles.append(Vector3(cos(a)*lateral,sin(a)*lateral,z))
        speeds.append(f(0.53,0.83))
        bulges.append(f(0.026,0.132))

func _front(d: Vector3) -> float:
    var h := 0.0
    for i in poles.size():
        var gate := speeds[i]
        var extent := maxf(0.0,(poles[i].dot(d)-gate)/(1.0-gate))
        var bud := bulges[i]*extent*extent
        h = maxf(h,bud)
    return 0.957+h+ridge*(hills.get_noise_3dv(d+texture_offset)+0.067*grains.get_noise_3dv(d))

## A value below one for 'cut_height' opens an oblique fracture. Other
## calls make whole kernels for the mantle and suspended iron globules.
func nodule(p: Vector3, basis: Basis, size: Vector3, sides: int, cut_height: float,
        iridescence: float, age := 1.0, reach := 0.0, rift := false) -> void:
    core = p
    axis = basis
    radius = size
    ridge = f(0.012,0.035)*age
    slices = sides
    rings = maxi(5,roundi(sides*(0.29 if cut_height<1.0 else 0.47)))
    if rift: rings += rings%2
    sample_count = slices*(rings+1)
    density = f(0.63,0.97)
    texture_offset = Vector3(f(-11,11),f(-11,11),f(-11,11))
    _kernels(rng.randi_range(7,15) if sides>=36 else rng.randi_range(2,5))
    cut.finish = Color(rng.randf(),clampf(cut.roll.surface*f(0.61,1.04),0.16,1.0),rng.randf(),1.0)
    cut.mica = 0.0
    cut.oxide = 0.0
    cut.iris = iridescence
    skin.resize(sample_count)
    normals.resize(sample_count)
    shading.resize(sample_count)
    for i in slices:
        var a := TAU*i/slices
        var crest := f(-0.022,0.022)
        var slip := 0.0
        if rift:
            slip = 0.088+0.086*sin(3*a+texture_offset.x)+0.063*cos(8*a)+crest*1.94
        var polar := 0.0
        if cut_height < 1.0:
            var bite := 0.11*cos(a*3.0+texture_offset.x)+0.076*sin(7.0*a)+0.043*sin(11*a)
            polar = acos(clampf(cut_height+bite,-0.33,0.91))
        for j in rings+1:
            var h := float(j)/rings
            var b := lerpf(polar,PI,h)
            if rift: b += slip*(1.0-smoothstep(0.0,0.23,absf(h-0.5)))
            var d := Vector3(cos(a)*sin(b),sin(a)*sin(b),cos(b))
            if j==rings: d = Vector3.FORWARD
            if j==0 and cut_height>=1.0: d = Vector3.BACK
            var front := _front(d)
            if rift:
                # The two lips curl away from a recessed, friable centre.
                var row := absi(2*j-rings)
                if row==0: front *= 0.796+crest*2.7
                elif row==2: front *= 1.0+crest
            var q := d*front
            if j==0 and cut_height<1.0: q.z += crest
            var idx := i+j*slices
            skin[idx] = core+axis*(q*radius)
            var shade := clampf(density+(front-1.0)*0.82,0.52,1.0)
            if cut_height>=1.0 and sides<=32:
                # The exposed cap is rougher at the junction with its parent.
                shade *= lerpf(0.29,1.0,smoothstep(0.13,0.71,d.z))
            shading[idx] = shade
    _normal_grid(cut_height>=1.0)
    for j in rings:
        var role := Cut.Face.DOME
        if rift and absi(2*j+1-rings)==1: role = Cut.Face.DUST
        cut.oxide = 0.93 if role==Cut.Face.DUST else 0.0
        for i in slices:
            var a := i+j*slices
            var b := (i+1)%slices+j*slices
            var c := a+slices
            var d := b+slices
            if j>0 or cut_height<1.0:
                _skin_vertex(a,role)
                _skin_vertex(b,role)
                _skin_vertex(c,role)
            if j<rings-1:
                _skin_vertex(b,role)
                _skin_vertex(d,role)
                _skin_vertex(c,role)
    if cut_height<1.0:
        _section(reach)

func _normal_grid(full: bool) -> void:
    for j in rings+1:
        for i in slices:
            var id := j*slices+i
            if j==rings or (j==0 and full):
                normals[id] = -axis.z if j==rings else axis.z
                continue
            var east := skin[j*slices+(i+1)%slices]-skin[j*slices+(i+slices-1)%slices]
            var down := skin[id+slices]-skin[id-slices if j>0 else id]
            var n := down.cross(east).normalized()
            normals[id] = n
    # Average the polar cap over the actual distorted meridians.
    for j in [0,rings]:
        if j==0 and not full: continue
        var avg := Vector3.ZERO
        var offset := slices if j==0 else (rings-1)*slices
        for i in slices: avg += normals[offset+i]
        avg = avg.normalized()
        for i in slices: normals[j*slices+i] = avg

func _skin_vertex(index: int, role: int) -> void:
    var p := skin[index]
    var v := axis.transposed()*(p-core)
    cut.put(p,normals[index],axis.x,role,Vector2(v.x,v.y),radius.x,shading[index])

func _section(reach: float) -> void:
    var rim := skin.slice(0,slices)
    var bands := maxi(13,roundi(slices*0.2))
    var origin := core+axis*(Vector3(f(-0.19,0.28),f(-0.29,0.26),0)*radius+Vector3.BACK*reach*1.13)
    # One doubled meridian lets the fibre texture close without averaging
    # across a wrap. Use a separate normal grid at the fractured edge.
    var columns := slices+1
    var shell := PackedVector3Array()
    var faces := PackedVector3Array()
    var grain := PackedVector2Array()
    var ray := PackedFloat32Array()
    var polar := PackedVector2Array()
    var foot := PackedVector3Array()
    var crest := PackedFloat32Array()
    shell.resize((bands+1)*columns)
    shell.fill(origin)
    faces.resize(shell.size())
    grain.resize(shell.size())
    # A shallow set of independent planar fractures closes the column.
    var sides := rng.randi_range(5,8)
    var phase := f(0,TAU)
    var scale := f(0.62,1.06)
    var tilt := Vector2(f(-0.31,0.36),f(-0.36,0.31))
    for i in slices:
        var angle := TAU*i/slices
        var v := Vector2.from_angle(angle)
        polar.append(v)
        ray.append(f(-0.036,0.039))
        var local := fposmod(angle+phase+PI/sides,TAU/sides)-PI/sides
        var edge := scale*cos(PI/sides)/cos(local)+0.042*sin(3*angle+phase)+f(-0.033,0.031)
        var thickness := reach*(0.92+v.dot(tilt)+0.11*cos(5*angle-phase)+f(-0.046,0.043))
        var width := Vector3(v.x*radius.x,v.y*radius.y,0)*edge
        foot.append(core+axis*(width+Vector3.BACK*thickness))
        crest.append(f(0.38,0.44)+0.17*sin(angle*2.0+phase)+0.13*absf(v.y))
    for j in range(1,bands+1):
        var r := float(j)/bands
        var edge := 0.38
        for i in slices:
            var p := origin.lerp(foot[i],minf(1.0,r/edge))
            if r>edge:
                var height := (r-edge)/(1.0-edge)
                p = foot[i].lerp(rim[i],height)
                var side := Vector3(polar[i].x,polar[i].y,0)
                var band := smoothstep(crest[i]-0.072,crest[i]+0.021,height)
                p += axis*side*radius.x*(0.061*band+1.22*ray[i]+0.009*sin(27*r))*(1.0-height)
            if j<bands:
                var chips := grains.get_noise_3dv(p/radius+texture_offset)
                p += (p-core).normalized()*radius.x*lerpf(0.074,0.033,smoothstep(0.24,0.61,r))*chips
            shell[j*columns+i] = p
        shell[j*columns+slices] = shell[j*columns]
    for j in bands+1:
        var row := j*columns
        for i in columns:
            var k := row+i
            grain[k] = Vector2(float(i)/slices,float(j)/bands)
            if j==0:
                faces[k] = axis.z
                continue
            var east := shell[row+(i+1)%slices]-shell[row+(i+slices-1)%slices]
            var along := shell[k+columns if j<bands else k]-shell[k-columns]
            faces[k] = along.cross(east).normalized()
    for j in range(1,bands+1):
        for i in slices:
            var a := j*columns+i
            var b := a-columns
            var tangent := (shell[a+1]-shell[a]).normalized()
            _shard(shell,faces,grain,tangent,a,b,a+1)
            if j>1: _shard(shell,faces,grain,tangent,b,b+1,a+1)

func _shard(shell: PackedVector3Array, faces: PackedVector3Array, grain: PackedVector2Array,
        t: Vector3, a: int, b: int, c: int) -> void:
    var n := (shell[c]-shell[a]).cross(shell[b]-shell[a]).normalized()
    var blend := lerpf(0.39,0.82,smoothstep(0.23,0.64,grain[c].y))
    for i: int in [a,b,c]:
        var normal_at := n.lerp(faces[i],blend).normalized()
        cut.put(shell[i],normal_at,t,Cut.Face.SECTION,grain[i],grain[i].y,density)
