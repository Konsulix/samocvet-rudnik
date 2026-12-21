shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bed : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_h : filter_linear_mipmap, repeat_enable;
uniform vec3 tint;
uniform bool crust = false;
varying vec2 cushion;

void vertex() {
    cushion = UV2;
}

void fragment() {
    float h = texture(bed_h, UV).r;
    float rim = smoothstep(0.55, 1.0, cushion.x);
    ALPHA = smoothstep(-0.09, 0.09, h + 0.1 - rim * 1.36);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    // Keep a soft midtone in the shaded velvet. The tiny bright tips
    // of the scan blend out with its mip levels as the card recedes.
    vec3 fleck = texture(bed, UV).rgb;
    float shoot = clamp(h * 0.68 + fleck.g * 0.82 + cushion.y * 0.62, 0.0, 1.0);
    vec3 low = crust ? vec3(0.038, 0.043, 0.034) : vec3(0.002, 0.013, 0.005);
    vec3 high = crust ? vec3(0.18, 0.19, 0.14) : vec3(0.053, 0.093, 0.011);
    vec3 c = mix(low, high, shoot * shoot) * tint;
    if (!crust) {
        c *= mix(vec3(0.28, 0.47, 0.72), vec3(1.17, 1.0, 0.86), smoothstep(0.17, 0.8, cushion.y));
    }
    c = (c + min(fleck, vec3(0.2)) * 0.055) * (1.0 - 0.66 * rim);
    ALBEDO = c;
    BACKLIGHT = c * 0.52;
    ROUGHNESS = 0.96;
    SPECULAR = 0.09;
}
