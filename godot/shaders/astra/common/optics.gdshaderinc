// Shared crystal-to-specimen transform and studio banks.
vec3 rotate_by(vec4 q, vec3 v) {
    return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

float hi(vec3 x) { return max(max(x.x,x.y),x.z); }
float lo(vec3 x) { return min(min(x.x,x.y),x.z); }
vec3 reciprocal(vec3 d) {
    return mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), d)) / max(abs(d), vec3(0.00005));
}

#ifndef GEM_OPTICS
// A finite distance gives the long banks of light a footprint on a facet.
float panel(vec3 ray, vec3 axis, vec3 tangent, vec2 size, float blur) {
    vec2 q = abs(vec2(dot(ray,tangent),dot(ray,cross(axis,tangent))));
    vec2 a = 1.0 - smoothstep(size,size+blur,q);
    return a.x*a.y*smoothstep(0.12,0.65,dot(ray,axis));
}

vec3 bank_light(vec3 r) {
    float main = panel(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.081,0.41),0.063);
    float tall = panel(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.049,0.58),0.045);
    float silk = panel(r,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.56,0.076),0.048);
    float fill = smoothstep(0.28,0.82,r.y) + 0.75*smoothstep(0.62,0.92,-r.z);
    return vec3(0.19,0.26,0.38)*(fill + 0.11) + vec3(1.06,0.98,0.81)*(main*8.6)
         + vec3(0.66,0.91,1.05)*(9.3*tall + 5.0*silk);
}

vec3 studio_normal(vec3 v) {
    return frame*rotate_by(vec4(-spin.xyz,spin.w),v);
}

#endif

float sum3(vec3 a) { return dot(a,vec3(1.0)); }
vec3 ends(vec3 p,vec3 d,float k) {
    return (k-p*sign(d))/max(abs(d),vec3(0.00001));
}

// The front and rear of an earlier growth stage are cut by the
// refracted ray. A displaced rhombic core gives neighbouring facets
// different depths of colour, even when both look into the same window.
vec2 inner_span(vec3 p,vec3 d,float r,float limit) {
    vec3 a = p+p.yzx;
    vec3 b = p-p.yzx;
    vec3 da = d+d.yzx;
    vec3 db = d-d.yzx;
    float enter = -lo(min(ends(a,-da,r),ends(b,-db,r)));
    float leave = lo(min(ends(a,da,r),ends(b,db,r)));
    return clamp(vec2(enter,leave),vec2(0.0),vec2(limit));
}
