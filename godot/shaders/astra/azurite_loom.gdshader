shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D silk : filter_linear_mipmap,repeat_enable;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec2 chart = vec2(site.x+0.52*site.z,site.y-0.44*site.z);
    vec3 grain = texture(silk,chart*vec2(2.84,1.63)+COLOR.rg).rgb;
    float ridge = smoothstep(0.52,0.77,grain.b+0.22*(grain.r-0.5));
    vec3 ray = reflect(-VIEW,NORMAL);
    float tilt = smoothstep(0.35,0.89,ray.y+ray.x*0.4);
    float flash = 1.0-smoothstep(0.04,0.28,abs(ray.x-0.34*ray.z-0.51+0.12*(grain.g-0.5)));
    vec3 ice = mix(vec3(0.001,0.011,0.051),vec3(0.051,0.144,0.309),COLOR.r);
    vec3 body = mix(ice,vec3(0.31,0.161,0.067),smoothstep(0.78,0.94,COLOR.b));
    float root = 0.44+0.56*sin(3.14159*UV.y);
    ROUGHNESS = 0.21+0.18*COLOR.g-0.07*ridge;
    METALLIC = 0.39+0.26*ridge;
    ALBEDO = body*root*(0.41+0.55*grain.g+0.26*ridge);
    EMISSION = (body*(0.12+0.39*tilt)+vec3(0.23,0.36,0.56)*flash*(0.51+0.91*grain.r))*root;
}
