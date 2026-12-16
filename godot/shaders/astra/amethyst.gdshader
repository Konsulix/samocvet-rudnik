shader_type spatial;
render_mode unshaded, cull_back;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float grape = 0.5;
uniform int zone = 0;

varying vec4 cell;
varying flat vec3 east;
varying flat vec3 up;
varying flat vec3 north;

vec3 turn(vec4 q, vec3 v) {
    return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    east = normalize(m * turn(CUSTOM1, vec3(1,0,0)));
    up = normalize(m * turn(CUSTOM1, vec3(0,1,0)));
    north = normalize(m * turn(CUSTOM1, vec3(0,0,1)));
    cell = CUSTOM0;
}

// Distance to the three pairs of opposite faces and the six roof planes.
// This virtual inner prism is inset from the irregular, bevelled real shell.
vec3 hex(vec2 p) {
    return vec3(0.8660254 * p.x + 0.5 * p.y, -p.y, 0.5 * p.y - 0.8660254 * p.x);
}

vec4 traverse(vec3 start, vec3 ray, float height) {
    vec3 p = hex(start.xz);
    vec3 d = hex(ray.xz);
    vec3 side = (0.887 - sign(d) * p) / max(abs(d), vec3(0.0001));
    float room = height - start.y;
    vec3 a = (room - 1.16 * p) / max(vec3(0.0001), ray.y + 1.16 * d);
    vec3 b = (room + 0.97 * p) / max(vec3(0.0001), ray.y - 0.97 * d);
    vec3 cap = min(a, b);
    vec3 distances = min(side, cap);
    float t = min(distances.x, min(distances.y, distances.z));
    vec3 pick = step(distances, vec3(t));
    vec3 walls = mix(sign(d), mix(vec3(-0.97), vec3(1.16), step(a, b)), step(cap, side)) * pick;
    vec2 xz = vec2((walls.x - walls.z) * 0.8660254, 0.5 * (walls.x + walls.z) - walls.y);
    vec3 n = normalize(vec3(xz.x, dot(pick, step(cap, side)), xz.y));
    float to_floor = (start.y + 0.001) / max(-ray.y, 0.0001);
    return to_floor < t ? vec4(0.0, -1.0, 0.0, to_floor) : vec4(n, max(0.005, t));
}

float window_light(vec3 dir, vec3 center, vec3 x_axis, vec2 extent, float softness) {
    vec2 st = abs(vec2(dot(dir, x_axis), dot(dir, cross(center, x_axis))));
    vec2 f = 1.0 - smoothstep(extent, extent + vec2(softness), st);
    return f.x * f.y * smoothstep(0.0, 0.38, dot(dir, center));
}

vec3 soft_boxes(vec3 r) {
    float panel = window_light(r, vec3(-0.77,0.49,0.40), vec3(0.46,0,0.89), vec2(0.178,0.43), 0.085);
    float strip = window_light(r, vec3(0.94,0.04,0.34), vec3(0.34,0,-0.94), vec2(0.044,0.65), 0.055);
    float edge = smoothstep(0.70,0.82,r.y) * (1.0 - smoothstep(0.87,0.96,r.y));
    return vec3(0.84,0.86,1.0) * (0.05 + 0.13 * r.y + 2.45 * edge)
        + vec3(1.05,0.92,0.86) * (8.6 * panel) + vec3(0.57,0.86,1.0) * (10.5 * strip);
}

float square(float x) { return x * x; }

void fragment() {
    mat3 frame = mat3(east, up, north);
    vec3 normal = normalize(NORMAL);
    vec3 incidence = normalize(transpose(frame) * -VIEW);
    vec3 n = normalize(transpose(frame) * normal);
    vec3 ray = refract(incidence, n, 0.645);
    float h = cell.w;
    float seed = COLOR.r;
    float kind = round(COLOR.g * 8.0);
    float small = 1.0 - smoothstep(0.035,0.115,UV.y);
    float t = clamp(cell.y / h, 0.0, 1.0);
    vec3 start = vec3(cell.x * 0.86, cell.y, cell.z * 0.86);
    vec4 hit = traverse(start, ray, h + 0.26);
    vec3 far_point = start + ray * hit.w;
    vec3 reflected = reflect(ray, hit.xyz);
    float internal = 1.0 - smoothstep(0.69, 0.80, dot(ray,hit.xyz));
    vec4 next = traverse(far_point - 0.004 * hit.xyz, reflected, h + 0.26);
    vec3 mid = start + ray * (0.33 * hit.w);
    vec3 first = frame * hit.xyz;
    vec3 second = frame * next.xyz;
    vec3 returned = frame * reflected;
    // The second reflection splits the silhouette of the far facets. The planes
    // and cloud layers slide past each other as the player turns the specimen.
    vec3 escaped = frame * refract(ray, -hit.xyz, 1.55);
    vec3 echo = frame * reflect(reflected, next.xyz);
    float path = min(3.0, hit.w + 0.5 * internal * next.w);
    vec2 tangent = normalize(vec2(n.z + 0.001, -n.x));
    vec2 back = vec2(dot(far_point.xz,tangent), far_point.y - 0.39 * far_point.z);
    vec2 inner = vec2(dot(mid.xz,tangent), mid.y - 0.36 * mid.z);
    vec3 a = texture(veils, inner * 0.179 + seed).rgb;
    vec3 b = texture(veils, back * 0.142 - seed).rgb;
    vec3 surface = texture(veils, vec2(dot(cell.xz,tangent),cell.y + 0.3 * cell.z) * 0.32 + seed).rgb;
    float density = 0.65 * a.r + 0.35 * b.r;
    float veil = smoothstep(0.58,0.80,density);
    float angle = abs(dot(normal, VIEW));
    float f = square(1.0 - angle);
    float fresnel = 0.043 + 0.65 * f * f;
    vec3 key = vec3(-0.49,0.78,0.38);
    float light = clamp(0.40 + 0.58 * dot(first, key) + 0.27 * escaped.y, 0.0, 1.0);
    float rebound = clamp(0.38 - 0.46 * dot(second, key) + 0.36 * echo.y, 0.0, 1.0);
    float flash = smoothstep(0.63,0.96,returned.y + 0.26 * returned.x) * internal;
    float shard = (b.g - 0.5) * (0.35 + veil) + (a.g - 0.5) * 0.23;
    float sparkle = smoothstep(0.64,0.87, b.g + 0.21 * returned.y) * veil;
    float value = 0.24 + 0.74 * light + (0.11 + 0.4 * internal) * rebound + 0.68 * flash;
    value += 0.08 * seed + 0.16 * dot(normal,key) + 0.22 * shard;
    value *= 1.1 - 0.165 * path;
    float blend = clamp(0.03 + 0.80 * grape + 0.36 * (seed-0.5) + 0.19 * a.r, 0.0, 1.0);
    vec3 low = mix(vec3(0.006,0.0004,0.027), vec3(0.026,0.0005,0.042), blend);
    vec3 gem = mix(vec3(0.108,0.008,0.739), vec3(0.50,0.004,0.58), blend);
    vec3 flare = mix(vec3(0.39,0.24,1.3), vec3(1.15,0.09,0.67), blend);
    vec3 hp = hex(mid.xz);
    float roof = max(abs(hp.x), max(abs(hp.y),abs(hp.z)));
    float growth = (mid.y + 1.03 * roof) / h + (a.r - 0.5) * 0.041;
    float band = smoothstep(0.53,0.56,growth) - smoothstep(0.61,0.68,growth);
    float water = (1.0 - smoothstep(0.12, 0.55, t + (a.r - 0.5) * 0.39)) * 0.76;
    water = water * water + 0.019 * band + 0.72 * square(1.0 - COLOR.b) + 0.033 * small;
    if (kind > 0.5) {
        water += kind > 1.5 ? 0.64 : 0.22;
    }
    if (zone == 1 && kind < 0.5) {
        float honey = 1.0 - smoothstep(0.49, 0.59, growth + 0.21 * mid.x - 0.11 * mid.z);
        gem = mix(gem,vec3(1.22,0.38,0.013),honey);
        flare = mix(flare,vec3(1.8,1.08,0.27),honey);
        low = mix(low,vec3(0.19,0.023,0.003),honey);
        water *= 1.0 - 0.82 * honey;
    }
    if (zone == 2 && kind < 0.5) {
        float sea = smoothstep(0.78,0.94,growth + 0.14 * mid.z + 0.22 * (a.r - 0.5));
        gem = mix(gem,vec3(0.025,0.71,0.9),sea);
        flare = mix(flare,vec3(0.41,1.62,1.19),sea);
        low = mix(low,vec3(0.001,0.069,0.21),sea);
    }
    if (zone == 3 && kind < 0.5) {
        float phantom = abs(fract((growth - 0.16) * 6.7) - 0.5);
        water += (1.0 - smoothstep(0.04,0.16,phantom)) * smoothstep(0.34,0.44,growth) * 0.94;
    }
    water = clamp(water, 0.0, 1.0);
    value = clamp(value + (density - 0.49) * 0.38 - 0.072 * band,0.045,1.41);
    vec3 body = low + gem * (value * value * 0.91) + flare * max(0.0, value - 0.85);
    body += (0.38 * gem + 0.12 * flare) * (1.0 - smoothstep(0.26,1.16,hit.w));
    body *= 0.86 + 0.40 * smoothstep(0.53,0.94,t);
    body = mix(body, (vec3(0.74,0.69,1.0) * (0.10 + 0.78 * value)) + gem * 0.11, water);
    body += (0.054 * veil + sparkle * 0.41 + a.b * 0.082 + 0.17 * b.b) * flare;
    float lines = texture(veils, vec2(0.18 * dot(cell.xz,tangent) + seed, cell.y * 1.94)).r;
    float stria = smoothstep(0.58,0.78, lines) * (1.0 - smoothstep(0.02,0.19,abs(n.y))) * (1.0 - small);
    vec3 r = reflect(-VIEW,normal);
    vec3 spec = max(vec3(0), soft_boxes(r)) * fresnel;
    spec *= 0.60 + surface.g * 0.57 + stria * 0.49;
    spec += vec3(0.047,0.067,0.16) * f;
    spec += vec3(0.64,0.70,1.0) * (UV.x * (0.082 + 0.66 * max(0.0,r.y)) + 0.023 * stria);
    float ao = mix(0.086,1.0,smoothstep(0.09,0.74,t)) * COLOR.a;
    ALBEDO = body * ao + spec * (0.28 + 0.72 * ao);
}
