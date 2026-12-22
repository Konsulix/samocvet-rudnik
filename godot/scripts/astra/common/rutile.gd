# The common Rutile, laid: 28 thin threads inside one prism — a tangled fan, a tighter sheaf crossing it and loose
# fragments, at different depths (shaders/astra/common/rutile.gdshaderinc draws them; first made for the rock crystal).
# A species calls bind() with its lead prism and its own colour, density and place; quartz calls lay() with its own stream.
#
# frame: the prism's axes in the find's space (its y along the crystal); height: in the prism's radii, foot at y = 0;
# hand: ±1, which side the fan leans from. Opts, all optional:
#   metal   "gold" (default) | "copper" | "dark" | "silver"
#   density 0..1, how many of the threads (1: all 28)
#   thick   × the threads' radius (1: hairs)
#   tilt    × how far the fan spreads sideways (1)
#   low, high  the part of the height it fills (0, 1)
#   side    shifts it across, in radii (0)
#   width   × across and in depth (1): under 1 for a slender prism, so no thread leaves the glass
extends RefCounted

const N := 28
const KEY := "rutile"
const LABEL := "Rutile"
const METALS := {
    gold = [Vector3(0.31,0.066,0.009),Vector3(1.12,0.43,0.047),Vector3(1.0,0.64,0.15),Vector3(1.0,0.85,0.46)],
    copper = [Vector3(0.23,0.034,0.012),Vector3(1.05,0.24,0.062),Vector3(1.0,0.43,0.19),Vector3(1.0,0.72,0.51)],
    dark = [Vector3(0.008,0.006,0.010),Vector3(0.058,0.037,0.035),Vector3(0.10,0.071,0.068),Vector3(0.36,0.31,0.33)],
    silver = [Vector3(0.078,0.092,0.115),Vector3(0.62,0.70,0.80),Vector3(0.71,0.80,0.90),Vector3(1.0,1.0,1.0)]}

static func bind(mat: ShaderMaterial, sd: int, frame: Basis, height: float, hand: float, opts := {}) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([sd,0x27a713e])
    lay(mat,rng,frame,height,hand,opts)

static func lay(mat: ShaderMaterial, rng: RandomNumberGenerator, frame: Basis, height: float, hand: float, opts := {}) -> void:
    var starts := PackedVector4Array()
    var stems := PackedVector4Array()
    # Bends are offsets from the chord, stored in the same frame as the glass.
    var bends := PackedVector4Array()
    var front := frame.transposed()*Vector3.BACK
    front.y = 0
    front = front.normalized()
    var side := Vector3.UP.cross(front)*hand
    var joint := -side*rng.randf_range(0.25,0.65)+Vector3.UP*(height*rng.randf_range(0.26,0.42))
    var branch := side*rng.randf_range(0.30,0.67)+Vector3.UP*(height*rng.randf_range(0.23,0.37))
    var spread := rng.randf_range(0.64,1.42)
    var reach := rng.randf_range(0.71,0.89)
    var cross_level := rng.randf_range(0.49,0.72)
    var phase := rng.randf_range(-0.19,0.21)
    var fan := rng.randi_range(13,20)
    for i in N:
        var t := (i+rng.randf_range(-0.32,0.32))/float(fan)
        var a := joint+side*rng.randf_range(-0.065,0.065)+front*rng.randf_range(-0.19,0.17)+Vector3.UP*rng.randf_range(-0.19,0.13)
        var x := clampf((t-0.35)*spread+phase,-0.77,0.79)
        var b := side*x+Vector3.UP*(height*(reach+rng.randf_range(-0.14,0.087)))+front*rng.randf_range(-0.49,0.46)
        if i>=fan:
            a = branch+side*rng.randf_range(-0.08,0.09)+Vector3.UP*rng.randf_range(-0.13,0.19)+front*rng.randf_range(-0.34,0.15)
            b = -side*rng.randf_range(0.29,0.85)+Vector3.UP*(height*(cross_level+rng.randf_range(-0.07,0.13)))+front*rng.randf_range(-0.53,0.29)
        if i>=24:
            a += front*rng.randf_range(-0.21,0.34)+Vector3.UP*rng.randf_range(0.24,0.79)
            b += side*rng.randf_range(-0.19,0.51)+Vector3.UP*rng.randf_range(-0.86,0.74)
        b = a.lerp(b,rng.randf_range(0.38,0.78) if i%4==2 else rng.randf_range(0.81,1.09))
        if i%5==1: a = a.lerp(b,rng.randf_range(0.14,0.52))
        var chord := b-a
        var thickness := rng.randf_range(0.0016,0.0068)
        var bend := (side*rng.randf_range(-0.054,0.054)+front*rng.randf_range(-0.083,0.083)).slide(chord.normalized())
        bend *= minf(1.0,0.51*chord.length())
        var kink := rng.randf_range(0.27,0.74) if rng.randf()<0.31 else 0.0
        starts.append(Vector4(a.x,a.y,a.z,thickness))
        stems.append(Vector4(chord.x,chord.y,chord.z,rng.randf_range(0.22,0.81) if i%6==2 else -1.0))
        bends.append(Vector4(bend.x,bend.y,bend.z,kink))
    if opts.size(): _place(starts,stems,bends,side,height,opts)
    mat.set_shader_parameter("needles",starts)
    mat.set_shader_parameter("stems",stems)
    mat.set_shader_parameter("bends",bends)
    var metal: Array = METALS[String(opts.get("metal","gold"))]
    for i in 4: mat.set_shader_parameter(["rutile_shade","rutile_lit","rutile_line","rutile_flash"][i],metal[i])

static func _place(starts: PackedVector4Array, stems: PackedVector4Array, bends: PackedVector4Array, side: Vector3, height: float, opts: Dictionary) -> void:
    var keep := ceili(N*clampf(float(opts.get("density",1.0)),0.0,1.0))
    var low := float(opts.get("low",0.0))*height
    var grow := float(opts.get("high",1.0))-float(opts.get("low",0.0))
    var wide := float(opts.get("width",1.0))
    var lean := float(opts.get("tilt",1.0))
    var shift := side*float(opts.get("side",0.0))
    for i in N:
        if (i*11)%N>=keep:      # (evenly out of the fan, the sheaf and the fragments; off the glass)
            starts[i] = Vector4(0,-64,0,0.0001)
            stems[i] = Vector4(0,0.01,0,-1)
            bends[i] = Vector4.ZERO
            continue
        var a := Vector3(starts[i].x,starts[i].y,starts[i].z)
        var c := Vector3(stems[i].x,stems[i].y,stems[i].z)
        a = Vector3(a.x*wide,low+a.y*grow,a.z*wide)+shift
        c = Vector3(c.x*wide*lean,c.y*grow,c.z*wide*lean)
        starts[i] = Vector4(a.x,a.y,a.z,starts[i].w*float(opts.get("thick",1.0)))
        stems[i] = Vector4(c.x,c.y,c.z,stems[i].w)
        bends[i] = Vector4(bends[i].x*wide,bends[i].y*grow,bends[i].z*wide,bends[i].w)
