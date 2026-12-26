// Root-space contacts shared by the glass and the tuff. Do this at the
// vertices, including the sloping seats on the underside of an overhang.
uniform int neighbors;
uniform vec4 cores[12];
uniform vec4 spans[12];
uniform vec4 spins[12];
uniform vec3 bed_origin;
uniform vec3 bed_axes;
uniform vec4 bed_spin;
uniform vec4 bed_planes[18];
uniform vec4 bed_tint;
uniform sampler2D ash : source_color,filter_linear_mipmap,repeat_enable;

vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

vec3 to_frame(vec4 q,vec3 p) {
    return rotate_q(vec4(-q.xyz,q.w),p);
}

float close_to_glass(vec3 site, int owner) {
    float cover=1.0;
    for (int i=0;i<12;i++) {
        if (i>=neighbors) break;
        if (i==owner) continue;
        vec3 delta=to_frame(spins[i],site-cores[i].xyz)/spans[i].xyz;
        float d=length(delta);
        cover*=0.26+0.74*smoothstep(0.82,1.34,d);
    }
    return max(0.055,cover);
}

float close_to_bed(vec3 site) {
    if (bed_axes.y==0.0) return 1.0;
    vec3 u=to_frame(bed_spin,site-bed_origin)/bed_axes;
    float d=0.0;
    for (int i=0;i<18;i++) d=max(d,dot(bed_planes[i].xyz,u));
    return mix(0.11,1.0,smoothstep(0.96,1.39,d));
}
