shader_type spatial;
render_mode unshaded, cull_back;

#define AR_MOLT
uniform mat3 to_pearl;

float exposure(float birth, float moment, float seed_m) {
    float advance = 0.411-0.284*sin(moment*0.62+seed_m*6.283);
    return smoothstep(advance-0.15,advance+0.235,birth);
}

#include "res://shaders/astra/aragonite_glass.gdshaderinc"
