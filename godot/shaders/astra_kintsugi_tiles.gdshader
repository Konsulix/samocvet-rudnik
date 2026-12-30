shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/astra/display.gdshaderinc"
#include "res://shaders/astra/urushi.gdshaderinc"

// The original live ink includes every control, the title gradient and chips.
// Only the backing changes when a fragment lands upside down.
uniform sampler2D ink : filter_linear, repeat_disable;
uniform sampler2D studio : filter_linear, repeat_disable;
uniform sampler2D specimen : filter_linear, repeat_disable;
uniform sampler2D previous : filter_linear, repeat_disable;
uniform sampler2D reverse : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D slate : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D casing : source_color, filter_linear, repeat_disable;
uniform sampler2D divider : source_color, filter_linear, repeat_disable;
uniform vec4 art;
uniform vec4 pieces[64]; // pivot.xy, landing rank, signed variation (negative flips)
uniform bool verso = false;
uniform bool substrate = false;
uniform bool flying = false;
uniform float tilt = 0.0;

varying vec3 sheet;
varying vec3 fired;
varying vec4 detail;
varying vec4 flight;
varying vec2 joint;

vec3 rotate_shard(vec3 p,vec3 axis,float c,float s) {
	return c*p+s*cross(axis,p)+(1.0-c)*axis*dot(axis,p);
}

void vertex() {
	vec4 piece = pieces[int(round(COLOR.r*255.0))];
	float a = (COLOR.g-0.5)*TAU;
	vec2 outward = vec2(cos(a),sin(a));
	vec2 p = VERTEX;
	vec2 path = piece.xy-fracture.xy;
	float seed = abs(piece.w);
	float rank = piece.z;
	float t = fracture.z;
	float r = length(path);
	vec2 dir = path/max(r,0.01);
	vec2 across = vec2(dir.y,-dir.x);
	float launch = 0.86+min(0.23,r*0.00052)+seed*0.07;
	float age = max(0.0,t-launch);
	float out_k = 1.0-max(0.0,1.0-age/0.95)*max(0.0,1.0-age/0.95);
	float arrive = 2.28+1.41*rank;
	float home = clamp((t-arrive+0.69)/0.69,0.0,1.0);
	float lift = out_k*(1.0-smoothstep(0.0,1.0,home));
	float hit = max(0.0,t-arrive);
	float bounce = sin(hit*40.0)*exp(-hit*18.0);
	bool down = piece.w<0.0;
	float roll = lift*(0.38+2.52*seed+0.43*age);
	// At edge-on reflect the local coordinates about the hinge. The other
	// side can now turn into the original irregular socket without mirroring it.
	if (down) roll = (2.13+0.49*seed)*out_k+(PI-2.13-0.49*seed)*smoothstep(0.03,1.0,home);
	bool folded = down && roll>1.570796;
	float angle = (folded ? roll-PI : roll)+0.085*bounce;
	vec3 axis = vec3(across+vec2(0.39*(seed-0.5),0.18),0.0);
	axis /= max(0.0001,length(axis));
	float spin = (seed-0.52)*lift*(1.23+0.76*age);
	vec3 local = vec3(p-piece.xy,(COLOR.a-1.0)*6.6);
	vec3 face = COLOR.b>0.5 ? vec3(outward,0.0) : vec3(0.0,0.0,1.0);
	float c = cos(angle), s = sin(angle);
	vec3 moved = rotate_shard(local,axis,c,s);
	fired = rotate_shard(face,axis,c,s);
	vec3 upright = vec3(0.0,0.0,1.0);
	moved = rotate_shard(moved,upright,cos(spin),sin(spin));
	fired = rotate_shard(fired,upright,cos(spin),sin(spin));
	float throw_k = (65.0+seed*62.0+0.081*r);
	vec2 delta = dir*throw_k+across*((seed-0.5)*66.0+age*12.0);
	delta.y += (age*age*51.0-38.0*age-16.0);
	float depth = moved.z+lift*(seed-0.34)*123.0;
	vec2 center = frame.xy*0.5;
	vec2 pos = piece.xy+delta*lift+moved.xy+dir*(2.5*bounce);
	float w = 1.0-depth/810.0;
	if (verso) {
		pos = vec2(frame.x-p.x,p.y);
		w = 1.0;
	} else if (abs(tilt)>0.0) {
		w = 1.0-(p.x-center.x)*sin(tilt)*0.7/frame.x;
		pos.x = center.x+(p.x-center.x)*cos(tilt);
	}
	VERTEX = center+(pos-center)/w;
	sheet = vec3(p,1.0)/w;
	joint = UV/w;
	detail = vec4(outward,COLOR.b,seed);
	flight = vec4(lift,float(folded),float(down),COLOR.a/w);
}

// Use the same non-tiling nine-patch as Reveal's KitBox. The studio
// window and the slate have different radii where they meet the brass.
vec4 foundation(vec2 p,float inset,float panel,out float brass) {
	vec2 extent = vec2(textureSize(casing,0))/3.0;
	vec2 inner = clamp((p-26.0)/(frame.xy-52.0),vec2(0.0),vec2(1.0));
	vec2 patch = p+(extent-frame.xy)*inner;
	vec4 base = texture(casing,patch/extent);
	vec3 haze = texture(studio,(p-window.xy)/window.zw).rgb;
	vec2 at = p-vec2(window.x,frame.z);
	vec3 rock = texture(slate,at*3.0/vec2(textureSize(slate,0))).rgb;
	rock *= 1.0-0.30*(1.0-smoothstep(0.0,10.0,at.y));
	base = mix(base,vec4(mix(haze,rock,panel),1.0),inset);
	float y = (at.y+window.x)*3.0/float(textureSize(divider,0).y);
	vec4 lip = texture(divider,vec2(p.x/frame.x,y));
	float band = lip.a*step(0.0,y)*step(y,1.0);
	brass = max(1.0-inset,band);
	base.rgb = mix(base.rgb,lip.rgb,band);
	return base;
}

// Travelling time is measured along torn edges. Fronts slow down at the
// outside, then spill over the lip and run down the denser slate network.
float arrival(vec2 p,float route) {
	float lower = clamp((p.y-frame.z)/(frame.y-frame.z),0.0,1.0);
	float reach = clamp(route/396.0,0.0,1.0);
	float glass = 0.76+reach*(0.96+0.51*reach);
	float tail = 2.03+lower*(0.65+0.53*lower)+0.21*reach;
	return mix(glass,tail,smoothstep(frame.z-62.0,frame.z+9.0,p.y));
}

// The slate keeps its gold. Glass only lets it run through: the crack
// closes behind the cooling front. Brass mends clean, no gold on it.
vec3 bead(vec3 color,vec2 p,vec2 seam,float opened,float motion,float brass,float glass) {
	float d = seam.x;
	float age = fracture.z-pour-arrival(p,seam.y);
	float heat = molten(age);
	float laid = smoothstep(-0.042,0.018,age);
	float closed = max(brass*laid,glass*smoothstep(0.12,0.95,age));
	// a hair in places, a swell in others, as the brush left it
	vec2 w = p+vec2(9.0*sin(p.y*0.041),8.0*sin(p.x*0.037));
	float run = 0.5+0.27*sin(w.x*0.071+w.y*0.043)+0.23*sin(w.y*0.089-w.x*0.052+1.7);
	float width = mix(0.45,1.72,run*run*(3.0-2.0*run))*(1.0+0.10*sin(p.y*0.31+p.x*0.24));
	width *= 1.0+0.25*heat;
	float x = d/width;
	float gap = 1.12;
	vec3 metal = native(vec3(-detail.xy*min(x,1.0)*0.8,1.0),p*0.05,(p.x*0.6+p.y*0.4)/320.0+tilt*0.2,vec3(0.94,0.75,0.30));
	metal = anneal(metal,age);
	float fill = 1.0-smoothstep(width-0.27,width+0.2,d);
	float cut = 1.0-smoothstep(gap+0.10,gap+0.85,d);
	vec3 split = mix(vec3(0.022,0.013,0.019),vec3(0.12,0.05,0.016),motion);
	vec3 c = mix(color,split,opened*cut*(1.0-max(closed,laid)));
	float lip = peak((d-gap-0.46)*1.12);
	c += vec3(0.61,0.51,0.34)*lip*opened*(1.0-laid)*(0.68+0.51*detail.y);
	c = mix(c,metal,laid*fill*(1.0-closed));
	c += vec3(1.0,0.38,0.052)*heat*(0.82*peak(d*0.067)+0.23*peak(d*0.021))*(1.0-0.7*brass);
	return c;
}

void fragment() {
	vec2 p = sheet.xy/sheet.z;
	vec2 uv = p/frame.xy;
	vec2 seam = joint/sheet.z;
	float age = fracture.z;
	float release = age-0.61*min(1.0,seam.y/540.0);
	float opened = smoothstep(0.0,0.047,release);
	float motion = flight.x;
	float light = dot(fired,vec3(-0.56,-0.39,0.73));
	vec4 base;
	if (detail.z>0.5) {
		if (fired.z<=0.0 || motion<0.001 || verso || substrate) discard;
		float h = flight.w/sheet.z;
		float grain = hash21(floor(p*2.4)+floor(h*13.0));
		float edge = smoothstep(0.76,1.0,h)+0.63*(1.0-smoothstep(0.0,0.21,h));
		vec3 clay = mix(vec3(0.14,0.077,0.042),vec3(0.87,0.68,0.43),0.45+light*0.42+grain*0.19);
		base = vec4(mix(clay,leaf(0.72+0.46*light+grain*0.24),edge),smoothstep(0.0,0.06,fired.z));
	} else {
		vec2 q = abs(p-0.5*frame.xy)-0.5*frame.xy+frame.w;
		float inset = 1.0-smoothstep(frame.w-window.x-0.38,frame.w-window.x+0.38,length(max(q,vec2(0.0))));
		vec2 h = vec2(max(0.0,abs(p.x-frame.x*0.5)-window.z*0.5+22.0),max(0.0,frame.z+22.0-p.y));
		float panel = 1.0-smoothstep(21.65,22.35,length(h));
		vec2 mirrored = vec2(frame.x-p.x,p.y);
		vec3 backing = texture(reverse,(mirrored-art.xy)/art.zw).rgb;
		float brass;
		base = foundation(p,inset,panel,brass);
		float glass = verso ? 0.0 : inset*(1.0-panel);
		if (verso) brass = 1.0-inset;
		bool turned = flight.y>0.5;
		bool opposite = fired.z<0.0;
		if (verso) {
			base.rgb = mix(base.rgb,backing,inset*(1.0-flight.z*panel));
		} else if (turned || opposite) {
			base.rgb = mix(base.rgb,backing,inset*(opposite ? 1.0 : panel));
		}
		if (!verso && fracture.w>1.5 && age<1.92) {
			float keep = 1.0-smoothstep(1.25,1.89,age);
			base.rgb = mix(base.rgb,texture(previous,uv).rgb,keep*float(!opposite && !turned));
		}
		if (seam.x<48.0) base.rgb = bead(base.rgb,p,seam,opened,motion,brass,glass*(1.0-brass));
		if (!verso && !substrate) {
			if (!flying) {
				vec4 jewel = texture(specimen,(p-window.xy)/window.zw);
				base.rgb = mix(base.rgb,jewel.rgb,inset*(1.0-panel)*jewel.a);
			}
			if (!opposite && (!turned || age>1.75)) {
				vec4 words = texture(ink,uv);
				// Transparent SubViewports store premultiplied colours.
				vec3 printed = base.rgb*(1.0-words.a)+words.rgb;
				float nick = opened*(1.0-smoothstep(0.56,1.17,seam.x))*(1.0-smoothstep(1.48,1.9,age));
				base.rgb = mix(printed,vec3(0.03,0.018,0.01),nick);
			}
			base.rgb *= mix(1.0,0.55+0.53*abs(light),motion);
			base.rgb *= 1.0+clamp((uv.x-0.5)*sin(tilt)*1.0,-0.15,0.15);
			base.rgb += vec3(0.48,0.31,0.13)*motion*peak((abs(light)-0.96+0.07*sin(p.y*0.023))*10.0);
		}
	}
	COLOR = base;
}
