# Reuse the GPU buffers in a black studio. No changes to the specimen,
# its materials, the daylight camera, or the shared fluorescence clock.
extends SubViewport

const SURFACE := preload("res://shaders/astra_fluor_surface.gdshader")
const DEFAULT_GRAIN := preload("res://assets/astra/amethyst2_fields.png")
const HABITS := {"quartz":1,"quartz_young":1,"amethyst2":2,"fluorite":3,
	"calcite":4,"calcite_growth":4,"skull":5,"gold":6,"hematite":7,"pyrite":7,"agate":9}
const OPAQUE := ["hematite","gold","pyrite","galena","nativecu","malachite","azurite","obsidian","acanthite","magnetite",
	"chrysocolla","trilobite","petrified_wood","ammonite","fern","fulgurite"]
var _eye := Camera3D.new()
var _root := Node3D.new()
var _day: Camera3D
var _stone: Node3D
var _image: TextureRect
var _original: Material
var _mix := ShaderMaterial.new()
var _parts: Array[MeshInstance3D] = []
var _opaque: bool
var _span: float
var targets: Array[AABB] = []


func build(viewer: SpecView, specimen: Node3D, reach: float, sid: String, tint: Vector3) -> void:
	_day = viewer.studio.cam
	_image = viewer._img
	_stone = specimen
	_span = maxf(0.001,reach)
	_opaque = sid in OPAQUE
	own_world_3d = true
	render_target_update_mode = UPDATE_DISABLED
	msaa_3d = MSAA_2X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.83
	env.glow_bloom = 0.09
	env.glow_hdr_threshold = 0.55
	_eye.environment = env
	add_child(_eye)
	add_child(_root)
	_original = _image.material
	_mix.shader = preload("res://shaders/astra_fluor_air.gdshader")
	_mix.set_shader_parameter("tint",tint)
	_mix.set_shader_parameter("night",get_texture())
	_image.material = _mix
	for m: MeshInstance3D in specimen.find_children("*","MeshInstance3D",true,false):
		if not m.mesh is ArrayMesh or not m.is_visible_in_tree() or m.has_meta("gene"): continue
		if m.mesh.get_surface_count()==0: continue
		var b := specimen.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		if b.size.length()<_span*0.045: continue
		targets.append(b.grow(0.012*_span))
		_parts.append(m)


func expose(first: int, last: int) -> void:
	var local := _stone.global_transform.affine_inverse()
	for i in range(first,mini(last,_parts.size())):
		var part := _parts[i]
		var src := part.get_active_material(0) as ShaderMaterial
		var key := src.shader.resource_path.get_file().get_basename() if src and src.shader else ""
		if key.begins_with("butterfly"): continue
		var habit := int(HABITS.get(key,7 if _opaque else 8))
		if part.has_meta("base"): habit = 0
		var mat := ShaderMaterial.new()
		mat.shader = SURFACE
		mat.set_shader_parameter("habit",habit)
		mat.set_shader_parameter("span",_span)
		mat.set_shader_parameter("young",key in ["quartz_young","calcite_growth"])
		var sampler := String({1:"veils",2:"fields",3:"terraces",4:"terraces",5:"pattern",6:"fields",7:"steps",9:"field"}.get(habit,""))
		var grain: Texture2D = src.get_shader_parameter(sampler) if src and sampler!="" else null
		mat.set_shader_parameter("grain",grain if grain else DEFAULT_GRAIN)
		if key=="agate":
			for field in ["frame_basis","mounted_sections","uv_scale"]:
				mat.set_shader_parameter(field,src.get_shader_parameter(field))
		if key=="quartz":
			for field in ["widths","crowns"]:
				mat.set_shader_parameter(field,src.get_shader_parameter(field))
		if key=="calcite": mat.set_shader_parameter("axes",src.get_shader_parameter("axes"))
		if key=="skull":
			mat.set_shader_parameter("offset",src.get_shader_parameter("offset"))
			mat.set_shader_parameter("repaired",src.get_shader_parameter("kind")==3)
			mat.set_shader_parameter("partial",src.get_shader_parameter("partial"))
		if habit==8:
			var bounds := part.get_aabb()
			mat.set_shader_parameter("center",bounds.get_center())
			mat.set_shader_parameter("half_size",(bounds.size*0.5).max(Vector3.ONE*0.001))
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.transform = local*part.global_transform
		_root.add_child(copy)
	if last>=_parts.size(): _parts.clear()


func show_light(level: Vector4, hidden: bool) -> void:
	_mix.set_shader_parameter("exposure",level)
	if hidden or level==Vector4.ZERO: return
	size = _day.get_viewport().size
	_eye.keep_aspect = _day.keep_aspect
	_eye.fov = _day.fov
	_eye.v_offset = _day.v_offset
	_eye.h_offset = _day.h_offset
	_eye.global_transform = _day.global_transform
	_root.global_transform = _stone.global_transform
	render_target_update_mode = UPDATE_ONCE


func restore() -> void:
	if is_instance_valid(_image): _image.material = _original
	_mix.set_shader_parameter("night",null)
