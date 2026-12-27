shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;

void fragment() {
    // UV is measured before bending. The two sides share the same
    // fractures, but more of the fresh red layer survives beneath.
    vec2 uv = UV*vec2(0.82,0.63);
    vec4 flakes = texture(fields,uv);
    vec4 grit = texture(fields,uv*3.47);
    vec4 grain = texture(fields,uv*vec2(6.31,1.81)+0.12*flakes.rg);
    float exposed = COLOR.r;
    float wear = COLOR.g;
    float fault = COLOR.b;
    float gauge = COLOR.a;
    float ash = 0.63*flakes.b+0.38*grit.b+0.21*grain.a+0.19*flakes.a;
    float powder = smoothstep(0.46,0.67,ash+0.31*exposed+0.21*wear-0.44*fault-0.02);
    float pale = smoothstep(0.37,0.95,ash+0.13*exposed+0.04*grit.r);
    vec3 orange = mix(vec3(0.49,0.061,0.002),vec3(0.92,0.51,0.043),pale);
    orange *= (0.33+0.52*grit.r+0.51*grain.b);
    float contact = mix(0.52,1.0,smoothstep(0.1,0.58,wear));
    vec3 raw = vec3(0.24,0.008,0.002)*(0.37+flakes.b+0.33*grain.r);
    vec2 slope = 0.57*grit.rg+0.43*grain.rg-0.5;
    vec3 n = normalize(NORMAL+(vec3(slope,0.0)-NORMAL*dot(slope,NORMAL.xy))*(0.14+powder*0.62));
    // Amber light transmitted across the thin crystalline backing.
    float path = gauge/max(0.01,-dot(refract(-VIEW,n,0.545),n));
    vec3 glow = exp(-vec3(1.46,5.75,11.8)*path)*vec3(0.78,0.38,0.16);
    glow *= (0.34+0.66*flakes.b)*(1.0-powder)*(0.5+0.5*n.y);
    float shade = contact*(1.0-0.74*fault);
    ALBEDO = mix(raw,orange,powder)*shade;
    EMISSION = glow*shade;
    NORMAL = n;
    ROUGHNESS = 0.27+0.47*powder+0.13*grit.a;
    SPECULAR = 0.38-0.23*powder;
}
