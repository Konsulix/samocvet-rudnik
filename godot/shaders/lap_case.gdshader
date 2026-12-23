shader_type canvas_item;
render_mode unshaded;

// The nap catches raking light across the top of the case. In the ledger
// the same light picks out the fibres, a leather binding and the page edge.
uniform bool ledger;
uniform float arch = 0.;
uniform vec2 points;
uniform sampler2D rim : filter_linear;      // the windows' own frame: the case wears its metal (23.12)
uniform float rim_s = 3.6;                  // its picture, px a point
uniform float rim_m = 86.0;                 // its corners, px

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q += dot(q, q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment() {
	vec2 p = UV*points;
	float fleck = grain(floor(p*1.7)) - 0.5;
	vec2 weave = sin(p*3.09+0.74*sin(p.yx*0.095));
	float marbling = texture(TEXTURE, vec2(0.13,0.12)+UV*0.73).r;
	float light = exp(-1.6*length((UV-vec2(0.33,0.08))*vec2(1.,0.54)));
	float side = min(p.x,points.x-p.x);
	float y = p.y;
	vec3 ink;
	float opacity = 1.;
	if (ledger) {
		y -= 1.4*fleck + 0.9*sin(p.x*0.2)+0.4*sin(p.x*1.38);
		vec3 page = vec3(.75,.625,.46)+light*vec3(.18,.18,.16);
		page += fleck*.067 + marbling*.08 + weave.x*weave.y*.01;
		page -= vec3(.12,.14,.12)*exp(-side*.076) + 0.14*exp(-abs(y-5.)*.17);
		if (side<9.0 || y<4.) page = vec3(.22,.098,.05) + fleck*.054 + marbling*.22;
		if (y>3.5 && y<5.4) page = vec3(.6,.4,.21);
		if (abs(side-8.0)<0.6) page = vec3(.72,.49,.25);
		if (abs(side-16.)<0.44) page *= vec3(.83,.71,.64);
		ink = page;
	} else {
		float radius = points.x*0.572;
		float dist = length(vec2(p.x-points.x*0.5,p.y-radius));
		y = mix(y,radius-dist,arch*(1.-smoothstep(radius*.7,radius,p.y)));
		// the top corners round, as every window's; they open into the arch
		float r = 24.0;
		vec2 q = vec2(side, y);
		float bevel = q.x < r && q.y < r ? r - length(r - q) : min(q.x, q.y);
		opacity = smoothstep(-.4,.4,bevel);
		vec3 teal = vec3(.018,.056,.075)+vec3(.022,.115,.106)*light;
		teal += marbling*vec3(.08,.14,.16) + fleck*.038 + weave.x*weave.y*.009;
		teal *= (1.-.44*exp(-side*0.05))*(1.-.42*exp(-abs(y-5.)*.14));
		if (bevel < 13.0) {
			vec2 ts = vec2(textureSize(rim, 0));
			vec2 along = mix(vec2(rim_m), ts - rim_m, clamp(p / points, 0.0, 1.0));
			vec4 metal = textureLod(rim, (y < side ? vec2(along.x, max(bevel, .3) * rim_s) : vec2(max(bevel, .3) * rim_s, along.y)) / ts, 0.0);
			teal = mix(teal, metal.rgb, metal.a);
		}
		ink = teal;
	}
	COLOR = vec4(ink,opacity);
}
