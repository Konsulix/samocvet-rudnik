## A sealed inclusion. Coordinates are fractions of the host's half width
## along the specimen axes, the same frame used by the optical shader.
extends Node3D

const Cell := preload("res://scripts/astra/fluorite_cell.gd")

var glass: ShaderMaterial
var axes: Vector3
var radius: float
var offset: Vector3

# Called by the builder before the specimen ever enters a scene.
func seal(mat: ShaderMaterial, host: Cell) -> void:
    glass = mat
    # Fit inside a protected ball at the centre, including the bottom of
    # every hopper well and the nearer surviving side of each chipped edge.
    var clearance := 1.0-Cell.DROP*Cell.STEPS if host.hopper else 1.0
    for i in 4:
        clearance = minf(clearance,minf(host.high_cut[i],host.low_cut[i])/sqrt(3.0))
    for i in range(0,host.faults.size(),2):
        var a := host.limits[i]/host.faults[i].length()
        var b := host.limits[i+1]/host.faults[i+1].length()
        clearance = minf(clearance,maxf(a,b))
    var grade := host.grade
    var scale_factor := minf(1.0,(clearance-0.032)/(0.54+0.07*grade))
    axes = Vector3(0.54+0.07*grade,0.368+0.06*(1.0-grade),0.354)*scale_factor
    radius = (0.145+0.022*grade)*scale_factor
    offset = _ceiling(Vector3.UP)
    glass.set_shader_parameter("cavity",Vector4(axes.x,axes.y,axes.z,radius))
    glass.set_shader_parameter("bubble",offset)

# Support point of the ellipsoid minus one bubble radius along the
# outward normal. The bubble is smaller than the minimum curvature
# radius, so the entire sphere fits even at the ends of the long axis.
func _ceiling(up: Vector3) -> Vector3:
    return axes*axes*up/(axes*up).length()-radius*up

func _local_up() -> Vector3:
    return global_transform.basis.orthonormalized().transposed()*Vector3.UP

func _ready() -> void:
    offset = _ceiling(_local_up())
    glass.set_shader_parameter("bubble",offset)

func _process(delta: float) -> void:
    var target := _ceiling(_local_up())
    if offset == target: return
    # A viscous rise, independent of frame rate. The feasible region is
    # convex, so even a sudden inversion keeps the gas inside the water.
    offset = offset.lerp(target,1.0-exp(-6.5*delta))
    if offset.distance_squared_to(target) < 0.0000001: offset = target
    glass.set_shader_parameter("bubble",offset)
