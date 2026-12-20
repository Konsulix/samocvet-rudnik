// The crystal's pinacoid is local XY. Intersect each separate inclusion
// with the segment *inside* the solid and absorb light on its way out.
uniform sampler2D silk_map : repeat_disable, filter_linear_mipmap;
uniform int core;
uniform int growth_type;

float internal_plane(vec3 p,vec3 d,vec3 plane,float offset) {
    float speed = dot(plane,d);
    return (offset-dot(plane,p))/(speed<0.0 ? min(speed,-0.0001) : max(speed,0.0001));
}

float inside_ray(float t,float span) {
    return smoothstep(0.0,0.055,min(t,span-t));
}

// Fraction of a finite ray above a growth plane. Integrate a narrow
// transition even for a ray almost parallel to the layers.
float above_layer(float a,float b,float height) {
    float low = min(a,b)-0.026;
    float high = max(a,b)+0.026;
    return clamp((high-height)/(high-low),0.0,1.0);
}

// A buried growth band. Its height and grain belong to the crystal,
// even when the ray runs parallel to it. Most flakes grew near the old
// prism rim, with a much sparser cloud across the same level inside.
vec3 snow_line(vec3 p,vec3 q,vec3 sigma,float span,int id,vec3 body) {
    float salt = sizes[id].w;
    vec3 n = vec3(0.23-0.42*tone,1.0,0.0);
    float level = -0.21+0.14*(salt-0.5);
    float a = dot(p,n)-level;
    float b = dot(q,n)-level;
    if (min(a,b)>0.21 || max(a,b)<-0.13) return body;

    // Integrate each short chord analytically in height. Composite in
    // depth order so a distant part cannot displace the near ridge.
    float step_h = (b-a)*0.1;
    float step_len = span*0.1;
    vec3 light = vec3(0.0);
    float clear = 1.0;
    for (int i=0; i<10; ++i) {
        float t = (float(i)+0.5)*0.1;
        vec3 u = mix(p,q,t);
        vec2 xz = abs(u.xz);
        float rim = max(max(xz.x,xz.y),(xz.x+xz.y)/habit[id].z);
        float shell = smoothstep(0.51,0.83,rim)*(1.0-smoothstep(0.91,1.0,rim));
        vec2 frost = textureLod(lattice,u.xz*vec2(0.81,0.53)+salt,1.5).ba;
        float h = a+float(i)*step_h-0.052*(frost.x-0.5);
        float band = above_layer(h,h+step_h,-0.067)-above_layer(h,h+step_h,0.067);
        float fine = above_layer(h,h+step_h,0.119)-above_layer(h,h+step_h,0.151);
        float density = (0.13+shell)*(0.45+frost.x+2.7*frost.y);
        float alpha = 1.0-exp2(-step_len*density*(7.8*band+6.2*fine));
        vec3 white = vec3(0.80,0.92,0.96)*(0.43+0.91*frost.x+0.56*frost.y);
        light += clear*alpha*white*exp2(-sigma*span*t*0.90);
        clear *= 1.0-alpha;
    }
    return light+body*clear;
}

vec3 chatoyancy(vec3 p,vec3 d,vec3 eye,float span,vec3 sigma,float salt,vec3 body) {
    // The aligned tubes run across x. The narrow, bright return sweeps
    // perpendicular to them. Different depths catch it at different x.
    float a = internal_plane(p,d,vec3(-0.094,0.062,1.0),0.32);
    float b = internal_plane(p,d,vec3(-0.131,0.079,1.0),-0.18);
    vec3 u = p+d*clamp(a,0.0,span);
    vec3 v = p+d*clamp(b,0.0,span);
    float h = texture(silk_map,0.5+u.xy*0.47).b;
    float j = texture(silk_map,0.5+v.xy*vec2(-0.43,0.49)).b;
    float shift = -0.84*eye.x+0.33*(salt-0.5);
    float x = u.x+shift+0.144*u.y+0.067*u.y*u.y;
    float y = v.x+shift*1.14+0.107*v.y;
    float ray_u = exp2(-x*x*173.0)+0.34*exp2(-x*x*22.0);
    float ray_v = exp2(-y*y*85.0)+0.27*exp2(-y*y*9.0);
    float top = inside_ray(a,span)*(0.47+0.59*h)*ray_u;
    float lower = inside_ray(b,span)*(0.43+0.58*j)*ray_v;
    float narrow = 0.48+0.52*smoothstep(0.0,0.37,abs(d.z));
    vec3 mist = exp2(-sigma*0.79)*0.035;
    vec3 fibre = mix(vec3(0.98,0.84,0.48),vec3(1.0,0.82,0.58),lamp);
    vec3 band = top*exp2(-sigma*max(0.0,a)*0.31)+0.49*lower*exp2(-sigma*max(0.0,b)*0.46);
    return body*(1.0-0.13*lower)+narrow*(fibre*band*0.77+mist*(h*inside_ray(a,span)+j*inside_ray(b,span)));
}

vec3 phantom(vec3 p,vec3 d,vec4 h,float span,vec3 sigma,float cloud,vec3 body) {
    // A previous, iron-rich growth phase. The trace returns two distances,
    // so the light at its margin still travels through both generations.
    vec3 offset = vec3(-0.045,0.088,0.13);
    vec3 scale = vec3(0.53+0.11*tone,0.64,0.62);
    vec3 q = (p-offset)/scale;
    vec4 shape = mix(h,vec4(1.34,1.42,1.48,1.96),0.57);
    float a = max(0.0,-limit(q,-d/scale,shape));
    float b = min(span,limit(q,d/scale,shape));
    float width = max(0.0,b-a);
    vec3 q0 = q+clamp(a,0.0,span)*d/scale;
    vec3 q1 = q+clamp(b,0.0,span)*d/scale;
    vec2 iron = texture(lattice,0.43*(q0.xy+vec2(0.26,0.65)*q1.z)).ba;
    vec3 back = abs(q1);
    float face = smoothstep(0.90,0.994,back.z)+0.34*smoothstep(0.91,0.99,back.y);
    float key = clamp(0.30+0.36*q1.y-0.23*q1.x+0.34*face,0.07,1.12);
    float glow = (0.25+0.41*cloud+0.69*iron.x+0.71*iron.y)*(0.28+0.87*key);
    vec3 amber = mix(vec3(1.0,0.40,0.032),vec3(1.0,0.324,0.039),lamp);
    amber *= mix(vec3(0.82,0.34,0.21),vec3(1.33,1.36,1.69),key);
    vec3 inner = exp2(-sigma*a*0.51)*amber*glow;
    // Chord length alone draws a hard outline when viewed parallel to a
    // side. Also fade by the distance to the nearest old face at mid-chord.
    vec3 mid = abs((q0+q1)*0.5);
    float edge = min(low3(1.0-mid),0.707*low3(shape.xyz-mid-mid.yzx));
    edge = min(edge,0.577*(shape.w-dot(mid,vec3(1.0))));
    float margin = 0.39+0.21*(cloud-0.5)+0.13*(iron.x-0.5);
    float density = smoothstep(0.0,margin,edge);
    float mask = 1.0-exp2(-width*density*(2.45+1.6*iron.x));
    vec3 light = inner*(0.69+0.63*iron.y)+body*exp2(-vec3(0.61,1.88,2.71)*width);
    return mix(body,light,mask);
}

vec3 gold_fern(vec3 p,vec3 d,float span,vec3 sigma,float cloud,vec3 body) {
    float a = internal_plane(p,d,vec3(-0.22,0.17,1.0),0.24);
    float b = internal_plane(p,d,vec3(0.17,0.095,1.0),0.04);
    vec3 u = p+d*clamp(a,0.0,span);
    vec3 v = p+d*clamp(b,0.0,span);
    float bend = (tone-0.5)*0.68;
    mat2 turn = mat2(vec2(cos(bend),sin(bend)),vec2(-sin(bend),cos(bend)));
    vec2 k = vec2(tone<0.37 ? -0.51 : 0.51,-0.54);
    u.xy = turn*u.xy;
    v.xy = turn*v.xy;
    vec2 leaf = vec2(texture(silk_map,vec2(0.50,0.58)+k*u.xy,-0.48).r,
                     texture(silk_map,vec2(0.50,0.58)+k*v.xy,-0.48).g);
    vec2 branch = smoothstep(vec2(0.065),vec2(0.69),leaf);
    float front = branch.x*inside_ray(a,span);
    float back = branch.y*inside_ray(b,span);
    vec2 dust = texture(lattice,u.xy*0.83+0.27*u.z).ba;
    float foil = smoothstep(0.49,0.92,dust.x+0.47*dust.y-0.11*v.y);
    float shine = 0.28+cloud*0.79+0.33*abs(d.x)+0.68*foil;
    vec3 metal = mix(vec3(1.08,0.46,0.092),vec3(1.0,0.80,0.37),foil)*shine;
    vec3 near = metal*exp2(-sigma*max(0.0,a)*0.45);
    vec3 far = metal*exp2(-sigma*max(0.0,b)*0.56);
    body = mix(body,far,back*0.86);
    return mix(body,near,front);
}

uniform vec4 copper_roots[20];  // position, radius
uniform vec4 copper_chords[20]; // end minus root, break position
uniform vec4 copper_arcs[20];   // lateral bend, kink position or zero

// Offset from the chord and derivative along it.
vec2 hair_bend(float t,float kink) {
    if (kink==0.0) return vec2(4.0*t*(1.0-t),4.0-8.0*t);
    if (t<kink) return vec2(t,1.0)/kink;
    return vec2(1.0-t,-1.0)/(1.0-kink);
}

// Work in units of the long half-axis, with a unit refracted direction.
vec3 copper_rain(vec3 p,vec3 ray,float span,vec3 sigma,float pixel,vec3 key,vec3 body) {
    vec3 light = vec3(0.0);
    float clear = 1.0;
    float nearest = span;
    for (int i=0; i<20; ++i) {
        vec4 root = copper_roots[i];
        vec4 chord = copper_chords[i];
        vec4 arc = copper_arcs[i];
        // Reject distant chords in the plane normal to the internal ray.
        vec3 delta = root.xyz-p;
        vec3 projected = delta-ray*dot(ray,delta);
        vec3 line = chord.xyz-ray*dot(ray,chord.xyz);
        float t = clamp(-dot(projected,line)/max(0.000001,dot(line,line)),0.0,1.0);
        vec3 miss = projected+t*line;
        float width = pixel+root.w;
        if (dot(miss,miss)>2.0*(width*width+dot(arc.xyz,arc.xyz))) continue;

        // Correct the closest point using the projected tangent of the bow.
        vec3 bow = arc.xyz-ray*dot(ray,arc.xyz);
        vec2 curve = hair_bend(t,arc.w);
        vec3 tangent = line+curve.y*bow;
        t = clamp(t-dot(miss+curve.x*bow,tangent)/max(0.000001,dot(tangent,tangent)),0.0,1.0);
        curve = hair_bend(t,arc.w);
        vec3 hit = delta+chord.xyz*t+arc.xyz*curve.x;
        float depth = dot(hit,ray);
        if (depth<=0.0 || depth>=span) continue;
        float dist = length(hit-depth*ray);
        float radius = root.w*(1.0-0.78*smoothstep(0.48,1.0,t));
        if (dist>=radius+pixel) continue;
        float cover = 1.0-smoothstep(max(0.0,radius-pixel),radius+pixel,dist);
        cover *= min(1.0,1.62*radius/pixel)*smoothstep(0.022,0.044,abs(t-chord.w));
        cover *= inside_ray(depth,span)*exp2(-depth*0.68);

        vec3 axis = normalize(chord.xyz+curve.y*arc.xyz);
        float glint_phase = 4.71*float(i)+1.4*dot(ray,axis);
        float shine = 0.5+0.5*cos(9.2*t+glint_phase+1.6*sin(4.2*t+glint_phase));
        float flash = shine*(1.0-abs(dot(axis,key)));
        vec3 metal = mix(vec3(0.32,0.061,0.014),vec3(1.26,0.43,0.12),shine);
        metal += vec3(2.2,1.67,0.87)*flash*flash;
        metal *= exp2(-sigma*depth*0.43);
        if (depth<nearest) {
            light = mix(light,metal,cover);
            if (cover>0.04) nearest = depth;
        } else {
            light += clear*metal*cover;
        }
        clear *= 1.0-cover;
    }
    return light+clear*body;
}

// A wedge of air between two partly healed sheets. Optical thickness
// varies along the fracture and with the angle inside the stone.
vec3 iris_veil(vec3 p,vec3 d,float span,vec3 sigma,vec3 body) {
    vec3 plane = vec3(0.38,-0.24,1.0);
    float t = internal_plane(p,d,plane,0.19);
    vec3 q = p+clamp(t,0.0,span)*d;
    vec4 flakes = texture(lattice,q.xy*vec2(0.54,0.77)+tone);
    float front = q.y-0.42*q.x-0.23*q.x*q.x+0.19*(flakes.b-0.5);
    float width = 0.47+0.19*flakes.b-0.18*q.x;
    float angle = abs(dot(normalize(d),normalize(plane)));
    float gap = (1.65+0.94*front+0.13*flakes.b)*(0.67+0.33*angle);
    vec3 wave = 0.5+0.5*cos(gap*vec3(12.1,14.7,17.4));
    float edge = 1.0-smoothstep(0.0,0.043,abs(front-width*0.68));
    float cover = inside_ray(t,span)*(1.0-smoothstep(0.29,1.0,abs(front)/width));
    float patches = smoothstep(0.11,0.74,flakes.b+0.71*flakes.a+0.15*flakes.g);
    vec3 plate = vec3(0.047)+0.49*wave*wave+vec3(0.33*flakes.a+0.21*edge);
    vec3 sheen = plate*exp2(-sigma*max(t,0.0)*0.54);
    return mix(body,sheen,cover*(0.34+0.54*patches));
}

// A chain of negative crystals. The near and far facets of each tiny
// cavity return different light through the surrounding chrysoberyl.
vec3 silver_wells(vec3 p,vec3 d,float span,vec3 sigma,vec3 body) {
    vec4 shape = vec4(1.54,1.75,1.66,2.19);
    // Partly filled with mother liquor. A ragged film breaks up the
    // mirrors and leaves windows through to the colour behind each one.
    float t = internal_plane(p,d,vec3(0.14,0.07,1.0),0.23);
    vec3 sheet = p+d*clamp(t,0.0,span);
    vec4 film = texture(lattice,sheet.xy*1.17+tone);
    float wet = smoothstep(0.12,0.87,film.b+0.41*film.a);
    float fleck = abs(film.r-film.g);
    for (int j=0; j<5; ++j) {
        float i = float(j)-2.0;
        float r = j==2 ? 0.278 : (abs(i)<1.5 ? 0.139 : 0.074);
        float side = tone<0.5 ? -1.0 : 1.0;
        vec3 centre = vec3(side*(0.25*i+0.11*sin(4.0*i)),0.12+0.298*i,0.22+0.23*sin(2.0*i));
        vec3 scale = vec3(1.34-0.21*i,0.67+0.11*i,0.57)*r*(0.93+0.14*film.b);
        vec3 q = (p-centre)/scale;
        vec3 ray = d/scale;
        float a = max(0.0,-limit(q,-ray,shape));
        float b = min(span,limit(q,ray,shape));
        if (b<=a) continue;
        vec3 u = q+a*ray;
        vec3 v = q+b*ray;
        float table = smoothstep(0.87,1.0,abs(u.z));
        float flash = smoothstep(0.27,0.88,u.y-0.54*u.x+0.36*(film.g-0.5));
        float path = (b-a)*length(ray);
        float lip = 1.0-smoothstep(0.04,0.62,path);
        float key = mix(0.038+0.67*flash,0.016+0.32*pow(abs(v.y),5.0),table);
        float chips = (0.32+0.83*wet+0.69*fleck)*(key+0.41*lip)+0.23*film.a;
        vec3 return_light = vec3(0.84,0.95,1.0)*chips*exp2(-sigma*a*0.79);
        float coverage = smoothstep(0.0,0.19,path)*(0.48+0.42*wet);
        body = mix(body,return_light+body*(0.29+0.52*table),coverage);
    }
    return body;
}
