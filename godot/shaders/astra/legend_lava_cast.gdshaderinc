#include "res://shaders/astra/legend_melt.gdshaderinc"

// Coordinates are in the card, in points. Time is measured from the first
// impact of the continuous pour. Negative time includes the pressure surge.
uniform vec4 frame = vec4(350.0, 597.0, 402.5, 24.0); // width, height, lip Y, radius
uniform vec4 surge = vec4(-20.0, 3.0, 1.0, 1.0);     // t, duration, direction, mass
uniform vec4 course = vec4(175.0);                      // first impact, jet, two outlets
uniform vec4 blows[3];                                 // x, time, size, lopsidedness

float hood(float x) {
	return 1.0 - smoothstep(0.0, 1.0, abs(x));
}

float join_skin(float a, float b, float k) {
	float h = max(0.0, k - abs(a-b));
	return min(a,b) - h * h * (0.25 / max(k, 0.0001));
}

float arrive(float x) {
	float dx = x - course.x;
	return abs(dx) / ((154.0 + 29.0 * surge.z * sign(dx)) * surge.w);
}

float cooling() {
	return surge.x - surge.y;
}

// A wave of temper colour travels from the ends to the last hot pocket.
// This same front unsticks the scale and releases the load on the lip.
float recast(float x) {
	float l = x < course.x ? course.x : frame.x - course.x;
	float u = abs(x - course.x) / max(l, 1.0);
	return cooling() - 3.61 + 1.61 * u + 0.11 * sin(x * 0.074 + surge.z);
}

float soften(float x) {
	return smoothstep(0.12, 1.48, surge.x - arrive(x) * 0.62)
		* (1.0 - smoothstep(-0.15, 0.53, recast(x)));
}

// The liquid and its support use precisely the same curve. A single drop
// flexes the strip a little. Only sustained contact can soften the brass.
float bow(float x) {
	float sag = 0.0;
	if (surge.x > 0.0) {
		float local = hood((x - course.x) * 0.0083);
		float second = hood((x - course.z) * 0.014);
		float shock = 5.2 * sin(18.5 * surge.x) * exp2(-4.3 * surge.x);
		sag = soften(x) * (4.8 + 10.1 * local + 3.6 * second) * surge.w;
		sag += shock * (0.3 + local);
	} else {
		for (int i=0; i<3; i++) {
			float t = phase - blows[i].y;
			if (blows[i].z <= 0.0 || t > 0.72) { continue; }
			sag += 0.27 * blows[i].z * hood((x - blows[i].x) / 85.0) * sin(18.5*t) * exp2(-6.3*t);
		}
	}
	return sag * smoothstep(14.0, 67.0, min(x, frame.x-x));
}

// Clearance below the two lower rails. The hotter corner goes first.
float bank_time(float side) {
	return surge.x - arrive(side < 0.0 ? 0.0 : frame.x) - 0.18 + 0.14 * side * surge.z;
}

float lower_bow(float x) {
	if (surge.x < 0.1) { return 0.0; }
	float side = x < frame.x * 0.5 ? -1.0 : 1.0;
	float edge = min(x, frame.x - x);
	float u = bank_time(side) - 1.22 - edge * 0.0039;
	float k = smoothstep(0.0, 1.17, u) * (1.0 - smoothstep(1.24, 2.64, cooling()));
	float hang = 0.5 + 0.5 * side * surge.z;
	float x_drop = edge - 43.0 - 20.0 * hang;
	float profile = 4.1 + 8.6 * hood(x_drop * 0.013) + 4.6 * hood(x_drop * 0.045);
	return k * profile * (0.59 + 0.41 * hang) * (1.0 - smoothstep(119.0, frame.x*0.50, edge));
}

// Satin gold with a dark reflected band running through the liquid metal.
vec3 alloy(float v, float light, float fire) {
	float key = clamp(light,0.0,1.0);
	float hot = clamp(fire,0.0,1.0);
	float horizon = hood((v-0.54)*4.1);
	float gleam = hood((v-0.21)*6.7) + hood((v-0.78)*10.4)*0.63;
	float shade = (0.32+0.68*key)*(1.0-0.86*horizon);
	vec3 gold = mix(vec3(0.12,0.054,0.026),vec3(0.92,0.53,0.16),shade);
	vec3 bed = vec3(1.0,0.38,0.046)*(1.0-0.52*horizon);
	vec3 base = mix(gold,bed,0.94*hot);
	vec3 sky = vec3(1.0,0.91,0.72) * (0.18+0.73*key+0.24*hot);
	return base+sky*gleam+vec3(0.37,0.21,0.051)*hot*hot;
}
