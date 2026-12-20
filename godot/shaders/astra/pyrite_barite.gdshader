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
    vec3 silk = texture(etch,p*vec2(0.63,0.36)+vec2(COLOR.a,leaf)).rgb-0.5;
    float head = t+0.12*max(0.,abs(UV.x)-0.47)+0.048*(grain.b-0.5)+0.063*silk.b;
    float border = smoothstep(0.65+0.11*leaf,1.02,head);
    float width = max(0.009,0.42*fwidth(head));
    float band = smoothstep(0.74-width,0.74+width,head)-smoothstep(0.785-width,0.785+width,head);
    vec3 slate = mix(vec3(0.067,0.163,0.241),vec3(0.13,0.266,0.373),ice);
    vec3 cream = mix(vec3(0.328,0.504,0.613),vec3(0.66,0.648,0.53),COLOR.a*0.79);
    vec3 chalk = mix(slate,cream,border*0.76+0.11*leaf+0.079*grain.b);
    float occlusion = 0.091+0.91*smoothstep(-0.03,0.84,t);
    float fibres = 0.73+0.39*grain.g+0.19*grain.r+0.14*grain.b+0.49*silk.g+0.15*silk.r;
    ALBEDO = chalk*fibres*occlusion*(0.41+0.21*leaf+0.06*edge-0.16*band);
    ROUGHNESS = 0.49+0.09*grain.g-0.18*edge+0.15*silk.g;
    SPECULAR = 0.16+0.11*edge;
}
