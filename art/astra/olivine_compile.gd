## Fast preflight with --headless --path godot --check-only -s <absolute script>.
extends SceneTree

static func _static_init() -> void:
    for label in ["olivine","olivine_bloom","olivine_twin","olivine_tide",
            "olivine_lava","olivine_iron","olivine_pallasite","olivine_guest"]:
        var shader := load("res://shaders/astra/"+label+".gdshader") as Shader
        var mat := ShaderMaterial.new()
        mat.shader=shader
        print("COMPILE ",label," uniforms ",shader.get_shader_uniform_list().size())
