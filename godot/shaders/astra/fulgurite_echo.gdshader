shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 tint;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-VIEW,n);
    float key = smoothstep(0.73,0.96,dot(r,vec3(-0.62,0.71,0.34)));
    float rim = smoothstep(0.41,0.89,r.y-0.21*r.z);
    float bar = 1.0-smoothstep(0.046,0.16,abs(r.x-0.76));
    float low = smoothstep(0.26,0.87,-r.y+0.19*r.z);
    float band = smoothstep(0.035,0.18,abs(r.y-0.04));
    float side = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    float specular = (0.32*low+1.27*rim+3.1*key+1.84*bar)*band;
    vec3 fill = vec3(0.96,0.67,0.41)*tint*(0.058+0.19*COLOR.g+0.14*(1.0-COLOR.b));
    vec3 light = tint*specular+fill;
    ALBEDO = light*COLOR.r+vec3(1.0,0.92,0.76)*(0.44*side+0.38*key+0.17*bar);
}
