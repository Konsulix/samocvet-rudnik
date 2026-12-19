shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, blend_mix;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bed_profile : repeat_disable, filter_linear;
uniform sampler2D veils : repeat_enable, filter_linear_mipmap;
uniform sampler2D terraces : repeat_enable, filter_linear_mipmap;
uniform sampler2D dendrites : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform vec4 shelf;
uniform vec4 carbonate;
uniform bool pale;
uniform float phase;
uniform vec4 cores[10];
uniform vec4 spins[10];
uniform vec4 habit[10];
uniform vec4 high_cut[10];
uniform vec4 low_cut[10];
uniform int count;
uniform vec3 water;
uniform vec3 rim;
uniform vec3 pearl;
uniform int zone;
uniform int lead;
uniform bool hopper;
uniform bool chlorite;
uniform bool limonite;
uniform vec4 cavity; // half-sizes and gas radius
uniform mat3 pocket_basis;
uniform vec3 pocket_origin;
uniform vec4 wet_planes[8];
uniform vec3 bubble; // centre in the pocket frame
uniform int inclusion;
uniform vec4 sheet;
uniform vec4 layer_origin;
uniform vec4 strata;
uniform vec4 iridescence; // layer incline, phase, colour family, spatial frequency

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
    if (lo(a) > 0.41) {
        vec3 s = p*sign(n);
        return vec2(0.707107*(s.x-s.y),0.408248*(s.x+s.y-2.0*s.z));
    }
    if (a.x > max(a.y,a.z)) return p.yz;
    return a.y > a.z ? p.zx : p.xy;
}
vec3 relief(vec2 slope, vec3 n) {
    vec3 a = abs(n);
    if (lo(a) > 0.41) {
        return sign(n)*(slope.x*vec3(0.707107,-0.707107,0.0)+slope.y*vec3(0.408248,0.408248,-0.816497));
    }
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

vec4 escape(vec3 p, vec3 d, vec4 upper, vec4 lower) {
    vec3 travel = (1.0 - sign(d)*p) / max(abs(d),vec3(0.00005));
    float t = lo(travel);
    vec3 n = step(travel,vec3(t)) * sign(d);
    vec4 den = diagonal(d);
    vec4 cut = mix(lower,upper,step(vec4(0),den));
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

vec2 cleavage(vec3 p, vec3 d, vec4 upper, vec4 lower) {
    vec4 den = diagonal(d);
    vec4 inv = mix(vec4(-1),vec4(1),step(vec4(0),den)) / max(abs(den),vec4(0.00005));
    vec4 x = diagonal(p);
    vec4 l = (-lower-x)*inv;
    vec4 h = (upper-x)*inv;
    vec4 a = min(l,h);
    vec4 b = max(l,h);
    return vec2(max(hi(a.xyz),a.w),min(lo(b.xyz),b.w));
}

vec2 growth_interval(vec3 p, vec3 inv_d, float r) {
    if (cell.w >= 1.5) return interval(p,inv_d,r);
    return cleavage(p,1.0/inv_d,vec4(r*cell.w),vec4(r*cell.w));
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
    float main = panel(r,vec3(-0.74,0.47,0.48),vec3(0.544,0,0.839),vec2(0.081,0.41),0.063);
    float tall = panel(r,vec3(0.93,0.27,0.25),vec3(0.26,0,-0.966),vec2(0.049,0.58),0.045);
    float silk = panel(r,vec3(0.05,0.94,-0.34),vec3(0.995,0,0.09),vec2(0.56,0.076),0.048);
    float fill = smoothstep(0.28,0.82,r.y) + 0.75*smoothstep(0.62,0.92,-r.z);
    return vec3(0.19,0.26,0.38)*(fill + 0.11) + vec3(1.06,0.98,0.81)*(main*8.6)
         + vec3(0.66,0.91,1.05)*(9.3*tall + 5.0*silk);
}

// Correct the tilted-plane intercept with the relief under this ray.
// The same profile serves rays inside a crystal and rays leaving it.
float bed_hit(vec3 p, vec3 ray, float reach) {
    vec3 n = vec3(-shelf.z,1,shelf.w);
    float fall = -dot(n,ray);
    float height = dot(n,p);
    if (fall < 0.0004 || height - fall*reach > 0.23 || height < -0.24) return 7.0;
    vec2 uv = 0.5+p.xz/(2.4*shelf.xy);
    vec2 step_uv = ray.xz/(2.4*shelf.xy);
    float t = clamp(height/fall,0.0,reach);
    float a = textureLod(bed_profile,uv+step_uv*t,0.0).r;
    float estimate = clamp((height-0.5*(a-0.5))/fall,0.0,reach);
    float b = textureLod(bed_profile,uv+step_uv*estimate,0.0).r;
    float relief_y = 0.5*(mix(a,b,0.66)-0.5);
    if (b < 0.042 || height-relief_y < -0.068) return 7.0;
    return max(0.0001,(height-relief_y)/fall);
}

vec4 substrate(vec3 q) {
    vec3 grit = textureLod(stone,q.xz*0.68+phase,1.3).rgb;
    float dust = textureLod(veils,q.xz*0.73,1.4).g;
    vec3 bed = mix(vec3(0.48,0.55,0.71),vec3(0.70,0.65,0.64),carbonate.x);
    if (pale) bed = mix(vec3(1.95,2.13,2.34),vec3(2.56,2.49,2.39),carbonate.x);
    float shadow = textureLod(bed_profile,0.5+q.xz/(2.4*shelf.xy),0.0).g;
    return vec4(bed*(0.009+grit.g*(0.26+0.48*dust)*(0.71+0.43*carbonate.y))*(1.0-0.55*shadow),0.90);
}

// Relative thickness of three deposition periods at an interior point.
// The pale seam can pinch, swell and bend. Coordinates belong to the
// specimen, so it remains continuous across differently oriented cubes.
vec3 deposit_at(vec3 p) {
    vec2 uv = vec2(p.x+0.29*p.z,p.z-0.18*p.x);
    vec3 grain = textureLod(veils,uv*0.154+strata.w,1.30).rgb;
    float wave = 0.107*sin(4.16*uv.x+strata.w*6.28)
               + 0.058*sin(2.94*p.z+uv.x*6.27) + 0.157*(grain.r-0.5);
    float h = p.y+dot(p.xz,strata.xy)+wave;
    float w = strata.z*(0.60+0.80*grain.g);
    float blur = 0.043+0.062*grain.r;
    float low = 1.0-smoothstep(-w-blur,-w+blur,h);
    float high = smoothstep(w-blur,w+blur,h);
    // A brief return of the pale solution just above the main seam.
    float trace = abs(h-w-0.127-0.102*grain.r);
    high *= 1.0-(0.16+0.29*grain.g)*(1.0-smoothstep(0.008,0.056,trace));
    return vec3(low,1.0-low-high,high);
}

vec3 deposit_tint(vec3 layers) {
    return water*layers.x + pearl*layers.y + rim*layers.z;
}

// Cast one ray through the local collection, never through a screen texture.
// The bounding ball skips most rotations. Clip surviving slab intervals against
// the four pairs of cleavage planes, including the faces of the octahedra.
vec4 behind(vec3 p, vec3 d, int owner) {
    float distance = min(6.0,bed_hit(p,d,6.0));
    vec3 q = p + d * distance;
    int found = -1;
    vec3 x = vec3(0.0);
    vec3 y = vec3(0.0);
    for (int i = 0; i < 10; ++i) {
        if (i >= count) break;
        if (i == owner) continue;
        vec4 c = cores[i];
        vec3 delta = p-c.xyz;
        vec3 nearest = delta+d*clamp(-dot(delta,d),0.0,distance);
        if (dot(nearest,nearest)>3.0*c.w*c.w) continue;
        vec4 rot = spins[i];
        vec3 v = rotate_by(rot,delta);
        vec3 f = rotate_by(rot,d);
        vec2 s = interval(v,reciprocal(f),c.w);
        s.x = max(0.0,s.x);
        if (s.y <= s.x || s.x >= distance) continue;
        vec2 h = cleavage(v,f,c.w*high_cut[i],c.w*low_cut[i]);
        s = vec2(max(s.x,h.x),min(s.y,h.y));
        if (s.y > s.x && s.x < distance) {
            found = i;
            distance = s.x;
            x = (v + s.x*f) / c.w;
            y = (v + s.y*f) / c.w;
        }
    }
    if (found < 0) {
        if (distance < 6.0) return substrate(q);
        return vec4(0.0);
    }
    vec4 meta = habit[found];
    float deep = length(y-x);
    vec3 mid = abs((x+y)*0.5);
    float layer = max(hi(mid),dot(mid,vec3(1.0))/meta.x);
    float border_r = 0.582+0.22*meta.y;
    float stripe = 1.0-smoothstep(0.013,0.065,abs(layer-border_r));
    vec3 n = hi(abs(y)) < 0.999 ? sign(y)*0.57735 : step(vec3(0.999),abs(y))*sign(y);
    vec4 rot = spins[found];
    vec3 face = rotate_by(vec4(-rot.xyz,rot.w),n);
    vec3 orient = frame*rotate_by(vec4(-spin.xyz,spin.w),face);
    float light = clamp(0.52+dot(vec3(-0.3,0.29,-0.27),orient),0.07,0.99);
    float band = smoothstep(0.0,0.32,border_r-layer);
    vec3 shade = mix(rim,water,band);
    if (zone==5) {
        vec3 point = cores[found].xyz+rotate_by(vec4(-rot.xyz,rot.w),0.5*(x+y)*cores[found].w);
        shade = deposit_tint(deposit_at((point-layer_origin.xyz)*layer_origin.w));
    }
    if (zone==4 && found==lead) {
        shade = mix(shade,pearl,0.44*exp2(-4.3*dot(mid,mid)));
    }
    float polish = sq(smoothstep(0.85,1.0,hi(abs(x))-abs(dot(n,x))));
    vec3 detail = (shade*0.68+0.22)*(0.31*stripe+0.15*polish);
    return vec4(shade*(0.039+light*light*0.63)+detail,0.92*smoothstep(0.0,0.09,deep));
}

// A healed cleavage lens in specimen coordinates. Only a ray that actually
// crosses the finite lens before leaving the glass can see the colours.
vec4 film(vec3 origin, vec3 ray, float reach, float seed) {
    vec3 u = vec3(sheet.xy,0.0);
    vec3 v = vec3(-u.y,u.x,0.0)*cos(sheet.z)+vec3(0,0,sin(sheet.z));
    vec3 n = cross(u,v);
    float den = dot(ray,n);
    float t = (sheet.w-dot(origin,n)) / (den + (den < 0.0 ? -0.0001 : 0.0001));
    float fade = smoothstep(0.0,0.096,min(t,reach-t))*smoothstep(0.058,0.45,abs(den));
    vec3 s = origin+ray*clamp(t,0.0,reach);
    vec2 p = vec2(dot(s,u),dot(s,v));
    vec3 mist = texture(veils,p*vec2(0.21,0.35)+seed).rgb;
    vec3 lace = texture(veils,p*vec2(0.54,0.81)-seed).rgb;
    p.y += 0.24*p.x*p.x-0.092+0.08*(mist.r-0.5);
    float rim_dist = length(p*vec2(1.04,3.98));
    float patch = 1.0-smoothstep(0.71,1.02,rim_dist+0.58*(mist.g-0.5));
    float broken = smoothstep(0.31,0.62,0.50*mist.r+0.32*lace.g+0.18*lace.r);
    float vein = abs(p.y+0.085-0.025*lace.r+0.016*mist.g);
    float fracture = 1.0-smoothstep(0.0,0.024,vein);
    float wave = 0.52*p.x+0.63*p.y-0.48*rim_dist+0.17*mist.r+0.094*lace.g;
    float hue = wave*(0.62+0.38*abs(den))+0.60*abs(den)+seed;
    vec3 spectrum = 0.51+0.49*cos(6.28318*(hue+vec3(0.0,0.6667,0.3333)));
    spectrum = spectrum*spectrum;
    float edge_light = 1.0-smoothstep(0.0,0.052,abs(rim_dist-0.75+0.18*mist.r));
    float dust = 0.014+0.27*lace.b+0.13*edge_light+0.22*fracture;
    vec3 color = spectrum*(0.15+0.33*mist.g+0.37*lace.g)+vec3(0.57,0.66,0.71)*dust;
    return vec4(color,fade*patch*min(1.0,0.12+0.86*broken+0.41*fracture));
}

// Three nonparallel joints carry independently branched silver deposits.
// The front stem and both side fans parallax and disappear at different
// angles. Each channel stores a thickness field, not a lit image.
vec4 silver(vec3 origin, vec3 ray, float reach, float seed) {
    vec3 u = vec3(sheet.xy,0.0);
    vec3 v = vec3(-u.y,u.x,0.0)*cos(sheet.z)+vec3(0,0,sin(sheet.z));
    vec3 n = cross(u,v);
    vec3 s = vec3(dot(origin,u),dot(origin,v),dot(origin,n));
    vec3 d = vec3(dot(ray,u),dot(ray,v),dot(ray,n));
    vec3 shear = vec3(0.0,-0.46,0.36);
    vec3 den = d.z + shear*d.x;
    vec3 z = sheet.w+vec3(0.0,-0.19,-0.058);
    vec3 t = (z-s.z-shear*s.x)*reciprocal(den);
    vec3 mask = smoothstep(vec3(0.0),vec3(0.055),min(t,reach-t))
              *smoothstep(vec3(0.05),vec3(0.29),abs(den));
    vec3 x = s.x+d.x*clamp(t,vec3(0),vec3(reach));
    vec3 y = s.y+d.y*clamp(t,vec3(0),vec3(reach));
    vec3 width = vec3(0.51,0.64-0.18*seed,0.43+0.21*seed);
    vec3 a = x*width+0.5;
    vec3 b = 0.5-y*vec3(0.50,0.55,0.60);
    vec3 mass = vec3(texture(dendrites,vec2(a.x,b.x)).r,
                     texture(dendrites,vec2(a.y,b.y)).g,
                     texture(dendrites,vec2(a.z,b.z)).b)*mask;
    vec3 rough = texture(veils,vec2(a.x,b.x)*1.43-seed).rgb;
    float depth = dot(mass,vec3(1.0,0.72,0.61));
    float metal = smoothstep(0.076,0.60,depth);
    vec3 light = mix(vec3(0.18,0.38,0.63),vec3(1.05,0.91,0.68),rough.g);
    float shine = 0.10+0.76*rough.g+0.16*rough.r+0.30*abs(d.x);
    return vec4(light*shine*(0.053+0.99*metal),1.0-exp2(-4.6*depth));
}

// Silt settled on an early growth face. Project the same branching
// colonies through each entrance facet, with dust at two smaller scales.
vec4 moss(vec3 p, vec3 d, vec3 inv_d, float reach, float r, float seed) {
    vec2 h = growth_interval(p,inv_d,r);
    vec3 surface = p + d*clamp(h.x,0.0,reach);
    vec3 q = rotate_by(spin,surface)/r;
    vec2 uv = q.xy + q.z*vec2(0.61,-0.74);
    vec3 bank = textureLod(veils,uv*vec2(0.29,0.13)+seed,1.1).rgb;
    // Resolve grains in the actual face plane. A fixed world-space
    // projection can run parallel to a tilted face and streak the dust.
    vec3 axis = cell.w < 1.5 ? sign(surface) : step(vec3(r-0.0001),abs(surface));
    vec2 plane = planar(surface/r,axis);
    vec3 leaves = textureLod(veils,plane.yx*0.33-seed,1.6).rgb;
    vec3 motes = textureLod(veils,plane*0.76+seed,1.09).rgb;
    float ledge = 1.0-smoothstep(0.0,0.29,border(surface,r));
    float sweep = q.y + 0.47*(seed-0.5)*q.x + 0.32;
    float plume = 1.0-smoothstep(0.04,0.83,abs(sweep+0.69*(bank.r-0.5)));
    float fill = 0.37*bank.r+0.23*leaves.g+0.48*plume+0.09*ledge;
    float dust = 0.11*(motes.r-0.5)+0.29*motes.b+0.32*leaves.b;
    float dense = smoothstep(0.51,0.76,fill+dust);
    float cover = smoothstep(0.0,0.09,min(h.y,reach)-max(h.x,0.0));
    float light = clamp(0.64*leaves.r+0.49*motes.g+0.28*motes.b+0.19*(1.0-plume)-0.07,0.0,1.0);
    vec3 tint = mix(vec3(0.002,0.012,0.008),vec3(0.105,0.31,0.055),light*light);
    tint += vec3(0.35,0.43,0.12)*(motes.b+0.22*bank.b)*light;
    return vec4(tint,cover*dense);
}

// Iron-rich water rises along chipped edges, then leaves russet
// islands on the clear glass as the meniscus dries. The two projections
// are in specimen space, shared by neighbouring crystals and the rock.
vec4 oxide(vec3 s, float height, float radius, float fracture, float ridge) {
    float bed = textureLod(bed_profile,0.5+s.xz/(2.4*shelf.xy),0.0).r;
    float rise = height - (bed > 0.042 ? 0.5*(bed-0.5) : 0.0);
    vec3 q = s*0.68+phase;
    vec2 uv = vec2(q.x+q.z*0.53,q.y-q.z*0.83);
    vec3 bank = textureLod(veils,uv*0.72,1.3).rgb;
    vec3 flake = textureLod(veils,uv*4.27,1.75).rgb;
    float streak = textureLod(veils,vec2(q.x-q.z*0.81,q.y+q.z*0.34)*vec2(1.37,0.26),1.0).r;
    float scale = clamp(radius*0.78,0.085,0.32);
    float edge = 0.29*ridge + 0.66*fracture;
    float seam = 1.0-smoothstep(0.018,0.12,abs(streak-0.55));
    float pool = 0.74*bank.r + 0.85*streak + 0.61*flake.g + 0.30*seam;
    float crust = pool - rise/scale + edge;
    float stain = smoothstep(0.35,0.91,crust)*smoothstep(0.74,1.29,pool+edge);
    float wet = clamp(0.68*bank.g+0.69*flake.r-0.21+0.23*seam,0.0,1.0);
    vec3 rust = mix(vec3(0.056,0.013,0.004),vec3(0.42,0.143,0.035),wet*wet);
    rust += vec3(0.36,0.135,0.024)*flake.b;
    return vec4(rust,stain);
}

vec3 studio_normal(vec3 v) {
    return frame*rotate_by(vec4(-spin.xyz,spin.w),v);
}

// Clip a line first to the box, then to the eight unequal cleavage
// facets. Keep both normals so each end of the water path bends the ray.
vec4 fluid(vec3 origin, vec3 sight, float seed, inout vec3 d, out float gain) {
    gain = 1.0;
    vec3 p = transpose(pocket_basis)*(origin-pocket_origin);
    vec3 ray = transpose(pocket_basis)*sight;
    vec3 t = reciprocal(ray);
    vec3 c = -p*t;
    vec3 span = abs(t)*cavity.xyz;
    vec3 near_t = c-span;
    vec3 far_t = c+span;
    float enter = hi(near_t);
    float leave = lo(far_t);
    if (enter<0.0 || leave<=enter) return vec4(0.0);
    vec3 front = -sign(ray)*step(vec3(enter),near_t);
    vec3 rear = sign(ray)*step(far_t,vec3(leave));
    for (int i=0; i<8; ++i) {
        vec4 cut = wet_planes[i];
        float den = dot(cut.xyz,ray);
        // A nearly parallel ray must stay on the same side of the
        // plane. Forcing the denominator positive swapped entry and exit.
        float distance_to_plane = cut.w-dot(cut.xyz,p);
        if (abs(den)<0.00001) {
            if (distance_to_plane<0.0) return vec4(0.0);
            continue;
        }
        float at = distance_to_plane/den;
        if (den<0.0 && at>enter) {
            enter = at;
            front = cut.xyz;
        } else if (den>=0.0 && at<leave) {
            leave = at;
            rear = cut.xyz;
        }
    }
    if (leave<=enter) return vec4(0.0);
    vec3 lip = p+enter*ray;
    vec3 wall = lip/cavity.xyz;
    float depth = leave-enter;
    vec2 uv = (wall.xy+vec2(-0.15,0.44)*wall.z)*vec2(0.49,0.17);
    vec3 detail = textureLod(veils,uv+seed,1.3).rgb;
    float path = depth/cavity.z;
    // Crystal terraces cross the lower wall at unequal depths. Broken,
    // tapering highlights mark healed portions of the fracture.
    float basal = smoothstep(0.06,0.93,-wall.y);
    float ridges = smoothstep(0.30,0.71,detail.r-0.14*wall.x*wall.y);
    path += basal*(ridges-0.55)*0.66;
    float coverage = smoothstep(0.0,0.19,path+0.17*(detail.r-0.53));
    vec3 chips = textureLod(veils,(wall.xy+wall.z*vec2(0.27,-0.41))*vec2(1.47,0.64)-seed,1.8).rgb;
    float broken = smoothstep(0.31,0.64,detail.g*0.49+chips.r*0.51);
    // Wet film on partially healed crystal faces. Pit the margins and
    // interrupt the caustic at the small terraces that fill the fracture.
    float clear = smoothstep(0.0,1.23,path+0.46*detail.g);
    coverage *= mix(0.18+0.79*broken,1.0,clear);
    vec3 n = normalize(front+(0.063+0.18*(1.0-clear))*(detail+chips-1.0));
    // Two co-incident plane hits can share an edge of the prism.
    rear *= inversesqrt(max(1.0,dot(rear,rear)));
    vec3 wet = refract(ray,n,1.072);
    bool mirror = dot(wet,wet)<0.1;
    if (mirror) wet = reflect(ray,n);
    vec3 bent = refract(wet,-rear,0.933);
    // Disturb the main transmission ray *before* tracing the crystal.
    // The vein behind this wall, the other crystals and the matrix all
    // inherit the same displacement. No colour buffer is sampled.
    vec3 deflect = mirror ? 0.058*(wet-ray) : (bent-ray)*0.74+(wet-ray)*0.23;
    deflect *= min(1.0,0.23*inversesqrt(max(0.0001,dot(deflect,deflect))));
    vec3 nf = studio_normal(pocket_basis*n);
    vec3 nr = studio_normal(pocket_basis*rear);
    float lip_shift = 0.59*(detail.r-0.5)+0.36*(chips.g-0.5);
    float caustic = 1.0-smoothstep(0.0,0.51,abs(path-0.74+lip_shift));
    float ledge = 1.0-smoothstep(0.0,0.28,abs(path-1.36+lip_shift));
    float light = clamp(0.18-0.63*nf.y-0.42*nr.y+0.17*nf.x,0.0,1.0);
    float reflectivity = smoothstep(0.19,0.91,1.0+dot(n,ray));
    float flare = smoothstep(0.26,0.87,broken*detail.r+0.23*chips.g);
    gain = 0.56+0.32*detail.g+0.39*light-0.31*reflectivity;
    vec3 ice = vec3(0.45,0.83,1.0);
    vec3 liquid = vec3(0.002,0.013,0.026)*(0.8+light);
    liquid += ice*light*(0.024+0.19*broken)*detail.g;
    liquid += ice*basal*ledge*(0.05+0.17*ridges);
    liquid += mix(ice,water,0.21)*(0.11+0.89*flare)*
              (caustic*(0.058+0.54*light)+ledge*0.18+0.14*reflectivity);
    liquid += reflection(studio_normal(pocket_basis*reflect(ray,n)))*
              ((mirror ? 0.054 : 0.011)*(0.28+0.89*broken));
    float opacity = coverage*(0.86+0.12*caustic);
    // Resolve the small free surface separately. Limit the lateral split
    // at a bevel so the moving air remains a single bead at card scale.
    vec3 trace = mirror ? ray : normalize(mix(ray,wet,0.32));
    vec3 delta = lip-bubble;
    float center = -dot(delta,trace);
    vec3 v = (delta+center*trace)/cavity.w;
    float g = dot(v,v);
    if (center>0.0 && g<3.36) {
        // The narrow wetting film curves up toward the ceiling either
        // side of the bubble. This glint travels with the meniscus.
        vec2 rim_uv = studio_normal(pocket_basis*v).xy;
        float climb = 0.67+0.27*smoothstep(0.78,1.64,abs(rim_uv.x));
        float contact = 1.0-smoothstep(0.0,0.22,abs(rim_uv.y-climb));
        float meniscus = contact*smoothstep(0.86,1.33,g)*(1.0-smoothstep(1.54,3.36,g));
        liquid += ice*(0.13+0.48*broken)*meniscus;
        vec3 normal = normalize(v-trace*sqrt(max(0.0,1.0-g)));
        vec3 gas = studio_normal(pocket_basis*normal);
        float arc = 1.0-smoothstep(0.0,0.31,abs(g-0.71+0.08*gas.x));
        float flash = smoothstep(0.896,0.992,dot(gas,normalize(vec3(-0.49,0.45,0.75))));
        float gleam = smoothstep(0.933,0.999,dot(gas,normalize(vec3(-0.21,0.56,0.81))));
        float silver = smoothstep(0.23,0.88,0.68*gas.x-0.75*gas.y);
        vec3 air = vec3(0.009,0.023,0.034)+ice*0.058*max(0.0,1.0-g);
        air += ice*arc*(0.044+0.75*silver);
        air += vec3(1.0,0.98,0.93)*(1.32*flash+0.82*gleam);
        air += ice*0.14*smoothstep(0.30,0.92,gas.y);
        float mask = 1.0-smoothstep(0.78,1.21,g);
        deflect = mix(deflect,0.24*v,mask);
        gain = mix(gain,0.14+0.37*max(0.0,1.0-g),mask);
        liquid = mix(liquid,air,mask);
        opacity = max(opacity,1.0-smoothstep(0.95,1.22,g));
    }
    vec3 bend = pocket_basis*deflect;
    d = normalize(d+rotate_by(vec4(-spin.xyz,spin.w),bend)*coverage);
    return vec4(liquid,opacity);
}

// Colour centres in the older growth. A broad return of colour sweeps
// through the whole cluster with incidence. Narrower returns follow the
// refracted, nested {100} or {111} surfaces within each individual block.
vec4 schiller(vec3 pos, vec3 eye, vec3 sample_pos, float growth,
              float incidence, float grain, float grade) {
    vec3 n = vec3(iridescence.x,1.0,0.24);
    float field = dot(pos-vec3(0.0,0.62,0.0),n);
    float order = max(hi(abs(sample_pos)),dot(abs(sample_pos),vec3(1.0))/cell.w);
    float layers = order-growth;
    float turn = dot(eye,vec3(0.61*sign(n.x),0.29,0.046));
    float phase_shift = turn+field*iridescence.w+iridescence.y;
    phase_shift += 0.26*layers+0.12*(grade-0.5)+0.13*(grain-0.5)+0.09*incidence;
    // Keep broad spectral windows between deep indigo absorption bands.
    vec3 pulse = 0.5+0.5*cos(6.283185*(phase_shift+vec3(0.0,0.64,0.32)));
    pulse *= pulse;
    vec3 a = vec3(0.015,0.60,0.459);
    vec3 b = vec3(0.046,0.116,0.697);
    vec3 c = vec3(0.44,0.034,0.50);
    if (iridescence.z>0.0) {
        a = vec3(0.91,0.495,0.081);
        b = vec3(0.584,0.055,0.293);
        c = vec3(0.118,0.062,0.585);
    }
    vec3 tint = a*pulse.x + b*pulse.y + c*pulse.z;
    float band = 0.5+0.5*cos(6.283185*(2.27*phase_shift+1.31*layers+0.17*grain));
    float pulse_edge = smoothstep(0.71,0.98,band);
    float sheen = pulse_edge*(0.17+0.87*grain);
    return vec4(tint,sheen);
}

void fragment() {
    mat3 inverse_frame = transpose(frame);
    vec3 n = normalize(inverse_frame * NORMAL);
    vec3 view = normalize(inverse_frame * VIEW);
    int owner = int(round(UV.x));
    float wear = owner < count ? habit[min(owner,9)].w : 0.57;
    vec2 face = planar(cell.xyz,n);
    vec2 offset_uv = vec2(COLOR.r,COLOR.g) + vec2(n.y*0.71-n.z*0.36,n.x*0.45);
    vec3 etch = texture(terraces,face*(0.25+0.29*UV.y)+offset_uv).rgb;
    // Broad warping, then a smaller scale of square hillocks. The same
    // perturbed normal affects transmission and the reflected studio.
    float flank = smoothstep(0.38,1.0,max(abs(face.x),abs(face.y)));
    float fresh = 1.0-smoothstep(0.012,0.042,abs(COLOR.b-0.335));
    float scar = max(fresh,1.0-smoothstep(0.02,0.11,abs(COLOR.b-0.42)));
    float bloom = smoothstep(0.72,1.21,COLOR.a*0.68+wear*0.65);
    vec3 hill = texture(terraces,face*0.147+offset_uv.yx*0.71).rgb;
    float etched = clamp(bloom*(0.39+0.76*hill.z)+0.31*scar+0.21*flank*wear,0.0,1.0);
    float worn = (0.31+0.69*flank+0.26*COLOR.g)*(0.24+1.23*wear);
    vec2 bow = (face+offset_uv.yx*0.17)*(COLOR.a-0.27)*(0.014+0.057*wear);
    vec2 ledge = (hill.xy-0.50196)*(0.016+0.119*wear*wear);
    vec2 scratch = (etch.xy-0.50196)*(0.033+0.11*worn+0.082*etched);
    vec3 slope_n = relief(bow+ledge+scratch,n);
    n = normalize(n + slope_n * smoothstep(0.03,0.29,dot(view,n)));
    vec3 d = refract(-view,n,0.6993);
    vec3 p = cell.xyz * 0.9998;
    float seed = COLOR.r;
    vec4 drop = vec4(0.0);
    float gain = 1.0;
    if (cavity.w>0.0 && owner==lead) {
        // Reduce the apparent split where the bubble straddles the
        // crystal's outer corner. Transmission still sees both media.
        vec3 sight = normalize(mix(-view,d,0.043));
        drop = fluid(rotate_by(spin,p),rotate_by(spin,sight),seed,d,gain);
    }
    float radius = UV.y;
    vec4 upper = owner < count ? high_cut[min(owner,9)] : vec4(cell.w);
    vec4 lower = owner < count ? low_cut[min(owner,9)] : vec4(cell.w);
    vec4 hit = escape(p,d,upper,lower);
    vec3 bed_n = vec3(-shelf.z,1,shelf.w);
    vec3 slope = rotate_by(spin,d)*radius;
    float floor_t = bed_hit(site,slope,hit.w);
    vec3 root = site+slope*floor_t;
    bool buried = floor_t < hit.w;
    if (buried) {
        hit = vec4(rotate_by(vec4(-spin.xyz,spin.w),-normalize(bed_n)),floor_t);
    }
    vec3 far = p+d*hit.w;
    vec3 mirror = reflect(d,hit.xyz);
    float bounce = buried ? 0.0 : 1.0-smoothstep(0.68,0.732,dot(hit.xyz,d));
    vec4 second = hit;
    if (bounce>0.0) second = escape(far-hit.xyz*0.0005,mirror,upper,lower);
    vec3 back = far + mirror*second.w*bounce;
    vec3 last = normalize(mix(d,mirror,bounce));
    vec3 final_n = normalize(mix(hit.xyz,second.xyz,bounce)+0.0001*last);
    vec3 outgoing = refract(last,-final_n,1.43);
    if (dot(outgoing,outgoing) < 0.01) outgoing = reflect(last,final_n);
    vec3 probe = site + rotate_by(spin,back-p)*radius;
    vec4 through = vec4(0.0);
    if (buried) through = substrate(root);
    else if (owner < count) through = behind(probe,rotate_by(spin,outgoing),owner);
    vec3 e = frame*final_n;
    vec3 l = frame*reflect(last,final_n);
    float total = hit.w + 0.76*bounce*second.w;
    vec3 inv_d = reciprocal(d);
    float grade = COLOR.g;
    // Sample the position within the crystal, independently of the face
    // through which it was seen. The two projections are non-parallel.
    vec3 m = p + 0.5*hit.w*d;
    vec3 near_field = mix(p,m,0.46);
    vec3 frost = texture(veils,(m.xy+vec2(0.39,-0.83)*m.z)*0.204+seed).rgb;
    vec3 grit = texture(veils,(back.zy+vec2(-0.74,0.38)*back.x)*0.38-grade).rgb;
    vec3 plume = texture(veils,(near_field.xy+vec2(-0.62,0.48)*near_field.z)*0.315+grade).rgb;
    float ripple = (0.23+wear)*(0.137*(frost.r-0.5)+0.061*(plume.r-0.5));
    vec3 offset = (vec3(seed,0.8*grade,fract(seed*5.29))-0.5)*0.176;
    float growth = 0.56 + 0.24*seed + ripple;
    float core_r = growth * (0.39 + 0.38*grade) + (0.022+0.11*wear)*(plume.r-0.5);
    vec3 start = p - offset;
    float inner = inside(start,inv_d,growth,hit.w);
    float fine = inside(start,inv_d,growth+0.013,hit.w) - inner;
    float shell = inside(start,inv_d,growth+0.026+0.098*plume.r,hit.w) - inner;
    float nucleus = inside(start,inv_d,core_r,hit.w);
    if (bounce > 0.0) {
        inner += 0.76*bounce*inside(far-offset,reciprocal(mirror),growth,second.w);
    }
    float thickness = total*(0.16+1.50*radius);
    float stain = 0.58*frost.r+0.30*plume.r+0.12*grit.g;
    float base = 1.0-smoothstep(-0.05,0.72,dot(site+0.5*hit.w*slope,bed_n)/max(0.1,radius));
    float mist = smoothstep(0.75,1.09,0.60*plume.r+0.40*grit.r+wear*0.39+0.24*base);
    float fog = 1.0-exp2(-thickness*(wear*0.063+0.55*wear*base+mist*(0.19+1.13*wear)));
    float density = (0.34 + 1.13*radius)*(0.76 + 0.30*grade)*(0.54+0.91*stain);
    if (cell.w < 1.5) density *= 1.24;
    vec3 bands = max(vec3(0),vec3(total-inner,inner,shell)) * density;
    vec3 core = mix(water, rim, 0.34*(1.0-grade));
    vec3 edge = mix(rim,water,0.21*seed);
    if (zone==1) bands.z *= 2.77;
    vec3 weight = vec3(0.51*bands.x+1.54*bands.z,1.12*bands.y,0.37*nucleus);
    float record = owner == lead ? 1.0 : smoothstep(0.21,0.52,radius)*smoothstep(0.32,0.79,grade);
    float warmth = 0.0;
    if (zone==4) {
        // A cloud along the refracted chord. Its density has no boundary
        // or hard inner facet, even when the neighbouring faces split it.
        vec3 focus = start + d*clamp(-dot(start,d),0.0,hit.w);
        float spread = 0.38 + 0.24*core_r;
        warmth = record*exp2(-dot(focus,focus)/(spread*spread))
               * smoothstep(0.03,0.76,hit.w)*(0.86+0.25*frost.g);
        weight.z = 0.0;
        fog *= 1.0-0.39*warmth;
    }
    float amount = dot(weight,vec3(1.0));
    vec3 color = (weight.x*edge + weight.y*core + weight.z*pearl) / max(0.001,amount);
    float chalk_band = 0.0;
    if (zone==5) {
        vec3 start_ray = (site-layer_origin.xyz)*layer_origin.w;
        vec3 travel = slope*(hit.w*layer_origin.w);
        // Three-point Gauss quadrature along the refracted chord. For
        // internally reflected light include the midpoint of the return.
        vec3 layers = (deposit_at(start_ray+travel*0.112702)+deposit_at(start_ray+travel*0.887298))*(5.0/18.0)
                    + deposit_at(start_ray+travel*0.5)*(8.0/18.0);
        if (bounce>0.0) {
            vec3 turn = start_ray+travel+rotate_by(spin,mirror)*(0.5*second.w*radius*layer_origin.w);
            layers = mix(layers,deposit_at(turn),0.76*bounce*second.w/max(total,0.001));
        }
        color = deposit_tint(layers);
        chalk_band = layers.y;
        core = color;
        edge = color*0.68;
        amount *= 0.97+0.26*layers.z;
    }
    vec4 opal = vec4(0.0);
    float layer_mask = 0.0;
    if (iridescence.w>0.0) {
        vec3 pos = site+0.38*slope*hit.w;
        opal = schiller(pos,rotate_by(spin,view),start+0.38*d*hit.w,
                        growth,dot(n,view),stain,grade);
        // Where a separate core is present, let the old colour show
        // through. A golden reflection crossing green mustn't erase it.
        float inner_zone = smoothstep(0.12,0.71,weight.y/max(0.001,amount));
        float retain = zone==1 ? 0.88 : 0.54;
        layer_mask = zone==0 ? 1.0 : (zone==5 ? 0.81-0.72*chalk_band : 1.0-retain*inner_zone);
        float strength = layer_mask*(zone==0 ? 0.89 : 0.68);
        color = mix(color,opal.rgb,strength);
        core = mix(core,opal.rgb,strength);
        edge = mix(edge,opal.rgb*0.42,strength);
    }
    // A short optical path retains more of the colour of the incident sky.
    float thin = 1.0-smoothstep(0.05,1.12,thickness);
    float grey = dot(color,vec3(0.29,0.56,0.15));
    color = clamp(color+0.073*(color-grey),vec3(0.0),vec3(1.0));
    color = mix(color,grey*vec3(0.98,1.0,1.04)+0.085,0.54*thin);
    float dye = 1.0-exp2(-amount*1.64);
    vec3 attenuation = exp2(-amount * (vec3(1.65)-color*1.47));
    float key = clamp(0.43+0.44*e.y-0.29*e.x+0.34*l.y+0.15*(grit.g-0.5)
                   + 0.23*(frame*m).y,0.04,1.0);
    float source = (0.087 + 0.855*key*key + 0.087*grit.g) * (1.0 - 0.44*through.a);
    float transmission = exp2(-0.42*amount-0.09*thickness);
    vec3 body = mix(color,color*color,0.39) * dye * source * (0.49+1.06*transmission);
    body += pearl * chalk_band * (0.078+0.23*source)*dye*transmission;
    body += mix(vec3(0.023,0.055,0.079)*(0.27+key),through.rgb,through.a)*attenuation;
    body += (0.006*bounce+0.016*fog+0.13*grit.b)*vec3(0.69,0.84,1.0)*dye;
    vec3 secondary = reflection(normalize(l+0.32*(frame*back)));
    body += secondary * attenuation * (0.021+0.061*bounce);
    // The thin bright contours belong to the buried layer, split by refraction.
    float remnant = smoothstep(0.26+0.27*wear,0.76,0.78*frost.r+0.22*grit.g);
    body += (core+0.14) * clamp(fine*0.66,0.0,0.26) * (0.12+frost.g)*remnant;
    float stage = smoothstep(0.13,0.46,radius);
    float preserved = (0.16+0.84*stage)*(0.17+0.87*remnant);
    vec3 skin = deposit(start,inv_d,d,hit.w,growth,frost.g)*preserved;
    body *= 1.0 - 0.50*skin.z;
    body += (edge+0.046)*skin.z*0.19;
    body += (core*0.62+0.26)*(0.27*skin.x+0.15*skin.y);
    if (iridescence.w>0.0) {
        // The glancing return is strongest on a preserved buried face.
        // Leave quiet dark intervals between it and the next reflection.
        float depth = smoothstep(0.05,0.65,thickness)*dye;
        float flash = (0.32+0.79*key)*depth*layer_mask;
        vec3 jewel = opal.rgb*opal.rgb+0.31*opal.rgb;
        float stratified = (0.14+0.72*remnant+0.17*grade)*opal.a;
        body *= 1.0-0.28*depth*layer_mask*(1.0-stratified);
        body += (jewel+0.023)*flash*(0.065+0.70*stratified);
        vec3 fringe = mix(opal.rgb,vec3(0.48,0.71,0.87),0.27);
        body += fringe*(0.47*skin.x+0.13*skin.y)*layer_mask;
    }
    if (zone==4) {
        body = mix(body,body*0.38+pearl*(0.23+0.39*source),warmth);
    } else {
        vec3 heart = deposit(start,inv_d,d,hit.w,core_r,grit.g)*preserved;
        float ink = zone==1 ? 0.98 : 0.19+0.49*grade;
        body += (pearl+0.07)*(0.29*heart.x+0.17*heart.y+0.12*heart.z)*ink;
        body += pearl*0.088*nucleus*(0.28+frost.g)*source;
    }
    if (!buried) {
        float gap = border(far,1.0);
        float bright = sq(1.0-smoothstep(0.0,0.11,gap));
        float arc = sq(1.0-smoothstep(0.0,0.017,abs(gap-0.032)));
        body += (water+vec3(0.34,0.42,0.55))*(0.16*bright+0.13*arc)*(0.21+grit.g);
    }
    vec3 r = frame*reflect(-view,n);
    // The light banks span the whole specimen. Parallel facets sample
    // different parts of them even on crystals with identical orientation.
    vec3 pivot = rotate_by(vec4(-spin.xyz,spin.w), site-vec3(0,0.54,0));
    vec3 window = reflection(normalize(r+frame*mix(cell.xyz*radius,pivot,0.61)*0.58));
    float grazing = pow(1.0-clamp(dot(view,n),0.0,1.0),5.0);
    vec3 spec = window * (0.017+0.085*grazing);
    float glaze = smoothstep(0.27,0.79,etch.z)*worn;
    spec *= max(0.08,1.0-0.31*glaze-0.61*etched);
    spec += vec3(0.46,0.54,0.65)*(0.089*glaze+0.21*length(slope_n))*(0.58+0.43*r.y);
    spec += vec3(0.48,0.58,0.72)*(0.24*grazing + COLOR.b*(0.053 + 0.17*max(0.0,r.y)));
    // The true recessed steps alternate a dark riser and a bright
    // terrace. Carry the changing reflection of the bevel into the lip.
    if (hopper && owner==lead && COLOR.b > 0.09 && COLOR.b < 0.9 && scar<0.5) {
        vec3 q = abs(cell.xyz);
        float depth = 1.0-hi(q);
        float span = max(min(q.x,q.y),min(max(q.x,q.y),q.z));
        if (COLOR.b<0.32) {
            body *= 0.47;
            body += (mix(edge,water,0.62)+0.08)*(0.037+0.084*plume.r);
            spec *= 0.67;
        } else if (COLOR.b<0.72) {
            // The alpha on these facets stores the radius of the actual
            // inner lip. Reflection dies away under frosted patches.
            float line = 1.0-smoothstep(0.002,0.016+0.018*hill.z,abs(span-COLOR.a));
            body *= 1.04-0.39*depth;
            body += (color+0.32)*line*(0.025+0.22*key)*remnant;
        } else {
            body += (core+0.05)*(0.023+0.083*key)*frost.g;
        }
    }
    float cover = dot(site,vec3(-shelf.z,1,shelf.w));
    float shade = 0.31+0.69*smoothstep(-0.04,clamp(1.74*radius,0.11,0.38),cover);
    float alpha = 0.13 + 0.57*dye + 0.16*bounce + 0.29*through.a;
    if (chlorite && radius > 0.12) {
        vec4 dust = moss(start,d,inv_d,hit.w,growth+0.076,seed);
        float mask = dust.a*(0.39+0.56*stage);
        body = mix(body,dust.rgb*(0.82+0.47*key)+body*0.08,mask);
        alpha = mix(alpha,0.97,mask);
        fog *= 1.0-0.54*mask;
    }
    if (inclusion==1 && owner==lead) {
        vec4 band = film(rotate_by(spin,p),rotate_by(spin,d),hit.w,seed);
        body = mix(body,body*0.18+band.rgb,band.a);
        alpha += band.a*0.39;
    } else if (inclusion==2 && owner==lead) {
        vec4 lace = silver(rotate_by(spin,p),rotate_by(spin,d),hit.w,seed);
        body = mix(body,lace.rgb,lace.a);
        alpha = mix(alpha,1.0,lace.a);
    }
    // Cloudy recrystallised patches scatter incident light, especially at
    // the foot. They veil deeper inclusions as well as the rock beneath.
    vec3 milk = mix(vec3(0.69,0.74,0.81),color,0.47);
    body = mix(body,milk*(0.095+0.24*key+0.068*grit.g)*(1.0-0.42*through.a),fog*0.73);
    alpha = mix(alpha,0.96,fog);
    float water_cover = drop.a;
    body = mix(body,body*gain+drop.rgb,water_cover);
    alpha = mix(alpha,0.97,water_cover);
    spec *= 1.0-0.52*water_cover;
    float chalk = etched*(0.22+0.32*etch.z+0.12*hill.z)*(1.0-0.57*water_cover);
    body = mix(body,milk*(0.14+0.16*(frame*n).y+0.13*etch.z),chalk);
    alpha = mix(alpha,0.97,chalk);
    if (fresh>0.0) {
        // Feathering and fractured plates on the unweathered surface.
        // On a broad cleavage the parallel striae break at little pits.
        vec2 cut_uv = vec2(face.x-0.29*face.y,face.y+0.29*face.x);
        vec3 plates = textureLod(veils,cut_uv*vec2(0.22,0.89)+offset_uv,1.5).rgb;
        float split = 1.0-smoothstep(0.008,0.106,abs(plates.g-0.48));
        float ridges = smoothstep(0.49,0.83,0.62*plates.r+0.38*etch.z);
        vec3 chalky = mix(milk,vec3(0.62,0.74,0.84),0.38);
        float flecks = (0.49+0.58*hill.z)*(1.0-0.77*water_cover);
        float dust = 0.046+flecks*(0.104*ridges+0.18*plates.b+0.033*split);
        float facets = fresh*(1.0-0.73*water_cover);
        body = mix(body,body*0.82+chalky*dust,facets);
        spec += chalky*max(0.0,r.y)*(0.022+flecks*(0.11*ridges+0.051*split))*(1.0-0.61*water_cover);
        alpha = mix(alpha,0.98,0.54*fresh);
    }
    if (limonite && cover < 0.94) {
        vec4 rust = oxide(site,cover,radius,scar,flank);
        body = mix(body,rust.rgb*(0.78+0.39*(frame*n).y)+body*0.11,rust.a*0.93);
        spec *= 1.0-0.75*rust.a;
        alpha = mix(alpha,0.98,rust.a);
    }
    ALPHA = clamp(alpha+0.62*grazing + 0.63*hi(spec),0.14,0.98);
    ALBEDO = (body*shade+spec*(0.65+0.35*shade))/(0.14+0.86*ALPHA);
}
