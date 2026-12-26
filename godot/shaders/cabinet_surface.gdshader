shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/cabinet.gdshaderinc"

// UV is grain, UV2 the lighting (linear sample, no mip). Each joiner's
// bevel already has its own swatch and light. See art/astra/cabinet.
uniform sampler2D surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_atlas : filter_linear, repeat_disable;
uniform sampler2D charts : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform int kind = 0;
uniform float grain = 1.0;
uniform float relief = 0.3;
uniform float gloss = 0.1;
uniform float sharp = 17.0;

varying vec3 world;
varying vec3 chart_uv;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	chart_uv = vec3(0.);
	if (kind == 2) {
		// Seven charts on the timber slopes. The fifth slope is clear
		// glass. The hip rafters and the collar mask the outer margins.
		float bay = floor(COLOR.a*8.+.5);
		vec2 side = vec2(cos(bay*PI*.25),sin(bay*PI*.25));
		float slot = bay > 4. ? bay-1. : bay;
		float u = .5+dot(world.xz,side)/3.3676142;
		chart_uv = vec3((u+mod(slot,2.))*.5,1.-(world.y-3.3)/1.075,floor(slot*.5));
	}
}

float shine(vec3 r, vec3 d, float focus) {
	float k = max(0.0, 1.0 - dot(r, cabinet_dir(d)));
	float lobe = 1.0 / (1.0 + focus * k);
	return lobe * lobe / (1.0 + 0.19 * dot(d,d));
}

void fragment() {
	vec3 map = texture(surface, kind == 8 ? UV*vec2(.43,1.59) : UV).rgb;
	vec3 enc = texture(light_atlas, UV2).rgb;
	vec3 light = enc / max(vec3(0.055), 1.0 - enc);
	vec3 normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec2 slopes = (map.gb - vec2(0.5)) * relief;
	vec3 n = cabinet_dir(normal + mat3(INV_VIEW_MATRIX) * (TANGENT*slopes.x + BINORMAL*slopes.y));
	vec3 view = mat3(INV_VIEW_MATRIX) * VIEW;
	vec3 r = reflect(-view,n);
	vec3 lamp = vec3(0.0,3.451,0.0) - world;
	vec3 fire = vec3(3.57,0.521,0.0) - world;
	float df = dot(fire,fire);
	float flame = hearth_pulse(TIME);
	float flicker = 1.0 + (flame-1.0) / (1.0 + df*0.86);
	float shade = 1.0 + (map.r-0.5)*grain;
	// Honey-coloured sapwood on the worn shoulders of the timbers.
	float lip = smoothstep(.405,.50,abs(COLOR.a-.5));
	vec3 base = COLOR.rgb;
	if (kind < 2) {
		float scuff = lip * smoothstep(.225,.749,map.r);
		base += (kind == 0 ? vec3(.228,.177,.127) : vec3(.084,.057,.032)) * scuff;
		base += vec3(.068,.095,.075)*max(0.,map.r-.51);
	}
	if (kind == 8) {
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
		col *= vec3(.78,.8,.86);
		spec += vec3(.38,.60,1.0) * (
			shine(r,vec3(0.0,2.2,5.9)-world,13.0) * 3.2 +
			shine(r,vec3(3.1,1.8,-3.1)-world,22.0) * 2.1);
		spec += vec3(1.,.61,.26) * (
			shine(r,vec3(-3.65,2.0,1.51)-world,27.0) +
			shine(r,vec3(-3.65,2.0,-1.51)-world,27.0));
		// Broken reflection of the full firebox across the floorboard ribs.
		vec3 streak = vec3(r.x,r.y*.42,r.z);
		float reflected = shine(cabinet_dir(streak),fire*vec3(1.,.42,1.),13.);
		spec += vec3(1.,.393,.083)*reflected*flame*(.73+.83*map.r);
		col += vec3(.24,.074,.012)*flame/(.42+df)*max(0.,map.r+.18);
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
		// Rough scale and pale mica in the split faces. Smoke has settled
		// above the mouth, the low embers warm the edges of the returns.
		vec3 flake = texture(surface,UV*2.7+.189).rgb;
		float mica = smoothstep(.5,.819,.72*map.r+.28*flake.r);
		float fracture = clamp(1.45*abs(n.y)+.65*lip+.28*abs(n.z),0.,1.);
		col *= vec3(.954,1.,.931) * (.8+.39*flake.r);
		col += vec3(.375,.304,.243)*light*(.13+fracture)*mica;
		col += vec3(.08,.063,.041)*light*fracture*smoothstep(.26,.64,flake.r);
		if (world.x > 3. && world.y > 0.) {
			vec2 edge = max(vec2(abs(world.z)-.54,world.y-.965),vec2(0.));
			float soot = (1.-smoothstep(.95,1.33,world.y))*smoothstep(.565,.991,world.y);
			soot *= 1.-smoothstep(.37,.791,abs(world.z));
			float back = smoothstep(3.63,3.98,world.x);
			col *= (1.-soot*.42)*(1.-back*.237);
			float warmth = 1./(1.+128.*dot(edge,edge));
			warmth *= smoothstep(3.26,3.655,world.x)+.31*smoothstep(.33,.79,n.y);
			warmth *= (1.-.745*back)*(1.-.67*soot);
			col += vec3(.369,.13,.024) * warmth * (.24+.65*map.r+fracture) * flame;
		}
	}
	if (kind == 2) {
		// The thin engraved lines use the same mip filtering as a texture,
		// so they cannot flicker in and out between subpixel triangles.
		vec2 uv = vec2(chart_uv.x,(chart_uv.z+clamp(chart_uv.y,.007,.993))*.25);
		float foil = texture(charts,uv).r;
		vec3 gold = vec3(1.,.823,.514)*(.47+light*.52)*(.815+map.r*.35);
		col += vec3(.034,.058,.068)*max(0.,map.r-.51);
		col = mix(col,gold,min(1.,foil*1.28));
	}
	if (kind == 7) {
		float pulse = .049*sin(world.x*24.+TIME*4.8+world.y*16.);
		float ember = smoothstep(.565,.812,map.r+pulse);
		float cracks = smoothstep(.138,.45,base.r);
		float ash = smoothstep(.315,.557,world.y);
		col *= .42;
		col += vec3(1.0,.312,.034) * (ember*.74+.041+.49*cracks) * flame;
		col += vec3(1.,.198,.016)*(1.-ash)*(.114+.185*map.r)*flame;
	}
	float edge = dot(SCREEN_UV-.5,SCREEN_UV-.5);
	col *= 1.04 - .46*edge;
	col = cabinet_rolloff(col);
	col += vec3(.011,.013,.024) * max(0.0,1.0-col.r);
	ALBEDO = cabinet_linear(col);
}
