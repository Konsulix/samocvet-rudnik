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

// Subtract a stack of four open, tapered diamond prisms. A ray can
// enter a riser, cross a step, or leave through the floor of a recess.
// The normal always points from crystal into air, even in a hollow.
vec4 recess(vec3 p, vec3 d, float iz, vec4 pit, vec4 widths, vec4 levels, vec2 drift_uv, vec4 hit) {
    vec3 scale = vec3(1.0/pit.z,1.0/pit.w,iz);
    vec3 q = (p-vec3(pit.xy,0.0))*scale;
    vec3 v = d*scale;
    vec4 x = vec4(1,1,-1,-1);
    vec4 y = vec4(1,-1,1,-1);
    vec4 proj = q.x*x+q.y*y-q.z*0.22;
    vec4 slope = v.x*x+v.y*y-v.z*0.22;
    vec4 inv = mix(vec4(-1),vec4(1),step(vec4(0.0),slope))/max(abs(slope),vec4(0.00001));
    vec4 outwards = step(vec4(0.0),slope);
    vec4 dr = x*drift_uv.x+y*drift_uv.y;
    float z_inv = (v.z<0.0 ? -1.0 : 1.0)/max(abs(v.z),0.00001);
    for (int k=0; k<4; k++) {
        float start = k==0 ? 1.0 : levels[k-1];
        vec4 center = dr*(1.0-widths[k]-0.22*(1.0-start));
        vec4 t = (widths[k]-0.22*start+center-proj)*inv;
        vec4 a = mix(t,vec4(-100.0),outwards);
        vec4 b = mix(vec4(100.0),t,outwards);
        float floor_t = (levels[k]-q.z)*z_inv;
        float entry = max(hi(a.xyz),a.w);
        float exit_t = min(lo(b.xyz),b.w);
        float near_t = v.z>0.0 ? max(entry,floor_t) : entry;
        float far_t = v.z>0.0 ? exit_t : min(exit_t,floor_t);
        if (near_t<0.00001 || far_t<=near_t || near_t>=hit.w) continue;
        int j = a.x>=entry ? 0 : (a.y>=entry ? 1 : (a.z>=entry ? 2 : 3));
        vec3 n = near_t>entry ? vec3(0,0,1) : normalize(vec3(-x[j],-y[j],0.22)*scale);
        hit = vec4(n,near_t);
    }
    return hit;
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

float chord_length(vec2 interval) {
    return max(0.0,interval.y-interval.x);
}

vec2 stratum(vec2 bounds, vec2 uv, float mid, float width) {
    float inv = (uv.y<0.0 ? -1.0 : 1.0)/max(abs(uv.y),0.0001);
    float t = (mid-uv.x)*inv;
    float v = width*abs(inv);
    return vec2(max(bounds.x,t-v),min(bounds.y,t+v));
}

// Two histories of the mother liquor. The red remnant occupies an old
// dipyramid, the pale vapour two thin beds separated by clear resin.
// Both are clipped to this segment, even when it ends inside the deposit.
vec3 deposit(vec3 p, vec3 d, vec3 h, float span, float lod, vec4 trait, vec3 density,
             vec2 shift, vec3 body, float light) {
    bool hot = trait.w>0.0;
    vec3 u = p*h-vec3(0.044*(trait.z-0.5),-0.084,0.013);
    vec3 v = d*h;
    float r = hot ? 0.315+0.14*trait.z : 0.66+0.084*trait.z;
    vec2 outer = fossil(u,v,r,span);
    float through = chord_length(outer);
    if (through==0.0) return body;
    vec3 at = u+outer.x*v;
    vec3 face = sign(at)*h;
    float sun = 0.52+0.46*max(0.0,dot(frame*normalize(face),vec3(-0.49,0.83,0.26)));
    vec2 uv = (at.xy+at.z*vec2(-0.38,0.47))*vec2(0.36,0.41)+shift.yx;
    vec4 bedded = textureLod(fields,uv,lod);
    float cloud = smoothstep(0.10,0.96,bedded.b+0.31*bedded.a);
    float amount;
    vec3 colour;
    if (hot) {
        float inner = chord_length(fossil(u,v,r-0.09,span));
        float ore = inner*(0.74+0.74*cloud);
        vec3 rear = u+outer.y*v;
        vec3 grain = vec3(cloud,bedded.b,bedded.a);
        vec3 amber = vec3(0.94,0.273,0.009);
        vec4 early = phantom_layer(r-at.y,abs(r-sum3(abs(at))),min(abs(at.x),abs(at.z)),grain,amber,r);
        vec4 late = phantom_layer(r-rear.y,abs(r-sum3(abs(rear))),min(abs(rear.x),abs(rear.z)),grain.brg,amber,r);
        vec4 shell = phantom_pair(early,late,through);
        vec3 dye = exp(-vec3(1.87,8.91,12.0)*ore);
        colour = mix(vec3(0.78,0.22,0.004),vec3(0.18,0.019,0.003),1.0-exp(-4.2*ore));
        colour += vec3(0.43,0.094,0.001)*(bedded.a+0.17*cloud);
        colour *= (sun*0.47+0.52)*(0.62+0.38*light);
        colour += body*dye*vec3(0.68,0.13,0.01);
        colour = mix(colour,shell.rgb*sun,0.48*shell.a*exp(-5.4*ore));
        amount = 1.0-exp(-4.8*ore-2.45*(through-inner)*shell.a);
    } else {
        vec3 axis = vec3(0.11-0.18*trait.z,1.0,0.21*shift.x-0.12);
        vec2 altitude = vec2(dot(axis,u),dot(axis,v));
        float y = trait.z*0.17-0.108+(cloud-0.5)*0.031;
        vec2 one = stratum(outer,altitude,y,0.083+0.033*cloud);
        vec2 two = stratum(outer,altitude,y+0.244,0.036);
        float milk = chord_length(one)+0.87*chord_length(two);
        float halo = chord_length(stratum(outer,altitude,y,0.159));
        if (milk<=0.0) return body;
        outer.x = min(one.x<one.y ? one.x : span,two.x<two.y ? two.x : span);
        // Use the common pair of growth bands on a tilted axis. The
        // actual overlap above keeps even a grazing view in the body.
        float level = (altitude.x+altitude.y*(outer.x+0.5*milk)-y)*0.57+0.47;
        vec3 smoke = vec3(0.0);
        float pale = growth_zones(level,cloud,trait.z,vec3(0.12,0.17,0.29),vec3(0.04,0.14,0.22),smoke);
        colour = mix(vec3(0.71,0.71,0.63)*exp(-smoke),vec3(0.79,0.77,0.59),0.51*pale)*(0.33+0.57*sun)*(0.77+0.43*cloud)*(0.56+0.51*light);
        amount = 0.81*(1.0-exp(-3.78*(milk+0.11*halo)*(0.44+0.85*cloud)));
    }
    vec3 cover = exp(-density*outer.x*(hot ? 1.0 : 0.56));
    return mix(body,colour*cover,amount*abs(trait.w));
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
    if (fade<=0.0) return vec2(0.0);
    vec3 v = p+d*clamp(t,0.0,span);
    vec2 uv = vec2(v.x+v.z*0.49,v.y-0.46*v.z);
    vec4 ink = textureLod(fields,uv*vec2(0.24,0.39)*pitch+offset,lod);
    float dust = 0.53*ink.a+0.38*smoothstep(0.41,1.0,ink.b)*(0.28+abs(ink.r-0.5));
    return vec2(dust*fade*(0.62+0.48*ink.b),max(t,0.0));
}
