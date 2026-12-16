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
    t += 0.075 * sin(p.x * 4.2 + p.z) + 0.43 * (stain.r - 0.5) + 0.015 * (value - 1.0);
    float chalcedony = 1.0 - smoothstep(0.28, 0.36, t);
    float lace = band(t, 0.21, 0.035) + band(t, 0.295, 0.009) + 0.37 * band(t, 0.383, 0.014);
    vec3 base = mix(vec3(0.039, 0.035, 0.058), vec3(0.14, 0.095, 0.084), stain.g * stain.g);
    vec3 rind = mix(vec3(0.18, 0.094, 0.28), vec3(0.38, 0.32, 0.42), smoothstep(-0.15, 0.19, t));
    vec3 albedo = mix(base, rind, chalcedony);
    albedo = mix(albedo, vec3(0.75, 0.61, 0.49), lace);
    albedo += smoothstep(0.63, 0.82, stain.r) * vec3(0.28, 0.11, 0.027);
    albedo *= (0.25 + 0.8 * value) * (0.78 + 0.48 * COLOR.r);
    albedo *= 0.52 + 0.48 * smoothstep(0.28, 0.89, length(rock.xz));
    ALBEDO = albedo;
    ROUGHNESS = clamp(0.93 - 0.43 * chalcedony - 0.22 * stain.g, 0.3, 0.94);
    SPECULAR = 0.32;
}
