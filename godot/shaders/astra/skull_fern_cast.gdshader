shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/astra/skull_fern_parting.gdshaderinc"

// The two faces of a pinnule meet at a raised costa. The secondary veins
// fork on their way out to each lobe. Their relief fades with screen size.
uniform sampler2D film : filter_linear_mipmap, repeat_enable;
uniform sampler2D silt : filter_linear_mipmap, repeat_enable;
uniform vec2 shift;
uniform float angle;
uniform vec3 deep : source_color;
uniform vec3 field : source_color;
uniform vec3 light : source_color;
uniform vec3 oxide : source_color;
uniform vec3 vein : source_color;
uniform float metal;
uniform float loss;
uniform bool iridescent;
uniform bool winged;
uniform vec4 ocelli[4];
uniform bool mould;
uniform bool rising;
uniform vec2 bed_slope;
uniform vec3 ground : source_color;
uniform sampler2D negative : filter_linear_mipmap, repeat_disable;
uniform vec4 frame;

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

float thread(float a, float radius) {
    float w = min(0.5, max(0.008, fwidth(a)*0.46));
    float d = abs(fract(a+0.5)-0.5);
    return (1.0-smoothstep(radius-w, radius+w, d)) * min(1.0, radius/w);
}

void fragment() {
    vec3 n = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    n *= dot(n,VIEW) > 0.0 ? 1.0 : -1.0;
    vec2 p = local.xy*0.49 + shift;
    vec4 leaf = texture(film, p);
    vec4 dust = texture(film, p.yx*3.47);
    mat2 rot = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
    vec2 plane = rot*local.xy*0.387 + shift;
    vec4 part = texture(silt, plane);
    vec3 fault = parting(plane,part);
    float v = abs(UV.x);
    float t = UV.y;
    float stem = step(0.5,UV2.x) * (1.0-step(1.5,UV2.x));
    float edge = smoothstep(0.74, 1.025, v);
    float rib = 1.0 - smoothstep(0.034, 0.155, v);
    float along = t * UV2.y;
    // Phase is shared with the margin cuts of this particular pinnule.
    float lateral = along + COLOR.a-0.5 - v*(0.85-0.35*v) + 0.191*step(0.0,UV.x);
    float split = smoothstep(0.29,0.92,v);
    float fork = thread(lateral+split*0.33,0.052);
    float branch = thread(lateral,0.069);
    float twig = max(branch,fork*split*0.85)*smoothstep(0.08,0.32,v);
    float groove = thread(lateral+0.132,0.068)*smoothstep(0.1,0.34,v);
    float fibre = thread(UV.x*2.71 + t*0.49 + 0.17*part.b,0.11);
    float relief = mix(0.38*twig + 0.35*rib, 0.15*fibre + 0.065*rib, stem);
    if (UV2.x > 1.5) {
        float spoke = (0.5+0.5*UV.x)*UV2.y - 0.5;
        float first = smoothstep(0.05,0.68,t)*0.245;
        float second = smoothstep(0.39,0.94,t)*0.152;
        float a = abs(fract(spoke+0.5)-0.5) - first;
        float b = abs(a) - second;
        float primary = thread(a,0.049);
        float small = thread(b,0.032);
        relief = mix(0.49*primary,0.39*small,smoothstep(0.37,0.79,t));
        groove = thread(b+0.057,0.05) + 0.37*thread(spoke+0.5,0.060);
        edge = max(edge,smoothstep(0.91,1.0,t));
    }
    float grain = leaf.a-0.5 + (dust.a-0.5)*0.58;
    float zone = 0.29*COLOR.r+0.22*COLOR.g + 0.34*leaf.b + 0.27*part.b;
    float wear = 0.65*leaf.b + 0.22*dust.b + 0.28*part.b + 0.16*COLOR.b - 0.21*grain;
    float tarnish = smoothstep(0.66,1.04,wear) * loss;
    float chips = smoothstep(0.99,1.21,wear+0.16*edge+0.21*fault.y);
    float slope = dot(n, normalize(bx*0.73 + by*0.68));
    float glint = 0.51 + 0.43*slope + grain*0.31;
    vec3 shell = mix(deep, field, smoothstep(0.08,0.65,zone + slope*0.34 + 0.08*stem));
    shell = mix(shell, light, smoothstep(0.49,0.97,zone+glint*0.26+grain*0.33));
    if (iridescent) {
        // Interference of the reflected rays in a thin tarnish layer.
        float c = clamp(dot(n,VIEW),0.0,1.0);
        float path = (468.0 + 269.0*leaf.b + 88.0*COLOR.g)*sqrt(1.0-0.39*(1.0-c*c));
        vec3 bands = 0.5+0.5*cos(6.283185*path/vec3(650.0,532.0,454.0));
        shell *= 0.48 + 1.16*bands;
    }
    shell = mix(shell, oxide, clamp(tarnish*0.84 + chips, 0.0, 1.0));
    if (winged) {
        // The wing markings are growth zones in the pinnae. The actual
        // open channels between the leaflets remain bare shale.
        float eye = 10.0;
        for (int i = 0; i < 4; i++) {
            eye = min(eye,length((local.xy-ocelli[i].xy)/ocelli[i].zw));
        }
        eye += 0.095*(part.b-0.5) + 0.061*grain;
        float mark = 1.0-smoothstep(0.91,1.10,eye);
        float lip = 1.0-smoothstep(0.07,0.22,abs(eye-1.10));
        vec3 spore = mix(vec3(0.035,0.024,0.031),deep,0.23);
        if (metal < 0.3) { spore = vec3(0.68,0.34,0.105); }
        shell = mix(shell,spore,0.93*mark);
        shell = mix(shell,vein,0.72*lip);
        shell = mix(shell,light,1.0-smoothstep(0.19,0.41,eye));
    }
    shell = mix(shell, vein, relief*(1.0 - 0.61*chips));
    if (rising && metal < 0.3) {
        // Goethite replaces the exposed edges of a carbon counter-cast.
        float rise = smoothstep(0.08,0.41,local.z-dot(local.xy,bed_slope));
        float ore = clamp(0.38 + 0.5*leaf.b + 0.61*edge + 0.26*stem,0.0,1.0);
        shell = mix(shell,vec3(0.28,0.089,0.032)+vein*0.39,ore*rise*0.74);
    }
    float bed_fibre = thread(UV.x*3.1 + 0.38*t + 0.085*leaf.b,0.102);
    shell *= (1.0 - 0.51*groove*(1.0-stem) - stem*0.35*bed_fibre) * (1.0 - (0.41+0.12*stem)*edge);
    shell *= max(0.16, 0.88 + 0.72*grain + 0.25*(part.a-0.5) + 0.11*stem);
    // Flecks of the original silt cling to the thinnest areas, with
    // increasing coverage along oxidised rims and across the healed joint.
    float remnant = smoothstep(0.97,1.27,wear+0.24*edge+0.17*fault.y) * min(loss,1.0);
    if (rising) { remnant *= 0.26; }
    shell = mix(shell,ground*max(0.28,part.a+0.37),remnant*0.86);
    vec2 slopes = (leaf.rg-0.5) + 0.49*(dust.rg-0.5);
    vec3 bump = (bx*slopes.x + by*slopes.y) * (0.54 + 0.26*tarnish);
    if (UV2.x < -0.5) {
        // Two files of sori on the fertile frond, at the ends of the
        // veinlets. Each has a recessed rim and a mineral-filled centre.
        float u = (v - 0.565 - 0.057*(part.b-0.5))*4.84;
        float w = (fract(lateral+0.53)-0.5)*5.76;
        float d = length(vec2(u,w));
        float pixel = min(1.0,0.42*fwidth(d));
        float fertile = smoothstep(0.10,0.22,t) * (1.0-smoothstep(0.75,0.88,t));
        float mark = (1.0-smoothstep(0.83-pixel,1.08+pixel,d))*fertile;
        vec3 rim = metal < 0.30 ? vec3(0.30,0.125,0.039) : vec3(0.104,0.036,0.013);
        shell = mix(shell,rim,mark*(0.66+0.29*leaf.b));
        shell = mix(shell,vein,mark*0.53*(1.0-smoothstep(0.12,0.48,d)));
        bump.xy -= 0.17 * mark * vec2(dFdx(d),-dFdy(d));
    }
    NORMAL = normalize(n - bump + n*dot(bump,n));
    ALBEDO = shell*(1.0 - 0.66*fault.x - 0.13*fault.y);
    METALLIC = clamp(metal - 0.29*tarnish + 0.14*relief - 0.45*remnant, 0.0, 0.95);
    ROUGHNESS = clamp(0.485 - metal*0.148 + 0.23*tarnish - 0.23*grain + 0.21*remnant - 0.14*relief, 0.19, 0.87);
    SPECULAR = 0.43;
    AO = 1.0 - 0.42*edge;
    if (mould) {
        vec2 uv = (local.xy - frame.xy)*frame.zw;
        float shade = textureLod(negative,uv,3.8).g;
        vec3 print_color = mix(ground*0.56, vec3(0.18,0.182,0.157),0.47+grain*0.78);
        if (metal < 0.3) { print_color = vec3(0.135,0.064,0.039)*(0.71+grain*0.79); }
        ALBEDO = mix(print_color,shell,0.135+0.106*part.b)*(1.0-0.72*shade);
        ALBEDO *= max(0.17,1.0-0.52*fault.x-0.78*relief-0.22*rib+0.26*edge);
        METALLIC = 0.10;
        ROUGHNESS = 0.71;
        SPECULAR = 0.24;
    }
}
