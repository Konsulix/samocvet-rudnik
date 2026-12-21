extends SubViewport
## The far side of the bench. Render through the same shifted lens, so that
## defocus, dust and the final rays can be composited behind the machine.
const WICK := Vector3(-0.425, 0.379, -0.70)
const PATINA := {
	"Lead": ["#38373a", 0.64, 0.42], "Ashlar": ["#978475", 0, 0.94],
	"Mortar": ["#2b2827", 0, 1], "Lintel": ["#ac9783", 0, 0.77],
	"Sill": ["#998975", 0, 0.66], "Timber": ["#512d1c", 0, 0.56],
	"Burl": ["#754836", 0, 0.55], "Paper": ["#977552", 0, 0.75],
	"Brass": ["#ffb553", 0.84, 0.26], "Bronze": ["#ad6530", 0.74, 0.34],
	"Copper": ["#bc602e", 0.78, 0.32], "Binding": ["#793827", 0, 0.62],
	"Jade": ["#0b433d", 0.24, 0.13], "Amber": ["#692515", 0.29, 0.14],
	"Quartz": ["#adbcca", 0.34, 0.21], "Cork": ["#bc8558", 0, 0.84]
}
const GLOW := {
	"Moon": ["#99f5ff", 0.94],
	"Enamel": ["#eb8b38", 0.74]
}

var _lens := Camera3D.new()
var _composite: ShaderMaterial
var _flame := ShaderMaterial.new()
var _source := OmniLight3D.new()

func build(env: Environment, post: ShaderMaterial, density: Vector2i, cam: Camera3D) -> void:
	size = density
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	_composite = post
	_lens.environment = env
	add_child(_lens)
	# Tweens run after _process. Copy the frustum after those changes and
	# before either viewport draws, including the first frame and chip shake.
	RenderingServer.frame_pre_draw.connect(_follow.bind(cam))
	var vault := (load("res://assets/lapidary/vault.glb") as PackedScene).instantiate()
	add_child(vault)
	for prop: MeshInstance3D in vault.find_children("*", "MeshInstance3D", true, false):
		var id := String(prop.name)
		if id in ["Chimney", "Wick", "Night", "Moon"]:
			prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if id == "Wick":
			_flame.shader = load("res://shaders/lap_lantern.gdshader")
			_flame.set_shader_parameter("origin", WICK)
			prop.material_override = _flame
			continue
		if id == "Night":
			var night := ShaderMaterial.new()
			night.shader = load("res://shaders/lap_moonlight.gdshader")
			night.set_shader_parameter("cloud", load("res://assets/textures/dark_rock/dark_rock_diff_1k.jpg"))
			prop.material_override = night
			continue
		var m := StandardMaterial3D.new()
		if id in PATINA:
			var p: Array = PATINA[id]
			m.albedo_color = Color(p[0])
			m.metallic = p[1]
			m.roughness = p[2]
			if id in ["Timber", "Burl", "Cork", "Binding"]:
				m.albedo_texture = load("res://assets/textures/weathered_wood/wood_040.jpg")
			elif id in ["Ashlar", "Lintel", "Sill"]:
				m.albedo_texture = load("res://assets/textures/dark_rock/dark_rock_diff_1k.jpg")
		elif id in GLOW:
			m.albedo_color = Color.BLACK
			m.emission_enabled = true
			m.emission = Color(GLOW[id][0])
			m.emission_energy_multiplier = GLOW[id][1]
		elif id == "Chimney":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color("#ffa54336")
			m.roughness = 0.16
			m.rim_enabled = true
			m.rim = 0.92
			m.rim_tint = 0.78
		prop.material_override = m
	_source.position = WICK
	_source.light_color = Color("#ffb45c")
	_source.omni_range = 2.4
	_source.omni_attenuation = 1.24
	_source.shadow_enabled = true
	_source.shadow_bias = 0.045
	add_child(_source)
	var moon := OmniLight3D.new()
	moon.position = Vector3(0.82, 0.51, -1.58)
	moon.light_color = Color("#42bfff")
	moon.light_energy = 0.43
	moon.omni_attenuation = 1.1
	moon.omni_range = 2.6
	add_child(moon)
	var bounce := DirectionalLight3D.new()
	bounce.rotation = Vector3(-0.49, -0.67, 0)
	bounce.light_color = Color("#ffcb85")
	bounce.light_energy = 0.30
	add_child(bounce)

func _follow(cam: Camera3D) -> void:
	_lens.transform = cam.transform
	_lens.force_update_transform()
	_lens.set_frustum(cam.size, cam.frustum_offset, cam.near, cam.far)
	_lens.h_offset = cam.h_offset
	_lens.v_offset = cam.v_offset
	_composite.set_shader_parameter("wick", cam.unproject_position(WICK) / Vector2(size))
	_composite.set_shader_parameter("window", cam.unproject_position(Vector3(0.84, 0.48, -1.84)) / Vector2(size))

func light_flame(flame: float, elapsed: float) -> void:
	_flame.set_shader_parameter("age", elapsed)
	_source.light_energy = 0.121 * flame
	_composite.set_shader_parameter("flame", flame)
