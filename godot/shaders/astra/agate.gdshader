shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform mat3 frame_basis;
uniform bool mounted_sections = false;
uniform sampler2D field : repeat_disable, filter_linear;
uniform sampler2D years : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 core : source_color;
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
uniform bool loose = false;
uniform sampler2D internal : repeat_disable, filter_linear_mipmap;
uniform bool woven = false;
uniform bool winter = false;
uniform vec4 frond;
uniform float snow_span;
uniform vec4 levels;
uniform vec3 pipe_0;
uniform vec3 pipe_1;
uniform vec3 pipe_2;
uniform vec2 bore;
uniform vec4 nodule_0;
uniform vec4 nodule_1;
uniform vec4 nodule_2;
uniform vec3 botryoid : source_color;
uniform vec3 bench;
uniform vec2 carnelian;
uniform vec4 colony;
uniform vec3 pool_hue : source_color;
uniform vec2 dendrite_axis;
uniform vec4 lake;
uniform vec4 film;
uniform vec2 film_axis;

varying vec3 site;
varying flat mat3 frame;
varying flat vec4 spin;

#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/common/zoned.gdshaderinc"
// Keep the original material parameters for external callers. In the
// shared includes these two names describe local optical quantities.
#define depth inclusion_depth
#include "res://shaders/astra/common/dendrite.gdshaderinc"
#define grain film_grain
#include "res://shaders/astra/common/rainbow.gdshaderinc"
#undef grain
#define veils grain
#include "res://shaders/astra/common/enhydro.gdshaderinc"
#undef veils
#undef depth

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX) * frame_basis;
    site = transpose(frame_basis) * VERTEX;
    if (mounted_sections) {
        mat3 orientation = mat3(rotate_by(CUSTOM1,vec3(1.,0.,0.)),
                                 rotate_by(CUSTOM1,vec3(0.,1.,0.)),
                                 rotate_by(CUSTOM1,vec3(0.,0.,1.)));
        m = mat3(MODELVIEW_MATRIX) * orientation;
        site = CUSTOM0.xyz;
    }
    frame = mat3(normalize(m[0]), normalize(m[1]), normalize(m[2]));
    spin = vec4(0,0,0,1);
}

vec4 relief(vec2 xy) {
    return textureLod(field, xy * uv_scale + 0.5, 0.0);
}

vec3 stone(vec3 p, vec3 w, float chip, vec4 mist, vec4 fine, vec3 grit) {
    vec3 loc = p * vec3(0.31,0.37,0.33) + phase;
    vec3 rgb = texture(lava,loc.xy).rgb * w.z + texture(lava,loc.zy).rgb * w.x
             + texture(lava,loc.xz).rgb * w.y;
    float light = dot(rgb,vec3(0.36,0.45,0.19));
    float patch = 0.58 * mist.r + 0.34 * fine.g + 0.15 * grit.y;
    float old = smoothstep(0.13,0.81,patch + 0.44 - 0.69 * chip);
    vec3 clean = vec3(0.10,0.106,0.121);
    vec3 skin = vec3(0.148,0.091,0.055);
    if (rock == 1) {
        clean = vec3(0.294,0.278,0.255);
        skin = vec3(0.184,0.147,0.103);
    }
    if (rock == 2) {
        clean = vec3(0.066,0.051,0.053);
        skin = vec3(0.116,0.056,0.039);
    }
    float flaw = 0.62 * fine.a + 0.81 * mist.a;
    float pores = 1.0 - smoothstep(0.13,0.57,flaw + 0.13 * old) * 0.74;
    float seam = p.z + p.x * sin(phase) * 0.45 - p.y * cos(phase) * 0.52 + 0.119 * mist.r;
    float crack = abs(seam + 0.29 + 0.041 * fine.b);
    float joint = 1.0 - smoothstep(0.0,0.018,crack);
    float halo = 1.0 - smoothstep(0.006,0.089,crack);
    vec3 host = mix(clean,skin,old);
    host = mix(host,vec3(0.178,0.126,0.076),halo * smoothstep(0.14,0.82,mist.g));
    host *= (0.21 + 2.93 * light) * (0.61 + 0.73 * patch);
    float feldspar = smoothstep(0.37,0.58,light + 0.16 * fine.a + 0.12 * grit.x);
    host += vec3(0.075,0.069,0.065) * feldspar * (0.3 + chip);
    // Chipped grains on fresh faces and pits in the older crust. Keep
    // the low frequency shade of the scan independent of the microrelief.
    float grain_edge = dot(grit.xy,vec2(-0.49,0.76));
    float grit_light = max(0.17, 1.0 + 0.58 * grain_edge - 0.41 * dot(grit.xy,grit.xy));
    return host * pores * (1.0 - 0.65 * joint) * (0.74 + 0.48 * fine.g) * grit_light;
}

// The wall turns inward behind the saw cut. A second, older surface is
// exposed around the base of a break, where the rind has not worn away.
float inset(vec3 p) {
    float low = max(0.0,0.154 - p.z);
    return low * (0.068 + 0.93 * low);
}

// The growth fronts have a shallow curvature in z. A polished face cuts
// cleanly across them, whereas a chipped lip exposes the older deposits.
float clock_at(vec3 p, vec4 f, vec4 cloud) {
    float z = p.z - 0.17;
    float shift = z * (0.045 + 0.058 * p.x) - z * z * 0.71;
    float veins = 0.008 * (cloud.g - 0.5) + 0.006 * (cloud.r - 0.5);
    float shoulder = 1.0 - smoothstep(0.018,0.142,f.a);
    float skirt = mix(f.r + shift, f.a - inset(p), shoulder * smoothstep(0.0,0.20,-z));
    float k = (skirt + veins) / horizon;
    return k + sin(9.0 * k + phase) * 0.042 * (cloud.r - 0.5);
}

float pipe_dist(vec2 p, vec3 mouth) {
    vec2 d = p - mouth.xy;
    return length(vec2(d.x + 0.105 * d.y, d.y * 1.15)) * mouth.z;
}

float earlier(float a, float b, float radius) {
    float joint = max(0.0,radius - abs(a-b));
    return min(a,b) - joint * joint * 0.25 / radius;
}

// A needle is intersected between two intervals of silica. Its growth
// front advances along its own branch, independently of the observer.
vec4 rime(vec3 q, vec3 d, float pixel, int plane, float clock) {
    vec2 axis = frond.zw;
    vec2 up = vec2(-axis.y,axis.x);
    vec2 xy = q.xy - frond.xy;
    vec2 uv = vec2(dot(xy,axis),dot(xy,up)) / snow_span + 0.5;
    vec2 tile = plane == 0 ? vec2(0) : (plane == 1 ? vec2(1,0) : vec2(0,1));
    float lod = clamp(log2(max(pixel * 394.0 / snow_span,1.0)),0.0,4.0);
    vec4 leaf = textureLod(internal,0.5 * (tile + clamp(uv,vec2(0.002),vec2(0.998))),lod);
    float reach = max(abs(uv.x - 0.5),abs(uv.y - 0.5));
    if (leaf.r < 0.007 || reach > 0.498) { return vec4(0); }
    vec3 part = leaf.gba / leaf.r;
    vec2 slope = 2.0 * part.yz - 1.0;
    vec2 n = slope.x * axis + slope.y * up;
    vec3 face_n = normalize(vec3(n * 1.23,1.0));
    vec3 glint = bank_light(frame * reflect(d,face_n));
    // A thick central vein survives thawing longer than the fine shoots
    // behind it. Several junctions stay visible even at minimum growth.
    float cycle = 0.5 + 0.5 * cos(0.72 * clock + phase + 1.71 * float(plane));
    float life = mix(plane == 0 ? 0.646 : 0.513,1.003,cycle);
    float edge = 1.0 - smoothstep(life - 0.07, life + 0.048,part.x);
    float mask = 1.0 - exp2(-leaf.r * (2.42 + 0.54 * lod));
    float frost = smoothstep(-0.32,0.91,dot(face_n,vec3(-0.63,0.71,0.31)));
    float facet = 0.78 + 0.22 * smoothstep(0.14,0.51,dot(slope,slope));
    vec3 ice = mix(vec3(0.059,0.21,0.36),vec3(0.91,1.01,1.03),frost) * facet + 0.22 * glint;
    return vec4(ice,mask * edge);
}

// The common seam is centred at 0.53 of its host height. Use section
// coordinates so the direction of growth stays fixed as the card turns.
vec4 branches(vec3 p, vec3 d, float pixel, out float at) {
    at = (colony.z-p.z)/d.z;
    if (at <= 0.0) { return vec4(0.0); }
    vec3 side = vec3(dendrite_axis,0.0);
    vec3 up = vec3(-dendrite_axis.y,dendrite_axis.x,0.0);
    mat3 axes = transpose(mat3(side,up,vec3(0,0,1)));
    vec3 start = axes * (p-colony.xyz) / colony.w;
    vec3 ray = axes * d;
    float reach = (at + 1.56*colony.w) / colony.w;
    return dendrite(start + vec3(0,1.908,0),ray,reach,vec3(1,0,0),3.6,pixel/colony.w);
}

vec3 chalcedony(vec3 start, vec3 ray, float pixel, vec4 surface, float fog, float clock) {
    // Stratified sampling of extinction and backscatter. Resolve the
    // finest milk lines at entry, and let clear layers see the rock bed.
    vec3 p = start;
    vec3 d = ray;
    vec3 sum = vec3(0);
    vec3 transmission = vec3(1);
    float step_len = 0.008;
    float t = 0.0;
    float lod = clamp(log2(max(pixel * 460.0 / horizon, 1.0)),0.0,4.75);
    vec4 wall = surface;
    vec3 q = p;
    int plane = (winter && d.z < -0.08 && surface.r > 0.67 * horizon) ? 0 : 3;
    bool included = colony.w > 0.0 || lake.w > 0.0;
    bool dark = colony.w > 0.0 && dendrite_tint.w > 0.7;
    float at = 100.0;
    float gas = 0.0;
    float gain = 1.0;
    vec4 seam = vec4(0);
    vec3 bent = d;
    if (included && surface.r > horizon*0.62 && d.z < -0.08) {
        if (lake.w > 0.0) {
            // fluid() takes the sight line of its host. The entrance
            // face has already refracted that line into chalcedony.
            seam = fluid((p-lake.xyz)/lake.w,-d,phase,core.rgb,bent,gain,at,gas);
            at *= lake.w;
        } else {
            seam = branches(p,d,pixel,at);
        }
    }
    bool pending = seam.a > 0.001 && at > 0.0;
    for (int i = 0; i < 12; i++) {
        float delta = step_len;
        bool hit = false;
        if (plane < 3) {
            float dist = (0.062 - 0.14 * float(plane) - p.z) / d.z;
            hit = dist <= t + step_len;
            if (hit) { delta = max(0.00001,dist - t); }
        }
        bool encounter = pending && at <= t+delta;
        if (encounter) { delta = max(0.00001,at-t); }
        q = p + d * (t + 0.42 * delta);
        wall = relief(q.xy);
        float margin = wall.a - inset(q);
        float free = min(wall.g - q.z, min(q.z - wall.b - 0.062, margin + 0.026));
        if (loose) {
            margin = wall.a;
            free = min(wall.g-q.z,q.z-wall.b);
        }
        if (free < -0.003 && i > 0) { break; }
        vec2 uv = vec2(q.x + 0.73*q.z, q.y - 0.59*q.z);
        vec4 cloud = textureLod(grain, uv * 0.68 + phase, lod * 0.47);
        float k = clock_at(q, wall, cloud);
        if (loose && q.z < -0.07) {
            // Return of the bands around the back of a free nodule.
            float retreat = max(0.0,-0.18-q.z);
            float skin_age = (wall.r - 1.37*retreat*retreat + 0.024*(cloud.g-0.5)) / horizon;
            k = mix(k,skin_age,smoothstep(0.07,0.27,-q.z));
        }
        float pupil = 2.0;
        float skin = 0.0;
        if (nodule_0.w > 0.0) {
            float first = nodule_0.w - length(q - nodule_0.xyz);
            float second = nodule_1.w - length(q - nodule_1.xyz);
            float third = nodule_2.w - length(q - nodule_2.xyz);
            float growth = -earlier(-first,earlier(-second,-third,0.22),0.29);
            growth += 0.019 * (cloud.r - 0.5) + 0.009 * (cloud.g - 0.5);
            float shell = min(growth,0.83 * wall.a + 0.028);
            k = mix(shell / horizon, k * 0.78, 0.48);
            skin = max(1.0 - smoothstep(-0.052,0.03,growth),
                       smoothstep(0.001,0.046,q.z - dot(bench.xy,q.xy) - bench.z));
        }
        if (levels.w > 0.0) {
            float height_lake = (dot(q.xy,levels.xy) - levels.z + 0.043 * (q.z - 0.17)) / levels.w;
            // The liquid level races the slower deposits on the sides.
            // Where they meet the horizontal layers bend into the walls.
            height_lake += (cloud.g - 0.5) * 0.009 + (cloud.r - 0.5) * 0.021;
            float old = k + 0.19 * smoothstep(0.16,0.53,k);
            float sediment = 0.186 + 0.548 * max(height_lake,0.0) + 1.18 * max(0.0,height_lake-1.0);
            k = earlier(old,sediment,0.156);
        } else if (pipe_0.z > 0.0) {
            vec2 radial = q.xy - bore * (q.z - 0.17) + 0.028 * (cloud.gr - 0.5);
            pupil = min(pipe_dist(radial,pipe_0),min(pipe_dist(radial,pipe_1),pipe_dist(radial,pipe_2)));
            float extra = 0.012 + 0.724 * pupil + (cloud.r - 0.5) * 0.059;
            k = earlier(k,extra,0.251);
        }
        vec4 stage = textureLod(years, vec2(k, 0.5), lod);
        float growth_level = k;
        if (skin > 0.001) {
            float opal = 0.04 + 0.93 * cloud.r * cloud.g;
            vec3 coat = botryoid * (0.28 + opal) + vec3(0.12,0.11,0.09) * opal;
            stage = mix(stage,vec4(coat,0.15 + 0.43 * opal),skin);
        }
        if (pupil < 0.21) {
            vec3 bore_fill = mix(vec3(0.014,0.019,0.027),vec3(0.32,0.39,0.44),cloud.r * cloud.g);
            stage = mix(vec4(bore_fill,0.56),stage,smoothstep(0.06,0.21,pupil));
        }
        if (woven) {
            vec4 lane = textureLod(internal, q.xy * uv_scale + 0.5, 0.0);
            vec2 z = (vec2(q.z - 0.129) - lane.zw) * 9.0;
            vec2 dist = sqrt(lane.xy * lane.xy + z * z);
            float radius = min(dist.x,dist.y) + 0.063 * (cloud.g - 0.5) + 0.09 * (cloud.r - 0.5);
            float wrap = (1.0 - smoothstep(0.90,1.065,radius)) * smoothstep(0.004,0.074,wall.a);
            float strand = smoothstep(-0.057,0.057,dist.x - dist.y);
            float log_pos = clamp(1.11 - 1.06 * radius, 0.0, 0.99);
            growth_level = mix(k,log_pos,wrap);
            vec4 band = textureLod(years,vec2(log_pos,0.5),lod+1.23);
            band.rgb = mix(band.rgb, band.rgb * vec3(1.0,1.03,0.82) + vec3(0.038,0.069,0.072), strand);
            stage.rgb = mix(stage.rgb * 0.50, core.rgb * 0.31, 0.44);
            stage = mix(stage,band,wrap);
            k = min(k,0.99);
        }
        if (k > 0.976) {
            float milk = smoothstep(0.976, 1.026 + 0.05 * core.a, k);
            float floc = smoothstep(0.26,0.84,0.53 * cloud.r + 0.47 * cloud.g);
            float silk = 1.0 - smoothstep(0.002,0.037,abs(cloud.r - 0.44 - 0.11 * cloud.g));
            vec3 ice = core.rgb * (0.52 + floc * 0.91);
            ice += vec3(0.49,0.58,0.61) * (0.27 * floc * floc + 0.23 * silk) * core.a;
            stage.rgb = mix(stage.rgb, ice, milk);
            stage.a = mix(stage.a, 0.13 + 0.46 * core.a + 0.21 * cloud.g, milk);
        }
        // The earliest silica is cloudy and pitted by the old lava. It
        // scatters before the underlying bands, including on steep cuts.
        float rind = (1.0 - smoothstep(-0.005,0.094,margin + 0.043 * (cloud.g - 0.5)))
                * (1.0 - smoothstep(0.045,0.23,q.z));
        vec3 wax = mix(vec3(0.032,0.036,0.053),vec3(0.37,0.51,0.57),cloud.r * cloud.g);
        stage = mix(stage,vec4(wax + 0.17 * stage.rgb,0.77),rind);
        float scatter = (4.6 + 149.0 * stage.a * stage.a) * fog;
        scatter *= 0.52 + 0.75 * cloud.g + 0.87 * cloud.a;
        vec3 absorption = (vec3(1.0) - sqrt(stage.rgb)) * vec3(17.0,14.0,12.0);
        if (carnelian.y > 0.0) {
            // Register the shared pair of oxide-rich layers inside the
            // actual carnelian episode, including along a twisted vein.
            float level = (growth_level-carnelian.x)*carnelian.y + 0.47;
            if (level > 0.0 && level < 1.0) {
                float milk = growth_zones(level,cloud.g,cloud.r,vec3(0.1,2.4,4.2),
                        vec3(0.0,0.51,0.96),absorption);
                scatter *= 1.0 + 0.12 * milk;
            }
        }
        if (winter) {
            float clear = smoothstep(0.985,1.15,k);
            stage.rgb = mix(stage.rgb, vec3(0.009,0.082,0.173) * (0.32 + cloud.g + 0.56 * cloud.r), clear);
            scatter = mix(scatter,2.4 + 0.94 * cloud.g,clear);
            absorption = mix(absorption,vec3(3.54,1.65,1.01),clear);
        }
        float clear = 0.0;
        if (included) {
            // A late clear pool is bounded by the same growth fronts
            // as its enclosing agate. The far side is milkier, so an
            // oxide colony casts a silhouette against the last fill.
            float age = wall.r/horizon + 0.066*(cloud.g-0.5);
            clear = lake.w > 0.0 ? smoothstep(0.84,1.04,age) : smoothstep(0.93,1.16,age);
            float z = lake.w > 0.0 ? lake.z : colony.z;
            float width = lake.w > 0.0 ? lake.w : colony.w;
            float back = smoothstep(0.0,0.34,(z - q.z)/width);
            vec3 tint = dark ? vec3(0.013,0.049,0.083) : mix(vec3(0.66,0.73,0.77),pool_hue,0.47);
            if (lake.w > 0.0) {
                tint = (0.09 + 0.87*pool_hue) * (0.48 + 0.92*cloud.r);
            }
            tint = mix(tint, core.rgb, 0.21) * (0.53 + 0.76*cloud.g + 0.25*cloud.r);
            stage.rgb = mix(stage.rgb,tint,clear);
            scatter = mix(scatter,1.18+0.74*cloud.g+back*16.0,clear);
            absorption = mix(absorption,vec3(1.71,0.92,0.69),clear);
        }
        vec3 atten = exp2(-(absorption + scatter) * delta);
        float light = (0.34 + cloud.r * 0.79 + 0.29 * cloud.b) * exp2(-t * 5.2);
        vec3 source = stage.rgb * light + vec3(0.078,0.092,0.106) * cloud.a;
        sum += transmission * source * (1.0 - atten) * scatter / (scatter + absorption);
        transmission *= atten;
        if (irid_area > 0.0 && i == 1 && d.z < -0.07 && wall.r < vug) {
            // A healed parting just below the window. Both the footprint
            // and the incidence angle are measured on the bent ray.
            vec2 offset = q.xy-film.xy;
            vec2 v = vec2(dot(offset,film_axis),dot(offset,vec2(film_axis.y,-film_axis.x)));
            float radius = length(v*vec2(1.0,film.w)) / film.z;
            if (radius < 1.42 || irid_area >= 0.9999) {
                vec3 normal = normalize(vec3(0.44*film_axis + (cloud.rg-0.5)*0.46,1.0));
                vec2 patch = vec2(radius,1.0);
                vec2 uv_film = v*vec2(2.94,3.8) + vec2(0.81,-0.75)*k;
                float strength = 1.34 / (0.73 + irid_area);
                vec3 shine = rainbow(patch,uv_film,abs(dot(normal,d)),cloud.rgb,phase*0.23,strength);
                // Soft shoulders on bright interference maxima, especially
                // over an inclusion seen through the same clear pool.
                shine /= 1.0 + 1.9*hi(shine);
                shine *= 1.0 - 0.64*clear;
                shine = mix(shine,vec3(dot(shine,vec3(0.2,0.6,0.2))),0.13);
                sum += transmission * shine * (0.41 + 0.59*sqrt(stage.rgb)) * smoothstep(0.0,0.07,margin);
            }
        }
        if (hi(transmission) < 0.012) { break; }
        t += delta;
        if (encounter) {
            // Attenuate the returning light by exactly the path already
            // travelled. Only the continuation sees the liquid deflection.
            float a = clear * seam.a;
            if (lake.w > 0.0) {
                sum += transmission * water_color * gas * clear * 2.26;
                sum += transmission * seam.rgb * a * 0.83;
                transmission *= (1.0 - 0.95*a) * mix(1.0,gain,a);
                p += t * (d-bent);
                d = bent;
            } else {
                sum += transmission * seam.rgb * a * (dark ? 0.57 : 0.9);
                transmission *= 1.0 - a;
            }
            pending = false;
        } else if (hit) {
            if (k > 0.965 && p.z > 0.062 - 0.14 * float(plane)) {
                vec4 frost = rime(p+d*t,d,pixel,plane,clock);
                frost.a *= smoothstep(0.965,1.12,k);
                sum += transmission * frost.rgb * frost.a * 1.28;
                transmission *= 1.0 - frost.a;
            }
            plane++;
        } else {
            step_len *= 1.68;
        }
    }
    vec3 bed = loose ? core.rgb : texture(lava, q.xy * 0.64 + phase).rgb;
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
    float cut = f.a - inset(p) + 0.021 * (fine.g - 0.5) + 0.023 * (mist.g - 0.5);
    float edge = smoothstep(-0.012,0.054,cut);
    float pocket = smoothstep(vug - 0.003,vug + 0.17 * depth, f.r);
    vec3 perturbed = frame * vec3(mist.b - 0.5, fine.b - 0.5, fine.g - 0.5);
    if (!loose && (UV.x < 0.0 || cut < -0.006)) {
        vec3 w = n*n;
        w = max(w*w, vec3(0.0001));
        w /= sum3(w);
        // Project the fractured scan onto the actual sides, so pores
        // stay round even in profile. The finer cut crosses the bedding.
        vec3 loc = p * 0.76 + phase;
        vec2 a = texture(lava_bump,loc.xy).xy * 2.0 - 1.0;
        vec2 b = texture(lava_bump,loc.zy).xy * 2.0 - 1.0;
        vec2 c = texture(lava_bump,loc.xz).xy * 2.0 - 1.0;
        vec2 detail = texture(lava_bump,uv.yx * 1.93 - phase).xy * 2.0 - 1.0;
        vec3 relief_n = vec3(a,0.0)*w.z + vec3(0.0,b.y,b.x)*w.x + vec3(c.x,0.0,c.y)*w.y;
        vec3 grit = vec3(a*w.z + b*w.x + c*w.y + 0.79*detail,0.0);
        vec3 grain_n = relief_n + 0.78*vec3(detail.yx,0.58*detail.x-0.67*detail.y);
        grain_n -= n * dot(n,grain_n);
        NORMAL = normalize(mix(NORMAL,facet,0.63) + frame * grain_n * 1.08 + perturbed * 0.37);
        vec3 material = stone(p,w,UV2.x,mist,fine,grit);
        float ao = UV.x < 0.0 ? 1.0 : 1.0 - 0.72 * smoothstep(-0.128,0.025,cut);
        ao *= UV2.y;
        ALBEDO = material * ao;
        ROUGHNESS = clamp(0.89 + 0.07 * fine.g - 0.21 * UV2.x + 0.18 * grit.x,0.47,1.0);
        SPECULAR = 0.065 + 0.15 * UV2.x;
    } else {
        float bud = nodule_0.w > 0.0 ? smoothstep(0.01,0.06,p.z - dot(bench.xy,p.xy) - bench.z) : 0.0;
        float broken = smoothstep(1.0,1.88,UV.y);
        float chip = max(clamp(UV.y,0.0,1.0), pocket) * (1.0 - 0.82 * bud);
        if (loose && UV.x < 0.0) { chip = 0.73; }
        chip = max(chip,broken);
        float salt = (0.014 + 0.18 * chip) * (0.52 + wear * 0.68);
        float side = (1.0 - smoothstep(0.38,0.86,n.z)) * (1.0 - smoothstep(0.05,0.18,cut));
        NORMAL = normalize(mix(NORMAL,facet,mix((0.42 - 0.35 * side) * chip,0.86,broken)) + perturbed * salt);
        vec3 d = transpose(frame) * refract(-VIEW,NORMAL,0.651);
        float fog = (0.66 + 0.52 * wear) * (0.42 + 0.86 * mist.r + 0.36 * mist.g);
        fog *= 1.0 + 0.72 * broken;
        vec3 light = chalcedony(p,d,pixel,f,fog,TIME);
        float dry = min(1.16,0.45 * chip + 0.36 * wear + 0.34 * fine.a + 0.59 * side);
        float ao = (0.58 + 0.42 * edge) * (1.0 - pocket * 0.9) * (0.48 + 0.52 * UV2.y);
        float fresnel = 0.035 + 0.95 * pow(1.0 - clamp(dot(NORMAL,VIEW),0.0,1.0),5.0);
        vec3 r = reflect(-VIEW,NORMAL);
        vec3 reflection = bank_light(r) * fresnel * (0.99 - 0.59 * dry);
        float window = panel(r,vec3(-0.41,0.54,0.735),vec3(0.873,0,0.487),vec2(0.20,0.028),0.053);
        reflection += vec3(0.84,0.92,1.0) * fresnel * window * (3.4 - 2.4 * dry);
        // A bank with a sharp cut-off leaves a grey crescent on a
        // small dome. Its unpolished skin sees a broad wash of sky.
        if (nodule_0.w > 0.0) {
            float skin = smoothstep(-0.012,0.034,p.z - dot(bench.xy,p.xy) - bench.z);
            float sky = smoothstep(-0.48,1.0,r.y - 0.39*r.x);
            skin = max(skin,1.0-smoothstep(0.71,0.96,dot(NORMAL,VIEW)));
            reflection = mix(reflection,(0.35+botryoid)*sky*min(0.064,fresnel),skin);
        }
        float polish = 1.0;
        if (woven) {
            // In the troughs, each strand hides the lamps from its neighbour.
            vec4 lane = textureLod(internal,p.xy * uv_scale + 0.5,0.0);
            vec2 z = (vec2(p.z - 0.129) - lane.zw) * 9.0;
            vec2 radius_sq = lane.xy * lane.xy + z * z;
            polish = (1.0 - smoothstep(0.48,1.08,min(radius_sq.x,radius_sq.y)))
                    * smoothstep(0.054,0.16,p.z);
            reflection *= 0.33 * polish;
        }
        reflection *= 1.0 - 0.93 * broken;
        ALBEDO = light * ao * 0.61;
        EMISSION = (light * vec3(0.235,0.28,0.34) + reflection * (0.54 + 0.46 * chip)) * ao;
        ROUGHNESS = 0.165 + dry * 0.32 - 0.021 * bud + 0.29 * (1.0 - polish);
        SPECULAR = (0.24 - 0.1 * dry) * ao * (0.07 + 0.93 * polish);
    }
}
