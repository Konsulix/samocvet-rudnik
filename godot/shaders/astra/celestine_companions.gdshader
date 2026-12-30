shader_type spatial;
render_mode cull_back;

uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform bool sulphur = true;
varying vec3 local;

void vertex() {
    local = CUSTOM0.xyz;
}

void fragment() {
    float s = COLOR.r;
    vec4 dust = texture(terraces,local.xy*vec2(0.52,0.31)+0.26*local.z+s);
    float grains = smoothstep(0.32,0.68,dust.b+0.21*(dust.a-0.42));
    float high = smoothstep(-0.49,sulphur ? 1.24 : 2.12,local.y+0.29*(dust.b-0.5));
    float lighter = smoothstep(0.21,0.79,0.38*s+0.61*high+0.25*grains);
    vec3 crust = mix(vec3(0.18,0.103,0.061),vec3(0.46,0.37,0.27),COLOR.g);
    vec3 heart = vec3(0.48,0.34,0.25);
    vec3 tip = vec3(0.83,0.78,0.66);
    if (sulphur) {
        crust *= vec3(1.0,0.81,0.21);
        heart = vec3(0.47,0.21,0.009);
        tip = vec3(0.72,0.58,0.046);
    }
    vec3 colour = mix(crust,mix(heart,tip,lighter),0.46+0.53*high);
    float ao = (0.34+0.66*high)*(0.72+0.28*COLOR.b);
    float step_height = local.y+0.13*local.x-0.09*local.z;
    float stripes = smoothstep(0.41,0.47,abs(fract(step_height*2.5+s)-0.5));
    float tooth = 1.0-stripes*0.19*(1.0-smoothstep(0.013,0.18,fwidth(step_height)));
    ALBEDO = colour*ao*(0.44+0.43*grains)*tooth;
    EMISSION = colour*ao*(sulphur ? 0.066 : 0.033);
    float scratch = length(dust.rg-0.5);
    ROUGHNESS = clamp(0.35+0.35*dust.a+scratch,0.29,0.91);
    SPECULAR = 0.25*ao;
}
