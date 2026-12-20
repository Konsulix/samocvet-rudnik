shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// The common cushion carries a radial coordinate in UV2.x, including
// the rim buried under the stone. Break up the silhouette in texture space.
uniform sampler2D bed : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_h : repeat_enable, filter_linear_mipmap;
uniform vec3 tint = vec3(1.0);

void fragment() {
    float tuft = texture(bed_h, UV).r;
    float edge = 1.0 - UV2.x;
    if (edge < 0.21 - 0.29 * tuft) { discard; }
    vec3 leaf = texture(bed, UV).rgb;
    float light = clamp(dot(leaf,vec3(0.6,1.8,0.3)) + 0.33 * tuft, 0.0, 1.0);
    vec3 green = mix(vec3(0.026,0.058,0.012), vec3(0.24,0.38,0.045), light);
    ALBEDO = (green * 0.76 + leaf * 0.24) * tint * (0.58 + 0.42*smoothstep(0.0,0.34,edge));
    NORMAL_MAP = texture(bed_n,UV).rgb;
    NORMAL_MAP_DEPTH = 0.63;
    ROUGHNESS = 0.95;
    SPECULAR = 0.12;
}
