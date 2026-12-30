shader_type spatial;
render_mode unshaded, cull_back;

#define CELESTINE_BREATH
uniform float phase;
uniform vec2 spans[5]; // centre height and reciprocal half span
varying flat vec2 flex_span;
uniform vec4 sheets[5];
varying flat vec4 sheet;

#include "res://shaders/astra/celestine_tablet.gdshaderinc"

// Before the seam opens and after it closes the parent wedge applies.
vec4 end_cut(vec3 p, vec3 d) {
    vec4 hit = escape(p,d);
    float edge = d.x<0.0 ? p.x-sheet.x : sheet.y-p.x;
    float t = max(0.0,edge)/max(0.000001,abs(d.x));
    if (t<hit.w && abs(d.x)>0.000001) return vec4(sign(d.x),0.0,0.0,t);
    return hit;
}

// A moving plane in the section has equation n.(xz - s*(1-u^2)) = k.
// Substituting a ray leaves a quadratic. Only the outgoing root counts.
// Its gradient gives the normal for the second, reflected segment too.
void bent_wall(inout vec4 hit, vec3 p, vec3 d, vec2 n, float k, float u, float rate) {
    float shift = dot(n,sheet.zw);
    float c = min(0.0,dot(n,p.xz)-k-shift*(1.0-u*u));
    float b = dot(n,d.xz)*0.5+shift*u*rate;
    float a = shift*rate*rate;
    float disc = b*b-a*c;
    if (disc<=0.0 || (b<0.0 && a<=0.0)) return;
    float t = b<0.0 ? (sqrt(disc)-b)/max(a,0.0000001) : -c/max(b+sqrt(disc),0.0000001);
    if (t<hit.w) {
        float slope = 2.0*shift*(u+t*rate)*flex_span.y;
        hit = vec4(n.x,slope,n.y,t);
    }
}

vec4 bowed_exit(vec3 p, vec3 d) {
    if (sheet.x<=-1.0 && sheet.y>=1.0) return escape(p,d);
    if (dot(sheet.zw,sheet.zw)<0.00001) return end_cut(p,d);
    float u = (p.y-flex_span.x)*flex_span.y;
    float rate = d.y*flex_span.y;
    float start = 0.0;
    if (abs(u)>=1.0) {
        vec4 cap = end_cut(p,d);
        if (u*rate>=0.0) return cap;
        start = (sign(u)-u)/rate;
        if (cap.w<=start) return cap;
        p += d*start;
        u = sign(u);
    }
    float end = (1.0-sign(rate)*u)/max(abs(rate),0.0000001);
    vec4 hit = vec4(0.0,0.0,0.0,end);
    bent_wall(hit,p,d,vec2(-1,0),-sheet.x,u,rate);
    bent_wall(hit,p,d,vec2(1,0),sheet.y,u,rate);
    bent_wall(hit,p,d,vec2(0,-1),habit.y,u,rate);
    bent_wall(hit,p,d,vec2(0,1),habit.y,u,rate);
    float bevel = 1.0+habit.y-min(1.0,habit.y)*(0.14+0.28*crystal_grain.r);
    if (sheet.y>bevel-habit.y) {
        bent_wall(hit,p,d,vec2(1,1),bevel,u,rate);
        bent_wall(hit,p,d,vec2(1,-1),bevel,u,rate);
    }
    if (sheet.x<habit.y-bevel) {
        bent_wall(hit,p,d,vec2(-1,1),bevel,u,rate);
        bent_wall(hit,p,d,vec2(-1,-1),bevel,u,rate);
    }
    if (hit.w>=end) {
        hit = end_cut(p+d*end,d);
        hit.w += end;
    }
    return vec4(normalize(hit.xyz),start+hit.w);
}

vec3 relaxed(vec3 p) {
    float u = (p.y-flex_span.x)*flex_span.y;
    p.xz -= sheet.zw*max(0.0,1.0-u*u);
    return p;
}

float bowed_edge(vec3 p) {
    if (sheet.x<=-1.0 && sheet.y>=1.0) return second_edge(p);
    p = relaxed(p);
    float gap = min(p.x-sheet.x,sheet.y-p.x);
    if (gap<0.0001) {
        if (abs(p.x)>=0.9999) return second_edge(p);
        return min(habit.y-abs(p.z),cell.w-abs(p.y)-habit.z*(abs(p.x)-habit.w));
    }
    return min(second_edge(p),gap);
}

// Estimate the exposure of each slit at the entry point, then intersect
// the outgoing ray with local tangent slabs of the neighbouring leaves.
// The parent itself was excluded by surroundings(), as on a solid table.
void slits(vec3 p, vec3 origin, vec3 ray, float lod, inout float light, inout vec4 back) {
    float gap = 4.0;
    float nearest = 3.0;
    float chord = 0.0;
    for (int j=0;j<5;j++) {
        vec4 cut = sheets[j];
        if (cut.x==cut.y || abs(cut.x-sheet.x)<0.001) continue;
        vec2 arc = spans[j];
        float u = (p.y-arc.x)*arc.y;
        vec2 shift = gill(j,TIME);
        vec2 side = p.xz-shift*max(0.0,1.0-u*u);
        float sep = max(cut.x-side.x,side.x-cut.y);
        gap = min(gap,max(sep,abs(side.y)-habit.y));
        u = (origin.y-arc.x)*arc.y;
        vec3 q = origin;
        q.xz -= shift*max(0.0,1.0-u*u);
        q.x -= (cut.x+cut.y)*0.5;
        vec3 dir = ray;
        if (abs(u)<1.0) dir.xz += shift*(2.0*u*arc.y*ray.y);
        vec2 interval = box_range(q,dir,vec3((cut.y-cut.x)*0.5,cell.w,habit.y));
        float start = max(0.0,interval.x);
        if (interval.y<=start || start>=nearest) continue;
        nearest = start;
        chord = interval.y-start;
    }
    float opened = smoothstep(0.008,0.54,gap);
    float sealing = smoothstep(0.68,0.98,abs((p.y-flex_span.x)*flex_span.y));
    light *= mix(0.43+0.57*opened,1.0,sealing);
    if (chord>0.0) {
        vec3 q = origin+ray*nearest;
        vec4 fog = textureLod(cloud,0.42*q.xy+q.z*0.17,lod+0.88);
        vec3 tint = exp2(-colour_loss*chord*2.9);
        vec3 shade = (0.021+fog.r*0.24+fog.b*0.31)*tint+vec3(0.007,0.026,0.079);
        float coverage = smoothstep(0.0,0.089,chord)*(1.0-smoothstep(0.68,1.74,nearest));
        back = mix(back,vec4(shade,0.97),coverage);
    }
}

vec3 inclusion(vec3 p, vec3 d, float dist, float px, float lod, float id, vec3 core) {
    return id<0.5 ? core*exp2(-vec3(0.38,0.16,0.021)*dist) : core;
}

// On the cut wall most of the studio is screened by the next blade.
// Only small polished patches along the lip see the white bank directly.
vec3 cut_reflection(vec3 coat, vec3 p, vec3 n, float px) {
    float x = n.x<0.0 ? sheet.x : sheet.y;
    if (abs(x)>0.999 || abs(n.x)<0.24) return coat;
    float wall = 1.0-smoothstep(0.002,0.019,abs(p.x-x));
    vec4 salt = textureLod(cloud,p.zy*vec2(0.67,0.38)+x,clamp(log2(px*315.0),0.0,5.3));
    float patch = smoothstep(0.53,0.93,salt.a+0.29*salt.b);
    vec3 other = PEARL*exp2(-colour_loss*(1.34-salt.r))*(0.099+0.26*salt.r+0.56*salt.b);
    return mix(coat,other+coat*vec3(0.08,0.14,0.23)*(0.31+1.48*patch),wall);
}

// Keep the ordinary studio, rock intersections and coat. Only substitute
// the two boundary queries for the bent glass.
#define escape bowed_exit
#define second_edge bowed_edge
#include "res://shaders/astra/celestine_light.gdshaderinc"
