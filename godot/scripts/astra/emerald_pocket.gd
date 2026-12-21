## Emerald's three-phase inclusion. Keep the shared brine and moving
## gas. A single salt cube nucleates against an end of the actual cavity.
extends "res://scripts/astra/common/enhydro.gd"

var salt := Vector4.ZERO
var crystal: Basis

func crystallise(sd: int) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed=sd ^ 0x46cd923
    var g := pocket.transposed()*Vector3.DOWN
    var sign_x := 1.0 if g.x>0 else -1.0
    var anchor := axes*Vector3(sign_x,rng.randf_range(-0.62,0.55),rng.randf_range(-0.24,0.13))
    var n := anchor.normalized()
    crystal=Basis.from_euler(Vector3(rng.randf_range(0.17,0.69),
            rng.randf_range(0.21,0.84),rng.randf_range(-0.92,0.46)))
    var r := minf(axes.y,axes.z)*rng.randf_range(0.34,0.448)
    # The channel planes are already inset by one bubble radius. Restore
    # their true positions before fitting all eight corners of the solid.
    var distance := 0.0
    var room := 0.0
    for i in 12:
        distance=INF
        for wall in channel:
            var rate := wall.normal.dot(n)
            if rate<=0.00001: continue
            var support := (crystal.transposed()*wall.normal).abs().dot(Vector3.ONE)*r
            distance=minf(distance,(wall.d+radius-support)/rate)
        var toward := (crystal.transposed()*n).abs().dot(Vector3.ONE)*r
        room=distance-toward-radius
        if room>0.015: break
        r*=0.86
    var at := n*distance
    salt=Vector4(at.x,at.y,at.z,r)
    # The channel limits motion, not the optics. Keep the shared solver's
    # spring, ceiling and inertial response when the card changes attitude.
    channel.append(Plane(n,room-0.0009))
    corners=Geometry3D.compute_convex_mesh_points(channel)
    offset=_ceiling(pocket.transposed()*Vector3.UP)

func seal(mat: ShaderMaterial) -> void:
    super.seal(mat)
    mat.set_shader_parameter("halite",salt)
    mat.set_shader_parameter("salt_axes",crystal)
