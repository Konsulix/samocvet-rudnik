shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D rock_map : source_color, repeat_enable, filter_linear_mipmap;
uniform vec4 bases[12];
uniform vec4 axes[12];
uniform int count;
uniform bool geode;
uniform float incline;
varying vec3 site;
varying flat vec4 orientation;

uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform float grape = 0.5;
uniform int zone = 0;
// (17.12, our genes on her glass — SpecimenBuilder._astra_amethyst) a rainbow film on every face (film_k); an
// anomaly turning the colour round (hue_shift, turns); in the leader (kind 2) the inclusions: dark specks (ink_k),
// milky clouds (cloud_k), a green chlorite phantom (chlorite_k), a pocket of water with its bubble (enh_k)
uniform float film_k = 0.0;
uniform float hue_shift = 0.0;
uniform float ink_k = 0.0;
uniform float cloud_k = 0.0;
uniform float chlorite_k = 0.0;
uniform float enh_k = 0.0;
// (17.12, playtest: «a plastic bottle») how solid the glass stands in our studio: 0 hers as she wrote it (seen through
// to whatever is behind, sharp and unbent — on her bare card nothing was), 1 all but opaque — her own traced view of
// the inside and the neighbours instead; band_k the colour zoning of growth an amethyst has, faint lighter layers
uniform float solid_k = 0.0;
uniform float band_k = 0.0;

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
    site = VERTEX;
    orientation = CUSTOM1;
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

vec3 hue_turn(vec3 c, float turns) {
    float a = turns * 6.2831853;
    vec3 k = vec3(0.57735);
    return c * cos(a) + cross(k, c) * sin(a) + k * dot(k, c) * (1.0 - cos(a));
}

float hash3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

// dark specks along the path through the prism: cells of a grid, a few holding a speck
float specks(vec3 p, vec3 ray, float reach, float seed) {
    float dark = 0.0;
    for (int i = 0; i < 7; ++i) {
        vec3 q = p + ray * reach * (float(i) + 0.5) / 7.0;
        vec3 c = floor(q * 5.0 + seed * 3.0);
        float h = hash3(c);
        if (h < 0.18) {
            vec3 at = (c + 0.25 + 0.5 * vec3(hash3(c + 1.7), hash3(c + 4.1), hash3(c + 9.3))) / 5.0 - seed * 0.6;
            vec3 w = at - p;
            float s = clamp(dot(w, ray), 0.0, reach);
            float d = length(w - ray * s);
            dark += 1.0 - smoothstep(0.012, 0.035, d);
        }
    }
    return min(dark, 1.0);
}

// a pocket of water (an ellipsoid in the prism) and its gas bubble at the top, rocking a little
vec4 pocket(vec3 p, vec3 ray, float h) {
    vec3 c = vec3(0.05, h * 0.45, 0.0);
    vec3 r = vec3(0.3, max(0.25, h * 0.16), 0.3);
    vec3 o = (p - c) / r;
    vec3 d = ray / r;
    float A = dot(d, d);
    float B = dot(o, d);
    float C = dot(o, o) - 1.0;
    float disc = B * B - A * C;
    if (disc < 0.0) return vec4(0.0);
    float t0 = (-B - sqrt(disc)) / A;
    if (t0 < 0.0) return vec4(0.0);
    float chord = 2.0 * sqrt(disc) / A;
    float edge = 1.0 - smoothstep(0.04, 0.32, chord);
    vec3 bc = c + vec3(0.05 * sin(TIME * 0.7), r.y * 0.6, 0.0);
    vec3 w = bc - p;
    float s = max(0.0, dot(w, ray));
    float bd = length(w - ray * s);
    float bub = 1.0 - smoothstep(0.11, 0.135, bd);
    float bring = smoothstep(0.06, 0.125, bd) * bub;
    return vec4(1.0, edge, bub, bring);
}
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
    return exp2(-vec2(5700.0,262.0) * rr / luster) * luster * (1.0 - 0.65 * abs(du));
}

vec3 silk(vec3 p, vec3 ray, float path, float height, float seed) {
    vec3 q = vec3(0.074,0.53 * height,-0.061) - p;
    vec2 gold = strand(q,ray,path,vec3(0.42,1.0,0.07));
    gold += strand(q + vec3(0.108,-0.17,-0.033),ray,path,vec3(0.49,1.0,0.12));
    gold += strand(q+vec3(-0.12,0.44,0.12),ray,path,vec3(-0.74,0.63,0.17));
    gold += strand(q + vec3(0.005,0.32,0.058),ray,path,vec3(-0.62,0.71,0.11));
    gold += strand(q+vec3(0.23,-0.08,-0.08),ray,path,vec3(0.32,1.0,0.49));
    gold += strand(q + vec3(-0.245,0.36,0.014),ray,path,vec3(0.1,1.0,0.58));
    gold += strand(q + vec3(-0.22,-0.44,0.13),ray,path,vec3(0.06,0.67,-0.85));
    gold += strand(q + vec3(0.053,-0.31,-0.039),ray,path,vec3(0.14,0.7,-0.76));
    float glow = max(0.0,gold.x-0.64);
    return (vec3(1.41,0.54,0.047) * gold.x + vec3(0.081,0.022,0.005) * gold.y
        + vec3(0.18,0.46,0.56) * glow) * (0.74 + 0.42 * seed);
}

// Trace the exit ray in specimen space. Each neighbouring growth has a
// finite, tapered proxy at its real position. No framebuffer copy or readback.
vec4 beyond(vec3 p, vec3 d, int owner, vec3 violet) {
    float nearest = 6.0;
    vec4 result = vec4(0.0);
    float grade = d.y+0.22*d.z-incline*d.x;
    float plane = (-p.y-0.22*p.z+incline*p.x)/min(-0.002,grade);
    vec3 ground = p+d*clamp(plane,0.0,5.0);
    if (!geode && grade < -0.01 && plane > 0.0 && length(ground.xz*vec2(0.8,1.08)) < 1.01) {
        nearest = plane;
        vec3 grit = textureLod(rock_map,ground.xz*0.52,1.0).rgb;
        vec3 grit_light = textureLod(veils,ground.xz*0.77,1.0).rgb;
        result = vec4(grit*(0.37+grit_light.g)*vec3(0.74,0.69,1.05) + violet*grit_light.g*0.23,0.53);
    }
    for (int i=0; i<12; ++i) {
        if (i>=count) break;
        if (i==owner) continue;
        vec4 a = axes[i];
        vec4 b = bases[i];
        vec3 w = p-b.xyz;
        float da = dot(d,a.xyz);
        float s = (da*dot(w,d)-dot(w,a.xyz)) * a.w/max(0.012,1.0-da*da*a.w);
        vec3 delta = a.xyz*clamp(s,0.0,1.08)-w;
        float t = dot(delta,d);
        vec3 v = delta-t*d;
        float r = b.w*(0.89-0.66*smoothstep(0.91,1.17,s));
        float r2 = dot(v,v)/(r*r);
        if (t > -0.06 && t < nearest && r2 < 1.0 && s < 1.18) {
            nearest = t;
            vec3 cut = normalize(v + d*sqrt(max(0.00001,r*r-dot(v,v))));
            float side = floor(3.0*dot(cut,vec3(0.67,0.52,0.46))+0.5)/3.0;
            float rim = smoothstep(0.72,1.0,r2);
            vec3 faceted = violet*(0.22+0.19*side) + vec3(0.19,0.20,0.38)*rim;
            result = vec4(faceted,0.74*(1.0-smoothstep(0.94,1.0,r2)));
        }
    }
    return result;
}

void fragment() {
    mat3 frame = mat3(east,up,north);
    vec3 normal = normalize(NORMAL);
    vec3 incidence = normalize(transpose(frame) * -VIEW);
    vec3 n = normalize(transpose(frame) * normal);
    vec3 ray = refract(incidence,n,0.645);
    float h = cell.w;
    float seed = COLOR.r;
    float kind = round(COLOR.g * 8.0);
    float t = clamp(cell.y / h,0.0,1.0);
    float edge = mod(round(UV.x),2.0);
    int owner = int(floor(UV.x*0.5+0.125));
    vec3 start = vec3(cell.x*0.86,cell.y,cell.z*0.86);
    vec4 hit = traverse(start,ray,h+0.26);
    vec3 far_point = start+ray*hit.w;
    vec3 reflected = reflect(ray,hit.xyz);
    float internal = 1.0-smoothstep(0.706,0.791,dot(ray,hit.xyz));
    vec4 next = traverse(far_point-0.004*hit.xyz,reflected,h+0.26);
    vec3 mid = start+ray*hit.w*0.48;
    vec3 returned = frame*reflected;
    vec3 first = frame*hit.xyz;
    vec3 second = frame*next.xyz;
    vec3 escaped = refract(ray,-hit.xyz,1.55);
    vec3 echo = reflect(reflected,next.xyz);
    vec3 exit_dir = mix(ray,escaped,0.66);
    vec3 rear = mix(far_point,far_point+reflected*next.w,internal);
    exit_dir = normalize(mix(exit_dir,reflected+0.24*echo,internal)+0.001*ray);
    float path = min(5.5,hit.w+0.61*internal*next.w);
    vec2 tangent = normalize(vec2(n.z+0.001,-n.x));
    vec3 a = texture(veils,vec2(dot(mid.xz,tangent),mid.y-0.32*mid.z)*0.188+seed).rgb;
    vec3 b = texture(veils,vec2(dot(rear.xz,tangent),rear.y-0.39*rear.z)*0.145-seed).rgb;
    float fog = smoothstep(0.515,0.78,a.r*0.55+b.r*0.45);
    float blend = clamp(0.80*grape + 0.38*(seed-0.51)+0.13*a.r,0.0,1.0);
    vec3 violet = mix(vec3(0.082,0.023,0.72),vec3(0.444,0.006,0.55),blend);
    float dye_k = 1.0 + 0.8 * solid_k;   // (solid: a deeper colour, the light no longer from behind)
    vec3 glow = mix(vec3(0.29,0.27,1.06),vec3(0.99,0.08,0.76),blend);
    vec3 hp = hex(mid.xz);
    float growth = (mid.y+1.03*vmax(abs(hp)))/h + (a.r-0.5)*0.033;
    float phantom = 0.0;
    if (hue_shift != 0.0) {
        violet = max(vec3(0.0), hue_turn(violet, hue_shift));
        glow = max(vec3(0.0), hue_turn(glow, hue_shift));
    }
    if (kind == 3.0) {
        violet = mix(vec3(0.076,0.061,0.37),vec3(0.42,0.86,1.13),smoothstep(0.19,0.82,t));
        glow = vec3(0.45,0.82,1.22);
    } else if (zone==1) {
        float honey = 1.0-smoothstep(0.45,0.605,growth+0.21*mid.x-0.11*mid.z);
        violet = mix(violet,vec3(1.19,0.41,0.019),honey);
        glow = mix(glow,vec3(1.5,0.93,0.21),honey);
    } else if (zone==2) {
        float sea = smoothstep(0.72,0.94,growth+0.113*mid.z+0.13*(a.r-0.5));
        violet = mix(violet,vec3(0.025,0.66,0.97),sea);
        glow = mix(glow,vec3(0.31,1.2,1.24),sea);
    } else if (zone==3) {
        float iso = growth+0.046*(seed-0.5);
        phantom = 0.45*(1.0-smoothstep(0.005,0.026,abs(iso-0.79)))
                + 0.22*(1.0-smoothstep(0.013,0.044,abs(iso-0.63)))
                + 0.35*(1.0-smoothstep(0.001,0.010,abs(iso-0.718)));
    }
    // Beer absorption through the chord, including the internally reflected leg.
    float optical = path*(0.23+0.79*UV.y)*(0.57+0.56*smoothstep(0.05,0.80,t));
    optical *= 0.78+0.38*a.r+0.24*fog;
    float dye = 1.0-exp2(-1.43*optical*dye_k);
    vec3 transmission = exp2(-optical*(vec3(1.73,2.38,1.05)-0.84*violet));
    float face = clamp(0.54 + 0.40*first.y - 0.26*first.x + 0.25*returned.y,0.08,1.0);
    float split = clamp(0.42 - 0.38*second.y + 0.33*(frame*echo).y,0.0,1.0);
    float key = mix(face,split,0.75*internal);
    float light = 0.073 + 0.80*key*key + 0.113*b.g + 0.13*internal;
    vec3 body = violet*(light+0.12*fog)*dye*(1.17-0.62*smoothstep(0.94,2.4,optical));
    body += transmission * vec3(0.15,0.145,0.22) * (0.17+0.75*key);
    vec3 sides = hex(far_point.xz);
    vec3 side = abs(sides);
    float shoulder = h+0.26-far_point.y-max(1.16*vmax(sides),0.97*vmax(-sides));
    float side2 = max(min(side.x,side.y),min(max(side.x,side.y),side.z));
    float gap = hit.y > 0.2 ? 0.887-vmax(side) : min(0.887-side2,shoulder);
    float caustic = square(max(0.0,1.0-abs(gap)*8.4));
    body += glow*(0.32*caustic+0.05*internal)*(0.13+b.g)*(0.29+key);
    body += (vec3(0.39,0.38,0.62)*phantom + vec3(0.049,0.028,0.067)*fog) * (0.23+a.g);
    body += film(start,ray,hit.w,h,seed,returned)*0.48;
    float alpha = 0.15+0.54*dye+0.103*internal+0.11*fog+0.23*phantom;
    if (band_k > 0.0 && zone != 3) {
        // growth layers by her phantom's own formula (zone 3), fainter and at other levels: the colour zoning any
        // amethyst shows — pale wavy layers across the prism — so the glass reads as a stone, not a bottle
        float iso = growth + 0.05 * (a.r - 0.5) + 0.046 * (seed - 0.5);
        float layers = 0.45 * (1.0 - smoothstep(0.006, 0.03, abs(iso - 0.86)))
                + 0.3 * (1.0 - smoothstep(0.01, 0.045, abs(iso - 0.55)))
                + 0.35 * (1.0 - smoothstep(0.003, 0.014, abs(iso - 0.7)))
                + 0.2 * (1.0 - smoothstep(0.012, 0.05, abs(iso - 0.4)));
        layers *= band_k * smoothstep(0.05, 0.22, t);
        body += vec3(0.39, 0.38, 0.62) * layers * (0.23 + a.g);
        alpha += 0.23 * layers;
    }
    if (kind == 2.0) {
        if (chlorite_k > 0.0) {
            float iso = growth + 0.05 * (a.g - 0.5);
            float shell = (1.0 - smoothstep(0.006, 0.03, abs(iso - 0.58))) * (0.5 + 0.8 * b.r);
            body += vec3(0.05, 0.28, 0.08) * shell * chlorite_k * 1.6;
            alpha += 0.3 * shell * chlorite_k;
        }
        if (cloud_k > 0.0) {
            float milk = smoothstep(0.36, 0.62, a.r * 0.6 + b.g * 0.4) * (1.0 - smoothstep(0.75, 1.0, t));
            body = mix(body, vec3(0.5, 0.46, 0.58) * (0.55 + key), milk * 0.8 * cloud_k);
            alpha += 0.25 * milk * cloud_k;
        }
        if (ink_k > 0.0) {
            float ink = specks(start, ray, hit.w, seed) * ink_k;
            body *= 1.0 - 0.85 * ink;
            alpha += 0.35 * ink;
        }
        if (enh_k > 0.0) {
            vec4 pk = pocket(start, ray, h) * enh_k;
            body = mix(body, body * 0.45 + vec3(0.07, 0.09, 0.14) * (0.4 + key), pk.x * 0.7);
            body *= 1.0 - 0.85 * pk.y;
            body = mix(body, vec3(0.85, 0.88, 1.0) * (0.45 + key), pk.z * 0.8);
            body *= 1.0 - 0.8 * pk.w;
            alpha += 0.3 * pk.x + 0.4 * pk.z + 0.3 * pk.y;
        }
    }
    if (UV.y > 0.16) {
        vec3 p = site+turn(orientation,rear-start)*UV.y;
        vec4 scene = beyond(p,turn(orientation,exit_dir),owner,violet);
        body = mix(body,body*0.38+scene.rgb*(0.31+transmission),scene.a*(1.0-0.6*solid_k));
        alpha += scene.a*0.18;
    }
    if (zone==4 && kind==2.0) {
        vec3 silk_light = silk(start,ray,hit.w,h,seed);
        float mask = smoothstep(0.08,0.82,silk_light.r);
        body = body*(1.0-0.76*mask)+silk_light;
        alpha += 0.52*mask;
    }
    if (kind==3.0) alpha += 0.34;
    float grazing = pow(1.0-clamp(dot(normal,VIEW),0.0,1.0),4.0);
    vec3 r = reflect(-VIEW,normal);
    vec3 panel = max(vec3(0.0),soft_boxes(r));
    vec3 spec = panel*(0.038+0.12*grazing)*(0.58+0.64*t)*(0.85+0.24*b.g);
    spec += vec3(0.46,0.53,0.72)*(0.44*grazing+edge*(0.018+0.16*max(0.0,r.y)));
    // A long reflected window is clipped by the actual facet. Its footprint
    // tracks the reflected view, rather than a timer or a point sprite.
    float across = dot(cell.xz,tangent);
    float offset = across*0.49+r.x+0.31*r.y;
    float window = 1.0-smoothstep(0.067,0.151,abs(offset+0.61));
    float soft = 1.0-smoothstep(0.02,0.115,abs(offset-0.67));
    float cut = smoothstep(0.06,0.88,t)*(1.0-smoothstep(0.75,1.0,abs(n.y)));
    float reflection = (0.32*window+0.23*soft)*(0.36+0.64*cut);
    spec += vec3(0.74,0.87,1.0)*reflection*(0.88+0.18*b.g);
    float caustic_band = abs(gap)/(0.28+0.59*hit.w);
    vec3 split_light = max(vec3(0.0),vec3(1.0)-abs(caustic_band-vec3(0.039,0.060,0.081))*vec3(14.0,12.0,10.0));
    body += split_light*split_light*vec3(0.23,0.39,0.71)*(0.1+0.83*key)*(0.28+0.71*a.g);
    if (film_k > 0.0) {
        float fh = fract(0.9 * dot(r, vec3(0.6, 0.8, 0.3)) + 0.7 * t + 1.7 * seed + 0.25 * b.g);
        vec3 rainbow = 0.5 + 0.5 * cos(6.2831853 * (fh + vec3(0.0, 0.33, 0.67)));
        spec += rainbow * film_k * (0.05 + 0.42 * grazing) * (0.6 + 0.6 * b.g);
    }
    float ao = mix(0.21,1.0,smoothstep(0.05,0.61,t))*COLOR.a;
    float a0 = clamp(alpha+0.48*grazing+0.45*vmax(spec),0.16,0.97);
    vec3 lit = (body*ao+spec*(0.42+0.58*ao)) / (0.35+0.65*a0);
    // (solid: what showed through her glass was the dark studio behind — kept, as a deep violet inside the stone,
    // while the things behind are hidden)
    ALPHA = mix(a0, 0.97, solid_k);
    ALBEDO = mix(lit, lit * a0 + violet * 0.09 * (1.0 - a0), solid_k);
}
