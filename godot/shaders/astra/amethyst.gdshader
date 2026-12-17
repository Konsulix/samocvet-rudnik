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
float vmax(vec3 p) { return max(max(p.x,p.y),p.z); }

// A family of healed, inclined fractures is suspended inside the prism.
// Its finite boundary is the intersection of one ray segment with a plane.
vec3 film(vec3 p, vec3 ray, float reach, float height, float seed, vec3 light) {
    vec3 sheet = vec3(1.8 * seed - 0.87, 1.0, 0.42 - 0.96 * fract(5.3 * seed));
    float dy = dot(ray,sheet);
    float s = (height * (0.32 + 0.22 * seed) - dot(sheet,p)) / (dy + (dy < 0.0 ? -0.001 : 0.001));
    vec3 q = p + clamp(s,0.0,reach) * ray;
    vec3 gr = texture(veils, q.xz * 0.31 + seed).rgb;
    float rim = min(s,reach - s);
    float mask = smoothstep(0.0,0.12,rim) * smoothstep(0.32,0.59,gr.r) * smoothstep(0.08,0.38,abs(dy));
    float hue = fract(0.39 * q.x + 0.24 * q.z + 0.31 * light.x + gr.g * 0.21 + seed);
    vec3 spectrum = mix(vec3(0.04,0.22,1.26),vec3(1.21,0.037,0.61),smoothstep(0.13,0.45,hue));
    spectrum = mix(spectrum,vec3(1.22,0.76,0.31),smoothstep(0.59,0.84,hue));
    float reflectivity = square(gr.g) * (0.26 + 0.92 * smoothstep(-0.2,0.85,light.y + gr.g - 0.5));
    return mask * (spectrum * (reflectivity + 0.08) + vec3(1.0,0.86,0.89) * gr.b * 0.46);
}

// Distance between the finite refracted path and a filament inside the stone.
// Keeping this in crystal coordinates makes the bundle split across the facets.
vec2 strand(vec3 rel, vec3 ray, float reach, vec3 axis) {
    vec3 u = normalize(axis);
    float du = dot(ray,u);
    float s = (dot(rel,ray) - du * dot(rel,u)) / max(0.0001,1.0 - du * du);
    vec3 d = rel - clamp(s,0.0,reach) * ray;
    float along = dot(d,u);
    vec3 near = d - clamp(along,-1.07,1.07) * u;
    float rr = dot(near,near);
    float length_mask = 1.0 - smoothstep(0.21,1.13,abs(along));
    float luster = 0.28 + 0.72 * length_mask;
    return exp2(-vec2(4600.0,190.0) * rr / luster) * luster * (1.0 - 0.65 * abs(du));
}

vec3 silk(vec3 p, vec3 ray, float path, float height, float seed) {
    vec3 q = vec3(0.074,0.58 * height,-0.061) - p;
    vec2 gold = strand(q,ray,path,vec3(0.42,1.0,0.07));
    gold += strand(q + vec3(0.041,0.02,-0.033),ray,path,vec3(0.49,1.0,0.12));
    gold += strand(q,ray,path,vec3(-0.74,0.63,0.17));
    gold += strand(q + vec3(0.055,-0.084,0.058),ray,path,vec3(-0.62,0.71,0.11));
    gold += strand(q,ray,path,vec3(0.33,0.12,1.0));
    gold += strand(q + vec3(-0.005,0.16,0.014),ray,path,vec3(0.1,1.0,0.58));
    gold += strand(q,ray,path,vec3(0.06,0.67,-0.85));
    gold += strand(q + vec3(0.04,-0.09,-0.018),ray,path,vec3(0.14,0.7,-0.76));
    float glow = max(0.0,gold.x-0.64);
    return (vec3(1.41,0.54,0.047) * gold.x + vec3(0.17,0.039,0.006) * gold.y
        + vec3(0.18,0.46,0.56) * glow) * (0.74 + 0.42 * seed);
}

void fragment() {
    mat3 frame = mat3(east, up, north);
    vec3 normal = normalize(NORMAL);
    vec3 incidence = normalize(transpose(frame) * -VIEW);
    vec3 n = normalize(transpose(frame) * normal);
    vec3 ray = refract(incidence, n, 0.645);
    float h = cell.w;
    float seed = COLOR.r;
    float kind = round(COLOR.g * 8.0);
    bool leader = kind == 2.0;
    if (leader) {
        kind = 0.0;
    }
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
    float light = clamp(0.46 + 0.61 * dot(first, key) + 0.31 * escaped.y, 0.0, 1.0);
    float rebound = clamp(0.38 - 0.46 * dot(second, key) + 0.36 * echo.y, 0.0, 1.0);
    float flash = smoothstep(0.63,0.96,returned.y + 0.26 * returned.x) * internal;
    float shard = (b.g - 0.5) * (0.35 + veil) + (a.g - 0.5) * 0.23;
    float sparkle = smoothstep(0.64,0.87, b.g + 0.21 * returned.y) * veil;
    float value = 0.24 + 0.81 * light + (0.14 + 0.56 * internal) * rebound + 0.68 * flash;
    value += 0.08 * seed + 0.16 * dot(normal,key) + 0.22 * shard;
    value *= 1.11 - 0.158 * path;
    float blend = clamp(0.78 * grape + 0.41 * (seed-0.5) + 0.10 * a.r, 0.0, 1.0);
    vec3 low = mix(vec3(0.006,0.0004,0.027), vec3(0.026,0.0005,0.042), blend);
    vec3 gem = mix(vec3(0.099,0.022,0.764), vec3(0.48,0.006,0.58), blend);
    vec3 flare = mix(vec3(0.43,0.36,1.38), vec3(1.14,0.105,0.77), blend);
    vec3 hp = hex(mid.xz);
    float roof = max(abs(hp.x), max(abs(hp.y),abs(hp.z)));
    float growth = (mid.y + 1.03 * roof) / h + (a.r - 0.5) * 0.041;
    float band = smoothstep(0.53,0.56,growth) - smoothstep(0.61,0.68,growth);
    float water = (1.0 - smoothstep(0.21, 0.51, growth + (a.r - 0.5) * 0.19)) * 0.85;
    water = water * water + 0.019 * band + 0.72 * square(1.0 - COLOR.b) + 0.018 * small;
    if (kind == 3.0) {
        float frost = smoothstep(0.39,0.95,t);
        gem = mix(vec3(0.055,0.019,0.29), vec3(0.19,0.68,1.08), frost);
        flare = vec3(0.58,1.04,1.2);
        water += 0.32 * frost;
    } else if (kind > 0.5) {
        water += 0.22;
    }
    if (zone == 1 && kind < 0.5) {
        float honey = 1.0 - smoothstep(0.49, 0.59, growth + 0.21 * mid.x - 0.11 * mid.z);
        honey *= 0.29 + 0.71 * smoothstep(0.049,0.14,UV.y);
        gem = mix(gem,vec3(1.22,0.38,0.013),honey);
        flare = mix(flare,vec3(1.8,1.08,0.27),honey);
        low = mix(low,vec3(0.19,0.023,0.003),honey);
        water *= 1.0 - 0.82 * honey;
    }
    if (zone == 2 && kind < 0.5) {
        float sea = smoothstep(0.76,0.93,growth + 0.125 * mid.z + 0.15 * (a.r - 0.5));
        sea *= 0.41 + 0.59 * smoothstep(0.038,0.12,UV.y);
        gem = mix(gem,vec3(0.025,0.71,0.9),sea);
        flare = mix(flare,vec3(0.41,1.62,1.19),sea);
        low = mix(low,vec3(0.001,0.069,0.21),sea);
    }
    if (zone == 3 && kind < 0.5) {
        float iso = growth + 0.046 * (seed - 0.5);
        float crest = 1.0 - smoothstep(0.009,0.031,abs(iso - 0.79));
        float haze = (smoothstep(0.59,0.62,iso) - smoothstep(0.642,0.68,iso));
        float arc = (1.0 - smoothstep(0.001,0.011,abs(iso - 0.718)));
        water += (crest * 0.84 + haze * 0.49 + arc * 0.38) * smoothstep(0.098,0.21,UV.y);
    }
    water = clamp(water, 0.0, 1.0);
    value = clamp(value + (density - 0.49) * 0.33 - 0.072 * band,0.045,1.41);
    vec3 body = low + gem * (value * value * 0.91) + flare * max(0.0, value - 0.85);
    body += (0.38 * gem + 0.12 * flare) * (1.0 - smoothstep(0.26,1.16,hit.w));
    body *= 0.86 + 0.40 * smoothstep(0.53,0.94,t);
    body = mix(body, (vec3(0.74,0.69,1.0) * (0.10 + 0.78 * value)) + gem * 0.11, water);
    body += (0.064 * veil + sparkle * 0.32 + a.b * 0.050 + 0.075 * b.b) * flare;
    vec3 sides = hex(far_point.xz);
    vec3 side = abs(sides);
    float shoulder = h + 0.26 - far_point.y - max(1.16 * vmax(sides), 0.97 * vmax(-sides));
    float side2 = max(min(side.x,side.y),min(max(side.x,side.y),side.z));
    float gap = hit.y > 0.2 ? 0.887 - vmax(side) : min(0.887-side2,shoulder);
    float caustic = square(max(0.0,1.0 - abs(gap) * 7.6));
    caustic *= smoothstep(0.19,0.79, 0.53 * a.r + 0.46 * b.g + 0.34 * returned.y);
    float corona = smoothstep(0.58,0.95,dot(echo,vec3(0.54,0.78,-0.28)));
    vec3 fire = mix(vec3(0.058,0.21,1.2),vec3(0.96,0.045,0.41),smoothstep(-0.44,0.82,returned.x + seed-0.53));
    fire = mix(fire,flare * 0.74,0.27);
    float lower = 1.0 - smoothstep(0.22,0.63,t);
    float sliver = smoothstep(0.24,0.91,first.x - second.y * 0.75 + 0.25 * shard);
    body += fire * (0.41 * caustic + 0.18 * corona + sliver * 0.135) * (0.56 + 0.82 * b.g);
    body += (0.091 + 0.52 * light) * lower * (0.81 * flare + gem) * (0.32 + a.r + 0.34 * shard);
    body += film(start,ray,hit.w,h,seed,returned) * (1.0 - small * 0.88);
    body += flare * square(max(0.0,1.0 - abs(growth - 0.83) * 21.0)) * (0.15 + 0.23 * shard);
    // The light seen through a rear edge broadens with the optical path.
    // Slightly offset RGB bands mimic dispersion without tracing three rays.
    float clear_zone = smoothstep(0.07,0.205,UV.y) * (1.0 - 0.79*water);
    float deep = smoothstep(0.83,2.43,path);
    float facet = clamp(0.44 + 0.45*first.x - 0.41*echo.y + 0.21*shard,0.0,1.0);
    body *= vec3(1.0) - clear_zone * deep * (0.32 + facet*0.68) * vec3(0.61,0.66,0.43);
    float spread = abs(gap) / (0.34 + 0.59*hit.w);
    vec3 width = vec3(0.033,0.061,0.086);
    vec3 edge_light = max(vec3(0.0),vec3(1.0) - abs(spread-width)*vec3(14.0,12.0,9.0));
    float pool = smoothstep(0.34,0.83,0.46*a.r + 0.26*b.g + 0.29*echo.y + 0.23*first.x);
    vec3 split_light = (vec3(0.36,0.63,0.91) + 0.33*flare) * edge_light*edge_light;
    body += clear_zone * (0.047 + pool*0.72) * split_light * (0.39 + 0.93*a.g);
    body += clear_zone * (gem + flare) * (0.077*facet + 0.065*internal) * caustic;
    if (zone == 4 && leader) {
        vec3 gold = silk(start,ray,hit.w,h,seed);
        body = body * (1.0 - 0.79 * smoothstep(0.08,0.71,gold.r)) + gold;
    }
    float lines = texture(veils, vec2(0.18 * dot(cell.xz,tangent) + seed, cell.y * 1.94)).r;
    float stria = smoothstep(0.58,0.78, lines) * (1.0 - smoothstep(0.02,0.19,abs(n.y))) * (1.0 - small);
    vec3 r = reflect(-VIEW,normal);
    vec3 spec = max(vec3(0), soft_boxes(r)) * fresnel;
    spec *= (0.54 + surface.g * 0.52 + stria * 0.56) * (0.43 + 0.82 * t);
    spec += vec3(0.047,0.067,0.16) * f;
    spec += vec3(0.64,0.70,1.0) * (UV.x * (0.038 + 0.48 * max(0.0,r.y)) + 0.012 * stria);
    float ao = mix(0.19,1.0,smoothstep(0.08,0.65,t)) * COLOR.a;
    vec3 shine = normalize(vec3(0.49, 0.84, -0.212));
    float bounce = smoothstep(0.76, 0.94, dot(returned, shine));
    body += vec3(0.23,0.54,1.15) * (bounce * 0.186 * (1.0 - t) + 0.039 * (1.0 - grape) * (1.0 - water));
    ALBEDO = body * ao + spec * (0.28 + 0.72 * ao);
}
