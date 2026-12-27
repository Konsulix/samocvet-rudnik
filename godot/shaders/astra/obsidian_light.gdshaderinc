float strip(vec3 r, vec3 dir, vec3 across, vec2 size, float blur) {
    vec2 p=vec2(dot(r,across),dot(r,cross(dir,across)));
    vec2 mask=1.0-smoothstep(size,size+blur,abs(p));
    return mask.x*mask.y*smoothstep(0.15,0.64,dot(r,dir));
}

// Broad sloping banks, a narrow return light and an unlit flag at front.
vec3 studio(vec3 r, float blur) {
    float daylight=smoothstep(-0.2,0.84,r.y+0.33*r.x);
    float edge=smoothstep(0.36,0.82,abs(r.x+0.24*r.y));
    float high=strip(r,vec3(-0.545,0.655,0.523),vec3(0.694,0.0,0.72),vec2(0.37,0.116),blur+0.052);
    float side=strip(r,vec3(0.88,0.12,0.461),vec3(0.465,0.0,-0.885),vec2(0.054,0.62),blur+0.068);
    float rim=strip(r,vec3(0.15,0.81,-0.565),vec3(0.967,0,0.255),vec2(0.59,0.16),blur+0.062);
    float kicker=strip(r,vec3(-0.975,-0.073,-0.207),vec3(-0.207,0,0.978),vec2(0.084,0.48),blur+0.048);
    float venetian=1.0-smoothstep(0.036,0.12+blur,abs(r.y-0.21*r.x+0.42));
    vec3 ambient=vec3(0.051,0.062,0.088)+vec3(0.29,0.353,0.455)*(0.32+daylight)*(edge+daylight)
            +vec3(0.75,0.85,1.0)*pow(max(0.0,-r.z),4.0);
    float v=r.y+0.48*r.x;
    float overcast=smoothstep(-0.02,0.64,v)*(1.0-smoothstep(0.59,0.70+blur,v));
    float return_light=(1.0-smoothstep(0.0,0.32+blur,abs(r.x-0.38*r.y+0.53)))*smoothstep(-0.6,0.3,r.y);
    ambient+=vec3(0.64,0.78,1.0)*(overcast*1.52+return_light*1.08+0.3*smoothstep(-0.16,0.45,-v))*max(0.0,r.z);
    return ambient+vec3(0.88,0.95,1.0)*(high*(2.25+8.1*max(r.y-0.31,0.0))+rim*4.5)
            +vec3(0.63,0.81,1.0)*side*6.2+vec3(1.0,0.834,0.679)*(kicker*3.6+venetian*edge*0.48);
}

// Ray-space proxies for what is behind a thin lip. A second intersection
// in specimen space keeps seams, other flakes and the ledge visible in
// transmission without a framebuffer copy or another transparent pass.
vec2 interval(vec3 p,vec3 d,float r) {
    float a=dot(d,d);
    float b=dot(p,d);
    float c=dot(p,p)-r*r;
    float h=b*b-a*c;
    if (h<=0.0 || b>=sqrt(h)) return vec2(20.0,0.0);
    return vec2(max(0.0,(-b-sqrt(h))/a),smoothstep(0.0,0.22,h/a));
}

vec3 beyond(vec3 base,vec3 start,vec3 dir,int owner) {
    float near=12.0;
    vec3 out_light=base;
    if (bed_axes.y>0.0) {
        vec3 p=to_frame(bed_spin,start-bed_origin);
        vec3 d=to_frame(bed_spin,dir);
        vec2 s=interval(p/bed_axes,d/bed_axes,1.05);
        if (s.x<near) {
            near=s.x;
            vec3 q=p+d*s.x;
            vec2 uv=vec2(q.x+0.38*q.y,q.z-0.77*q.y);
            vec3 lava=textureLod(ash,uv*0.39,1.55).rgb;
            float sky=clamp(0.44+0.42*q.y/bed_axes.y,0.09,0.92);
            vec3 rock=bed_tint.rgb*(0.24+lava*2.7)*sky*(0.37+0.63*smoothstep(0.0,0.35,s.x));
            out_light=mix(base,rock,s.y);
        }
    }
    for (int slot=0;slot<11;slot++) {
        int j=slot<owner ? slot : slot+1;
        if (j>=neighbors) break;
        vec3 p=to_frame(spins[j],start-cores[j].xyz)/spans[j].xyz;
        vec3 d=to_frame(spins[j],dir)/spans[j].xyz;
        vec2 s=interval(p,d,spans[j].w<0.0 ? 0.99 : 0.91);
        if (s.x<near) {
            near=s.x;
            vec3 n=normalize(p+s.x*d);
            float key=smoothstep(0.18,0.88,n.y-0.52*n.x);
            vec3 glint=vec3(0.058,0.078,0.105)*(key+0.061);
            out_light=mix(out_light,glint,s.y);
        }
    }
    return out_light;
}
