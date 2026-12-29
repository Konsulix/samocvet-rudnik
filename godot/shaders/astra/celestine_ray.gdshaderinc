// Ray in the local orthorhombic frame. Test nine pairs of opposite
// faces and the unique fracture from the growth mesh. No ray marching.
void slab(inout vec4 hit, vec3 p, vec3 d, vec3 n, float limit) {
    float speed = dot(d,n);
    n *= sign(speed);
    float t = (limit-dot(n,p))/max(abs(speed),0.000001);
    if (t<hit.w) hit = vec4(n,t);
}

vec4 escape(vec3 p, vec3 d) {
    float h = cell.w;
    float t = habit.y;
    float k = habit.z;
    float cap = habit.w;
    float s = crystal_grain.r;
    float steep = min(h*1.05,0.83+0.62*s);
    float base = h+t*(0.74+0.14*s)*steep;
    float skew = (s-0.5)*1.48;
    float bevel = 1.0+t-min(1.0,t)*(0.14+0.28*s);
    vec3 reach = (vec3(1,h,t)-p*sign(d))/max(abs(d),vec3(0.000001));
    vec4 hit = vec4(sign(d.x),0.0,0.0,reach.x);
    if (reach.y<hit.w) hit = vec4(0.0,sign(d.y),0.0,reach.y);
    if (reach.z<hit.w) hit = vec4(0.0,0.0,sign(d.z),reach.z);
    slab(hit,p,d,vec3(1,0,1),bevel);
    slab(hit,p,d,vec3(-1,0,1),bevel);
    slab(hit,p,d,vec3(k,1,0),h+k*cap*(1.0+skew));
    slab(hit,p,d,vec3(-k,1,0),h+k*cap*(1.0-skew));
    slab(hit,p,d,vec3(0,1,steep),base);
    slab(hit,p,d,vec3(0,1,-steep),base);
    float speed = dot(break_plane.xyz,d);
    float stop = (break_plane.w-dot(break_plane.xyz,p))/max(speed,0.000001);
    if (speed>0.0 && stop<hit.w) hit = vec4(break_plane.xyz,stop);
    if (abrasion>0.0) {
        speed = dot(fracture.xyz,d);
        stop = (fracture.w-dot(fracture.xyz,p))/max(speed,0.000001);
        if (speed>0.0 && stop<hit.w) hit = vec4(fracture.xyz,stop);
    }
    return vec4(normalize(hit.xyz),max(0.0,hit.w));
}

float second_edge(vec3 p) {
    // At an exit one distance is zero. The next one traces a rear edge.
    vec3 a = vec3(1,cell.w,habit.y)-abs(p);
    float k = habit.z;
    float skew = habit.w*(crystal_grain.r-0.5)*1.48;
    vec2 b = (cell.w+k*(habit.w+vec2(skew,-skew)))-abs(p.y+vec2(k,-k)*p.x);
    float c = 1.0+habit.y-min(1.0,habit.y)*(0.14+0.28*crystal_grain.r)-abs(p.x)-abs(p.z);
    float e = cell.w-abs(p.y)+(habit.y*(0.74+0.14*crystal_grain.r)-abs(p.z))*min(cell.w*1.05,0.83+0.62*crystal_grain.r);
    float u = min(a.x,a.y);
    float v = min(min(b.x,b.y),c);
    float w = min(break_plane.w-dot(break_plane.xyz,p),fracture.w-dot(fracture.xyz,p));
    float r = min(min(a.z,e),w);
    float m = min(min(max(a.x,a.y),max(b.x,b.y)),max(a.z,e));
    m = min(m,min(max(min(a.z,e),w),max(min(b.x,b.y),c)));
    return min(m,min(max(u,v),max(r,min(u,v))));
}
