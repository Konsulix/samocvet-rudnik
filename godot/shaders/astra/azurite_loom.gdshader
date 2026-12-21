shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

void fragment() {
    vec3 ray = reflect(-VIEW,NORMAL);
    float tilt = smoothstep(0.35,0.89,ray.y+ray.x*0.4);
    float flash = 1.0-smoothstep(0.04,0.28,abs(ray.x-0.34*ray.z-0.51));
    vec3 ice = mix(vec3(0.001,0.011,0.051),vec3(0.051,0.144,0.309),COLOR.r);
    vec3 body = mix(ice,vec3(0.31,0.161,0.067),smoothstep(0.78,0.94,COLOR.b));
    float root = 0.44+0.56*sin(3.14159*UV.y);
    ROUGHNESS = 0.19+0.21*COLOR.g;
    METALLIC = 0.59;
    ALBEDO = body*root*0.68;
    EMISSION = (body*(0.08+0.41*tilt)+vec3(0.24,0.37,0.52)*flash)*root;
}
