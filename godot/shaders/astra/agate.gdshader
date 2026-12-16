shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform vec3 bed;
varying vec3 rock;
varying vec3 face;

void vertex() {
    rock = VERTEX;
    face = NORMAL;
}

float band(float x, float center, float width) {
    return 1.0 - smoothstep(width * 0.8, width + 0.008, abs(x - center));
}

void fragment() {
    vec3 p = rock + vec3(0.7, 0.21, 0.3) * bed.z;
    vec3 weights = abs(face * face);
    vec3 grit = texture(stone, p.xy * 0.48).rgb * weights.z
              + texture(stone, p.yz * 0.48).rgb * weights.x
              + texture(stone, p.xz * 0.48).rgb * weights.y;
    vec2 uv = vec2(p.x + p.z * 0.47, p.y - p.z * 0.68);
    vec3 stain = texture(veils, uv * 0.32).rgb;
    float value = clamp(dot(grit, vec3(1.6, 2.8, 1.2)), 0.09, 2.2);
    float t = (-rock.y - 0.22 * rock.z + bed.x * rock.x) / bed.y;
    t += 0.075 * sin(p.x * 4.2 + p.z) + 0.14 * (stain.r - 0.5) + 0.005 * (value - 1.0);
    float chalcedony = 1.0 - smoothstep(0.28, 0.36, t);
    float lace = band(t, 0.21, 0.033) + band(t, 0.295, 0.009) + 0.37 * band(t, 0.383, 0.014);
    vec3 base = mix(vec3(0.022, 0.02, 0.039), vec3(0.076, 0.051, 0.04), stain.g * stain.g);
    vec3 rind = mix(vec3(0.058, 0.022, 0.11), vec3(0.135, 0.105, 0.18), smoothstep(-0.15, 0.19, t));
    vec3 albedo = mix(base, rind, chalcedony);
    albedo = mix(albedo, vec3(0.31, 0.23, 0.19), lace);
    albedo += smoothstep(0.63, 0.82, stain.r) * vec3(0.077, 0.038, 0.009);
    albedo *= (0.12 + 0.53 * value) * (0.78 + 0.48 * COLOR.r);
    albedo *= 0.23 + 0.77 * smoothstep(0.28, 0.89, length(rock.xz));
    ALBEDO = albedo;
    ROUGHNESS = clamp(0.93 - 0.43 * chalcedony - 0.22 * stain.g, 0.3, 0.94);
    SPECULAR = 0.23;
}
