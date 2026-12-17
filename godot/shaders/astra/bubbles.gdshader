shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;

void vertex() {
    // All vertices of one bubble carry the same phase. The tagged one
    // stays centred precisely on its callout even when the air stirs.
    float phase = TIME*(0.78+0.45*COLOR.g)+6.283185*COLOR.r;
    VERTEX.x += 0.011*cos(phase)*COLOR.b;
    VERTEX.y += 0.032*sin(phase)*COLOR.b;
}

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 eye = normalize(VIEW);
    float facing = clamp(dot(eye,n),0.0,1.0);
    float rim = 1.0-smoothstep(0.16,0.62,facing);
    float film = 0.5+0.5*sin(7.7*facing+3.0*n.x-1.6*n.y+COLOR.g*4.3);
    vec3 hue = mix(vec3(0.06,0.79,1.23),vec3(1.11,0.31,0.85),film);
    vec3 shell = mix(vec3(0.022,0.105,0.235),hue,rim);
    shell += hue*0.17*(1.0-smoothstep(0.0,0.86,n.y));
    // Two rounded reflections on the near wall, a thin, warm arc below.
    vec3 upper = normalize(eye+vec3(-0.49,0.67,-0.23));
    vec3 lower = normalize(eye+vec3(0.47,-0.71,-0.5));
    float bounce = smoothstep(0.891,0.98,dot(n,lower))*smoothstep(0.18,0.29,facing)
                 *(1.0-smoothstep(0.45,0.6,facing));
    float window = smoothstep(0.922+0.026*COLOR.g,0.98,dot(n,upper));
    float side = smoothstep(0.988,0.998,dot(n,normalize(eye+vec3(0.18,0.62,-0.11))));
    shell += vec3(1.46,0.72,0.15)*bounce+vec3(1.31,1.41,1.69)*window+vec3(1.6)*side;
    ALBEDO = shell;
    ALPHA = clamp(0.11+0.13*(1.0-facing)+0.69*rim+0.74*window+0.76*side+0.65*bounce,0.0,1.0);
}
