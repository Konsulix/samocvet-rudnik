shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D growth : repeat_enable, filter_linear_mipmap;
uniform sampler2D layers : repeat_enable, filter_linear_mipmap;
varying vec3 local;

void vertex() {
    local = CUSTOM0.xyz;
}

void fragment() {
    float h = clamp(local.y,0.0,1.0);
    vec2 uv = vec2(local.y,local.x+local.z*0.56);
    float fibres = texture(growth,uv*vec2(0.13,0.85)+COLOR.rg).r-0.502;
    vec3 plate = texture(layers,uv*vec2(0.71,2.1)-COLOR.gr).rgb;
    float rim = smoothstep(0.72,1.02,abs(local.x)/UV.x);
    float age = smoothstep(0.05,0.92,h+0.11*(plate.r-0.5));
    float light = clamp(0.22+0.66*COLOR.g+0.23*plate.g+0.48*fibres,0.15,1.0);
    vec3 tea = mix(vec3(0.09,0.013,0.004),vec3(0.18,0.046,0.017),COLOR.a);
    vec3 blush = mix(vec3(0.59,0.124,0.028),vec3(0.61,0.217,0.156),COLOR.a);
    vec3 base = mix(tea,blush,age);
    float satin = clamp(0.58*COLOR.b+0.15*COLOR.r+0.21*rim+0.23*plate.b,0.0,1.0);
    base = mix(base,vec3(0.78,0.54,0.27),satin*age*0.79);
    float ao = 0.12+0.88*smoothstep(0.07,0.76,h);
    ALBEDO = base*ao*light*(0.53+0.23*plate.r);
    EMISSION = base*ao*(0.015+0.053*age);
    SPECULAR = 0.23;
    ROUGHNESS = clamp(0.33+0.16*plate.g+0.22*fibres-0.088*COLOR.b,0.21,0.64);
}
