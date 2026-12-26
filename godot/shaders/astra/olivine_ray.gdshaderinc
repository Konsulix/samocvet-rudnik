// Symmetry of an orthorhombic habit. Each slab represents two opposite
// faces. Project four slab pairs together and recover the exit normal only
// once, at the winning family. p and d here are in specimen-length units.
uniform vec4 radius[48];
uniform vec4 slopes[48];
uniform vec4 corner[48];
uniform vec4 fracture[96];

float first4(vec4 t) {
    return min(min(t.x,t.y),min(t.z,t.w));
}

vec4 slabs(vec4 gap, vec4 p, vec4 d) {
    return (gap-p*sign(d))/max(abs(d),vec4(0.000001));
}

vec4 depart(vec3 start, vec3 ray, int id) {
    vec3 inv = 1.0/radius[id].xyz;
    vec4 k = slopes[id];
    vec4 c = corner[id];
    vec3 p = start*inv;
    vec3 d = ray*inv;
    vec3 t0 = (1.0-p*sign(d))/max(abs(d),vec3(0.000001));
    float flat_time = min(min(t0.x,t0.y),t0.z);
    vec2 side = (c.x-(p.xx+vec2(p.z,-p.z))*sign(d.xx+vec2(d.z,-d.z)))/
            max(abs(d.xx+vec2(d.z,-d.z)),vec2(0.000001));
    float wall = min(side.x,side.y);
    vec4 a = k.xxyy*vec4(p.x,-p.x,p.z,-p.z);
    vec4 b = k.xxyy*vec4(d.x,-d.x,d.z,-d.z);
    vec4 top = slabs(c.yyzz,p.y+a,d.y+b);
    float ridge = first4(top);
    vec4 g = k.z*vec4(1,1,-1,-1);
    vec4 h = k.w*vec4(1,-1,1,-1);
    float crown = first4(slabs(vec4(c.w),p.y+p.x*g+p.z*h,d.y+d.x*g+d.z*h));
    float t = min(min(flat_time,wall),min(ridge,crown));
    vec3 q = p+t*d;
    vec3 n;
    if (t==flat_time) n=step(t0,vec3(t));
    else if (t==wall) n=vec3(1,0,1);
    else if (t==ridge) n=min(top.x,top.y)<min(top.z,top.w) ? vec3(k.x,1,0) : vec3(0,1,k.y);
    else n=vec3(k.z,1,k.w);
    n*=sign(q);
    for (int i=0; i<2; i++) {
        vec4 cut=fracture[id*2+i];
        float v=dot(cut.xyz,d);
        if (v>0.000001) {
            float m=(cut.w-dot(cut.xyz,p))/v;
            if (m<t) { t=m; n=cut.xyz; }
        }
    }
    return vec4(normalize(n*inv+vec3(1e-8)),max(0.0,t));
}
