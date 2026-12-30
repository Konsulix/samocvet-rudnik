shader_type canvas_item;
render_mode unshaded;

// The two torch positions and relief follow CardDen. Project the pigment
// straight into limestone instead of allocating a paintings viewport.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D pigment : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D bear : repeat_disable, filter_linear_mipmap;
uniform vec2 size = vec2(330.,196.);
uniform float ledge = 62.;
uniform vec4 phase;
uniform vec4 cast;
uniform vec2 drop;
uniform vec4 walk[4];
uniform vec4 figures[4];
uniform vec4 prints[4];
uniform vec4 signs[4];
varying vec2 point;

void vertex() { point = VERTEX; }

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.0919,.1137));
	v += dot(v,v.zyx+31.71);
	return fract((v.x+v.z)*v.y);
}

vec4 daub(vec2 tile, vec2 f) {
	// Three-pixel transparent gutter round each image.
	const vec2 inset = vec2(3.0/244.,3.0/204.);
	return texture(pigment,(tile+mix(inset,vec2(1.)-inset,f))*.125);
}

float shade_frame(vec2 q,float slot,float soft) {
	vec2 tile = vec2(mod(slot,4.),floor(slot*.25));
	return textureLod(bear,(tile+q)*.25,soft).r;
}

float silhouette(vec2 p, vec3 n, out float pool) {
	// Interpolate the actual profile of the raised foreleg, head and jaws.
	// Keep the nearest torch's pool clear of dark pigment under the snout.
	pool = 0.;
	float dark = cast.x;
	if (dark<.001) return 0.;
	float extent = (ledge*2.35+26.)*(.91+.09*dark+.095*cast.z);
	vec2 at = vec2(size.x*(.5-(.093+.022*sin(phase.x*2.19))*cast.y),
		ledge*(1.46-1.42*dark)-.048*extent-4.*cast.z+4.*cast.w);
	vec2 q = p-at+n.xy*.84;
	q.x += (phase.y-phase.z)*5.;
	q.x *= cast.y;
	q.x -= (.16*cast.w-.09*cast.z)*(extent-q.y);
	q.y += q.x*(.081+.037*cast.z-.072*cast.w);
	q = q/vec2(extent*1.16,extent)+vec2(.5,0.);
	vec2 r = (q-vec2(.591,.264))*vec2(1.,.876);
	pool = dark*(1.-smoothstep(.059,.234,dot(r,r)));
	q.y = min(.979,q.y);
	if (q.x<=.009 || q.x>=.991 || q.y<=.01) return 0.;
	float frame = 15.*smoothstep(.08,.98,dark);
	float lo = floor(frame);
	float soft = 1.11+1.21*q.y+.29*sin(phase.x*5.);
	float a = shade_frame(q,lo,soft);
	float b = shade_frame(q,min(15.,lo+1.),soft);
	return dark*mix(a,b,fract(frame));
}

void fragment() {
	vec2 p = point;
	vec2 rock_uv = p/192.+vec2(.36,.07);
	vec3 base = texture(stone,rock_uv).rgb;
	vec3 nt = texture(relief,rock_uv).rgb*2.-1.;
	float lum = dot(base,vec3(.32,.54,.14));
	vec3 n = normalize(vec3(nt.xy*1.02,1.0));
	float variation = texture(stone,rock_uv*.573+vec2(.3,.57)).g;
	float wet = smoothstep(.44,.67,variation+.14*nt.y);
	vec3 rock = mix(vec3(.318,.266,.232),vec3(.672,.589,.476),smoothstep(.15,.698,lum));
	float pool;
	float cast_k = silhouette(p,n,pool);
	float grit = hash(floor(p*1.45));
	float worn = clamp(.794+.43*(lum-.311)+.26*grit,0.,1.0);
	vec3 soot = vec3(.064,.037,.021);
	vec3 red = vec3(.596,.148,.055);
	float soot_k = 0.;
	vec3 ink = soot;
	float mask = 1.;
	if (p.y<size.y-53.) {
		// Pigment runs behind the inscriptions. Keep the stone darker
		// there, but give the animals their full height on both sides.
		float patina = 1.-.24*smoothstep(ledge-6.,ledge+24.,p.y);
		for(int i=0;i<4;i++){
			vec4 box = walk[i];
			if (box.z<1.) continue;
			vec2 local = (p-box.xy)/max(vec2(1.),box.zw)+vec2(.5,1.0);
			if (min(local.x,local.y)<0. || max(local.x,local.y)>1.) continue;
			vec4 f = figures[i];
			local.x = .5+(local.x-.5)*f.z;
			vec4 print = daub(f.yx,local);
			float density = smoothstep(.067,.555,print.a)*f.w*patina;
			float ochre = smoothstep(.19,.698,print.r);
			ink = mix(ink,mix(soot,red,ochre),smoothstep(.0,.32,density));
			soot_k = max(soot_k,density*(.915+.071*phase.w));
		}
	}
	vec3 mark = vec3(0.);
	float print_k = 0.;
	for (int i=0;i<4;i++) {
		vec4 stamp = prints[i];
		float age = phase.x-stamp.w;
		if (stamp.z<1. || age>13.5) continue;
		vec2 q = (p-stamp.xy)/stamp.z;
		if (dot(q,q)>.53) continue;
		vec4 turn = signs[i];
		float human = 1.-step(4.,turn.z);
		float k = smoothstep(0.,.175+.165*human,age)*(1.-smoothstep(8.7,13.4,age));
		mask *= 1.-k*(1.-smoothstep(.32,.606,length(q)));
		q = vec2(dot(q,turn.xy),dot(q,vec2(-turn.y,turn.x)))+.5;
		if (min(q.x,q.y)<0. || max(q.x,q.y)>1.) continue;
		float pa = daub(vec2(turn.z,7.),q).a;
		float power = smoothstep(.027,.43,pa*k*(.95+.75*grit));
		if (power>print_k) {
			mark = mix(vec3(.109,.041,.018),vec3(.846,.185,.054),human);
			print_k = power;
		}
	}
	rock *= mix(vec3(1.),ink,soot_k*worn*mask*(1.-max(.978*smoothstep(.04,.79,cast_k),.89*pool)));
	rock *= mix(vec3(1.),mark,print_k*worn*(1.-.77*cast.x));
	vec3 lit = vec3(.106,.096,.092);
	float shine = 0.;
	for(int i=0;i<2;i++){
		float flame = i==0 ? phase.y : phase.z;
		float side = float(i);
		vec3 light = vec3(mix(-19.,size.x+19.,side),-26.+phase.y*11.,53.)-vec3(p,0.);
		float fall = flame*exp(-dot(light.xy,light.xy)*.0000161);
		vec3 l = normalize(light);
		float direct = max(0.,dot(n,l));
		lit += mix(vec3(1.,.693,.391),vec3(1.,.776,.529),side)*fall*(.376+.983*direct);
		vec3 hv = normalize(l+vec3(0.,0.,1.));
		shine += pow(max(0.,dot(n,hv)),47.)*fall*wet;
	}
	// A grazing wash makes the animals legible. A broad band of lower
	// values directly behind the stats leaves the price and words clear.
	float lane = 1.-smoothstep(ledge-13.,ledge+11.,p.y);
	float wash = exp(-abs(p.y-.52*ledge)*.016);
	float fire = .5*(phase.y+phase.z);
	lit += vec3(1.,.718,.447)*wash*(.46*fire+.26*cast.x+.258*pool);
	vec3 color = rock*lit*(.79+.31*lane)+vec3(1.,.715,.435)*shine*.44;
	color *= .84+.16*smoothstep(0.,46.,min(p.x,size.x-p.x)+22.*(variation-.4));
	color *= 1.-.33*smoothstep(ledge+28.,size.y,p.y);
	// (30.12) The words stand right under the brass, as on every card: the
	// rock sinks away from the two torches, in long uneven falls. No edge of
	// this may run along the panel: a straight one reads as a dark box.
	vec2 corner = vec2(min(p.x,size.x-p.x),p.y*1.25);
	float near = exp(-dot(corner,corner)*.00030);
	float fall_y = smoothstep(-16.,50.,p.y+34.*(variation-.42)+9.*nt.y);
	color *= 1.-.52*fall_y*(1.-.80*near);
	if (drop.y>0. && drop.y<3.05 && abs(p.x-drop.x)<12. && p.y<ledge+5.) {
		float y = 2.+44.*smoothstep(0.,2.71,drop.y);
		float dx = p.x-drop.x+1.48*nt.y+1.85*sin(p.y*.171);
		float streak = 1.-smoothstep(.5,2.06,abs(dx));
		float bead = 1.-smoothstep(1.2,3.8,length(vec2(dx,(p.y-y)*.77)));
		float fade = 1.-smoothstep(1.61,3.03,drop.y);
		color *= 1.-.39*fade*streak*(1.-smoothstep(y,y+2.,p.y));
		color += vec3(.75,.746,.651)*max(0.,.46+.47*nt.y)*bead*fade;
	}
	color *= 1.-.856*cast_k;
	COLOR = vec4(color,1.);
}
