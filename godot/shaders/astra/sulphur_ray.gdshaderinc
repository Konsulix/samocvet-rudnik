// The direction of a pair of opposed planes is its reciprocal intercept.
// Test three pairs at once. The stored distance is measured from the front
// in units of a crystal radius, also used to integrate the interior.
void limits(vec3 p, vec3 d, mat3 m, inout vec4 hit) {
    vec3 rate = d*m;
    vec3 t = (vec3(1.0)-sign(rate)*(p*m))/max(abs(rate),vec3(0.00001));
    float t0 = lo(t);
    if (t0<hit.w) {
        vec3 n = t.x<=t0 ? m[0]*sign(rate.x) : (t.y<=t0 ? m[1]*sign(rate.y) : m[2]*sign(rate.z));
        hit = vec4(n,t0);
    }
}

vec4 boundary(vec3 p, vec3 d, vec4 h, vec4 s, mat3 chips) {
    vec4 hit = vec4(d,8.0);
    limits(p,d,mat3(h.xyz,h.xyz*vec3(-1,1,1),h.xyz*vec3(1,1,-1)),hit);
    limits(p,d,mat3(h.xyz*vec3(-1,1,-1),vec3(1,0,h.w),vec3(-1,0,h.w)),hit);
    vec3 x = vec3(s.w*h.x,1.045*h.y,0);
    vec3 z = vec3(0,s.w*h.y,1.075*h.z);
    limits(p,d,mat3(x,vec3(-x.x,x.y,0),z),hit);
    limits(p,d,mat3(vec3(0,z.y,-z.z),vec3(0,s.y,0),vec3(0,0,s.z)),hit);
    float tx = (1.0/s.x-sign(d.x)*p.x)/max(abs(d.x),0.00001);
    if (tx<hit.w) hit = vec4(sign(d.x),0,0,tx);
    vec3 slope = d*chips;
    vec3 cut = mix(vec3(10.0),(1.0-p*chips)/max(slope,vec3(0.0001)),step(vec3(0.0001),slope));
    float v = lo(cut);
    if (v<hit.w) hit = vec4(cut.x<=v ? chips[0] : (cut.y<=v ? chips[1] : chips[2]),v);
    return vec4(normalize(hit.xyz),max(hit.w,0.0001));
}

// Depth of an older, sharper dipyramid on the refracted chord. The second
// sign combination in each pair accounts for the opposite side.
vec2 fossil(vec3 p, vec3 d, float r, float length_in) {
    vec4 u = p.x*vec4(1,1,-1,-1)+vec4(p.y)+p.z*vec4(1,-1,1,-1);
    vec4 v = d.x*vec4(1,1,-1,-1)+vec4(d.y)+d.z*vec4(1,-1,1,-1);
    vec4 mid = -u*sign(v);
    vec4 a = (mid-r)/max(abs(v),vec4(0.0001));
    vec4 b = (mid+r)/max(abs(v),vec4(0.0001));
    return clamp(vec2(max(hi(a.xyz),a.w),min(lo(b.xyz),b.w)),vec2(0.0),vec2(length_in));
}

// A soft, finite light cabinet reflected in a facet. The gaps between
// the panels are as important as the lights in a high-index crystal.
vec3 reflection(vec3 r) {
    vec3 light = bank_light(r);
    float strip = panel(r,vec3(-0.49,0.79,-0.36),vec3(-0.59,0,0.807),vec2(0.38,0.035),0.068);
    float side = panel(r,vec3(-0.77,-0.26,-0.58),vec3(0.60,0,-0.8),vec2(0.027,0.32),0.04);
    float window = panel(r,vec3(0.46,0.77,0.44),vec3(0.69,0,-0.72),vec2(0.25,0.17),0.18);
    return light+vec3(0.94,1.0,1.04)*(7.2*strip+4.4*side+2.7*window);
}

// A resolved feather in the body. Project the fluid sheet and the fine
// fracture onto their own growth plane, then attenuate them at its depth.
vec2 feather(vec3 p, vec3 d, vec3 n, float w, float span, float pitch, vec2 offset, float lod) {
    float q = dot(d,n);
    float t = (w-dot(p,n))*sign(q)/max(0.001,abs(q));
    float fade = smoothstep(0.0,0.054,min(t,span-t))*smoothstep(0.012,0.082,abs(q));
    vec3 v = p+d*clamp(t,0.0,span);
    vec2 uv = vec2(v.x+v.z*0.49,v.y-0.46*v.z);
    vec4 ink = textureLod(fields,uv*vec2(0.24,0.39)*pitch+offset,lod);
    float dust = 0.53*ink.a+0.38*smoothstep(0.41,1.0,ink.b)*(0.28+abs(ink.r-0.5));
    return vec2(dust*fade*(0.62+0.48*ink.b),max(t,0.0));
}
