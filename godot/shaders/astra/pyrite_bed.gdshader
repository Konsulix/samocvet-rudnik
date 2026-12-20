shader_type spatial;
render_mode cull_back, specular_schlick_ggx, diffuse_burley;

uniform sampler2D boulder : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fracture_scan : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief_scan : repeat_enable, filter_linear_mipmap;
uniform vec3 up;
uniform vec4 solids[8];
uniform vec4 spins[8];
uniform vec4 cuts[8];
uniform vec4 solar;
uniform vec2 fan;
uniform float radii[40];
uniform vec4 barite;
uniform vec4 pockets[9];
uniform mat3 strata;
uniform vec3 base;
uniform vec2 strike;
uniform float phase;
#include "res://shaders/astra/common/limonite_rock.gdshaderinc"

varying vec3 site;
varying vec3 local_n;
varying flat vec3 u;
varying flat vec3 v;
varying float bed_contact;

vec3 unspin(vec4 q, vec3 w) {
    return w+2.0*cross(q.xyz,cross(q.xyz,w)-q.w*w);
}

// Contact follows the actual growth planes rather than a round shadow.
// The upper bed is subdivided finely enough to interpolate it per vertex.
void vertex() {
    site = strata*VERTEX;
    local_n = strata*NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX)*transpose(strata);
    u = normalize(m*vec3(1.0,0.0,0.41));
    v = normalize(m*vec3(-0.17,1.0,-0.83));
    bed_contact = 1.0;
    for (int i=0;i<8;i++) {
        vec4 c = solids[i];
        if (c.w<=0.0) break;
        vec4 cut = cuts[i];
        vec3 p = abs(unspin(spins[i],VERTEX-c.xyz+0.078*c.w*up));
        vec3 norm = p+cut.y*p.yzx;
        float d = max(max(norm.x,norm.y),norm.z)-c.w*cut.z;
        if (cut.x>0.92) d = max(d,max(max(p.x,p.y),p.z)-c.w);
        d = max(d,(dot(p,vec3(1.0))-cut.w*c.w)*0.58);
        bed_contact = min(bed_contact,smoothstep(-0.033,0.052+c.w*0.49,d));
    }
    for (int i=0;i<9;i++) {
        vec4 bud = pockets[i];
        if (bud.w<=0.0) break;
        bed_contact = min(bed_contact,smoothstep(0.76,2.1,length(VERTEX-bud.xyz)/bud.w));
    }
    if (solar.w>0.0) {
        vec2 delta = site.xz-solar.xz;
        float theta = mod(atan(delta.y,delta.x+0.00001)-fan.x,TAU);
        int spoke = int(floor(theta*fan.y/TAU));
        float gap = length(delta)-radii[clamp(spoke,0,39)];
        float shade = 0.36+0.64*smoothstep(-0.116,0.067,gap);
        bed_contact *= mix(1.0,shade,smoothstep(-0.164,-0.05,site.y));
    }
    if (barite.w>0.0) {
        bed_contact *= smoothstep(0.25,1.37,length(VERTEX-barite.xyz)/barite.w);
    }
}

float mean3(vec3 a) { return dot(a,vec3(0.27,0.52,0.21)); }

void fragment() {
    vec3 n = normalize(local_n);
    vec3 p = site * vec3(0.52,0.71,0.60) + phase;
    vec3 weights = n*n;
    weights *= weights;
    weights /= dot(weights,vec3(1.0));
    vec3 scan = weights.x*texture(boulder,p.zy).rgb + weights.y*texture(boulder,p.xz).rgb
        + weights.z*texture(boulder,p.xy).rgb;
    vec2 uv = vec2(p.x+0.41*p.z,p.y-0.83*p.z-0.17*p.x);
    vec3 fissure = texture(fracture_scan,uv*0.94).rgb;
    // Pinching, discontinuous carbonate threads follow the tilted bed.
    vec2 bedding = vec2(0.52*site.x-0.21*site.z,site.y+dot(site.xz,strike));
    vec3 grain = texture(boulder,bedding*vec2(0.97,1.73)+phase).rgb;
    vec3 dust = texture(relief_scan,uv*1.27).xyz*2.0-1.0;
    vec3 slope = u*dust.x+v*dust.y;
    NORMAL = normalize(NORMAL+(slope-dot(slope,NORMAL)*NORMAL)*0.74);
    float flake = mean3(scan);
    float split = mean3(fissure);
    float fresh = smoothstep(0.08,0.93,COLOR.r+0.75*(split-0.24));
    float layer = site.y+dot(site.xz,strike)+0.087*(split-0.25)+0.204*(flake-0.13);
    float kink = sin(3.57*site.x-2.67*site.z+phase)+0.37*sin(7.43*site.z+0.43*phase);
    layer += 0.048*kink+0.009*dust.x;
    float band = sin(layer*32.1+phase)+0.36*sin(layer*97.6+0.25*phase)+0.27*sin(layer*11.3);
    float shell = 0.55*layer+0.174*site.z-0.138*site.x+0.1*split+0.03*phase;
    float vein = 1.0-smoothstep(0.001,0.038,abs(shell+0.18));
    float slip = 1.0-smoothstep(0.0,0.016,abs(sin((layer-0.28)*8.15+phase))*0.136);
    float clay = smoothstep(0.102,0.254,scan.r-scan.b+0.064*(dust.y+split));
    vec3 earthy = mix(base,vec3(0.106,0.063,0.032),clay*0.48);
    vec3 colour = mix(earthy,base*1.09+0.012,fresh);
    float rock = mean3(grain);
    float lens = layer+0.21+0.17*cos(phase)+0.13*(rock-0.18);
    float lamina = 1.0-smoothstep(0.006,0.053,abs(lens));
    float crack = 1.0-smoothstep(0.003,0.015,abs(lens-0.033));
    float fleck = smoothstep(0.063,0.196,rock+0.074*dust.x);
    float rust = smoothstep(0.122,0.236,grain.r-grain.b+0.16*(1.0-bed_contact)+0.023*dust.y);
    float border = smoothstep(0.066,0.27,abs(lens));
    colour = mix(colour,vec3(0.212,0.085,0.029),rust*(0.71-0.29*border));
    colour = mix(colour,vec3(0.337,0.309,0.261),clamp((0.42*vein+0.58*lamina)*(0.41+fleck),0.0,0.76));
    colour *= 1.0-0.65*crack;
    float edge = smoothstep(0.13,0.39,rock+0.07*dust.x);
    colour *= 0.68+0.63*edge+0.26*fleck;
    colour *= clamp(0.15+4.18*flake,0.19,1.59)*clamp(0.38+2.06*split,0.21,1.49);
    colour *= clamp(0.95+0.172*band-0.51*slip+0.53*dust.y-0.41*dust.x,0.23,1.48);
    colour *= (0.27+0.85*COLOR.g+0.055*COLOR.b);
    float shade = smoothstep(-0.41,0.053,site.y);
    colour *= mix(vec3(0.85,0.89,0.85),vec3(0.42,0.53,0.48),shade);
    // Fissure texture modulates the roughness as well as value.
    float incision = 1.0-smoothstep(0.086,0.238,split+0.046*dust.y);
    colour *= 1.0-0.74*incision;
    float ambient = 0.029+0.971*bed_contact*bed_contact;
    if (limonite) {
        stain_rock(abs(site.y),bed_contact,slip,crack,grain,dust.y*0.35,incision,lamina,rust,colour,ambient);
    }
    ALBEDO = colour*ambient;
    SPECULAR = 0.053+0.059*fresh;
    ROUGHNESS = 0.90-0.18*fresh+0.05*incision;
}
