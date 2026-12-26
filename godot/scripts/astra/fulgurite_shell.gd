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

func _init(sd: int) -> void:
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

func grid(start: int, cols: int, rows: int, reverse: bool, loop := false) -> void:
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
            if v+1<rows and u+1<cols:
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
        var left := c.lerp(knots[i-1],0.33)
        var right := c.lerp(knots[i+1],0.33)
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
    var cols := clampi(roundi(bolt.size*250.0),9,81)
    var ends := bolt.cleft
    var hollow := bolt.mouth or ends.z>0.0
    var ring := PackedVector3Array()
    var bore := PackedVector3Array()
    var outer := PackedFloat32Array()
    var inner := PackedFloat32Array()
    var arc := PackedFloat32Array([0.0])
    var centerline := PackedVector3Array()
    var tangent := PackedVector3Array()
    var light := PackedFloat32Array()
    var gape := PackedFloat32Array()
    var skew := PackedFloat32Array()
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
        c += rad*0.13*(front*offset+side*noise.get_noise_1d(2.4+twist))
        centerline.append(c)
        tangent.append(axis)
        var opening := 0.0
        if ends.z>0.0:
            var width := minf(t-ends.x,ends.y-t)/minf((ends.y-ends.x)*0.46,0.099)
            opening = ends.z*sqrt(smoothstep(0.0,1.0,width))
            opening *= 1.0+0.34*noise.get_noise_1d(4.5*run+s)+0.21*noise.get_noise_1d(22.0*run+s)
        var seam := bolt.azimuth+0.43*offset+0.13*noise.get_noise_1d(twist*6.92)
        gape.append(opening)
        light.append(clampf(0.16+0.72*opening+0.81*exp(-run*4.6/bolt.size),0.13,1.0))
        var waist := 1.0+0.22*noise.get_noise_1d(4.61*run+s)
        var flow := 0.049*noise.get_noise_1d(twist*2.34)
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
            var profile := 1.0+0.16*roll+0.09*sin(2.0*th+twist)+0.057*cos(3.0*th-s+0.6*run)
            var fin := pow(maxf(0.0,1.0-absf(ribs)*3.2),2.0)*maxf(0.0,0.39+roll)*0.34
            var ri := rad*waist*(0.66+flow)*maxf(0.67,profile+0.045*ribs+0.026*ruffle)
            var ro := rad*waist*(profile+0.19*ribs+0.14*ruffle+0.105*flint+fin)
            ro = maxf(ro,ri+rad*0.155)
            var shift := 0.0
            if bolt.mouth:
                var notch := noise.get_noise_2d(x*3.6+s,y*3.6)+0.43*noise.get_noise_2d(x*11.9+s,y*11.9)
                shift = bolt.size*(0.30*x+0.37*notch)*pow(maxf(0.0,1.0-t*2.78),2.0)
            outer.append(ro)
            inner.append(ri)
            skew.append(shift)
            var pivot := c+axis*shift
            var dust := clampf(0.92+0.26*roll+0.42*ribs+0.16*ruffle,0.0,1.0)
            if rad<0.064: dust *= lerpf(0.22,0.95,smoothstep(0.009,0.064,rad))
            if bolt.mouth: dust *= lerpf(0.2,1.0,smoothstep(0.0,0.092,t))
            var shade := clampf(0.87+ribs*0.27+ruffle*0.27+flint*0.11,0.3,1.0)
            vertex(pivot+spoke*ro,Color(dust,shade,0.0,0.5+roll*0.47),pivot,ro,axis,ri)
            if hollow:
                bore.append(pivot+spoke*ri)
                ring.append(pivot)
    grid(start,cols,rows,false,true)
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
                p += out*lip*(0.16+0.43*flake)*sin(PI*q)
                var dust := smoothstep(0.63+0.14*flake,1.0,q)*pigment[start+m].r
                vertex(p,Color(dust,lerpf(light[i],0.92,0.75),1.0,0.5+flake*0.4),ring[m],outer[m],axis,inner[m])
        grid(rim,count,layers,edge==1 or edge==2,across)
        if not across:
            # Remove the internal partitions where the two lips meet.
            var offs := indices.size()-6*(count-1)*(layers-1)
            for j in layers-1:
                for k in count-1:
                    if gape[k]<=0.0 and gape[k+1]<=0.0:
                        for d in 6: indices[offs+d] = rim
                    offs += 6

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
