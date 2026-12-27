float pane(vec3 d, vec3 axis, vec2 extent, float blur) {
    vec3 u = normalize(cross(vec3(0,1,0),axis));
    vec2 h = abs(vec2(dot(u,d),dot(cross(axis,u),d))) - extent*dot(axis,d);
    return 1.0-smoothstep(-blur,blur,max(h.x,h.y));
}

// Narrow studio strips break into coloured shards at the internal faces.
vec3 light_field(vec3 d, float blur) {
    float altitude = clamp(0.52+d.y*0.69,0.0,1.0);
    vec3 env = mix(vec3(0.006,0.009,0.016),vec3(0.37,0.44,0.58),altitude*altitude);
    env += vec3(0.09,0.12,0.24)*exp(-abs(d.y-0.09)*7.0);
    float key = pane(d,normalize(vec3(-0.74,0.72,0.44)),vec2(0.35,0.118),blur);
    float strip = pane(d,normalize(vec3(0.97,0.11,0.32)),vec2(0.058,0.48),blur);
    float skylight = pane(d,normalize(vec3(0.03,1,-0.35)),vec2(0.47,0.051),blur);
    float fill = pane(d,normalize(vec3(-0.58,0.26,-0.81)),vec2(0.19,0.43),blur+0.068);
    env += vec3(1.0,0.97,0.89)*(6.6*key+4.3*skylight);
    env += vec3(0.72,0.89,1.0)*(5.7*strip+2.9*fill);
    return env;
}
