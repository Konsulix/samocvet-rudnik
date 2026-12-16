
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bed : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_n : filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_h : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
varying float v_r;
void vertex() { v_r = UV2.x; }
void fragment() {
	float h = texture(bed_h, UV).r;
	// the cushion frays at its rim: only the tallest sprigs reach out there (the cut smoothed over a pixel: a hard
	// step there crawled as the find rocked, 16.12)
	float cut = smoothstep(0.55, 1.0, v_r) * 1.05;
	float aw = max(fwidth(h), 0.02);
	ALPHA = smoothstep(cut - aw, cut + aw, h);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * 1024.0;
	vec3 c = texture(bed, UV).rgb * 2.2 * tint;
	ALBEDO = c * mix(0.55, 1.15, h);
	vec3 nn = texture(bed_n, UV).rgb * 2.0 - 1.0;
	NORMAL_MAP = vec3(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, 1.0);
	// (its fine relief fades where it is finer than a pixel: it sparkled)
	NORMAL_MAP_DEPTH = 1.4 * (1.0 - smoothstep(0.5, 2.0, length(fwidth(UV)) * 256.0) * 0.7);
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = c * 0.6;
}
