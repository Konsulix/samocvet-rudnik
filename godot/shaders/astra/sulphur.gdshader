shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform vec4 habit[48];
uniform vec4 trims[48];
uniform vec4 inclusions[48];
uniform vec3 scars[144];
uniform vec4 centers[48];
uniform int count;

varying vec3 site;
varying vec3 cell;
varying flat vec4 spin;
varying flat mat3 frame;
varying float contact;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/sulphur_ray.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m*rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0.xyz;
    spin = CUSTOM1;
    int owner = int(round(UV.x));
    contact = 1.0;
    for (int j=0; j<min(16,count); ++j) {
        if (j==owner) continue;
        vec4 peer = centers[j];
        float f = distance(site,peer.xyz)/peer.w;
        contact = min(contact,0.46+0.54*smoothstep(0.54,1.26,f));
    }
}

vec3 outside(vec3 p, vec3 dir, vec3 exit_normal, float t) {
    vec3 ray = frame*dir;
    vec3 v = normalize(ray + 0.28*studio_normal(p));
    float up = 0.5+0.5*ray.y;
    float light = max(0.0,(frame*exit_normal).y);
    float wall = smoothstep(0.44,0.97,-v.z);
    vec3 sky = mix(vec3(0.05,0.033,0.022),vec3(0.93,1.03,1.13),up*up);
    sky = mix(sky,vec3(0.095,0.073,0.055),wall);
    return sky+reflection(v)*(0.33+0.47*light)+vec3(0.17,0.15,0.09)*light;
}

// Propagate a ray segment towards the observer. Optical density from
// the outer solution and the old growth add even across a reflection.
vec3 infuse(vec3 p, vec3 d, float span, vec4 h, vec4 trait, float lod, float phase,
           vec3 far_light, float illumination, float radius) {
    vec3 mid = p+d*span*0.5;
    vec2 shift = vec2(phase,trait.z);
    vec4 cloud = textureLod(fields,(mid.xy+mid.z*vec2(0.46,-0.43))*0.29+shift,lod+0.34);
    vec2 core = fossil((p-vec3(0.02,0.09,0.03))*h.xyz,d*h.xyz,0.57+0.08*trait.z,span);
    float inside = max(0.0,core.y-core.x);
    float fog = trait.y*(0.37+1.26*cloud.b);
    float syrup = trait.x;
    float length_mm = (span+0.52*inside)*(0.54+0.68*sqrt(radius))*(0.87+0.34*cloud.b);
    vec3 density = vec3(0.31,0.41,4.35)+vec3(0.04,0.92,1.13)*syrup;
    vec3 drop = exp(-density*length_mm);
    float top = smoothstep(-0.86,0.94,(frame*mid).y);
    vec3 sun = mix(vec3(1.08,0.71,0.012),vec3(1.29,1.21,0.055),top);
    sun.g *= 1.0-syrup*0.39;
    sun *= illumination*(0.51+0.88*cloud.b);
    float scatter = 1.0-exp(-(0.34+1.16*fog)*span);
    vec3 body = mix(far_light*drop,sun*sqrt(drop),scatter);
    vec2 dust = feather(p,d,normalize(vec3(0.32,0.38,1.0)),trait.z*0.29-0.21,span,1.0,shift,lod);
    vec2 trail = feather(p,d,normalize(vec3(-0.55,0.92,-0.62)),phase-0.49,span,1.45,shift.yx,lod+0.16);
    vec3 particles = dust.x*exp(-density*dust.y)+trail.x*exp(-density*trail.y);
    body += vec3(1.27,1.12,0.64)*particles*(0.14+2.4*trait.y)*illumination;
    return body;
}

void fragment() {
    mat3 inv = transpose(frame);
    vec3 eye = normalize(inv*VIEW);
    vec3 face = normalize(inv*NORMAL);
    int id = int(round(UV.x));
    vec4 h = habit[id];
    vec4 s = trims[id];
    mat3 chips = mat3(scars[id*3],scars[id*3+1],scars[id*3+2]);
    vec4 trait = inclusions[id];
    float wear = COLOR.g;
    float ridge = smoothstep(0.72,0.9,COLOR.b);
    float scar = 1.0-smoothstep(0.03,0.27,abs(COLOR.b-0.51));
    vec3 u = normalize(cross(face,abs(face.y)<0.975 ? vec3(0,1,0) : vec3(1,0,0)));
    vec3 w = cross(face,u);
    vec2 uv = vec2(dot(cell,u),dot(cell,w));
    vec2 shift = COLOR.ar;
    vec4 marks = texture(fields,uv*vec2(0.44,0.36)+shift);
    vec4 pits = texture(fields,uv*vec2(0.23,0.16)-shift.yx);
    float rough = clamp(0.76*wear+0.42*scar+0.41*pits.a,0.0,1.0);
    vec2 bend = (marks.rg-0.5)*(0.027+0.14*rough*rough) + (pits.rg-0.5)*(0.013+0.064*rough);
    bend += uv*(0.48-COLOR.r)*(0.019+wear*0.078);
    vec3 normal = normalize(face + (u*bend.x+w*bend.y)*smoothstep(0.02,0.28,dot(face,eye)));
    float pixel = max(length(dFdx(cell)),length(dFdy(cell)));
    float lod = clamp(log2(max(0.001,pixel)*205.0),0.0,6.0);
    vec3 ray = refract(-eye,normal,0.548);
    vec3 start = cell*0.987;
    vec4 end = boundary(start,ray,h,s,chips);
    vec3 next = start+end.w*ray;
    vec3 out_dir = refract(ray,-end.xyz,1.825);
    float total_reflection = 1.0-step(0.1,dot(out_dir,out_dir));
    float light = 0.83+0.32*(frame*normal).y+0.19*(frame*normal).z;
    vec3 lamp;
    if (total_reflection>0.5) {
        vec3 inner = reflect(ray,end.xyz);
        vec4 second = boundary(next*0.997,inner,h,s,chips);
        vec3 last = refract(inner,-second.xyz,1.825);
        bool stuck = dot(last,last)<0.1;
        if (stuck) last = reflect(inner,second.xyz);
        vec3 pos = next+second.w*inner;
        lamp = outside(centers[id].xyz+rotate_by(spin,pos*UV.y),last,second.xyz,second.w);
        if (stuck) lamp *= vec3(0.43,0.38,0.18);
        lamp = infuse(next,inner,second.w,h,trait,lod+0.63,COLOR.a,lamp,0.78+0.3*(frame*end.xyz).y,UV.y);
    } else {
        lamp = outside(centers[id].xyz+rotate_by(spin,next*UV.y),out_dir,end.xyz,end.w);
    }
    vec3 body = infuse(start,ray,end.w,h,trait,lod,COLOR.a,lamp,light,UV.y);
    vec3 r = normalize(frame*reflect(-eye,normal)+0.48*studio_normal(site-vec3(0,0.46,0)));
    float fresnel = pow(1.0-clamp(dot(eye,normal),0.0,1.0),5.0);
    vec3 gloss = reflection(r)*(0.087+0.23*fresnel)*(1.0-0.64*rough);
    gloss += vec3(0.86,0.93,1.0)*(0.13*fresnel+ridge*(0.031+0.23*max(0.0,r.y)));
    gloss += (marks.a+0.5*pits.a)*rough*vec3(0.23,0.19,0.15)*(1.0+0.6*r.y);
    ALBEDO = body*contact + gloss*mix(0.48,1.0,contact);
}
