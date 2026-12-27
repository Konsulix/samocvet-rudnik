shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/astra/fern_parting.gdshaderinc"

#include "res://shaders/astra/fern_press.gdshaderinc"
#include "res://shaders/astra/common/dendrite.gdshaderinc"

// Both the centimetre-scale spalls and the fine parting carry bedding.
// The fossil lies on the single split surface selected by COLOR.g.
uniform sampler2D silt : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D print_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D print_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D insect : filter_linear_mipmap, repeat_disable;
uniform vec3 print_a_u;
uniform vec3 print_a_v;
uniform vec3 print_b_u;
uniform vec3 print_b_v;
uniform vec3 insect_u;
uniform vec3 insect_v;
uniform bool litter;
uniform bool stem;
uniform bool shoot;
uniform bool fan;
uniform bool folded;
uniform bool has_insect;
uniform bool counterpart;
uniform bool reprise;
uniform vec3 shade_u;
uniform vec3 shade_v;
uniform float damage;
uniform vec4 ink;
uniform vec3 shale : source_color;
uniform int host;
uniform vec3 rind : source_color;
uniform vec3 seam : source_color;
uniform float wear;
uniform vec4 pocket;

varying vec3 local;
varying vec3 bx;
varying vec3 by;
varying vec3 bz;

void vertex() {
    local = VERTEX;
    bx = normalize(MODELVIEW_MATRIX[0].xyz);
    by = normalize(MODELVIEW_MATRIX[1].xyz);
    bz = normalize(MODELVIEW_MATRIX[2].xyz);
}

vec2 sheet_uv(vec2 p, vec3 u, vec3 v) {
    return vec2(dot(vec3(p,1.0),u),dot(vec3(p,1.0),v));
}

vec3 print_at(sampler2D map, vec2 uv, float lod) {
    if (max(abs(uv.x-0.5),abs(uv.y-0.5))>=0.5) return vec3(0.0,0.5,0.5);
    return textureLod(map,uv,lod).rgb;
}

// Manganese grew in solution along this exposed joint. The common
// seam profile is evaluated perpendicular to the break, in its own plane.
vec3 manganese(vec2 p, vec3 stone, float pixel, float grain, float flake) {
    if (ink.z==0.0 && ink.w==0.0) return stone;
    float r2 = dot(ink.zw,ink.zw);
    vec2 d = p-ink.xy;
    vec2 xy = vec2(dot(d,vec2(ink.w,-ink.z)),dot(d,ink.zw))/r2;
    float radius = length(xy);
    if (radius>1.61) return stone;
    xy.x -= 0.13*xy.y*dendrite_form.w;
    xy.y += 0.76;
    vec3 mn = dendrite_seam(vec3(xy,0.071),vec3(0,0,-1),0.17,vec3(1,0,0),vec3(0,1,0),
                            dendrite_form.xy,dendrite_tile.y,pixel*inversesqrt(r2));
    float halo = radius + flake*1.04 + (grain-0.5)*1.48 + 0.24*xy.x;
    float fringe = 1.0-smoothstep(0.16,1.41,halo);
    fringe *= 1.0-smoothstep(1.09,1.61,radius);
    vec3 clay = mix(stone,vec3(0.37,0.28,0.155)*(0.70+0.67*grain),host==1?0.08:0.49);
    vec3 bed = mix(stone,clay,fringe);
    float solid = smoothstep(0.028,0.56,mn.x+0.14*mn.y);
    return mix(bed,dendrite_tint.rgb*(0.25+0.49*grain),solid*(0.94+0.06*fringe));
}

void fragment() {
    vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
    n *= dot(n, VIEW) > 0.0 ? 1.0 : -1.0;
    float front = smoothstep(0.30, 0.98, COLOR.g);
    float sides = 1.0 - front;
    float depth = UV2.x;
    vec2 p = local.xy;
    mat2 rot = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
    vec2 q = rot*p*0.387 + shift;
    vec4 plate = texture(silt, q);
    vec3 fault = parting(q, plate);
    vec4 dust = texture(silt, q.yx*2.83 + vec2(0.0, depth*1.2));
    // Project the fresh split and the two perpendicular break directions
    // separately so a flake retains its grain on a steep turn.
    vec3 weights = abs(vec3(dot(n,bx),dot(n,by),dot(n,bz)));
    weights *= weights;
    weights *= weights;
    weights /= max(0.001,dot(weights,vec3(1.0)));
    float strata_z = mix(depth,local.z,folded ? 1.0 : front);
    vec2 across = rot*vec2(local.y,strata_z)*0.43 + shift;
    vec2 down = rot*vec2(local.x,strata_z)*0.43 + shift;
    vec3 scan = texture(grit, q*0.874).rgb * weights.z
        + texture(grit, across*1.21).rgb * weights.x
        + texture(grit, down*1.21).rgb * weights.y;
    vec4 grains = texture(silt,across)*weights.x + texture(silt,down)*weights.y;
    plate = plate * weights.z + grains;
    float fresh = COLOR.b;
    float value = (dot(scan,vec3(0.40,0.44,0.16)) - 0.43)*4.81;
    float matrix_oxide = plate.b + 0.31*(dust.b-0.5) + 0.14*value;
    float flake = plate.a - 0.5 + (dust.a-0.5)*0.43;
    float wall = clamp(1.0-abs(dot(n,bz)), 0.0, 1.0);
    float zone = UV.x * (0.44 + 0.56*COLOR.r) + (matrix_oxide-0.43)*0.46;
    float weather = smoothstep(0.42,0.80,zone+fault.y*0.24)*wear;
    float strike = depth*(host == 0 ? 44.0 : 24.0) + 0.40*plate.b + 0.28*dust.b + 0.19*flake;
    float line = 1.0 - smoothstep(0.027,0.16,abs(fract(strike)-0.5));
    float layer = (0.5 + 0.5*sin(strike*1.81))*sides;
    float cleavage = line * (0.13 + 0.87*wall) * sides;
    if (host == 1) {
        weather = max(weather,sides*smoothstep(0.36,0.97,zone+0.38)*0.49);
        cleavage *= 0.37;
    }
    if (host == 2) {
        weather = clamp(weather + 0.36*sides*smoothstep(0.30,0.75,plate.b),0.0,1.0);
    }
    float patina = smoothstep(0.80, 1.16, matrix_oxide + 0.10*COLOR.r);
    vec3 stone = mix(shale, rind, weather);
    stone = mix(stone, seam, 0.19*patina + 0.066*layer + 0.48*fault.z);
    stone *= max(0.21, 0.95 + value*(0.88+0.18*sides) + flake*(0.63+0.35*sides) + layer*0.12);
    stone *= (1.0-0.46*cleavage)*UV.y*UV2.y*(1.0-0.24*sides);
    stone *= 1.0 - 0.61*fault.x - 0.16*fault.y;
    stone = mix(stone,shale*(0.74+value+0.52*flake),0.57*fresh);
    float r2 = dot(pocket.zw,pocket.zw);
    if (r2 > 0.001) {
        // A little pyrite train is rooted in an iron-stained joint.
        vec2 delta = local.xy-pocket.xy;
        float x = dot(delta,vec2(pocket.w,-pocket.z))/r2;
        float y = dot(delta,pocket.zw)/r2;
        float d = abs(y-0.31*abs(x)*min(1.0,abs(x))+0.29*flake+0.125*value);
        float wash = (1.0-smoothstep(0.9,1.52,abs(x)))*front;
        float rust = (1.0-smoothstep(0.29,0.84,d))*wash;
        float core = (1.0-smoothstep(0.038,0.28,d))*wash;
        stone = mix(stone,rind*(0.68+0.91*matrix_oxide+0.56*flake),rust*0.68);
        stone *= 1.0 - 0.72*core - 0.13*rust;
        float tail = (1.0-smoothstep(0.02,0.071,d))*(1.0-smoothstep(1.15,3.8,abs(x)))*front;
        stone = mix(stone,seam,tail*0.51);
        stone *= 1.0-0.56*tail;
    }
    vec2 dx = dFdx(p);
    vec2 dy = dFdy(p);
    float pixel = max(length(dx),length(dy));
    float gloss = 0.0;
    float rough = clamp(0.82 + 0.12*weather - flake*0.18, 0.67, 0.98);
    float specular = 0.19;
    float hollow = 0.0;
    float ao = 1.0;
    // The back and the side beds do no fossil, metal or dendrite sampling.
    if (front>0.03) {
        stone = manganese(p,stone,pixel,plate.b,flake);
        float lod = max(0.0,log2(max(1.0,pixel*447.0)));
        vec2 warp = 0.0045*(plate.xy-0.5)+0.009*(plate.ba-0.5);
        vec2 uv = sheet_uv(p+warp,print_a_u,print_a_v);
        vec3 fossil = print_at(print_a,uv,lod);
        if (litter) {
            vec3 other = print_at(print_b,sheet_uv(p+warp,print_b_u,print_b_v),lod+0.30);
            other.r *= 0.89;
            if (other.r>fossil.r) fossil = other;
        }
        float fly = 0.0;
        if (has_insect) {
            vec3 wing = print_at(insect,sheet_uv(p+0.33*warp,insect_u,insect_v),lod+1.23);
            if (wing.r>0.05) {
                fly = wing.r;
                fossil = mix(fossil,wing,smoothstep(0.03,0.52,fly));
            }
        }
        if (reprise) {
            vec2 sh = sheet_uv(p,shade_u,shade_v);
            ao -= print_at(print_a,sh,2.4+clamp(sh.x,0.0,1.0)*2.5).r*0.47;
        }
        if (fossil.r>0.012) {
            vec4 fleck = textureLod(film,p*0.49+shift,lod);
            // Through-going faults, thin remnants in the chipped rind,
            // islands of silt within broad leaves, brittle mineral edges.
            float patch = 0.51*plate.b + 0.31*dust.b + 0.22*fleck.a + 0.18*flake;
            float scab = smoothstep(0.66,0.87,patch+0.12*weather+0.17*fault.y+0.095*loss);
            float torn = smoothstep(0.56,0.89,plate.a*0.68+0.39*fleck.b+0.19*value);
            float lost = clamp((scab+0.34*torn)*loss+0.91*fresh+0.76*fault.x+0.28*weather,0.0,1.0);
            // Silt survives in some of the broader, formerly living
            // blades. Its broken contact has the same grain as the bed.
            float shale_chip = smoothstep(0.76,0.94,torn*0.38+patch*0.70+plate.a*0.29);
            lost = clamp(lost+0.70*shale_chip*(0.62+0.4*loss),0.0,1.0);
            float cover = smoothstep(0.041,0.81,fossil.r)*front*(1.0-lost);
            if (fan) cover = max(cover,smoothstep(0.045,0.69,fossil.r)*front*(1.0-0.73*lost));
            if (shoot) cover *= 1.0-0.16*scab;
            float relief = fossil.g-0.5;
            float detail = (fossil.b-0.5)*0.84 + 0.39*flake + 0.24*(dust.a-0.5);
            float ridge = clamp(abs(relief)*1.54+max(0.0,detail)*0.56,0.0,1.0);
            float shine;
            float silk;
            vec3 ore = replace_film(p,fleck.rgb,detail,ridge,abs(dot(n,VIEW)),shine,silk);
            if (stem) {
                // Dark carbon collects below successive stem nodes and
                // leaf cushions. Their exact spacing is in the fossil.
                float rib = smoothstep(-0.25,0.33,fossil.b-0.5-0.19*relief);
                vec3 replacement = mix(deep,field,0.51+0.34*detail);
                float pewter = metal<0.30?0.28:0.58;
                replacement = mix(replacement,vein,pewter*pow(rib,2.1));
                ore = mix(ore,replacement,0.53)*mix(0.45,1.20,rib);
                if (irid_area>0.0) ore = mix(ore,ore*vec3(1.25,1.15,1.0),0.34);
                cover *= 0.91+0.09*ridge;
            }
            if (counterpart || reprise) {
                vec3 mould = host==1 ? vec3(0.13,0.072,0.043) : vec3(0.26,0.19,0.12);
                ore = mix(mould*max(0.24,0.92+detail-0.78*relief),ore,0.19+0.16*plate.b);
                silk += 0.21;
                shine *= 0.18;
            }
            if (fly>0.03) {
                vec3 insect_ore = host==1 ? vec3(0.088,0.039,0.015) : vec3(0.91,0.62,0.24);
                float cell = clamp(0.55+3.2*detail+1.12*relief,0.10,1.02);
                if (host==1) cell = max(0.14,cell*1.3);
                ore = mix(ore,insect_ore*cell,0.89);
                shine = 0.34;
                cover = max(cover,fly*(1.0-0.66*lost));
                cover *= mix(0.86,1.0,cell)*(1.0-0.64*scab);
            }
            float sign_z = counterpart?1.0:-1.0;
            hollow = sign_z*(0.0058*fossil.r+0.0065*relief+0.0016*detail)*front*(1.0-0.62*lost);
            float weathered = smoothstep(0.0,0.31,fossil.r)*front;
            stone = mix(stone,stone*0.60+rind*0.19,weathered*(0.74-0.46*cover));
            stone = mix(stone,ore*(1.0-0.58*fault.x-0.21*fault.y),cover);
            gloss = shine*cover;
            rough = mix(rough,silk,cover);
            specular = mix(specular,0.45,cover);
            ao *= 1.0-front*fossil.r*(0.18-0.11*cover);
        }
    }
    // Surface gradient of the incised height, in split-plane units.
    float jac = dx.x*dy.y-dx.y*dy.x;
    vec2 dh = vec2(dFdx(hollow),dFdy(hollow));
    vec2 slope = ((plate.rg-0.5) + (dust.gr-0.5)*0.54)*rot;
    vec3 bump = bx*slope.x + by*slope.y + bz*(0.56*slope.x-0.97*slope.y);
    bump *= 0.36 + sides*0.38 + weather*0.12;
    if (abs(jac)>0.000000001) {
        vec2 cut = clamp(vec2(dh.x*dy.y-dh.y*dx.y,dx.x*dh.y-dy.x*dh.x)/jac,vec2(-0.54),vec2(0.54));
        bump += (bx*cut.x+by*cut.y)*0.74*front;
    }
    NORMAL = normalize(n-bump+n*dot(n,bump));
    ALBEDO = max(vec3(0.001),stone*ao);
    ROUGHNESS = rough;
    METALLIC = gloss;
    SPECULAR = specular*ao;
    AO = UV.y*ao;
}
