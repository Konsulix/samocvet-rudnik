shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
varying vec3 site;
varying vec3 view_site;

void vertex() {
    site = VERTEX;
    view_site = mat3(MODELVIEW_MATRIX)*VERTEX;
}

// Parallel striae run along a different axis on each adjacent cubic face.
// Attenuate under a pixel to retain a clean silhouette on the card.
void fragment() {
    float edge = COLOR.b;
    vec2 patch = vec2(site.x+0.69*site.z,site.y-0.58*site.z);
    vec3 grain = texture(veils,UV*vec2(1.46,0.012)+COLOR.g).rgb;
    vec3 pits = texture(veils,patch*2.83+0.37*COLOR.g).rgb;
    float phase = UV.x*(10.7+6.8*COLOR.g)+0.49*grain.r+COLOR.g;
    phase += 0.23*sin(UV.x*17.3)+0.10*sin(UV.x*52.7+COLOR.g);
    float resolve = 1.0-smoothstep(0.22,0.82,fwidth(phase));
    float tooth = fract(phase);
    float groove = (smoothstep(0.02,0.14,tooth)-smoothstep(0.18,0.31,tooth));
    float slope = (sin(phase*6.283185)+0.42*sin(phase*12.56637))*resolve;
    float furrow = (grain.g-0.43)*1.57+(grain.r-0.5)*0.84;
    vec3 tangent = dFdx(VERTEX)*dFdy(UV.y)-dFdy(VERTEX)*dFdx(UV.y);
    tangent *= inversesqrt(max(1e-14,dot(tangent,tangent)));
    vec3 n = normalize(NORMAL+tangent*(0.048*slope+0.036*furrow)*(1.0-edge));
    NORMAL = n;
    vec3 r = reflect(-VIEW,n);
    vec3 patina = texture(veils,UV*0.179+COLOR.g).rgb;
    float blemish = smoothstep(0.605,0.81,pits.r+0.18*pits.b+0.042*furrow+0.17*(patina.r-0.44));
    float oxidized = blemish*(1.0-0.83*edge);
    float stripe = 0.96+0.226*furrow+0.081*slope-0.20*groove*resolve;
    vec3 alloy = mix(vec3(0.76,0.479,0.078),vec3(0.89,0.689,0.152),COLOR.g);
    vec3 oxide = mix(vec3(0.21,0.108,0.037),vec3(0.13,0.15,0.136),pits.g);
    vec3 metal = mix(alloy,oxide,oxidized*0.68);
    float shadow = COLOR.a*(0.68+0.32*smoothstep(-0.74,0.26,n.y));
    ALBEDO = metal*stripe*shadow*0.31;
    METALLIC = 0.966-0.24*oxidized;
    ROUGHNESS = clamp(0.28+0.079*grain.r+0.19*oxidized-0.097*edge,0.11,0.67);

    // Reflected broad windows, a narrow strip and the dark studio horizon.
    // These are in view space, so the polished faces trade light in a turn.
    vec3 ray = normalize(r+view_site*0.20);
    float horizon = ray.y+0.32*ray.x-0.12*ray.z;
    float band = smoothstep(0.09,0.16,horizon)*(1.0-smoothstep(0.42,0.46,horizon));
    float strip = 1.0-smoothstep(0.038,0.078,abs(ray.x-0.37*ray.z+0.39));
    float window = smoothstep(0.73,0.83,dot(ray,normalize(vec3(-0.56,0.65,0.52))));
    float sky = smoothstep(-0.12,0.63,horizon);
    float lamp = 0.45*band+0.73*strip+0.57*window+0.135*sky;
    float wear = edge*(0.14+0.48*smoothstep(-0.74,0.47,ray.y))+0.14*max(0.0,furrow);
    vec3 studio = metal*(0.067+lamp+wear)+vec3(0.94,0.84,0.54)*max(0.0,lamp-0.70);
    float quartz = (1.0-smoothstep(0.025,0.16,abs(ray.y+0.3*ray.z+0.36)));
    studio += vec3(0.087,0.058,0.119)*quartz*(0.44+patina.g);
    EMISSION = studio*stripe*shadow*(1.0-0.49*oxidized);
}
