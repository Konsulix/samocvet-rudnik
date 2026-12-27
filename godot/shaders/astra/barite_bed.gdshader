shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D scan : repeat_enable, filter_linear_mipmap;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap;
uniform sampler2D rock_map : repeat_disable, filter_linear_mipmap;
uniform vec3 fresh;
uniform vec3 crust;
uniform vec3 fault;
uniform vec2 rock_span;
uniform float host_shift;
uniform bool split;
uniform vec4 strata; // size of the fault, colour, second split, bed spacing
#include "res://shaders/astra/barite_contact.gdshaderinc"

varying vec3 site;
varying vec3 wall;
varying flat mat3 pose;

void vertex() {
    site = VERTEX;
    wall = NORMAL;
    mat3 m = mat3(MODELVIEW_MATRIX);
    pose = mat3(normalize(m[0]),normalize(m[1]),normalize(m[2]));
}

void fragment() {
    vec3 plane = normalize(COLOR.rgb*2.0-1.0);
    vec3 n = normalize(mix(plane,wall,0.33));
    vec3 axis = abs(plane);
    axis = axis*axis*axis*axis;
    axis /= max(0.001,axis.x+axis.y+axis.z);
    float seam = site.y-dot(fault.xy,site.xz)-fault.z;
    vec3 uvw = vec3(site.x,seam*1.14,site.z)*0.82+vec3(host_shift,host_shift*0.56,0.27*host_shift);
    vec3 field = texture(scan,uvw.zy).rgb*axis.x + texture(scan,uvw.xz).rgb*axis.y
               + texture(scan,uvw.xy).rgb*axis.z;
    vec3 local = texture(scan,uvw.xy*0.43+uvw.z*vec2(0.17,0.62)).rgb;
    float grain = dot(field,vec3(0.35,0.52,0.13));
    float speck = 0.21+0.79*smoothstep(0.22,0.69,grain);
    float exposure = COLOR.a+0.79*(local.r-0.44)+0.54*(field.r-0.51);
    float skin = smoothstep(0.17,0.81,exposure);
    vec3 pigment = mix(fresh,crust,skin);
    pigment *= 0.69+0.33*UV.x;
    pigment = mix(pigment,vec3(0.40,0.24,0.12),smoothstep(0.15,0.37,local.r-local.b)*0.52);
    // Broken seams end in the porous regions. The pale edge follows
    // exposed grain only on one side of the main split.
    vec3 chips = texture(scan,(uvw.xy+uvw.z*vec2(0.76,0.43))*3.24).rgb;
    float cut = seam + 0.127*(field.g-0.46) + 0.165*(local.g-0.42);
    if (split) cut += 0.37*(local.b-0.37)+0.12*(field.r-0.49);
    float trace = 0.25+0.75*smoothstep(0.27,0.59,local.r+0.36*field.r-0.18);
    float crack = 1.0-smoothstep(0.005,0.036,abs(cut));
    float rib = 1.0-smoothstep(0.001,0.015,abs(cut-0.041));
    float flake = 1.0-smoothstep(0.002,0.021,abs(cut+strata.w+0.064*(chips.g-0.48)));
    float open = min(1.0,trace*(strata.x*crack+strata.z*flake));
    pigment = mix(pigment,fresh*1.18,rib*trace*strata.y*(split ? 0.43 : 0.86));
    pigment *= (1.0-0.57*open)*(0.29+0.84*grain)*speck*1.52;
    pigment *= 0.66+0.75*chips.g;

    vec2 uv = 0.5+site.xz/rock_span;
    vec2 top = textureLod(rock_map,uv,0.0).rg;
    float lower = (top.x-0.50)*2.5-site.y;
    if (split) {
        float bottom = textureLod(rock_map,uv,0.0).a;
        lower = min(lower,site.y-(bottom-0.50)*2.5);
    }
    vec2 soft = textureLod(rock_map,uv,1.15).gb;
    vec2 fill = textureLod(rock_map,uv,2.78).gb;
    float shadow = top.g*0.37+soft.x*0.29+fill.x*0.34;
    float blocked = 0.63*soft.y+0.37*fill.y;
    shadow = (1.0-(1.0-shadow)*(1.0-1.09*blocked))*(1.0-smoothstep(0.02,0.41,lower));
    shadow = clamp(shadow,0.0,1.0);
    pigment *= split ? 0.93 : 0.77+0.25*smoothstep(-0.54,0.04,site.y);
    vec2 dx = texture(bump,uvw.zy).xy-0.5;
    vec2 dy = texture(bump,uvw.xz).xy-0.5;
    vec2 dz = texture(bump,uvw.xy).xy-0.5;
    vec3 tooth = vec3(0,dx.y,dx.x)*axis.x + vec3(dy.x,0,dy.y)*axis.y + vec3(dz,0)*axis.z;
    NORMAL = normalize(pose*(n+tooth*(1.56+0.71*skin)));
    ALBEDO = pigment*(1.0-0.86*shadow)*guest_shadow(site);
    ROUGHNESS = 0.86+0.12*skin;
    SPECULAR = 0.18*(1.0-0.82*shadow);
    AO = 1.0-0.51*shadow;
}
