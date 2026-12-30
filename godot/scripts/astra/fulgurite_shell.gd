## A torn annulus, swept down a channel. Each piece has an outer rind,
## a smooth return inside and a continuous fracture surface between them.
extends RefCounted

const Stroke := preload("res://scripts/astra/fulgurite_stroke.gd")

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var pigment := PackedColorArray()
var indices := PackedInt32Array()
var section := PackedVector2Array()
var extent := PackedVector2Array()
const SAMPLES := 80
const STRIPS := 1024
var wall := Image.create_empty(SAMPLES,STRIPS,false,Image.FORMAT_RGBA8)
var strip := 0
var pores := PackedVector4Array()
var routes: Array[PackedVector4Array] = []
var gas := RandomNumberGenerator.new()
var oxygen := 0.0
var centers := PackedFloat32Array()
var axes := PackedFloat32Array()
var noise := FastNoiseLite.new()
var joints := {}
var laterals := {}
var rng := RandomNumberGenerator.new()
var stones := 0
var shards := 0
var damage := 0
var suspended := false
var pivots_by_joint := {}
var drift := PackedFloat32Array()

func _init(sd: int, strike: Stroke) -> void:
    damage = strike.damage
    suspended = strike.form==Stroke.Form.STILL
    for bolt in strike.bolts:
        var k := bolt.knots
        for end: int in [0,-1]:
            var a := xyz(k[end])
            if not laterals.has(a): laterals[a]=[]
            var b := xyz(k[1] if end==0 else k[-2])
            laterals[a].append([b-a,k[end].w])
    gas.seed = sd ^ 0xbe98fd
    oxygen = strike.polish
    rng.seed = sd ^ 0x170746
    noise.seed = int(sd & 0x7fffffff)
    noise.frequency = 1.0
    noise.fractal_octaves = 3

func vertex(p: Vector3, coat: Color, center: Vector3, ro: float, axis: Vector3, ri: float) -> void:
    verts.append(p)
    section.append(Vector2(0,-1))
    extent.append(Vector2.ZERO)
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
    var bend := lerpf(0.066,0.17,smoothstep(0.035,0.23,knots[0].w))
    for i in range(1,knots.size()-1):
        var c := knots[i]
        var left := c.lerp(knots[i-1],bend)
        var right := c.lerp(knots[i+1],bend)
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

# One row for each ring, in the parallel transported frame. The final
# channel is zero at an opening. Keep edge radii in those vacant cells
# as well, so bilinear filtering doesn't collapse the wall at a notch.
func store_section(edge: int, n: int, skew: float, gap: float) -> void:
    # The columns follow the ridges and are not uniformly spaced.
    # March round the ring once, starting immediately after the seam.
    var first := ceili(skew*SAMPLES/TAU-0.5)
    var a := edge
    for i in range(first,first+SAMPLES):
        var angle := (i+0.5)*TAU/SAMPLES
        while a<edge+n-2 and section[a+1].x<angle: a += 1
        var weight := clampf(inverse_lerp(section[a].x,section[a+1].x,angle),0.0,1.0)
        var ro := lerpf(centers[4*a+3],centers[4*a+7],weight)
        var ri := lerpf(axes[4*a+3],axes[4*a+7],weight)
        var grain := pigment[a].lerp(pigment[a+1],weight)
        var mask := 0.0 if angle<skew+gap or angle>skew+TAU-gap else 0.55+grain.g*0.45
        wall.set_pixel(posmod(i,SAMPLES),strip,Color(ro,ri,grain.r,mask))
    strip += 1

# Melt rounds the flanks of the fins more slowly than the crest cools.
# Filter along the flow only. Keep the angular profile and the chipped
# edge of the opening. Use the resulting radii in the optical lookup.
func settle(start: int, cols: int, rows: int, ridge_col: int, outer: PackedFloat32Array) -> void:
    var range_v := floori(cols*0.154)
    var sample := PackedVector3Array()
    sample.resize(rows)
    for k in range(ridge_col-range_v,ridge_col+range_v+1):
        for col: int in [k,cols-1-k]:
            var falloff := 1.0-smoothstep(0.39,1.0,float(abs(k-ridge_col))/range_v)
            for i in rows: sample[i] = verts[start+i*cols+col]
            for i in range(1,rows-1):
                var amount := falloff*(1.0-smoothstep(0.31,0.61,float(i)/rows))
                if amount<=0.0: break
                var p := sample[i]*0.26+(sample[i-1]+sample[i+1])*0.21
                p += (sample[maxi(i-2,0)]+sample[mini(i+2,rows-1)])*0.117
                p += (sample[maxi(i-3,0)]+sample[mini(i+3,rows-1)])*0.043
                var j := i*cols+col
                var dst := start+j
                verts[dst] = sample[i].lerp(p,0.953*amount)
                var origin := Vector3(centers[dst*4],centers[dst*4+1],centers[dst*4+2])
                outer[j] = verts[dst].distance_to(origin)
                centers[dst*4+3] = outer[j]

func moving_piece(start: int, pivot: Vector4) -> void:
    drift.resize(4*verts.size())
    for i in range(start,verts.size()):
        drift[4*i] = pivot.x
        drift[4*i+1] = pivot.y
        drift[4*i+2] = pivot.z
        drift[4*i+3] = pivot.w

func sweep(bolt: Stroke.Bolt) -> void:
    var start := verts.size()
    var piece := routes.size()
    channel(bolt)
    if not suspended: return
    # A branch and its grains must hang from the same pivot as their
    # parent. The three broken trunks are built before any laterals.
    var k := bolt.knots
    var pivot: Vector4
    if piece<3:
        pivot = k[1]
        pivot.w = 0.41+piece*2.39
    else:
        pivot = pivots_by_joint[xyz(k[0])]
    for knot in k: pivots_by_joint[xyz(knot)] = pivot
    moving_piece(start,pivot)

func channel(bolt: Stroke.Bolt) -> void:
    var step := 0.034 if bolt.ribs else clampf(bolt.size*0.076,0.015,0.024)
    if bolt.fan_limb: step = 0.032
    var line := resample(bolt.knots,step)
    var s := float(bolt.seed_v % 2597)*0.073
    var rows := line.size()
    var cols := bolt.ribs if bolt.ribs else clampi(roundi(bolt.size*218.0),8,71)
    if bolt.fan_limb: cols = 24
    var ridge_col := roundi((cols-1)*0.215)
    var ends := bolt.cleft
    var hollow := bolt.mouth or ends.z>0.0
    var optics := hollow and strip+rows<=STRIPS
    var ring := PackedVector3Array()
    var bore := PackedVector3Array()
    var outer := PackedFloat32Array()
    var inner := PackedFloat32Array()
    var arc := PackedFloat32Array([0.0])
    var tangent := PackedVector3Array()
    var pivots := PackedVector3Array()
    var join: Array = joints.get(xyz(bolt.knots[0]),[])
    var join_end: Array = joints.get(xyz(bolt.knots[-1]),[])
    var forks := []
    for k in range(1,bolt.knots.size()-1):
        var pos := xyz(bolt.knots[k])
        for child: Array in laterals.get(pos,[]):
            forks.append([pos,child[0],child[1]])
    var facing := PackedVector3Array()
    var light := PackedFloat32Array()
    var gape := PackedFloat32Array()
    var start := verts.size()
    for i in range(1,rows): arc.append(arc[-1]+xyz(line[i]-line[i-1]).length())
    var front := Vector3.BACK
    var lip_slope := rng.randf_range(0.08,0.46)
    var cut_angle := rng.randf_range(-1.6,1.6)
    var plane_angle := rng.randf_range(0.3,1.38)
    var tilt := rng.randf_range(-0.15,0.14)
    var rim_ratio := rng.randf_range(0.59,0.735)
    var break_width := rng.randf_range(0.2,0.6)
    var break_depth := rng.randf_range(0.05,0.39)
    var main := xyz(line[-1]-line[0]).normalized()
    var azimuth := 0.0
    for i in rows:
        var c := xyz(line[i])
        var rad := line[i].w
        var span := clampi(roundi(rad/0.023),3,18)
        var across := xyz(line[mini(i+span,rows-1)]-line[maxi(i-span,0)]).normalized()
        var axis := across.lerp(main,0.17).normalized()
        front = front.lerp(Vector3.BACK,0.078).slide(axis).normalized()
        if front.length_squared()<0.5: front = Vector3.RIGHT.slide(axis).normalized()
        var side := axis.cross(front)
        var run := arc[i]
        var t := run/arc[-1]
        var twist := s+run*2.7
        var offset := noise.get_noise_1d(twist)
        c += rad*0.084*(front*offset+side*noise.get_noise_1d(2.4+twist))
        # A lateral begins inside the back of the parent wall. Its first
        # sections flare towards the notch cut in that wall, instead of
        # blocking the lumen with a closed pipe across the front.
        var base := 0.0
        var fused := 0.0
        var support := join if t<=0.5 else join_end
        if not support.is_empty():
            var travel := minf(run,arc[-1]-run)/float(support[2])
            if travel<1.6:
                var normal: Vector3 = support[3]
                var sideways: Vector3 = support[1].cross(normal)
                var sense := axis if t<=0.5 else -axis
                var lateral := sideways if sideways.dot(sense)>0.0 else -sideways
                var width: float = support[4]
                var back := lateral.lerp(-normal,0.51 if width>0.45 else 0.23).normalized()
                var heel: Vector3 = support[0]+back*float(support[2])*0.84
                base = 1.0-smoothstep(0.0,1.60,travel)
                fused = base*smoothstep(0.13,0.62,width)
                c = c.lerp(heel,1.0-smoothstep(0.0,1.27,travel))
                rad *= lerpf(0.067,1.0,smoothstep(0.0,1.03,travel))
                # A shallow fork can otherwise double back through the
                # exposed inside as it interpolates out of the junction.
                var offset_v: Vector3 = (c-support[0]).slide(support[1])
                var span_v := offset_v.length()
                var keep := 0.79*float(support[2])+0.27*rad
                if span_v<keep:
                    var guide := back if span_v<0.0001 else offset_v/span_v
                    c += guide*(keep-span_v)*(1.0-smoothstep(0.87,1.6,travel))
        tangent.append(axis)
        pivots.append(c)
        var opening := 0.0
        if ends.z>0.0:
            var width := minf(t-ends.x,ends.y-t)/minf((ends.y-ends.x)*0.46,0.099)
            opening = ends.z*sqrt(smoothstep(0.0,1.0,width))
            opening *= 1.0+0.28*noise.get_noise_1d(3.2*run+s)+0.097*noise.get_noise_1d(16.0*run+s)
        var seam := bolt.azimuth+0.68*offset+0.073*noise.get_noise_1d(twist*3.1)
        if damage>0 and bolt.mouth and run<bolt.size:
            # A missing wedge at the near lip, with its own inner wall
            # and exposed sides. The atlas records the same opening.
            var depth := 0.27 if damage==1 else 0.86 if damage==2 else 1.0
            var width := 0.21 if damage==1 else 0.81 if damage==2 else 1.32
            var notch := 1.0-smoothstep(0.0,depth,run/bolt.size)
            var side_v := -1.0 if bolt.seed_v%2 else 1.0
            seam += side_v*notch*(0.50+0.14*noise.get_noise_1d(33.0*run+s))
            opening = maxf(opening,width*sqrt(notch))
        if bolt.ribs:
            # The openings follow the outside of the ball around the
            # back too. Unwrap the angle across the atlas seam.
            var angle := atan2(side.dot(c),front.dot(c))
            var turn := wrapf(angle-azimuth,-PI,PI)
            azimuth += turn if i==0 else clampf(turn,-0.28,0.28)
            seam += azimuth
        if hollow:
            opening = maxf(opening,1.59*fused)
            if opening>0.31:
                for fork: Array in forks:
                    var width: float = fork[2]
                    var distance := c.distance_to(fork[0])
                    var arc_cut := 1.0-smoothstep(width*0.35,width*1.3+0.34*rad,distance)
                    arc_cut *= smoothstep(0.26,0.72,width/rad)
                    var left := 1.0 if side.dot(fork[1])>0.0 else -1.0
                    var flare := maxf(0.0,2.18-opening)*0.5*arc_cut
                    seam += flare*left
                    opening += flare
        facing.append(front*cos(seam)+side*sin(seam))
        gape.append(opening)
        light.append(clampf(0.014+0.74*opening+0.92*exp(-run*5.8/bolt.size),0.016,1.0))
        var waist := 1.0+0.134*noise.get_noise_1d(3.91*run+s)
        var flow := 0.069*noise.get_noise_1d(twist*1.94)
        var eruption := smoothstep(0.0,0.27,run) if bolt.mouth else 1.0
        # The high side of a fallen tube sheds loosely fused sand. Abrade
        # the outer wall there, exposing the glass from behind as well.
        var wash_at := 0.69*sin(twist*0.79)+0.26*offset
        var erosion := 0.27*sin(6.6*run+s)+0.39*noise.get_noise_1d(s+run*1.46)
        var weather := smoothstep(0.024,0.106,rad)*(0.86+0.14*eruption)
        # Sand forced sideways along a bedding plane leaves a long, thin
        # flange. Let it die away before the tighter bends of the leader.
        var arc_start := seam+opening
        var arc_end := seam+TAU-opening
        var width_th := arc_end-arc_start
        var fin_span := absf(bolt.flange)*(1.0-smoothstep(0.21,0.59,t))
        var major := 0.0
        var minor := 0.0
        var r1 := 0.0
        var r2 := 0.0
        if bolt.flange!=0.0:
            var az := 1.78+0.16*sin(3.1*run+s)
            r1 = clampf(az,arc_start+width_th*0.066,arc_start+width_th*0.42)
            r2 = clampf(TAU-az,arc_end-width_th*0.42,arc_end-width_th*0.066)
            var fade := smoothstep(0.44,0.65,t)
            r1 = lerpf(r1,arc_start+width_th*ridge_col/(cols-1),fade)
            r2 = lerpf(r2,arc_end-width_th*ridge_col/(cols-1),fade)
            major = fin_span*(0.58+0.38*smoothstep(0.0,0.28,run)+0.19*noise.get_noise_1d(s+run*2.1))
            minor = fin_span*(0.24+0.11*sin(s+run*5.1))
        for k in cols:
            var th := arc_start+width_th*k/(cols-1)
            if bolt.flange!=0.0:
                if k<=ridge_col: th = lerpf(arc_start,r1,float(k)/ridge_col)
                elif k>=cols-1-ridge_col: th = lerpf(arc_end,r2,float(cols-1-k)/ridge_col)
                else: th = lerpf(r1,r2,float(k-ridge_col)/(cols-1-2*ridge_col))
            var x := cos(th)
            var y := sin(th)
            var spoke := front*x+side*y
            var roll := noise.get_noise_3d(x*1.35+s,y*1.35,run*3.1)
            var ribs := noise.get_noise_3d(x*4.0+s,y*4.0,run*4.9)
            var ruffle := noise.get_noise_3d(x*11.1+s,y*11.1,run*21.0)
            var flint := noise.get_noise_3d(x*19.2+s,y*19.2,run*45.7)
            var profile := 1.0+0.093*roll+(0.096+tilt)*sin(2.0*th+twist)+0.063*cos(3.0*th-s+0.6*run)
            var fin := pow(maxf(0.0,1.0-absf(ribs)*3.2),2.0)*maxf(0.0,0.29+roll)*0.21
            var ri := rad*waist*lerpf(rim_ratio,0.638+flow,eruption)*maxf(0.67,profile+0.019*ribs+0.006*ruffle)
            var ro := rad*waist*(profile+(0.135*ribs+0.071*ruffle+0.043*flint+fin)*(0.47+0.53*eruption))
            var wing := 0.0
            if fin_span>0.0:
                var first_side := absf(th-r1)<absf(th-r2)
                var height := major if first_side==(bolt.flange>0.0) else minor
                var angle := absf(th-(r1 if first_side else r2))
                var ridge := 1.0-smoothstep(0.0,0.58+0.08*roll,angle)
                wing = height*ridge*ridge*(1.04+0.041*ribs+0.032*ruffle)
                ro += rad*wing
                ri += rad*wing*0.11
            var worn := 0.0
            if x<0.0 and hollow:
                var dist := absf(y-wash_at)-erosion-0.27*roll+0.16*ribs+0.21*ruffle
                worn = (1.0-smoothstep(0.12,0.49,dist))*smoothstep(0.02,0.64,-x)*weather
                ro = lerpf(ro,ri+rad*(0.223+0.51*wing+0.042*ribs),worn*0.76)
            ro = maxf(ro,ri+rad*0.155)
            var shift := 0.0
            if bolt.mouth:
                var notch := noise.get_noise_2d(x*1.37+s,y*1.37)+0.21*noise.get_noise_2d(x*7.9+s,y*7.9)
                var chip := smoothstep(1.0-break_width,1.0,cos(th-cut_angle)+0.11*notch)
                var falloff := 1.0-smoothstep(0.0,bolt.size*1.52,run)
                shift = bolt.size*(lip_slope*cos(th+tilt)+0.19*notch+break_depth*chip)*falloff
                if damage>0 and falloff>0.0:
                    # Oblique spalls cut through both glass and rind. The
                    # displaced centre is also the origin of the optical chord.
                    var width := 0.43 if damage==1 else 0.93 if damage==2 else 1.17
                    var left := absf(wrapf(th-0.92-tilt,-PI,PI))/width
                    var right := absf(wrapf(th+1.36+tilt,-PI,PI))/(0.66*width)
                    var cut := maxf(0.0,1.0-minf(left,right)+0.18*notch)
                    var bite := 0.44 if damage==1 else 0.84 if damage==2 else 0.77
                    shift += bolt.size*falloff*cut*bite*(0.94+0.27*ruffle)
            if line[-1].w>0.08 and join_end.is_empty():
                shift -= line[-1].w*(0.27*cos(th+plane_angle)+0.29*ribs+0.16*ruffle)*(1.0-smoothstep(0.0,line[-1].w*1.4,arc[-1]-run))
            outer.append(ro)
            inner.append(ri)
            var pivot := c+axis*shift
            var dust := clampf(0.95+0.17*roll+0.35*ribs+0.086*ruffle,0.0,1.0)
            if rad<0.064: dust *= lerpf(0.64,1.0,smoothstep(0.009,0.064,rad))
            if bolt.mouth: dust *= lerpf(0.78,1.0,smoothstep(0.0,0.075,t))
            var shade := clampf(0.81+ribs*0.42+ruffle*0.31+flint*0.16,0.3,1.0)
            var skin := pivot+spoke*ro
            var melt := pivot+spoke*ri
            if wing>0.0:
                dust *= 1.0-0.79*smoothstep(0.15,0.67,wing-0.14*ruffle)
                shade *= 0.69+0.31*smoothstep(0.14,0.54,wing)
            if base>0.0:
                shade *= 1.0-0.31*base
                dust *= 1.0-0.71*fused
            elif bolt.mouth:
                var wash := smoothstep(0.19,0.76,roll+0.32*offset+0.18*ruffle)
                dust *= 1.0-0.62*wash
            dust *= 1.0-0.97*worn
            if bolt.ribs:
                # The inside of the lattice is lit through the gaps.
                var open_sky := smoothstep(-0.86,0.48,spoke.dot(c))
                shade *= lerpf(0.32,1.0,open_sky)
            vertex(skin,Color(dust,shade,0.0,0.5+roll*0.47),pivot,ro,axis,ri)
            if optics:
                section[-1] = Vector2(th,strip+i+0.5)
                extent[-1] = Vector2(i,rows-1-i)
            if hollow:
                bore.append(melt)
                ring.append(pivot)
    if bolt.flange!=0.0: settle(start,cols,rows,ridge_col,outer)
    if optics:
        for i in rows:
            var edge := start+cols*i
            store_section(edge,cols,section[edge].x-gape[i],gape[i])
    # The filament follows the true centres of these channels,
    # including the altered positions of the welds.
    var route := PackedVector4Array()
    for knot in bolt.knots:
        var nearest := 0
        var distance := INF
        for i in rows:
            var delta := xyz(knot).distance_squared_to(pivots[i])
            if delta<distance:
                distance = delta
                nearest = i
        var p := pivots[nearest]+facing[nearest]*line[nearest].w*0.17*smoothstep(0.13,0.82,gape[nearest])
        route.append(Vector4(p.x,p.y,p.z,line[nearest].w))
    routes.append(route)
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
        joints[point] = [pivots[nearest],tangent[nearest],line[nearest].w,facing[nearest],gape[nearest]]
    if hollow and bolt.size>0.15 and pores.size()<14:
        # Keep a small number of bubbles at measured positions in the
        # glass. A ray which misses one does not see a painted ring.
        var groups := mini(4,ceili(oxygen*4.0*arc[-1]/2.0))
        for j in groups:
            var u := gas.randf_range(0.13,0.87)
            var v := gas.randf_range(0.24,0.69)
            for k in gas.randi_range(2,5):
                if pores.size()>=14: break
                var row := clampi(roundi(rows*v)+gas.randi_range(-3,3),0,rows-1)
                var col := clampi(roundi(cols*u)+gas.randi_range(-3,3),1,cols-2)
                var i := row*cols+col
                var width := outer[i]-inner[i]
                if width<0.018: continue
                var size := width*gas.randf_range(0.082,0.26)*(1.0 if k==0 else 0.61)
                var mid := bore[i].lerp(verts[start+i],gas.randf_range(0.32,0.64))
                pores.append(Vector4(mid.x,mid.y,mid.z,minf(size,0.029)))
    grid(start,cols,rows,false,true)
    seed_grains(start,cols,rows)
    if not hollow:
        # Close both caps of the small solid laterals for the volume sum.
        for end in 2:
            var row := rows-1 if end else 0
            var c := pivots[row]
            var axis := tangent[row]
            var m := verts.size()
            var first := start+cols*row
            vertex(c,pigment[first],c,line[row].w,axis,0.0)
            norms[m] = axis if end else -axis
            for k in cols-1:
                indices.append(m)
                indices.append(first+k+end)
                indices.append(first+k+1-end)
        return
    var inside := verts.size()
    for i in rows:
        var axis := tangent[i]
        for k in cols:
            var j := i*cols+k
            vertex(bore[j],Color(0,light[i],0,0.5),ring[j],outer[j],axis,inner[j])
            section[-1] = section[start+j]
            extent[-1] = extent[start+j]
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
                # The two faces meeting at a corner use the very same edge.
                if k>0 and k<count-1 and (across or gape[i]>0.0):
                    p += out*lip*(0.083+0.20*flake)*sin(PI*q)
                var dust := smoothstep(0.63+0.14*flake,1.0,q)*pigment[start+m].r
                vertex(p,Color(dust,lerpf(light[i],0.92,0.75),1.0,0.5+flake*0.4),ring[m],outer[m],axis,inner[m])
                section[-1] = section[start+m]
                extent[-1] = extent[start+m]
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
            grain(i,p,x,y,cross_vec)

func grain(i: int, p: Vector3, x: Vector3, y: Vector3, cross_vec: Vector3) -> void:
    var a := rng.randf()
    var b := rng.randf()
    if a+b>1.0:
        a = 1.0-a
        b = 1.0-b
    p += a*x+b*y
    var n := -cross_vec.normalized()
    var r := minf(centers[4*i+3]*0.26,0.0045+0.017*pow(rng.randf(),2.13))
    if r<0.002: return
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

# The moving front of the shock has stopped. These are sectors of the
# same vitrified annulus as the parent, with a matching return surface.
func spall(hub: Vector3, direction: Vector3, r: float, size: float, embedded := false) -> void:
    var axis := direction.rotated(Vector3.BACK,rng.randf_range(-1.06,1.06))
    axis = axis.rotated(axis.cross(Vector3.BACK).normalized(),rng.randf_range(-0.74,0.74))
    var radial := Vector3.BACK.slide(axis).normalized().rotated(axis,rng.randf_range(-2.9,2.9))
    var center := hub-radial*r*0.81
    var ro := r*rng.randf_range(0.94,1.04)
    var ri := ro-size*rng.randf_range(0.23,0.45)
    # A small stationary chip grows through the contact, midway between
    # the outer sand and the inner glass, instead of flying off the tube.
    if embedded: center=hub-radial*(ro+ri)*0.5
    var sweep_width := size*rng.randf_range(0.61,1.16)/r
    var skew := rng.randf_range(-0.33,0.33)
    var twist := rng.randf_range(-0.37,0.37)
    var crust := rng.randf_range(0.39,1.12)
    var start := verts.size()
    var cols := 5 if embedded else 9
    var rows := 3 if embedded else 6
    var ends := PackedVector2Array()
    for col in cols:
        var u := float(col)/(cols-1)
        ends.append(Vector2(rng.randf_range(-0.064,0.064),rng.randf_range(-0.064,0.064)))
    for layer in 2:
        for i in rows:
            var v := float(i)/(rows-1)
            for k in cols:
                var u := float(k)/(cols-1)
                var angle := sweep_width*((u-0.5)*(0.86+twist*(v-0.5))+skew*(v-0.5))
                var offset := (u-0.5)*twist+lerpf(ends[k].x,ends[k].y,v)
                var span := 0.87-0.58*absf(2.0*u-1.0)
                var pivot := center+axis*size*(offset+span*(v-0.5))
                var vec := radial.rotated(axis,angle)
                var loc := ro+rng.randf_range(-0.035,0.035)*size if layer==0 else ri
                var dust := clampf(crust+0.38*u-0.15,0.0,1.0) if layer==0 else 0.0
                vertex(pivot+vec*loc,Color(dust,0.93,0.0,0.4),pivot,loc if layer==0 else ro,axis,ri)
        grid(start+layer*cols*rows,cols,rows,layer==1)
    for edge in 4:
        var count := cols if edge<2 else rows
        var rim := verts.size()
        for j in 3:
            var q := 0.5*j
            for k in count:
                var i := (0 if edge==0 else rows-1) if edge<2 else k
                var col := k if edge<2 else (0 if edge==2 else cols-1)
                var a := start+i*cols+col
                var p := verts[a+rows*cols].lerp(verts[a],q)
                var c := Vector3(centers[4*a],centers[4*a+1],centers[4*a+2])
                if j==1: p += size*0.03*axis
                vertex(p,Color(q*q*pigment[a].r,0.94,1,0.5),c,centers[4*a+3],axis,ri)
        grid(rim,count,3,edge==1 or edge==2)

func burst(strike: Stroke) -> void:
    shards = verts.size()
    for j in strike.break_sites.size():
        var target := strike.break_sites[j]
        var axis := strike.break_axes[j]
        var spread := axis.cross(Vector3.BACK).normalized()
        var leader := 1.0 if rng.randf()<0.5 else -1.0
        for i in rng.randi_range(13,21):
            var sign_p := -1.0 if i%2 else 1.0
            var weight := rng.randf_range(0.61,0.92) if i<2 else rng.randf_range(0.067,0.44)
            var push := rng.randf_range(0.66,1.42) if i<3 else rng.randf_range(0.28,3.8)
            var p := xyz(target)+leader*sign_p*push*target.w*spread
            p += target.w*(axis*rng.randf_range(-0.34,0.32)+Vector3.BACK*rng.randf_range(-1.03,1.74))
            var start := verts.size()
            spall(p,axis,target.w*pow(weight,0.76),weight*target.w)
            moving_piece(start,Vector4(p.x,p.y,p.z,-0.23-fposmod(2.4*i+4.1*j,TAU)))

# Pick the actual face closest to a badge's target in the camera plane.
# Bias toward a front-facing lip when two walls overlap in projection.
static func anchor(ps: PackedVector3Array, ns: PackedVector3Array, target: Vector3,
        view: Vector3, start: int, stop: int, tints := PackedColorArray(), glaze := false) -> Array:
    var best := INF
    var best_id := start
    for i in range(start,stop):
        var delta := ps[i]-target
        var distance := delta.length_squared()
        if distance>best*4.8+0.29: continue
        var facing := view.dot(ns[i])
        if facing<0.064: continue
        var depth := delta.dot(view)
        var cost := distance-0.72*depth*depth-0.055*depth
        if not tints.is_empty():
            var tint := tints[i]
            if tint.b>0.38 and tint.b<0.44: continue
            if glaze:
                if tint.r>0.18 or tint.g<0.44 or tint.b>0.2 or facing<0.32: continue
                cost += 0.068*(1.0-facing)+0.053*(1.0-tint.g)-0.25*depth
            cost += 0.021*tint.r-0.012*tint.b-0.013*facing
        else:
            cost -= 0.0012*facing
        if cost<best:
            best = cost
            best_id = i
    return [[ps[best_id],ns[best_id].normalized()]]

func pin_glass(strike: Stroke, plate: RefCounted) -> void:
    var view := Vector3(0,0.19,1.0).normalized()
    if plate and plate.broad: view = plate.frame.transposed()*view
    for key: String in strike.pins:
        if key=="fulgurite_echo": continue
        var aim: Vector3 = strike.pins[key][0][0]
        if plate and plate.broad: aim.z += plate.height(aim.x,-aim.y)
        var shard := key=="stillfall"
        if shard: aim = xyz(strike.break_sites[0])
        strike.pins[key] = anchor(verts,norms,aim,view,
                shards if shard else 0,verts.size() if shard else shards,pigment,key=="irid")

# A flat face fan cannot parameterise a torn tube. Use the actual exposed
# glass area to find the required width of a continuous weathering zone.
# The common rainbow shader feathers the nominal edge in the reflection.
func coat(strike: Stroke, mat: ShaderMaterial) -> void:
    if strike.film<=0.0: return
    mat.set_shader_parameter("irid_area",strike.film)
    if strike.film>=1.0: return
    var center: Vector3 = strike.pins["irid"][0][0]
    var dir := (xyz(routes[0][1])-xyz(routes[0][0])).normalized()
    dir = dir.rotated(Vector3.BACK,0.54*sin(strike.phase))
    var offset := -dir.dot(center)
    const BINS := 1024
    var area := PackedFloat32Array()
    area.resize(BINS)
    var sum := 0.0
    for i in range(0,indices.size(),3):
        var index := indices[i]
        if pigment[index].r>0.64: continue
        var p := verts[index]
        var q := verts[indices[i+1]]
        var r := verts[indices[i+2]]
        var weight := (q-p).cross(r-p).length()
        var distance := absf(dir.dot((p+q+r)/3.0)+offset)
        area[mini(BINS-1,floori(distance*192.0))] += weight
        sum += weight
    var need := sum*strike.film
    for j in BINS:
        if area[j]>0.0 and area[j]>=need:
            var width := maxf(0.008,(j+need/area[j])/192.0)
            mat.set_shader_parameter("film_plane",Vector4(dir.x,dir.y,dir.z,offset)/width)
            break
        need -= area[j]

func volume() -> float:
    # Oriented tetrahedra. The return down the bore subtracts the air.
    var six := 0.0
    for i in range(0,indices.size(),3):
        six += verts[indices[i]].dot(verts[indices[i+1]].cross(verts[indices[i+2]]))
    return absf(six)/6.0

func finish(parent: Node3D, mat: ShaderMaterial) -> void:
    mat.set_shader_parameter("wall",ImageTexture.create_from_image(wall))
    mat.set_shader_parameter("vesicles",pores.size())
    pores.resize(14)
    mat.set_shader_parameter("pockets",pores)
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = verts
    data[Mesh.ARRAY_TEX_UV] = section
    data[Mesh.ARRAY_TEX_UV2] = extent
    data[Mesh.ARRAY_INDEX] = indices
    data[Mesh.ARRAY_NORMAL] = norms
    data[Mesh.ARRAY_COLOR] = pigment
    data[Mesh.ARRAY_CUSTOM0] = centers
    data[Mesh.ARRAY_CUSTOM1] = axes
    var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
    flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
    if suspended:
        mat.set_shader_parameter("suspended",true)
        data[Mesh.ARRAY_CUSTOM2] = drift
        flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},flags)
    mesh.surface_set_material(0,mat)
    var item := MeshInstance3D.new()
    item.name = "Channels"
    item.mesh = mesh
    item.set_meta("crystal",true)
    parent.add_child(item)
