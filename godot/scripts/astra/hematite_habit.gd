## The growth front either outran its centre (skeletal plate) or
## crystallised freely on both ends of a tilted tabular nucleus.
extends RefCounted

const Cut := preload("res://scripts/astra/hematite_cut.gd")
const Floater := preload("res://scripts/astra/common/floater.gd")

var cut: Cut
var rng := RandomNumberGenerator.new()
var end := 0
var daughter := 0
var focus := Vector3.ZERO

func _init(sd: int, shape: Cut) -> void:
    cut = shape
    rng.seed = sd ^ 0x167194c5

func f(low: float, high: float) -> float:
    return rng.randf_range(low,high)

func free_growth() -> Vector3:
    Floater.grow(rng,_both,f(1.71,2.1),f(0.52,0.72),rng.randi_range(4,8))
    return focus

func _both(foot: Vector3, up: Vector3, length: float, width: float, spin: float, _double_ended: bool) -> void:
    var main := end==0
    var x := up.cross(Vector3.BACK).normalized()
    x = x.rotated(up,(0.17+0.29*sin(spin))*cut.roll.hand if main else spin)
    var frame := Basis(x,up,x.cross(up))
    var p := foot+up*length*0.5
    if not main:
        # Locate a real seat on the old nucleus. Keep the subsidiary
        # twins crossing that point even if their outer tips are long.
        var axis := focus.normalized()
        var start := axis*axis.dot(foot)
        var radial := foot-start
        var seat := cut.surface_point(0,end,start,radial)
        p = seat+up*length*0.24
    var thick := width*f(0.24,0.44) if main else width*f(0.13,0.31)
    var film := f(0.79,1.0) if cut.roll.peacock else 0.0
    # Mica favours one generation on the leading side of the spine.
    var red := 0.0
    if not main:
        if cut.roll.sanguine and (daughter==0 or (p.z>0.0 and daughter%2==0)): red = f(0.77,0.96)
        daughter+=1
        length *= f(0.61,0.92)
        thick *= 0.63 if red>0.0 else 0.86
    cut.plate(p,frame,width,0.5*length,thick,Cut.Shape.TABULAR,2,red,film)
    if main:
        focus = up*length*0.39
        end = cut.body.positions.size()
        if cut.roll.sanguine:
            # A second generation nucleates on the exposed upper step.
            var p0 := p+up*length*0.24-x*width*0.31
            var seat := cut.surface_point(0,end,p0,frame.z)
            for j in 6:
                var twig := frame.rotated(frame.z,0.59+0.12*j).rotated(up,0.24-0.09*j)
                var tip := seat+twig.y*width*f(0.06,0.19)
                cut.plate(tip,twig,width*f(0.14,0.26),width*f(0.22,0.43),
                        width*f(0.029,0.057),Cut.Shape.TABULAR,1,0.96,0.0)
    for i in (6 if main else 3):
        var sign_d := -1.0 if i%2 else 1.0
        var edge := frame.x*width*f(-0.4,0.51)+up*length*f(-0.17,0.19)
        var q := p+edge+frame.z*thick*sign_d*f(0.76,1.02)
        var size := width*f(0.36,0.92)
        var twin := frame.rotated(frame.z,f(-0.29,0.34)).rotated(up,f(-0.18,0.21))
        var pigment := red if i!=1 else 0.0
        cut.plate(q,twin,size,length*f(0.22,0.42),thick*f(0.22,0.47),Cut.Shape.TABULAR,2,pigment,film,0.85)
    if not main:
        var root := p-up*length*0.16
        for j in rng.randi_range(5,9):
            var q := root+frame.x*f(-0.49,0.49)*width+up*length*f(-0.12,0.14)
            var tiny := frame.rotated(frame.z,f(-0.72,0.67)).rotated(up,f(-0.91,0.52))
            var r := width*f(0.24,0.65)
            cut.plate(q,tiny,r,r*f(1.0,1.9),r*0.19,Cut.Shape.SCALE,1,red*f(0.26,0.92),film*0.68,0.78)

# A stack of stepped hopper crystals. The opening is a real irregular
# polygon, off-centre in the outer tablet and visible from either side.
func skeleton() -> Vector3:
    var hand := cut.roll.hand
    var n := Vector3(hand*f(-0.28,0.35),f(0.09,0.39),1.0).normalized()
    var base := Cut.facing(n).rotated(n,hand*f(0.19,0.62))
    var p := Vector3(-hand*f(0.02,0.21),0.23,-0.063)
    var w := f(0.59,0.83)
    var h := f(0.79,0.99)
    var plate := PackedVector2Array([Vector2(-0.42,-1.0),Vector2(0.74,-0.84),Vector2(1.0,0.17),
            Vector2(0.25,1.0),Vector2(-0.77,0.82),Vector2(-1.0,-0.23)])
    var count := rng.randi_range(4,6)
    var twist := hand*f(-0.23,0.29)
    var eye := Vector2(f(-0.16,0.18),f(-0.06,0.17))
    for j in count:
        var k := float(j)/(count-1)
        var frame := base.rotated(n,twist*k)
        var layer := p+n*(0.092*(j-count/2.0))+base.x*w*(0.21*k-0.09)
        var path := PackedVector2Array()
        for i in plate.size():
            var a := plate[i]
            var b := plate[(i+1)%plate.size()]
            var t := f(0.18,0.73)
            path.append(a*f(0.92,1.05))
            if rng.randf()>0.61: continue
            path.append(a.lerp(b,t))
            path.append(a.lerp(b,t+0.027)*f(0.89,0.97))
            path.append(a.lerp(b,t+0.084)*f(0.92,0.98))
            path.append(a.lerp(b,t+0.14))
        _frame(layer,frame,path,eye,Vector2(w,h),k)
    # Renewed growth along one shoulder and down into the matrix.
    focus = p+base.y*h*0.66+n*0.21
    var full := cut.body.positions.size()
    for side: float in [-1.0,1.0]:
        var at := p+base.x*w*side*0.71-base.y*h*f(0.09,0.27)
        var start := f(-0.21,0.57)
        for j in rng.randi_range(8,15):
            var t := rng.randf()
            var pos := at+base.y*h*(start-t*0.67)+n*f(-0.11,0.17)
            var radial := (pos-p).slide(n).normalized()
            var mid := p+n*clampf((pos-p).dot(n),-0.092,0.051)
            var start_point := mid+radial*1.52
            var seat := cut.surface_point(0,full,start_point,-radial)
            if seat==start_point: continue
            pos = seat-radial*0.014
            var aim := base.rotated(n,side*f(-0.41,0.21)).rotated(base.y,f(-0.49,0.57))
            var size := f(0.056,0.196)*(1.08-0.44*t)
            var film := f(0.42,0.87) if cut.roll.peacock else 0.0
            var red := 0.89 if cut.roll.sanguine and side==hand else 0.0
            cut.plate(pos,aim,size,size*f(1.08,2.19),size*f(0.17,0.42),Cut.Shape.TABULAR,1,red,film)
    return focus

func _frame(p: Vector3, basis: Basis, path: PackedVector2Array, eye: Vector2, size: Vector2, k: float) -> void:
    cut.centre = p
    cut.frame = basis
    cut.gauge = f(0.059,0.082)
    cut.finish = Color(rng.randf(),cut.roll.surface,rng.randf(),0.93)
    cut.iris = f(0.71,1.0) if cut.roll.peacock else 0.0
    cut.mica = 0.82 if cut.roll.sanguine and k>0.62 and k<0.98 else 0.0
    cut.slope_u = basis.x*f(-0.09,0.072)
    cut.slope_v = basis.y*f(-0.052,0.093)
    var previous := PackedVector3Array()
    var first := PackedVector3Array()
    var inner := Vector2(0.36+0.17*k,0.43+0.17*k)
    var outer := Vector2.ONE*(1.12-0.29*k)
    var last := 0.0
    # Across the front, down into the throat, back and up the outside.
    for j in 9:
        var contour := PackedVector3Array()
        var radius: float = [1.0,0.97,0.66,0.59,0.55,0.48,0.54,0.94,1.0][j]
        var z: float = [0.33,1.0,1.0,0.53,0.53,-0.41,-1.0,-1.0,0.33][j]
        if j==8: contour = first
        else:
            for i in path.size():
                var q := path[i]
                var rim := outer*q*f(0.971,1.029)
                var opening := inner*q+eye
                var t := (radius-0.48)/0.52
                var pt := opening.lerp(rim,t)*size
                contour.append(p+basis*Vector3(pt.x,pt.y,z*cut.gauge+0.014*pt.y))
        if j==0: first=contour
        else:
            var role := Cut.Face.TABLE if j in [2,4,7] else Cut.Face.BEVEL
            for i in path.size():
                var a := previous[i-1]
                var b := previous[i]
                var c := contour[i-1]
                var d := contour[i]
                var out := basis.z
                if j==7: out = -out
                if j==5 or j==6: out = basis.z.cross(b-a)
                if j==8: out = (b-a).cross(basis.z)
                cut.tri(a,b,c,out,role,last,last,radius)
                cut.tri(c,b,d,out,role,radius,last,radius)
        previous = contour
        last = radius
