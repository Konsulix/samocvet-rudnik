## A torn annulus, swept down a channel. Each piece has an outer rind,
## a smooth return inside and a continuous fracture surface between them.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var pigment := PackedColorArray()
var indices := PackedInt32Array()
var centers := PackedFloat32Array()
var axes := PackedFloat32Array()
var noise := FastNoiseLite.new()
var joints := {}
var rng := RandomNumberGenerator.new()
var stones := 0

func _init(sd: int) -> void:
    rng.seed = sd ^ 0x170746
    noise.seed = int(sd & 0x7fffffff)
    noise.frequency = 1.0
    noise.fractal_octaves = 3

func vertex(p: Vector3, coat: Color, center: Vector3, ro: float, axis: Vector3, ri: float) -> void:
    verts.append(p)
    norms.append(Vector3.ZERO)
    pigment.append(coat)
    centers.append(center.x)
    centers.append(center.y)
    centers.append(center.z)
    centers.append(ro)
    axes.append(axis.x)
    axes.append(axis.y)
    axes.append(axis.z)
    axes.append(ri)

func grid(start: int, cols: int, rows: int, reverse: bool, loop := false, seam := PackedFloat32Array()) -> void:
    var sign_n := -1.0 if reverse else 1.0
    for v in rows:
        var first := start+cols*v
        for u in cols:
            var i := first+u
            var l := i-1 if u>0 else i
            var r := i+1 if u+1<cols else i
            if loop and (u==0 or u==cols-1) and verts[first].distance_squared_to(verts[first+cols-1])<1e-8:
                l = first+cols-2
                r = first+1
            var du := verts[r]-verts[l]
            var dv := verts[i+cols if v+1<rows else i]-verts[i-cols if v>0 else i]
            var n := du.cross(dv)
            norms[i] = n.normalized()*sign_n if n.length_squared()>1e-17 else Vector3.UP
            if v+1<rows and u+1<cols and (seam.is_empty() or seam[u]>0.0 or seam[u+1]>0.0):
                var a := i+1 if reverse else i+cols
                var b := i+cols if reverse else i+1
                indices.append(i)
                indices.append(a)
                indices.append(b)
                indices.append(b)
                indices.append(a)
                indices.append(i+cols+1)

func xyz(p: Vector4) -> Vector3:
    return Vector3(p.x,p.y,p.z)

# Short quadratic fillets leave the long, straight steps of the discharge.
func resample(knots: PackedVector4Array, step: float) -> PackedVector4Array:
    var line := PackedVector4Array([knots[0]])
    for i in range(1,knots.size()-1):
        var c := knots[i]
        var left := c.lerp(knots[i-1],0.23)
        var right := c.lerp(knots[i+1],0.23)
        var a := line[-1]
        var count := maxi(2,roundi(xyz(a-left).length()/step))
        for j in count: line.append(a.lerp(left,float(j+1)/count))
        count = maxi(4,roundi((xyz(left-c).length()+xyz(right-c).length())/step))
        for j in count:
            var t := float(j+1)/count
            line.append(left.lerp(c,t).lerp(c.lerp(right,t),t))
    var tip := knots[-1]
    var last := line[-1]
    var tail := maxi(2,roundi(xyz(last-tip).length()/step))
    for j in tail: line.append(last.lerp(tip,float(j+1)/tail))
    return line

func sweep(bolt: Stroke.Bolt) -> void:
    var line := resample(bolt.knots,clampf(bolt.size*0.076,0.015,0.024))
    var s := float(bolt.seed_v % 2597)*0.073
    var rows := line.size()
    var cols := clampi(roundi(bolt.size*218.0),8,71)
    var ends := bolt.cleft
    var hollow := bolt.mouth or ends.z>0.0
    var ring := PackedVector3Array()
    var bore := PackedVector3Array()
    var outer := PackedFloat32Array()
    var inner := PackedFloat32Array()
    var arc := PackedFloat32Array([0.0])
    var tangent := PackedVector3Array()
    var pivots := PackedVector3Array()
    var join: Array = joints.get(xyz(bolt.knots[0]),[])
    var light := PackedFloat32Array()
    var gape := PackedFloat32Array()
    var start := verts.size()
    for i in range(1,rows): arc.append(arc[-1]+xyz(line[i]-line[i-1]).length())
    var front := Vector3.BACK
    var main := xyz(line[-1]-line[0]).normalized()
    for i in rows:
        var c := xyz(line[i])
        var rad := line[i].w
        var span := clampi(roundi(rad/0.023),3,18)
        var across := xyz(line[mini(i+span,rows-1)]-line[maxi(i-span,0)]).normalized()
        var axis := across.lerp(main,0.17).normalized()
        front = front.slide(axis).normalized()
        if front.length_squared()<0.5: front = Vector3.RIGHT.slide(axis).normalized()
        var side := axis.cross(front)
        var run := arc[i]
        var t := run/arc[-1]
        var twist := s+run*2.7
        var offset := noise.get_noise_1d(twist)
        c += rad*0.084*(front*offset+side*noise.get_noise_1d(2.4+twist))
        tangent.append(axis)
        pivots.append(c)
        var opening := 0.0
        if ends.z>0.0:
            var width := minf(t-ends.x,ends.y-t)/minf((ends.y-ends.x)*0.46,0.099)
            opening = ends.z*sqrt(smoothstep(0.0,1.0,width))
            opening *= 1.0+0.28*noise.get_noise_1d(3.2*run+s)+0.097*noise.get_noise_1d(16.0*run+s)
        var seam := bolt.azimuth+0.68*offset+0.073*noise.get_noise_1d(twist*3.1)
        gape.append(opening)
        light.append(clampf(0.014+0.74*opening+0.92*exp(-run*5.8/bolt.size),0.016,1.0))
        var waist := 1.0+0.134*noise.get_noise_1d(3.91*run+s)
        var flow := 0.069*noise.get_noise_1d(twist*1.94)
        var eruption := smoothstep(0.0,0.27,run) if bolt.mouth else 1.0
        for k in cols:
            var u := float(k)/(cols-1)
            var th := seam+opening+u*(TAU-2.0*opening)
            var x := cos(th)
            var y := sin(th)
            var spoke := front*x+side*y
            var roll := noise.get_noise_3d(x*1.35+s,y*1.35,run*3.1)
            var ribs := noise.get_noise_3d(x*4.0+s,y*4.0,run*4.9)
            var ruffle := noise.get_noise_3d(x*11.1+s,y*11.1,run*21.0)
            var flint := noise.get_noise_3d(x*19.2+s,y*19.2,run*45.7)
            var profile := 1.0+0.093*roll+0.079*sin(2.0*th+twist)+0.045*cos(3.0*th-s+0.6*run)
            var fin := pow(maxf(0.0,1.0-absf(ribs)*3.2),2.0)*maxf(0.0,0.29+roll)*0.21
            var ri := rad*waist*(0.64+flow+(1.0-eruption)*0.041)*maxf(0.67,profile+0.019*ribs+0.006*ruffle)
            var ro := rad*waist*(profile+(0.135*ribs+0.071*ruffle+0.043*flint+fin)*(0.47+0.53*eruption))
            ro = maxf(ro,ri+rad*0.155)
            var shift := 0.0
            if bolt.mouth:
                var notch := noise.get_noise_2d(x*1.37+s,y*1.37)+0.21*noise.get_noise_2d(x*7.9+s,y*7.9)
                shift = bolt.size*(0.25*x+0.20*notch)*pow(maxf(0.0,1.0-t*2.78),2.0)
            outer.append(ro)
            inner.append(ri)
            var pivot := c+axis*shift
            var dust := clampf(0.95+0.17*roll+0.35*ribs+0.086*ruffle,0.0,1.0)
            if rad<0.064: dust *= lerpf(0.64,1.0,smoothstep(0.009,0.064,rad))
            if bolt.mouth: dust *= lerpf(0.78,1.0,smoothstep(0.0,0.075,t))
            var shade := clampf(0.81+ribs*0.42+ruffle*0.31+flint*0.16,0.3,1.0)
            var skin := pivot+spoke*ro
            var melt := pivot+spoke*ri
            if not join.is_empty() and run<join[2]*2.3:
                var a: Vector3 = join[0]
                var b: Vector3 = join[1]
                var radius: float = join[2]
                var radial := (skin-a).slide(b)
                var gap := radial.length()/radius
                var root := (c-a).slide(b)
                var nm := root.normalized()
                if root.length_squared()<0.00001: nm = axis.slide(b).normalized()
                if gap<0.86:
                    skin += (0.86*radius-radial.length())*nm
                var inner_gap := (melt-a).slide(b).length()
                if inner_gap<0.86*radius:
                    melt += (0.86*radius-inner_gap)*nm
                shade *= lerpf(0.19,1.0,smoothstep(0.8,1.46,gap))
            vertex(skin,Color(dust,shade,0.0,0.5+roll*0.47),pivot,ro,axis,ri)
            if hollow:
                bore.append(melt)
                ring.append(pivot)
    # Keep a local tangent at each stepped leader for its lateral roots.
    for j in range(1,bolt.knots.size()-1):
        var point := xyz(bolt.knots[j])
        var nearest := 0
        var distance := INF
        for i in rows:
            var delta := point.distance_squared_to(pivots[i])
            if delta<distance:
                distance = delta
                nearest = i
        joints[point] = [pivots[nearest],tangent[nearest],line[nearest].w]
    grid(start,cols,rows,false,true)
    seed_grains(start,cols,rows)
    if not hollow: return
    var inside := verts.size()
    for i in rows:
        var axis := tangent[i]
        for k in cols:
            var j := i*cols+k
            vertex(bore[j],Color(0,light[i],0,0.5),ring[j],outer[j],axis,inner[j])
    grid(inside,cols,rows,true,true)
    # Radial fractures at each end and down both sides of the tear.
    for edge in 4:
        var across := edge<2
        if not across and ends.z<=0.0: continue
        var count := cols if across else rows
        var rim := verts.size()
        var layers := 5 if bolt.size>0.1 else 3
        for j in layers:
            var q := float(j)/(layers-1)
            for k in count:
                var i := k if not across else (0 if edge==0 else rows-1)
                var col := k if across else (0 if edge==2 else cols-1)
                var m := i*cols+col
                var p := bore[m].lerp(verts[start+m],q)
                var axis := tangent[i]
                var radial := (p-ring[m]).normalized()
                var out := axis if across else axis.cross(radial)
                if edge==0 or edge==2: out = -out
                var lip := outer[m]-inner[m]
                var flake := noise.get_noise_3d(s+float(k)*0.27,q*2.2,edge)
                p += out*lip*(0.083+0.20*flake)*sin(PI*q)
                var dust := smoothstep(0.63+0.14*flake,1.0,q)*pigment[start+m].r
                vertex(p,Color(dust,lerpf(light[i],0.92,0.75),1.0,0.5+flake*0.4),ring[m],outer[m],axis,inner[m])
        grid(rim,count,layers,edge==1 or edge==2,across,PackedFloat32Array() if across else gape)

# Angular grains sit partly buried in the quenched crust, especially on
# outward ridges. Keep a little shade under each cluster of grains.
func seed_grains(start: int, cols: int, rows: int) -> void:
    for row in rows-1:
        for col in cols-1:
            if stones>=4250: return
            var i := start+row*cols+col
            if pigment[i].r<0.72 or pigment[i].g<0.41: continue
            var p := verts[i]
            var x := verts[i+1]-p
            var y := verts[i+cols]-p
            var cross_vec := x.cross(y)
            var area := cross_vec.length()
            if rng.randf()>area*1340.0: continue
            var a := rng.randf()
            var b := rng.randf()
            if a+b>1.0:
                a = 1.0-a
                b = 1.0-b
            p += a*x+b*y
            var n := -cross_vec.normalized()
            var r := minf(centers[4*i+3]*0.26,0.0045+0.017*pow(rng.randf(),2.13))
            if r<0.002: continue
            var u := x.normalized().rotated(n,rng.randf()*TAU)
            var v := n.cross(u)
            p -= r*0.14*n
            var key := verts.size()
            var shade := clampf((0.42+pigment[i].g*0.6)*rng.randf_range(0.73,1.17),0.28,1.0)
            var tone := rng.randf()
            var coat := Color(1.0,shade,0.41,tone)
            var scale_u := u*r*rng.randf_range(0.78,1.43)
            var scale_v := v*r*rng.randf_range(0.52,1.03)
            var scale_n := n*r*rng.randf_range(0.48,1.2)
            var shift := u*r*rng.randf_range(-0.49,0.49)
            vertex(p+scale_n+shift,coat,p,r,n,0)
            norms[key] = n
            vertex(p-scale_n,coat,p,r,n,0)
            norms[key+1] = -n
            for j in 4:
                var delta: Vector3 = [scale_u,scale_v,-scale_u,-scale_v][j]
                var arm := delta+rng.randf_range(-0.24,0.38)*scale_n+shift*float(j%2)
                vertex(p+arm,Color(1.0,shade*0.8,0.41,tone),p,r,n,0)
                norms[key+2+j] = arm.normalized()
                var k := key+2+j
                var l := key+2+(j+1)%4
                indices.append(key)
                indices.append(l)
                indices.append(k)
                indices.append(key+1)
                indices.append(k)
                indices.append(l)
            pigment[i].g *= 0.86
            stones += 1

func finish(parent: Node3D, mat: Material) -> void:
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = verts
    data[Mesh.ARRAY_INDEX] = indices
    data[Mesh.ARRAY_NORMAL] = norms
    data[Mesh.ARRAY_COLOR] = pigment
    data[Mesh.ARRAY_CUSTOM0] = centers
    data[Mesh.ARRAY_CUSTOM1] = axes
    var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
    flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
    mesh.surface_set_material(0,mat)
    var item := MeshInstance3D.new()
    item.name = "Channels"
    item.mesh = mesh
    item.set_meta("crystal",true)
    parent.add_child(item)
