// Exact face pairs of the undeformed orthorhombic habit. Coordinates
// are fractions of the three half-axes, distances in half-lengths of b.
uniform bool free_plate = false;
uniform vec4 habit[12];
uniform vec4 scars[48];
uniform sampler2D topography : repeat_disable, filter_linear;

float low3(vec3 s) { return min(s.x,min(s.y,s.z)); }
float low4(vec4 s) { return min(min(s.x,s.y),min(s.z,s.w)); }

vec3 leave3(vec3 p, vec3 d, vec3 cut) {
    return (cut-p*sign(d))/max(abs(d),vec3(0.000001));
}

vec4 sum_planes(vec3 p) {
    return vec4(dot(p,vec3(1.0)))-2.0*vec4(0.0,p);
}

float limit(vec3 p, vec3 d, vec4 h) {
    vec3 a = leave3(p,d,vec3(1.0));
    vec3 b = leave3(p+p.yzx,d+d.yzx,h.xyz);
    vec3 c = leave3(p-p.yzx,d-d.yzx,h.xyz);
    vec4 e = sum_planes(d);
    vec4 f = (h.w-sum_planes(p)*sign(e))/max(abs(e),vec4(0.000001));
    return min(low3(min(a,min(b,c))),low4(f));
}

vec4 leave_crystal(vec3 p, vec3 d, vec3 ratio, int id) {
    vec4 h = habit[id];
    float t = limit(p,d,h);
    vec3 q = p+t*d;
    vec3 u = abs(q);
    vec3 axis = 1.0-u;
    vec3 pair = h.xyz-(u+u.yzx);
    float corner = h.w-dot(u,vec3(1.0));
    vec3 n;
    if (corner<=min(low3(axis),low3(pair))) {
        n = vec3(1.0);
    } else if (low3(axis)<low3(pair)) {
        n = step(axis,vec3(low3(axis)));
    } else {
        vec3 edge = step(pair,vec3(low3(pair)));
        n = edge+edge.zxy;
    }
    n *= sign(q);
    vec4 s = scars[4*id];
    vec4 r = scars[4*id+1];
    float a = dot(s.xyz,d);
    float b = dot(r.xyz,d);
    float ta = (s.w-dot(p,s.xyz))/max(a,0.00001);
    float tb = (r.w-dot(p,r.xyz))/max(b,0.00001);
    if (a>0.00001 && ta<t) { t = ta; n = s.xyz; }
    if (b>0.00001 && tb<t) { t = tb; n = r.xyz; }
    if (scars[4*id+2].w<4.0) {
        for (int j=2; j<4; j++) {
            vec4 cut = scars[4*id+j];
            float speed = dot(cut.xyz,d);
            float dist = (cut.w-dot(cut.xyz,p))/max(speed,0.00001);
            if (speed>0.00001 && dist<t) { t = dist; n = cut.xyz; }
        }
    }
    return vec4(normalize(n*ratio+vec3(1e-8)),max(0.0,t));
}

// Solve against the actual bumpy upper bed. Outside the irregular outline
// the height is zero. Reject a crossing on the wrong side of the prism.
float floor_hit(vec3 site,vec3 ray,float distance) {
    if (free_plate) return 32.0;
    vec3 b = strata*ray;
    if (b.y>=-0.001) return 32.0;
    vec3 a = strata*site;
    float t = clamp((a.y+0.045)/(-b.y),0.0,distance);
    vec2 uv = 0.5+(a.xz+t*b.xz)/(2.52*crop.xy);
    float z = textureLod(topography,uv,0.0).r;
    if (z<0.08) return 32.0;
    float t1 = clamp((a.y+0.721569-z)/(-b.y),0.0,distance);
    vec2 uv1 = 0.5+(a.xz+t1*b.xz)/(2.52*crop.xy);
    float z1 = textureLod(topography,uv1,0.0).r;
    if (z1<0.08) return 32.0;
    return max(0.0,(a.y+0.721569-mix(z,z1,0.74))/(-b.y));
}

vec3 bed_light(vec3 root_p) {
    vec3 p = strata*root_p;
    vec3 q = p*0.54+crop.z;
    vec3 grain = textureLod(ore,q.xz,1.0).rgb;
    vec3 marble = textureLod(vein,vec2(q.x+0.54*q.z,q.y-0.73*q.z-0.15*q.x)*vec2(0.73,1.21),1.0).rgb;
    return stone_color(p,grain,marble,0.0,0.55)*0.62+vec3(0.004);
}

// A ray into open space can meet the bed or another identifiable crystal.
// A sphere rejection precedes the prism and twin-junction intersection.
vec4 scene_hit(vec3 site, vec3 ray, int owner, vec3 extinction) {
    float depth = floor_hit(site,ray,6.0);
    vec4 result = vec4(0.0);
    if (depth<6.0) result = vec4(bed_light(site+depth*ray),1.0);
    for (int i=0; i<12; ++i) {
        vec4 c = centres[i];
        if (c.w<=0.0) break;
        if (i==owner) continue;
        vec3 offset = site-c.xyz;
        vec3 delta = offset+clamp(dot(-offset,ray),0.0,depth)*ray;
        if (dot(delta,delta)>c.w*c.w) continue;
        vec3 d = spin_by(spins[i],ray)/sizes[i].xyz;
        vec3 p = spin_by(spins[i],offset)/sizes[i].xyz;
        float start = max(0.0,-limit(p,-d,habit[i]));
        if (start>=depth) continue;
        float end = limit(p,d,habit[i]);
        if (start>=end) continue;
        depth = start;
        float path = (end-start)/(0.28+0.51*sizes[i].y);
        vec3 back = p+end*d;
        float gain = clamp(0.19+0.18*abs(back.x)+0.12*back.y-0.11*back.z,0.04,0.58);
        vec3 tint = exp2(-extinction*(path+0.31+0.43*sizes[i].w));
        result = vec4(vec3(0.008,0.011,0.013)+gain*tint,1.0);
    }
    return result;
}
