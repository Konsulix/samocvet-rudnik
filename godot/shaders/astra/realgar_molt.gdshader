shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D fields : filter_linear_mipmap, repeat_enable;

void fragment() {
    // UV is measured before bending. The two sides share the same
    // fractures, but more of the fresh red layer survives beneath.
    vec2 uv = UV*vec2(0.82,0.63);
    vec4 flakes = texture(fields,uv);
    vec4 grit = texture(fields,uv*3.47);
    vec4 grain = texture(fields,uv*vec2(6.31,1.81)+0.018*flakes.rg);
    float exposed = COLOR.r;
    float wear = COLOR.g;
    float fault = COLOR.b;
    float gauge = COLOR.a;
    float ash = 0.62*flakes.b+0.22*grit.b+0.24*grain.b+0.13*flakes.a;
    float rim = step(0.998,fault);
    float powder = smoothstep(0.71,0.89,ash+0.24*exposed+0.071*wear+0.14*fault);
    float pale = smoothstep(0.59,0.91,ash+0.089*exposed+0.032*grit.r);
    vec3 orange = mix(vec3(0.38,0.057,0.002),vec3(0.82,0.336,0.008),pale);
    orange *= (0.31+0.39*grit.r+0.39*grain.b);
    float contact = mix(0.43,1.0,smoothstep(0.0,0.27,min(wear,1.0-wear)));
    vec3 raw = vec3(0.17,0.003,0.002)*(0.28+flakes.b+0.36*grain.r);
    vec2 slope = 0.57*grit.rg+0.43*grain.rg-0.5;
    vec3 n = normalize(NORMAL+(vec3(slope,0.0)-NORMAL*dot(slope,NORMAL.xy))*(0.083+powder*0.62));
    // Amber light transmitted across the thin crystalline backing.
    float path = gauge/max(0.01,-dot(refract(-VIEW,n,0.545),n));
    vec3 glow = exp(-vec3(1.63,6.12,12.7)*path)*vec3(0.92,0.19,0.14);
    glow *= (0.28+0.99*flakes.b)*(1.0-powder)*(0.78+0.59*n.y);
    float shade = contact*(1.0-0.43*fault*(1.0-rim));
    ALBEDO = mix(raw,orange,powder)*shade;
    EMISSION = glow*shade;
    NORMAL = n;
    ROUGHNESS = 0.21+0.52*powder+0.13*grit.a;
    SPECULAR = 0.25-0.13*powder;
}
