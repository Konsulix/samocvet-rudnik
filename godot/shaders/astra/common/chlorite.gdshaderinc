uniform bool chlorite;

vec4 chlorite_layer(vec3 p,vec3 d,float reach,float h,vec3 extinction_filter,float seed) {
    float r = h*0.376;
    vec2 span = inner_span(p,d,r,reach);
    vec3 shell = rotate_by(spin,p+span.x*d)*(2.0/h);
    vec2 field = shell.xy+shell.z*vec2(0.47,0.38);
    vec4 carpet = texture(growth,field*0.48+seed);
    vec4 tuft = texture(growth,field*1.67+vec2(seed,-seed));
    float bank = 0.42*carpet.b+0.29*tuft.b+0.22*carpet.a+0.18*tuft.a;
    float ridge = 0.051*sin(13.0*shell.y+4.0*carpet.b-4.1*shell.x);
    float island = bank+ridge+0.26*shell.x*flank-0.19*shell.y;
    float cover = smoothstep(0.38,0.62,island)*smoothstep(0.0,0.109,span.y-span.x);
    float light = clamp(0.69*tuft.b+0.36*carpet.b+0.33*tuft.a+0.56*tuft.g-0.29,0.0,1.0);
    vec3 base = mix(vec3(0.004,0.021,0.016),vec3(0.049,0.194,0.057),light);
    base = mix(base,vec3(0.244,0.42,0.119),0.65*smoothstep(0.60,0.98,light));
    vec3 depth = exp2(-extinction_filter*(0.05+0.48*span.x));
    return vec4(base*depth,0.94*cover);
}
