shader_type spatial;
// Fracture faces for species without a compatible vertex layout.
uniform vec4 tint : source_color;
varying vec3 site;
void vertex() { site = VERTEX; }
void fragment() {
	vec3 p = site * 61.0;
	float layers = sin(p.y + 0.47 * p.x + 0.71 * sin(p.z));
	ALBEDO = tint.rgb * (0.79 + 0.20 * layers);
	ROUGHNESS = 0.32 + 0.12 * layers;
}
