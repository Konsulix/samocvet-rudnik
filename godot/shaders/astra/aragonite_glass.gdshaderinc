uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform sampler2D map_y : repeat_disable, filter_linear;
uniform sampler2D chips_map : source_color, repeat_enable, filter_linear_mipmap;
uniform mat3 bed_axes;
uniform vec3 bed_dims = vec3(0);
uniform vec3 patina;
uniform float bed_offset;
uniform vec3 dye;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;
uniform bool zoned;
uniform bool phantom;
uniform int n_cores;
uniform vec4 cores[20];
uniform vec4 poles[20];

varying flat vec4 spin;
varying flat mat3 frame;
varying vec3 site;
varying vec3 cut_n;
varying vec4 cell;


#include "res://shaders/astra/common/optics.gdshaderinc"
#define dye zone_dye
#include "res://shaders/astra/common/zoned.gdshaderinc"
#undef dye
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"
#define pearl phantom_pearl
#include "res://shaders/astra/common/phantom.gdshaderinc"
#undef pearl
#include "res://shaders/astra/aragonite_ray.gdshaderinc"
#include "res://shaders/astra/aragonite_horizon.gdshaderinc"

void vertex() {
    spin = CUSTOM1;
    cell = CUSTOM0;
    site = VERTEX;
    cut_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
#ifdef AR_BEND
    // The entire tuft turns about one moving joint. Light and ray
    // queries use its rest frame so contact stays fixed within the tuft.
    int joint = int(round(COLOR.a*255.0));
    vec4 vane = vanes[joint/25];
    vec3 root = welds[joint].xyz;
    float t = welds[joint].w;
    float wave = 0.145*sin(TIME*0.81+phase*6.283-vane.w);
    vec3 bend = cross(bend_axis,vane.xyz);
    float half_turn = (0.32*PI/bend_span)*wave*cos(PI*t);
    vec4 q = vec4(bend*sin(half_turn),cos(half_turn));
    VERTEX = root+vane.xyz*(wave*sin(PI*t))+rotate_by(q,site-root);
    vec4 rest = spin;
    spin = vec4(q.w*spin.xyz+spin.w*q.xyz+cross(q.xyz,spin.xyz),q.w*spin.w-dot(q.xyz,spin.xyz));
#endif
#ifdef AR_MOLT
    // The nacre front overtakes each little tablet at its own latitude.
    // Only the axial dimension changes; refraction uses the current cap,
    // current facet slopes and current length in basal radii.
    pearl_front = 0.411-0.284*sin(TIME*0.62+phase*6.283);
    float reach = exposure(COLOR.a,pearl_front);
    vec3 travel = rotate_by(spin,vec3(0.0,cell.y*UV.x,0.0));
    VERTEX -= travel*(1.0-reach);
    site = VERTEX;
    cell.yw *= reach;
    cut_n.y /= reach;
    UV2.y *= reach;
#endif
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
#ifdef AR_BEND
    spin = rest;
#endif
}

// Long banks give polished faces mobile reflections. They are sampled
// again, dimmer, on passage through the rear facets.
vec3 studio(vec3 r) {
    float ceiling = smoothstep(-0.45,0.87,r.y-0.26*r.x);
    float wall = smoothstep(0.51,0.98,-r.z+0.33*r.x);
    float key = panel(r,vec3(-0.26,0.83,0.49),vec3(0.88,0.0,0.467),vec2(0.38,0.051),0.054);
    float thin = panel(r,vec3(0.515,-0.23,0.824),vec3(0.847,0,-0.53),vec2(0.012,0.41),0.041);
    float low = panel(r,vec3(-0.81,-0.41,0.41),vec3(0.452,0,0.899),vec2(0.105,0.048),0.046);
    return bank_light(r)*0.72 + vec3(0.61,0.79,1.0)*(0.25*ceiling+0.09*wall+thin*6.8)
            + vec3(1,0.91,0.81)*(key*8.6+low*6.4);
}

// The far windows are finite. A ray exiting a neighbouring facet or
// bouncing off the cap sees a different part of each bank of light.
vec3 transmitted(vec3 far_p, vec3 dir, vec3 wall, float bounced, float pixel) {
    vec3 r = normalize(dir+far_p*0.43);
    float falloff = smoothstep(-0.72,0.97,r.y-0.25*r.x);
    float strip = abs(dot(r,vec3(0.895,-0.19,-0.404)));
    float sky = 1.0-smoothstep(0.018,0.071+pixel,strip);
    float ledge = abs(dot(r,vec3(0.16,0.99,-0.27)));
    float white = 1.0-smoothstep(0.026,0.071+pixel,ledge);
    float deep = 0.004+0.116*falloff*falloff;
    float bias = clamp(dot(wall,vec3(-0.58,0.76,0.28)),0.0,1.0);
    vec3 rear = mix(core_tint,pearl,0.21)*(deep+0.088*bias);
    rear += vec3(0.68,0.85,1.0)*sky*(0.16+1.3*falloff);
    rear += vec3(0.98,0.86,0.66)*white*(0.12+0.67*bounced);
    return rear+studio(r)*(0.078+0.119*bounced);
}

vec3 cloud_at(vec3 p, float seed, float lod) {
    vec2 sample_uv = p.xy*vec2(0.31,0.22)+p.z*vec2(-0.14,0.29);
    return textureLod(cloud, sample_uv+vec2(seed,phase),lod).rgb;
}

// Two short precipitation events at different depths in the twin.
// Their projected thickness is the part of this chord inside each sheet.
float section(vec2 heights, float level, float width, out float at) {
    float speed = heights.y-heights.x;
    float inv = (speed<0.0 ? -1.0 : 1.0)/max(abs(speed),0.00001);
    float mid = (level-heights.x)*inv;
    float extent = width*abs(inv);
    vec2 span = clamp(vec2(mid-extent,mid+extent),0.0,1.0);
    at = (span.x+span.y)*0.5;
    return span.y-span.x;
}

// Broken veils of fluid inclusions. Only part of a cleavage plane has
// healed. Its lip catches the far bank through the surrounding carbonate.
vec3 healed(vec3 p, vec3 end_p, float seed, float lod, float h, float fog, vec3 body) {
    vec3 normal = normalize(vec3(0.52-1.42*seed,1.0,1.38*fract(seed*7.9)-0.58));
    float level = h*(0.39+0.46*fract(seed*3.13))*normal.y;
    float t;
    float dt = section(vec2(dot(p,normal),dot(end_p,normal)),level,0.034,t);
    if (dt<=0.0) return body;
    vec3 place = mix(p,end_p,t);
    vec2 uv = place.xz+vec2(phase,seed);
    vec4 mist = textureLod(cloud,uv*vec2(0.64,0.49),lod+0.2);
    vec4 scales = textureLod(cloud,uv*vec2(0.47,1.53)+0.26*mist.r,lod+0.6);
    float edge = mist.r+0.16*scales.g-0.64;
    float shards = smoothstep(-0.076,0.021,edge);
    float rim = exp2(-37.0*abs(edge));
    float depth = distance(p,place);
    float weight = smoothstep(0.0,0.074,distance(p,end_p)*dt)*smoothstep(0.0,0.089,depth);
    vec3 ray = normalize(end_p-p);
    float low = dot(frame*reflect(ray,normal),vec3(-0.52,0.78,0.35));
    float flash = smoothstep(0.39,0.98,low);
    float crust = shards*(0.047+0.14*scales.a+0.24*mist.a)+0.14*rim*scales.g;
    vec3 filter_v = exp2(-(dye*0.33+fog)*depth);
    vec3 pale = pearl*filter_v*(0.21+1.54*flash+0.72*scales.b+0.71*rim);
    return mix(body,pale,clamp(crust*weight*exp2(-1.6*fog),0.0,0.62));
}

vec3 precipitate(vec3 p, vec3 end_p, float seed, float lod, float h, vec3 body) {
    vec3 up = vec3(0.45*(seed-0.39),1.0,0.20-0.42*seed);
    vec2 plane = vec2(dot(p,up), dot(end_p,up))/h;
    float age = 0.62+0.244*(seed-0.42)+0.038*sin(phase*6.28);
    float at;
    float skin;
    float size = section(plane,age,0.145,at);
    if (size<=0.0) return body;
    vec3 haze = cloud_at(mix(p,end_p,at).zxy*1.18,seed,lod);
    float a = section(plane,age+0.045*(haze.b-0.46),0.012+0.067*haze.r,at);
    float b = section(plane,age+0.083+0.031*haze.r,0.006,skin);
    vec3 hazy = cloud_at(mix(p,end_p,at).zxy*1.81,seed,lod);
    vec3 fine = cloud_at(mix(p,end_p,skin).zxy*2.7,seed,lod);
    float clots = smoothstep(0.23,0.76,hazy.r*0.56+hazy.g*0.22+haze.r*0.22);
    float dust = 0.22*size*smoothstep(0.41,0.72,haze.r+0.21*(hazy.g-0.5));
    float chord = distance(p,end_p);
    float density = (a*(0.05+1.4*clots)+b*fine.g*1.06+dust)*chord;
    // The amber zone and its pale echo follow the actual oxide front.
    vec3 uptake = vec3(0);
    float band = mix(plane.x,plane.y,0.5)-age+0.474;
    float milky = growth_zones(band,haze.r,seed,vec3(0.12,0.51,0.87),
            vec3(0.022,0.046,0.083),uptake);
    body = body*exp2(-uptake*chord)+pearl*(0.043*milky*hazy.g);
    vec3 pigment = mix(vec3(0.135,0.026,0.007),vec3(1.07,0.43,0.112),hazy.g*hazy.b);
    vec3 trans = exp2(-vec3(1.27,5.3,8.4)*density);
    return body*trans + pigment*(1.0-trans)*mix(vec3(1),body,0.46);
}

vec4 old_face(vec3 q, float cap, float width, float lod, float seed) {
    float below = max(0.0,cap-q.y);
    vec3 walls = abs(sections(q));
    float side = width-hi(walls);
    float next = sum3(walls)-hi(walls)-lo(walls);
    vec3 grit = cloud_at(q.xzy*1.83,seed,lod+0.36);
    vec3 tint = mix(core_tint,pearl,0.79);
    vec4 coat = phantom_layer(below,below,width-next,grit,tint,0.80);
    float rim = 1.0-smoothstep(0.0,0.086,width-next);
    float line = 1.0-smoothstep(0.008,0.053,abs(below-0.18));
    coat.a *= 0.81+0.18*rim;
    coat.rgb *= 0.36+0.37*rim+0.63*line+0.48*smoothstep(0.0,0.12,side);
    return coat;
}

// An earlier pseudohexagon growing off axis. Clip all six side planes
// and the slant of the old head to the first, unreflected chord.
vec3 ghost(vec3 body, vec3 p, vec3 ray, float reach, float h, float lod, float seed, float haze) {
    vec3 q = p-vec3(0.11,0.0,-0.052);
    vec3 a = sections(q);
    vec3 v = sections(ray);
    float width = 0.47+0.081*seed;
    vec3 tilt = vec3(-0.18,1.0,0.11);
    float cap = h*(0.684+0.084*seed);
    float near_t = max(0.0,-lo(ends(a,-v,width)));
    float far_t = min(reach,lo(ends(a,v,width)));
    float step_v = dot(tilt,ray);
    float cut = (cap-dot(q,tilt))/max(0.00001,abs(step_v));
    if (step_v>0.0) far_t=min(far_t,cut);
    else near_t=max(near_t,-cut);
    if (near_t>=far_t) return body;
    vec3 enter = q+near_t*ray;
    vec3 leave = q+far_t*ray;
    enter.y=dot(enter,tilt);
    leave.y=dot(leave,tilt);
    vec4 front = old_face(enter,cap,width,lod,seed);
    vec4 back = old_face(leave,cap,width,lod,seed);
    vec4 pair = phantom_pair(front,back,far_t-near_t);
    float depth = mix(near_t,far_t,0.36*(1.0-front.a));
    vec3 trans = exp2(-(dye*0.46+0.36*haze)*depth);
    float fade = smoothstep(0.0,0.13,near_t)*smoothstep(0.14,0.48,enter.y/h);
    return mix(body,trans*pair.rgb,pair.a*fade);
}

vec3 interior(vec3 p, vec3 ray, vec3 view, vec3 n, float pixel, vec4 relief, vec4 tint_v, vec4 sizes) {
    float radius = sizes.x;
    float h = cell.w;
    float seed = tint_v.g;
    float fine = 1.0-smoothstep(0.029,0.14,radius);
    float lod = clamp(log2(max(pixel,0.002)*201.0),0.22,5.6);
    vec3 axis = frame[1];
    float light = clamp(0.37+0.66*n.y-0.57*n.x+0.15*n.z,0.035,1.0);
    float comb = dot(axis,normalize(view+vec3(-0.71,0.37,0.60)));
    float gleam = exp2(-34.0*comb*comb);
    // Each fine needle is already a scatterer at card scale. Integrate
    // a short refracted chord and its fibres, with no second interface.
    if (radius<=0.028) {
        float age = clamp(p.y/h,0.0,1.0);
        float chord = min(3.0,1.53*mix(1.0,abs(sizes.z),age)/max(0.29,length(ray.xz)));
        vec3 dust = cloud_at(p+ray*chord*0.41,seed,lod);
        float streak = 0.45*dust.b+0.55*relief.b;
        float band_v = 1.0-smoothstep(0.37,0.91,age+0.17*(dust.r-0.44));
        float strength = (0.10+band_v)*(0.58+0.61*seed)*(1.0-tint_v.b*0.35);
        vec3 glass = exp2(-dye*chord*strength*0.46);
        float back = max(0.0,0.26+0.54*n.y+0.31*n.x);
        vec3 centre = mix(pearl,core_tint,0.32+0.54*band_v);
        float soft = 0.056+0.41*light+0.24*back+0.14*gleam+0.13*dust.g;
        float lustre = (0.06+0.38*gleam)*streak*streak+0.04*dust.r;
        vec3 fine_body = centre*sqrt(glass)*soft+pearl*lustre;
        vec3 rear = frame*reflect(ray,normalize(vec3(p.x,0.02,p.z)));
        float flash = pow(max(0.0,rear.y),6.0);
        vec3 clear = glass*(0.064+0.057*light+flash*1.23+0.47*back*back);
        fine_body = mix(clear,fine_body,0.31+0.65*tint_v.r);
        return fine_body*(0.24+0.76*smoothstep(0.01,0.65,age))*(0.75+0.54*seed);
    }
    vec4 far_wall = boundary(p,ray,h,sizes.z,sizes.w);
    float ground = 100.0;
    vec3 delta = rotate_by(spin,ray)*radius;
    if (bed_dims.y>0.0 && radius>=0.046) ground = crossing(site,delta,far_wall.w);
#ifdef AR_MOLT
    vec3 u = to_pearl*site;
    vec3 dv = to_pearl*delta;
    float a = max(0.00001,dot(dv,dv));
    float b0 = dot(u,dv);
    float disc = b0*b0-a*(dot(u,u)-1.0);
    if (b0<0.0 && disc>0.0) ground=max(0.0001,(-b0-sqrt(disc))/a);
#endif
    bool buried = ground<far_wall.w;
    far_wall.w = min(far_wall.w,ground);
    vec3 back = p+ray*far_wall.w;
    vec3 reflected = reflect(ray,far_wall.xyz);
    float turn = 1.0-smoothstep(0.731,0.829,dot(ray,far_wall.xyz));
    float path = far_wall.w;
    vec3 out_ray = ray;
    vec3 exit_n = far_wall.xyz;
    vec3 exit_p = back;
    if (!buried && turn>0.0 && radius>=0.055) {
        vec4 second = boundary(back-0.004*far_wall.xyz,reflected,h,sizes.z,sizes.w);
        if (bed_dims.y>0.0) {
            float at = crossing(site+delta*far_wall.w,rotate_by(spin,reflected)*radius,second.w);
            buried = at<second.w;
            second.w = min(second.w,at);
        }
        path += second.w*turn;
        out_ray = normalize(mix(ray,reflected,turn));
        exit_n = normalize(mix(exit_n,second.xyz,turn)+out_ray*0.0001);
        exit_p += reflected*second.w*turn;
    }
    vec3 outside = refract(out_ray,-exit_n,IOR);
    // Near the critical angle a spread of microfacet slopes softens
    // the transition, particularly on the narrow re-entrant ridges.
    float incidence = dot(out_ray,exit_n);
    float through = smoothstep(0.788,0.849,incidence);
    if (through==0.0) outside = reflect(out_ray,exit_n);
    vec3 wall = frame*far_wall.xyz;
    float b = clamp(0.5+0.42*wall.y-0.34*wall.x+0.22*(frame*reflected).y,0.0,1.0);
    vec3 incoming_light;
    if (buried) {
#ifdef AR_MOLT
        incoming_light = pearl*(0.21+0.64*max(0.0,wall.y));
#else
        incoming_light = behind_foot(site+rotate_by(spin,exit_p-p)*radius);
#endif
    } else {
        vec3 exit_site = site+rotate_by(spin,exit_p-p)*radius;
        vec3 rear_p = studio_normal(exit_site);
        incoming_light = transmitted(rear_p,frame*outside,wall,turn,pixel);
        if (radius>=0.088 && through>0.0 && tint_v.r<0.93) {
            vec4 subject = beyond(exit_site,rotate_by(spin,outside),int(round(sizes.y)));
            incoming_light = mix(incoming_light,subject.rgb,subject.a*0.97*through);
        }
    }
    // Sample at three fractions of the actual refracted chord. Cloud
    // scatter broadens the coloured heel and leaves clear lateral windows.
    vec3 mid = mix(p,back,0.47);
    vec3 veil = cloud_at(mid,seed,lod);
    vec4 chips = textureLod(cloud,mid.zy*vec2(0.37,0.18)+mid.x*0.16+seed,lod);
    float silk_v = veil.b;
    if (radius>=0.072) {
        vec3 early = cloud_at(mix(p,back,0.22),seed,lod);
        vec3 late = cloud_at(mix(p,back,0.81),seed,lod);
        veil = 0.47*veil+0.29*early+0.24*late;
        silk_v = 0.56*silk_v+0.27*early.b+0.17*late.b;
    }
    float level = clamp(mid.y/h,0.0,1.0);
    if (sizes.w<0.0) level=abs(2.0*level-1.0);
    float cloudy = smoothstep(0.48,0.84,veil.r*0.72+chips.r*0.28);
    float haze = tint_v.r;
    float root = 1.0-smoothstep(0.08,0.52,level);
    float strata = level+0.12*(veil.r-0.5)+0.035*(silk_v-0.5)+0.10*(seed-0.5);
    float band = 1.0-smoothstep(0.43,0.91,strata);
    band = clamp(band+0.27*(seed-0.46)+0.23*(veil.g-0.42),0.0,1.0);
    float tint = (0.19+0.72*band+0.32*root+0.28*cloudy)*(1.02-0.24*tint_v.b);
    float thickness = path*(0.31+0.52*min(radius,0.39))*(1.15-0.34*seed);
    vec3 filter_v = exp2(-dye*tint*thickness);
    float milk = 0.009+0.74*haze*haze+(0.22+0.59*haze)*cloudy+0.046*fine+0.10*root;
    float scatter = 1.0-exp2(-milk*path*1.07);
    vec3 mineral = mix(pearl,core_tint,0.75*band+0.19*root);
    float fibres = smoothstep(0.18,0.81,0.72*silk_v+0.28*relief.b);
    float luminous = 0.098+0.62*light+0.25*b+0.12*gleam+0.18*cloudy;
    vec3 body = mix(filter_v*incoming_light,sqrt(filter_v)*mineral*luminous,scatter);
    body += mineral*(0.08+0.33*gleam)*fibres*(0.035+0.51*milk);
    // The local fibre fan gives a soft travelling streak below the
    // surface. Its centre slides across a chord when the stone turns.
    vec3 half_v = (view+vec3(-0.71,0.37,0.60))*frame;
    vec2 weave = normalize(half_v.zx+vec2(0.001));
    float cross_v = dot(mid.xz,vec2(weave.x,-weave.y))+0.168*(silk_v-0.58);
    float strand = exp2(-12.0*cross_v*cross_v)*smoothstep(0.12,0.47,path);
    body += mix(mineral,pearl,0.49)*sqrt(filter_v)*strand*(0.028+0.19*gleam)*(0.16+0.73*fibres);
    body += sqrt(filter_v)*pearl*chips.a*chips.g*(0.026+0.34*b+0.097*gleam);
    float inside = 1.0-smoothstep(0.013,0.083+pixel,abs(h-back.y));
    body += filter_v*pearl*inside*0.098;
    if (radius>=0.075 && haze<0.72 && far_wall.w>0.15) {
        body = healed(p,back,seed,lod,h,milk,body);
    }
    if (zoned && radius>=0.054) body = precipitate(p,back,seed,lod,h,body);
    if (phantom && abs(sizes.y)<0.1) body = ghost(body,p,ray,far_wall.w,h,lod,seed,milk);
    if (horizon && abs(sizes.y)<0.1) {
        vec4 inv = vec4(-spin.xyz,spin.w);
        vec3 up = rotate_by(inv,normalize(vec3(0,1,0.28)));
        vec3 morning = sunrise(body,p,ray,far_wall.w,h,lod,TIME,up,rotate_by(inv,vec3(0,0,1)),veil);
        float window = 0.13+0.87*smoothstep(0.39,0.96,dot(n,view));
        body = mix(body,morning,window);
    }
    body *= mix(sizes.w<0.0 ? 0.78 : 0.30,1.0,smoothstep(0.00,0.77,level));

    return body;
}

void fragment() {
    if (grow_on>0.5 && grow_h< -999.0) discard;
    vec3 p = cell.xyz;
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    vec3 normal = normalize(cut_n);
    vec3 tangent = normalize(cross(abs(normal.y)<0.88 ? AXIS : vec3(0,0,1),normal));
    vec3 up = cross(normal,tangent);
    vec2 coord = vec2(dot(p,tangent),dot(p,up))*vec2(0.46,0.19)+vec2(COLOR.g,phase);
    vec4 grain = texture(striae,coord);
    vec2 ripple = texture(striae,coord*0.37+0.28).rg;
    float rough = clamp(0.067+0.22*wear+0.38*COLOR.r+0.51*(0.54-grain.a),0.03,1.0);
    vec2 groove = (grain.rg-0.5)*vec2(0.19,0.26);
    vec2 bow = sin(coord*2.35)*0.019;
    bow.x += dot(p,tangent)*(0.066+0.036*COLOR.r);
    vec2 slope = bow+groove+(ripple-0.5)*vec2(0.068,0.094);
    vec3 local = normalize(normal+rough*(tangent*slope.x+up*slope.y));
    vec3 n = frame*local;
    vec3 v = normalize(VIEW);
    vec3 d = refract(-v*frame,local,1.0/IOR);
    vec3 body = interior(p,d,v,n,pixel,grain,COLOR,vec4(UV,UV2));
    if (UV2.x<0.0 && abs(normal.y)>0.21) {
        vec4 cleft = textureLod(cloud,p.xz*1.06+COLOR.g,clamp(log2(230.0*pixel),0.4,5.5));
        float frost = 0.09+0.47*cleft.a+0.34*cleft.r;
        body = mix(body,pearl*(0.26+0.68*cleft.b),frost);
    }
    vec3 key = normalize(vec3(-0.68,0.76,0.54));
    vec3 sun = rotate_by(spin,key*frame);
    vec2 shadow = shelter(site,sun,rotate_by(spin,normal),int(round(UV.y)),UV.x<=0.028 ? 7 : 20);
    float contact = 0.24+0.76*shadow.x;
#ifdef AR_MOLT
    contact *= 0.35+0.65*smoothstep(0.99,1.26,length(to_pearl*site));
#endif
    float warm = clamp(dot(n,key)*0.63+0.54,0.03,1.0)*shadow.y;
    vec3 tone = mix(vec3(0.38,0.46,0.60),vec3(1.31,1.24,1.12),warm);
    body *= mix(vec3(1.04),tone,0.39+0.61*COLOR.r)*contact;
    // A broad reflected bank spans many fine striations. Keep the
    // bowed facet and a fraction of the individual groove slopes.
    vec2 polish = mix(bow,slope,0.25+0.14*rough);
    vec3 face = frame*normalize(normal+(0.19+rough)*(tangent*polish.x+up*polish.y));
    vec3 mirror = normalize(reflect(-v,face)-vec3(0.31*VERTEX.xy,0.0));
    vec3 reflection = studio(mirror);
    float facing = clamp(dot(n,v),0.0,1.0);
    float fresnel = 0.063+0.64*pow(1.0-facing,4.7);
    float scratches = smoothstep(0.32,0.61,grain.a);
    float bright = (0.16+0.84*contact)*(0.58+0.42*shadow.y)*(0.89+0.32*scratches-0.16*rough);
    vec3 gloss = reflection*(bright*fresnel);
    if (irid_area>0.0 && COLOR.a>0.001) {
        vec2 fan = vec2(0.5,0.5+(COLOR.a-0.5)/0.45);
        vec3 film = rainbow(fan,coord*vec2(1.0,1.74),facing,grain.bag,COLOR.g,0.99);
        film = mix(film,vec3(sum3(film)/3.0),0.24);
        body *= 1.0-0.34*hi(film);
        gloss += film*bright*mix(pearl,vec3(1),0.74);
    }
    if (grow_on>0.5) {
        body += sprout_light(site,1.0-facing,-rotate_by(spin,d))*mix(core_tint,pearl,0.70);
    }
    ALBEDO = body*(1.0-0.73*fresnel)+gloss/(1.0+hi(gloss)*0.15);
}
