shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// (15.12) A fern's frond for the spring's card (CardSpring): a scan of a real one (prototype/tools/ferns/fern_prep.py —
// its rachis straight up Y from its foot at the origin, one unit long, its pinnae along X), rolled up here into a
// fiddlehead and let unroll: beyond `unroll` of its length it lies on a logarithmic spiral, tightening to its tip, each
// point's offset off the rachis turned with it; the pinnae drawn in where it is rolled, paler and browner there, as
// a young crozier is. `carbon`: back to stone.

uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap;
instance uniform float unroll = 1.0;
instance uniform float side = 1.0;
instance uniform float carbon = 0.0;
instance uniform float sway = 0.0;
instance uniform vec3 tint = vec3(1.0);     // (15.12) each frond its own green: no two the same

const float B = 0.2;          // the spiral's pitch: smaller is tighter
const float RHO_MIN = 0.012;

varying float coil;
varying float along;

vec2 spiral(float rho) {
	float c = B / sqrt(1.0 + B * B);
	float r = c * max(rho, RHO_MIN);
	float ph = log(r) / B;
	return r * vec2(cos(ph), sin(ph));
}

// the way along the spiral as the frond goes on (its arc length from the tip falling)
vec2 spiral_d(float rho) {
	float c = B / sqrt(1.0 + B * B);
	float r = c * max(rho, RHO_MIN);
	float ph = log(r) / B;
	vec2 d = c * vec2(cos(ph), sin(ph)) + (c / B) * vec2(-sin(ph), cos(ph));
	return -normalize(d);
}

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float s = clamp(v.y, 0.0, 1.0);
	// (its stalk and the first pinnae stand straight from the start: a crozier rises on its stalk)
	float sf = 0.3 + 0.7 * clamp(unroll, 0.0, 1.0);
	coil = 0.0;
	along = s;
	// (it nods a little, more to its tip)
	float bend = sway * s * s;
	if (s > sf) {
		float rest = max(1.0 - sf, RHO_MIN);
		float rho = 1.0 - s;
		vec2 p0 = spiral(rest);
		vec2 d0 = spiral_d(rest);
		vec2 p = spiral(rho);
		vec2 d = spiral_d(rho);
		float a0 = -atan(d0.y, d0.x);
		mat2 rot = mat2(vec2(cos(a0), sin(a0)), vec2(-sin(a0), cos(a0)));
		vec2 q = rot * (p - p0);
		vec2 t = rot * d;
		q.y *= side;
		t.y *= side;
		float th = atan(t.y, t.x);
		float ct = cos(th);
		float st = sin(th);
		coil = smoothstep(0.0, 0.1, s - sf);
		float oz = v.z;
		v.x *= mix(1.0, 0.16, coil);
		oz *= mix(1.0, 0.4, coil);
		v.y = sf + q.x - st * oz;
		v.z = q.y + ct * oz;
		n.yz = vec2(ct * n.y - st * n.z, st * n.y + ct * n.z);
	}
	v.z += bend * 0.15;
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	vec4 c = texture(tex_d, UV);
	vec3 col = c.rgb * vec3(0.5, 0.56, 0.42);   // (the scan, lit flat, is pale lime: deeper here, as under the card's light)
	col *= tint;
	// within the frond, too: pinnae a shade apart, the newest growth toward the tip fresher and yellower
	vec2 g = floor(UV * vec2(9.0, 23.0));
	float hv = fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453);
	col *= mix(vec3(0.86, 0.9, 0.95), vec3(1.1, 1.08, 0.92), hv);
	col = mix(col, col * vec3(1.18, 1.12, 0.7), smoothstep(0.55, 1.0, along) * 0.45);
	// (15.12, «too saturated a green»: toward an olive, greyed green, as the moss)
	col = mix(vec3(dot(col, vec3(0.35, 0.5, 0.15))) * vec3(1.02, 1.0, 0.88), col, 0.62);
	// a young crozier: paler, browner, downy
	col = mix(col, col * vec3(1.05, 0.78, 0.5) + vec3(0.07, 0.04, 0.01), coil * 0.8);
	// (darker down into the shade behind the panel)
	col *= mix(0.35, 1.0, smoothstep(0.0, 0.5, along));
	vec3 carb = vec3(0.05, 0.046, 0.042) + col * 0.06;
	col = mix(col, carb, carbon);
	ALBEDO = col;
	ROUGHNESS = mix(0.62, 0.4, carbon);
	SPECULAR = 0.3;
	NORMAL_MAP = texture(tex_n, UV).rgb;
	BACKLIGHT = vec3(0.32, 0.42, 0.12) * (1.0 - carbon);
}
