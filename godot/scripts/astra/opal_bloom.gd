## A percussion bulb whose conchoidal fractures have opened like a rose.
## Each scar has two sides and a chipped cutting edge, still joined to
## the neighbouring cups at the heel. One surface and one depth atlas.
extends RefCounted

const Surface := preload("res://scripts/astra/opal_surface.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const Rock := preload("res://scripts/astra/opal_rock.gd")
const TILES := 4
const SIZE := TILES*Relief.SIDE
const SPAN := 1.48

var skin := Surface.new()
var inverse: Array[Transform3D] = []
var dimensions := PackedVector3Array()
var bends := PackedVector3Array()
var atlas := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGF)
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var axis_x := PackedVector4Array()
var axis_y := PackedVector4Array()
var axis_z := PackedVector4Array()
var frame: Transform3D
var phase: float
var rise: float
var hand: float
var cleft: float
var count: int
var specimen: Node3D

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x64835563
    relief.seed=rng.randi()
    relief.frequency=2.83
    relief.fractal_octaves=4
    relief.fractal_gain=0.46
    phase=rng.randf()*TAU
    rise=rng.randf_range(-0.15,0.12)
    hand=-1.0 if rng.randf()<0.5 else 1.0
    cleft=rng.randf_range(0.08,0.32)
    count=rng.randi_range(5,7)
    var tilt := rng.randf_range(-0.41,-0.13)
    var side := rng.randf_range(-0.26,0.26)
    var roll := rng.randf_range(-0.61,0.61)
    frame=Transform3D(Basis(Vector3.BACK,roll)*Basis(Vector3.UP,side)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)

func bind_cup(cup: Surface, mount: Transform3D) -> void:
    var tile := axis_x.size()
    inverse.append(mount.affine_inverse())
    var offset := skin.points.size()
    for i in cup.points.size():
        var colour := cup.ink[i]
        colour.a=float(tile)/255
        skin.point(mount*cup.points[i],colour,cup.coords[i])
    for i in cup.indices:
        skin.indices.append(offset+i)
    var x := mount.basis.x
    var y := mount.basis.y
    var z := mount.basis.z
    axis_x.append(Vector4(x.x,x.y,x.z,mount.origin.x))
    axis_y.append(Vector4(y.x,y.y,y.z,mount.origin.y))
    axis_z.append(Vector4(z.x,z.y,z.z,mount.origin.z))
    # Rasterise in the cup's own frame. Overlapping rims must never
    # truncate each other's optical paths or lend each other their backs.
    var chart := Relief.new()
    var scale := 2.0*Relief.EXTENT/SPAN
    chart.add(cup,Transform3D(Basis.IDENTITY.scaled(Vector3(scale,scale,1)),Vector3.ZERO))
    var depth := Image.create_from_data(Relief.SIDE,Relief.SIDE,false,Image.FORMAT_RGF,chart.data.to_byte_array())
    var cell := Vector2i(tile%TILES,floori(float(tile)/TILES))
    atlas.blit_rect(depth,Rect2i(0,0,Relief.SIDE,Relief.SIDE),cell*Relief.SIDE)

func chip(layer: int, angle: float, lift: float, extent: float, spread: float) -> void:
    var cup := Surface.new()
    cup.sphere(26-3*layer)
    var wide := extent*spread
    var thick := rng.randf_range(0.126,0.172)*extent
    var hollow := rng.randf_range(0.25,0.47)*wide
    var curl := rng.randf_range(0.061,0.143)*extent
    if layer==2:
        # The last lips meet at their heels. A full-size curve here
        # would drive their cutting edges through one another.
        curl*=0.54
        hollow*=0.71
        wide*=0.83
        thick*=0.90
    var rake := rng.randf_range(-0.17,0.19)
    var edge := rng.randf_range(0.72,0.95)
    var bevel := rng.randf_range(-0.71,0.71)
    var break_at := rng.randf_range(-0.69,0.71)
    var depth := rng.randf_range(0.056,0.164)
    var bed := rng.randf_range(-0.075,0.039)
    var origin := rng.randf()*TAU
    for i in cup.points.size():
        var v := cup.points[i]
        var large := relief.get_noise_3d(v.x,v.y,origin)
        var fine := relief.get_noise_3d(v.x*3.1,v.y*3.1,origin)
        var percussion := maxf(v.y+bevel*v.x,absf(v.x)-0.115*v.y)
        var ratio := minf(1.0,(edge+0.046*large)/maxf(0.1,percussion))
        var spur := (1.0-smoothstep(0.0,0.24,absf(v.x-break_at)))*smoothstep(0.32,0.85,v.y)
        var lost := depth*spur
        var polished := smoothstep(0.75,0.98,ratio)
        var a := ratio*(1.0+0.052*large+0.023*fine)-lost
        var t := 0.5+0.5*a*v.y
        var w := a*v.x*(0.59+0.76*t)
        var x := wide*(w+rake*t*t)
        var y := extent*(t-0.5)
        # A shell fracture bends in two directions. Steps and hackle
        # run across the flake from its bulb of percussion, not along it.
        var ring := sqrt(t*t+0.28*w*w)+0.012*large
        var rim := smoothstep(0.49,0.93,1.0-absf(v.z))
        var scallop := sin(31.0*ring+origin+2.9*large)
        var bowl := hollow*w*w+curl*4.0*t*(1.0-t)
        var flex := (0.016*large+0.002*fine+0.003*scallop)*extent
        var z := bowl+flex+v.z*thick*(1.28-0.54*t)
        var crack := maxf(1.0-polished,smoothstep(0.0,0.081,lost))
        var wear := clampf(0.24+0.34*large+0.23*fine+0.43*rim*crack,0,1)
        var heel := 1.0-smoothstep(0.07,0.47,t)
        var shadow := 0.21+0.79*smoothstep(0.16,0.84,t)
        var outer := smoothstep(0.36,0.99,t) if layer==0 else 0.0
        var crust := outer*(1.0-smoothstep(-0.74,0.67,v.z))
        var dirt := -0.28+0.37*heel+0.23*rim+0.21*rim*crack+bed+0.19*large+0.44*crust
        z+=0.018*(fine+large)*crust
        cup.points[i]=Vector3(x,y,z)
        cup.ink[i]=Color(shadow,wear,crack*rim,1)
        cup.coords[i]=Vector2(dirt,ring)
    var radial := Vector3(cos(angle),sin(angle),0)
    var x_axis := Vector3(radial.y,-radial.x,0)
    var y_axis := radial*cos(lift)+Vector3.BACK*sin(lift)
    var twist := hand*rng.randf_range(0.11,0.34)
    var axes := Basis(x_axis,y_axis,x_axis.cross(y_axis))*Basis(Vector3.UP,twist)
    var pivot := Vector3(0,0,-0.19+0.12*layer)+radial*(0.085-0.014*layer)
    dimensions.append(Vector3(wide,extent,thick))
    bends.append(Vector3(hollow,curl,rake))
    # Damage is traced in the same cup coordinates as its depth tile.
    if layer==0: cup.break_edge(specimen,Vector3(0.45,1.0,0.22))
    bind_cup(cup,Transform3D(axes,pivot+0.5*extent*y_axis))

func open() -> void:
    for layer in 3:
        var n := count if layer==0 else (5 if layer==1 else 3)
        var offset := phase+0.52*layer
        for i in n:
            var azimuth := offset+TAU*(i+rng.randf_range(-0.088,0.088))/n
            var bend := cos(azimuth-phase)
            var lift := 0.34+layer*0.446+rise+0.163*bend+rng.randf_range(-0.143,0.15)
            if layer==2: lift=clampf(1.194+0.44*(lift-1.22),1.04,1.286)
            var extent := (1.0-layer*0.217)*rng.randf_range(0.89,1.16)
            extent*=1.0-cleft*maxf(0.0,-bend)
            var spread := 0.406*6.0/n*rng.randf_range(0.93,1.19)
            chip(layer,azimuth,lift,extent,spread)
    # A crescent of crushed silica behind the youngest chips.
    var bulb := Surface.new()
    bulb.sphere(25)
    for i in bulb.points.size():
        var v := bulb.points[i]
        var crag := relief.get_noise_3dv(v)
        var r := minf(1.0,0.67/maxf(0.1,absf(v.y+0.32*v.x)))
        var p := v*Vector3(0.204,0.129,0.232)*(r+0.194*crag)
        p.y+=2.46*p.x*p.x
        p.z+=0.061*crag-0.11*exp(-v.x*v.x*9.1)*maxf(0,v.z)
        bulb.points[i]=p
        bulb.ink[i]=Color(0.74,0.39,0.17,1)
        bulb.coords[i]=Vector2(-0.15+0.183*crag,0.17*v.y)
    bind_cup(bulb,Transform3D(Basis(Vector3.BACK,phase),Vector3(0,0,0.276)))
    skin.smooth()

# Integrate the shade of nearby conchoids once, at build time. Their
# coarse paraboloids include both the longitudinal and transverse bend.
func interstices(mesh: Surface, bed: bool) -> void:
    for i in mesh.points.size():
        var colour := mesh.ink[i]
        var self_id := -1 if bed else roundi(255.0*colour.a)
        var at := mesh.points[i]+mesh.normals[i]*0.027
        var distance := 0.145
        var shade := 0.0
        for j in dimensions.size():
            if j==self_id: continue
            var p := inverse[j]*at
            var size := dimensions[j]
            if absf(p.x)>size.x*1.52 or absf(p.y)>size.y*0.73 or p.z<-0.21 or p.z>0.54: continue
            var bend := bends[j]
            var t := clampf(0.5+p.y/size.y,0.01,0.99)
            var w := p.x/size.x-bend.z*t*t
            var height := bend.x*w*w+4.0*bend.y*t*(1.0-t)
            var local := Vector3(w/(0.59+0.76*t),2.0*p.y/size.y,(p.z-height)/(size.z*(1.28-0.54*t)))
            var gap := (local.length()-0.97)*size.z
            distance=minf(distance,gap)
            shade+=1.0-smoothstep(-0.02,0.174,gap)
        var edge := smoothstep(-0.033,0.084,distance)
        if bed:
            # The ironstone shader already shadows the line of contact.
            # Keep some reflected light under the overhanging lips.
            colour.r*=(0.58+0.42*edge)/(1.0+0.14*shade)
            mesh.coords[i]=Vector2(1.0 if shade<=0.0 else distance,mesh.coords[i].y)
        else:
            colour.r*=(0.29+0.71*edge)/(1.0+0.32*shade)
        mesh.ink[i]=colour

# Seek the near face in a small projected region. A 3D nearest point
# alone can fall on a second rim behind the one presented to the card.
func exposed(aim: Vector3) -> Array:
    var look := frame.basis.inverse()*Basis.from_euler(Vector3(7,3.4,0)*(PI/180.0)).inverse()*Vector3.BACK
    var best := INF
    var id := 0
    for i in skin.points.size():
        var delta := skin.points[i]-aim
        var depth := delta.dot(look)
        var score := delta.length_squared()-depth*depth-0.18*depth
        if score>=best or skin.normals[i].dot(look)<0.22: continue
        best=score
        id=i
    return [frame*skin.points[id],(frame.basis*skin.normals[id]).normalized()]

func grow(root: Node3D, sd: int, kind: int, mat: ShaderMaterial) -> Dictionary:
    specimen=root
    open()
    var base := Rock.new(sd,kind)
    var offset := Vector3(rng.randf_range(-0.165,0.146),-rng.randf_range(0.24,0.361),-0.423)
    base.block(Vector3(rng.randf_range(0.893,1.11)*Rock.margin(root),rng.randf_range(0.81,1.01),0.464),64,offset)
    base.profile()
    base.beneath(mat,Transform3D.IDENTITY)
    interstices(skin,false)
    interstices(base.skin,true)
    base.mount(root,frame)
    axis_x.resize(TILES*TILES)
    axis_y.resize(TILES*TILES)
    axis_z.resize(TILES*TILES)
    atlas.convert(Image.FORMAT_RGH)
    mat.set_shader_parameter("cup_x",axis_x)
    mat.set_shader_parameter("cup_y",axis_y)
    mat.set_shader_parameter("cup_z",axis_z)
    mat.set_shader_parameter("cup_span",SPAN)
    mat.set_shader_parameter("thickness",ImageTexture.create_from_image(atlas))
    mat.set_shader_parameter("irregular",true)
    mat.set_shader_parameter("wear",0.31)
    skin.create("Impact",mat,root,frame)
    return {
        body=exposed(Vector3(-0.61,-0.29,0.18)),
        flash=exposed(Vector3(0.49,0.48,0.22)),
        bloom=exposed(Vector3(0.0,0.02,0.52))
    }
