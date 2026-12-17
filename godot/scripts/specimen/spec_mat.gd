class_name SpecMat
extends RefCounted
## Materials for the 3D specimens. One shader source (spec.gdshaderinc), compiled into variants on demand.
## A material is described by a Dictionary, the same knobs as the prototype's three.js materials:
##   col, a (opacity), rough, metal, emis, coat, coat_r, env (reflection strength), grain,
##   flat, transp, side ("front" | "double" | "back"), unshaded, add (additive),
##   ir, rf, st, bd (rainbow film, refraction, striations, banding), dirt {h, a, col, fr, is, fb}, prio
## Colours are linear. A see-through double-sided material draws its back faces first, then its front.

static var _shaders := {}

static func _shader(flat: bool, transp: bool, cull: String, irid: bool, dirt: bool, unshaded: bool, add: bool, glass := false) -> Shader:
	var f := [flat, transp, cull, irid, dirt, unshaded, add, glass]
	var key := name_of(f)
	if _shaders.has(key):
		return _shaders[key]
	var sh := ShaderFiles.get_shader(key, code_of(f))
	_shaders[key] = sh
	return sh

## a variant's name, the file the shader baker sees (ShaderFiles): spec_<flat><transp><cull>... as 0/1
static func name_of(f: Array) -> String:
	return "spec_%d%d%s%d%d%d%d%d" % [int(f[0]), int(f[1]), f[2], int(f[3]), int(f[4]), int(f[5]), int(f[6]), int(f[7])]

static func code_of(f: Array) -> String:
	var flat: bool = f[0]
	var transp: bool = f[1]
	var cull: String = f[2]
	var irid: bool = f[3]
	var dirt: bool = f[4]
	var unshaded: bool = f[5]
	var add: bool = f[6]
	var glass: bool = f[7]
	var modes := ["cull_" + cull]
	if unshaded: modes.append("unshaded")
	if add: modes.append("blend_add")
	if glass: modes.append("depth_draw_always")
	elif transp: modes.append("depth_draw_opaque")
	var code := "shader_type spatial;\nrender_mode %s;\n" % ", ".join(modes)
	if flat: code += "#define FLAT\n"
	if transp: code += "#define TRANSP\n"
	if irid: code += "#define IRID\n"
	if dirt: code += "#define DIRT\n"
	if unshaded: code += "#define UNSHADED\n"
	if glass: code += "#define GLASS\n"
	code += "#include \"res://shaders/spec.gdshaderinc\"\n"
	return code

## the shader variants specimens actually use (flat, transp, cull, irid, dirt, unshaded, add, glass);
## Spec renders each once at startup so a find never waits for a shader to compile
const COMMON := [
	[false, false, "back", false, false, false, false, false], [false, false, "back", false, true, false, false, false],
	[false, false, "disabled", false, false, false, false, false], [false, false, "front", false, false, false, false, false],
	[true, false, "back", false, false, false, false, false], [true, false, "back", false, true, false, false, false],
	[true, false, "back", true, true, false, false, false], [true, false, "disabled", false, false, false, false, false],
	[false, true, "disabled", true, false, false, false, true], [true, true, "disabled", true, false, false, false, true],
	[true, true, "disabled", true, true, false, false, true]]

## every variant the builder makes (COMMON first): each is written as a file for the shader baker (ShaderFiles).
## A variant missing here says so in Diag ("built at run time") — `-- stress=100` finds them
const BAKE := COMMON + [[false, false, "back", true, true, false, false, false], [true, false, "back", true, false, false, false, false],
	[false, false, "back", true, false, false, false, false]]

static func warm_materials() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for f in BAKE:
		var m := ShaderMaterial.new()
		m.shader = _shader(f[0], f[1], f[2], f[3], f[4], f[5], f[6], f[7])
		out.append(m)
	return out

static func make(o: Dictionary) -> ShaderMaterial:
	var transp: bool = o.get("transp", false) or o.get("add", false)
	var side: String = o.get("side", "front")
	var irid: bool = o.get("ir", 0.0) > 0.0 or o.get("rf", 0.0) > 0.0 or o.get("st", 0.0) > 0.0 or o.get("bd", 0.0) > 0.0
	var dirt: bool = o.has("dirt") and o.dirt != null
	var flat: bool = o.get("flat", false)
	var unshaded: bool = o.get("unshaded", false)
	var add: bool = o.get("add", false)
	var prio: int = o.get("prio", 0)
	if o.get("glass", false):
		var g := _one(o, _shader(flat, true, "disabled", true, dirt, false, false, true))
		g.render_priority = prio * 2 + 1
		g.set_meta("dirt", dirt)
		g.set_shader_parameter("frost_k", o.get("frost", 0.0))
		g.set_shader_parameter("smoke_k", o.get("smoke", 0.0))
		var sc: Color = o.get("smoke_col", Color(0.2, 0.15, 0.1))
		g.set_shader_parameter("smoke_col", Vector3(sc.r, sc.g, sc.b))
		g.set_shader_parameter("thick", o.get("thick", 1.0))
		g.set_shader_parameter("g_seed", o.get("seed", 0.0))
		g.set_shader_parameter("rim_k", o.get("rim", 0.0))
		g.set_shader_parameter("holo_k", o.get("holo", 0.0))
		g.set_shader_parameter("dark_k", o.get("dark_body", 0.0))
		g.set_shader_parameter("tint_k", o.get("tint_body", 0.0))
		g.set_shader_parameter("tint_glow", o.get("tint_glow", 0.06))
		g.set_shader_parameter("deep_k", o.get("deep_body", 0.0))
		g.set_shader_parameter("own_k", o.get("own", 0.0))
		if float(o.get("parts", 0.0)) > 0.0:
			g.set_shader_parameter("parts_k", float(o.parts))
			g.set_meta("parts", true)
		if o.get("kin", 0.0) > 0.0:
			g.set_shader_parameter("gold_diff", load("res://assets/textures/gold/gold_diff.png"))
			g.set_shader_parameter("gold_nrm", load("res://assets/textures/gold/gold_nrm.png"))
			g.set_shader_parameter("gold_rough", load("res://assets/textures/gold/gold_rough.png"))
		return g
	if transp and side == "double":
		var back := _one(o, _shader(flat, true, "front", irid, dirt, unshaded, add))
		back.render_priority = prio * 2
		var front := _one(o, _shader(flat, true, "back", irid, dirt, unshaded, add))
		front.render_priority = prio * 2 + 1
		back.next_pass = front
		back.set_meta("dirt", dirt)
		return back
	var cull := "disabled" if side == "double" else "front" if side == "back" else "back"
	var m := _one(o, _shader(flat, transp, cull, irid, dirt, unshaded, add))
	m.render_priority = prio * 2 + 1
	m.set_meta("dirt", dirt)
	return m

static func _one(o: Dictionary, sh: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	var c: Color = o.get("col", Color(1, 1, 1))
	m.set_shader_parameter("albedo", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("opacity", o.get("a", 1.0))
	m.set_shader_parameter("rough", o.get("rough", 0.5))
	m.set_shader_parameter("metal", o.get("metal", 0.0))
	var e: Color = o.get("emis", Color(0, 0, 0))
	m.set_shader_parameter("emis", Vector3(e.r, e.g, e.b))
	m.set_shader_parameter("coat", o.get("coat", 0.0))
	m.set_shader_parameter("coat_rough", o.get("coat_r", 0.05))
	m.set_shader_parameter("spec", clampf(0.5 * float(o.get("env", 1.0)), 0.0, 1.0))
	m.set_shader_parameter("grain", o.get("grain", 0.0))
	m.set_shader_parameter("ir_k", o.get("ir", 0.0))
	m.set_shader_parameter("rf_k", o.get("rf", 0.0))
	m.set_shader_parameter("st_k", o.get("st", 0.0))
	m.set_shader_parameter("st_mode", o.get("st_mode", 0.0))
	m.set_shader_parameter("bd_k", o.get("bd", 0.0))
	m.set_shader_parameter("d_ao", o.get("ao", 0.0))
	m.set_shader_parameter("oil_k", o.get("oil", 0.0))
	m.set_shader_parameter("peacock_k", o.get("peacock", 0.0))
	for k in ["lava", "fluor", "cham", "opal", "star", "kin"]:
		if o.has(k): m.set_shader_parameter(k + "_k", o[k])
	if o.has("kin_mode"):
		m.set_shader_parameter("kin_mode", o.kin_mode)
	for k in ["fluor_col", "cham_col"]:
		if o.has(k):
			var kc: Color = o[k]
			m.set_shader_parameter(k, Vector3(kc.r, kc.g, kc.b))
	m.set_shader_parameter("rough_var", o.get("rough_var", 0.0))
	if o.has("micro"): m.set_shader_parameter("micro_k", o.micro)
	if o.has("aa"): m.set_shader_parameter("aa_k", o.aa)
	if o.has("agate"): m.set_shader_parameter("agate_k", o.agate)
	if o.get("silv", 0.0) > 0.0:
		m.set_shader_parameter("silv_k", o.silv)
		if o.has("silv_col"): m.set_shader_parameter("silv_col", o.silv_col)
		if o.has("silv_net"): m.set_shader_parameter("silv_net", o.silv_net)
		m.set_shader_parameter("silver_diff", load("res://assets/textures/silver/silver_diff.png"))
		m.set_shader_parameter("silver_nrm", load("res://assets/textures/silver/silver_nrm.png"))
		m.set_shader_parameter("silver_rough", load("res://assets/textures/silver/silver_rough.png"))
	if o.has("dirt") and o.dirt != null:
		var d: Dictionary = o.dirt
		var dc: Color = d.get("col", Color(0.1, 0.1, 0.1))
		m.set_shader_parameter("d_h", d.get("h", -99.0))
		m.set_shader_parameter("d_a", d.get("a", 0.4))
		m.set_shader_parameter("d_col", Vector3(dc.r, dc.g, dc.b))
		m.set_shader_parameter("d_fr", d.get("fr", 0.0))
		m.set_shader_parameter("d_is", d.get("isl", 0.0))
		m.set_shader_parameter("d_fb", d.get("fb", 1.0))
		if d.has("scan"): set_scan(m, int(d.scan))
	return m

## photo-scanned rocks (Poly Haven, CC0): pitted sandstone, cracked boulder, dark cliff, lichen-covered stone
const SCANS := ["rock_pitted_mossy", "rock_boulder_cracked", "rock_face_03", "lichen_rock", "marble_cliff_05", "rock_04",
	# (16.12) fine-grained mudstone and cream marl: the beds fossil leaves split out of (their relief and normals made
	# from the photo: art of prototype/tools/fossil_plants)
	"rock_surface", "marble_rock_02"]
## each scan's average colour (linear): a stone wanting its own colour over it is tinted to cancel the photo's
const SCAN_MEAN := [Vector3(0.567, 0.348, 0.193), Vector3(0.521, 0.313, 0.171), Vector3(0.236, 0.146, 0.082), Vector3(0.067, 0.052, 0.037),
	Vector3(0.306, 0.276, 0.239), Vector3(0.288, 0.199, 0.124), Vector3(0.162, 0.119, 0.082), Vector3(0.577, 0.461, 0.336)]
static var _scan_tex := {}

static func scan_tex(i: int, kind: String) -> Texture2D:
	var key := "%d%s" % [i, kind]
	if not _scan_tex.has(key):
		var nm: String = SCANS[i]
		var path := "res://assets/textures/%s/%s_%s_1k.jpg" % [nm, nm, kind]
		_scan_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return _scan_tex[key]

static func set_scan(m: ShaderMaterial, i: int) -> void:
	var p: ShaderMaterial = m
	while p:
		p.set_shader_parameter("scan_diff", scan_tex(i, "diff"))
		p.set_shader_parameter("scan_nrm", scan_tex(i, "nor_gl"))
		p.set_shader_parameter("scan_rough", scan_tex(i, "rough"))
		p.set_shader_parameter("scan_k", 1.0)
		p = p.next_pass as ShaderMaterial

## the dirt line can only be set once the specimen is built (the rock it grew from is chosen late)
static func set_dirt(m: ShaderMaterial, d: Dictionary) -> void:
	var dc: Color = d.get("col", Color(0.1, 0.1, 0.1))
	var p: ShaderMaterial = m
	while p:
		p.set_shader_parameter("d_h", d.get("h", -99.0))
		p.set_shader_parameter("d_a", d.get("a", 0.4))
		p.set_shader_parameter("d_col", Vector3(dc.r, dc.g, dc.b))
		p.set_shader_parameter("d_fr", d.get("fr", 0.0))
		p.set_shader_parameter("d_is", d.get("isl", 0.0))
		p.set_shader_parameter("d_fb", d.get("fb", 1.0))
		p.set_shader_parameter("d_lim", d.get("lim", 0.0))
		if d.has("scan"):
			p.set_shader_parameter("scan_diff", scan_tex(int(d.scan), "diff"))
			p.set_shader_parameter("scan_nrm", scan_tex(int(d.scan), "nor_gl"))
			p.set_shader_parameter("scan_rough", scan_tex(int(d.scan), "rough"))
			p.set_shader_parameter("scan_k", 1.0)
		p = p.next_pass as ShaderMaterial

## colour helpers that behave like three.js (HSL on raw values, sRGB <-> linear)
static func lin(hex: int) -> Color:
	return Color.hex((hex << 8) | 0xFF).srgb_to_linear()

static func lin_s(s: String) -> Color:
	return Color(s).srgb_to_linear()

static func get_hsl(c: Color) -> Vector3:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var mn := minf(c.r, minf(c.g, c.b))
	var l := (mn + mx) / 2.0
	if mn == mx:
		return Vector3(0, 0, l)
	var d := mx - mn
	var s := d / (mx + mn) if l <= 0.5 else d / (2.0 - mx - mn)
	var h := 0.0
	if mx == c.r: h = (c.g - c.b) / d + (6.0 if c.g < c.b else 0.0)
	elif mx == c.g: h = (c.b - c.r) / d + 2.0
	else: h = (c.r - c.g) / d + 4.0
	return Vector3(h / 6.0, s, l)

static func _hue2rgb(p: float, q: float, t: float) -> float:
	if t < 0.0: t += 1.0
	if t > 1.0: t -= 1.0
	if t < 1.0 / 6.0: return p + (q - p) * 6.0 * t
	if t < 0.5: return q
	if t < 2.0 / 3.0: return p + (q - p) * 6.0 * (2.0 / 3.0 - t)
	return p

static func hsl(h: float, s: float, l: float) -> Color:
	h = fposmod(h, 1.0)
	s = clampf(s, 0.0, 1.0)
	l = clampf(l, 0.0, 1.0)
	if s == 0.0:
		return Color(l, l, l)
	var p := l * (1.0 + s) if l <= 0.5 else l + s - l * s
	var q := 2.0 * l - p
	return Color(_hue2rgb(q, p, h + 1.0 / 3.0), _hue2rgb(q, p, h), _hue2rgb(q, p, h - 1.0 / 3.0))

static func offset_hsl(c: Color, dh: float, ds: float, dl: float) -> Color:
	var v := get_hsl(c)
	return hsl(v.x + dh, v.y + ds, v.z + dl)

static func srgb_to_lin(c: Color) -> Color:
	return c.srgb_to_linear()
