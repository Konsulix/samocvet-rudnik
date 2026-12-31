// Star colours before the white centre is added. In the studio these
// pass through coloured glass or reflect from a conductor.
vec3 spectrum(float hue) {
	if (hue<.31) return mix(vec3(.29,.49,1.),vec3(.62,.85,1.),hue/.31);
	if (hue<.46) return vec3(.38,.94,1.);
	if (hue<.68) return vec3(.91,.934,1.);
	if (hue<.76) return vec3(.92,.62,1.);
	return mix(vec3(1.,.905,.673),vec3(1.,.458,.236),(hue-.76)/.24);
}

// Different periods, phases and lengths of the crest. Even the smallest
// stars scintillate, but they never switch off or change position.
float twinkle(float time, float rate, float offset) {
	float beat = time*(.83+1.93*rate)+TAU*offset;
	float slow = sin(time*(.39+.74*offset)+17.3*rate);
	float rise = .5+.5*sin(beat+.86*slow);
	float flash = rise*rise;
	return .34+.15*slow+.65*rise+(.92+.47*slow)*flash*flash;
}

// Two pairs of narrow, tapered rays in units of core radius.
float diffraction(vec2 p) {
	vec2 a = abs(p);
	float arm = max(a.x,a.y);
	float blade = min(a.x,a.y);
	return exp2(-.405*arm-3.74*blade)+.39*exp2(-.94*arm-3.1*abs(a.x-a.y));
}
