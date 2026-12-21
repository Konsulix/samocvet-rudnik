shader_type spatial;
render_mode cull_back, unshaded;

// Conductor, no diffuse lobe. The source of all radiance is a small
// analytical studio in camera space. The mirror ray moves across it
// as the specimen turns. Rough areas see broader, softer light sources.
uniform sampler2D fields : repeat_enable, filter_linear_mipmap;
uniform mat3 strata;
uniform bool loose = false;
uniform vec4 assay; // age, fineness, oxide abundance in pits, phase
uniform float alloy_scale; // inverse growth height, zero in pure Au
uniform vec4 film; // contact and radius of the iridescent sulphide
uniform sampler3D surrounds : filter_linear, repeat_disable;
uniform vec3 volume_origin;
uniform float volume_scale;

uniform float irid_area;
uniform vec2 zone;
uniform vec3 ink_origin;

// The metal is authored in specimen space. Project the travelling ink
// onto the surface in this fixed frame, using the existing etch texture.
const mat3 frame = mat3(1.0);
const vec4 spin = vec4(0.0,0.0,0.0,1.0);
const float flank = 1.0;
#include "res://shaders/astra/common/optics.gdshaderinc"
#define growth fields
#define ECLIPSE_MOTION 1.0
#include "res://shaders/astra/common/eclipse.gdshaderinc"
#undef growth
#include "res://shaders/astra/common/zoned.gdshaderinc"
#include "res://shaders/astra/common/sprout.gdshaderinc"

varying vec3 site;
varying vec3 position_view;
varying vec3 normal_site;
varying flat mat3 object_to_view;
varying flat vec3 film_drift;

uniform bool living = false;
uniform vec3 roots[9];
uniform vec3 coat_center;

// A small rotation around the rock contact. Use the same rotation on
// the normals, leaving the assay, etch and film in rest coordinates.
vec3 bend(vec3 p, vec3 turn_vector) {
    vec3 step1 = cross(turn_vector,p);
    return p + step1 + 0.5*cross(turn_vector,step1);
}

void stir(inout vec3 p, inout vec3 n, float stem, highp float clock) {
    // Uneven rests. 720 windows per hour, so the clock wraps in a rest.
    highp float cycle = floor(clock*0.2);
    highp float beat = mod(clock,5.0);
    float choice = fract(cycle*0.3875 + assay.w);
    float start = 0.08 + 1.18*fract(cycle*0.61805556 + assay.w*1.73);
    float t = beat - start;
    if (t<=0.0 || t>=3.65) return;

    vec3 pivot = roots[int(stem)-1];
    vec3 arm = p-pivot;
    float h = (strata*arm).y;
    if (h<=0.14) return;
    float rank = fract(stem*0.38197 + choice);
    float reach = min(1.0,0.54*length(arm));
    t -= 0.84*rank + 0.69*reach;
    if (t<=0.0 || t>=2.12) return;
    float lift = smoothstep(0.0,0.93,t) - smoothstep(1.04,1.79,t);
    float settle = smoothstep(1.54,1.84,t) - smoothstep(1.84,2.12,t);
    float curl = smoothstep(0.33,1.22,t) - smoothstep(1.22,1.98,t);
    float free_tip = smoothstep(0.14,0.87,h);
    // Quartz crust bridges neighbouring twigs. Keep its seat stationary.
    if (dot(coat_center,coat_center)>0.0) {
        free_tip *= smoothstep(0.39,0.83,length(p-coat_center));
    }
    float side = fract(stem*0.57+choice)<0.5 ? -1.0 : 1.0;
    float angle = (lift - 0.105*settle)*(0.104+0.078*rank);
    vec3 turn_vector = vec3((choice-0.5)*angle,0.138*curl*reach,angle)*side*free_tip;
    p = pivot + bend(arm,turn_vector);
    n = bend(n,turn_vector);
}

void vertex() {
    site = VERTEX;
    normal_site = NORMAL;
    if (living && UV.y>0.5) {
        stir(VERTEX,NORMAL,UV.y,TIME);
    }
    mat3 m = mat3(MODELVIEW_MATRIX);
    object_to_view = m*(1.0/length(m[0]));
    position_view = object_to_view*VERTEX;
    film_drift = vec3(0.0);
    if (film.w>0.0) {
        // (20.12, owner) the film wanders over the whole nugget: a slow Lissajous path, in film radii
        highp float t = mod(TIME, 3600.0);
        film_drift = vec3(1.1*sin(t*0.37)+0.35*sin(t*0.91+1.3), 0.7*sin(t*0.29+0.7), 1.0*cos(t*0.31+2.1)+0.3*sin(t*0.83));
    }
}

float ribbon(float x,float width,float blur) {
    return 1.0-smoothstep(width-blur,width+blur,abs(x));
}

vec3 room(vec3 ray,float rough) {
    float h = ray.y+0.18*ray.x-0.08*ray.z;
    float blur = 0.018+0.16*rough;
    float cap = smoothstep(-0.05-blur,0.74+blur,h);
    vec3 studio = mix(vec3(0.058,0.039,0.035),vec3(0.485,0.516,0.61),cap);
    // Warm low bounce, black flag, cream sweep and a high softbox.
    float table = ribbon(h+0.68+0.23*ray.x,0.155,0.093+blur);
    studio += vec3(0.49,0.342,0.25)*table;
    float bounce = ribbon(h+0.21-0.09*ray.x,0.068,0.027+blur);
    studio += vec3(0.96,0.80,0.55)*bounce*(0.55-0.36*ray.x);
    float sweep = ribbon(h-0.212,0.129,blur);
    studio += vec3(0.83,0.79,0.71)*sweep;
    float key = dot(ray,normalize(vec3(-0.69,0.72,0.47)));
    studio += vec3(1.45,1.41,1.31)*smoothstep(0.73-blur,0.90+0.48*blur,key);
    float flag = ribbon(ray.x-0.34*ray.z-0.24,0.14,blur);
    studio *= 1.0-0.84*flag*smoothstep(-0.12,0.15,h);
    // Strip boxes behind the right shoulder and at the edge of frame.
    float edge = dot(ray,normalize(vec3(0.81,0.24,-0.68)));
    float strip = ribbon(ray.x-0.41*ray.z-0.31,0.079,blur);
    studio += vec3(2.42,2.50,2.94)*smoothstep(0.86-blur,0.968+0.27*blur,edge);
    studio += vec3(3.36,3.10,2.82)*strip*smoothstep(-0.50,-0.09,h)*(1.0-0.54*rough);
    float lamp = dot(ray,normalize(vec3(-0.32,0.73,-0.63)));
    studio += vec3(6.7,6.35,6.1)*smoothstep(0.976-0.057*rough,0.999,lamp)*(1.0-0.75*rough);
    return studio;
}

void fragment() {
    if (grow_on>0.5 && grow_h< -999.0) discard;
    vec3 p = site+assay.w;
    vec3 axis = normalize(normal_site);
    vec3 w = axis*axis;
    w *= w;
    w /= dot(w,vec3(1.0));
    vec4 tx = texture(fields,p.zy*1.52);
    vec4 ty = texture(fields,p.xz*1.52);
    vec4 tz = texture(fields,p.xy*1.52);
    vec4 data = tx*w.x+ty*w.y+tz*w.z;
    vec3 slope = w.x*vec3(0.0,tx.g-0.5,tx.r-0.5)
            + w.y*vec3(ty.r-0.5,0.0,ty.g-0.5)
            + w.z*vec3(tz.r-0.5,tz.g-0.5,0.0);
    vec2 uv = vec2(p.x-0.38*p.z,p.y+0.74*p.z);
    vec4 wide = texture(fields,uv*0.51);
    vec4 grain = texture(fields,uv*4.85);
    float wear = 0.67*COLOR.r+0.33*assay.x;
    float pit = clamp(0.77*data.a+0.39*grain.a,0.0,1.0);
    float rough = clamp(0.12+0.65*wear+0.27*pit+0.15*(wide.b-0.5),0.06,0.95);
    slope += vec3(wide.rg-0.5,wide.b-0.5)*0.43+0.39*vec3(grain.rg-0.5,grain.b-0.5);
    // The growth coordinate runs inward across a triangular crystal
    // face or obliquely along a folded sheet. Fade unresolved steps.
    float spacing = 7.0+8.0*COLOR.b;
    float wave = UV.x*spacing;
    float resolve = 1.0-smoothstep(0.17,0.64,fwidth(wave));
    vec3 along = dFdx(VERTEX)*dFdx(UV.x)+dFdy(VERTEX)*dFdy(UV.x);
    // Half precision must have a finite divisor on bevels and wires,
    // where the terrace coordinate is deliberately constant.
    along *= 64.0;
    along /= max(0.001,length(along));
    float ridge = sin(6.283185*wave+1.15*(data.b-0.5))+0.37*sin(12.56637*wave);
    float facets = smoothstep(0.0,0.072,UV.x)*COLOR.b;
    vec3 growth = along*ridge*(0.068+0.065*wide.b)*resolve*facets;
    vec3 n = normalize(NORMAL+growth+object_to_view*slope*(0.053+0.35*wear+0.28*pit)*(1.0-0.35*facets));
    vec3 r = reflect(-VIEW,n);
    vec3 ray = normalize(r+position_view*0.205);
    vec3 bands = vec3(0.0);
    float matte = 0.0;
    if (zone.y>zone.x) {
        float level = (site.y-zone.x)/(zone.y-zone.x);
        matte = growth_zones(level,wide.b,fract(assay.w),vec3(1,0,0),vec3(0,1,0),bands);
        rough = min(1.0,rough+0.42*matte+0.22*bands.r);
    }
    vec3 incident = room(ray,rough);
    // Only the reflected ray sees another ribbon (a second, warmer
    // reflection) or a piece of darker, diffuse rock instead of the sky.
    vec3 loc = (site-volume_origin)*volume_scale+0.5;
    vec3 direction = transpose(object_to_view)*r*volume_scale;
    vec3 bias = axis*volume_scale;
    vec2 near_hit = texture(surrounds,loc+bias*0.097+direction*0.092).rg;
    vec2 mid_hit = texture(surrounds,loc+bias*0.068+direction*0.213).rg;
    vec2 far_hit = texture(surrounds,loc+bias*0.046+direction*0.36).rg;
    vec2 hits = max(near_hit,max(0.86*mid_hit,0.61*far_hit));
    vec2 nearby = texture(surrounds,loc+bias*0.175).rg;
    float grazing = pow(1.0-clamp(dot(n,VIEW),0.0,1.0),5.0);
    vec3 f0 = mix(vec3(1.0,0.456,0.047),vec3(1.0,0.595,0.092),assay.y);
    if (zone.y>zone.x) {
        f0 = mix(f0,vec3(0.87,0.27,0.088),0.87*matte);
        f0 = mix(f0,vec3(0.66,0.135,0.055),min(1.0,bands.r));
        f0 = mix(f0,vec3(1.0,0.77,0.32),bands.g);
    }
    float height = (strata*site).y;
    if (alloy_scale>0.0) {
        // A late silver-rich cap. The scalloped front cuts across folds
        // and wraps around a wire. A thinner, interrupted band precedes it.
        float front = site.y*alloy_scale+0.11*(data.b-0.5)+0.16*(wide.b-0.5);
        front += 0.051*sin(6.7*site.x+3.1*site.z+assay.w);
        float silver = smoothstep(0.525,0.614,front);
        float band = ribbon(front-0.46,0.018,0.017)*smoothstep(0.32,0.61,wide.b);
        silver = max(silver,band*0.88);
        float seam = ribbon(front-0.55,0.019,0.025);
        f0 = mix(f0,vec3(0.964,0.932,0.829),silver);
        // Cooler sky in the white alloy, compressed softbox highlights.
        vec3 cold = incident*vec3(0.59,0.74,0.98);
        incident = mix(incident,cold/(1.0+0.52*cold),silver);
        incident *= 1.0-0.58*seam;
    }
    if (film.w>0.0) {
        vec3 delta = (site-film.xyz)/film.w;
        // Let the film creep at different depths while pits and grain stay fixed.
        delta -= film_drift;
        float reach = length(delta*vec3(0.84,1.21,1.0));
        float island = reach+0.51*(wide.b-0.5)+0.30*(data.b-0.5)-0.25*pit;
        float cover = irid_area>=1.0 ? 1.0 : 1.0-smoothstep(0.72,1.10,island);
        // Coverage describes where film is present. A continuous film
        // still has thin, nearly clear gaps between thicker pools.
        float depth = 1.37-island+0.26*wide.r;
        if (irid_area>0.25) {
            vec3 q = delta+0.66*film_drift;
            vec3 pools = sin(q*vec3(1.81,2.14,1.67)+q.yzx*0.63+wide.b);
            float pooled = 1.54-length(pools)+0.48*(data.b-0.5)+0.22*pit;
            depth = mix(depth,pooled,smoothstep(0.25,1.0,irid_area));
        }
        // The optical path through the skin shortens at grazing angles.
        float cos_i = clamp(dot(n,VIEW),0.0,1.0);
        float thick = depth*sqrt(0.68+0.32*cos_i*cos_i);
        // (20.12, owner) colours slide inside the film: a slow wave of thickness over the skin
        thick += 0.24*sin(TIME*2.1+9.0*(delta.x*0.7+delta.y));
        vec3 skin = mix(vec3(0.62,0.19,0.07),vec3(0.24,0.066,0.31),smoothstep(0.35,0.63,thick));
        skin = mix(skin,vec3(0.036,0.147,0.55),smoothstep(0.59,0.86,thick));
        skin = mix(skin,vec3(0.022,0.49,0.41),smoothstep(0.86,1.21,thick));
        float tint = 0.90*smoothstep(0.28,0.66,thick);
        f0 = mix(f0,skin,cover*tint);
    }
    vec3 fresnel = mix(f0,vec3(1.0,0.957,0.82),grazing*0.86);
    // Gold that breaks through the opposite face is outside the rock,
    // even though it lies below the main contact plane.
    float reverse = smoothstep(0.13,0.35,-height);
    float open = loose ? 1.0 : max(smoothstep(-0.06,0.21,height),0.88*reverse);
    float sky = clamp(COLOR.g*(0.46+0.54*open)*(1.0-0.58*pit),0.09,1.0);
    vec3 bounce = mix(f0,vec3(1.0),0.29)*(incident*0.32+vec3(0.19,0.16,0.11));
    incident = mix(incident,bounce,0.81*smoothstep(0.09,0.88,hits.r));
    vec3 ground = vec3(0.15,0.145,0.139)*(0.49+0.87*wide.b);
    incident = mix(incident,ground,0.78*smoothstep(0.04,0.84,hits.g));
    sky *= 1.0-0.31*min(1.0,nearby.r+nearby.g);
    float oxide = assay.z*smoothstep(0.60,0.97,wide.a*0.5+0.65*pit+0.30*wide.b);
    vec3 gold = incident*fresnel*mix(f0*0.32,vec3(1.0),sky)*sky;
    gold = mix(gold,gold*vec3(0.34,0.164,0.073),oxide);
    if (anomaly>=0.0) {
        vec3 local = site-ink_origin;
        float falloff = 1.0-smoothstep(0.35,0.85,abs(local.z));
        vec3 start = vec3(local.x,local.y-0.081*eclipse_scale,1.1*eclipse_scale);
        float radius = length(local.xy)/eclipse_scale;
        float pulse = sin(TIME*1.7952+anomaly*6.283185);
        float shadow = 1.0-smoothstep(0.13,0.50,radius-0.036*pulse);
        vec3 base = mix(gold,gold*vec3(0.095,0.012,0.16)+vec3(0.028,0.002,0.058),shadow);
        vec3 ink = eclipse(base,start,vec3(0,0,-1),2.2*eclipse_scale,1.0,vec3(0.0),
                vec3(1.0,0.08,0.018),0.0,0.0,anomaly);
        gold = mix(gold,base+(ink-base)*1.32,falloff);
    }
    if (grow_on>0.5) gold += sprout_light(site,grazing,VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
    ALBEDO = gold;
}
