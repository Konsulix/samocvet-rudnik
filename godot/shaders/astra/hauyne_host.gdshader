shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "hauyne_basalt.gdshaderinc"

uniform sampler2D pores : repeat_enable, filter_linear_mipmap;
uniform vec4 ember = vec4(0.0);
uniform float phase_offset;
varying vec3 native;
varying vec3 rock_n;
varying flat mat3 normal_to_view;
varying float transmitted;

void vertex() {
    native = to_bed*VERTEX;
    rock_n = to_bed*NORMAL;
    normal_to_view = mat3(MODELVIEW_MATRIX)*transpose(to_bed);
    // The light that escapes through the lower faces falls mainly on
    // the broken lip of the vent. Evaluate a diffuse source per vertex.
    transmitted = 0.0;
    if (ember.w>0.0) {
        vec3 delta = (ember.xyz-VERTEX)/ember.w;
        float distance_in_grains = max(0.001,length(delta));
        float cos_in = dot(NORMAL,delta)/distance_in_grains;
        float phase = TIME*1.72+phase_offset;
        float flicker = 0.96+0.058*sin(0.81*phase+1.27)+0.037*sin(1.87*phase+3.56);
        float attenuation = 1.0-smoothstep(0.58,1.52,distance_in_grains);
        transmitted = attenuation*max(0.0,cos_in+0.07)*flicker;
    }
}

void fragment() {
    vec3 n = normalize(rock_n);
    vec3 weights = n*n;
    weights *= weights*weights;
    weights /= dot(weights,vec3(1));
    vec3 p = native*etch_offset.w+etch_offset.xyz;
    vec3 grit = scan3(basalt,p*0.70,weights);
    vec3 slab = scan3(scarp,p*0.42-0.15,weights);
    vec3 color = stone_color(grit,slab,COLOR.g,COLOR.b,UV.y);
    vec4 g = texture(pores,p.yz*0.51);
    vec4 h = texture(pores,p.zx*0.51);
    vec4 k = texture(pores,p.xy*0.51);
    vec3 slope = weights.x*vec3(0,g.xy-0.5)+weights.y*vec3(h.y-0.5,0,h.x-0.5)
               + weights.z*vec3(k.xy-0.5,0);
    vec2 vugs = (g.ba*weights.x+h.ba*weights.y+k.ba*weights.z)/vec2(0.89,0.79);
    float fresh = smoothstep(0.11,0.83,UV.x);
    float ash = mix(0.68,1.0,COLOR.g)*(1.0-0.31*fresh);
    float depth = mix(1.0,max(0.086,pow(vugs.y,1.76)),ash);
    float crack = 0.17+0.83*pow(vugs.x,1.75);
    float vein = abs(UV.y+0.094-0.059*slab.b+0.027*(grit.r-grit.g));
    float boundary = 1.0-smoothstep(0.003,0.029,vein);
    color *= (0.78+0.15*fresh+0.21*slab.r+0.11*COLOR.b);
    color = mix(color,color*vec3(1.18,0.86,0.51),boundary*0.8);
    color *= (1.0-0.51*(1.0-smoothstep(0.0,0.007,vein)))*depth*crack;
    if (UV.x>1.0) color *= 0.51+0.82*(UV.x-1.0);
    vec3 geom = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
    geom *= sign(dot(geom,NORMAL));
    vec3 shade_n = normalize(normal_to_view*(n+slope*(1.76+0.56*COLOR.g)));
    NORMAL = normalize(mix(shade_n,geom,0.39+0.18*fresh));
    float occlusion = COLOR.r*(0.58+0.42*COLOR.a)*(0.13+0.87*UV2.x)*(0.46+0.54*UV2.y);
    vec3 bounce = vec3(0.004,0.044,0.105)*(1.0-UV2.x);
    ALBEDO = (color+bounce)*occlusion;
    EMISSION = vec3(0.001,0.083,0.37)*transmitted*min(1.0,2.1*color.b+0.14)*COLOR.r;
    ROUGHNESS = 0.91;
    AO = 0.32+0.68*occlusion;
}
