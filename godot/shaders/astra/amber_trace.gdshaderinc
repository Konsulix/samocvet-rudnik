// Work in the inclusion's unit frame. The support points in amber.gd use
// the inverse of this shear so that the tips never grow through the resin.
vec3 warped(vec3 q) {
#ifdef AMBER_BELL
    float fall = min(0.0,q.y-0.32);
    return q + vec3(flex.x,0.0,flex.y) * (fall*fall);
#else
    return q + vec3(flex.x,0.0,flex.y) * (q.y*q.y-0.18);
#endif
}

vec3 to_normal(vec3 n, vec3 q) {
#ifdef AMBER_BELL
    n.y += 2.0*min(0.0,q.y-0.32)*dot(flex,n.xz);
#else
    n.y += 2.0*q.y*dot(flex,n.xz);
#endif
    return normalize(n);
}

vec2 bounds(vec3 o, vec3 d, float limit) {
#ifdef AMBER_BELL
    vec3 box = extent + vec3(abs(flex.x),0.0,abs(flex.y))*2.17;
#else
    vec3 box = extent + vec3(abs(flex.x),0.0,abs(flex.y))*1.16;
#endif
    vec3 inv = mix(vec3(-1),vec3(1),step(vec3(0),d)) / max(abs(d),vec3(0.00001));
    vec3 t0 = (-box-o)*inv;
    vec3 t1 = (box-o)*inv;
    vec3 a = min(t0,t1);
    vec3 b = max(t0,t1);
    return vec2(max(0.0,max(a.x,max(a.y,a.z))),min(limit,min(b.x,min(b.y,b.z))));
}

float footprint(vec3 o, vec3 d) {
    return clamp(length(fwidth(o - d*dot(o,d)))*0.61,0.0006,0.035);
}

// Closest approach includes a subpixel miss, for filtering legs and tips.
float intercept(vec3 o, vec3 d, vec2 span, vec3 dx, out float picked) {
    float nearest = 1.0;
    float t = span.x;
    picked = span.y;
    for (int i=0; i<21; i++) {
        if (t>span.y) { break; }
        float dist = field(0.5+warped(o+d*t)*dx);
        if (dist<nearest) {
            nearest = dist;
            picked = t;
        }
        if (dist<0.00036) { break; }
        t += max(0.007,dist*0.924);
    }
    return nearest;
}
