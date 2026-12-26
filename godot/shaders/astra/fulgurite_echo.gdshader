shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 tint;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-VIEW,n);
    float key = smoothstep(0.51,0.94,dot(r,vec3(-0.66,0.69,0.29)));
    float rim = smoothstep(0.13,0.88,r.y+0.38*r.z);
    float bar = 1.0-smoothstep(0.04,0.22,abs(r.x-0.74));
    float low = smoothstep(-0.38,0.72,-r.y+0.19*r.z);
    float side = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
    vec3 light = tint*(0.17+0.53*low+1.79*rim+3.1*key+1.58*bar);
    ALBEDO = light*COLOR.r+vec3(1.0,0.92,0.76)*(0.58*side+0.42*key);
}
