// Fluted native gold in the channel of the old wood.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://shaders/astra/quartz_optics.gdshaderinc"
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform float purity;

void vertex() {
    site = VERTEX;
}

void fragment() {
    vec3 dp = dFdx(VERTEX);
    vec3 dq = dFdy(VERTEX);
    vec3 face = normalize(cross(dp,dq));
    face *= sign(dot(face,VIEW));
    vec4 flaw = texture(mineral,site.xy*1.72+vec2(site.z*0.56,COLOR.r));
    vec3 q = flaw.gar-vec3(0.55,0.46,0.45);
    vec3 n = normalize(mix(NORMAL,face,0.56)+q*0.14);
    vec3 direction = reflect(-VIEW,n);
    float rim = pow(1.0-max(0.0,dot(VIEW,n)),4.0);
    float vein = smoothstep(0.12,0.81,COLOR.b+0.29*q.x);
    float dark = 1.0-smoothstep(0.11,0.39,flaw.a+0.09*COLOR.b);
    vec3 alloy = mix(vec3(0.79,0.232,0.026),vec3(1.0,0.661,0.116),0.54*purity+0.38*COLOR.r+0.11*vein);
    vec3 metal = mix(alloy,vec3(0.188,0.057,0.011),dark*0.79);
    float ao = COLOR.g*(0.47+0.53*vein);
    // The branch mirrors the same moving light banks as the crystal
    // faces. The black gaps between strips separate glints on fine twigs.
    vec3 bank = mix(bank_light(direction),studio(direction),0.46);
    float stripe = 1.0-smoothstep(0.018,0.147,abs(direction.y-0.56*direction.x-0.21));
    float low = 1.0-smoothstep(0.026,0.16,abs(direction.y+0.48));
    float cool = smoothstep(0.43,0.97,-direction.z);
    bank = 0.74*bank + vec3(2.4,2.1,1.77)*stripe + vec3(1.1,0.55,0.22)*low;
    bank += vec3(0.16,0.21,0.31)*cool;
    vec3 conductor = mix(metal,vec3(1.0,0.94,0.82),0.79*rim);
    NORMAL = n;
    ALBEDO = metal*ao*0.53;
    EMISSION = conductor*bank*ao*(0.51+0.25*vein)*(1.0-0.7*dark);
    ROUGHNESS = 0.086+0.116*COLOR.a+0.22*dark;
    METALLIC = 0.985;
    SPECULAR = 0.54;
}
