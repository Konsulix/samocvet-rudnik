shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform mat3 frame_basis;
uniform sampler2D field : repeat_disable, filter_linear;
uniform sampler2D years : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D lava : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D lava_bump : repeat_enable, filter_linear_mipmap;
uniform float uv_scale;
uniform float phase;
uniform float depth;
uniform float horizon;
uniform float vug;
uniform float wear;
uniform int rock;
uniform sampler2D twin_path : repeat_disable, filter_linear;
uniform bool woven = false;

varying vec3 site;
varying flat mat3 frame;
varying flat vec4 spin;

#include "res://shaders/astra/common/optics.gdshaderinc"

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX) * frame_basis;
    frame = mat3(normalize(m[0]), normalize(m[1]), normalize(m[2]));
    site = transpose(frame_basis) * VERTEX;
    spin = vec4(0,0,0,1);
}

vec4 relief(vec2 xy) {
    return textureLod(field, xy * uv_scale + 0.5, 0.0);
}

vec3 stone(vec3 p, vec3 w, float chip, vec4 mist, vec4 fine, vec3 grit) {
    vec3 loc = p * vec3(0.52,0.64,0.56) + phase;
    vec3 rgb = texture(lava,loc.xy).rgb * w.z + texture(lava,loc.zy).rgb * w.x
             + texture(lava,loc.xz).rgb * w.y;
    float light = dot(rgb,vec3(0.36,0.45,0.19));
    float patch = 0.57 * mist.r + 0.32 * fine.g + 0.21 * grit.y;
    float old = smoothstep(0.21,0.81,patch + 0.35 - 0.55 * chip);
    vec3 clean = vec3(0.135,0.114,0.103);
    vec3 skin = vec3(0.195,0.084,0.037);
    if (rock == 1) {
        clean = vec3(0.35,0.31,0.255);
        skin = vec3(0.235,0.159,0.098);
    }
    if (rock == 2) {
        clean = vec3(0.124,0.066,0.059);
        skin = vec3(0.275,0.099,0.037);
    }
    float pores = 1.0 - clamp(0.79 * fine.a + 0.5 * mist.a,0.0,0.83);
    float seam = p.z + 0.29 * p.x - 0.21 * p.y + 0.16 * mist.r;
    float joint = 1.0 - smoothstep(0.001,0.014,abs(seam + 0.25 + 0.04 * fine.b));
    vec3 core = mix(clean,skin,old) * (0.25 + 2.44 * light) * (0.64 + 0.67 * patch);
    return core * pores * (1.0 - 0.55 * joint) * (0.69 + 0.57 * fine.g + 0.19 * grit.x);
}

// The growth fronts have a shallow curvature in z. A polished face cuts
// cleanly across them, whereas a chipped lip exposes the older deposits.
float clock_at(vec3 p, vec4 f, vec4 cloud) {
    float z = p.z - 0.17;
    float shift = z * (0.045 + 0.058 * p.x) - z * z * 0.71;
    float veins = 0.008 * (cloud.g - 0.5) + 0.006 * (cloud.r - 0.5);
    float k = (f.r + shift + veins) / horizon;
    return k + sin(9.0 * k + phase) * 0.042 * (cloud.r - 0.5);
}

vec3 chalcedony(vec3 p, vec3 d, float pixel, vec4 surface, float fog) {
    // Stratified sampling of extinction and backscatter. Resolve the
    // finest milk lines at entry, and let clear layers see the rock bed.
    vec3 sum = vec3(0);
    vec3 transmission = vec3(1);
    float step_len = 0.008;
    float t = 0.0;
    float lod = clamp(log2(max(pixel * 460.0 / horizon, 1.0)),0.0,4.75);
    vec4 wall = surface;
    vec3 q = p;
    for (int i = 0; i < 9; i++) {
        q = p + d * (t + 0.42 * step_len);
        wall = relief(q.xy);
        float free = min(wall.g - q.z, min(q.z - wall.b - 0.062, wall.a + 0.026));
        if (free < -0.003 && i > 0) { break; }
        vec2 uv = vec2(q.x + 0.73*q.z, q.y - 0.59*q.z);
        vec4 cloud = textureLod(grain, uv * 0.68 + phase, lod * 0.47);
        float k = clock_at(q, wall, cloud);
        vec4 stage = textureLod(years, vec2(k, 0.5), lod);
        if (woven) {
            vec4 lane = textureLod(twin_path, q.xy * uv_scale + 0.5, 0.0);
            vec2 z = (vec2(q.z - 0.129) - lane.zw) * 9.0;
            vec2 dist = sqrt(lane.xy * lane.xy + z * z);
            float radius = min(dist.x,dist.y) + 0.063 * (cloud.g - 0.5) + 0.09 * (cloud.r - 0.5);
            float wrap = (1.0 - smoothstep(0.90,1.065,radius)) * smoothstep(0.004,0.074,wall.a);
            float strand = smoothstep(-0.057,0.057,dist.x - dist.y);
            float log_pos = clamp(1.11 - 1.06 * radius, 0.0, 0.99);
            vec4 band = textureLod(years,vec2(log_pos,0.5),lod+0.72);
            band.rgb = mix(band.rgb, band.rgb * vec3(1.0,1.03,0.82) + vec3(0.038,0.069,0.072), strand);
            stage.rgb *= 0.52;
            stage = mix(stage,band,wrap);
            k = min(k,0.99);
        }
        float milk = smoothstep(0.991, 1.058, k);
        vec3 ice = mix(vec3(0.016,0.042,0.075), vec3(0.75,0.87,0.83), cloud.r * cloud.g);
        stage.rgb = mix(stage.rgb, ice, milk);
        stage.a = mix(stage.a, 0.34 + 0.32 * cloud.g, milk);
        float scatter = (4.6 + 149.0 * stage.a * stage.a) * fog;
        scatter *= 0.52 + 0.75 * cloud.g + 0.87 * cloud.a;
        vec3 absorption = (vec3(1.0) - sqrt(stage.rgb)) * vec3(17.0,14.0,12.0);
        vec3 atten = exp2(-(absorption + scatter) * step_len);
        float light = (0.34 + cloud.r * 0.79 + 0.29 * cloud.b) * exp2(-t * 5.2);
        vec3 source = stage.rgb * light + vec3(0.078,0.092,0.106) * cloud.a;
        sum += transmission * source * (1.0 - atten) * scatter / (scatter + absorption);
        transmission *= atten;
        if (hi(transmission) < 0.012) { break; }
        t += step_len;
        step_len *= 1.68;
    }
    vec3 bed = texture(lava, q.xy * 0.64 + phase).rgb;
    sum += transmission * (0.17 + 0.67 * bed) * vec3(0.55,0.77,0.84);
    return sum;
}

void fragment() {
    vec3 p = site;
    vec3 n = transpose(frame) * NORMAL;
    vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
    facet *= sign(dot(NORMAL, facet));
    float pixel = length(fwidth(site)) * 0.55;
    vec2 uv = vec2(p.x - 0.67 * p.z, p.y + 0.58 * p.z);
    vec4 mist = texture(grain, uv * 0.62 + phase);
    vec4 fine = texture(grain, vec2(p.x + 0.58 * p.z, p.y - 0.81 * p.z) * 1.29 - phase);
    vec4 f = relief(p.xy);
    float cut = f.a + 0.029 * (fine.g - 0.5) + 0.026 * (mist.g - 0.5);
    float edge = smoothstep(-0.02,0.03,cut);
    float pocket = smoothstep(vug - 0.003,vug + 0.17 * depth, f.r);
    vec3 perturbed = frame * vec3(mist.b - 0.5, fine.b - 0.5, fine.g - 0.5);
    if (UV.x < 0.0 || cut < -0.006) {
        vec3 w = n*n;
        w = max(w*w, vec3(0.0001));
        w /= sum3(w);
        vec3 grit = texture(lava_bump, uv * 0.85 + phase).rgb * 2.0 - 1.0;
        vec3 grain_n = frame * vec3(grit.x, grit.y, 0.69 * grit.y - 0.41 * grit.x);
        NORMAL = normalize(mix(NORMAL,facet,0.45) + grain_n * 0.49 + perturbed * 0.21);
        vec3 material = stone(p,w,UV.y,mist,fine,grit);
        float ao = UV.x < 0.0 ? 1.0 : 1.0 - 0.65 * smoothstep(-0.119,0.012,cut);
        ALBEDO = material * ao;
        ROUGHNESS = 0.87 + 0.09 * fine.g - 0.12 * UV.y;
        SPECULAR = 0.12;
    } else {
        float chip = max(UV.y, pocket);
        float salt = (0.014 + 0.18 * chip) * (0.52 + wear * 0.68);
        NORMAL = normalize(mix(NORMAL,facet,0.42 * chip) + perturbed * salt);
        vec3 d = transpose(frame) * refract(-VIEW,NORMAL,0.651);
        float fog = (0.66 + 0.52 * wear) * (0.42 + 0.86 * mist.r + 0.36 * mist.g);
        vec3 light = chalcedony(p,d,pixel,f,fog);
        float dry = 0.45 * chip + 0.36 * wear + 0.34 * fine.a;
        float ao = (0.58 + 0.42 * edge) * (1.0 - pocket * 0.9);
        float fresnel = 0.035 + 0.95 * pow(1.0 - max(0.0,dot(NORMAL,VIEW)),5.0);
        vec3 r = reflect(-VIEW,NORMAL);
        vec3 reflection = bank_light(r) * fresnel * (0.99 - 0.59 * dry);
        float window = panel(r,vec3(-0.41,0.54,0.735),vec3(0.873,0,0.487),vec2(0.20,0.028),0.053);
        reflection += vec3(0.84,0.92,1.0) * fresnel * window * (3.4 - 2.4 * dry);
        ALBEDO = light * ao * 0.61;
        EMISSION = (light * vec3(0.235,0.28,0.34) + reflection * (0.54 + 0.46 * chip)) * ao;
        ROUGHNESS = 0.165 + dry * 0.32;
        SPECULAR = (0.24 - 0.1 * dry) * ao;
    }
}
