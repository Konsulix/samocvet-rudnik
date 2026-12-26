shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// UV is grain, UV2 the lighting (linear sample, no mip). Each joiner's
// bevel already has its own swatch and light. See art/astra/cabinet.
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_atlas : filter_linear, repeat_disable;
uniform int kind = 0;
uniform float grain = 1.0;
uniform float relief = 0.3;
uniform float gloss = 0.1;
uniform float sharp = 17.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float shine(vec3 r, vec3 d, float focus) {
	float k = max(0.0, 1.0 - dot(r, cabinet_dir(d)));
	float lobe = 1.0 / (1.0 + focus * k);
	return lobe * lobe / (1.0 + 0.19 * dot(d,d));
}

void fragment() {
	vec3 map = texture(surface, kind == 9 ? UV*vec2(.43,1.59) : UV).rgb;
	vec3 enc = texture(light_atlas, UV2).rgb;
	vec3 light = enc / max(vec3(0.055), 1.0 - enc);
	vec3 normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec2 slopes = (map.gb - vec2(0.5)) * relief;
	vec3 n = cabinet_dir(normal + mat3(INV_VIEW_MATRIX) * (TANGENT*slopes.x + BINORMAL*slopes.y));
	vec3 view = mat3(INV_VIEW_MATRIX) * VIEW;
	vec3 r = reflect(-view,n);
	vec3 lamp = vec3(0.0,3.451,0.0) - world;
	vec3 fire = vec3(3.63,0.538,0.0) - world;
	float df = dot(fire,fire);
	float flame = hearth_pulse(TIME);
	float flicker = 1.0 + (flame-1.0) / (1.0 + df*0.86);
	float shade = 1.0 + (map.r-0.5)*grain;
	// Honey-coloured sapwood on the worn shoulders of the timbers.
	float lip = smoothstep(.405,.50,abs(COLOR.a-.5));
	vec3 base = COLOR.rgb;
	if (kind < 3) {
		float scuff = lip * smoothstep(.225,.749,map.r);
		base += (kind == 0 ? vec3(.228,.177,.127) : vec3(.084,.057,.032)) * scuff;
		base += vec3(.068,.095,.075)*max(0.,map.r-.51);
	}
	if (kind == 9) {
		// Two fine woven selvedges and a darker diamond in the velvet.
		// Use a footprint for the thread at the narrow gathered waist.
		float edge = min(1.0-UV.x,(1.0-UV.y)*4.8);
		float aa = max(.001,fwidth(edge));
		float braid = min(abs(edge-.035),abs(edge-.088));
		float weft = (1.-smoothstep(.0,.009+aa,braid))*.012/(.012+aa);
		vec2 knot = abs(fract(UV*vec2(4.,15.))-.5);
		float damask = 1.-smoothstep(.0,.085,abs(knot.x+knot.y-.41));
		base *= 1.+.21*damask;
		base += vec3(.766,.48,.165)*weft;
		base += vec3(.164,.028,.046)*(1.-abs(dot(view,n)));
	}
	float dip = dot(n-normal, cabinet_dir(lamp + fire * (2.0/(0.6+df))));
	vec3 col = base * max(0.18,shade) * light * max(0.27,1.0+dip*1.97) * flicker;
	col *= wick_pulse(TIME,world.x+world.z);
	// The lamp-glints move with the eye. The low fire catches the ridges
	// in the old floor and the returns of the fireplace, never a mirror.
	vec3 spec = vec3(1.0,.73,.47) * shine(r,lamp,sharp) * 1.36;
	spec += vec3(1.0,.56,.235) * shine(r,fire,sharp) * (flame*2.92);
	spec += vec3(1.0,.64,.27) * (
		shine(r,vec3(1.626,2.035,3.764)-world,sharp) +
		shine(r,vec3(-1.626,2.035,3.764)-world,sharp)) * 0.79;
	if (kind == 1) {
		// Broken colour from the night under the tall panes.
		col *= vec3(.78,.80,.89);
		spec += vec3(.38,.60,1.0) * (
			shine(r,vec3(0.0,2.2,5.9)-world,13.0) * 3.2 +
			shine(r,vec3(3.1,1.8,-3.1)-world,22.0) * 2.1);
		spec += vec3(1.,.61,.26) * (
			shine(r,vec3(-3.65,2.0,1.51)-world,27.0) +
			shine(r,vec3(-3.65,2.0,-1.51)-world,27.0));
	}
	float sky = clamp(light.b-light.r*.58,.0,1.0);
	spec += vec3(.45,.64,1.0)*sky * (0.03+0.12*max(0.0,r.z));
	float worn = clamp(.58+map.r,.38,1.50);
	col += gloss * spec * worn * clamp(.29+light.r,.3,1.25);
	if (kind == 5 || kind == 6) {
		// A strip of cool reflection on the side opposite the fire.
		float rim = 1.0 - clamp(dot(view,n),0.0,1.0);
		vec3 gold = kind == 6 ? vec3(1.,.681,.302) : vec3(.78,.662,.516);
		float band = 1./(1.+19.*abs(r.y+.257*r.x-.37));
		float cool = 1./(1.+18.*abs(r.y-.13*r.z+.14));
		float silk = 1./(1.+13.*abs(r.y-.316*r.z-.07));
		// Narrow, moving reflections soften into the tarnish around the pins.
		col *= .62+.34*max(0.,r.y);
		col += ((.043+rim*rim*.16)*(.45+max(0.0,r.z))+.23*cool*cool)*vec3(.62,.77,1.);
		col += gloss*gold*(1.24*band*band+.4*smoothstep(.76,.985,r.y)+.33*silk*silk);
		col += (gold*.017+base*.15)*(.29+map.r) + gold*lip*.24*map.r;
		col += gold*(kind == 6 ? .39 : .26)*smoothstep(.24,.91,n.y)*worn;
	}
	if (kind == 4) {
		// Irregular, abraded mineral grains, especially at the firebox.
		col += vec3(.129,.092,.063)*light*lip*smoothstep(.23,.71,map.r);
		col += vec3(.11,.072,.062)*smoothstep(.52,.81,map.r)*abs(dip);
	}
	if (kind == 7) {
		// Brass star charts are inlaid in the ceiling, not luminous.
		col = mix(col, COLOR.rgb * (0.335+light*.474), .71);
	}
	if (kind == 8) {
		float ember = smoothstep(.49,.74,map.r+0.053*sin(world.x*24.0+TIME*4.8));
		col += vec3(1.0,.32,.034) * (ember*.74+.05) * flame;
	}
	float edge = dot(SCREEN_UV-.5,SCREEN_UV-.5);
	col *= 1.04 - .46*edge;
	col = cabinet_rolloff(col);
	col += vec3(.011,.013,.024) * max(0.0,1.0-col.r);
	ALBEDO = cabinet_linear(col);
}
