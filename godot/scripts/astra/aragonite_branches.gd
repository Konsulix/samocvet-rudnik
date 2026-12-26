## Curved, coalescing bundles of fibres. The cross-section twists with
## the advancing tip. Each fork begins inside a parent section.
extends RefCounted

const Batch := preload("res://scripts/astra/batch.gd")
const Prism := preload("res://scripts/astra/aragonite_prisms.gd")
const Bed := preload("res://scripts/astra/aragonite_bed.gd")
const MAX_CONTACT := 28

var rng := RandomNumberGenerator.new()
var host: Bed
var growth: Prism
var body := Batch.new()
var shade := PackedVector4Array()
var tip := Vector3.ZERO
var heart := Vector3.ZERO
var direction := Vector3.UP
var hand: float
var main_plane: Vector3

func _init(sd: int,spines: Prism,bed: Bed,sense: float) -> void:
    rng.seed = sd ^ 0x7bfc169
    host=bed
    growth=spines
    hand=sense

func _r(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func _joint(p: Vector3,r: float) -> void:
    if shade.size()<MAX_CONTACT: shade.append(Vector4(p.x,p.y,p.z,r))

func _corner(a: Vector3,b: Vector3,c: Vector3,na: Vector3,nb: Vector3,nc: Vector3,
        ca: Color,cb: Color,cc: Color,u: Vector2,v: Vector2,w: Vector2) -> void:
    var n := (b-a).cross(c-a).normalized()
    body.vertex(a,(na+n*0.99).normalized(),ca,u)
    body.vertex(c,(nc+n*0.99).normalized(),cc,w)
    body.vertex(b,(nb+n*0.99).normalized(),cb,v)

func _skin(path: PackedVector3Array,radii: PackedFloat32Array,sides: int,start_age: float) -> void:
    var last := PackedVector3Array()
    var last_n := PackedVector3Array()
    var last_c := PackedColorArray()
    var right := Prism.basis(path[1]-path[0],_r(0,TAU)).x
    var line := _r(0.0,1.0)
    var phase := _r(0,TAU)
    var twist := _r(-0.74,0.83)
    var relief := _r(0.056,0.169)
    var flutes := PackedFloat32Array()
    for j in sides:
        flutes.append(_r(0.99,1.21) if j%2==0 else _r(0.68,0.91))
    for k in path.size():
        var row := PackedVector3Array()
        var ns := PackedVector3Array()
        var shades := PackedColorArray()
        var p := path[k]
        var t := float(k)/(path.size()-1)
        var along := (path[mini(k+1,path.size()-1)]-path[maxi(k-1,0)]).normalized()
        right=(right-along*right.dot(along)).normalized()
        var lateral := right.cross(along)
        var now := line
        if k>0: now+=p.distance_to(path[k-1])/max(0.06,5.0*radii[k])
        for j in sides:
            var a := TAU*j/sides+twist*t+0.12*sin(5.0*t+phase)
            var radial := right*cos(a)+lateral*sin(a)
            var size := flutes[j]+relief*sin(3.0*a+t*7.0)+_r(-0.049,0.049)
            var b := p+radial*radii[k]*size
            var age := lerpf(start_age,1.0,t)
            var taper := 0.095 if k<path.size()-1 else 0.52
            row.append(b)
            ns.append((radial+along*taper).normalized())
            shades.append(Color(age,0.67+1.12*(flutes[j]-1.0),clampf(radii[k]*6.0,0,1),1))
        for j in sides:
            var a := j-1
            var u := float(j)/sides
            var v := u+1.0/sides
            var uv := Vector2(u,now)
            var end_uv := Vector2(v,now)
            if k==0 or k==path.size()-1:
                var normal := along if k>0 else -along
                body.triangle(p,row[a],row[j],normal,shades[j],uv)
            if k==0: continue
            _corner(last[a],row[a],row[j],last_n[a],ns[a],ns[j],
                    last_c[a],shades[a],shades[j],Vector2(u,line),uv,end_uv)
            _corner(last[a],row[j],last[j],last_n[a],ns[j],last_n[j],
                    last_c[a],shades[j],last_c[j],Vector2(u,line),end_uv,Vector2(v,line))
        line=now
        last=row
        last_n=ns
        last_c=shades

func _blossom(p: Vector3,d: Vector3,r: float,age: float,terminal := false) -> void:
    var frame := Prism.basis(d,_r(0.0,TAU))
    var base := p-frame.y*r*0.46
    var count := rng.randi_range(10,21) if terminal else rng.randi_range(4,8)
    var angle := _r(0.37,1.18)
    var scale_v := _r(0.69,1.21)
    for i in count:
        var a := 2.40*i+_r(-0.18,0.16)
        var radial := frame.x*cos(a)+frame.z*sin(a)
        var span := angle*sqrt(float(i)/count)
        var dir := (frame.y*cos(span)+radial*sin(span)).normalized()
        var size := r*_r(1.58,4.21)*scale_v*(1.40 if terminal else 1.0)
        var style := Prism.HAIR if i%3==0 else (Prism.LANCE if i%2!=1 else Prism.SPAR)
        var width := minf(0.29*size,r*_r(0.29,0.69))
        growth.grow(base+radial*0.21*r,dir,size,width,a,style,age)

# Integrate the tip direction in a slightly precessing plane. Main arms
# arch back towards the light. Daughter arms can turn through a half loop.
func _fork(start: Vector3,axis: Vector3,pivot: Vector3,length: float,radius: float,
        turn: float,arch: float,order: int,start_age: float) -> PackedVector3Array:
    var path := PackedVector3Array([start])
    var widths := PackedFloat32Array([radius])
    var steps := 19 if order==0 else (11 if order==1 else 7)
    var offset := _r(0,TAU)
    var twist := _r(-0.39,0.39)
    var phase := _r(1.68,3.83)
    var wave := _r(-0.36,0.33)
    var taper := _r(0.31,0.51) if order==0 else _r(0.38,0.76)
    var forward := axis.normalized()
    var normal := (pivot-forward*forward.dot(pivot)).normalized()
    for k in steps:
        var t := (k+1.0)/steps
        var angle := turn*t*t+arch*sin(t*PI)+0.089*sin(9.0*t+offset)
        var spin := normal.rotated(forward,twist*t)
        var along := forward.rotated(spin,angle)
        along=(along+spin*wave*sin(t*phase)).normalized()
        var p := path[-1]+along*length/steps*_r(0.87,1.12)
        var width := radius*lerpf(1.0,taper,t)*(1.0+0.079*sin(t*18.0+offset))
        path.append(p)
        widths.append(width)
        if order==0 and k%3==0: _joint(p,width*1.14)
    _skin(path,widths,24 if order==0 else 14,start_age)
    var last := (path[-1]-path[-2]).normalized()
    var head := clampf(widths[-1]+_r(0.004,0.021),0.026,0.072)
    _blossom(path[-1],last,head,0.53,true)
    var seam := Prism.basis(last,offset)
    var base := path[-3]
    for i in (15 if order<=1 else 6):
        var a := i*2.39
        var across := seam.x*cos(a)+seam.z*sin(a)
        var foot := base+across*widths[-3]*0.55
        var target := path[-1]+across*head*_r(0.64,1.36)+last*head*_r(0.43,2.21)
        var v := target-foot
        var r := minf(0.22*v.length(),head*_r(0.16,0.38))
        growth.grow(foot,v.normalized(),v.length(),r,a,Prism.SPAR,0.64)
    for k in range(1,steps):
        var t := float(k)/steps
        var along := (path[k+1]-path[k-1]).normalized()
        var across := Prism.basis(along,k*2.39+offset).x
        var edge := path[k]+across*widths[k]*0.61
        var v := (along*_r(1.19,3.8)+across).normalized()
        # Shingled laths grow nearly parallel to a bundle, opening
        # outwards where a new head can nucleate.
        for j in rng.randi_range(2,4):
            var dir := (v+across.cross(along)*_r(-0.38,0.38)).normalized()
            var r := widths[k]*_r(0.17,0.35)
            var size := widths[k]*_r(1.25,2.74)
            var kind := Prism.SPAR if j%2==0 else Prism.HAIR
            growth.grow(edge,dir,size,r,offset+0.11*j,kind,0.38+0.32*t)
        if order<=1 and rng.randf()<0.16+0.24*t: _blossom(edge,v,widths[k]*0.64,0.67)
    if order>=2: return path
    var twigs := rng.randi_range(3,5) if order==0 else rng.randi_range(1,2)
    for i in twigs:
        var t := (i+_r(0.42,0.96))/twigs*0.76+0.087
        var k := clampi(roundi(t*steps),1,steps-1)
        var along := (path[k+1]-path[k-1]).normalized()
        var side := normal.cross(along).normalized()*(-1.0 if i%2 else 1.0)
        side=side.rotated(along,_r(-0.94,1.04))
        var child := (along*_r(0.14,0.91)+side+host.frame.y*0.33).normalized()
        var bend := child.cross(along+host.frame.y*0.42).normalized()
        var size := length*_r(0.36,0.61)*(1.03-0.42*t)
        var r := minf(0.19*size,widths[k]*_r(0.47,0.79))
        var curl := _r(-1.53,2.41)
        _fork(path[k],child,bend,size,r,curl,_r(0.14,1.14),order+1,0.44+order*0.23)
    return path

func flower() -> void:
    var frame := host.frame
    var pos := host.seat(hand*_r(-0.27,0.14),_r(-0.18,0.04),0.38)
    var main := pos-frame.y*0.068
    var tilt := _r(-0.34,0.25)
    var length := _r(1.76,2.27)
    var r := _r(0.119,0.177)
    main_plane=(frame*Vector3(_r(-0.31,0.24),0.0,hand)).normalized()
    var leader := _fork(main,frame*Vector3(tilt,1,-0.13),main_plane,
            length,r,_r(1.47,2.65),_r(-1.06,-0.42),0,0.0)
    tip=leader[-1]
    direction=(leader[-1]-leader[-2]).normalized()
    heart=leader[7]
    for i in 2:
        var w := hand if i==0 else -hand
        var root := leader[i+2]
        var d := frame*Vector3(w*_r(1.13,1.74),_r(0.46,1.16),_r(-0.42,0.64))
        var plane := frame*Vector3(_r(-0.31,0.31),_r(-0.22,0.18),w)
        var h := length*_r(0.59,0.86)
        _fork(root,d,plane,h,r*_r(0.54,0.83),_r(-0.87,1.38),_r(0.43,1.27),0,0.09)
    var p := host.seat(hand*_r(0.25,0.52),_r(0.12,0.29),0.19)
    _fork(p-frame.y*0.04,frame*Vector3(hand*0.61,0.94,0.47),main_plane,
            length*_r(0.39,0.66),r*0.49,_r(1.08,2.02),_r(-0.66,0.04),1,0.2)

func finish(parent: Node3D,glass: ShaderMaterial) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite_pearl.gdshader")
    for key in ["striae","cloud","pearl","core_tint","phase","wear"]:
        mat.set_shader_parameter(key,glass.get_shader_parameter(key))
    var joints := shade.duplicate()
    joints.resize(MAX_CONTACT)
    mat.set_shader_parameter("joints",joints)
    body.finish(parent,"IronFlowers",mat,"crystal")
