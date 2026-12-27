// Six opposite pairs and two chip planes in the crystal's true frame.
// Plane normals are scaled by inverse support in the paired sets.
uniform int site_count;
uniform bool free_crystal = false;
uniform vec4 sites[64];
uniform vec4 spins[64];
uniform vec4 planes[512];

mat3 half_set(int j) {
    return mat3(planes[j].xyz,planes[j+1].xyz,planes[j+2].xyz);
}

void hit_set(vec3 p, vec3 d, mat3 m, inout vec4 hit) {
    vec3 rate = d*m;
    vec3 dist = (1.0-sign(rate)*(p*m))/max(abs(rate),vec3(0.00001));
    float t = lo(dist);
    if (t<hit.w) {
        vec3 n = dist.x<=t ? m[0]*sign(rate.x) : (dist.y<=t ? m[1]*sign(rate.y) : m[2]*sign(rate.z));
        hit = vec4(n,t);
    }
}

void hit_chip(vec3 p, vec3 d, vec4 cut, inout vec4 hit) {
    float rate = dot(d,cut.xyz);
    float h = cut.w-dot(p,cut.xyz);
    if (rate>0.00001 && h<hit.w*rate) hit = vec4(cut.xyz,h/rate);
}

vec4 last_face(vec3 p, vec3 d, int j, mat3 a, mat3 b) {
    vec4 hit = vec4(d,12.0);
    hit_set(p,d,a,hit);
    hit_set(p,d,b,hit);
    hit_chip(p,d,planes[j+6],hit);
    hit_chip(p,d,planes[j+7],hit);
    return vec4(normalize(hit.xyz),max(0.0001,hit.w));
}

vec2 ray_span(vec3 p, vec3 d, mat3 m, float r) {
    vec3 inv = reciprocal(d*m);
    vec3 c = -(p*m)*inv;
    vec3 ext = abs(inv)*r;
    return vec2(hi(c-ext),lo(c+ext));
}

vec2 volume_span(vec3 p, vec3 d, mat3 a, mat3 b, float r) {
    vec2 h = ray_span(p,d,a,r);
    vec2 s = ray_span(p,d,b,r);
    return vec2(max(h.x,s.x),min(h.y,s.y));
}

float inside(vec2 span, float t) {
    return max(0.0,min(t,span.y)-max(0.0,span.x));
}

// Descend from the current point to the bed. The third coordinate is
// the horizontal raster's facet value on the transmitted image.
vec2 floor_hit(vec3 p, vec3 d, float limit) {
    vec2 miss = vec2(8.0,0.0);
    if (free_crystal || d.y>=-0.0001 || p.y+d.y*limit>0.64) return miss;
    float t = clamp(-p.y/d.y,0.0,limit);
    vec4 bed = terrain(p.xz+d.xz*t);
    if (bed.y< -1.32) return miss;
    float t2 = clamp((bed.y-p.y)/d.y,0.0,limit);
    vec4 other = terrain(p.xz+d.xz*t2);
    float dist = (other.y-p.y)/d.y;
    if (other.y< -1.32 || dist< -0.07 || dist>limit) return miss;
    return vec2(max(0.0001,dist),other.z);
}

// A transmitted ray can see an adjoining crystal. Stop at that
// volume's first chord, without shading the entire scene recursively.
vec4 outside_hit(vec3 p, vec3 ray, int owner, vec3 wine) {
    vec2 floor_v = floor_hit(p,ray,4.0);
    float limit = min(floor_v.x,4.0);
    int which = -1;
    vec3 mid = vec3(0.0);
    float chord = 0.0;
    for (int i=0; i<10; i++) {
        if (i>=site_count) break;
        if (i==owner) continue;
        vec4 ctr = sites[i];
        vec3 arm = p-ctr.xyz;
        vec3 delta = arm+ray*clamp(-dot(arm,ray),0.0,limit);
        float extent = planes[i*8].w;
        if (dot(delta,delta)>extent*extent) continue;
        vec3 a = rotate_by(spins[i],arm)/ctr.w;
        vec3 b = rotate_by(spins[i],ray)/ctr.w;
        vec2 span = volume_span(a,b,half_set(i*8),half_set(i*8+3),1.0);
        span.x = max(0.0,span.x);
        if (span.y<=span.x || span.x>=limit) continue;
        limit = span.x;
        which = i;
        mid = a+b*span.x;
        chord = (span.y-span.x)/ctr.w;
    }
    if (which>=0) {
        mat3 basis = half_set(which*8);
        vec3 coords = mid*basis;
        vec3 facet = normalize(basis*(sign(coords)*smoothstep(vec3(0.74),vec3(1.0),abs(coords)))+0.0001);
        vec4 q = spins[which];
        vec3 n = studio_normal(rotate_by(vec4(-q.xyz,q.w),facet));
        float l = clamp(0.5+dot(n,vec3(-0.31,0.39,-0.23)),0.0,1.0);
        vec3 color = mix(wine,vec3(0.88,0.37,0.32),0.38*smoothstep(0.85,1.0,hi(abs(coords))));
        return vec4(color*(0.041+0.61*l*l),0.97*smoothstep(0.0,0.09,chord));
    }
    if (floor_v.x<4.0) return vec4(beneath(p+ray*floor_v.x,floor_v.y),1.0);
    return vec4(0.0);
}
