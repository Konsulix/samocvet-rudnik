shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// An opaque, depth-tested surface. The two floats in UV2 articulate the
// mandible and lift the flews independently. All light is local to the den.
uniform vec4 animal; // fire on fur, gape, snarl, eyeshine
uniform vec4 lamps; // left, right, eyes open, yaw
uniform vec3 live; // seconds, sniff, wind in the coat
uniform vec3 neck; // lead in yaw, breath, lead in translation
uniform vec3 ears; // left and right swivel, pin
uniform vec3 approach; // pose weight, penetration of the light, squint
uniform vec3 focus; // common fixation in head space
varying vec3 rest;
varying flat int tissue;

float sat(float a) { return clamp(a,0.0,1.0); }

mat2 swivel(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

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
	mat2 joint = swivel(q);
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
		// Pinnae and their guard hairs share a hinge at each ear root.
		float concha = smoothstep(.60,.864,rest.y)*smoothstep(.41,.69,abs(x));
		concha *= smoothstep(-.76,-.397,z)*(1.-smoothstep(-.06,.228,z));
		vec3 root = vec3(sign(x)*.777,.681,-.174);
		mat2 hear = swivel(sign(x)*concha*(x<0.?ears.x:ears.y));
		mat2 fold = swivel(-.84*concha*ears.z);
		VERTEX.xz = root.xz+hear*(VERTEX.xz-root.xz);
		VERTEX.yz = root.yz+fold*(VERTEX.yz-root.yz);
		NORMAL.xz = hear*NORMAL.xz;
		NORMAL.yz = fold*NORMAL.yz;
		VERTEX.yz -= pin*animal.z*vec2(0.069,0.16);
	}
	if (z<-.16 && approach.x>0.) {
		float spine = 1.-smoothstep(-1.48,-.16,z);
		mat2 joint_n = swivel(-neck.x*spine);
		vec2 pivot = vec2(0.,-.19);
		VERTEX.xz = pivot+joint_n*(VERTEX.xz-pivot);
		NORMAL.xz = joint_n*NORMAL.xz;
		float ruff = smoothstep(-.43,1.06,rest.y)*spine;
		VERTEX.y += neck.y*ruff;
		VERTEX.x += .47*x*neck.y*ruff;
		VERTEX.z += neck.z*spine;
	}
	if (z>.35 && z<.99 && rest.y>.23 && rest.y<.71 && (tissue<5 || tissue>7)) {
		// Skin and fur of the supraorbital ridge roll over the eye.
		vec2 orbit = vec2(abs(x)-.382,z-.687);
		float u = dot(orbit,vec2(.861,-.509));
		float h = rest.y-.319-.18*u;
		float brow = (1.-smoothstep(.045,.208,abs(u)))*(1.-smoothstep(.04,.20,length(orbit)));
		brow *= smoothstep(.0,.041,h)*(1.-smoothstep(.080,.21,h));
		VERTEX.y -= brow*(.018+.016*approach.z+.019*(1.-lamps.z));
		VERTEX.z += brow*(.011+.012*approach.z);
	}
}

float grain(vec3 p) {
	vec3 v = fract(p*vec3(0.2031,0.2173,0.1879));
	v += dot(v,v.zyx+31.7);
	return fract((v.x+v.z)*v.y);
}

// On both corneas the tangent points towards the ear. Project the same
// target onto these two different tangent planes (spelaeus.py, eyes).
vec3 eye(vec2 uv, float side, float ember) {
	vec3 ray = focus-vec3(.382*side,.319,.687);
	ray *= inversesqrt(max(dot(ray,ray),.0001));
	float horizontal = dot(ray,vec3(.861,0.,-.509*side));
	vec2 centre = vec2(.038*horizontal,.036*ray.y);
	centre.y -= .18*side*centre.x+.004;
	vec2 e = vec2(uv.x*side,uv.y);
	vec2 p = e-centre;
	float r = length(p);
	// The brow cuts across the iris. The outer corner is higher; the
	// upper lid covers most of the distance during a heavy blink.
	float u = uv.x/.068;
	float seam = -.013+.003*u;
	float wide = lamps.z*(1.-.53*approach.z);
	float top = mix(seam,.013+.004*u-.016*u*u,wide);
	float low = mix(seam,-.029+.021*u*u,lamps.z*(1.-.22*approach.z));
	float cover = smoothstep(-.003,.003,min(top-e.y,e.y-low))*lamps.z;
	float front = sat(dot(ray,vec3(.509*side,0.,.861)));
	float fire = mix(lamps.x,lamps.y,.5+.42*side);
	float tilt = sat(.88-.46*side*lamps.w);
	// Amber in the lower crescent only. The pupil remains black right
	// up to the shaded lid. The reflection belongs to the wet cornea.
	float iris = 1.-smoothstep(.032,.045,r);
	float pupil = 1.-smoothstep(.021,.027,r);
	float fleck = grain(floor(rest*419.));
	float crescent = sat(.31-24.*p.y+5.*p.x);
	vec3 pigment = vec3(.276,.083,.012)*(.66+.39*fleck);
	vec3 iris_c = vec3(.015,.006,.003)+pigment*iris*crescent;
	iris_c *= (.61+.42*fire)*(.22+.78*tilt)*(1.-.965*pupil);
	vec2 glint = .71*centre+vec2(-.009-.005*lamps.w,.006);
	glint.y = min(glint.y,top-.004);
	float spot = clamp(length(fwidth(e))*.91,.009,.014);
	float spark = (1.-smoothstep(.0016,spot,length(e-glint)))*(.009/spot);
	float tear = 1.-smoothstep(.001,.005,length(e-vec2(.014,-.023)));
	vec3 wet = vec3(2.27,1.69,1.13)*spark*(.39+.61*tilt)*fire;
	wet += vec3(.131,.072,.036)*tear*fire;
	// Retroreflection in the pupil precedes the colour of the iris.
	// It is strongest on the eye facing the torch, not a bright ring.
	float core = 1.-smoothstep(.002,.032,r);
	float glow = (.23+.94*core)*iris*(.23+front*front)*fire;
	vec3 coal = vec3(.96,.305,.038)*glow*(.66+.34*tilt);
	coal += vec3(.56,.307,.129)*core*core*tilt;
	return (mix(iris_c,coal,ember)+wet*(1.-.93*ember))*cover;
}

void fragment() {
	vec3 n = NORMAL * inversesqrt(max(dot(NORMAL,NORMAL),0.00001));
	float front = dot(n,VIEW);
	if (front < 0.0) n = -n;
	float rim = 1.0-sat(abs(front));
	float grazing = rim*rim;
	vec3 fire = vec3(1.0,0.378,0.104);
	vec3 sky = vec3(0.39,0.56,0.78);
	float near_side = sat(dot(n,vec3(-0.91,0.36,-0.18)));
	float far_side = sat(dot(n,vec3(0.83,0.44,-0.33)));
	float flame = lamps.x*near_side*near_side;
	float bounce = lamps.y*far_side*far_side;
	float high = smoothstep(-0.46,0.69,rest.y);
	float falloff = smoothstep(-1.09,0.38,rest.z);
	vec3 albedo = COLOR.rgb*COLOR.rgb;
	vec3 out_c = vec3(0.0);
	float fibre = 0.;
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
		fibre = sheen;
		float bridge = smoothstep(0.54,1.56,rest.z);
		float bar = (0.031+0.239*high+0.147*bridge)*falloff;
		vec3 light = flame*fire+0.44*bounce*sky;
		float mantle = (0.27+0.73*high)*smoothstep(-1.49,-0.12,rest.z);
		out_c = light*(0.072+albedo)*sheen*(bar+1.47*grazing*mantle);
		out_c += albedo*falloff*(0.013+0.014*high+0.033*bridge)*vec3(1.0,0.59,0.34);
		out_c += fire*lamps.x*sheen*albedo*0.096*bridge*sat(dot(n,vec3(-0.78,-0.55,0.284)));
	} else if (tissue>=5 && tissue<=7) {
		float light_k = mix(animal.x,approach.y,approach.x);
		out_c = eye(UV,sign(rest.x),1.-smoothstep(.16,.657,light_k));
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
	if (approach.x>0. && (tissue<5 || tissue>7)) {
		// The first pool of light only grazes the bridge, the wet nose
		// and the jutting brows. Cheeks and mane cross its edge later.
		float reach = approach.y;
		vec3 q = (vec3(abs(rest.x),rest.yz)-vec3(.37,.45,.655))*vec3(3.57,5.86,3.54);
		float brow = 1.-smoothstep(.03,1.21,dot(q,q));
		float leather = smoothstep(1.08,1.63,rest.z)*smoothstep(-.36,.034,rest.y);
		float first = max(brow,leather)*smoothstep(.0,.29,reach);
		float front_k = smoothstep(-.49,1.18,rest.z);
		float crown = smoothstep(.62,.95,rest.y);
		float border = .74-.43*front_k+.067*abs(rest.x)-.27*crown;
		float mantle = smoothstep(border-.19,border+.17,reach);
		float lit = max(first,mantle);
		strength *= mix(1.,lit,approach.x);
		vec3 rake = fire*(.016+.095*near_side)+sky*(.008+.041*far_side);
		out_c += rake*approach.x*brow*fibre*(.27+grazing)*lamps.x;
	}
	ALBEDO = vec3(0.0015,0.0018,0.0025) + out_c*strength;
}
