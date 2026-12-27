// Symmetry of an orthorhombic habit. Each slab represents two opposite
// faces. Project four slab pairs together and recover the exit normal only
// once, at the winning family. p and d here are in specimen-length units.
uniform vec4 fracture[128];
uniform vec3 scar_axis;
uniform vec3 folds;
uniform vec4 incline;
uniform vec4 rise;

float first4(vec4 t) {
    return min(min(t.x,t.y),min(t.z,t.w));
}

vec4 slabs(vec4 gap, vec4 p, vec4 d) {
    return (gap-p*sign(d))/max(abs(d),vec4(0.000001));
}

// Resolve the four bands together. Ignore any plane outside the two
// folds that bound its patch, and take the first forward exit.
vec4 cross_scar(vec3 p,vec3 d,vec4 cut,float side) {
    float u=dot(scar_axis,p);
    float v=dot(scar_axis,d);
    vec4 tilt=side*incline;
    vec4 speed=dot(cut.xyz,d)+tilt*v;
    vec4 dist=cut.w-dot(cut.xyz,p)-side*rise-tilt*u;
    vec4 t=dist/max(speed,vec4(1e-6));
    vec4 x=u+v*t;
    vec4 pass=step(vec4(1e-6),speed)*step(vec4(-0.0001),t);
    pass*=step(vec4(-8.,folds)-0.00001,x)*step(x,vec4(folds,8.)+0.00001);
    t=mix(vec4(32.0),t,pass);
    float near_t=first4(t);
    float pitch=near_t==t.x ? tilt.x : (near_t==t.y ? tilt.y : (near_t==t.z ? tilt.z : tilt.w));
    return vec4(cut.xyz+pitch*scar_axis,near_t);
}

// A signed bound also gives the entrance of a miniature when queried
// in the opposite direction from a point outside the convex prism.
vec4 prism_bound(vec3 start, vec3 ray, int id) {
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
        if (pair && id<2 && i==0) {
            vec4 patch_hit=cross_scar(p,d,cut,id==0 ? 1.0 : -1.0);
            if (patch_hit.w<t) { t=patch_hit.w; n=patch_hit.xyz; }
            continue;
        }
        float v=dot(cut.xyz,d);
        if (v>0.000001) {
            float m=(cut.w-dot(cut.xyz,p))/v;
            if (m<t) { t=m; n=cut.xyz; }
        }
    }
    return vec4(normalize(n*inv+vec3(1e-8)),t);
}

// Exit a drawn octagonal section. For four normals at once solve
// C+B*t+A*t*t >= 0. Choose the root with a negative derivative and use
// the conjugate form where subtracting similar numbers would lose it.
vec4 liquid_exit(vec3 p,vec3 d,vec4 k,vec4 x,vec4 z) {
    vec4 shift=k.z*x+k.w*z;
    vec4 bend=1.0-k.x-shift;
    vec4 a=bend*d.y*d.y;
    vec4 b=(2.0*bend*p.y+k.y)*d.y-x*d.x-z*d.z;
    vec4 c=max(vec4(1e-6),k.x+shift+bend*p.y*p.y+k.y*p.y-x*p.x-z*p.z);
    vec4 det=b*b-4.0*a*c;
    vec4 disc=sqrt(max(det,vec4(0.0)));
    vec4 fall=step(b,vec4(0));
    vec4 allowed=max(fall,step(a,vec4(-1e-8)))*step(vec4(0.0),det);
    // Select before division. Interpolating a useful root with an
    // unbounded one can cancel every significant bit on mobile GPUs.
    vec4 numerator=mix(disc+b,2.0*c,fall);
    vec4 divisor=mix(-2.0*a,disc-b,fall);
    return mix(vec4(32.0),numerator,allowed)/mix(vec4(1.0),max(divisor,vec4(1e-7)),allowed);
}

vec4 draw_bound(vec3 start,vec3 ray,int id) {
    vec3 inv=1.0/radius[id].xyz;
    vec3 p=start*inv;
    vec3 d=ray*inv;
    vec4 k=slopes[id];
    float slope=1.0/corner[id].x;
    vec4 x=vec4(1,0,slope,slope);
    vec4 z=vec4(0,1,slope,-slope);
    vec4 a=liquid_exit(p,d,k,x,z);
    vec4 b=liquid_exit(p,d,k,-x,-z);
    float t=first4(min(a,b));
    float cap=(1.0-p.y*sign(d.y))/max(1e-6,abs(d.y));
    if (cap<t) return vec4(0,sign(d.y),0,max(0.,cap));
    vec4 lead=step(a,vec4(t))-step(b,vec4(t));
    vec2 h=vec2(dot(lead,x),dot(lead,z));
    float dy=2.0*(p.y+t*d.y)*(1.0-k.x-dot(h,k.zw))+k.y;
    return vec4(normalize(vec3(h.x,-dy,h.y)*inv+vec3(1e-8)),max(0.,t));
}

vec4 depart(vec3 start, vec3 ray, int id) {
    if (tide) return draw_bound(start,ray,id);
    vec4 wall=prism_bound(start,ray,id);
    wall.w=max(0.0,wall.w);
    return wall;
}
