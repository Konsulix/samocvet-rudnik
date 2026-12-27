shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/cabinet.gdshaderinc"

// Fifteen photographs of ONE player's specimen. The camera, not the
// specimen, moved round it. CabinetFinds uses this same angular spacing.
uniform sampler2D plates : source_color, filter_linear, repeat_disable;
uniform float angle_step = 0.028;
uniform float offset = 0.0;
uniform float presence = 0.0;
uniform vec3 glint : source_color = vec3(.38, .52, .6);
uniform bool shadow = false;
uniform bool back = false;
uniform bool raised = false;
uniform float mean = .5;
uniform sampler2D silhouette : filter_linear_mipmap, repeat_disable;
uniform vec2 span = vec2(1.);
uniform float lift = 0.;
varying flat float frame;

void vertex() {
	vec3 eye = INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz;
	float x = dot(MODEL_MATRIX[0].xyz,eye);
	float z = dot(MODEL_MATRIX[2].xyz,eye);
	// Bearing relative to THIS plinth. No link to screen UV, yaw wrap,
	// time, or tilt. Parallax comes from the actual eye's translation.
	float a = atan(x, max(.001,z));
	frame = clamp(7.+(a-offset)/angle_step, 0., 14.);
	if (!shadow) {
		// The recorded angles already include foreshortening.
		VERTEX.x /= max(.94,cos(a));
	}
}

vec4 view_at(float i, vec2 st) {
	vec2 cell = vec2(mod(i,5.), floor(i/5.));
	return texture(plates, (cell+st)/vec2(5.,3.));
}

float shade(vec2 uv) {
	vec2 p = (uv-.5)*2.;
	vec2 st = p*.5*span + vec2(.5,.5+lift);
	float trim = 1.-smoothstep(.76,1.,max(abs(p.x),abs(p.y)));
	if (back) {
		// Shadows descend away from the little reflector above the shelf.
		vec2 q = st-vec2(.52,.61);
		float soft = 1.-smoothstep(.008,.37,dot(q,q));
		if (raised) return .6*soft*trim;
		float body = textureLod(silhouette,st-vec2(.025,.105),3.1).r;
		return trim*(.35*soft+.53*body);
	}
	float velvet = 1.-smoothstep(.08,1.08,dot(p,p));
	float foot = 1.-smoothstep(.18,.56,abs(p.x));
	if (!raised) {
		foot = textureLod(silhouette,vec2(st.x,.5),1.6).g;
		foot *= 1.-smoothstep(.46,.61,abs(st.x-.5));
	}
	float core = foot*(1.-smoothstep(.05,.69,abs(p.y)));
	return trim*min(.89,.59*velvet+.81*core);
}

void fragment() {
	if (shadow) {
		ALBEDO = vec3(.00148,.00089,.00125);
		ALPHA = presence*shade(UV);
	} else {
		float low = floor(frame);
		vec4 a = view_at(low,UV);
		vec4 b = view_at(min(14.,low+1.),UV);
		vec4 c = mix(a,b,fract(frame));
		// A pool above each cushion. Let a dense, black stone catch the
		// side light without washing a pale slab or quartz to white.
		vec2 d = (UV-vec2(.436,.01))*vec2(1.14,1.05);
		float pool = 1./(1.+2.9*dot(d,d));
		float toe = smoothstep(.785,1.,UV.y);
		float pale = smoothstep(.215,.71,mean);
		vec3 bed = vec3(.214,.262,.315);
		vec3 direct = vec3(.913,.793,.664)*pool;
		vec3 lit = c.rgb*(bed+direct)*mix(1.28,.577,pale);
		float high = smoothstep(.28,.92,max(c.r,max(c.g,c.b)));
		lit += high*high*c.rgb*vec3(.181,.153,.127);
		lit += vec3(.021,.012,.005)*pool*pool;
		lit += (.016*glint+vec3(.008,.010,.016))*(1.-pale)*(1.-.71*UV.x);
		if (night == MOON) {
			// A broad return from the bay behind the player's shoulder.
			lit *= vec3(.791,.934,1.119);
			lit += vec3(.012,.024,.051)*(1.-.86*UV.x)*(.42+c.b);
		} else if (night == STORM) {
			float flame = hearth_pulse(TIME);
			float from_right = UV.x*UV.x*(.47+.53*UV.y);
			lit *= vec3(1.,.839,.726);
			lit += vec3(.131,.034,.005)*flame*from_right*(.57+c.r);
		}
		lit *= 1.-.84*toe;
		ALBEDO = lit;
		ALPHA = c.a*presence;
	}
}
