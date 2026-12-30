## The two freshly separated halves share the same break. Sample the
## positive's outer envelope in fracture coordinates, then reverse both
## the lateral axis and the height to open the counterpiece like a book.
extends RefCounted

const Bed = preload("res://scripts/astra/trilobite_bed.gd")
const Testa = preload("res://scripts/astra/trilobite_mesh.gd")
const NX := 108
const NY := 174
const STRIDE := NX+1
var positive := Bed.new()
var negative := Bed.new()
var axis := Vector2.ZERO
var pin := []
var relief := PackedFloat32Array()

func place(rng: RandomNumberGenerator, shell: Testa, host: int, width: float, breadth: float) -> void:
    positive.configure(rng,host)
    negative.configure(rng,host)
    negative.grain = positive.grain
    negative.strike = Vector2(-positive.strike.x,positive.strike.y)
    negative.core = true
    axis = Vector2(1.14*width,1.78)*lerpf(1.0,breadth,0.51)
    var seam := Basis(Vector3.BACK,rng.randf_range(-0.15,0.15))
    var tilt := rng.randf_range(0.048,0.164)
    var shift := Vector3(axis.x*1.10+0.062,rng.randf_range(-0.108,0.108),0.0)
    positive.pose = Transform3D(seam*Basis(Vector3.UP,tilt),-(seam*shift))
    negative.pose = Transform3D(seam*Basis(Vector3.UP,-tilt),seam*shift)
    shell.pose = positive.pose*Transform3D(Basis.IDENTITY,Vector3(0,0,-0.01))

# The imprint is a sampled surface, not another shell. Keep the highest
# intersection at each grid point, including broken tips, eyes and grains.
func envelope(skin: Testa) -> void:
    relief.resize(STRIDE*(NY+1))
    relief.fill(-1.0)
    var raster := Transform3D(Basis.from_scale(Vector3(0.5*NX/axis.x,0.5*NY/axis.y,1)),Vector3(0.5*NX,0.5*NY,0))
    var points := (raster*positive.pose.affine_inverse())*skin.p
    var ix := skin.ix
    for i in range(0,ix.size(),3):
        var a := points[ix[i]]
        var b := points[ix[i+2]]
        var c := points[ix[i+1]]
        var u := b-a
        var v := c-a
        var area := u.x*v.y-u.y*v.x
        if area<=0.00001: continue
        var x0 := maxi(0,ceili(minf(a.x,minf(b.x,c.x))))
        var x1 := mini(NX,floori(maxf(a.x,maxf(b.x,c.x))))
        if x1<x0: continue
        var y0 := maxi(0,ceili(minf(a.y,minf(b.y,c.y))))
        var y1 := mini(NY,floori(maxf(a.y,maxf(b.y,c.y))))
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):
                var p := (x-a.x)*v.y-(y-a.y)*v.x
                var q := (y-a.y)*u.x-(x-a.x)*u.y
                if minf(p,q)<-0.0001 or p+q>area+0.0001: continue
                var k := y*STRIDE+x
                relief[k] = maxf(relief[k],a.z+(p*u.z+q*v.z)/area)

func sculpt(root: Node3D, skin: Testa) -> void:
    envelope(skin)
    half(positive,false)
    half(negative,true)
    positive.emit(root,skin,"Nodule")
    negative.emit(root,skin,"Counterpart")
    root.set_meta("positive",positive.pose.origin)
    root.set_meta("negative",negative.pose.origin)
    var k := (NY/2+12)*STRIDE+NX/2
    pin = [negative.rock.p[k],negative.rock.n[k]]

# The grid remains Cartesian under the specimen. Only the outside corners
# curve into the rough rind. Use one field for the two complementary lips.
func half(bed: Bed, inverse: bool) -> void:
    var mesh := bed.rock
    mesh.pose = bed.pose
    var sign_x := -1.0 if inverse else 1.0
    var step := 1 if inverse else 3
    var w := NX/step
    var h := NY/step
    var rim := PackedVector3Array()
    for j in h+1:
        for i in w+1:
            var u := Vector2(i*2.0/w-1.0,j*2.0/h-1.0)
            var r := maxf(absf(u.x),absf(u.y))
            var rho := u.length()
            var v := u*axis
            if rho>0.83:
                v *= (0.83+(rho-0.83)*0.17/(rho/r-0.83))/rho
            v *= 1.0+smoothstep(0.75,1.0,r)*(0.058*positive.rough(v,2.1)+0.029*positive.rough(v,9.3))
            var stone := positive.front(v)
            var z := stone
            var clay := 0.0
            if inverse:
                var raster := (v/axis+Vector2.ONE)*Vector2(NX*0.5,NY*0.5)
                var height := relief[clampi(roundi(raster.y),0,NY)*STRIDE+clampi(roundi(raster.x),0,NX)]
                clay = smoothstep(0.003,0.067,height-stone)
                z = -maxf(stone,height)
            var shade := 0.94-clay*0.17+0.07*positive.rough(v,8.0)
            var streak := 0.38+0.56*positive.rough(v,1.45)+0.39*clay
            mesh.add(Vector3(v.x*sign_x,v.y,z),Color(shade,streak,0.0 if inverse else 1.0,0.0))
    mesh.patch(w+1,h+1,inverse)
    # Walk clockwise around the fracture. All shared vertices coincide
    # with the first rind row, which has its own normals for the fresh edge.
    var undo := bed.pose.affine_inverse()
    for i in w: rim.append(undo*mesh.p[h*(w+1)+i])
    for j in h: rim.append(undo*mesh.p[(h-j)*(w+1)+w])
    for i in w: rim.append(undo*mesh.p[w-i])
    for j in h: rim.append(undo*mesh.p[j*(w+1)])
    # Fade the fracture's serrations into a rounded cortex. Sampling the
    # roughness at the projected position keeps ridges local to the rock,
    # including near the pole where all radial sections meet.
    const ANGLES := [0.0,0.064,0.095,0.16,0.24,0.35,0.47,0.59,0.71,0.83,0.95,1.07,1.18,1.28,1.37,1.45,1.51,1.55]
    for j in ANGLES.size():
        var theta: float = ANGLES[j]
        var lip := 1.0-smoothstep(0.06,0.69,theta)
        var fall := sin(theta)
        var offset := Vector2(2.31 if inverse else -2.31,fall*0.67)
        for point in rim:
            var edge := Vector2(point.x,point.y)
            var round_edge := (edge/axis).normalized()*axis
            var uv := round_edge.lerp(edge,lip)*cos(theta)
            var wobble := bed.rough(uv+offset,1.61)
            var outer := 1.0+sin(theta*2.0)*(0.074+0.081*wobble)
            if j==2: outer*=0.986
            var at := uv*outer
            var depth := (0.712+cos(theta)*0.107*wobble)*fall
            var z := point.z*lip-depth
            var shade := 0.68+0.18*wobble if j!=2 else 0.41
            mesh.add(Vector3(at.x,at.y,z),Color(shade,0.56+wobble*0.46,0.0,0.82))
    mesh.patch(rim.size(),ANGLES.size(),inverse,true)
    var center := mesh.p.size()
    mesh.add(Vector3(0,0,-0.712),Color(0.68,0.56,0.0,0.82))
    mesh.n.append(-bed.pose.basis.z)
    for i in rim.size():
        var a := center-rim.size()+i
        var b := center-rim.size()+(i+1)%rim.size()
        mesh.ix.append(center)
        mesh.ix.append(a if inverse else b)
        mesh.ix.append(b if inverse else a)
