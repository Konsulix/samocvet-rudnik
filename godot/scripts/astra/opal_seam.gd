## A folded seam within one broken block. The same two geological horizons
## bound the opal at the exterior and stop refracted rays in the interior.
extends RefCounted

const Rock := preload("res://scripts/astra/opal_rock.gd")
const Relief := preload("res://scripts/astra/opal_relief.gd")
const PROFILE := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.UP)
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var phase: float
var width: float
var offset: float
var dip: float
var slant: float
var turn: float
var run: float
var heave: float
var frame: Transform3D

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x56a92413
    noise.seed=rng.randi()
    noise.frequency=2.86
    noise.fractal_gain=0.46
    phase=rng.randf()*TAU
    width=rng.randf_range(0.213,0.37)
    offset=rng.randf_range(-0.69,0.69)
    dip=rng.randf_range(-0.183,0.183)
    slant=rng.randf_range(-0.14,0.14)
    turn=rng.randf_range(1.7,3.8)
    run=rng.randf_range(0.086,0.183)
    heave=rng.randf_range(-0.056,0.056)
    var tilt := rng.randf_range(-0.22,0.12)
    var angle := rng.randf_range(0.18,1.39)*(-1 if rng.randf()<0.5 else 1)
    frame=Transform3D(Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)

# Centre line and half-thickness. This lives in the bed, independent of
# tessellation, so both contacts continue correctly around an exposed heel.
func horizon(x: float, z: float) -> Vector2:
    var a := turn*x+phase+z*0.74
    var vein := noise.get_noise_2d(x,z)
    var slip := smoothstep(-0.066,0.018,x+z*0.28+0.096*vein+offset)
    var centre := run*sin(a)+0.016*sin(2.38*a)+z*dip+heave*slip+0.082*vein
    var span := width*(1.0+offset*x+0.26*sin(1.63*a+1.36)+0.31*vein)
    return Vector2(centre,maxf(0.052,span))

func polish(p: Vector3) -> float:
    var span := horizon(p.x,p.z)
    return smoothstep(-0.047,0.052,span.y-absf(p.y-span.x))

func grow(root: Node3D, sd: int, kind: int, mat: ShaderMaterial) -> Dictionary:
    var depth := rng.randf_range(0.384,0.56)
    var height := rng.randf_range(0.56,0.769)
    var rock := Rock.new(sd,kind)
    height*=Rock.margin(root)
    rock.block(Vector3(1.05,height,depth),98,Vector3.ZERO,polish)
    rock.skin.break_edge(root,Vector3(1.0,0.43,0.27),true)
    var volume := Relief.new()
    for j in Relief.SIDE:
        var z := (j+0.5)/Relief.SCALE-Relief.EXTENT
        for i in Relief.SIDE:
            var x := (i+0.5)/Relief.SCALE-Relief.EXTENT
            var layers := horizon(x,z)
            var k := 2*(j*Relief.SIDE+i)
            volume.data[k]=layers.x-layers.y
            volume.data[k+1]=-layers.x-layers.y
    volume.seal()
    volume.behind(mat,Transform3D(PROFILE,Vector3.ZERO))
    rock.paint(mat)
    mat.set_shader_parameter("wear",rng.randf_range(0.14,0.68))
    Relief.new().inside(mat,rock.skin)
    root.set_meta("rock_mineral",Rock.TYPES[kind])
    var block := rock.skin.create("Seam",mat,root,frame)
    block.set_meta("base",true)
    # Integrate the vertical fraction occupied by silica. Clamping the
    # primitive to the two geological horizons splits even inclined beds.
    var heights := PackedFloat32Array()
    for p in rock.skin.points:
        var span := horizon(p.x,p.z)
        heights.append(clampf(p.y-span.x,-span.y,span.y))
    var fill := 0.0
    var pts := rock.skin.points
    var idx := rock.skin.indices
    for i in range(0,idx.size(),3):
        var a := idx[i]
        var b := idx[i+2]
        var c := idx[i+1]
        var projected := (pts[b]-pts[a]).cross(pts[c]-pts[a]).y
        fill+=projected*(heights[a]+heights[b]+heights[c])
    block.set_meta("opal_fill",minf(rock.skin.volume,absf(fill)/6.0))
    var start := horizon(-0.43,0.8*depth)
    var end := horizon(0.42,0.8*depth)
    var low := horizon(-offset*0.52,0.8*depth)
    return {
        body=rock.skin.anchor(frame,Vector3(-0.43,start.x,depth)),
        flash=rock.skin.anchor(frame,Vector3(0.42,end.x,depth)),
        seam=rock.skin.anchor(frame,Vector3(-offset*0.52,low.x-low.y-0.02,depth))
    }
