shader_type spatial;

uniform sampler2D pigment : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
varying float tone;

void vertex() {
    // Smooth displacement on the curved host. Finer folds and the cup
    // walls use the corresponding tangent slopes in the fragment stage.
    VERTEX += NORMAL * UV2.x * textureLod(relief, UV, 3.0).b;
    tone = UV2.y;
}

void fragment() {
    vec4 skin = texture(pigment, UV);
    vec3 fold = texture(relief, UV).rgb;
    ALPHA = skin.a * smoothstep(0.13, 0.68, tone + 0.25 * fold.b);
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    vec2 slope = fold.rg * 2.0 - 1.0;
    NORMAL = normalize(NORMAL * sqrt(max(0.04, 1.0 - dot(slope, slope)))
                        + TANGENT * slope.x + BINORMAL * slope.y);
    ALBEDO = skin.rgb * tone * (0.79 + 0.68 * fold.b);
    ROUGHNESS = 0.91;
    SPECULAR = 0.15;
}
