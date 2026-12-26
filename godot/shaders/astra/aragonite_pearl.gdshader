shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D striae : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 pearl;
uniform vec3 core_tint;
uniform float phase;
uniform float wear;
uniform vec4 joints[28];
varying float ao;
varying vec3 site;

void vertex() {
    site=VERTEX;
    ao=1.0;
    for (int i=0;i<28;i++) {
        vec4 b = joints[i];
        if (b.w<0.0001) break;
        vec3 delta = b.xyz-site;
        float len = max(0.0001,length(delta));
        float near_v = 1.0-smoothstep(0.52,2.24,len/b.w);
        float mask = smoothstep(-0.49,0.64,dot(NORMAL,delta)/len);
        ao = min(ao,1.0-near_v*mask*0.83);
    }
}

float strip(vec3 r,vec3 direction,vec3 t,float w) {
    vec2 p = vec2(dot(r,t),dot(r,cross(direction,t)));
    return (1.0-smoothstep(w,w+0.12,abs(p.x)))*(1.0-smoothstep(0.41,0.54,abs(p.y)))
            * smoothstep(0.12,0.83,dot(r,direction));
}

void fragment() {
    // Silk is intrinsic to the dense radial fibres. Fine, pearly glints
    // are confined to the longitudinal ribs exposed by the growth front.
    vec4 fibre = texture(striae,UV*vec2(1.0,0.16)+phase);
    vec4 grit = texture(cloud,vec2(site.x-0.58*site.z,site.y+0.38*site.z)*1.13+phase);
    vec4 fleck = texture(cloud,site.yz*2.15+site.x*1.86+phase);
    vec3 n = normalize(NORMAL);
    vec3 t = normalize(cross(abs(n.y)>0.92 ? vec3(1,0,0) : vec3(0,1,0),n));
    vec3 slope = t*(fibre.r-0.5)+cross(t,n)*(fibre.g-0.5);
    n = normalize(n+slope*(0.39+0.14*wear));
    vec3 key = normalize(vec3(-0.69,0.78,0.59));
    float light = clamp(0.35+0.74*dot(key,n),0.0,1.0);
    float rim = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),2.73);
    vec3 reflected = reflect(-VIEW,n);
    float face = strip(reflected,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),0.10);
    face += 0.79*strip(reflected,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),0.08);
    float snow = smoothstep(0.31,1.36,COLOR.r+0.39*(grit.r-0.51)+0.13*(1.0-COLOR.b));
    float tuft = smoothstep(0.41,0.89,grit.g+0.34*fleck.a);
    vec3 body = mix(core_tint,pearl,0.04+0.71*snow+0.11*tuft);
    float scale_v = (0.11+0.56*light+0.097*rim)*(0.22+0.91*COLOR.g);
    vec3 sheen = mix(vec3(0.37,0.51,0.74),vec3(1.11,1.02,0.96),light);
    vec3 silk = pearl*(0.048*tuft+0.121*fibre.b*fibre.b+0.061*fleck.a);
    vec3 spec = vec3(0.92,0.95,1.0)*face*(0.23+0.49*rim);
    float foot = 0.26+0.74*smoothstep(0.04,0.42,COLOR.r);
    ALBEDO = ((body*sheen*scale_v+silk)*foot+spec)*ao*(0.66+0.45*grit.b);
}
