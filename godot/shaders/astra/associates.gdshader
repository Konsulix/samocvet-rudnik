shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
varying vec3 site;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 r = reflect(-VIEW,n);
    float edge = COLOR.b;
    vec3 grain = texture(veils,vec2(UV.x * 0.96,site.x * 0.29 + site.z * 0.18 + COLOR.g)).rgb;
    float sky = clamp(0.47 + r.y * 0.55 + r.x * 0.13,0.0,1.0);
    float lamp = smoothstep(0.77,0.87,dot(r, vec3(-0.74,0.61,0.28)));
    float rim = smoothstep(0.68,0.78,r.x) * (1.0 - smoothstep(0.87,0.92,r.x));
    float luster = 0.07 + sky * sky * 0.25 + 0.58 * lamp + 0.37 * rim;
    float stria = grain.r - 0.5;
    vec3 color;
    if (COLOR.r < 0.5) {
        float spot = 1.0 - smoothstep(0.037,0.09,abs(r.y - 0.54 * r.z + 0.3));
        vec3 fleck = texture(veils,UV * 0.21 + COLOR.g).rgb;
        float step_face = max(abs(UV.x - 0.93),abs(UV.y - 0.93)) + 0.07 * stria;
        float ledge = 1.0 - smoothstep(0.024,0.067,abs(step_face - (0.54 + 0.21 * COLOR.g)));
        float glint = luster + 0.37 * spot + edge * 0.29 + 0.26 * stria + 0.29 * n.y;
        float light = clamp(glint + (fleck.g - 0.5) * 0.19 - 0.09 * ledge,0.0,1.2);
        vec3 yellow = mix(vec3(0.76,0.25,0.019),vec3(0.84,0.51,0.085),COLOR.g);
        vec3 black = mix(vec3(0.052,0.018,0.01),vec3(0.095,0.041,0.009),fleck.r);
        color = black + yellow * light * (0.49 + 0.73 * light) + vec3(0.75,0.67,0.49) * max(0.0,light-0.77);
        color += 0.14 * vec3(0.95,0.78,0.34) * (ledge + fleck.b);
        color *= 0.79 + 0.37 * grain.g;
    } else {
        float f = clamp(UV.y,0.0,1.0);
        vec3 shade = mix(vec3(0.073,0.017,0.067),vec3(0.028,0.035,0.16), COLOR.g);
        vec3 ice = mix(vec3(1.0,0.64,0.48),vec3(0.45,0.79,1.0), COLOR.g);
        float diffuse = clamp(dot(n,vec3(-0.46,0.74,0.47)) * 0.42 + 0.53,0.18,1.0);
        color = mix(shade,ice, smoothstep(0.43,1.0,f) * (0.11 + diffuse * 0.54));
        color *= 0.62 + 0.53 * grain.g + 0.47 * stria;
        color += vec3(1.0,0.89,0.84) * (luster * (0.045 + edge * 0.26) + 0.021 * f * f);
        color += vec3(0.47,0.65,1.0) * (1.0 - smoothstep(0.08,0.27,abs(UV.x))) * f * 0.22;
    }
    ALBEDO = color * COLOR.a;
}
