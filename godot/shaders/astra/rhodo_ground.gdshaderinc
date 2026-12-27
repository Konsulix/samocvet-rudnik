// The same footprint is used for the contact shadows and the image
// transmitted through the stone. Distances are specimen units.
uniform sampler2D map_bed : repeat_disable, filter_linear;
uniform sampler2D outcrop : repeat_enable, filter_linear_mipmap;
uniform vec3 crust;
uniform vec3 fresh;
uniform vec2 seed_shift;

vec4 terrain(vec2 xy) {
    return textureLod(map_bed,xy*0.3125+0.5,0.0);
}

float blocked(vec4 heights, float level) {
    float gap = max(0.0,heights.w-level);
    float cover = max(0.0,heights.y-level);
    // Narrow contact at the root, wider penumbra under a tilted face.
    float shade = 1.0-0.57*smoothstep(0.0,0.245,gap)-0.43*smoothstep(0.074,0.79,gap);
    return max(shade,smoothstep(0.008,0.073,cover));
}

float umbra(vec3 pos) {
    vec4 inf = terrain(pos.xz);
    float h = max(pos.y,inf.x-0.058);
    float contact = blocked(inf,h);
    float a = blocked(terrain(pos.xz+vec2(-0.057,0.019)),h);
    float b = blocked(terrain(pos.xz+vec2(0.023,0.041)),h);
    float c = blocked(terrain(pos.xz-vec2(0.019,0.052)),h);
    float d = blocked(terrain(pos.xz+vec2(0.053,-0.015)),h);
    float left = blocked(terrain(pos.xz+vec2(-0.129,0.054)),h);
    float back = blocked(terrain(pos.xz+vec2(-0.047,-0.109)),h);
    return 1.0-0.392*contact-0.109*a-0.079*(b+c+d)-0.074*left-0.06*back;
}

float relief_light(float g) {
    float raw = clamp(0.5+(g-0.408)*2.53,0.0,1.0);
    return 0.21+raw*(0.78+1.23*raw);
}

vec3 beneath(vec3 p, float facet) {
    vec2 uv = p.xz*0.62+seed_shift;
    vec3 grain = textureLod(outcrop,uv,1.32).rgb;
    float light = relief_light(grain.g);
    vec3 rock = mix(crust,fresh,0.28+0.54*grain.r)*(0.08+0.51*abs(facet))*light;
    if (facet>1.0) return vec3(0.75,0.086,0.14)*(0.043+0.46*(facet-1.0));
    return mix(rock,vec3(0.83,0.90,1.0)*(0.023+0.62*facet*facet),smoothstep(0.0,0.21,facet));
}
