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
	if (hooks > 0) VERTEX = cabinet_sway(VERTEX);
}

float shine(vec3 r, vec3 d, float focus) {
	float k = max(0.0, 1.0 - dot(r, cabinet_dir(d)));
	float lobe = 1.0 / (1.0 + focus * k);
	return lobe * lobe / (1.0 + 0.19 * dot(d,d));
}

void fragment() {
	vec4 material = texture(surface, kind == 8 ? UV*vec2(.67,3.8) : UV);
	vec3 map = kind == 8 ? material.agb : material.rgb;
	vec4 atlas = texture(light_atlas, UV2);
	vec3 enc = atlas.rgb;
	float spill_light = cabinet_spill(atlas.a);
	vec3 light = enc / max(vec3(0.055), 1.0 - enc);
	light = window_light(light, TIME);
	vec3 normal = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec2 slopes = (map.gb - vec2(0.5)) * relief;
	vec3 n = cabinet_dir(normal + mat3(INV_VIEW_MATRIX) * (TANGENT*slopes.x + BINORMAL*slopes.y));
	vec3 view = mat3(INV_VIEW_MATRIX) * VIEW;
	vec3 r = reflect(-view,n);
	vec3 lamp = vec3(0.0,3.451,0.0) - world;
	vec3 fire = vec3(3.57,0.521,0.0) - world;
	float df = dot(fire,fire);
	float flame = hearth_pulse(TIME);
	float fire_level = night == STORM ? 1.95 : (night == MOON ? .78 : 1.);
	float flicker = 1.0 + (flame-1.0) / (1.0 + df*0.86);
	float shade = 1.0 + (map.r-0.5)*grain;
	// Pale fibres along the shoulders of the air-dried frame.
	float lip = smoothstep(.405,.50,abs(COLOR.a-.5));
	vec3 base = COLOR.rgb;
	if (kind < 2) {
		float scuff = lip * smoothstep(.225,.749,map.r);
		base += (kind == 0 ? vec3(.123,.117,.106) : vec3(.076,.068,.062)) * scuff;
		base += vec3(.068,.095,.075)*max(0.,map.r-.51);
		if (kind == 0 && COLOR.b > .81*COLOR.r) {
			// The silvery surface scatters the cold skylight even
			// where one face of a post is close to an oil lamp.
			light = mix(light,vec3(dot(light,vec3(.30,.49,.21))),.34);
			base *= vec3(1.13,1.083,1.02);
		}
	}
	if (kind == 8) {
		// Undyed linen, with a folded selvedge catching the desk light.
		float edge = min(1.0-UV.x,(1.0-UV.y)*4.8);
		float aa = max(.001,fwidth(edge));
		float braid = min(abs(edge-.035),abs(edge-.088));
		float weft = (1.-smoothstep(.0,.009+aa,braid))*.012/(.012+aa);
		base += vec3(.107,.096,.073)*weft;
		base += vec3(.069,.065,.06)*(1.-abs(dot(view,n)));
	}
	float dip = dot(n-normal, cabinet_dir(lamp + fire * (2.0/(0.6+df))));
	vec3 col = base * max(0.18,shade) * light * max(0.27,1.0+dip*1.97) * flicker;
	if (kind == 3) {
		// In the yellow pools the worn plaster shows warm lime through
		// the copper wash. In the shadows the pigment stays blue-green.
		float oil = smoothstep(.16,1.14,light.r-light.b);
		vec3 chalk = mix(vec3(1.28,.946,.965),vec3(1.73,.91,1.),oil);
		col *= mix(vec3(1.,.98,.986),chalk,smoothstep(.08,.51,light.r-light.b));
		col *= vec3(1.052,.953,.978);
	}
	col *= wick_pulse(TIME,world.x+world.z);
	// The lamp-glints move with the eye. The low fire catches the ridges
	// in the old floor and the returns of the fireplace, never a mirror.
	vec3 spec = vec3(1.0,.78,.53) * shine(r,lamp,sharp) * .79;
	spec += vec3(1.0,.56,.235) * shine(r,fire,sharp) * (flame*2.38*fire_level);
	spec += vec3(1.0,.64,.27) * (
		shine(r,vec3(1.626,2.035,3.764)-world,sharp) +
		shine(r,vec3(-1.626,2.035,3.764)-world,sharp)) * 0.79;
	if (kind == 1) {
		// Broken colour from the night under the tall panes.
		col *= vec3(.875,.879,.923);
		vec3 sky_tint = cabinet_glass_light();
		if (night == MOON) {
			// A ragged reflection of the moon between the mullion shadows.
			float spot = 1./(1.+43.*max(.0,1.-dot(r,cabinet_dir(MOON_RAY))));
			spec += sky_tint*spot*(.48+2.55*spill_light)*(.06+map.r);
		}
		spec += sky_tint * (
			shine(r,vec3(0.0,2.2,5.9)-world,13.0) * 2.45 +
			shine(r,vec3(3.1,1.8,-3.1)-world,22.0) * 2.76);
		// The bay's reflection splits into narrow streaks along the grain.
		vec2 pane = world.xy+r.xy*((6.15-world.z)/max(.15,r.z));
		float bay = (1.-smoothstep(1.25,1.60,abs(pane.x))) * smoothstep(.7,1.54,pane.y)
			* (1.-smoothstep(2.31,2.87,pane.y)) * smoothstep(.12,.62,r.z);
		float bars = min(abs(fract(pane.x*1.56+.5)-.5),abs(fract(pane.y*.716+.5)-.5));
		spec += sky_tint*bay*smoothstep(.03,.145,bars)*(.45+.57*map.r);
		spec += vec3(1.,.61,.26) * (
			shine(r,vec3(-3.65,2.0,1.51)-world,27.0) +
			shine(r,vec3(-3.65,2.0,-1.51)-world,27.0));
		// A strip of warm light breaks on the floor below each
		// working lamp. Irregular fibres interrupt the reflection.
		float spill = shine(r,vec3(2.814,1.161,-2.047)-world,39.)
			+ shine(r,vec3(-1.966,1.278,-3.264)-world,39.)
			+ .64*shine(r,vec3(.0,1.08,-3.34)-world,31.);
		spec += vec3(1.,.618,.326)*spill*(.91+1.23*map.r);
		// Broken reflection of the full firebox across the floorboard ribs.
		vec3 streak = vec3(r.x,r.y*.42,r.z);
		float reflected = shine(cabinet_dir(streak),fire*vec3(1.,.42,1.),13.);
		spec += vec3(1.,.393,.083)*reflected*flame*fire_level*(.73+.83*map.r);
		vec3 quartz = vec3(-3.538,.211,-1.061)-world;
		spec += vec3(.51,.328,.152)*shine(r,quartz,28.)*(.5+map.r);
		col += vec3(.145,.055,.012)*flame*fire_level/(.42+df)*max(0.,map.r+.18);
	}
	float sky = clamp(light.b-light.r*.58,.0,1.0);
	spec += vec3(.45,.64,1.0)*sky * (0.03+0.12*max(0.0,r.z));
	float worn = clamp(.58+map.r,.38,1.50);
	col += gloss * spec * worn * clamp(.29+light.r,.3,1.25);
	if (kind == 5 || kind == 6) {
		// A strip of cool reflection on the side opposite the fire.
		float rim = 1.0 - clamp(dot(view,n),0.0,1.0);
		vec3 metal = kind == 6 ? vec3(.82,.698,.561) : vec3(.705,.705,.695);
		float band = 1./(1.+19.*abs(r.y+.257*r.x-.37));
		float cool = 1./(1.+18.*abs(r.y-.13*r.z+.14));
		float silk = 1./(1.+13.*abs(r.y-.316*r.z-.07));
		// Narrow, moving reflections soften into the tarnish around the pins.
		col *= .62+.34*max(0.,r.y);
		float key = clamp(.24+.87*light.r,.27,1.);
		col += ((.023+rim*rim*.14)*(.45+max(0.0,r.z))+.16*cool*cool)*vec3(.62,.77,.94)*key;
		col += gloss*metal*key*(1.18*band*band+.4*smoothstep(.76,.985,r.y)+.33*silk*silk);
		col += (metal*.012+base*.09)*(.29+map.r) + metal*lip*.14*map.r;
		col += metal*.19*smoothstep(.24,.91,n.y)*worn*key;
	}
	if (kind == 4) {
		// Rough scale and pale mica in the split faces. Smoke has settled
		// above the mouth, the low embers warm the edges of the returns.
		vec3 flake = texture(surface,UV*2.7+.189).rgb;
		float mica = smoothstep(.5,.819,.72*map.r+.28*flake.r);
		float fracture = clamp(1.45*abs(n.y)+.65*lip+.28*abs(n.z),0.,1.);
		col *= vec3(.901,.932,.966) * (.8+.39*flake.r);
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
			col += vec3(.369,.13,.024) * warmth * (.24+.65*map.r+fracture) * flame*fire_level;
		}
	}
	if (kind == 2) {
		// Worn ultramarine pigment. The narrow edges and the high fibres
		// lose paint first. Old wood shows under the blue in patches.
		float age = texture(surface,UV*vec2(.31,1.8)+.667).r;
		float bare = smoothstep(.607,.795,.65*map.r+.35*age+.18*lip);
		vec3 exposed = vec3(.353,.255,.188)*light*(.39+map.r);
		col = mix(col,exposed,.8*bare);
		col += vec3(.013,.031,.05)*max(0.,map.r-.25)*(.55+age);
		col *= (.816+.35*age);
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
	if (night != RAIN) {
		float satin = kind == 1 ? .934 : (kind == 4 ? .498 : .725);
		col += cabinet_bounce(spill_light,map.r,flame)*satin;
	}
	col *= cabinet_out(world);
	float edge = dot(SCREEN_UV-.5,SCREEN_UV-.5);
	col *= 1.04 - .46*edge;
	col = cabinet_rolloff(col);
	col += vec3(.016,.020,.026) * max(0.0,1.0-col.r);
	ALBEDO = cabinet_linear(col);
}
