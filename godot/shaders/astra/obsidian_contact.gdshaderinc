// Root-space contacts shared by the glass and the tuff. Do this at the
// vertices, including the sloping seats on the underside of an overhang.
uniform int neighbors;
uniform vec4 cores[12];
uniform vec4 spans[12];
uniform vec4 spins[12];
uniform vec4 curls[12];
uniform vec3 bed_origin;
uniform vec3 bed_axes;
uniform vec4 bed_spin;
uniform vec4 bed_planes[18];
uniform vec4 bed_tint;
uniform int spur_count;
uniform vec4 ledges[6];
uniform vec4 ledges_size[6];
uniform vec4 ledges_spin[6];
uniform sampler2D ash : source_color,filter_linear_mipmap,repeat_enable;

vec3 rotate_q(vec4 q,vec3 p) {
    return p+2.0*cross(q.xyz,cross(q.xyz,p)+q.w*p);
}

vec3 to_frame(vec4 q,vec3 p) {
    return rotate_q(vec4(-q.xyz,q.w),p);
}

float bow(vec4 curl,vec2 p) {
    return dot(curl.xyz,vec3(p*p,p.x*p.y));
}

vec3 unwind(vec4 curl,vec3 p) {
    p.x-=curl.w*p.y*p.y;
    p.z-=bow(curl,p.xy);
    return p;
}

float close_to_glass(vec3 site, int owner) {
    float cover=1.0;
    for (int i=0;i<12;i++) {
        if (i>=neighbors) break;
        if (i==owner) continue;
        vec3 delta=to_frame(spins[i],site-cores[i].xyz)/spans[i].xyz;
        float d=length(unwind(curls[i],delta));
        cover*=0.21+0.79*smoothstep(0.84,owner<0 ? 1.48 : 1.30,d);
    }
    return max(0.055,cover);
}

float close_to_bed(vec3 site, int own, out float gap) {
    gap=1.0;
    if (bed_axes.y==0.0) return 1.0;
    vec3 u=to_frame(bed_spin,site-bed_origin)/bed_axes;
    float d=0.0;
    for (int i=0;i<18;i++) d=max(d,dot(bed_planes[i].xyz,u));
    gap=(d-1.0)*bed_axes.y;
    float ao=own==0 ? 1.0 : mix(0.19,1.0,smoothstep(0.96,1.25,d));
    for (int i=0;i<6;i++) {
        if (i>=spur_count) break;
        if (i+1==own) continue;
        vec3 p=to_frame(ledges_spin[i],site-ledges[i].xyz)/ledges_size[i].xyz;
        ao*=mix(0.34,1.0,smoothstep(0.81,1.29,length(p)));
    }
    return max(0.087,ao);
}
