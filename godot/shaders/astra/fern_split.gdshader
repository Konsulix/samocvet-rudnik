shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/astra/fern_parting.gdshaderinc"

// Both the centimetre-scale spalls and the fine parting carry bedding.
// The fossil lies on the single split surface selected by COLOR.g.
uniform sampler2D silt : filter_linear_mipmap, repeat_enable;
uniform sampler2D grit : filter_linear_mipmap, repeat_enable;
uniform sampler2D negative : filter_linear_mipmap, repeat_disable;
uniform vec4 frame;
uniform vec2 shift;
uniform vec3 shale : source_color;
uniform int host;
uniform vec3 rind : source_color;
uniform vec3 seam : source_color;
uniform float angle;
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
    vec2 across = rot*vec2(local.y,depth)*0.43 + shift;
    vec2 down = rot*vec2(local.x,depth)*0.43 + shift;
    vec3 scan = texture(grit, q*0.874).rgb * weights.z
        + texture(grit, across*1.21).rgb * weights.x
        + texture(grit, down*1.21).rgb * weights.y;
    vec4 grains = texture(silt,across)*weights.x + texture(silt,down)*weights.y;
    plate = plate * weights.z + grains;
    float value = (dot(scan,vec3(0.40,0.44,0.16)) - 0.43)*4.81;
    float oxide = plate.b + 0.31*(dust.b-0.5) + 0.14*value;
    float flake = plate.a - 0.5 + (dust.a-0.5)*0.43;
    float wall = clamp(1.0-abs(dot(n,bz)), 0.0, 1.0);
    float zone = UV.x * (0.44 + 0.56*COLOR.r) + (oxide-0.43)*0.46;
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
    float patina = smoothstep(0.80, 1.16, oxide + 0.10*COLOR.r);
    vec3 stone = mix(shale, rind, weather);
    stone = mix(stone, seam, 0.19*patina + 0.066*layer + 0.48*fault.z);
    stone *= max(0.21, 0.95 + value*(0.88+0.18*sides) + flake*(0.63+0.35*sides) + layer*0.12);
    stone *= (1.0-0.46*cleavage)*UV.y*UV2.y*(1.0-0.24*sides);
    stone *= 1.0 - 0.61*fault.x - 0.16*fault.y;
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
        stone = mix(stone,rind*(0.68+0.91*oxide+0.56*flake),rust*0.68);
        stone *= 1.0 - 0.72*core - 0.13*rust;
        float tail = (1.0-smoothstep(0.02,0.071,d))*(1.0-smoothstep(1.15,3.8,abs(x)))*front;
        stone = mix(stone,seam,tail*0.51);
        stone *= 1.0-0.56*tail;
    }
    vec2 uv = (local.xy - frame.xy)*frame.zw;
    vec2 offset = vec2(-0.005,0.008)*frame.zw;
    float cast = textureLod(negative,uv+offset,1.35).r;
    float contact = textureLod(negative,uv,1.5).r;
    vec2 stain = textureLod(negative,uv+2.6*offset,3.8).rg;
    float trace = smoothstep(0.05,0.43,stain.r)*front*smoothstep(0.47,1.09,oxide+0.24*flake);
    stone = mix(stone,rind*max(0.33,0.74+flake*0.56+value),trace*0.40);
    float ao = max(0.10, 1.0 - (0.49*cast + 0.34*contact + 0.23*stain.r + 0.65*stain.g)*front);
    vec2 slope = (plate.rg-0.5) + (dust.gr-0.5)*0.54;
    slope = slope*rot;
    vec3 bump = bx*slope.x + by*slope.y + bz*(0.56*slope.x-0.97*slope.y);
    bump *= 0.36 + sides*0.38 + weather*0.12;
    NORMAL = normalize(n - bump + n*dot(n,bump));
    ALBEDO = stone * ao;
    ROUGHNESS = clamp(0.82 + 0.12*weather - flake*0.18, 0.67, 0.98);
    METALLIC = 0.0;
    SPECULAR = 0.19 * ao;
    AO = UV.y * ao;
}
