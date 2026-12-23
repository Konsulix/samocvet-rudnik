shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_melt.gdshaderinc"

uniform vec2 vent;
uniform vec2 frame;
uniform float ledge;
uniform float phase;
uniform float extent;
uniform float left_run;
uniform float right_run;
uniform float cooling;
uniform float pinch;
uniform float flood;
uniform float fade;
varying vec2 sheet;

void vertex() {
	sheet = VERTEX;
}

float weld(float a, float b, float k) {
	float h = max(0.0, k - abs(a-b));
	return min(a,b) - h * h * (0.25 / k);
}

// A lip and a weighted toe rather than a constant-width paint stroke.
float finger(vec2 p, float reach, float r, float k) {
	float h = clamp(p.y, 0.0, reach);
	float u = h / max(1.0, reach);
	float x = p.x - r * (0.21*sin(k + 0.13*h) + 0.095*sin(0.32*h));
	float toe = smoothstep(0.66, 1.0, u);
	float width = r * (0.64 + 0.48 * toe + 0.45 * (1.0-u) + 0.09 * cos(h * 0.23 + k));
	return length(vec2(x, p.y - h)) - width;
}

vec4 melt_on_card(vec2 p) {
	float d = 100.0;
	float heat = 0.0;
	float core = 0.0;
	float radius = 12.0;
	float column = 0.0;
	float y = p.y - ledge;
	float run = max(18.0, ledge - vent.y);
	float xx = p.x - vent.x;
	vec2 motion = vec2(0.0, flow_s * 0.18);
	vec2 current = motion;
	// The root stretches, necks, then lets go of the stone.
	if (pinch < 0.999 && abs(xx) < 70.0 && y < 32.0) {
		float fall = extent * extent;
		float h = clamp(p.y - vent.y, run * pinch, run * max(fall, pinch));
		float u = h / run;
		float wobble = 4.6 * sin(5.5 * u - 1.43 * phase) * sin(PI*u);
		float w = 9.7 + 11.3 * (1.0 - smoothstep(0.0, 0.52, u)) + 1.65 * cos(h * 0.133 - flow_s * 5.0);
		w += 5.2 * smoothstep(0.73, 1.0, h / max(1.0, run * fall));
		w *= (0.31 + 0.69 * smoothstep(0.0, 0.38, extent)) * (1.0 - 0.72*pinch);
		float delta = length(vec2(xx - wobble, p.y - vent.y - h));
		d = delta - w;
		radius = w;
		core = 1.0 - smoothstep(0.0, w * 1.23, delta);
		heat = (0.48 + core * 0.33 + pressure * 0.092) * (1.0 - 0.25*pinch);
		motion = vec2(0.02, 0.32) * flow_s;
		current = motion * 2.3;
		column = 1.0 - smoothstep(-21.0, 2.0, y);
	}
	// The brass sill catches the flow. It spreads in both directions
	// before spilling down the frame. Only visit a finger near its base.
	if (flood > 0.0001 && y > -57.0) {
		float x0 = mix(vent.x, 6.0, min(flood * 1.075, 1.0));
		float x1 = mix(vent.x, frame.x - 6.0, flood);
		float front = clamp(p.x, x0, x1);
		float shelf = -2.0 + 1.75 * sin(front * 0.067) + 0.81 * sin(front * 0.135 + flow_s);
		float r = 8.7 + 2.17 * cos(front*0.073) + 1.53 * sin(front*0.24 - flow_s * 1.3);
		r += 4.1 * (1.0 - smoothstep(0.0, 46.0, abs(xx))) + 2.14 * sin(0.042 * front + flow_s * 2.0);
		r += 4.5 * (1.0 - smoothstep(0.0, 16.0, min(abs(front-x0),abs(front-x1))));
		float pool = length(vec2(p.x-front, y-shelf)) - r;
		if (y < 98.0 && y > -22.0 && p.x >= x0-19.0 && p.x <= x1+19.0) {
			float start = smoothstep(0.23, 0.86, flood);
			vec2 local = vec2(p.x, y - 2.0);
			if (abs(p.x - 0.348 * frame.x) < 36.0) {
				pool = weld(pool, finger(local - vec2(frame.x * 0.348,0), 46.0 * start + left_run * 9.0, 8.5, 2.3), 9.0);
			} else if (abs(p.x - 0.651 * frame.x) < 31.0) {
				pool = weld(pool, finger(local - vec2(frame.x * 0.651,0), 25.0 * start + right_run * 20.0, 6.7, 0.3), 9.0);
			} else if (abs(p.x - 0.1 * frame.x) < 22.0) {
				pool = weld(pool, finger(local - vec2(frame.x * 0.1,0), 24.0 * left_run, 7.1, 1.4), 7.0);
			}
		}
		float rail = 100.0;
		float lead = 0.0;
		if (abs(p.x-frame.x*0.5) > frame.x*0.5-46.0 && y > -20.0) {
			bool left = p.x < frame.x * 0.5;
			float pour = left ? left_run : right_run;
			if (pour > 0.0) {
				float reach = (frame.y - ledge + (left ? 16.0 : 7.0)) * pour;
				vec2 local = vec2(left ? p.x : frame.x - p.x, y);
				local.x -= 5.5 + 2.9 * sin(y * 0.054 + (left ? 1.0 : -1.0));
				rail = finger(local, reach, left ? 11.7 : 9.5, left ? 5.3 : 1.4);
				lead = 1.0 - smoothstep(0.0, 38.0, abs(reach-y));
			}
		}
		pool = weld(pool, rail, 10.0);
		if (pool < d) {
			core = 1.0 - smoothstep(0.0, 11.0, max(0.0, 11.0 + pool));
			float fresh = 1.0 - smoothstep(0.0, 64.0, abs(xx));
			heat = 0.51 + 0.26 * core + 0.07 * fresh + 0.15 * lead;
			radius = 11.0;
			float horizontal = 1.0 - smoothstep(2.0, 62.0, abs(y));
			motion = mix(vec2(0.004, 0.026), vec2(0.035*sign(xx), 0.004), horizontal) * flow_s;
			current = vec2(0.0, flow_s * 0.21);
		}
		d = weld(d, pool, 11.0);
	}
	if (d > 31.0) { discard; }
	heat *= 1.0 - 0.86 * cooling;
	heat += 0.08 * pressure;
	float glow = exp2(-max(d,0.0) * 0.17) * clamp(heat, 0.0, 1.0);
	vec4 halo = vec4(1.0, 0.19, 0.003, glow * 0.65);
	if (d > 3.5) { return halo; }
	vec2 q = p * vec2(0.0065, 0.0058) - vec2(0.0, column * 0.0026 * y);
	vec3 rock = plates(q, motion);
	float churn = texture(basalt, q * 1.69 - current).r;
	heat += (0.27 * churn - 0.134) * (1.0 - cooling);
	heat -= (1.0-column) * 0.125 * (1.0 - smoothstep(0.31, 0.66, rock.r));
	d += 3.35 * (rock.r - 0.5) + 1.64 * (rock.b - 0.44);
	float lip = 1.0 - smoothstep(0.0, max(2.0, radius*0.55), -d);
	float t = temperature(rock, heat - 0.115 * lip);
	vec3 rgb = incandescent(t, rock.b);
	float bevel = clamp(dot(normalize(vec2(dFdx(d),dFdy(d)) + 0.0001), vec2(-0.49, -0.87)), 0.0, 1.0);
	rgb *= 1.0 - lip * 0.41;
	rgb += vec3(1.0, 0.58, 0.19) * (0.12 + 0.86 * heat) * bevel * lip;
	vec4 result = mix(vec4(rgb,1.0), halo, smoothstep(-0.63,0.69,d));
	// Hot material pools just inside the specimen, without drawing a hard cap.
	result.a *= mix(1.0, smoothstep(-10.0, 26.0, p.y - vent.y + 13.0 * (rock.r - 0.5)), column * (1.0-pinch));
	result.a *= smoothstep(0.0, 0.35, fade - 0.68 * rock.g);
	return result;
}

void fragment() {
	if (UV.x < 1.5) {
		vec4 stream = melt_on_card(sheet);
		stream.a *= fade;
		COLOR = stream;
	} else if (UV.x < 3.5) {
		// Incandescent embers and heat reflected onto the slate.
		vec2 q = vec2(UV.x - 2.5, UV.y - 0.5) * 2.0;
		float r = dot(q,q);
		if (r > 1.0) { discard; }
		float k = 1.0 - sqrt(r);
		if (COLOR.r > 0.5) {
			COLOR = vec4(mix(vec3(0.98, 0.095, 0.0), vec3(1.0,0.93,0.48), k), COLOR.a * smoothstep(0.0, 0.64, k));
		} else {
			COLOR = vec4(1.0, 0.21, 0.008, k * k * COLOR.a);
		}
	} else {
		// Individually thrown incandescent beads and spalls of cooled crust.
		vec2 q = vec2(UV.x - 4.5, UV.y - 0.5) * 2.0;
		float r = length(q);
		if (r > 1.0) { discard; }
		float energy = COLOR.g;
		vec3 rock = texture(basalt, q * 0.076 + COLOR.rb).rgb;
		r += (1.0 - energy) * 0.27 * rock.r;
		float value = temperature(rock, energy * (1.16 - 0.41 * r));
		vec3 c = incandescent(value, rock.b);
		c += vec3(0.94,0.64,0.33) * smoothstep(0.0, 0.62, energy)
			* (1.0 - smoothstep(0.12, 0.45, length(q + vec2(0.24,0.19))));
		COLOR = vec4(c, COLOR.a * (1.0 - smoothstep(0.68, 0.99, r)));
	}
}
