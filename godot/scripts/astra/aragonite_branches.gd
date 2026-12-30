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

# Lower the individual ribs into the jointed rock. If a ridge stops at
# a ledge, draw its toe in towards the socket before sinking it.
func _embed(p: Vector3,socket: Vector3) -> Vector3:
    var vertical := host.frame.y
    for attempt in 8:
        var local := host.frame.transposed()*p
        var seat := host.sample(local.x/host.dim.x,local.z/host.dim.z)
        if seat.is_finite():
            var drop := (p-seat).dot(vertical)
            if drop<0.24: return p-vertical*maxf(0.0,drop+0.062)
        p=p.lerp(socket,0.27)
    return p-vertical*0.042

func _skin(path: PackedVector3Array,radii: PackedFloat32Array,sides: int,start_age: float,rooted := false) -> void:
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
            if rooted and k==0: b=_embed(b,p)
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
    # A vigorous tip flares into a broad fan of intergrown tablets.
    # Small forks still end in a brush of fine needles.
    var flare := smoothstep(0.044,0.11,r) if terminal else 0.0
    angle=lerpf(angle,0.96+angle*0.43,flare)
    scale_v=lerpf(scale_v,1.0,flare*0.71)
    for i in count:
        var a := 2.40*i+_r(-0.18,0.16)
        var radial := frame.x*cos(a)+frame.z*sin(a)
        var span := angle*sqrt(float(i)/count)
        var dir := (frame.y*cos(span)+radial*sin(span)).normalized()
        var size := r*_r(1.58,4.21)*scale_v*(1.40 if terminal else 1.0)
        var style := Prism.HAIR if i%3==0 else (Prism.LANCE if i%2!=1 else Prism.SPAR)
        var width := minf(0.29*size,r*_r(0.29,0.69))
        if flare>0.0:
            size*=1.0+flare*(0.17-0.12*span)
            if i%3==1:
                width=minf(size*0.31,width*(1.0+flare*0.62))
                if width>0.058: style=Prism.TWIN
        # Thin forks can carry only a few distinct needles at card size.
        # Preserve the larger corollas and the branch random stream.
        if (r<0.043 and i%2==1) or (not terminal and i>=5): continue
        growth.grow(base+radial*0.21*r,dir,size,width,a,style,age*(1.0-0.49*flare))

# Integrate the tip direction in a slightly precessing plane. Main arms
# arch back towards the light. Daughter arms can turn through a half loop.
func _fork(start: Vector3,axis: Vector3,pivot: Vector3,length: float,radius: float,
        turn: float,arch: float,order: int,start_age: float,rooted := false) -> PackedVector3Array:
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
        if order==0 and k%3==0:
            _joint(p,width*1.14)
            growth.shade_link(path[maxi(0,k-2)],p,width*1.12)
    _skin(path,widths,24 if order==0 else 14,start_age,rooted)
    var last := (path[-1]-path[-2]).normalized()
    var head := clampf(widths[-1]+_r(0.004,0.021),0.026,0.072)
    if order==0:
        head=clampf(head*1.52,0.068,0.112)
    elif order==1:
        head=minf(head*1.15,0.077)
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
        if i>=[9,5,2][order]: continue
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
            if j>1 or (order>0 and j>0) or (order==2 and k%2==0): continue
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
    var r := _r(0.133,0.189)
    main_plane=(frame*Vector3(_r(-0.31,0.24),0.0,hand)).normalized()
    var leader := _fork(main,frame*Vector3(tilt,1,-0.13),main_plane,
            length,r,_r(1.47,2.65),_r(-1.06,-0.42),0,0.0,true)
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
            length*_r(0.39,0.66),r*0.49,_r(1.08,2.02),_r(-0.66,0.04),1,0.2,true)

func finish(parent: Node3D,glass: ShaderMaterial) -> void:
    var mat := ShaderMaterial.new()
    mat.shader=load("res://shaders/astra/aragonite_pearl.gdshader")
    mat.set_shader_parameter("wear",growth.damage)
    for key in ["striae","cloud","pearl","core_tint","phase"]:
        mat.set_shader_parameter(key,glass.get_shader_parameter(key))
    var joints := shade.duplicate()
    joints.resize(MAX_CONTACT)
    mat.set_shader_parameter("joints",joints)
    body.finish(parent,"IronFlowers",mat,"crystal")

# The outside of a helictite breaks into lances. Along the inside
# several generations of ribs turn with the lip, preserving a hollow.
func crest() -> void:
    var sprays = preload("res://scripts/astra/aragonite_sprays.gd").new(rng.randi(),growth,host,hand)
    var frame := host.frame*Basis(Vector3.UP,_r(-0.31,0.28))
    var start := host.seat(hand*_r(-0.58,-0.28),_r(-0.21,0.07),0.46)
    var lift := _r(0.82,1.09)
    var span := _r(0.78,1.27)
    var tail := _r(0.43,1.0)
    var width := _r(0.16,0.26)
    var path := PackedVector3Array()
    var radii := PackedFloat32Array()
    var steps := 34
    var inclination := _r(-0.23,0.19)
    var depth := _r(-0.23,0.28)
    var twist := _r(0.38,1.05)
    var stem := Vector3.ZERO
    var top := Vector3(0.82,1.67,depth)
    var lip := Vector3(1.39,0.94,-depth)
    var curl := Vector3(0.88,0.87,depth*0.52)
    var elbow := _r(-0.59,0.08)
    for k in steps+1:
        var t := (k/float(steps))*(0.75+0.25*tail)
        var v: Vector3
        if t<0.49:
            v=stem.bezier_interpolate(Vector3(elbow,0.49,depth),
                    Vector3(-0.03,1.71,-depth),top,t/0.49)
        elif t<0.78:
            v=top.bezier_interpolate(Vector3(1.31,1.65,depth),
                    Vector3(1.58,1.26,-depth*0.77),lip,(t-0.49)/0.29)
        else:
            v=lip.bezier_interpolate(Vector3(1.24,0.68,-depth*0.88),
                    Vector3(0.98,0.64,depth*0.57),curl,(t-0.78)/0.22)
        var p := Vector3(hand*(v.x*span+v.y*inclination),v.y*lift-0.061,v.z)
        path.append(start+frame*p)
        radii.append(width*lerpf(1.0,0.137,t)*(1.0+0.074*sin(t*24)))
    _skin(path,radii,24,0.0,true)
    tip=path[-2]
    direction=path[-1]-path[-2]
    heart=path[11]
    for k in range(1,steps,2):
        _joint(path[k],radii[k]*1.18)
        growth.shade_link(path[k-1],path[k+1],radii[k]*1.25)
    var count := rng.randi_range(7,11)
    for rank in count:
        var arm := PackedVector3Array()
        var sizes := PackedFloat32Array()
        var phi := TAU*rank/count+_r(-0.16,0.15)
        var limit := rng.randi_range(17,35)
        var shift := _r(0.72,1.32)
        var breadth := _r(0.24,0.49)
        for k in limit:
            var t := float(k)/steps
            var tangent := (path[mini(k+1,steps)]-path[maxi(k-1,0)]).normalized()
            var radial := frame.z.cross(tangent).normalized()*hand
            var angle := phi+sin(6*t+rank)*twist*0.59
            var v := radial*cos(angle)+frame.z*sin(angle)*1.46
            var p := path[k]+v*radii[k]*shift*minf(1.0,0.32+0.34*k)
            arm.append(p)
            sizes.append(radii[k]*breadth)
        _skin(arm,sizes,8,0.03,true)
        var d := (arm[-1]-arm[-2]).normalized()
        _blossom(arm[-1],d,sizes[-1],0.7)
    for k in range(1,steps):
        var t := float(k)/steps
        var outward := (path[k+1]-path[k-1]).normalized()
        var flank := frame.z.cross(outward).normalized()*hand
        var reach := (0.25+0.88*pow(1.0-t,1.49)+0.28*sin(PI*t))*_r(0.72,1.24)
        if k<5: reach*=0.69
        if k>23: reach*=0.59
        var r := radii[k]
        var splay := 0.34+0.44*sin(PI*t)+_r(-0.22,0.29)
        for j in (3 if k<23 else 2):
            var angle := (j-1)*0.66+_r(-0.37,0.35)
            var across := flank*cos(angle)+frame.z*sin(angle)
            var dir := (outward+across*splay).normalized()
            var p := path[k]+across*r*0.58
            var h := reach*_r(0.59,1.09)
            var rad := h*_r(0.057,0.123)
            if j==1 or (k<22 and k%2==0):
                sprays.sheaf(p,dir,h,rad,rng.randi_range(3,8),_r(0.092,0.23),t*0.47)
            else:
                growth.grow(p,dir,h,rad,angle+twist,Prism.LANCE,t*0.24)
        # Across the front and back of the curling bundle, short hexagonal
        # terminations show the succession of growth around the arc.
        for j in 9:
            var a := j*2.39+_r(-0.25,0.25)
            var across := flank*cos(a)+frame.z*sin(a)
            var dir := (outward+across*_r(0.24,0.83)).normalized()
            var h := r*_r(1.22,3.37)
            var root := path[k]+r*across*0.73
            growth.grow(root,dir,h,h*_r(0.084,0.19),a,Prism.SPAR,t*0.6)
    _blossom(path[-1],direction.normalized(),0.05,0.6,true)
    var mark := host.seat(hand*_r(0.31,0.58),0.21,0.26)
    sprays.bouquet(mark,Vector3(-hand*0.51,0.81,0.03),_r(0.34,0.53),23,1.16)
    sprays.bouquet(host.seat(-hand*0.58,0.19,0.25),Vector3(-hand*0.86,0.59,0.37),_r(0.39,0.76),17,0.98)
