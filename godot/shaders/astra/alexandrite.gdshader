shader_type spatial;
// Resolve a bent path in one opaque surface. No screen grab or alpha stack.
render_mode unshaded, cull_back;

uniform float lamp : hint_range(0.0,1.0) = 0.0;
uniform float tone;
uniform sampler2D lattice : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/alex_bed.gdshaderinc"
#include "res://shaders/astra/alex_ray.gdshaderinc"
#include "res://shaders/astra/alex_interior.gdshaderinc"

varying vec3 site;
varying vec3 local_p;
varying flat vec4 spin;
varying flat mat3 frame;

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    site = VERTEX;
    local_p = CUSTOM0.xyz;
    spin = CUSTOM1;
    frame = mat3(normalize(m*spin_by(spin,vec3(1,0,0))),
                 normalize(m*spin_by(spin,vec3(0,1,0))),
                 normalize(m*spin_by(spin,vec3(0,0,1))));
}

float panel(vec3 r,vec3 pole,vec2 size,float blur) {
    vec3 u = normalize(cross(pole,vec3(0,1,0)));
    vec3 v = cross(pole,u);
    vec2 dist = abs(vec2(dot(u,r),dot(v,r)));
    vec2 side = 1.0-smoothstep(size,size+blur,dist);
    return side.x*side.y*smoothstep(0.22,0.64,dot(r,pole));
}

// Finite softboxes register as moving polygons on broad crystal faces.
vec3 studio(vec3 r,float blur) {
    float a = panel(r,vec3(-0.74,0.53,0.415),vec2(0.117,0.37),blur);
    float b = panel(r,vec3(0.89,0.25,0.38),vec2(0.065,0.47),blur*0.81);
    float c = panel(r,vec3(-0.08,0.91,-0.41),vec2(0.55,0.053),blur*0.94);
    float sky = smoothstep(-0.19,0.61,r.y)+0.75*smoothstep(0.46,0.86,-r.z);
    vec3 warm = mix(vec3(1.0,0.962,0.88),vec3(1.17,0.69,0.33),lamp);
    vec3 cool = mix(vec3(0.70,0.87,1.0),vec3(1.0,0.80,0.59),lamp);
    return (5.74*a+0.38*sky)*warm + (5.61*b+6.84*c+0.066)*cool;
}

// Effective Beer coefficients of the two illumination spectra. Facets
// sampling different axes cross over at slightly different lamp levels.
// A vanishingly thin edge transmits the incident light under either sun.
vec3 opacity(vec3 d,vec3 eye,float chromium) {
    vec3 axis = abs(d)*0.63+abs(eye)*0.37;
    float blue = clamp(tone*0.84+0.68*axis.x-0.31*axis.y+0.21*(chromium-0.5),0.0,1.0);
    vec3 day = mix(vec3(3.43,0.67,1.91),vec3(4.46,0.90,0.93),blue);
    vec3 ruby = mix(vec3(0.67,4.52,2.77),vec3(0.82,4.27,1.56),blue);
    float change = lamp+lamp*(1.0-lamp)*(axis.x-axis.y)*0.69;
    vec3 sigma = mix(day,ruby,change);
    return sigma*(0.78+0.31*axis.z+0.33*chromium);
}

vec2 cloud_at(vec3 p,float seed) {
    return texture(lattice,0.36*(p.xy+vec2(-0.73,0.56)*p.z)+seed).ba;
}

void fragment() {
    int id = int(round(UV.x));
    float size = UV.y;
    vec3 dims = sizes[id].xyz;
    vec3 ratio = vec3(size)/dims;
    vec3 p = local_p*ratio*0.99992;
    float salt = COLOR.r;
    float wear = COLOR.g;
    float nick = smoothstep(0.32,0.95,COLOR.b);
    vec3 n = normalize(transpose(frame)*NORMAL);
    vec3 eye = normalize(transpose(frame)*VIEW);
    vec3 u = normalize(cross(abs(n.y)>0.88 ? vec3(0,0,1) : vec3(0,1,0),n));
    vec3 v = cross(n,u);
    vec2 face = vec2(dot(local_p,u),dot(local_p,v));
    vec4 skin = texture(lattice,face*vec2(0.55,0.63)+vec2(COLOR.a,salt));
    float etch = (0.12+wear)*(0.18+0.79*skin.b+0.29*length(face)) + nick;
    float cosine = clamp(dot(eye,n),0.0,1.0);
    vec3 bend = (skin.r-0.5)*u+(skin.g-0.5)*v;
    bend = bend*(0.115*etch+0.18*nick)+local_p*(0.033+0.064*wear);
    n = normalize(n+bend*smoothstep(0.028,0.22,cosine));
    vec3 ray = refract(-eye,n,0.5714);
    vec3 d = ray*ratio;
    vec3 path = spin_by(spin,ray)*size;
    vec4 first = leave_crystal(p,d,ratio,id);
    float bed = floor_hit(site,path,first.w);
    bool buried = bed<first.w;
    first.w = min(first.w,bed);
    vec3 q = p+first.w*d;
    vec3 bounce = reflect(ray,first.xyz);
    float tir = buried ? 0.0 : 1.0-smoothstep(0.780,0.864,dot(first.xyz,ray));
    vec3 last = ray;
    vec3 exit_n = first.xyz;
    vec3 rear = q;
    float leg = 0.0;
    if (tir>0.0) {
        vec4 second = leave_crystal(q-0.00055*first.xyz*ratio,bounce*ratio,ratio,id);
        float ground = floor_hit(site+first.w*path,spin_by(spin,bounce)*size,second.w);
        leg = min(ground,second.w);
        if (tir>0.5) {
            buried = ground<second.w;
            last = bounce;
            exit_n = second.xyz;
            rear += bounce*ratio*leg;
        }
    }
    vec3 end = site+size*spin_by(spin,(rear-p)/ratio);
    vec3 onward = refract(last,-exit_n,1.75);
    float trapped = 1.0-smoothstep(0.786,0.864,dot(exit_n,last));
    if (dot(onward,onward)<0.001) onward = reflect(last,exit_n);
    vec3 sigma = opacity(ray,eye,salt);
    vec4 through = vec4(0.0);
    if (buried) through = vec4(bed_light(end),1.0);
    else if (trapped<0.999) through = scene_hit(end,spin_by(spin,onward),id,sigma);

    // Different segments pass through different growth fronts. Include
    // the mirrored leg in absorption and in the suspended cloud field.
    vec3 middle = p+d*first.w*0.52;
    vec2 veil = cloud_at(middle,salt);
    vec2 deep = cloud_at(rear.zyx,-salt);
    vec2 shallow = cloud_at(p+d*first.w*0.19,salt+0.14);
    float stain = 0.52*veil.x+0.27*deep.x+0.21*shallow.x;
    float thickness = first.w+tir*leg*0.77;
    vec3 inner = abs(middle);
    float rim = max(max(inner.x,inner.y),max(inner.z,(inner.x+inner.y)/habit[id].x));
    float zoning = smoothstep(0.61,0.78,rim+0.083*veil.x);
    float base = 1.0-smoothstep(-0.024,0.74,(strata*site).y/size);
    float optical = (0.84+0.32*size)*(0.87+0.59*(stain-0.43)+0.21*wear+0.13*zoning+0.12*base);
    vec3 attenuation = exp2(-sigma*optical*thickness);
    vec3 tint = exp2(-sigma*0.96);
    float cloud = smoothstep(0.36,0.91,stain+wear*0.25+base*0.19)*(0.09+0.97*wear);
    vec3 out_n = frame*exit_n;
    vec3 reflected = frame*reflect(last,exit_n);
    float back = clamp(0.42+0.31*out_n.y-0.25*out_n.x+0.24*reflected.y-0.16*reflected.x
                       +0.17*(frame*(rear/ratio)).y,0.04,1.0);
    float key = clamp(0.30+dot(frame*n,vec3(-0.42,0.57,0.17))+0.25*(frame*local_p).y,0.04,1.0);
    float wrap = clamp(0.52+0.41*(frame*(middle/ratio)).y-0.17*(frame*(middle/ratio)).x+0.29*(veil.x-0.5),0.0,1.0);
    vec3 illuminant = mix(vec3(0.93,1.0,1.0),vec3(1.16,0.82,0.63),lamp);
    float critical = 4.0*tir*(1.0-tir);
    vec3 exit_light = studio(normalize(frame*(onward+0.41*rear/ratio)),0.121);
    vec3 incoming = vec3(0.034+0.64*back*back) + (0.29-0.22*wear)*(1.0-trapped)*exit_light;
    incoming = mix(incoming,through.rgb,through.a*(buried ? 1.0 : 1.0-trapped));
    float diffuse = (0.09+0.35*wrap)*(0.52+0.74*deep.x);
    incoming = mix(incoming,vec3(diffuse),clamp(0.07+0.17*wear+0.34*cloud+0.42*critical,0.0,0.80));
    vec3 body = attenuation*incoming;
    body += tint*(1.0-attenuation)*(0.054+0.23*back*back+0.15*cloud+0.051*wrap)*(0.29+key);
    float field = (shallow.y+0.71*veil.y+0.52*deep.y)*(0.051+0.29*wear);
    body += (vec3(0.068)+tint*0.76)*field*(0.32+key)*smoothstep(0.0,0.24,thickness);
    body += (vec3(0.019)+tint*0.058)*cloud*(0.34+key);

    // A partly healed internal fracture with broken flashes along its lip.
    float split = internal_plane(p,d,vec3(-0.41+salt*0.57,1.0,0.47),-0.55+0.62*salt);
    vec3 seam = p+clamp(split,0.0,first.w)*d;
    vec4 fissure = texture(lattice,seam.xz*0.57+salt+0.29);
    float dust = inside_ray(split,first.w)*smoothstep(0.37,0.84,fissure.b+0.19*fissure.a);
    float flash = (0.036+0.33*fissure.a+0.23*abs(fissure.g-0.5))*(0.27+key);
    body += (tint+vec3(0.16))*dust*flash*wear*exp2(-sigma*max(0.0,split)*0.52);
    if (id==0) {
        if (core==1) body = chatoyancy(p,d,eye,first.w,sigma*optical,salt,body);
        if (core==2) body = phantom(p,d,habit[id],first.w,sigma*optical,veil.x,body);
        if (core==3) body = dendrite(p,d,first.w,sigma*optical,veil.x,body);
    }
    body *= illuminant;

    vec3 mirror = normalize(frame*(reflect(-eye,n)+local_p*size*0.69));
    float blur = 0.038+0.081*wear+0.11*nick;
    float grazing = pow(1.0-cosine,5.0);
    float fresnel = 0.056+0.47*grazing;
    vec3 gloss = studio(mirror,blur)*fresnel*(1.0-0.31*nick-0.15*min(etch,1.0));
    gloss += illuminant*(0.062*grazing+0.032*nick*skin.b+0.063*length(bend));
    float foot = smoothstep(-0.059,0.36*size,(strata*site).y);
    float grit = 0.24+skin.b+0.27*skin.a;
    body = mix(body,(vec3(0.053)+tint*0.28)*grit*(0.21+key),0.42*nick);
    ALBEDO = ((1.0-fresnel)*body+gloss)*(0.31+0.69*foot);
}
