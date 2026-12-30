shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// An opaque, depth-tested surface. The two floats in UV2 articulate the
// mandible and lift the flews independently. All light is local to the den.
uniform vec4 animal; // fire on fur, gape, snarl, eyeshine
uniform vec4 lamps; // left, right, eyes open, gaze
uniform vec3 live; // seconds, sniff, wind in the coat
varying vec3 rest;
varying flat int tissue;

float sat(float a) { return clamp(a,0.0,1.0); }

void vertex() {
	rest = VERTEX;
	tissue = int(round(COLOR.a*15.0));
	float z = VERTEX.z;
	float x = VERTEX.x;
	float snarl = UV2.y*animal.z;
	float q = UV2.x*animal.y*0.594;
	float arch = smoothstep(0.64,1.53,z);
	vec2 hinge = vec2(-0.247,0.042);
	VERTEX.y += snarl*(0.168+0.068*arch+0.036*sin(11.0*x+2.0*z));
	VERTEX.z -= snarl*(0.084-0.040*arch);
	VERTEX.x *= 1.0+snarl*0.067;
	mat2 joint = mat2(vec2(cos(q),sin(q)),vec2(-sin(q),cos(q)));
	VERTEX.yz = hinge + joint*(VERTEX.yz-hinge);
	NORMAL.yz = joint*NORMAL.yz;
	// Gather the bridge and flare the nostrils with the inbreath.
	float curl = smoothstep(1.09,1.77,z) * smoothstep(-0.28,0.0,rest.y);
	VERTEX.y += (0.031*live.y+0.031*animal.z)*curl;
	VERTEX.x += (0.036*live.y+0.04*animal.z)*x*curl;
	if (tissue == 9) {
		float toss = live.z*sin(live.x*5.3+rest.y*6.4+rest.x*4.8);
		VERTEX.xz += vec2(0.011*toss,-0.019*live.z)*UV.y*UV.y*(1.0-smoothstep(0.1,1.1,z));
	}
	if (z<0.24 && rest.y>0.63) {
		float pin = smoothstep(0.63,1.13,rest.y)*smoothstep(0.42,0.79,abs(x))*smoothstep(-0.7,-0.28,z);
		VERTEX.yz -= pin*animal.z*vec2(0.069,0.16);
	}
}

float grain(vec3 p) {
	vec3 v = fract(p*vec3(0.2031,0.2173,0.1879));
	v += dot(v,v.zyx+31.7);
	return fract((v.x+v.z)*v.y);
}

void fragment() {
	vec3 n = NORMAL * inversesqrt(max(dot(NORMAL,NORMAL),0.00001));
	float front = dot(n,VIEW);
	if (front < 0.0) n = -n;
	float rim = 1.0-sat(abs(front));
	float grazing = rim*rim;
	vec3 fire = vec3(1.0,0.378,0.104);
	vec3 sky = vec3(0.39,0.56,0.78);
	vec3 amber = vec3(1.0,0.465,0.148);
	float near_side = sat(dot(n,vec3(-0.91,0.36,-0.18)));
	float far_side = sat(dot(n,vec3(0.83,0.44,-0.33)));
	float flame = lamps.x*near_side*near_side;
	float bounce = lamps.y*far_side*far_side;
	float high = smoothstep(-0.46,0.69,rest.y);
	float falloff = smoothstep(-1.09,0.38,rest.z);
	vec3 albedo = COLOR.rgb*COLOR.rgb;
	vec3 out_c = vec3(0.0);
	float strength = animal.x;
	if (tissue==0 || tissue==9 || tissue==10) {
		// Broken bands of grazing light on the guard hairs. The roots
		// remain dark even when a whole lock catches the edge of a torch.
		float sheen = 0.37;
		if (tissue==9) {
			float threads = 0.5+0.5*sin(26.0*UV.x+2.21*UV.y+3.0*sin(11.0*UV.x));
			sheen = (0.21+1.49*UV.y)*(0.46+0.79*threads);
		} else if (tissue==10) {
			sheen = 1.71;
		} else {
			sheen += 0.41*grain(floor(rest*vec3(260.0,297.0,147.0)));
		}
		float bridge = smoothstep(0.54,1.56,rest.z);
		float bar = (0.031+0.239*high+0.147*bridge)*falloff;
		vec3 light = flame*fire+0.44*bounce*sky;
		float mantle = (0.27+0.73*high)*smoothstep(-1.49,-0.12,rest.z);
		out_c = light*(0.072+albedo)*sheen*(bar+1.47*grazing*mantle);
		out_c += albedo*falloff*(0.013+0.014*high+0.033*bridge)*vec3(1.0,0.59,0.34);
		out_c += fire*lamps.x*sheen*albedo*0.096*bridge*sat(dot(n,vec3(-0.78,-0.55,0.284)));
	} else if (tissue>=5 && tissue<=7) {
		// Iris, pupil and a pinprick reflected from the fire. The eyelid
		// wipes the reflection out in a blink, never a pair of white lamps.
		vec2 e = vec2(UV.x*sign(rest.x),UV.y);
		float lid = 1.0-smoothstep(0.021*lamps.z,0.041*lamps.z+0.001,abs(e.y+0.003));
		e.x += 0.013*sign(rest.x)-lamps.w*0.027;
		float r = length(e);
		float iris = (1.-smoothstep(.024,.037,r))*(.04+.96*smoothstep(.013,.021,r));
		float crescent = sat(.62-12.14*e.y+4.41*e.x);
		float pigment = .67+.24*grain(floor(rest*343.))+.16*lamps.x;
		float shine = 1.-smoothstep(.003,.012,length(e-vec2(-.014,.011)));
		float tear = 1.-smoothstep(.002,.011,length(e-vec2(.024,-.023)));
		float wild = .71+.29*(1.-sat(animal.x));
		out_c = amber*(.493*iris*pigment*crescent+.017)*wild;
		out_c += vec3(3.92,2.36,1.34)*shine+vec3(.39,.214,.127)*tear*animal.x;
		out_c *= lid*lamps.z;
		strength = animal.w;
	} else {
		// Broken nasal leather and wet lower lip. Keep the inside of
		// the mouth dark; the long canines hang clear of the upper lip.
		float nose = tissue==1 ? 1.0 : 0.0;
		float tooth = tissue==4 ? 1.0 : 0.0;
		float tongue = tissue==8 ? 1.0 : 0.0;
		float light = sat(dot(n,vec3(-0.62,0.659,0.417)));
		float spec = sat(dot(n,vec3(-0.544,0.756,0.364)));
		float glint = sat(dot(n,vec3(0.497,0.416,0.759)));
		float pores = grain(floor(rest*vec3(204.,170.,209.)));
		float edge = 0.79*nose+0.37+0.33*tooth;
		float depth = smoothstep(0.62,1.35,rest.z);
		float shine = depth*(0.39+0.91*pores)*edge;
		vec3 wet = lamps.x*fire*(pow(spec,29.)+0.13*grazing*near_side)
				 + sky*(0.20*pow(glint,43.)+0.081*grazing*far_side);
		float dip = 0.42+0.58*smoothstep(0.29,1.0,animal.z);
		if (tissue==1) {
			shine *= smoothstep(0.18,0.51,UV.y);
			light *= smoothstep(0.19,0.48,UV.y);
		}
		out_c = albedo*(0.021+0.183*light)*depth*vec3(1.0,0.60,0.33);
		out_c += albedo*tooth*depth*dip*(0.113+0.40*flame)*vec3(1.,0.74,0.53);
		out_c += shine*wet*(0.49+0.39*nose);
		out_c += (0.057+tooth*0.031)*albedo*animal.y*depth*vec3(1.,.51,.25);
		out_c *= 1.0-0.22*tongue;
		// Incisors are in shadow until the lip actually lifts.
		if (tissue==4) out_c *= .107+.893*smoothstep(.13,.53,animal.z);
		if (tissue==12) {
			// A wet thread stays dark except where it crosses the flame.
			out_c = (0.117*out_c+wet*depth*pores*.77)*smoothstep(.2,.82,animal.y);
		}
	}
	ALBEDO = vec3(0.0015,0.0018,0.0025) + out_c*strength;
}
