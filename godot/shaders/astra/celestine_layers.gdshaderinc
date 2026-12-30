uniform int deposit = 0;
uniform float phase;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D iris_detail : repeat_enable, filter_linear_mipmap;
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/phantom.gdshaderinc"
#include "res://shaders/astra/common/rutile.gdshaderinc"
#include "res://shaders/astra/common/iris_veil.gdshaderinc"
#include "res://shaders/astra/common/enhydro.gdshaderinc"

// Intersection length up to a fossil roof of the crystal. Subtract
// neighbouring ages for the exact amount of colour crossed by the ray.
float age_depth(vec3 start, vec3 inv, float top, float dist) {
    vec3 reach = clamp((top-start)*inv,0.0,dist);
    vec3 side = step(vec3(0),inv);
    return max(0.0,lo(mix(vec3(dist),reach,side))-hi(mix(reach,vec3(0),side)));
}

vec3 tide(vec3 p, vec3 d, float dist, float px, float lod, vec3 base) {
    float h = cell.w;
    float s = crystal_grain.r;
    float k = habit.z*(0.77+0.38*phase);
    vec2 span = box_range(p,d,vec3(0.82+0.09*s,h,habit.y*(0.74+0.13*s)));
    float start_t = max(0.0,span.x);
    dist = min(dist,span.y)-start_t;
    if (dist<=0.0) return base;
    p += d*start_t;
    vec3 point = p+dist*d*0.51;
    vec4 salt = textureLod(cloud,point.xy*0.47+point.z*vec2(-0.41,0.23)-s,lod+0.26);
    float tilt = (phase-0.5)*0.17+0.044;
    vec3 start = p.y+tilt*p.z+vec3(k,-k,0)*(p.x+(phase-0.5)*0.24);
    start.z += habit.w*k+0.14*(s-0.5);
    vec3 inv = reciprocal(d.y+tilt*d.z+vec3(k,-k,0)*d.x);
    float peak = h*(0.49+0.23*phase+0.29*(s-0.5))+0.072*(salt.r-0.5);
    float step_h = (0.117+0.146*s)*h+0.12*salt.a;
    float aa = clamp(0.013*h+0.38*px,0.017,0.079);
    float above = age_depth(start,inv,peak+aa,dist);
    float top = age_depth(start,inv,peak,dist);
    float under = age_depth(start,inv,peak-step_h,dist);
    float older = age_depth(start,inv,peak-step_h-aa*2.2,dist);
    float prior = age_depth(start,inv,peak-step_h*1.39,dist);
    float old = age_depth(start,inv,peak-step_h*1.71,dist);
    float pigment = max(0.0,top-under)+0.79*max(0.0,prior-old);
    float layer = 1.0-exp2(-3.1*pigment*(0.44+salt.r));
    vec3 ink = exp2(-vec3(3.63,1.93,0.38)*pigment);
    vec3 ultramarine = base*ink+vec3(0.002,0.051,0.18)*(0.16+salt.r);
    // The smoke and milky base follow the same growth coordinate as the
    // old pair of blue roof bands. Keep their exact refracted lengths.
    vec3 zone_dye = vec3(0);
    float level = 0.34+0.38*(point.y+abs(point.x)*k)/h;
    float milk = growth_zones(level,salt.g,phase,vec3(3.21,1.39,0.07),
            vec3(0.39,0.15,0.0),zone_dye);
    vec3 blue = mix(base,ultramarine,layer)*exp2(-zone_dye*dist);
    vec3 out_color = mix(blue,PEARL*(0.17+0.36*salt.g),milk*0.49);
    float edge = max(0.0,above-top)+max(0.0,under-older);
    float white = 1.0-exp2(-edge*4.8);
    vec3 frost = mix(PEARL,vec3(0.31,0.64,1.0),salt.a)*(0.32+0.73*salt.g);
    vec3 strata = mix(out_color,frost,white*(0.13+0.39*salt.r));
    vec3 transmission = exp2(-colour_loss*start_t*0.53);
    return mix(base,strata*transmission,0.91*smoothstep(0.0,0.08+px,dist));
}

// Seven finite pockets of suspended milk. Work in a slanted growth
// frame and clip every chord, even on a side face or an exposed chip.
vec3 cloud_sea(vec3 p, vec3 d, float dist, float lod, vec3 base) {
    float h = cell.w;
    float t = habit.y;
    float skew = (phase-0.5)*0.43;
    vec3 rate = vec3(phase>0.5 ? 1.0 : -1.0,1.0/min(h,1.92),1.0/t);
    vec3 a = (p-vec3(0,h*(0.064+0.12*crystal_grain.r),0))*rate;
    vec3 b = d*rate;
    a.y += skew*a.x;
    b.y += skew*b.x;
    float mass = 0.0;
    vec4 colour = vec4(0.0);
    for (int j=0;j<7;j++) {
        vec3 c = vec3(-0.27,0.0,-0.26);
        vec3 radius = vec3(0.69,0.124,0.46);
        if (j==1) { c = vec3(-0.52,0.11,-0.18); radius = vec3(0.31,0.163,0.34); }
        if (j==2) { c = vec3(-0.219,0.155,-0.13); radius = vec3(0.33,0.193,0.39); }
        if (j==3) { c = vec3(0.073,0.078,-0.16); radius = vec3(0.23,0.153,0.28); }
        if (j==4) { c = vec3(0.38,-0.19,0.33); radius = vec3(0.566,0.104,0.36); }
        if (j==5) { c = vec3(0.514,-0.095,0.39); radius = vec3(0.24,0.137,0.29); }
        if (j==6) { c = vec3(0.419,0.353,-0.54); radius = vec3(0.41,0.048,0.21); }
        c.x += 0.23*(crystal_grain.r-0.5);
        c.y += 0.068*fract(float(j)*phase*7.7);
        vec3 u = (a-c)/radius;
        vec3 v = b/radius;
        float speed = dot(v,v);
        float centre = -dot(u,v)/speed;
        vec3 offset = u+centre*v;
        float r2 = dot(offset,offset);
        if (r2>=1.72) continue;
        vec3 m = a+centre*b;
        vec2 uv = vec2(m.x+m.z*0.31,m.y*1.52-m.z*0.23);
        vec4 salt = textureLod(cloud,uv*0.69+phase,lod+0.95);
        float edge = 0.87+0.91*(salt.r-0.41)+0.26*(salt.b-0.13);
        float half_path = sqrt(max(0.0,edge*edge-r2)/speed);
        float first = max(0.0,centre-half_path);
        float path = min(dist,centre+half_path)-first;
        if (path<=0.0) continue;
        float lit = smoothstep(-0.54,0.87,offset.y+0.21*offset.x+0.77*(salt.a-0.3));
        float haze = (1.2+5.1*salt.r+2.6*salt.b)*path/t;
        float gleam = smoothstep(0.33,1.27,r2+salt.g*0.32)*lit;
        vec3 pearl = mix(vec3(0.068,0.18,0.38),vec3(1.13,1.12,1.04),lit);
        pearl += vec3(1.26,0.85,0.47)*gleam;
        vec3 tint = exp2(-colour_loss*first*0.71);
        mass += haze;
        colour += vec4(pearl*tint,1.0)*(haze*exp2(-first*3.1));
    }
    return mix(base,colour.rgb/max(0.0001,colour.a),0.94*(1.0-exp2(-mass)));
}

// Intersect a smaller, earlier tablet with the same four roof planes.
// Work on the actual chord, including when a chip exposes a part of it.
vec4 old_roof(vec3 q, float depth, vec3 span, float lod) {
    float gap = span.y-abs(q.y)-habit.z*max(0.0,abs(q.x)-habit.w*span.x);
    float rim = min(span.x-abs(q.x),span.z-abs(q.z));
    vec3 dust = textureLod(veils,q.xy*vec2(0.43,0.36)+q.z*0.21+phase,lod+0.51).rgb;
    vec4 skin = phantom_layer(span.y-q.y,max(0.0,gap),rim,dust,vec3(0.86,1.16,1.27),span.y*0.63);
    skin.rgb *= exp2(-colour_loss*depth*0.38);
    skin.a *= smoothstep(-0.02,0.095,depth);
    return skin;
}

vec3 phantom(vec3 p, vec3 d, float dist, float lod, vec3 base) {
    vec3 span = vec3(1,cell.w,habit.y)*(0.59+0.13*phase);
    vec3 q = p-vec3((phase-0.5)*0.14,-0.069*cell.w,0);
    vec2 cuts = box_range(q,d,span);
    vec2 roof = vec2(habit.z,-habit.z);
    vec2 start = q.y+roof*q.x;
    vec2 rate = d.y+roof*d.x;
    vec2 inv = (2.0*step(vec2(0),rate)-1.0)/max(abs(rate),vec2(0.00001));
    vec2 mid = -start*inv;
    vec2 size = (span.y+habit.z*habit.w*span.x)*abs(inv);
    float first = max(0.0,max(cuts.x,max(mid.x-size.x,mid.y-size.y)));
    float last = min(dist,min(cuts.y,min(mid.x+size.x,mid.y+size.y)));
    if (last<=first) return base;
    vec4 a = old_roof(q+d*first,first,span,lod);
    vec4 b = old_roof(q+d*last,last,span,lod);
    vec4 shell = phantom_pair(a,b,last-first);
    return mix(base,shell.rgb,shell.a*0.91);
}
