shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform vec4 shelf;
uniform float phase;
uniform vec4 cores[10];
uniform vec4 spins[10];
uniform int count;
uniform vec3 water;
uniform vec3 rim;
uniform vec3 pearl;
uniform int zone;
uniform int lead;

varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;

vec3 rotate_by(vec4 q, vec3 v) {
    return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void vertex() {
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m * rotate_by(CUSTOM1,vec3(1,0,0))),
                 normalize(m * rotate_by(CUSTOM1,vec3(0,1,0))),
                 normalize(m * rotate_by(CUSTOM1,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
    spin = CUSTOM1;
}

float hi(vec3 x) { return max(max(x.x,x.y),x.z); }
float lo(vec3 x) { return min(min(x.x,x.y),x.z); }
float sq(float x) { return x * x; }
vec2 planar(vec3 p, vec3 n) {
    vec3 a = abs(n);
    if (a.x > max(a.y,a.z)) return p.yz;
    return a.y > a.z ? p.zx : p.xy;
}
vec3 relief(vec2 slope, vec3 n) {
    vec3 a = abs(n);
    vec3 t = vec3(slope,0.0);
    if (a.x > max(a.y,a.z)) t = t.zxy;
    else if (a.y > a.z) t = t.yzx;
    return t - n*dot(n,t);
}

float border(vec3 p, float r) {
    vec3 q = abs(p);
    if (cell.w < 1.5) return lo(q);
    float second = max(min(q.x,q.y),min(max(q.x,q.y),q.z));
    return max(0.0,r - second);
}
vec3 reciprocal(vec3 d) {
    return mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), d)) / max(abs(d), vec3(0.00005));
}

// Dot products against four body diagonals. Together with the coordinate
// axes they describe the same fourteen bounding planes as the actual mesh.
vec4 diagonal(vec3 p) {
    float a = p.x + p.y + p.z;
    return vec4(vec3(a) - 2.0 * p, a);
}

vec4 escape(vec3 p, vec3 d, float cut) {
    vec3 travel = (1.0 - sign(d)*p) / max(abs(d),vec3(0.00005));
    float t = lo(travel);
    vec3 n = step(travel,vec3(t)) * sign(d);
    vec4 den = diagonal(d);
    vec4 near = (cut - sign(den)*diagonal(p)) / max(abs(den),vec4(0.00005));
    float b = min(min(near.x,near.y),min(near.z,near.w));
    if (b < t) {
        vec4 m = step(near,vec4(b)) * sign(den);
        n = vec3(dot(m,vec4(1.0))) - 2.0*m.xyz;
        t = b;
    }
    return vec4(normalize(n),max(0.0001,t));
}

// An interval inside the crystal. Clipping both ends is important after an
// internal reflection, or when the rock cuts a ray short.
vec2 interval(vec3 p, vec3 inv_d, float radius) {
    vec3 center = -p * inv_d;
    vec3 span = abs(inv_d) * radius;
    return vec2(hi(center - span), lo(center + span));
}

vec2 growth_interval(vec3 p, vec3 inv_d, float r) {
    if (cell.w >= 1.5) return interval(p,inv_d,r);
    // In the octahedral habit the phantom follows the cleavage planes.
    vec4 den = diagonal(1.0/inv_d);
    vec4 inv = mix(vec4(-1),vec4(1),step(vec4(0),den)) / max(abs(den),vec4(0.00005));
    vec4 center = -diagonal(p) * inv;
    vec4 span = abs(inv) * (r*cell.w);
    vec4 a = center-span;
    vec4 b = center+span;
    return vec2(max(hi(a.xyz),a.w),min(lo(b.xyz),b.w));
}

float inside(vec3 p, vec3 inv_d, float r, float end) {
    vec2 h = growth_interval(p,inv_d,r);
    return max(0.0,min(end,h.y) - max(h.x,0.0));
}

// Deposition along the corners of a buried cube. The near and far ridges
// move separately when seen through two different entrance faces.
vec3 deposit(vec3 p, vec3 inv_d, vec3 d, float reach, float r, float grain) {
    vec2 h = growth_interval(p,inv_d,r);
    vec2 t = clamp(h,vec2(0),vec2(reach));
    vec3 a = p + t.x*d;
    vec3 b = p + t.y*d;
    float fill = smoothstep(0.0,0.12,t.y-t.x);
    vec2 gap = vec2(border(a,r),border(b,r));
    vec2 seam = exp2(-gap*vec2(68.0,49.0)) + 0.26*exp2(-gap*11.0);
    float side = dot(abs(d),step(vec3(r-0.0004),abs(a)));
    float rear = dot(abs(d),step(vec3(r-0.0004),abs(b)));
    if (cell.w < 1.5) {
        side = 0.57735*abs(dot(d,sign(a)));
        rear = 0.57735*abs(dot(d,sign(b)));
    }
    float tint = fill * (1.0-min(1.0,side*0.68+rear*0.32));
    return vec3(seam*fill*(0.39+0.93*grain),tint);
}

// Soft boxes in the studio, viewed in the mirror of the entrance plane.
// A finite distance gives the long banks of light a footprint on a facet.
float panel(vec3 ray, vec3 axis, vec3 tangent, vec2 size, float blur) {
    vec2 q = abs(vec2(dot(ray,tangent),dot(ray,cross(axis,tangent))));
    vec2 a = 1.0 - smoothstep(size,size+blur,q);
    return a.x*a.y*smoothstep(0.12,0.65,dot(ray,axis));
}

vec3 reflection(vec3 r) {
    float main = panel(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.127,0.42),0.076);
    float tall = panel(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.067,0.65),0.039);
    float silk = panel(r,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.56,0.076),0.048);
    float fill = smoothstep(0.28,0.82,r.y) + 0.75*smoothstep(0.62,0.92,-r.z);
    return vec3(0.19,0.26,0.38)*(fill + 0.11) + vec3(1.06,0.98,0.81)*(main*11.0)
         + vec3(0.66,0.91,1.05)*(11.0*tall + 5.0*silk);
}

vec4 substrate(vec3 q) {
    vec3 grit = textureLod(stone,q.xz*vec2(0.46,0.54)+phase,1.3).rgb;
    float dust = textureLod(veils,q.xz*0.73,1.4).g;
    return vec4((0.012+grit*(0.39+dust))*vec3(0.64,0.76,1.05),0.90);
}

// Trace from the rear facet in specimen space, without reading the screen.
// The contact plane and oriented neighbours are those used by the generator.
vec4 behind(vec3 p, vec3 d, int owner) {
    float distance = 6.0;
    vec4 result = vec4(0);
    vec3 tilt = vec3(-shelf.z,1,shelf.w);
    float grade = dot(tilt,d);
    float t = -dot(tilt,p) / min(-0.0001,grade);
    vec3 q = p + d * max(t,0.0);
    if (grade < -0.003 && t > -0.12 && length(q.xz/shelf.xy) < 0.96) {
        distance = t;
        result = substrate(q);
    }
    for (int i = 0; i < 10; ++i) {
        if (i >= count) break;
        if (i == owner) continue;
        vec4 c = cores[i];
        vec4 rot = spins[i];
        vec3 v = rotate_by(rot,p-c.xyz);
        vec3 f = rotate_by(rot,d);
        vec2 segment = interval(v,reciprocal(f),c.w);
        float start = max(0.0,segment.x);
        if (segment.y > start && start < distance) {
            distance = start;
            vec3 x = (v + start*f) / c.w;
            vec3 y = (v + segment.y*f) / c.w;
            float deep = (segment.y-start) / c.w;
            float stripe = 1.0-smoothstep(0.025,0.131,abs(hi(abs(x+y)*0.5)-0.74));
            vec3 face = step(vec3(0.996),abs(y))*sign(y);
            float light = clamp(0.50+dot(vec3(-0.3,0.25,-0.21),face),0.07,0.99);
            vec3 shade = mix(rim,water,smoothstep(0.5,2.1,deep));
            result = vec4(shade*(0.08+light*light)+vec3(0.11,0.14,0.16)*stripe,
                          0.85*smoothstep(0.0,0.063,deep));
        }
    }
    return result;
}

void fragment() {
    mat3 inverse_frame = transpose(frame);
    vec3 n = normalize(inverse_frame * NORMAL);
    vec3 view = normalize(inverse_frame * VIEW);
    vec2 face = planar(cell.xyz,n);
    vec2 offset_uv = vec2(COLOR.r,COLOR.g) + vec2(n.y*0.71-n.z*0.36,n.x*0.45);
    vec3 etch = texture(terraces,face*(0.25+0.29*UV.y)+offset_uv).rgb;
    float worn = (0.25+0.65*smoothstep(0.26,1.0,max(abs(face.x),abs(face.y)))+0.16*COLOR.g);
    vec3 slope_n = relief(etch.xy-vec2(0.50196),n);
    n = normalize(n + slope_n * (0.123*worn*smoothstep(0.02,0.21,dot(view,n))));
    vec3 d = refract(-view,n,0.6993);
    vec3 p = cell.xyz * 0.9998;
    float seed = COLOR.r;
    float radius = UV.y;
    vec4 hit = escape(p,d,cell.w);
    vec3 bed_n = vec3(-shelf.z,1,shelf.w);
    vec3 slope = rotate_by(spin,d)*radius;
    float floor_t = dot(site,bed_n)/max(0.0001,-dot(slope,bed_n));
    vec3 root = site+slope*floor_t;
    bool buried = floor_t > 0.0 && floor_t < hit.w && length(root.xz/shelf.xy) < 0.95;
    if (buried) {
        hit = vec4(rotate_by(vec4(-spin.xyz,spin.w),-normalize(bed_n)),floor_t);
    }
    vec3 far = p+d*hit.w;
    vec3 mirror = reflect(d,hit.xyz);
    float bounce = buried ? 0.0 : 1.0-smoothstep(0.68,0.732,dot(hit.xyz,d));
    vec4 second = escape(far-hit.xyz*0.0005,mirror,cell.w);
    vec3 back = far + mirror*second.w*bounce;
    vec3 last = mix(d,mirror,bounce);
    vec3 final_n = normalize(mix(hit.xyz,second.xyz,bounce));
    vec3 outgoing = refract(last,-final_n,1.43);
    if (dot(outgoing,outgoing) < 0.01) outgoing = reflect(last,final_n);
    vec3 probe = site + rotate_by(spin,back-p)*radius;
    int owner = int(round(UV.x));
    vec4 through = vec4(0.0);
    if (buried) through = substrate(root);
    else if (owner < count) through = behind(probe,rotate_by(spin,outgoing),owner);
    vec3 e = frame*final_n;
    vec3 l = frame*reflect(last,final_n);
    float total = hit.w + 0.76*bounce*second.w;
    vec3 inv_d = reciprocal(d);
    float grade = COLOR.g;
    vec3 offset = (vec3(seed,0.8*grade,fract(seed*5.29))-0.5)*0.154;
    float growth = 0.582 + 0.22*seed;
    float core_r = growth * (0.42 + 0.33*grade);
    vec3 start = p - offset;
    float inner = inside(start,inv_d,growth,hit.w);
    float fine = inside(start,inv_d,growth+0.013,hit.w) - inner;
    float shell = inside(start,inv_d,growth+0.067,hit.w) - inner;
    float nucleus = inside(start,inv_d,core_r,hit.w);
    if (bounce > 0.0) {
        inner += 0.76*bounce*inside(far-offset,reciprocal(mirror),growth,second.w);
    }
    vec3 m = p + 0.5*hit.w*d;
    vec3 frost = texture(veils, planar(m,n) * 0.24 + seed).rgb;
    vec3 grit = texture(veils, planar(back,final_n)*0.45 - seed).rgb;
    float fog = smoothstep(0.55,0.77,0.67*frost.r+0.33*grit.r);
    float density = (0.49 + 0.94*radius)*(0.75 + 0.35*grade + 0.16*fog);
    if (cell.w < 1.5) density *= 1.24;
    vec3 bands = max(vec3(0),vec3(total-inner,inner,shell)) * density;
    vec3 core = mix(water, rim, 0.34*(1.0-grade));
    vec3 edge = mix(rim,water,0.21*seed);
    if (zone==1) bands.z *= 2.77;
    vec3 weight = vec3(0.51*bands.x+1.54*bands.z,1.12*bands.y,0.37*nucleus);
    float record = owner == lead ? 1.0 : smoothstep(0.21,0.52,radius)*smoothstep(0.32,0.79,grade);
    if (zone==4) {
        weight.y *= 1.0-smoothstep(0.02,0.5,nucleus)*0.89*record;
        weight.z *= 4.35*record;
    }
    float amount = dot(weight,vec3(1.0));
    vec3 color = (weight.x*edge + weight.y*core + weight.z*pearl) / max(0.001,amount);
    float dye = 1.0-exp2(-amount*1.64);
    vec3 attenuation = exp2(-amount * (vec3(1.65)-color*1.47));
    float key = clamp(0.43+0.44*e.y-0.29*e.x+0.34*l.y+0.15*(grit.g-0.5)
                   + 0.23*(frame*m).y,0.04,1.0);
    float source = (0.069 + 0.90*key*key + 0.065*grit.g+0.057*fog) * (1.0 - 0.41*through.a);
    vec3 body = mix(color,color*color,0.66) * dye * source;
    body += mix(vec3(0.023,0.055,0.079)*(0.27+key),through.rgb,through.a)*attenuation;
    body += (0.006*bounce+0.016*fog+0.13*grit.b)*vec3(0.69,0.84,1.0)*dye;
    vec3 secondary = reflection(normalize(l+0.32*(frame*back)));
    body += secondary * attenuation * (0.021+0.061*bounce);
    // The thin bright contours belong to the buried layer, split by refraction.
    body += (core+0.16) * clamp(fine*0.84,0.0,0.37) * (0.14+frost.g);
    float stage = smoothstep(0.13,0.46,radius);
    float preserved = (0.18+0.82*stage)*(0.34+0.66*smoothstep(0.26,0.58,frost.r));
    vec3 skin = deposit(start,inv_d,d,hit.w,growth,frost.g)*preserved;
    vec3 heart = deposit(start,inv_d,d,hit.w,core_r,grit.g)*preserved;
    body *= 1.0 - 0.50*skin.z;
    body += (edge+0.046)*skin.z*0.19;
    body += (core*0.62+0.26)*(0.27*skin.x+0.15*skin.y);
    float ink = (zone==1 || zone==4) ? 0.98 : 0.19+0.49*grade;
    body += (pearl+0.07)*(0.29*heart.x+0.17*heart.y+0.12*heart.z)*ink;
    body += pearl*pearl*0.14*nucleus*(0.28+frost.g)*(zone==4 ? record : 1.0);
    if (!buried) {
        float gap = border(far,1.0);
        float bright = sq(1.0-smoothstep(0.0,0.11,gap));
        float arc = sq(1.0-smoothstep(0.0,0.017,abs(gap-0.032)));
        body += (water+vec3(0.34,0.42,0.55))*(0.21*bright+0.16*arc)*(0.25+grit.g);
    }
    vec3 r = frame*reflect(-view,n);
    vec3 window = reflection(normalize(r+frame*(cell.xyz*radius)*0.58));
    float grazing = pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 spec = window * (0.017+0.085*grazing);
    float glaze = smoothstep(0.27,0.79,etch.z)*worn;
    spec *= 1.0-0.31*glaze;
    spec += vec3(0.28,0.39,0.56)*(0.127*glaze+0.134*length(slope_n))*(0.58+0.43*r.y);
    spec += vec3(0.39,0.59,0.89)*(0.28*grazing + COLOR.b*(0.067 + 0.19*max(0.0,r.y)));
    float cover = dot(site,vec3(-shelf.z,1,shelf.w));
    float shade = 0.31+0.69*smoothstep(-0.04,clamp(1.74*radius,0.11,0.38),cover);
    float alpha = 0.13 + 0.57*dye + 0.16*bounce + 0.29*through.a;
    ALPHA = clamp(alpha+0.62*grazing + 0.63*hi(spec),0.14,0.98);
    ALBEDO = (body*shade+spec*(0.65+0.35*shade))/(0.14+0.86*ALPHA);
}
