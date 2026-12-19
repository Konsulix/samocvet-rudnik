shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D etch : repeat_enable, filter_linear_mipmap;
uniform float ice;

// Opaque, milky, cleaved tables. Hairline growth terraces follow the
// chisel termination. These faces return a softer light than the metal.
void fragment() {
    float leaf = COLOR.r;
    float t = COLOR.g;
    float edge = COLOR.b;
    vec2 p = vec2(UV.x*0.16,UV.y*0.61)+vec2(leaf,COLOR.a);
    vec4 grain = texture(etch,p);
    float head = t+0.067*max(0.,abs(UV.x)-0.47)+0.029*(grain.b-0.5);
    float border = smoothstep(0.71,0.99,head);
    float band = smoothstep(0.75,0.76,head)-smoothstep(0.78,0.79,head);
    vec3 slate = mix(vec3(0.067,0.163,0.241),vec3(0.13,0.266,0.373),ice);
    vec3 cream = mix(vec3(0.328,0.504,0.613),vec3(0.66,0.648,0.53),COLOR.a*0.79);
    vec3 chalk = mix(slate,cream,border*0.83+0.14*leaf);
    float occlusion = 0.091+0.91*smoothstep(-0.03,0.84,t);
    float silk = 0.85+0.26*grain.g+0.19*grain.r+0.11*grain.b;
    ALBEDO = chalk*silk*occlusion*(0.42+0.23*leaf+0.06*edge-0.18*band);
    ROUGHNESS = 0.49+0.09*grain.g-0.21*edge;
    SPECULAR = 0.16+0.11*edge;
}
