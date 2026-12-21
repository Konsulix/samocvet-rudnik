shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bed : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bed_h : filter_linear_mipmap, repeat_enable;
uniform vec3 tint;
varying vec2 cushion;

void vertex() {
    cushion = UV2;
}

void fragment() {
    float h = texture(bed_h, UV).r;
    float rim = smoothstep(0.55, 1.0, cushion.x);
    ALPHA = smoothstep(-0.09, 0.09, h + 0.1 - rim * 1.36);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    vec3 fleck = texture(bed, UV).rgb;
    // The scan has no mipmaps. Blend towards its linear mean to soften
    // single-pixel tips while keeping the broad shading of each cushion.
    vec3 mean = vec3(0.0105, 0.0118, 0.0031) * (0.45 + cushion.y);
    fleck = mix(fleck, mean, 0.6);
    // Use the SpecPlants bed colours and the stone's original moss tint.
    vec3 c = fleck * 2.2 * tint;
    ALBEDO = c * mix(0.55, 1.15, h);
    BACKLIGHT = c * 0.6;
    ROUGHNESS = 0.96;
    SPECULAR = 0.09;
}
