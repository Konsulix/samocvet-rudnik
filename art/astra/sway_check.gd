## --headless --path godot -s <absolute path to this script>
extends SceneTree

const Sway := preload("res://scripts/astra/life_sway.gd")

func _init() -> void:
    for fps: int in [30, 60, 120]:
        var dt := 1.0 / float(fps)
        var r := Vector3.ZERO
        var motion := Sway.new(r)
        # Both idle paths, including a stone returning to a preferred face.
        for i in 12 * fps:
            var t := i * dt
            r.y = 0.45 * t if i < 6 * fps else sin(t * 0.32) * 0.75
            r.x += (sin(t * 0.7) * 0.06 - r.x) * dt * 6.0
            assert(motion.response(dt, r, false, 0.45 if i < 6 * fps else 0.0) == Vector2.ZERO)
        r.y = PI - 0.1
        motion.response(dt, r, false, 0.0)
        var peak := 0.0
        var rebound := 0.0
        var last := Vector2.ZERO
        for i in 2 * fps:
            if i < fps / 5: r.y = wrapf(r.y + 5.0 * dt, -PI, PI)
            last = motion.response(dt, r, true, 9.0)
            peak = maxf(peak, last.x)
            rebound = minf(rebound, last.x)
        assert(last == Vector2.ZERO and peak > 0.3 and rebound < -0.05)
        # Throw, immediate reversal and diagonal flick.
        assert(motion.response(dt, r, false, -9.0).x < 0.0)
        for i in fps:
            r.y += dt * 30.0
            r.x += dt * 0.5
            last = motion.response(dt, r, true, 9.0)
            assert(last.length() <= 0.60001)
        assert(last.x > 0.0 and last.y > 0.0)
        var spin := 9.0
        for i in 6 * fps:
            spin += (0.45 - spin) * dt * 1.2
            r.y += spin * dt
            last = motion.response(dt, r, false, spin)
        assert(spin > 0.45 and last == Vector2.ZERO)
        print("SWAY ", fps, " Hz peak ", peak, " return ", rebound)
    quit()
