// bench.py packs the meshes alphabetically, three unique corners per
// face (light UVs, no LOD). Only place_bench/machine has a drive.
// Keep the original inlay UVs and the one draw for the whole casting.
uniform bool driven = false;
uniform vec2 wheel;
uniform vec2 pulley;
uniform vec2 output_gear;
uniform float belt_travel;

// Restore the length coordinate that was lost to the cabinet's leather
// projection. Each cross-section has four quads, in Godot winding.
// 24 sections on the pulley, tangent, 52 on the wheel, tangent.
float belt_u(int corner) {
	int end = corner % 6;
	int ring = corner / 24 + int(end == 1 || end == 2 || end == 5);
	if (ring <= 24) return float(ring) * (.7931158 / 24.);
	if (ring <= 77) return 4.317904 + float(ring - 25) * (8.157307 / 52.);
	return 16.;
}

void drive(int id, inout vec3 p, inout vec3 n, inout vec3 t, inout vec3 b, inout vec2 uv) {
	int face = id / 3;
	vec3 pivot = vec3(0., .76, 0.);
	vec3 axis = vec3(1., 0., 0.);
	vec2 cs;
	if (face < 6636) {
		return; // Base
	} else if (face < 7260) {
		uv = vec2(belt_u(id - 6636 * 3) - belt_travel, (.015 - 1.69 - p.x / .276) / .03);
		return;
	} else if (face < 8016 || (face >= 10606 && face < 13032)) {
		pivot.yz += vec2(.45, -.93); // Crank and Flywheel
		cs = wheel;
	} else if (face < 8592 || (face >= 17960 && face < 18184) || face >= 20776) {
		axis = vec3(0., -1., 0.); // Disc, Hub and Spindle
		cs = output_gear;
	} else if (face >= 13032 && face < 16552) {
		bool first = face < 14832;
		pivot.xy += vec2(first ? -1.33 : -1.114, -.305); // GearA and GearB
		axis = vec3(0., 0., first ? -1. : 1.);
		cs = first ? pulley : output_gear;
	} else if (face >= 18184 && face < 20776) {
		bool input_side = face < 19448;
		pivot.yz += vec2(-.305, input_side ? .22 : 0.); // Pulley and Shaft
		axis.x = input_side ? 1. : -1.;
		cs = input_side ? pulley : output_gear;
	} else {
		return; // DripCan and Guard
	}
	pivot *= .276;
	vec3 d = vec3(cs.x) + abs(axis) * (1. - cs.x);
	vec3 s = axis * cs.y;
	p = pivot + (p - pivot) * d + cross(s, p - pivot);
	n = n * d + cross(s, n);
	t = t * d + cross(s, t);
	b = b * d + cross(s, b);
}
