## An opal seam preserved the split second of a lightning strike.
extends RefCounted

const Rock := preload("res://scripts/astra/opal_rock.gd")
const Nodule := preload("res://scripts/astra/opal_nodule.gd")
const Discharge := preload("res://scripts/astra/opal_discharge.gd")
var rng := RandomNumberGenerator.new()
var side: float
var frame: Transform3D
var ledge := Nodule.new()

func _init(sd: int) -> void:
    rng.seed=sd ^ 0x4abc0351
    side=-1.0 if rng.randf()<0.5 else 1.0
    var tilt := rng.randf_range(-0.09,0.08)
    var roll := rng.randf_range(-0.284,0.413)*side
    frame=Transform3D(Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,tilt),Vector3.ZERO)

func window() -> void:
    var dims := Vector3(rng.randf_range(0.701,0.946),rng.randf_range(1.092,1.204),rng.randf_range(0.503,0.667))
    var cuts := PackedVector4Array()
    for i in 8:
        var a := (i+rng.randf_range(-0.251,0.27))*TAU/8
        var distance := rng.randf_range(0.76,1.033)
        cuts.append(Vector4(cos(a)*side,sin(a),rng.randf_range(-0.22,0.22),distance))
    cuts[1]=Vector4(0.88*side,0.575,-0.083,rng.randf_range(0.67,0.796))
    cuts[3]=Vector4(-0.72*side,0.347,0.018,rng.randf_range(0.521,0.745))
    cuts[5]=Vector4(-0.798*side,-0.86,0.068,rng.randf_range(0.679,0.732))
    cuts[6]=Vector4(0.01,-1,0.038,0.783)
    cuts.append(Vector4(rng.randf_range(-0.122,0.115),0.032,1,0.746))
    cuts.append(Vector4(-0.14,0.021,-1,0.719))
    cuts.append(Vector4(-0.729*side,0.53,0.54,1.018))
    cuts.append(Vector4(0.81*side,0.15,-0.54,1.018))
    ledge.make(rng,dims,72,rng.randf_range(0.19,0.59),true,cuts)

func bank(sd: int, kind: int, root: Node3D, mat: ShaderMaterial) -> void:
    var bed := Rock.new(sd,kind)
    var centre := Vector3(0.398*side,-0.336,-0.218)
    var size := Vector3(rng.randf_range(0.479,0.71),rng.randf_range(0.849,0.993),rng.randf_range(0.314,0.46))
    size.x*=Rock.margin(root)
    bed.block(size,78,centre)
    var slope := rng.randf_range(0.013,0.206)
    for i in bed.skin.points.size():
        var p := bed.skin.points[i]
        p.x-=side*slope*p.y
        p.y+=0.19*side*(p.x-centre.x)
        # Recess the entire channel including the spur closest to
        # the viewer. Only the shoulder and the foot still lap the glass.
        var wall := p.x*side+0.123*p.y
        var lip := maxf(smoothstep(0.277,0.747,wall),1.0-smoothstep(-1.123,-0.566,p.y))
        p.z+=smoothstep(-0.641,0.062,p.z)*(-0.456+0.721*lip)
        bed.skin.points[i]=p
    bed.skin.smooth()
    bed.profile()
    bed.beneath(mat,Transform3D.IDENTITY)
    bed.touch(Transform3D.IDENTITY,ledge.axes,ledge.cuts)
    bed.mount(root,frame)

func grow(root: Node3D, sd: int, kind: int, mat: ShaderMaterial) -> Dictionary:
    window()
    bank(sd,kind,root,mat)
    var strike := Discharge.new(sd,side)
    strike.expose(mat)
    ledge.mount(root,mat,frame)
    return {
        body=ledge.site(Vector3(-0.54*side,0.17,0.79)),
        flash=ledge.site(Vector3(0.58*side,0.124,0.78)),
        bolt=ledge.window_site(strike.on_fault(strike.main[4],0))
    }
