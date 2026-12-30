shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// Draw on the original triangles after the specimen writes its depth.
// Coordinates are in prism radii for glass, specimen spans for opaque ore.
uniform mat4 to_heart;
uniform float extent = 1.0;
uniform vec3 tint;
uniform vec3 muscle;
uniform float salt;
uniform sampler2D fields : filter_linear_mipmap, repeat_enable;
instance uniform float relief = 0.0;

varying vec3 site;
varying vec3 eye;
varying float plate;

void vertex() {
	site = (to_heart * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye = (to_heart * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	plate = CUSTOM1.x;
	VERTEX += NORMAL * (0.00015 * extent / max(length(MODEL_MATRIX[0].xyz), 0.0001));
}

vec3 unit(vec3 p) {
	return p * inversesqrt(max(0.0000001, dot(p,p)));
}

// Integral of an anisotropic luminous pocket along the ray through the
// front facet. Varying the axes gives the pocket a short contraction,
// a lateral recoil and a much slower return to its resting shape.
float pocket(vec3 p, vec3 ray, vec3 radius) {
	vec3 v = unit(ray/radius);
	vec3 q = p/radius;
	q -= v * min(dot(q,v), 0.0);
	return exp2(-dot(q,q));
}

// Fine folded inclusions near the source, also viewed through the facet.
// Project short filaments onto the plane normal to the refracted ray.
float fibre(vec3 p, vec3 ray, vec3 a, vec3 tip, float width) {
	vec3 v = tip - a;
	v -= ray*dot(ray,v);
	vec3 u = p-a;
	u -= ray*dot(ray,u);
	float t = clamp(dot(u,v)/max(dot(v,v),0.00001),0.0,1.0);
	vec3 q = u - v*t;
	q += cross(ray,v)*(0.36*t*(1.0-t));
	float dist = dot(q,q) / (width*width);
	return (exp2(-dist) + 0.26*exp2(-0.15*dist)) * (1.0-t*t);
}

vec4 inclusion(vec3 normal) {
	vec3 p = site;
	vec3 ray = unit(p-eye);
	vec3 bent = refract(ray, normal, 0.68);
	vec3 path = unit(mix(ray,bent,0.38));
	float facing = smoothstep(0.03,0.53,dot(normal,-ray));
	float depth = max(0.0,-dot(p,path));
	vec3 nearest = p + depth*path;
	float b = muscle.x;
	float spread = 1.0 - 0.38*muscle.y + 0.32*muscle.z;
	float height = 1.0 + 0.21*muscle.y - 0.21*muscle.z;
	vec3 scale = vec3(spread,height,spread);
	vec3 offset = vec3(-0.08,0.07,-0.04) * (muscle.y - muscle.z);
	// A deeper diffuse reservoir and two offset fibres, sheared across
	// the prism. The cut splits their images differently on each face.
	vec3 axis = vec3(0.32,0.0,-0.21);
	vec3 q = p-offset;
	vec3 shear = path + axis*path.y;
	float soft = pocket(q,path,vec3(0.49,0.72,0.49)*scale);
	float ember = pocket(q+axis*q.y,shear,vec3(0.20,0.36,0.19)*scale);
	float glint = pocket(q+axis*q.y-vec3(0.06,0.074,0.04),shear,vec3(0.067,0.202,0.082)*scale);
	float twin = pocket(q-axis*q.y+vec3(0.165,0.145,0.09),path-axis*path.y,vec3(0.10,0.20,0.13)*scale);
	vec2 uv = (nearest.xy + nearest.z*vec2(0.41,-0.63)) / scale.xy;
	vec4 silk = textureLod(fields, uv*vec2(0.92,0.27)+salt, 1.35);
	float fleck = 0.60 + 0.84*silk.r;
	vec3 fold = q / scale;
	vec3 v = unit(path / scale);
	vec3 top = vec3(-0.036,0.21,0.0);
	vec3 base = vec3(0.103,-0.17,-0.05);
	float strands = fibre(fold,v,top,vec3(-0.34,0.65,0.09),0.021);
	strands += fibre(fold,v,top,vec3(0.14,0.53,-0.28),0.017);
	strands += fibre(fold,v,base,vec3(0.43,-0.58,0.06),0.019);
	strands += fibre(fold,v,base,vec3(0.22,-0.84,-0.27),0.024);
	strands += fibre(fold,v,vec3(-0.15,-0.11,0.08),vec3(-0.39,-0.48,0.34),0.016);
	float air = pocket(p,ray,vec3(0.96,1.36,0.96));
	float back = 1.0 - smoothstep(1.1,2.4,depth);
	float pool = (soft*0.39 + ember*0.74 + twin*0.72) * fleck;
	float core = glint + 0.46*twin + 0.32*strands;
	float pass = facing*back;
	float power = 0.135 + 0.89*b;
	float contact = air * (0.32 + 0.68*abs(normal.y)) * b;
	vec3 colour = tint * (0.47 + 1.48*pool + 1.55*core) * power;
	colour += vec3(1.0,0.93,0.79) * (core*0.84 + 0.034*ember) * power;
	float alpha = pass * (pool*(0.34+0.47*b) + core*0.52 + 0.20*contact);
	return vec4(colour, min(0.91, alpha));
}

float line(float d, float width) {
	float aa = max(0.0004, fwidth(d)*0.55);
	return (1.0-smoothstep(width-aa,width+aa,abs(d))) * min(1.0,width/aa);
}

vec4 seams(vec4 attr, vec2 coords) {
	vec3 p = site;
	vec2 uv = vec2(p.x+0.57*p.z, p.y-0.64*p.z) + salt;
	vec4 stone = textureLod(fields,uv*0.68,2.2);
	vec4 fine = textureLod(fields,uv*2.35,1.7);
	float warp = (stone.r-0.5)*0.18 + (fine.r-0.5)*0.034;
	float fault = p.x + 0.32*p.y + 0.37*p.z + warp;
	float root = p.y-0.031-0.29*p.z;
	float twig = fault - 0.72*root + (fine.b-0.5)*0.025;
	float crosscut = p.y-0.42*p.x-0.16*p.z + warp*0.64;
	float d = min(abs(fault),abs(crosscut));
	float near = exp2(-8.2*d);
	float strength = 0.24 + 0.81*stone.g;
	float hair = max(line(fault,0.0021),line(crosscut,0.0016));
	hair = max(hair,line(twig,0.0014)*(1.0-smoothstep(0.07,0.27,abs(root))));
	float glow = exp2(-d*72.0)*0.44 + 0.074*near;
	if (relief == 1.0) {
		// The scan stores exposure, ridge and distance from mineral roots.
		// A sliver along the undercut, a deeper reflection in each socket.
		float ridge = attr.g-0.5;
		float shade = 1.0-smoothstep(0.05,0.49,attr.r);
		float edge = attr.r - 0.24 + 0.18*ridge + 0.51*warp;
		float socket = exp2(-abs(edge)*11.0);
		float buried = exp2(-abs(attr.b-0.23)*10.0);
		float seam = line((attr.b-0.23+warp)*0.10,0.0021);
		float rim = line(edge*0.11,0.0016)*(0.18+0.41*near);
		// In the deepest hollows keep a dark wall behind light leaking
		// through the fissures, not a solid luminous disc.
		float heat = smoothstep(0.27,0.67,stone.r+0.39*ridge);
		hair = max(hair*(0.39+0.33*shade),max(seam*0.70,rim));
		glow = 0.40*glow + 0.42*socket + 0.64*buried + shade*(0.042+0.36*heat);
		strength = (0.50 + 0.51*stone.r)*(1.0-0.51*coords.y);
	} else if (relief == 2.0) {
		float rim = plate - 0.935 + 0.12*warp;
		float patina = smoothstep(0.24,0.81,stone.r+0.11*(attr.r-0.5));
		hair = max(hair*0.74,line(rim*0.12,0.0016)*(0.07+near)*patina);
		glow += exp2(-abs(rim)*14.0)*(0.048+0.70*near)*(0.19+0.88*patina);
	} else if (relief == 3.0) {
		float ledge = coords.x - 0.114 + 0.22*warp;
		hair = max(hair*0.61,line(ledge*0.14,0.0023)*(0.18+near));
		glow += exp2(-abs(ledge)*13.0)*(0.07+0.67*near);
	}
	float k = muscle.x * strength * (relief < 0.0 ? 0.29 : 1.0);
	vec3 hot = tint*(0.34 + 1.25*hair + 0.75*glow) + vec3(0.24*hair);
	return vec4(hot, min(0.92,k*(hair + glow)));
}

void fragment() {
	vec4 light;
	if (relief == 4.0) {
		vec3 n = unit(mat3(to_heart)*mat3(INV_VIEW_MATRIX)*NORMAL);
		light = inclusion(n);
	} else {
		light = seams(COLOR, UV);
	}
	ALBEDO = light.rgb;
	ALPHA = light.a;
}
