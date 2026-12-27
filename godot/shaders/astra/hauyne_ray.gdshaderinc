// Work in units of one crystal radius. Heights are paired across opposite
// faces. This keeps a complete convex exit test at four groups of slabs.
uniform vec4 grain_center[32];
uniform vec4 rotation_q[32];
uniform vec4 stretch[32];    // xyz scales, {111} support
uniform vec4 positive[32];   // {110} supports, rounding
uniform vec4 negative[32];   // {1-10} supports, optical depth
uniform vec4 cut[32];        // late fracture
uniform vec4 mates[32];      // indices of the two strongest neighbours
uniform bool damaged = false;
uniform vec4 scar0[32];
uniform vec4 scar1[32];
uniform vec4 scar2[32];
uniform float density = 1.0;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform sampler2D ash_field : repeat_enable, filter_linear_mipmap;

const float INDEX = 1.495;
const float CRITICAL = 0.74336;

vec3 turn(vec4 q, vec3 p) {
    return p + 2.0 * cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

float greatest(vec3 x) {
    return max(x.x,max(x.y,x.z));
}

// Use the full slab description for the narrow contact on the skin and
// a soft circular proxy for the extra blue seen behind another grain.
vec2 overlap(vec3 position, vec3 travel, float span, int j) {
    if (j<0) return vec2(1.0,0.0);
    vec4 next = grain_center[j];
    vec3 delta = position-next.xyz;
    float t = clamp(-dot(travel,delta),0.0,span+0.38*next.w);
    float occlusion = 1.0-smoothstep(0.57,0.97,length(delta+travel*t)/next.w);
    if (dot(delta,delta)>next.w*next.w*2.9) return vec2(1.0,occlusion);
    vec4 q = rotation_q[j];
    vec3 a = turn(vec4(-q.xyz,q.w),delta)/(next.w*stretch[j].xyz);
    float r = max(greatest(abs(a)),dot(abs(a),vec3(1))/stretch[j].w);
    r = max(r,greatest(abs(a+a.yzx)/positive[j].xyz));
    r = max(r,greatest(abs(a-a.yzx)/negative[j].xyz));
    r = max(r,dot(a,cut[j].xyz)/cut[j].w);
    if (damaged) {
        r = max(r,dot(a,scar0[j].xyz)/scar0[j].w);
        r = max(r,dot(a,scar1[j].xyz)/scar1[j].w);
        r = max(r,dot(a,scar2[j].xyz)/scar2[j].w);
    }
    return vec2(smoothstep(0.96,1.19,r),occlusion);
}

vec3 slabs(vec3 p, vec3 d, vec3 limit) {
    return (limit - p*sign(d)) / max(abs(d),vec3(0.00001));
}

vec4 first3(vec3 t, vec3 d) {
    vec3 n = t.x<=min(t.y,t.z) ? vec3(1,0,0) : (t.y<=t.z ? vec3(0,1,0) : vec3(0,0,1));
    return vec4(n*sign(d),min(t.x,min(t.y,t.z)));
}

vec4 body(vec3 p) {
    float a = p.x+p.y+p.z;
    return vec4(a, a - 2.0*p);
}

void clip_plane(vec4 plane, vec3 point, vec3 dir, inout vec4 hit) {
    float speed = dot(plane.xyz,dir);
    if (speed<=0.0001) return;
    float t = (plane.w-dot(point,plane.xyz))/speed;
    if (t<hit.w) hit = vec4(plane.xyz,t);
}

vec4 boundary(vec3 p0, vec3 ray, int i) {
    vec4 shape = stretch[i];
    vec3 p = p0/shape.xyz;
    vec3 d = ray/shape.xyz;
    vec4 hit = first3(slabs(p,d,vec3(1)),d);
    vec3 diag = d+d.yzx;
    vec4 cross_a = first3(slabs(p+p.yzx,diag,positive[i].xyz),diag);
    if (cross_a.w<hit.w) {
        hit = vec4(cross_a.xyz+cross_a.zxy,cross_a.w);
    }
    diag = d-d.yzx;
    vec4 cross_b = first3(slabs(p-p.yzx,diag,negative[i].xyz),diag);
    if (cross_b.w<hit.w) {
        hit = vec4(cross_b.xyz-cross_b.zxy,cross_b.w);
    }
    vec4 w = body(d);
    vec4 t = (vec4(shape.w)-sign(w)*body(p))/max(abs(w),vec4(0.00001));
    float l = min(min(t.x,t.y),min(t.z,t.w));
    if (l<hit.w) {
        vec4 b = (t.x==l ? vec4(1,0,0,0) : (t.y==l ? vec4(0,1,0,0) :
            (t.z==l ? vec4(0,0,1,0) : vec4(0,0,0,1))))*sign(w);
        hit = vec4(vec3(dot(b,vec4(1.0)))-2.0*b.yzw,l);
    }
    clip_plane(cut[i],p,d,hit);
    if (damaged) {
        clip_plane(scar0[i],p,d,hit);
        clip_plane(scar1[i],p,d,hit);
        clip_plane(scar2[i],p,d,hit);
    }
    return vec4(normalize(hit.xyz/shape.xyz),max(0.0001,hit.w));
}

float second3(vec3 v) {
    return min(max(v.x,v.y),max(min(v.x,v.y),v.z));
}

// A far edge is where two supports coincide. The front edges are actual
// rolled bevels and catch the same lights as the flat faces.
float ridge(vec3 p, int i) {
    p /= stretch[i].xyz;
    vec3 a = positive[i].xyz-abs(p+p.yzx);
    vec3 b = negative[i].xyz-abs(p-p.yzx);
    vec3 face = vec3(1.0)-abs(p);
    vec4 c = vec4(stretch[i].w)-abs(body(p));
    float cr = min(min(c.x,c.y),min(c.z,c.w));
    float broken = cut[i].w-dot(p,cut[i].xyz);
    if (damaged) {
        broken = min(broken,scar0[i].w-dot(p,scar0[i].xyz));
        broken = min(broken,scar1[i].w-dot(p,scar1[i].xyz));
        broken = min(broken,scar2[i].w-dot(p,scar2[i].xyz));
    }
    vec3 s = min(a,b);
    float sides = min(s.x,min(s.y,s.z));
    float cap = min(min(face.x,min(face.y,face.z)),min(broken,cr));
    return min(second3(s),max(cap,sides));
}
