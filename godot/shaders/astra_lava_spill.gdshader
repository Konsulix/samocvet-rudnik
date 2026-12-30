shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://shaders/astra/legend_lava_cast.gdshaderinc"

// Each catch keeps its own shape and birth date. Only the heat can cross
// from a newer layer into an older one.
uniform vec4 scars[14];
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float runnel(vec2 p, float reach, float radius, float k) {
	float h = clamp(p.y, 0.0, reach);
	float u = h / max(1.0, reach);
	float x = p.x - h * (0.18 * sin(k) + 0.043 * sin(k * 3.1 + h * 0.16));
	float width = radius * (0.46 + 0.63 * smoothstep(0.78,1.0,u) + 0.89 * (1.0-u)*(1.0-u));
	width *= 1.0 + 0.11 * sin(h*0.34 + k);
	return length(vec2(x,p.y-h)) - width;
}

float catchment(vec2 p, float age, float r, float k) {
	float slide = 1.0 - exp2(-5.1*age);
	float radius = r * (0.19 + slide*(2.04 + 1.74*k));
	float lean = radius * 0.32 * sin(k*19.0);
	float h = clamp(p.x-lean, -radius, radius);
	float m = h/radius;
	float depth = (1.0 - m*m) * smoothstep(0.0,0.52,slide);
	float wave = (sin(19.0*k + h*0.26) + 0.43*cos(k*9.0 - h*0.57)) * smoothstep(0.0,0.39,slide);
	float impact = exp2(-11.0*age);
	float height = r * (0.19 + 0.87*impact + 0.27*depth + 0.114*wave);
	float pool = length(vec2(p.x-lean-h, p.y+0.74*wave+r*(impact+0.13))) - height;
	if (age > 0.14 && p.y > -6.0) {
		float flow = 1.0 - exp2(-2.51*(age-0.14));
		float reach = r * (2.31 + 3.69*k) * flow;
		float w = r * (0.40 + 0.084*sin(k*27.4)) * smoothstep(0.0,0.39,flow);
		float tongue = runnel(vec2(p.x-lean*1.41,p.y),reach,w,k*19.0);
		pool = join_skin(pool,tongue,3.8*flow+0.01);
		if (age > 0.38 && r > 6.0) {
			float f = smoothstep(0.38,1.41,age);
			float shift = sign(lean) * 0.54*radius;
			float small = runnel(vec2(p.x+shift,p.y),r*(1.68+0.81*cos(k*13.0))*f,0.65*f*w,k*19.0+4.0);
			pool = join_skin(pool,small,2.4*f+0.01);
		}
	}
	return pool;
}

// The wave runs over the sill, washing thin at the banks. Breached pockets
// feed narrow runnels at the low points, not equally spaced scallops.
float lake(vec2 p, float local, float stop, float h, float k) {
	float x = p.x - course.x;
	float side = x < 0.0 ? -1.0 : 1.0;
	float bank = min(p.x,frame.x-p.x);
	float speed = (154.0+29.0*surge.z*side)*surge.w;
	float r = max(0.0, surge.x*speed);
	float brim = max(abs(x)-r,7.0-bank);
	float fresh = hood((p.x-course.y) * 0.014);
	float live = 1.0-smoothstep(0.0,1.55,stop);
	float crest = hood(local*6.2);
	float motion = min(surge.x, surge.y+0.87);
	float distance_x = sqrt(x*x+49.0);
	float swell = (2.4*sin(0.076*distance_x-motion*4.8) + 1.2*sin(0.163*distance_x-motion*7.3)) * live;
	float mass = 0.55 + 0.45 * smoothstep(0.0,0.42,local);
	float deep = mass*(3.74+1.37*h+1.1*k+3.1*crest+7.03*fresh+1.17*swell);
	deep *= surge.w * (0.59+0.41*live);
	// Conserve the bright lower bead as the falling stream turns sideways.
	deep += exp2(-8.1*surge.x)*8.0;
	float fold = clamp(deep*0.53,1.87,8.0);
	float shelf = -fold - 1.22 + 1.24*sin(x*0.054+surge.z) + 0.43*swell;
	float flow = length(vec2(max(0.0,brim),p.y-shelf)) - max(0.35,deep);
	if (p.y > -9.0 && local > 0.04) {
		float rill = smoothstep(0.05,1.32,local);
		float u = surge.w*(0.6+0.4*live);
		float a = p.x-course.z;
		float b = p.x-course.w;
		if (abs(a)<31.0) {
			float tongue = runnel(vec2(a,p.y),rill*(59.0+9.0*surge.z),rill*6.39*u,3.41+surge.z*0.34);
			flow = join_skin(flow,tongue,rill*8.6);
		}
		if (abs(b)<24.0) {
			float tongue = runnel(vec2(b,p.y),rill*(31.0-6.0*surge.z),rill*4.31*u,0.41-surge.z*0.45);
			flow = join_skin(flow,tongue,rill*6.3);
		}
		float lip = x - surge.z*30.0;
		if (abs(lip)<26.0) {
			float tongue = runnel(vec2(lip,p.y),rill*24.0,rill*3.43*u,3.8);
			flow = join_skin(flow,tongue,rill*6.1);
		}
	}
	return flow;
}

vec4 deposit(vec2 p, bool under) {
	float bend = bow(p.x);
	float y = p.y - frame.z - bend;
	float edge = min(p.x,frame.x-p.x);
	// The panel clips its own corners. Draw their entire small overflows
	// with the upper piece so no seam is cut at the straight/curve join.
	bool slate = y > max(3.0,2.5-bend) && edge>=27.0;
	if (under != slate) { discard; }
	float d = 100.0;
	float energy = 0.0;
	float age = 30.0;
	float dx = 0.0;
	float old = 0.0;
	float poured = 0.0;
	float local = surge.x - arrive(p.x);
	float stop = cooling();
	float forge = recast(p.x);
	if (forge > 0.32) { discard; }
	for (int i=0; i<14; i++) {
		vec4 mark = scars[i];
		float t = phase-mark.y;
		float x = p.x-mark.x;
		float r = mark.z;
		if (r < 0.1 || t>18.8 || abs(x)>r*5.25+15.0 || y>r*6.5+14.0 || y < -r*2.23-16.0) { continue; }
		float pool = catchment(vec2(x,y),t,r,mark.w);
		float cool = 1.0-smoothstep(0.28,1.36+r*0.139+mark.w*0.8,t);
		float hot = max(0.0,cool-max(0.0,pool)*0.041);
		energy = max(energy,hot);
		if (pool < d || (pool < 0.0 && t < age)) {
			age = t;
			dx = x;
		}
		old += smoothstep(0.47,1.96,t)*(1.0-smoothstep(-1.0,2.0,pool));
		d = join_skin(d,pool,2.21);
	}
	if (surge.x >= 0.0 && local > -0.24 && edge > -9.0) {
		float h = sin(p.x*0.038+0.67*surge.z);
		float k = cos(p.x*0.13+0.41*surge.z);
		float l = lake(vec2(p.x,y),local,stop,h,k);
		float loss = smoothstep(-0.15,2.49,stop - 0.35*hood((p.x-course.y)*0.015));
		float temp = (0.78+0.18*hood(local*7.0)+0.067*hood((p.x-course.y)*0.024))*(1.0-loss);
		float warm = max(0.0,temp-max(l,0.0)*0.021);
		energy = max(energy,warm);
		poured = 1.0-smoothstep(-0.41,8.0,l);
		if (l < d || l < 0.0) {
			age = 0.19 + max(0.0,stop);
			dx = p.x-course.y;
		}
		d = join_skin(d,l,3.84);
	}
	if (d>16.0) { discard; }
	float halo = energy*0.56*exp2(-max(d,0.0)*0.235)*(1.0-smoothstep(9.0,16.0,d));
	vec3 shine = vec3(1.0,0.24,0.012);
	if (d>8.5) { return vec4(shine,halo); }
	float motion = mix(min(age*2.44,4.35), min(surge.x,surge.y+0.67)*2.59, poured);
	vec2 q = vec2(p.x, y) * 0.0068;
	float along = tanh(dx*0.078);
	vec2 direction = mix(vec2(along,0.08),vec2(0.03,1.0),smoothstep(0.0,16.0,y));
	vec2 advection = direction * (0.057*motion);
	vec2 slow = q - advection*0.36;
	vec3 rock = fractures(slow, slow*vec2(1.76,2.12));
	float current = texture(basalt,q*vec2(2.31,1.57)-advection*1.73+rock.y*0.063).r;
	d += (rock.y-0.49)*1.51+(rock.z-0.47)*0.81;
	float core = 1.0-exp2(-max(0.0,-d)*0.42);
	float lip = 1.0-smoothstep(0.0,2.68,-d);
	float release = smoothstep(-0.63,0.02,forge);
	float crack = 1.0-smoothstep(0.0,0.088+0.12*energy+0.07*release,rock.x);
	float raft = smoothstep(0.29,0.63,rock.y+0.13*(current-0.4)) * smoothstep(0.069,0.25,rock.x);
	float t = energy*(0.34+0.57*core+0.63*(current-0.48)+0.12*exp2(-age*3.6));
	t -= raft*(0.52+0.18*poured) + (1.0-energy)*(0.054+0.24*rock.y);
	float fracture = 0.38*(1.0-smoothstep(2.6,9.1,age)) + 0.63*energy;
	fracture += 0.09*smoothstep(0.34,2.1,old)*(1.0-energy)*(1.0-smoothstep(3.0,8.0,age));
	fracture += 0.56*hood((forge+0.25)*3.3);
	t = max(t,crack*fracture);
	vec3 slag = vec3(0.033,0.027,0.036) + rock.z*vec3(0.21,0.20,0.25);
	slag *= 0.58+0.41*smoothstep(0.02,0.34,rock.x);
	vec3 rgb = mix(slag,blackbody(t),smoothstep(0.004,0.21,t));
	float gloss = smoothstep(0.37,0.68,rock.z+0.15*(rock.y-0.43));
	rgb += vec3(0.19,0.15,0.13)*gloss*(1.0-energy);
	float bevel = clamp(dot(vec2(dFdx(d),dFdy(d)),vec2(-0.89,-1.62)),0.0,1.0);
	rgb += mix(vec3(0.26,0.22,0.20),vec3(1.0,0.74,0.35),energy) * bevel * lip * (0.62+0.25*energy);
	rgb += vec3(0.26,0.071,0.024)*smoothstep(1.0,2.0,old)*crack*energy;
	float burn = 1.0-smoothstep(14.5,18.3,age+(rock.y-0.47)*1.72);
	float chip = 1.0-smoothstep(-0.14,0.28,forge+0.48*(rock.y-0.46)+release*(0.14*crack-0.033));
	float shell = (1.0-smoothstep(-0.55,0.61,d))*burn*chip;
	float soot = (1.0-smoothstep(0.0,8.44,d))*0.73*burn*chip;
	soot *= smoothstep(-1.0,5.0,y)*smoothstep(0.1,1.85,age);
	float opacity = halo+soot*(1.0-halo);
	vec3 outside = mix(vec3(0.024,0.014,0.012),shine,halo/max(0.0001,opacity));
	float ink = 1.0-0.30*smoothstep(9.0,30.0,y);
	return vec4(mix(outside,rgb,shell)*ink,max(shell,opacity));
}

void fragment() {
	COLOR = deposit(point,COLOR.r>0.5);
}
