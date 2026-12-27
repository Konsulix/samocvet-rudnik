shader_type spatial;
render_mode unshaded, cull_back;
#include "hauyne_lights.gdshaderinc"
#include "hauyne_basalt.gdshaderinc"
#include "hauyne_contact.gdshaderinc"

uniform sampler2D field : filter_linear_mipmap, repeat_enable;
uniform vec4 wells[6];
uniform vec4 flows[6];
uniform float tone;

varying vec3 place;
varying vec3 outer;
varying vec3 to_camera;
varying flat vec3 pole;
varying flat vec3 center;
varying flat vec4 shape; // equatorial radius, half-length, taper, noise offset
varying flat mat3 basis;

vec3 gradient(vec3 point, vec3 axis, vec3 profile) {
    float z = dot(point,axis);
    float h = z/profile.y;
    float k = profile.z;
    float span = 1.0+k*h;
    float slope = profile.x*profile.x/profile.y*span*(h*span-k*(1.0-h*h));
    return normalize(point+(slope-z)*axis);
}

void vertex() {
    int j = int(UV.x+0.5);
    vec4 root = wells[j];
    vec4 flow = flows[j];
    vec3 axis = normalize(vec3(flow.x,1.0,flow.y));
    // 3.2 s per pulse. The neck narrows as the heavy tip leaves,
    // the foot retracts and a travelling wave rounds the free drop.
    float t = fract(TIME*0.3125+flow.z);
    float swell = smoothstep(0.0,0.22,t);
    float draw = smoothstep(0.165,0.408,t);
    float free_t = max(0.0,t-0.389);
    float ring = sin(62.0*free_t)*exp(-13.0*free_t);
    float neck = draw*(1.0-smoothstep(0.39,0.51,t));
    float size = root.w;
    float radius;
    float length_y;
    float taper;
    float height;
    if (UV.y<0.5) {
        float recoil = smoothstep(0.39,0.57,t);
        radius = size*(0.37+(0.36*swell-0.42*draw+0.11*ring)*(1.0-recoil));
        length_y = size*(0.50+0.37*(swell-recoil)+0.56*neck);
        taper = -0.78*neck;
        height = size*(-0.245+0.375*(swell-recoil)+0.73*neck);
    } else {
        // (the owner, 27.12) four or five in sight at once, as large as when they leave: a slower climb, no thinning before the card's edge
        float flight = free_t*(0.62+free_t*(5.7+0.9*flow.w));
        float pull = draw*(1.0-smoothstep(0.41,0.72,t));
        float stretched = 1.0+1.47*neck+0.44*pull+0.19*ring;
        float volume = swell*(1.0-smoothstep(1.95,2.45,flight));
        radius = size*volume*inversesqrt(stretched);
        length_y = size*volume*stretched;
        taper = 0.41*neck+0.37*pull+0.035*ring;
        height = size*(-0.45+1.09*swell+4.35*draw)+flight;
    }
    radius = max(0.00001,radius);
    length_y = max(0.00001,length_y);
    vec3 base = root.xyz+axis*height;
    vec3 u = normalize(cross(axis,vec3(0,0,1)));
    vec3 spoke = NORMAL.x*u+NORMAL.z*cross(u,axis);
    vec3 surf = spoke*radius*(1.0+taper*NORMAL.y)+axis*length_y*NORMAL.y;
    VERTEX = base+surf;
    NORMAL = gradient(surf,axis,vec3(radius,length_y,taper));
    place = VERTEX;
    outer = NORMAL;
    center = base;
    pole = axis;
    shape = vec4(radius,length_y,taper,flow.w);
    mat3 mv = mat3(MODELVIEW_MATRIX);
    to_camera = transpose(mv)*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);
    basis = mat3(MODEL_MATRIX)/length(MODEL_MATRIX[0].xyz);
}

// In units of one equatorial radius, the exact surface is
// rho² = (1-h²)(1+k h)². Bracket the far wall with a cylinder and
// the two poles. The free sphere needs no iteration at all.
vec4 exit_drop(vec3 p, vec3 d, vec3 profile) {
    if (abs(profile.y-1.0)+abs(profile.z)<0.001) {
        float t = max(0.0,-2.0*dot(d,p));
        return vec4(normalize(p+d*t),t);
    }
    float z = dot(p,pole);
    float dz = dot(d,pole);
    vec3 side = d-pole*dz;
    vec3 point = p-pole*z;
    float plane = (profile.y-z*sign(dz))/max(0.00001,abs(dz));
    float cyl = 2.45/max(length(side),0.0001);
    float hi = max(0.0,min(plane,cyl));
    float lo = 0.0;
    for (int k=0;k<10;k++) {
        float t = (lo+hi)*0.5;
        float h = (z+dz*t)/profile.y;
        vec3 q = point+side*t;
        float r = 1.0+h*profile.z;
        if (dot(q,q)>(1.0-h*h)*r*r) hi=t;
        else lo=t;
    }
    return vec4(gradient(p+d*hi,pole,profile),hi);
}

vec3 vesicle(vec3 light, vec3 p, vec3 d, float reach, vec3 at, float size, vec3 sigma) {
    float t = dot(at-p,d);
    if (t<=0.0 || t>=reach) return light;
    vec3 rel = p+d*t-at;
    float r2 = dot(rel,rel)/(size*size);
    if (r2>1.0) return light;
    vec3 wall = rel/size-d*sqrt(max(0.0,1.0-r2));
    vec3 mirror = light_field(basis*reflect(d,wall),0.13)*exp(-sigma*t);
    return mix(light,mirror,0.34+0.64*r2);
}

void fragment() {
    vec3 p = (place-center)/shape.x;
    vec3 profile = vec3(1.0,shape.y/shape.x,shape.z);
    vec3 v = normalize(to_camera);
    vec3 n = normalize(outer);
    vec3 spec = light_field(basis*reflect(-v,n),0.026);
    float fresnel = 0.046+0.87*pow(1.0-clamp(dot(v,n),0.0,1.0),5.0);
    vec3 d = refract(-v,n,1.0/1.495);
    vec4 hit = exit_drop(p,d,profile);
    vec3 q = p+d*hit.w;
    vec3 fold = reflect(d,hit.xyz);
    float t = hit.w;
    float incidence = dot(d,hit.xyz);
    vec3 escaped = refract(d,-hit.xyz,1.495);
    float strength = 1.0;
    if (incidence<0.7434) {
        vec4 again = exit_drop(q,fold,profile);
        q += fold*again.w;
        t += again.w;
        if (dot(fold,again.xyz)<0.7434) {
            escaped = reflect(fold,again.xyz);
            strength = 0.49;
        } else {
            escaped = refract(fold,-again.xyz,1.495);
        }
    }
    vec3 seen = strength*light_field(basis*escaped,0.061);
    seen /= 1.0+0.54*max(seen.r,max(seen.g,seen.b));
    if (escaped.y<0.0) {
        vec3 a = to_bed*(q*shape.x+center)/stone_size;
        float f;
        vec4 lava = touch(a,to_bed*escaped*3.2/stone_size,max(0.0001,section(a).x),f);
        seen = mix(seen,lava.rgb,lava.w);
    }
    vec3 mid = p+d*hit.w*0.48;
    vec4 flow = texture(field,mid.xz*0.31+vec2(mid.y*0.09,shape.w));
    vec3 sigma = vec3(1.78,0.86,0.30)*tone*(0.57+0.95*flow.b);
    vec3 filter_color = exp(-sigma*t);
    float focus = exp(-15.0*abs(incidence-0.78));
    float light = 0.012+0.081*flow.b+0.171*focus+0.12*flow.a;
    light += 0.055*light_field(basis*fold,0.084).b;
    vec3 liquid = seen*filter_color+vec3(0.063,0.28,0.76)*light*(0.62+0.38*filter_color);
    vec3 inner = pole*(0.21+0.11*shape.w)*profile.y;
    liquid = vesicle(liquid,p,d,hit.w,inner,0.12,sigma);
    liquid = vesicle(liquid,p,d,hit.w,inner+vec3(0.26,0.22,0.19),0.056,sigma);
    ALBEDO = mix(liquid,spec/(1.0+spec*0.76),fresnel);
}
