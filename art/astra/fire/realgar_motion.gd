## Compare the same gestures at different frame rates, with the studio's
## seating scale removed. No mesh upload or rendering required.
extends SceneTree

const Stone := preload("res://scripts/astra/realgar.gd")

func _init() -> void:
    _exercise.call_deferred()

func _exercise() -> void:
    var failures := 0
    var idle := Stone.Reservoir.new()
    idle.liquid = ShaderMaterial.new()
    idle.liquid.shader = Stone.pigment
    root.add_child(idle)
    for fps: int in [30,60,120]:
        var dt := 1.0/float(fps)
        for size: float in [0.38,1.0,2.4]:
            var stone := Stone.Reservoir.new()
            stone.liquid = ShaderMaterial.new()
            stone.liquid.shader = Stone.pigment
            root.add_child(stone)
            var peak := 0.0
            var max_step := 0.0
            var previous := Vector3.UP
            var at_stop := 0.0
            for i in range(fps*5+1):
                var t := i*dt
                var yaw := 4.8*clampf(t-0.1,0.0,0.5)
                var tilt := 0.42*smoothstep(1.0,1.2,t)
                stone.basis = Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,tilt)*size
                stone._process(dt)
                var normal: Vector3 = stone.liquid.get_shader_parameter("surface_up")
                if not normal.is_normalized(): failures += 1
                if t<1.0: peak = maxf(peak,normal.angle_to(Vector3.UP))
                max_step = maxf(max_step,previous.angle_to(normal)*fps)
                if i==roundi(1.2*fps): at_stop = normal.angle_to(Vector3.UP)
                previous = normal
            var residual := previous.angle_to(stone.basis.orthonormalized().transposed()*Vector3.UP)
            if peak>0.045 or peak<0.005 or max_step>1.82 or residual>0.00005 or at_stop>0.23:
                failures += 1
            print("BLOOD fps %d scale %.2f yaw_peak %.5f tilt_at_stop %.4f max_rate %.3f residual %.8f" % [
                    fps,size,peak,at_stop,max_step,residual])
            stone.free()
    if idle.slope!=Vector2.ZERO: failures += 1
    idle.free()
    print("MOTION failures=",failures)
    quit(1 if failures else 0)
