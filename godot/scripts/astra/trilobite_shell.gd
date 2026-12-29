## The axial furrows continue from glabella to pygidium. The cross sections
## describe both sides of each free tergite, including the articulating lip.
extends RefCounted

const Testa = preload("res://scripts/astra/trilobite_mesh.gd")
const NECK := 0.63
const END := -0.69
const ARC := 0.745

var skin: Testa
var rng: RandomNumberGenerator
var segments := 10
var width := 1.0
var axis := 1.0
var crown := 1.0
var sweep := 1.0
var cheek := 1.0
var eye_scale := 1.0
var small := false
var compact := false # reduced sampling for specimens embedded in bone
var thorns := false
var janus := false
var damage := 0.0
var pins := {}
var tail_span := 0.57
var grit := 1.0
var waist := 0.0
var bead_height := 1.0
var flange := 0.0
var scratch := 0.0
var inclusions := false
var replacement := false
var fractures := PackedInt32Array()
var inlays := PackedInt32Array()
var seams := PackedInt32Array()

# Continuous allometry, independent of both phenotype and weather. Narrow
# long shields can have high relief, broad ones a flat, beaded axial ridge.
func vary(sd: int) -> void:
    var shape := RandomNumberGenerator.new()
    shape.seed = sd ^ 0x6a2c83f
    width = shape.randf_range(0.76,1.22)
    axis = shape.randf_range(0.76,1.17)
    crown = shape.randf_range(0.83,1.17)
    tail_span = shape.randf_range(0.45,0.72)
    sweep = shape.randf_range(0.47,1.32)
    cheek = shape.randf_range(0.17,0.84)
    waist = shape.randf_range(-0.09,0.045)
    bead_height = shape.randf_range(0.22,2.4)
    flange = shape.randf_range(-0.085,0.09)
    grit = shape.randf_range(0.41,1.56)
    scratch = shape.randf_range(-0.66,0.66)


func configure(mesh: Testa, dice: RandomNumberGenerator, young := false) -> void:
    skin = mesh
    rng = dice
    small = young
    segments = rng.randi_range(8,12) if not small else 8
    width = rng.randf_range(0.90,1.10)
    axis = rng.randf_range(0.88,1.09)
    crown = rng.randf_range(0.92,1.09)
    sweep = rng.randf_range(0.69,1.16)
    cheek = rng.randf_range(0.22,0.65)
    eye_scale = rng.randf_range(0.89,1.09)
    tail_span = rng.randf_range(0.50,0.62)
    grit = rng.randf_range(0.65,1.27)

func sculpt() -> void:
    if janus: cheek = minf(cheek,0.42)
    shield()
    for side in [-1,1]:
        eye(side)
        genal(side)
    thorax()
    if janus: mirror_head()
    else: pygidium()
    if not small: tubercles()

# Reverse both directions of the warp to meet the last joint.
func mirror_head() -> void:
    var before := skin.pose
    var front := pins.duplicate()
    var length := crown
    skin.pose.basis = before.basis*Basis(Vector3.BACK,PI)
    skin.sway = -skin.sway
    skin.skew = -skin.skew
    crown *= rng.randf_range(0.881,0.982)
    shield()
    for side in [-1,1]:
        eye(side)
        genal(side)
    tubercles()
    front["janus"] = pins.brow
    pins = front
    crown = length
    skin.pose = before
    skin.sway = -skin.sway
    skin.skew = -skin.skew

static func bell(t: float) -> float:
    return exp(-t*t)

# Across the cephalon: a narrow occipital ring, three pairs of muscle
# furrows and the inflated, anteriorly expanding median lobe.
func face(u: float, v: float) -> Vector3:
    var s := absf(u)
    var arc := sqrt(maxf(0.0,1.0-0.987*s*s))
    var back := NECK - 0.116*pow(s,5.0) - 0.032*bell((s-0.33)*6.0)
    var x := ARC*width*u*(1.0+flange*bell((v-0.31)*3.1))
    var y := lerpf(back,NECK + 0.716*crown*arc,v)
    var radial := sqrt(s*s+(1.0-s*s)*v*v)
    var r := 1.0-radial
    var axial := s/(axis*(0.296+0.099*smoothstep(0.16,0.74,v)))
    var fork := sqrt(axial*axial + pow(maxf(0.0,v-0.48)*2.46,2))
    var ridge := 0.163*pow(clampf(1.0-pow(fork*0.98,3.8),0.0,1.0),0.67)
    ridge += 0.047*bell((v-0.61)*3.9)*bell(axial*1.6)
    ridge -= 0.029*bell((fork-1.026)*12.0)
    var f := v-0.094*minf(1.0,axial*axial)
    var scars := bell((f-0.156)*39.0) + 0.93*bell((f-0.276)*37.0) + 0.7*bell((f-0.396)*32.0)
    ridge -= 0.049*bell((axial-0.736)*4.0)*scars
    var z := 0.039 + 0.228*sqrt(maxf(0.0,1.0-radial*radial))
    z += ridge * smoothstep(0.023,0.125,r)
    z -= 0.056*bell((v-0.103+0.018*cos(s*10.0))*31.0)*smoothstep(0.02,0.16,r)
    z += 0.048*bell((s-0.574)*6.9)*bell((v-0.46)*3.55)
    z -= 0.047*bell((r-0.126)*29.0)
    z += 0.019*bell((r-0.053)*45.0)
    z -= 0.062*bell((v+0.018)*32.0)
    # The shallow impact on the glabella also lowers the bases of its
    # granules. The second chip takes the actual margin on both surfaces.
    if damage>0.0:
        var notch := bell((u-scratch)*10.7)*smoothstep(0.71,0.995,v)
        var pit := bell((u+0.29*scratch)*11.8)*bell((v-0.42-0.34*scratch)*9.4)
        var wear := smoothstep(0.18,0.93,damage)
        if notch+pit>0.001:
            var shape := 1.0+0.48*skin.weather.get_noise_2d(x*4.3,y*4.3)
            z -= wear*(0.058*notch+0.135*pit)*shape
            y -= damage*notch*(0.055+0.118*wear)*shape
    return Vector3(x,y,z)

func shield() -> void:
    var w := 24 if compact else (48 if small else 104)
    var h := 13 if compact else (23 if small else 48)
    for underside in [false,true]:
        for j in h+1:
            var v := float(j)/h
            for i in w+1:
                var u := sin((float(i)/w-0.5)*PI)
                var q := face(u,v)
                var r := 1.0 - sqrt(u*u+(1.0-u*u)*v*v)
                var s := absf(u)
                if underside:
                    # Inrolled doublure outside the ventral hypostome.
                    var plate := sqrt(u*u*11.4+(v-0.48)*(v-0.48)*6.31)
                    var margin := bell((plate-0.97)*8.0)
                    q.z = -0.024 - (0.046+0.042*bell(s*2.9))*sqrt(r) + 0.021*bell((r-0.142)*40.0)
                    q.z -= 0.052*smoothstep(0.04,0.52,1.0-plate) + 0.017*margin
                    q.z += 0.017*bell((v-0.384+s*s)*23.0)*bell(s*4.4)
                    skin.add(q,Color(0.49+0.21*bell((r-0.082)*16.0)+0.20*margin,0.08+0.42*margin,0.18,0))
                else:
                    var lip := bell((r-0.051)*34.0)
                    var trough := bell((r-0.126)*31.0)
                    var axial := s/(axis*(0.296+0.099*smoothstep(0.16,0.74,v)))
                    var fork := sqrt(axial*axial+pow(maxf(0.0,v-0.48)*2.46,2.0))
                    var base := 1.0 - 0.45*trough - 0.44*bell((fork-1.03)*12.0)
                    base -= 0.4*bell((v-0.103+0.018*cos(s*10.0))*31.0)+0.41*bell(v*38.0)
                    base -= 0.58*bell((s-0.543)*6.1)*bell((v-0.46)*4.6)
                    skin.add(q,Color(clampf(base,0.24,1.0),0.76*lip+0.22*bell((fork-0.9)*10.0),0,0))
        skin.patch(w+1,h+1,underside)
    skin.rim(w+1,h+1)
    var center := skin.p.size()-2*(w+1)*(h+1)+roundi(w*0.5)
    pins.brow = center+roundi(0.61*h)*(w+1)
    pins.crown = center+roundi(0.35*h)*(w+1)

# Grainy tubercles are part of the cuticle. Set them in local tangent
# planes, then bury the foot of each shallow dome in the glabella.
func tubercles() -> void:
    for j in 15:
        for i in 12:
            var u := (i-5.5+0.38*(j%2)+rng.randf_range(-0.4,0.4))*0.053
            var v := 0.196 + (j+rng.randf_range(-0.36,0.36))*0.046
            if u*u*11.4+(v-0.534)*(v-0.534)*9.1 > 1.0 or rng.randf()<0.20: continue
            var q := face(u,v)
            var tangent := (face(u+0.002,v)-q).normalized()
            var normal := tangent.cross(face(u,v+0.002)-q).normalized()
            var r := grit*rng.randf_range(0.006,0.019)
            var form := Basis(tangent*r,normal.cross(tangent)*r,normal*r*0.68)
            skin.bead(q-normal*(r*0.25),form,Color(1.0,0.29,0,0),7,3,0.01,0.72)

# Schizochroal eyes. The crescent-shaped visual field wraps around the
# free cheek. Individual lenses are nested into the dark sclera.
func eye_point(side: int, t: float, h: float) -> Vector3:
    var v := 0.446 + 0.205*t*eye_scale
    var u := side * (0.491+0.064*(1.0-t*t))
    var anchor := face(u,v)
    var rad := eye_scale * sqrt(maxf(0.0,1.0-t*t))
    var s := sin(h)
    var co := cos(h)
    return anchor + Vector3(side*rad*(0.118*s+0.017*co),0.0,rad*(0.151*co-0.031*s)-0.011)

func eye(side: int) -> void:
    var w := 10 if compact else (18 if small else 32)
    var h := 9 if compact else (16 if small else 24)
    for j in h+1:
        var t := 0.997*sin((float(j)/h-0.5)*PI)
        for i in w+1:
            var a := lerpf(-2.04,1.97,float(i)/w)
            var q := eye_point(side,t,a)
            var pocket := smoothstep(-0.49,-0.27,a)*(1.0-smoothstep(1.29,1.54,a))
            skin.add(q,Color(0.91-0.42*pocket,0.80*bell((a+0.61)*5.0),pocket,0))
    skin.patch(w+1,h+1,side<0)
    var steps := 4 if compact else (6 if small else 9)
    for j in steps:
        var t := sin(lerpf(-1.015,1.015,float(j)/(steps-1)))
        var count := roundi((4.25 if small else 6.7)*sqrt(1.0-t*t))
        for i in count:
            var a := -0.31+(i+0.32+0.35*(j%2))*1.69/count
            var q := eye_point(side,t,a)
            var along := (eye_point(side,t+0.003,a)-q).normalized()
            var across := (eye_point(side,t,a+0.003)-q).normalized()*side
            var normal := across.cross(along).normalized()
            var rad := rng.randf_range(0.0149,0.0163)*eye_scale*(1.42 if small else 1.0)
            var axes := Basis(across,normal.cross(across)*1.038,normal*0.58)*rad
            var shine := rng.randf_range(0.65,1.0)
            var inset := -0.32 if shine<0.655+damage*0.09 else -0.052
            if not small: septum(q,axes)
            skin.bead(q+normal*rad*inset,axes,Color(shine,0.3,0.0,1.0),6 if small else 8,3,-0.25,0.49)

# Polygonal septa seat each lens in the sclera. The outside skirt meets
# the curved visual field even where a chipped lens sits much lower.
func septum(q: Vector3, axes: Basis) -> void:
    const PROFILE := [Vector2(1.11,-0.24),Vector2(1.01,0.24),Vector2(0.87,0.39),Vector2(0.76,-0.08)]
    for j in PROFILE.size():
        var r: Vector2 = PROFILE[j]
        var shade := 0.82 if j==2 else (0.66 if j==1 else 0.42)
        for i in 6:
            var a := (i+0.5)*TAU/6.0
            skin.add(q+axes*Vector3(r.x*cos(a),r.x*sin(a),r.y),Color(shade,0.12,0.76,0.0))
    skin.patch(6,PROFILE.size(),false,true)

# A tapering continuation of the cheek, with a low double keel.
func genal(side: int) -> void:
    var length := cheek if not thorns else 1.32
    var path := PackedVector3Array()
    var radii := PackedVector2Array()
    var rings := 9 if compact else (14 if small else 26)
    var rank := rng.randf()
    var cut := 1.0 - rng.randf_range(0.18,0.74)*smoothstep(0.0,0.62,damage-0.71*rank)
    for i in rings+1:
        var t := float(i)*cut/rings
        var x := width*(0.515+0.209*(1.0-exp(-8.1*t))+0.048*t*t)
        var y := 0.797-(0.27+length)*t
        var z := 0.069+0.044*bell((t-0.15)*6.0)+0.086*t*t
        if thorns:
            # Sweep outside the pleural fan before turning back into it.
            x += 0.62*pow(sin(t*PI*0.604),1.41)
            z += 0.092*sin(PI*t)
        var w := 0.115*pow(1.01-t,1.06)*width
        path.append(Vector3(side*x,y,z))
        radii.append(Vector2(w,0.74*w))
    horn(path,radii)

func horn(points: PackedVector3Array, radii: PackedVector2Array) -> void:
    var count := 6 if compact else (8 if small else 14)
    for j in points.size():
        var dir := (points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
        var across := Vector3.BACK.cross(dir).normalized()
        var up := dir.cross(across)
        for i in count:
            var a := i*TAU/count
            var r := radii[j]
            var keel := pow(maxf(0.0,sin(a)),18.0)
            var q := points[j]+across*(r.x*cos(a))+up*(r.y*(sin(a)+keel*0.33))
            skin.add(q,Color(0.67+0.32*sin(a),0.14+0.69*keel,0,0))
    skin.patch(count,points.size(),false,true)
    var b := skin.p.size()-count
    for i in range(1,count-1):
        skin.ix.append(b)
        skin.ix.append(b+i+1)
        skin.ix.append(b+i)

# Profile coordinates around one tergite. x is a fraction of the pitch,
# y is relief, z is cavity light and w is the abrasion on a raised edge.
const RIB := [
    Vector4(-0.49,-0.41,0.22,0.06),Vector4(-0.53,0.27,0.42,0.06),
    Vector4(-0.455,0.72,0.87,0.87),Vector4(-0.345,0.92,1.0,0.49),
    Vector4(-0.174,1.00,1.0,0.13),Vector4(-0.02,0.98,1.0,0.06),
    Vector4(0.127,0.84,0.93,0.07),Vector4(0.235,0.65,0.76,0.02),
    Vector4(0.342,0.54,0.61,0.24),Vector4(0.442,0.26,0.45,0.12),
    Vector4(0.55,-0.26,0.27,0.02),Vector4(0.52,-0.61,0.23,0.01),
    Vector4(0.46,-1.0,0.36,0.00),Vector4(0.20,-1.1,0.68,0.09),
    Vector4(-0.31,-1.06,0.58,0.16),Vector4(-0.46,-1.0,0.37,0.01)
]

func span(t: float) -> float:
    if janus: return width*(0.644-0.081*sin(PI*t))
    return width * (0.646+(0.052+waist)*sin(PI*t)-0.126*t*t)

func rachis(t: float) -> float:
    if janus: return width*axis*(0.228-0.048*sin(PI*t))
    return width * (0.229-0.042*t-0.018*t*t)*axis

func reach(t: float, f: float) -> float:
    if janus: return pow(f,2.38)*(0.115+0.045*sweep)*cos(PI*t)
    return pow(f,2.38)*(0.084+sweep*(0.053+0.155*t))

func thorax(rows := -1) -> void:
    var pitch := (NECK*2.0 if janus else NECK-END)/segments
    var steps := 10 if compact else (19 if small else 35)
    for j in (segments if rows<0 else rows):
        var t := (j+0.5)/segments
        var mid := NECK - pitch*(j+0.5)
        var a := rachis(t)
        var w := span(t)
        var lump := rng.randf_range(0.95,1.04)
        # Always draw the same faults. Their extent alone changes with
        # condition, so restoration cannot exchange a head, pose or palette.
        var rank := rng.randf()
        var clipped_side := -1 if rng.randf()<0.5 else 1
        var cut := rng.randf_range(0.40,0.91)
        var sugar := inclusions and j in [2,4,6]
        var broken := smoothstep(0.0,0.49,damage-0.77*rank)
        if sugar: broken = maxf(broken,0.39+damage*0.49)
        if thorns and j%2==1: broken *= 0.16
        var gap := broken*cut
        var hollow := smoothstep(0.10,0.84,damage-0.46*(1.0-rank))
        var scoop := 0.41+0.36*rank
        var seam_row := replacement and (j==roundi(segments*0.41) or j==roundi(segments*0.64))
        var first := skin.p.size()
        for k in 2*steps+1:
            var u := float(k-steps)/steps
            var side := signf(u)
            var r := absf(u)
            # Allocate extra rows at the narrow axial furrows.
            var ax := minf(1.0,r/0.4)
            # Reparameterise every row of a shortened pleura. Folding the
            # old tip back over its neighbours would invert the triangles.
            var along := maxf(0.0,(r-0.4)/0.6)
            var loss := gap if side==clipped_side else 0.0
            var f := along*(1.0-loss)
            var tip := smoothstep(0.872,1.0,f)
            var x := side*(a*ax+(w-a)*f)
            var cleft := smoothstep(0.71,0.98,along)*minf(1.0,loss*4.0)
            var bowl := hollow*bell((f-scoop)*9.8) if side!=clipped_side else 0.0
            if sugar and side==clipped_side:
                bowl = maxf(bowl,0.93*bell((along-0.745)*7.8))
            var valley := bell((r-0.4)*23.0)
            var axis_dome := pow(maxf(0.0,1.0-pow(ax,2.8)),0.72)
            var knob := bell((ax-0.76)*6.7)
            var flank := sin(pow(f,0.8)*PI)
            var elbow := bell((f-0.19)*6.2)
            var y := mid+(-0.032*ax*ax+0.029*elbow)*(cos(t*PI) if janus else 1.0)-reach(t,f)
            var z := 0.222-0.057*(0.0 if janus else t*t)+0.019*sin(t*PI)
            z += 0.123*axis_dome+0.038*elbow-0.028*valley+0.019*knob
            z += (0.026*flank - 0.152*f*f - 0.023*tip)*(1.0 if janus else 1.0-0.29*t)
            var relief := pitch*lump*(0.525-0.215*tip+0.095*knob-0.21*valley)
            var nipple := bell((r-0.282)*23.0) + 0.74*bell((f-0.423)*15.0)
            var base := -(0.014+0.068*(1.0-r*r))+0.018*valley-0.013*elbow
            var bevel := smoothstep(0.68,1.0,f)
            for i in RIB.size():
                var v: Vector4 = RIB[i]
                var ofs := v.x*(1.0+0.18*f-0.56*tip)
                var q := Vector3(x,y+pitch*ofs,z)
                var dorsal := i<11
                if dorsal:
                    var split := bell((v.x-0.19+0.37*f)*7.0) * smoothstep(0.0,0.31,f)
                    q.z += relief*(v.y-0.46*split)
                    q.z += 0.033*bead_height*nipple*bell((v.x+0.08)*5.8)
                    q.z -= 0.054*maxf(0.0,-v.y)
                else:
                    q.z = base + (v.y+1.0)*0.08
                    if i==11: q.z = lerpf(base,z,0.64)
                var shade := v.z*(1.0-0.65*valley)
                var crust := v.w*(1.0-0.63*valley)+0.26*bevel
                if dorsal:
                    shade *= 1.0-0.31*bell((v.x-0.19+0.37*f)*8.0)*smoothstep(0.0,0.25,f)
                var scar := 0.0
                if cleft+bowl>0.001:
                    var fissure := skin.weather.get_noise_3dv(q*4.2)
                    q.x -= side*cleft*(0.015+0.059*v.x+0.032*fissure)
                    if dorsal:
                        scar = maxf(bowl*bell((v.x+0.022)*2.8),cleft*0.89)
                        q.z = maxf(base+0.021,q.z-(0.077+0.055*fissure)*scar)
                        shade *= 1.0-0.48*scar
                        crust = maxf(crust,scar)
                        if sugar and side==clipped_side and along>=0.58 and along<0.92 and i>=3 and i<=6:
                            fractures.append(skin.p.size())
                if seam_row and not small and i==4 and ax>0.9 and f>0.13 and f<0.61 and scar<0.13:
                    inlays.append(skin.p.size())
                skin.add(q,Color(shade,crust,0.0 if dorsal else 0.21,0.205*scar))
            if k==steps and j==roundi(segments*0.37):
                pins.rachis = skin.p.size()-RIB.size()+4
            if k==roundi(steps*0.75) and j==roundi(segments*0.63):
                pins.vein = skin.p.size()-RIB.size()+4
            if absi(k-steps)==roundi(0.79*steps) and j==roundi(segments*0.16):
                var candidate := skin.p.size()-RIB.size()+4
                if not pins.has("curve") or skin.p[pins.curve].z<skin.p[candidate].z:
                    pins.curve = candidate
        skin.patch(RIB.size(),2*steps+1,true,true)
        if seam_row and not small:
            # One exposed ribbon on the actual indexed shell. Native silver
            # intersects just these triangles, never a proxy for the rock.
            for k in range(2,2*steps-2):
                if absi(k-steps)<int(0.51*steps): continue
                var b := first+k*RIB.size()
                for i in range(3,6):
                    var x := b+i
                    seams.append_array(PackedInt32Array([x,x+1,x+RIB.size(),x+1,x+RIB.size()+1,x+RIB.size()]))
        var left := skin.p.size()-RIB.size()*(2*steps+1)
        var right := skin.p.size()-RIB.size()
        for i in range(1,RIB.size()-1):
            skin.ix.append(left)
            skin.ix.append(left+i+1)
            skin.ix.append(left+i)
            skin.ix.append(right)
            skin.ix.append(right+i)
            skin.ix.append(right+i+1)

# The last ribs fuse and fan out into the rim of a single tail shield.
func pygidium(facets := 0) -> void:
    var w := facets if facets>0 else (22 if compact else (40 if small else 84))
    var h := roundi(w*0.56) if facets>0 or compact else (24 if small else 47)
    var tip := span(1.0)
    var axis_end := rachis(1.0)
    var bands := rng.randi_range(5,7)
    for underside in [false,true]:
        for j in h+1:
            var t := 0.998*sin((1.0-float(j)/h)*PI*0.5)
            var f := sqrt(1.0-t*t)
            for i in w+1:
                var u := sin((float(i)/w-0.5)*PI)
                var x := u*tip*f
                var a := absf(x)/maxf(0.017,axis_end*(1.0-0.93*t))
                var s := absf(u)
                var flank := maxf(0,(s*tip-axis_end)/(tip-axis_end))
                var y := END-tail_span*t-(reach(1.0,flank)+0.021)*(1.0-t)
                var torn := smoothstep(0.27,0.88,damage)*smoothstep(0.50,0.937,t)
                var nick := torn*bell((u+scratch*0.87)*5.1)
                if nick>0.001: y += nick*(0.126+0.062*skin.weather.get_noise_2d(x*3.1,y*3.1))
                var r := 1.0-sqrt(t*t+u*u*(1.0-t*t))
                var rim := bell((r-0.075)*32.0)
                var edge := bell((r-0.143)*38.0)
                var wave := t+0.057*minf(1.0,a*a)-0.16*flank*flank*(1.0-t)
                var rib := 0.5-0.5*cos(TAU*bands*wave)
                var z := 0.039 + 0.142*sqrt(r)+0.071*sin(s*PI)*f
                z += 0.134*pow(maxf(0.0,1.0-pow(a,2.5)),0.78)*smoothstep(0.15,0.52,1.0-t)
                var seam := bell((a-1.08)*6.1)*smoothstep(0.19,0.42,1.0-t)
                var rel := smoothstep(0.115,0.30,r)
                z += 0.043*rib*rel+0.012*rim-0.023*edge-0.031*seam
                if underside:
                    z = -0.024-0.066*r-0.014*rim+0.019*edge-0.012*rib*rel
                    skin.add(Vector3(x,y,z),Color(0.51+0.19*rim-0.21*edge,0.11,0.22,0.0))
                else:
                    var light := 0.94-0.42*seam-0.38*edge-(1.0-rib)*0.37*rel-0.25*bell(t*38.0)
                    skin.add(Vector3(x,y,z-0.036*nick),Color(light-0.19*nick,0.69*rim+0.28*rib*rel,0,0.20*nick))
        skin.patch(w+1,h+1,underside)
    skin.rim(w+1,h+1)
