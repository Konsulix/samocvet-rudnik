shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform bool copper;
uniform float phase;
varying vec3 site;
varying flat vec3 u;
varying flat vec3 v;

void vertex() {
    site = VERTEX;
    u = normalize(mat3(MODELVIEW_MATRIX)*vec3(1.0,0.06,0.49));
    v = normalize(mat3(MODELVIEW_MATRIX)*vec3(0.14,1.0,-0.73));
}

void fragment() {
    vec2 p = vec2(site.x+0.49*site.z,site.y-0.73*site.z+0.14*site.x);
    vec4 stone = texture(fields,p*2.7+phase);
    vec4 dust = texture(fields,p*7.2);
    float h = clamp(UV.x+0.18*(stone.b-0.5),0.0,1.0);
    float mineral = clamp(0.46*COLOR.r+0.64*stone.b+0.18*(dust.b-0.56),0.0,1.0);
    vec3 bump = u*(stone.r-0.5)+v*(stone.g-0.5);
    vec3 n = normalize(NORMAL+bump*(copper ? 0.49 : 0.098));
    NORMAL = n;
    if (copper) {
        float green = smoothstep(0.11,0.66,mineral);
        vec3 base = mix(vec3(0.012,0.042,0.053),vec3(0.024,0.227,0.173),green);
        float blue = smoothstep(0.28,0.82,stone.b+0.19*COLOR.g);
        base = mix(base,vec3(0.012,0.133,0.172),0.79*blue);
        float chalk = smoothstep(0.59,0.96,0.67*dust.b+0.43*COLOR.r);
        base = mix(base,vec3(0.064,0.256,0.193),chalk);
        float iron = smoothstep(0.32,0.95,dust.a+0.21*stone.a);
        base = mix(base,vec3(0.082,0.046,0.021),0.8*iron);
        ALBEDO = base*(0.055+0.61*smoothstep(0.28,0.98,h))*(0.59+0.69*dust.b);
        ROUGHNESS = 0.7;
        SPECULAR = 0.21;
    } else {
        // Dense milky quartz is opaque. Diffuse scatter dominates, with
        // narrow grazing reflections confined to the polished prism tips.
        vec3 haze = mix(vec3(0.127,0.135,0.139),vec3(0.47,0.44,0.385),mineral);
        float cloud = smoothstep(0.27,0.83,0.77*stone.b+0.29*dust.b+0.14*h);
        vec3 quartz = mix(haze,vec3(0.51,0.49,0.45),0.57*cloud);
        float stain = (1.0-smoothstep(0.16,0.77,h+0.23*stone.b));
        stain = max(stain,smoothstep(0.78,1.15,stone.a+0.53*dust.a+0.19*(1.0-h)));
        vec3 base = mix(quartz,vec3(0.19,0.095,0.044),stain*0.68);
        float spacing = UV.x*(27.0+UV.y*14.0);
        float stria = sin(spacing*6.283185+0.36*stone.b);
        stria *= 1.0-smoothstep(0.19,0.62,fwidth(spacing));
        float facet = COLOR.b;
        float split = smoothstep(0.37,0.85,dust.a+0.44*stone.b);
        float chip = max(split,facet);
        vec3 tip = mix(vec3(0.15,0.18,0.21),vec3(0.52,0.48,0.445),COLOR.g);
        base = mix(base,tip,smoothstep(0.60,1.0,h)*(0.31+0.21*chip));
        base *= (0.17+0.55*h)*(0.62+0.61*dust.b)*(1.0-0.29*stone.a);
        vec3 tilt = bump+0.49*(u*(dust.r-0.5)+v*(dust.g-0.5));
        NORMAL = normalize(n+tilt*(0.14+0.32*chip)+v*stria*0.058);
        float grazing = 1.0-max(0.0,dot(NORMAL,VIEW));
        ALBEDO = base*(0.88+0.12*facet+0.051*stria);
        EMISSION = vec3(0.053,0.048,0.041)*cloud*h*(0.71+0.83*grazing);
        ROUGHNESS = 0.53-0.27*h+0.21*chip;
        SPECULAR = 0.12+0.21*h;
    }
}
