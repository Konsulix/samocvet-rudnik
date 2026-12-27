shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D map_bed : repeat_disable, filter_linear;
uniform sampler3D inside : repeat_disable, filter_linear;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform sampler2D skin : repeat_enable, filter_linear_mipmap;
uniform sampler2D threads : repeat_disable, filter_linear_mipmap;
uniform vec3 curve;
uniform bool wing;
uniform float grade;
varying vec3 site;
varying vec4 cell;
varying flat vec4 spin;
varying flat mat3 frame;
#include "res://shaders/astra/common/optics.gdshaderinc"
#include "res://shaders/astra/rhodo_light.gdshaderinc"

void vertex() {
    // Each blade swings as one solid body about the end of its shaft.
    // Carry its local refracting frame with it, including on the back.
    spin = CUSTOM1;
    if (wing) {
        float phase = COLOR.r*TAU;
        float t = TIME*(1.08+0.38*COLOR.g)+phase;
        float rz = 0.021*sin(t)+0.011*sin(0.73*TIME+2.7*COLOR.b);
        float rx = 0.036*cos(0.83*t+phase);
        vec4 sway = normalize(vec4(rx,0.0,rz,1.0));
        vec3 delta = (CUSTOM0.xyz-vec3(0,-1,curve.y))*CUSTOM0.w;
        VERTEX += rotate_by(spin,rotate_by(sway,delta)-delta);
        vec3 local_n = rotate_by(vec4(-spin.xyz,spin.w),NORMAL);
        spin = vec4(spin.w*sway.xyz+sway.w*spin.xyz+cross(spin.xyz,sway.xyz),
                    spin.w*sway.w-dot(spin.xyz,sway.xyz));
        NORMAL = rotate_by(spin,local_n);
    }
    mat3 m = mat3(MODELVIEW_MATRIX);
    frame = mat3(normalize(m*rotate_by(spin,vec3(1,0,0))),
                 normalize(m*rotate_by(spin,vec3(0,1,0))),
                 normalize(m*rotate_by(spin,vec3(0,0,1))));
    site = VERTEX;
    cell = CUSTOM0;
}

float fold(vec2 x) {
    return dot(curve,vec3(x*x,x.x*x.y));
}
vec2 slope(vec2 p) {
    return 2.0*p*curve.xy+curve.z*p.yx;
}

// Positive root leaving the interior of a*t*t+b*t-c <= 0. The
// conjugate expression also works on the almost planar parts.
float leave(float a, float b, float c) {
    float h = b*b+4.0*a*c;
    if (h<=0.0) return 20.0;
    float denom = b+sqrt(h);
    if (denom<0.000001) return 20.0;
    return (2.0*c)/denom;
}

void sector(vec3 p, vec3 d, float k, float r, inout vec4 hit) {
    vec2 rates = vec2(d.x,-d.x)-d.y*k;
    vec2 gaps = vec2(-p.x,p.x)+r+p.y*k;
    vec2 t = max(gaps,vec2(0.00001))/max(rates,vec2(0.0000001));
    float low = min(t.x,t.y);
    if (low<hit.w) hit = vec4(t.x<t.y ? 1.0 : -1.0,-k,0.0,low);
}

vec4 boundary(vec3 p, vec3 d, vec2 dimensions, float top_y, out float vein) {
    float taper = 0.18*dimensions.y;
    float a = -fold(d.xy);
    float b = d.z-dot(slope(p.xy),d.xy);
    float c = p.z-fold(p.xy);
    float w = dimensions.y-taper*p.y;
    float top = leave(a,b+taper*d.y,max(w-c,0.00001));
    float bottom = leave(-a,-b+taper*d.y,max(w+c,0.00001));
    float s = top<bottom ? 1.0 : -1.0;
    float t = min(top,bottom);
    vec2 grad = slope(p.xy+t*d.xy);
    vec4 hit = vec4(-s*grad.x,taper-s*grad.y,s,t);
    float end = ((d.y>0.0 ? top_y : 1.0)-p.y*sign(d.y))/max(abs(d.y),0.00001);
    if (end<hit.w) hit = vec4(0.0,sign(d.y),0.0,end);
    if (wing) {
        sector(p,d,0.65,0.91,hit);
        sector(p,d,-0.39,0.98,hit);
        sector(p,d,-1.71,1.77,hit);
    } else {
        sector(p,d,0.50,0.73,hit);
        sector(p,d,-0.31,1.08,hit);
        sector(p,d,-1.60,2.10,hit);
        sector(p,d,-3.85,4.07,hit);
    }
    vein = leave(-sign(c)*a,-sign(c)*b,abs(c));
    hit.x /= dimensions.x;
    return vec4(normalize(hit.xyz),max(0.0001,hit.w));
}

vec4 lattice(vec3 p) {
    vec3 uvw = (p+vec3(1.6,0.5,1.6))*0.3125;
    float reach = hi(abs(uvw-0.5));
    return textureLod(inside,uvw,0.0)*(1.0-smoothstep(0.492,0.508,reach));
}

vec4 behind(vec3 start, vec3 dir) {
    vec4 hit = vec4(0.0);
    for (int i=0; i<6; i++) {
        if (hit.a>0.975) break;
        float t = float(i);
        vec4 cell_v = lattice(start+dir*(0.045+t*(0.027+0.015*t)));
        hit += cell_v*(1.0-hit.a);
    }
    vec3 part = hit.rgb/max(0.01,hit.a);
    vec3 low = vec3(0.057,0.001,0.006);
    vec3 high = mix(vec3(0.66,0.087,0.121),vec3(0.46,0.015,0.042),part.b);
    vec3 col = mix(low,high,part.r*part.r)*(0.28+0.83*part.g);
    return vec4(col,hit.a);
}

void fragment() {
    vec3 v = normalize(VIEW*frame);
    vec3 n = normalize(NORMAL*frame);
    vec3 scale = vec3(1.0/UV.x,1.0,1.0);
    vec3 p = cell.xyz*scale;
    float salt = COLOR.r;
    float wear = COLOR.g;
    float heart = COLOR.b;
    float cut = COLOR.a;
    vec2 uv = (p.xy+vec2(0.43,0.87)*p.z*cut)*0.328+salt;
    vec3 relief = texture(skin,uv).rgb;
    float frost = smoothstep(0.49,1.09,relief.b+0.24*wear);
    // Keep distinct cleavage facets but let the light bend partway
    // across each one, following the local quadratic surface.
    float side = sign(n.z);
    vec2 grad = -side*slope(p.xy)+vec2(0.0,0.18*UV.y);
    vec3 curved = normalize(vec3(grad.x*scale.x,grad.y,side));
    n = normalize(mix(n,curved,(1.0-cut)*(wing ? 0.19 : 0.36)));
    vec2 etched = (relief.rg-0.502)*(0.023+0.15*wear+0.12*frost);
    n = normalize(n+vec3(etched,0.0)*smoothstep(0.08,0.31,dot(n,v)));
    float pixel = max(length(dFdx(p)),length(dFdy(p)));
    float lod = clamp(log2(pixel*171.0),0.34,4.1);
    const float ior = 1.64;
    vec3 d = refract(-v,n,1.0/ior);
    vec3 step_v = d*scale;
    float at;
    vec4 hit = boundary(p,step_v,UV,UV2.y>0.5 ? UV2.x : 1.0,at);
    vec3 last = p+step_v*hit.w;
    vec3 mid = 0.5*(last+p);
    vec3 end = site+rotate_by(spin,d)*(cell.w*hit.w);
    vec3 ray = refract(d,-hit.xyz,ior);
    float tir = 1.0-step(0.001,dot(ray,ray));
    ray = mix(ray,reflect(d,hit.xyz),tir);
    vec4 other = behind(end,rotate_by(spin,ray));
    vec3 exit_dir = frame*ray;
    vec3 far = frame*hit.xyz;
    vec3 cloud = textureLod(mist,mid.xy*0.36+vec2(salt,wear)+mid.z*0.33,lod).rgb;
    vec3 film = textureLod(mist,last.yx*0.29-vec2(heart,salt),lod+0.5).rgb;
    float sky = clamp(0.46+dot(exit_dir,vec3(-0.19,0.39,-0.18))+0.12*far.y,0.0,1.0);
    float key = clamp(0.51+dot(frame*n,vec3(-0.36,0.31,0.09))+0.17*(cloud.g-0.51),0.0,1.0);
    float rise = clamp(mid.y*0.5+0.5,0.0,1.0);
    float length_v = min(3.0,hit.w*(cell.w*4.8+0.23)+0.29*tir);
    float strength = length_v*(0.73+0.68*cloud.r+0.46*heart)*(1.43-0.54*rise);
    float ink = clamp(0.083+0.776*grade+0.27*heart+0.52*(salt-0.49)+0.42*(cloud.r-0.5),0.0,1.0);
    vec3 dye = mix(vec3(0.34,1.47,1.08),vec3(0.93,4.82,3.54),ink);
    vec3 red = mix(vec3(0.94,0.253,0.298),vec3(0.374,0.0071,0.029),ink);
    vec3 transmitted = exp2(-strength*dye);
    vec3 environment = vec3(0.96,0.86,0.81)*(0.009+0.39*sky*sky);
    environment += rhodo_light(normalize(exit_dir+frame*last*0.24),wear)*(0.008+0.023*tir);
    vec3 ground = mix(environment,other.rgb,other.a);
    float back = max(0.0,1.0-exp2(-2.01*length_v));
    float exposure = mix(0.184,0.93,rise*rise);
    float bleed = 0.021+0.235*key*key+0.16*sky+0.134*film.g;
    if (wing) bleed *= 0.88+0.52*cloud.r;
    vec3 body = ground*transmitted+back*red*bleed*exposure;
    vec3 pale = mix(vec3(0.93,0.66,0.63),vec3(1.0,0.35,0.44),ink);
    float edge = smoothstep(0.71,1.06,mid.y+0.11*film.r);
    float ribbon = 1.0-smoothstep(0.009,0.067,abs(mid.y-0.73-cloud.r*0.16));
    body += pale*(0.049*edge+0.068*ribbon+0.018*film.b)*back*key;
    body *= mix(vec3(1.0),vec3(0.86,0.55,0.68),cut*back);
    // The branch network lives at z = fold(x,y). Occlude it where
    // the refracted chord reaches another face before that mid-surface.
    if (at>0.0 && at<hit.w) {
        vec2 pos = p.xy+step_v.xy*at;
        vec2 coord = pos*0.50+0.5;
        // Anchor the midrib at the root. Successive whorls differ in
        // how far the branches reach and how much carbonate they carry.
        float arch = coord.y*(1.0-coord.y);
        if (!wing) {
            coord.x += (coord.x-0.5)*(wear-0.41)*0.65+arch*(salt-0.5)*0.58;
            coord.y += arch*((wear-0.45)*0.63+pos.x*(salt-0.5)*0.31);
        }
        if (salt<0.5) coord.x = 1.0-coord.x;
        vec2 thread = textureLod(threads,coord,clamp(log2(293.0*pixel),0.0,3.81)).rg;
        float fade = 1.0-smoothstep(0.45,0.50,max(abs(coord.x-0.5),abs(coord.y-0.5)));
        float trace = wing ? 1.19*thread.g : thread.r*(0.31+0.81*wear+0.31*salt);
        vec3 extinction = exp2(-strength*dye*(at/hit.w));
        if (wing) {
            // A colourless seam in the shaft catches light inside
            // the plate. It ends before the milky termination.
            float shaft = 1.0-smoothstep(0.012,0.046+pixel,abs(pos.x));
            float gleam = shaft*smoothstep(-0.96,-0.43,pos.y)*(1.0-smoothstep(0.58,0.96,pos.y));
            body += vec3(0.67,0.43,0.39)*extinction*gleam*(0.14+0.26*key);
        }
        body += (0.129+0.25*key)*pale*extinction*min(0.89,trace*1.95)*fade*smoothstep(0.0,0.26,rise);
    }
    if (wing) {
        float end_v = mid.y-0.14*abs(mid.x)+0.039*(film.r-0.5);
        float lace = smoothstep(0.37+0.36*salt,0.946,end_v);
        lace += 0.24*(1.0-smoothstep(0.01,0.042,abs(end_v-0.41-0.217*salt)));
        body = mix(body,pale*(0.14+0.51*key+0.21*cloud.g),lace*back*0.83*(1.0-smoothstep(0.01,0.69,heart)));
    }
    vec3 normal_world = rotate_by(spin,n);
    float shade = lattice(site+normal_world*0.063).a;
    shade += lattice(site+normal_world*0.164+vec3(0,0.042,0)).a;
    float contact = 1.0-0.26*shade;
    float h = site.y-texture(map_bed,site.xz*0.3125+0.5).y;
    contact *= 0.37+0.63*smoothstep(-0.02,0.22,h);
    vec3 r = frame*reflect(-v,n);
    vec3 bank = rhodo_light(normalize(r+studio_normal(site-vec3(0,0.67,0))*0.71),wear);
    float rim = pow(1.0-clamp(dot(n,v),0.0,1.0),5.0);
    vec3 shine = bank*(0.042+0.079*rim)*(1.0-0.51*frost-0.14*wear);
    shine += vec3(0.97,0.84,0.89)*(0.11*rim+0.045*frost+0.019*cut)*(0.68+0.29*r.y);
    ALBEDO = body*contact+shine*(0.41+0.59*contact);
}
