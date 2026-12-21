// Card-only vertex variant. Keep cutout and lighting in sync with gen/plants.gdshader.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
#include "res://shaders/astra/life_sway.gdshaderinc"

void vertex() {
	// The hanging tips of a fern can be as low as the rhizome.
	float reach = length(VERTEX);
	VERTEX += hand_bend(MODEL_MATRIX, VERTEX, VERTEX, 0.24 * reach * smoothstep(0.065, 0.35, reach));
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	// (16.12, «the moss shimmers»: thousands of thin sprigs cut out by their alpha flickered on and off as the find
	// rocked — the mipmaps thin their alpha away far off, and the hard cut crawls) the alpha is kept up as the picture
	// shrinks, and its cut edge is smoothed over a pixel (alpha to coverage under the studio's MSAA)
	float lod = log2(max(length(fwidth(UV)) * 1024.0, 1.0));
	ALPHA = clamp(t.a * (1.0 + 0.3 * lod), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * 1024.0;
	NORMAL_MAP = texture(nrm, UV).rgb;
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	BACKLIGHT = t.rgb * COLOR.rgb * 0.7;
}
