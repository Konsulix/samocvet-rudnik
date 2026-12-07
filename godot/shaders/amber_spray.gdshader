// The triceratops shakes the molten amber off (SpecBeastFx.Thaw): the spray — fine drops of resin thrown off the
// skull. Each is a square turned to the eye and drawn as a bead; where it is is a number of the thaw's clock (`t`,
// seconds since the shake: an instance is where it starts, INSTANCE_CUSTOM its speed and when it leaves, COLOR.r its
// size), so that run back they fly home. Thrown hard and held by the air (fast, then slow), falling; drawn out along
// its way while it is fast.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float t = -1.0;
uniform vec3 down = vec3(0.0, -1.0, 0.0);     // the world's down, in the stone's space
uniform float grav = 4.0;
uniform float drag = 3.0;
// (in the studio's light: an amber that stays amber under its tone curve is dark in number)
uniform vec3 tone = vec3(0.62, 0.22, 0.012);

varying float v_on;
varying vec2 v_p;       // across the bead, along its way
varying vec2 v_s;       // the same, as the screen lies

void vertex() {
	float lt = max(t - INSTANCE_CUSTOM.w, 0.0);
	float life = 0.55 + 0.5 * COLOR.g;
	v_on = step(INSTANCE_CUSTOM.w, t) * step(lt, life);
	float slow = exp(-drag * lt);
	vec3 vel = INSTANCE_CUSTOM.xyz * slow + down * grav * lt;
	vec3 at = INSTANCE_CUSTOM.xyz * ((1.0 - slow) / drag) + down * (0.5 * grav * lt * lt);
	vec3 vc = (VIEW_MATRIX * (MODEL_MATRIX * vec4(at, 1.0))).xyz;
	vec3 vv = mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * vel);
	float sp = length(vv.xy);
	vec2 ax = sp > 1e-4 ? vv.xy / sp : vec2(0.0, 1.0);
	// (it thins away at the end of its way)
	float r = COLOR.r * v_on * (1.0 - 0.8 * smoothstep(life * 0.5, life, lt));
	float stretch = 1.0 + min(sp * 0.02 / max(2.0 * COLOR.r, 1e-4), 3.2);
	v_p = VERTEX.xy * 2.0;
	v_s = ax * v_p.y + vec2(-ax.y, ax.x) * v_p.x;
	vec2 off = (ax * VERTEX.y * stretch + vec2(-ax.y, ax.x) * VERTEX.x) * 2.0 * r;
	POSITION = PROJECTION_MATRIX * vec4(vc + vec3(off, 0.0), 1.0);
}

void fragment() {
	float r2 = dot(v_p, v_p);
	if (r2 > 1.0 || v_on < 0.5) discard;
	float z = sqrt(1.0 - r2);
	// a bead of clear resin before a dark room: brighter where the lamp's light comes out through its far side,
	// deep at its near rim, a hard glint of the lamp on it
	vec2 lamp = normalize(vec2(-0.55, 0.83));
	float side = dot(v_s, lamp);
	vec3 col = tone * (0.55 + 1.3 * smoothstep(-0.2, 0.9, -side) * (1.0 - 0.6 * z)) * (0.55 + 0.45 * z);
	col += vec3(1.0, 0.95, 0.85) * pow(max(dot(vec3(v_s, z), normalize(vec3(lamp * 0.6, 0.78))), 0.0), 40.0) * 0.9;
	ALBEDO = col;
	ALPHA = smoothstep(1.0, 0.75, r2);
}
