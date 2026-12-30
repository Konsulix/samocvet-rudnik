shader_type spatial;
render_mode unshaded, cull_back;

#define AR_MOLT
uniform mat3 to_pearl;
uniform float births[20];
varying flat float pearl_front;

float exposure(float birth, float advance) {
    return 0.055+0.945*smoothstep(advance-0.15,advance+0.235,birth);
}

#include "res://shaders/astra/aragonite_glass.gdshaderinc"
