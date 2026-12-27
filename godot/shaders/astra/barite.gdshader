shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D shape_map : filter_nearest, repeat_disable;
uniform sampler2D satin : filter_linear_mipmap, repeat_enable;
uniform vec3 dye;
uniform float phase;
uniform int nearby;
uniform vec4 pivots[12];
uniform vec4 spins[12];
uniform vec4 bounds[12];
uniform vec4 profiles[12];

varying flat vec3 radii;
varying flat vec4 cuts;
varying flat vec4 profile;
varying flat vec4 spin;
varying flat mat3 pose;
varying flat vec4 scar0;
varying flat vec4 scar1;
varying flat vec4 scar2;
varying vec3 site;
varying vec4 cell;

#include "res://shaders/astra/barite_ray.gdshaderinc"

const float INDEX = 1.64;
const vec3 PEARL = vec3(0.94,0.96,1.0);

void vertex() {
    int id = int(round(CUSTOM0.w));
    radii = texelFetch(shape_map,ivec2(0,id),0).xyz;
    cuts = texelFetch(shape_map,ivec2(1,id),0);
    profile = texelFetch(shape_map,ivec2(2,id),0);
    scar0 = texelFetch(shape_map,ivec2(5,id),0);
    scar1 = texelFetch(shape_map,ivec2(6,id),0);
    scar2 = texelFetch(shape_map,ivec2(7,id),0);
    spin = CUSTOM1;
    site = VERTEX;
    cell = CUSTOM0;
    mat3 m = mat3(MODELVIEW_MATRIX);
    pose = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

// Warm high bank, long cool window on the right, and their flags.
// The direction includes the finite distance to the lamp. This lets
// the edge of a reflected bank travel across a wide basal face.
float panel(vec3 r, vec3 axis, vec3 across, vec2 span, float blur) {
    vec2 w = abs(vec2(dot(r,across),dot(r,cross(axis,across))));
    vec2 k = 1.0-smoothstep(span,span+blur,w);
    return k.x*k.y*smoothstep(0.38,0.82,dot(r,axis));
}

vec3 room(vec3 r, float rough) {
    float warm = panel(r,vec3(-0.65,0.54,0.535),vec3(0.635,0,0.772),vec2(0.12,0.39),0.065+rough);
    float cold = panel(r,vec3(0.86,0.19,0.474),vec3(0.484,0,-0.875),vec2(0.065,0.55),0.041+rough);
    float high = panel(r,vec3(0.14,0.93,-0.34),vec3(0.921,0,0.386),vec2(0.56,0.095),0.052+rough);
    float rim = panel(r,vec3(-0.42,-0.24,-0.875),vec3(-0.90,0,0.434),vec2(0.062,0.42),0.058+rough);
    float silk = smoothstep(-0.13,0.92,r.y-0.18*r.x);
    float flags = 1.0-0.71*smoothstep(0.10,0.42,-r.y);
    vec3 fill = vec3(0.76,0.88,1.0)*(0.033+0.86*silk)*flags;
    return fill+(vec3(1,0.87,0.72)*(warm*9.8+rim*3.1)
              +vec3(0.69,0.90,1.0)*(cold*8.6+high*5.7))*(1.0-rough);
}

vec3 in_view(vec3 v) {
    return pose*spin_by(spin,v);
}

void fragment() {
    int id = int(round(cell.w));
    vec3 p = cell.xyz;
    vec3 view = spin_by(undo(spin),transpose(pose)*VIEW);
    vec3 flat_n = normalize(spin_by(undo(spin),transpose(pose)*NORMAL));
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    float lod = clamp(log2(pixel*437.0),0.0,5.25);
    float seed = COLOR.r;
    float haze = COLOR.g;
    float wear = COLOR.b;
    float broken = 1.0-step(0.35,abs(UV.x-2.0));
    float lip = step(2.5,UV.x);
    float bevel = step(0.5,UV.x);
    vec2 tex = p.xy+p.z*vec2(0.77,-0.59);
    if (abs(flat_n.z)<0.37) {
        tex = abs(flat_n.y)>0.88 ? p.xz : vec2(p.z,p.y+0.36*p.x);
    }
    vec4 skin = textureLod(satin,tex*0.68+vec2(seed,phase),lod);
    vec4 wav = textureLod(satin,tex*0.214-seed,lod*0.38);
    vec2 ripple = (skin.rg-0.5)*(0.052+0.17*wear+0.35*broken)+(wav.rg-0.5)*0.073;
    ripple += p.xy/radii.xy*(0.002+0.014*wear)*(seed-0.45);
    vec3 n = normalize(flat_n+vec3(ripple,0.54*ripple.x));
    vec3 d = refract(-view,n,1.0/INDEX);
    vec4 hit = leave(p,d);
    vec3 back = p+hit.w*d;
    vec3 reflection = reflect(d,hit.xyz);
    vec3 final_d = d;
    vec3 exit_n = hit.xyz;
    vec3 end = back;
    float distance_in = hit.w;
    float turn = 0.0;
    if (dot(d,hit.xyz)<0.793) {
        turn = 1.0;
        vec4 again = leave(back-0.00006*hit.xyz,reflection);
        distance_in += again.w;
        exit_n = again.xyz;
        end += again.w*reflection;
        final_d = reflection;
    }
    vec3 outside = refract(final_d,-exit_n,INDEX);
    bool trapped = dot(outside,outside)<0.001;
    if (trapped) outside = reflect(final_d,exit_n);

    vec3 exit_site = site + spin_by(spin,end-p);
    float contact = 0.0;
    vec4 behind = through(exit_site,spin_by(spin,outside),id,contact);
    vec3 sky = normalize(in_view(outside)+0.34*pose*exit_site);
    vec3 inward = normalize(in_view(reflection)+0.32*pose*site);
    vec3 wall = in_view(hit.xyz);
    float light = clamp(0.49+0.32*wall.y-0.21*wall.x+0.22*sky.y,0.04,1.0);
    vec3 incidence = normalize(in_view(reflect(-view,n))+0.38*pose*site);

    vec3 mid = p+0.53*hit.w*d;
    vec4 cloud = textureLod(satin,(mid.xy+mid.z*vec2(-0.52,0.97))*0.54+seed,lod+0.3);
    vec4 veil = textureLod(satin,vec2(back.x+0.52*back.z,back.y-0.32*back.z)*0.92-seed,lod+0.6);
    float layer = mid.y/radii.y;
    float frost = smoothstep(0.49,0.91,cloud.b+0.31*(veil.b-0.47));
    float foot = 1.0-smoothstep(-1.0,-0.24,layer+0.29*(cloud.b-0.5));
    float path = min(3.0,distance_in)*(0.82+0.48*seed+0.48*(cloud.b-0.52));
    vec3 absorption = dye*(1.18+0.28*frost+0.36*foot);
    vec3 pass = exp2(-absorption*path);
    float flash = (0.25+0.75*light)*pow(max(0.0,1.0-abs(hit.z)),2.0);
    vec3 incoming = PEARL*(0.035+0.23*light+0.085*veil.b+0.13*flash);
    incoming += room(sky,0.083)*(0.19+0.094*turn);
    incoming += room(inward,0.038)*(0.069+0.17*turn);
    if (trapped) incoming *= 0.32+0.64*light;
    vec3 body = pass*mix(incoming,behind.rgb,behind.a);
    float scattering = 1.0-exp2(-path*(0.09+0.63*haze+1.93*foot+frost*(0.28+3.1*haze)));
    vec3 milk = PEARL*(0.087+0.25*light+0.22*cloud.b+0.28*frost);
    body = mix(body,milk*mix(vec3(1.0),sqrt(pass),0.64),scattering*0.89);
    body += sqrt(pass)*(0.014+0.063*turn+0.08*flash);
    body += PEARL*path*(0.065+0.28*haze)*cloud.a;
    body /= 1.0+0.31*big3(body);

    float grazing = pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 spec = room(incidence,0.012+wear*0.073+0.18*broken)*(0.059+0.29*grazing);
    spec += PEARL*(grazing*0.14+(lip*0.27+bevel*0.092)*(0.55+0.45*incidence.y));
    float chalk = skin.a*(0.025+0.16*wear)+broken*(0.31+skin.b*0.32);
    body = mix(body,PEARL*(0.09+0.52*light+0.32*skin.b),chalk);
    ALBEDO = body*(1.0-0.57*contact)+spec*(1.0-0.53*chalk-0.32*contact);
}
