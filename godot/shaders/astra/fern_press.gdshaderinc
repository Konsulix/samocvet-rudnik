// Mineral replacement follows the relief and gaps of the source scan.
#include "res://shaders/astra/common/rainbow.gdshaderinc"

uniform sampler2D film : filter_linear_mipmap, repeat_enable;
uniform vec2 shift;
uniform float angle;
uniform vec3 deep : source_color;
uniform vec3 field : source_color;
uniform vec3 light : source_color;
uniform vec3 oxide : source_color;
uniform vec3 vein : source_color;
uniform float metal;
uniform float loss;
uniform bool ammolite;

vec2 seed_cell(vec2 cell) {
    vec3 n = fract(vec3(cell.xyx)*vec3(0.1031,0.1030,0.0973));
    n += dot(n,n.yzx + 33.33);
    return fract((n.xx+n.yz)*n.zy);
}

// Bounded to pixels on the richest iridescent impressions. Two nearest
// growth centres identify separate plates and their dark contact.
vec3 mosaic(vec2 p) {
    vec2 k = floor(p);
    vec2 f = fract(p);
    float near = 8.0;
    float second = 8.0;
    vec2 id = vec2(0);
    for (int j=-1;j<=1;j++) {
        for (int i=-1;i<=1;i++) {
            vec2 tile = vec2(float(i),float(j));
            vec2 jitter = seed_cell(k+tile);
            vec2 delta = tile + 0.14 + 0.72*jitter-f;
            float d = dot(delta,delta);
            if (d<near) {
                second = near;
                near = d;
                id = jitter;
            } else { second = min(second,d); }
        }
    }
    return vec3(id,smoothstep(0.020,0.122,sqrt(second)-sqrt(near)));
}

vec3 replace_film(vec2 p, vec3 grain, float detail, float ridge, float cosine,
                  out float shine, out float rough) {
    float tone = clamp(0.46 + detail*0.62 + ridge*0.21 + (grain.b-0.5)*1.15,0.0,1.0);
    float rust = smoothstep(0.62,0.89,grain.b+0.12*detail+0.17*(grain.y-0.5));
    vec3 shell = mix(deep,field,smoothstep(0.02,0.65,tone));
    shell = mix(shell,light,0.84*smoothstep(0.54,1.03,tone));
    shell = mix(shell,oxide,rust*0.80);
    if (metal<0.30) {
        // Coal and a little limonite on the cracks, never a gilded outline.
        shell = mix(deep,field,0.20+0.62*tone);
        shell = mix(shell,oxide,rust*0.34);
        shell += vein*0.11*ridge*rust;
    } else {
        shell = mix(shell,vein,0.29*ridge*(1.0-rust));
    }
    shine = clamp(metal-0.41*rust+0.10*ridge,0.04,0.92);
    rough = clamp(0.52-0.23*metal+0.19*rust-0.17*detail-0.07*ridge,0.23,0.82);
    if (irid_area>0.0) {
        vec3 plate = vec3(0.5,0.5,1.0);
        if (ammolite) {
            plate = mosaic(p*vec2(10.3,12.4)+0.38*grain.rg+vec2(detail*0.22));
        }
        vec3 fire = rainbow(vec2(0,1),p*2.7,cosine,grain,shift.x+plate.x*0.97,1.0);
        if (ammolite) {
            vec3 coal = vec3(0.059,0.021,0.018);
            vec3 ember = mix(vec3(0.42,0.049,0.013),vec3(0.82,0.32,0.038),plate.y);
            vec3 tile = mix(ember,vec3(0.018,0.23,0.19),smoothstep(0.54,0.88,plate.x));
            float flash = smoothstep(0.25,0.91,plate.y*0.76+grain.r*0.52+detail*0.39);
            shell = mix(coal,0.71*tile+fire*vec3(0.93,0.54,0.37),plate.z);
            shell *= 0.62+0.63*flash;
            shine = 0.37 + 0.31*plate.z;
            rough = 0.23 + 0.22*plate.y;
        } else {
            // Oxidised peacock ore, still legible as a metallic leaf.
            shell = shell*0.74 + fire*vec3(0.47,0.54,0.48) + vein*0.08*rust;
        }
    }
    return shell*max(0.24,0.89+0.56*detail+0.12*(grain.y-0.5));
}
