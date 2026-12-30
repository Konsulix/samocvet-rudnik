shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_lava_cast.gdshaderinc"

uniform vec4 drops[4];  // centre.xy, radius, time from pinch
uniform vec2 roots[4];
uniform vec4 beads[4];  // detached brass
uniform vec2 hinges[4];
uniform vec4 nozzle;    // mouth.xy, front, thinning
uniform float split;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

vec4 pendant(vec2 p, vec2 root, vec4 drop, bool metal) {
	float r = max(0.06,drop.z);
	float flight = max(0.0,drop.w);
	vec2 z = p-drop.xy;
	float neck = 1.0-smoothstep(-0.25,0.024,drop.w);
	float stretch = 1.03+0.36*(1.0-neck)+min(0.28,flight*0.81);
	float taper = smoothstep(0.0,1.46,-z.y/r);
	vec2 ell = vec2(z.x*(1.0+0.53*taper),z.y/stretch);
	float d = length(ell)-r*(0.94-0.11*taper);
	float tail = 0.0;
	float stripe = z.x/r;
	if (drop.w < 0.16) {
		float stem = max(drop.y-root.y,0.1);
		float u = clamp((p.y-root.y)/stem,0.0,1.0);
		float strand = mix(root.x,drop.x,u) + sin(u*PI)*sin(phase*7.9)*r*0.12;
		vec2 link = vec2(p.x-strand,p.y-root.y-u*stem);
		float lip = 1.0-smoothstep(0.0,0.44,u);
		float w = 0.052 + 0.39*neck + 0.43*lip + 0.14*smoothstep(0.67,1.0,u);
		float pull = smoothstep(0.0,0.14,flight);
		float shaft = length(link)-r*w + r*pull*(0.32+2.55*u);
		d = join_skin(d,shaft,r*0.29);
		stripe = mix(link.x/max(0.37,w*r),stripe,smoothstep(0.69,1.0,u));
		tail = (1.0-smoothstep(0.0,0.25,u))*(1.0-smoothstep(0.0,0.12,flight));
	}
	if (d>18.0) { discard; }
	vec2 q = ell/r;
	float a = 1.0-smoothstep(-0.51,0.51,d);
	float halo = 0.68*exp2(-max(d,0.0)*0.33)*(1.0-smoothstep(12.0,18.0,d));
	float inside = clamp(-d/r,0.0,1.0);
	float edge = 1.0-smoothstep(0.0,0.16,inside);
	if (metal) {
		float v = clamp(0.5+0.47*stripe+0.081*q.y,0.0,1.0);
		vec3 gold = alloy(v,0.61+inside*0.38,0.16+0.41*neck);
		gold += vec3(0.83,0.74,0.63)*hood((q.y+0.24)*4.0)*hood((q.x+0.33)*2.1);
		float wet = smoothstep(-1.0,2.1,p.y-root.y);
		return vec4(mix(vec3(1.0,0.48,0.076),gold,a),max(a,halo*0.54)*wet*smoothstep(0.0,1.7,r));
	}
	vec3 grain = texture(basalt,q*vec2(0.096,0.041)-vec2(0.0,phase*0.34)).rgb;
	vec2 hot = (q-vec2(-0.15,0.18))*vec2(1.15,0.85);
	float temp = 0.37+0.61*(1.0-smoothstep(0.01,1.15,length(hot)));
	temp += 0.52*(grain.r-0.45)-0.25*edge-0.24*smoothstep(0.34,0.79,grain.g);
	temp += 0.46*hood((stripe+0.61*(grain.r-0.5))*3.19)*smoothstep(0.18,0.84,-q.y);
	vec3 rgb = blackbody(temp);
	vec2 glint = (q+vec2(0.49,0.07))*vec2(1.3,0.74);
	rgb += vec3(1.0,0.91,0.74)*0.82*exp2(-23.0*dot(glint,glint));
	rgb += vec3(0.80,0.39,0.10)*edge*smoothstep(0.21,0.57,-q.x);
	float wet = 1.0-tail*0.77*smoothstep(-r*0.36,r,root.y-p.y+(grain.r-0.4)*3.0);
	return vec4(mix(vec3(1.0,0.19,0.006),rgb,a),max(a,halo)*wet*smoothstep(0.0,2.61,r));
}

// A short tongue widens at the mouth, narrows under gravity and mushrooms
// as it lands. Travel along its curved centreline, so a moving outlet does
// not slide a screen-aligned texture across a stationary column.
vec4 torrent(vec2 p) {
	float front = nozzle.z;
	float pinch = nozzle.w;
	float bottom = frame.z + bow(course.y);
	float span = max(13.0,bottom-nozzle.y);
	float u = clamp((p.y-nozzle.y)/span,pinch*pinch,max(pinch*pinch,front));
	float t = surge.x;
	float travel = t*2.7;
	float bend = sin(u*PI);
	float mouth = 1.0-smoothstep(0.0,0.48,u);
	float stretch = smoothstep(0.60,1.0,u/max(0.01,front));
	float centre = mix(nozzle.x,course.y,u*(1.36-0.36*u));
	centre += bend*(3.2*sin(u*4.8-travel)+2.4*surge.z);
	float x = p.x-centre;
	float axial = p.y-nozzle.y-u*span;
	float width = (9.3 + mouth*6.6 + stretch*6.1 + 1.23*sin(13.0*u-travel*3.2));
	width *= (0.25+0.75*smoothstep(0.0,0.29,front)) * surge.w;
	width *= max(0.04,1.0-0.64*pinch-0.52*smoothstep(0.0,0.42,pinch)*(1.0-u));
	float d = length(vec2(x,axial))-width;
	float tail = split*smoothstep(0.11,0.36,front)*(1.0-pinch);
	float fork = 0.0;
	if (tail > 0.01) {
		// The second tongue peels away, stretches into pearls and hits a
		// different part of the strip. Its course never loops back uphill.
		float offset = surge.z*(7.1 + (36.0+4.0*sin(t*3.8))*u*(1.41-0.41*u));
		float x2 = x-offset;
		float neck = smoothstep(0.11,0.76,u)*sin(20.0*u-8.6*t);
		float w = 3.5+1.6*mouth+stretch*2.7+1.82*neck;
		float filament = length(vec2(x2,axial))-w*tail+4.2*(1.0-tail);
		if (filament < d) {
			x = x2;
			bottom = frame.z + bow(course.y+offset);
			fork = 1.0;
		}
		d = join_skin(d,filament,4.0*tail);
	}
	if (d > 25.0 || p.y > bottom+5.0) { discard; }
	float fade = smoothstep(0.0,0.063,front)*(1.0-smoothstep(0.89,1.0,pinch));
	float foot = 1.0-smoothstep(-9.0,4.0,p.y-bottom);
	float light = exp2(-max(0.0,d)*0.217)*mix(1.0,tail,fork);
	vec4 halo = vec4(1.0,0.21,0.012,0.57*light*fade*foot);
	if (d > 3.0) { return halo; }
	// Advect the skin more slowly than the liquid in its open seams.
	float wind = t*0.52;
	vec2 q = vec2(x*0.0129,(p.y-nozzle.y)*0.0039-wind);
	q.x += 0.015*sin(8.7*u-4.9*t) + 0.012*sin(14.1*u+0.09*x-7.9*t) + fork*0.44;
	vec3 grain = texture(basalt,q*vec2(0.93,1.34)+0.085).rgb;
	vec3 rock = fractures(q+0.055*grain.rb,q*vec2(1.33,1.19));
	float flow = texture(basalt,q*vec2(2.06,1.06)+0.03*grain.r-vec2(0.0,t*0.25)).r;
	d += (rock.y-0.45)*2.71+(grain.b-0.33)*2.06;
	float core = 1.0-exp2(-max(0.0,-d)*(0.21+0.31*fork));
	float flank = 1.0-smoothstep(0.0,3.8,-d);
	float wake = 0.5+0.5*sin(0.51*x+8.0*grain.r+1.91*rock.y);
	float crust = smoothstep(0.31,0.60,rock.y+0.13*(grain.r-0.49)) * smoothstep(0.04,0.22,rock.x);
	float seam = 1.0-smoothstep(0.006,0.185,rock.x);
	float film = 0.21+0.49*core + 0.51*(flow-0.45) + 0.20*wake - 0.22*flank;
	film -= (0.32+0.31*(1.0-core))*crust + 0.15*pinch;
	float heat_in = max(film,seam*(0.39+0.38*core+0.33*flow));
	vec3 lava = mix(vec3(0.097,0.052,0.048)+rock.z*0.16,blackbody(heat_in),smoothstep(0.06,0.26,heat_in));
	float bevel = clamp(dot(vec2(dFdx(d),dFdy(d)),vec2(-1.09,-1.7)),0.0,1.0);
	lava += vec3(0.82,0.58,0.31)*bevel*flank;
	float a = 1.0-smoothstep(-0.61,0.56,d);
	float wet = smoothstep(-9.0,10.0,p.y-nozzle.y+12.0*(rock.r-0.32));
	return vec4(mix(halo.rgb,lava,a),max(a*fade*foot,halo.a)*wet);
}

void fragment() {
	int i = clamp(int(floor(UV.x*0.5)),0,3);
	if (UV.x<7.5) {
		COLOR = pendant(point,roots[i],drops[i],false);
	} else if (UV.x<9.5) {
		COLOR = torrent(point);
	} else {
		int j = clamp(int(floor((UV.x-10.0)*0.5)),0,3);
		COLOR = pendant(point,hinges[j],beads[j],true);
	}
}
