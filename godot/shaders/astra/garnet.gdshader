shader_type spatial;
// Resolve the glass in one opaque pass. No screen copy, transparency sort
// or feedback between crystals. Positions below are in crystal coordinates.
render_mode unshaded, cull_back;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform sampler2D fibres : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform int inclusion;
uniform vec4 sheet;
uniform mat3 strata;
uniform vec4 shelf;
uniform vec4 cores[8];
uniform vec4 spins[8];
uniform vec4 habit[8];
uniform vec4 chips[48];
uniform int count;
uniform float phase;
uniform vec3 extinction;

varying vec3 site;
varying vec4 crystal;
varying flat vec4 spin;
varying flat mat3 frame;
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
uniform bool floating;
uniform bool zoned;
uniform int phantom_style = -1;
#include "res://shaders/astra/common/crystal.gdshaderinc"

#include "res://shaders/astra/common/chlorite.gdshaderinc"

#include "res://shaders/astra/common/planet.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    crystal = CUSTOM0;
    spin = CUSTOM1;
}

float square(float x) { return x*x; }

// Each component clips a pair of opposed faces. Two triplets cover {110},
// four more cover {211}. At either end of the habit one family disappears.
float travel(vec3 p,vec3 d,float h) {
    vec3 reach = vec3(32.0);
    if (h>1.5001) {
        reach = min(ends(p+p.yzx,d+d.yzx,1.0),ends(p-p.yzx,d-d.yzx,1.0));
    }
    if (h<1.9999) {
        vec3 u = p.yzx+p.zxy;
        vec3 v = p.yzx-p.zxy;
        vec3 du = d.yzx+d.zxy;
        vec3 dv = d.yzx-d.zxy;
        reach = min(reach,min(ends(2.0*p+u,2.0*d+du,h),ends(2.0*p-u,2.0*d-du,h)));
        reach = min(reach,min(ends(2.0*p+v,2.0*d+dv,h),ends(2.0*p-v,2.0*d-dv,h)));
    }
    return lo(reach);
}

vec3 face_normal(vec3 q,float h) {
    vec3 a = abs(q);
    vec3 n = (hi(a)+sum3(a) > h-0.00005 && h < 1.9999)
        ? vec3(1.0)+step(vec3(hi(a)),a)
        : vec3(1.0)-step(a,vec3(lo(a)));
    return normalize(n*sign(q)+vec3(1e-7));
}

vec4 escape(vec3 p,vec3 d,float h,int index) {
    float depth = travel(p,d,h);
    vec3 n = face_normal(p+d*depth,h);
    if (index < 0) return vec4(n,max(0.0,depth));
    for (int j=0; j<6; ++j) {
        if (float(j)>=habit[index].w) break;
        vec4 crack = chips[index*6+j];
        float f = dot(d,crack.xyz);
        if (f>0.00001) {
            float t = (crack.w-dot(p,crack.xyz))/f;
            if (t<depth) {
                depth = t;
                n = crack.xyz;
            }
        }
    }
    return vec4(n,max(0.0,depth));
}

// The soft studio windows subtend a finite angle and distance. Their
// reflection moves across a face as the specimen or the camera turns.
float bank(vec3 r,vec3 n,vec3 x,vec2 size,float blur) {
    vec2 k = abs(vec2(dot(r,x),dot(r,cross(x,n))));
    vec2 f = 1.0-smoothstep(size,size+blur,k);
    return f.x*f.y*smoothstep(0.40,0.68,dot(r,n));
}

vec3 studio(vec3 r,float blur) {
    float key = bank(r,vec3(-0.68,0.62,0.39),vec3(0.497,0,0.867),vec2(0.082,0.39),blur);
    float rim = bank(r,vec3(0.92,0.30,-0.25),vec3(0.262,0,0.965),vec2(0.052,0.51),blur);
    float roof = bank(r,vec3(0.08,0.93,-0.36),vec3(0.98,0,0.216),vec2(0.53,0.053),blur);
    float sky = smoothstep(0.05,0.98,r.y)+0.48*smoothstep(0.68,0.98,-r.z);
    float horizon = 1.0-smoothstep(0.022,0.22+blur,abs(r.y+0.16*r.x+0.14));
    float card = bank(r,vec3(0.73,-0.22,0.647),vec3(0.663,0,-0.748),vec2(0.087,0.49),blur*1.72);
    return vec3(0.061,0.076,0.10)*(0.16+sky*2.7+1.12*horizon)
         + vec3(0.91,0.91,0.97)*card*0.49 + vec3(1.0,0.94,0.81)*key*4.0
         + vec3(0.71,0.85,1.0)*(3.1*rim+2.7*roof);
}

float ground(vec3 p,vec3 d,float limit) {
    if (floating) return 16.0;
    vec3 a = strata*p;
    vec3 b = strata*d;
    if (b.y > -0.00001 || a.y < -0.25 || a.y+b.y*limit>0.17) return 16.0;
    vec2 uv = 0.5+a.xz/(2.52*shelf.xy);
    vec2 stride = b.xz/(2.52*shelf.xy);
    float fall = -b.y;
    float t = clamp((a.y+0.035)/fall,0.0,limit);
    float h = textureLod(bed_profile,uv+t*stride,0.0).r;
    float t1 = clamp((a.y+0.341176-0.6*h)/fall,0.0,limit);
    float next_h = textureLod(bed_profile,uv+mix(t,t1,0.77)*stride,0.0).r;
    if (next_h < 0.135) return 16.0;
    return max(0.0,(a.y+0.341176-0.6*mix(h,next_h,0.74))/fall);
}

vec3 substrate(vec3 point) {
    vec3 p = strata*point;
    vec2 uv = p.xz*vec2(0.53,0.62)+phase;
    vec3 bed = textureLod(stone,uv,1.3).rgb;
    float grain = textureLod(relief,uv*1.43,1.2).g;
    float fold = p.y+p.x*shelf.z-p.z*0.08+0.048*sin(5.2*p.x+2.6*p.z+phase)+0.021*(grain-0.5);
    float base = mix(0.12,0.53,smoothstep(-0.6,0.75,sin(fold*63.0)));
    return (vec3(0.009)+bed*mix(0.25,0.85,shelf.w)*base)*(0.15+1.23*grain);
}

// One triplet for the fracture planes. A receding plane may shorten
// the exit, a facing one may postpone the entry or hide the stone.
void fractures(int i,vec3 p,vec3 d,inout float a,inout float b,inout vec3 n) {
    vec4 x = chips[3*i];
    vec4 y = chips[3*i+1];
    vec4 z = chips[3*i+2];
    mat3 planes = mat3(x.xyz,y.xyz,z.xyz);
    vec3 speed = d*planes;
    vec3 dist = vec3(x.w,y.w,z.w)-p*planes;
    vec3 exit_side = step(vec3(0.0),speed);
    vec3 param = (2.0*exit_side-1.0)*dist/max(abs(speed),vec3(0.000001));
    a = max(a,hi(mix(param,vec3(0.0),exit_side)));
    vec3 last = mix(vec3(b),param,exit_side);
    float stop = lo(last);
    if (stop<b) {
        b = stop;
        n = stop==last.x ? x.xyz : (stop==last.y ? y.xyz : z.xyz);
    }
}

// Intersect a refracted ray in specimen space with the schist and other
// garnets. Reject by the enclosing sphere before clipping to the two habits.
vec4 beyond(vec3 origin,vec3 ray,int owner) {
    float first = ground(origin,ray,5.0);
    vec4 result = first<12.0 ? vec4(substrate(origin+first*ray),1.0) : vec4(0.0);
    for (int i=0; i<8; ++i) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 c = cores[i];
        vec3 offset = origin-c.xyz;
        vec3 closest = offset+clamp(-dot(offset,ray),0.0,first)*ray;
        if (dot(closest,closest)>c.w*c.w) continue;
        vec3 p = rotate_by(spins[i],offset)/c.w;
        vec3 d = rotate_by(spins[i],ray);
        float h = habit[i].x;
        float a = max(0.0,-travel(p,-d,h));
        float b = travel(p,d,h);
        if (a>=b || a*c.w>=first) continue;
        vec3 n = face_normal(p+b*d,h);
        if (habit[i].w>0.0) {
            fractures(2*i,p,d,a,b,n);
            if (habit[i].w>3.0) fractures(2*i+1,p,d,a,b,n);
            if (a>=b || a*c.w>=first) continue;
        }
        first = a*c.w;
        vec3 up = rotate_by(spins[i],vec3(0,1,0));
        float back = max(0.0,0.38+0.49*dot(d,n)+0.20*dot(n,up));
        float density = 0.73+0.35*habit[i].y+0.21*habit[i].z;
        vec3 tint = exp2(-extinction*(0.42+0.86*c.w)*(b-a)*density);
        result = vec4(vec3(0.012,0.014,0.018) + tint*(0.09+0.28*back),1.0);
    }
    return result;
}

// Three non-parallel fans spring from the same dark grain. Clip all
// intersections to the part of the ray that is actually in the stone.
vec4 horsetail(vec3 p,vec3 d,float reach,float grain) {
    vec3 u = vec3(sheet.xy,0.0);
    vec3 v = vec3(-sheet.y,sheet.x,0.0);
    vec3 s = vec3(dot(p,u)+0.13,dot(p,v)+0.29,p.z-sheet.z);
    vec3 ray = vec3(dot(d,u),dot(d,v),d.z);
    vec3 a = vec3(-0.49,0.19,0.54);
    vec3 b = vec3(-0.22,-0.06,0.29);
    vec3 den = vec3(ray.z)+ray.x*a+ray.y*b;
    vec3 t = -(s.z+s.x*a+s.y*b)/(den+mix(vec3(-0.0001),vec3(0.0001),step(vec3(0.0),den)));
    vec3 cover = smoothstep(vec3(0.0),vec3(0.063),min(t,reach-t))*smoothstep(vec3(0.10),vec3(0.44),abs(den));
    t = clamp(t,vec3(0.0),vec3(reach));
    vec3 sweep = s.y+ray.y*t;
    vec3 bow = sweep*(0.43-1.11*sweep);
    vec3 x = 0.385 + (s.x+ray.x*t+bow)*sheet.w;
    vec3 y = 0.79 - sweep*0.99;
    vec3 hairs = vec3(texture(fibres,vec2(x.x,y.x)).r,
                      texture(fibres,vec2(x.y,y.y)).g,
                      texture(fibres,vec2(x.z,y.z)).b);
    vec3 weight = hairs*cover*exp2(-0.59*t);
    float fill = dot(weight,vec3(1.0,0.81,0.66));
    float root = length(s+ray*clamp(-dot(s,ray),0.0,reach));
    float seed = 1.0-smoothstep(0.009,0.047,root+0.011*(grain-0.5));
    vec3 straw = mix(vec3(0.22,0.12,0.032),vec3(1.0,0.77,0.32),grain);
    vec3 color = straw*(0.25+0.49*grain+0.25*abs(ray.y)+0.13*hairs.g);
    float weight_sum = 1.0-exp2(-2.06*fill);
    return vec4(mix(color,vec3(0.045,0.024,0.009),seed),max(seed,weight_sum)*0.85);
}

vec4 garnet_wall(vec3 point, float rad, float h, vec3 grain, vec3 tint) {
    vec3 q = abs(point/rad);
    float face_gap = abs(1.0-sum3(q)+lo(q));
    float kite_gap = abs(h-sum3(q)-hi(q));
    // Distance to a second active growth plane. At a {211} ridge
    // either the largest coordinate changes or the smallest changes sign.
    float mid = sum3(q)-hi(q)-lo(q);
    float ridge = face_gap<kite_gap ? mid-lo(q) : min(hi(q)-mid,2.0*lo(q));
    ridge = min(max(face_gap,kite_gap),ridge);
    float height = 0.5*h*rad-point.y;
    vec4 wall = phantom_layer(height,3.8*ridge,4.0*ridge,grain,tint,rad);
    wall.a *= 0.21+0.79*exp2(-ridge*38.0);
    return wall;
}

void fragment() {
    vec3 p = crystal.xyz*0.99994;
    float h = crystal.w;
    float radius = UV.y;
    int id = int(round(UV.x));
    float stone_id = COLOR.r;
    float wear = COLOR.g;
    float fresh = smoothstep(0.73,0.91,COLOR.b);
    float fracture = id<0 ? 0.0 : COLOR.a;
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 u = normalize(cross(n,abs(n.y)>0.88 ? vec3(1,0,0) : vec3(0,1,0)));
    vec3 v = cross(n,u);
    vec2 patch = vec2(dot(p,u),dot(p,v));
    vec2 uv = patch*(0.55+0.22*stone_id)+n.xy*0.68+stone_id;
    vec4 etch = texture(growth,uv);
    float angle = clamp(dot(eye,n),0.0,1.0);
    float erosion = (0.17+wear)*(0.07+0.85*smoothstep(0.12,0.92,etch.b)
                    +0.43*smoothstep(0.13,0.59,length(patch)));
    vec3 slope = (etch.r-0.5)*u+(etch.g-0.5)*v;
    vec3 bend = p*0.067*wear+slope*(0.133*erosion+fresh*0.35);
    vec3 split = vec3(0.0);
    if (fracture>0.0) {
        split = texture(relief,patch*0.57+stone_id).xyz*2.0-1.0;
        bend += fracture*(u*split.x+v*split.y)*0.31;
    }
    n = normalize(n+bend*smoothstep(0.03,0.24,angle));
    vec3 d = refract(-eye,n,0.562);
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    float front_depth = 0.0;
    float gas_light = 0.0;
    if (cavity.w>0.0 && id==0) {
        drop = fluid(p,eye,stone_id,exp2(-extinction),d,gain,front_depth,gas_light);
    }
    vec4 hit = escape(p,d,h,id);
    vec3 path = rotate_by(spin,d)*radius;
    float bed = ground(site,path,hit.w);
    bool buried = bed < hit.w;
    if (buried) hit.w = bed;
    vec3 q = p+hit.w*d;
    vec3 mirror = reflect(d,hit.xyz);
    float reflection = buried ? 0.0 : 1.0-smoothstep(0.799,0.854,dot(hit.xyz,d));
    vec4 next = hit;
    if (reflection>0.0) {
        next = escape(q-0.0003*hit.xyz,mirror,h,id);
        float second_bed = ground(site+hit.w*path,rotate_by(spin,mirror)*radius,next.w);
        if (second_bed<next.w && reflection>0.5) {
            next.w = second_bed;
            buried = true;
        }
    }
    vec3 far = q+mirror*next.w*reflection;
    vec3 end = site + rotate_by(spin,far-p)*radius;
    vec3 last = reflection>0.5 ? mirror : d;
    vec3 exit_n = reflection>0.5 ? next.xyz : hit.xyz;
    vec3 onward = refract(last,-exit_n,1.779);
    // At the critical angle some of the finite window is reflected and
    // some transmitted. Suppress the sharp key on a trapped second leg.
    float critical = 4.0*reflection*(1.0-reflection);
    float trapped = 1.0-smoothstep(0.786,0.865,dot(last,exit_n));
    if (dot(onward,onward)<0.01) onward = reflect(last,exit_n);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(substrate(end),1.0);
    else if (trapped<0.999) through = beyond(end,rotate_by(spin,onward),id);
    vec3 local = p+d*hit.w*0.48;
    vec2 field = local.xy+vec2(-0.78,0.64)*local.z;
    vec2 veil = texture(growth,field*0.39+stone_id).ba;
    vec2 deep = texture(growth,(far.zy+vec2(0.61,-0.83)*far.x)*0.31-stone_id).ba;
    vec3 offset = vec3(0.12*stone_id-0.06,0.10*wear-0.071,0.023);
    float growth_radius = (0.47+0.20*stone_id+0.19*(veil.x-0.5))*h*0.5;
    vec2 span = inner_span(p-offset,d,growth_radius,hit.w);
    float core = max(0.0,span.y-span.x);
    vec3 fossil = p + d*span.x;
    vec2 fines = texture(growth,(fossil.xy+vec2(0.51,-0.62)*fossil.z)*0.63-stone_id).ba;
    float lower = floating ? 0.0 : 1.0-smoothstep(-0.06,0.74,(strata*site).y/radius);
    float stain = veil.x*0.54+deep.x*0.28+fines.x*0.18;
    float clarity = smoothstep(0.29,0.98,stain+wear*0.31+lower*0.14-0.19);
    float thick = hit.w+0.73*reflection*next.w;
    float optical = (0.83*thick+core*(0.23+0.56*wear))*(0.54+0.87*radius)
                  *(0.67+0.44*stone_id+0.66*(stain-0.47)+wear*0.47);
    // An anomalous zone absorbs different wavelengths along its two
    // growth axes. Include the bent direction so neighbouring facets
    // change colour at slightly different points in the turn.
    vec3 density = extinction;
    float shift = 0.0;
    if (anomaly>=0.0) {
        density = eclipse_density(eye,d,extinction,shift);
    }
    float milk_zone = 0.0;
    if (zoned && id>=0) {
        vec3 belt = vec3(0);
        float level = 0.5+rotate_by(spin,mix(p,local,0.65)).y/h;
        milk_zone = growth_zones(level,veil.x,stone_id,vec3(0.61,2.38,1.42),vec3(0.13,0.73,1.15),belt);
        density = max(vec3(0.12),density*(1.0-0.42*milk_zone)+belt);
    }
    vec3 atten = exp2(-density*optical);
    vec3 orient = frame*exit_n;
    vec3 reflected = frame*reflect(last,exit_n);
    vec3 out_dir = frame*onward;
    float bounce = clamp(0.38+0.36*orient.y-0.34*orient.x+0.28*reflected.y-0.08*reflected.x,0.0,1.0);
    float sharp = 0.48*(1.0-trapped)*(1.0-0.93*critical);
    vec3 daylight = vec3(0.043+0.69*square(bounce)) + sharp*studio(normalize(out_dir+0.41*frame*far),0.094);
    float cloud = clarity*(0.13+wear)*(0.36+lower*0.78+fines.x);
    vec3 scatter = exp2(-density*1.16);
    float diffuse = clamp(0.31+dot(frame*n,vec3(-0.35,0.45,0.16))+0.27*(frame*p).y,0.03,1.0);
    // A rough back face spreads the illumination, strongest on long rays.
    // Vary it with the position *inside* the crystal, not the front normal.
    float wrap = clamp(0.39+0.42*(frame*local).y-0.18*(frame*local).x+0.33*(veil.x-0.5),0.02,0.99);
    float scatter_weight = clamp(0.046+0.27*wear+0.24*cloud+0.085*reflection,0.0,0.69);
    float ambient = (0.047+0.36*wrap)*(0.28+0.63*deep.x+0.24*fines.x);
    vec3 source = mix(daylight,through.rgb,through.a*(buried ? 1.0 : 1.0-trapped));
    source = mix(source,vec3(0.061+ambient),0.64*critical);
    source = mix(source,vec3(ambient),scatter_weight);
    vec3 body = source*atten;
    body += scatter*(0.012+0.17*bounce*bounce+0.086*cloud+0.067*wrap)*(1.0-atten)*(0.32+diffuse);
    body += (vec3(0.014,0.013,0.011)+scatter*0.047)*cloud*diffuse;
    float residue = (fines.y*(0.16+smoothstep(0.0,0.18,core))+veil.y*0.64+deep.y*0.36);
    body += (vec3(0.11,0.09,0.069)+scatter*0.66)*residue*(0.057+wear*0.28)*(0.31+diffuse);
    vec3 front = p+hit.w*0.19*d;
    vec2 wisps = texture(growth,front.yz*0.46+vec2(0.68,-0.37)*front.x+stone_id).ba;
    float fog = smoothstep(0.49,0.93,0.66*wisps.x+0.27*veil.x+0.16*deep.x+0.14*lower);
    float scale = (0.104+0.94*wear)*smoothstep(0.02,0.54,hit.w);
    body += (scatter+vec3(0.071,0.064,0.053))*scale*(fog*(0.048+0.20*wisps.y)+0.027*wisps.y);
    body *= 1.0-0.27*scale*smoothstep(0.46,0.89,0.63*fines.x+0.37*deep.x);
    body *= 1.0-0.29*min(cloud,1.0);
    if (anomaly>=0.0 && id==0) {
        body = eclipse(body,p,d,hit.w,0.5*h,optical*density,scatter,cloud+0.28*wear,shift,stone_id);
    }
    if (zoned && id>=0) body += vec3(0.14,0.095,0.052)*milk_zone*diffuse;
    if (id==0 && phantom_style>0) {
        // Trace the same {110} and {211} planes as the parent garnet.
        float rad = phantom_style==1 ? 0.68 : 0.78;
        vec3 x = (p-offset)/rad;
        float a = -travel(x,-d,h)*rad;
        float b = travel(x,d,h)*rad;
        vec3 entry = p-offset+a*d;
        vec3 rear = p-offset+b*d;
        vec3 tint = phantom_style==1 ? vec3(0.98,0.64,0.29) : vec3(0.83,0.83,0.68);
        vec4 first_wall = garnet_wall(entry,rad,h,vec3(veil,fines.y),tint);
        vec4 last_wall = garnet_wall(rear,rad,h,vec3(deep,veil.y),tint);
        if (a<0.0) first_wall.a = 0.0;
        if (b>hit.w) last_wall.a = 0.0;
        vec4 layer = phantom_pair(first_wall,last_wall,min(b,hit.w)-max(a,0.0));
        vec3 filter = exp2(-density*optical*max(0.0,a)/max(thick,0.001));
        body = mix(body,body*0.57+filter*layer.rgb*0.51,layer.a*(0.79-0.26*wear));
    }
    if (id==0 && dendrite_form.x>0.0) {
        vec3 x = rotate_by(spin,p)+vec3(0,0.41*h,-0.11);
        vec4 lace = dendrite(x,rotate_by(spin,d),hit.w,vec3(1,0,0),0.82*h,
            max(0.001,0.52*length(fwidth(crystal.xyz))));
        body = mix(body,lace.rgb*exp2(-density*optical*0.21),lace.a);
    }
    if (chlorite && id>=0) {
        vec4 flakes = chlorite_layer(p-offset,d,hit.w,h,extinction,stone_id);
        body = mix(body,flakes.rgb,flakes.a);
    }
    if (id==0 && inclusion==1) {
        vec4 plume = horsetail(rotate_by(spin,p),rotate_by(spin,d),hit.w,fines.x);
        body = mix(body,plume.rgb,plume.a);
    } else if (id==0 && inclusion==2) {
        vec2 kernel = inner_span(p-offset,d,growth_radius*(0.57+0.19*stone_id),hit.w);
        float amber = smoothstep(0.016,0.47,kernel.y-kernel.x);
        vec3 shell = exp2(-extinction*(0.13+0.37*kernel.x));
        vec3 honey = mix(vec3(0.26,0.045,0.012),vec3(1.01,0.55,0.10),fines.x);
        vec3 light = honey*shell*(0.14+0.42*bounce+0.36*veil.x);
        body = mix(body,light+0.49*body,amber*(0.55+0.34*deep.x));
    } else if (id==0 && inclusion==3) {
        float pixel = max(0.001,0.52*length(fwidth(crystal.xyz)));
        // Keep a coloured rim around the healed plane even on the
        // narrower 24-face habit. Scale both ends of the clipped ray.
        float zoom = 2.48/h;
        vec3 x = zoom*(rotate_by(spin,p)+vec3(0,0.41*h,-0.14));
        vec4 iris = iris_veil(veils,striae,zoom*0.82*h,vec3(1.0,0.82,0.67),0.86,
            x,rotate_by(spin,d),hit.w*zoom,vec3(1,0,0),stone_id,true,clamp(log2(pixel*zoom*194.0),0.4,4.6));
        vec3 transmitted = exp2(-density*optical*0.19);
        body = mix(body,body*0.34+iris.rgb*transmitted,0.86*iris.a);
    }
    if (limonite) {
        float depth = min(0.5*hit.w,0.071+0.14*fracture);
        vec3 layer = site+path*depth;
        vec3 base = strata*layer;
        float z = textureLod(bed_profile,0.5+base.xz/(2.52*shelf.xy),0.0).r;
        float rise = base.y-(z<0.135 ? 0.0 : 0.6*z-0.341176);
        stain_crystal(layer,rise,radius,fracture,smoothstep(0.05,0.78,COLOR.b),(frame*n).y,
                      scatter,density*optical/max(thick,0.001),depth,cloud,body);
    }
    if (drop.a>0.0) {
        vec3 filter_color = exp2(-density*optical*front_depth/max(thick,0.001));
        drop.rgb += gas_light*(1.0-0.58*cloud);
        body = mix(body,body*gain+drop.rgb*filter_color,drop.a);
    }
    vec3 r = frame*reflect(-eye,n);
    float blur = 0.043+0.084*wear+0.12*fresh;
    vec3 window = studio(normalize(r+0.69*radius*frame*p),blur);
    float grazing = pow(1.0-angle,5.0);
    float fresnel = 0.053+0.43*grazing;
    vec3 spec = window*fresnel*(1.04-0.22*erosion-0.34*fresh);
    spec += vec3(0.069,0.079,0.092)*grazing + vec3(0.043,0.038,0.033)*fresh*etch.b;
    spec += vec3(0.057,0.064,0.068)*(length(slope)*erosion+0.24*etch.a*fresh)*(0.38+diffuse);
    if (fracture>0.0) {
        float grit = clamp(0.41+0.53*etch.b+0.63*split.x+0.48*split.y+0.47*etch.a,0.05,1.39);
        vec3 flakes = (vec3(0.019,0.017,0.015)+scatter*0.14)*grit*(0.23+diffuse);
        body = mix(body,flakes,fracture*0.41);
        body *= 1.0-fracture*(0.24-0.13*grit);
        spec *= 1.0-0.39*fracture;
    }
    spec *= 1.0-0.52*drop.a;
    float free = floating ? 1.0 : smoothstep(-0.07,0.41*radius,(strata*site).y);
    if (irid_area>0.0) spec += rainbow(UV2,patch,angle,etch.rgb,stone_id,0.48);
    float grain = id < 0 ? 0.71 : 1.0;
    if (planet_id>0 && id==planet_host) {
        planet_trace(body,site,rotate_by(spin,d),rotate_by(spin,-eye),hit.w*radius,optical*density);
    }
    // Blood star. A red caustic inside each of the marked grains.
    if (id == -2) {
        vec3 near_core = p+d*clamp(-dot(p,d),0.0,hit.w);
        float heat_v = exp(-8.0*dot(near_core,near_core));
        body += vec3(0.86,0.023,0.012)*(0.041+heat_v)*(0.48+0.69*stone_id)*(0.78+0.22*sin(TIME*2.7-5.0*radius));
    }
    ALBEDO = ((1.0-fresnel)*body+spec*grain)*(0.31+0.69*free)*grain;
}
