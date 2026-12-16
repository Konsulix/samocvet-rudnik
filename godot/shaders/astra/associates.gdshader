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
    float luster = 0.15 + sky * sky * 0.37 + 1.52 * lamp + rim;
    float stria = grain.r - 0.5;
    vec3 color;
    if (COLOR.r < 0.5) {
        float spot = 1.0 - smoothstep(0.037,0.09,abs(r.y - 0.54 * r.z + 0.3));
        float light = max(0.093,luster + 0.82 * spot + edge * 0.28 + 0.28 * stria + 0.53 * n.y);
        vec3 yellow = mix(vec3(1.0,0.35,0.045),vec3(1.0,0.68,0.2),COLOR.g);
        color = vec3(0.07,0.023,0.004) + yellow * light * light + vec3(1,0.92,0.59) * max(0.0,light-0.97);
        color *= 0.83 + 0.34 * grain.g;
    } else {
        float f = clamp(UV.y,0.0,1.0);
        vec3 shade = mix(vec3(0.086,0.021,0.067),vec3(0.028,0.035,0.16), COLOR.g);
        vec3 ice = mix(vec3(1.0,0.74,0.57),vec3(0.63,0.84,1.0), COLOR.g);
        float diffuse = clamp(dot(n,vec3(-0.46,0.74,0.47)) * 0.42 + 0.53,0.18,1.0);
        color = mix(shade,ice, smoothstep(0.23,1.0,f) * (0.32 + diffuse * 0.57));
        color *= 0.78 + 0.39 * grain.g + 0.54 * stria;
        color += vec3(1.0,0.89,0.84) * (luster * (0.15 + edge * 0.34) + 0.1 * f * f);
    }
    ALBEDO = color * COLOR.a;
}
