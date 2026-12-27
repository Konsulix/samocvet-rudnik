shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

// The two heavy lips translate rigidly. Only the red iron between them
// stretches, with zero shear at each attachment and two beats per cycle.
uniform vec4 cleft;
uniform float beat;
varying float draw_ratio;

float open_fault(inout vec3 p, inout vec3 normal, float time) {
    float clock = fract(time*beat);
    float first = smoothstep(0.06,0.19,clock)*(1.0-smoothstep(0.18,0.43,clock));
    float echo = smoothstep(0.33,0.47,clock)*(1.0-smoothstep(0.45,0.87,clock));
    float stroke = (first+0.52*echo-0.36)*0.084;
    vec3 axis = cleft.xyz;
    float u = clamp(dot(axis,p)/cleft.w,-1.0,1.0);
    float stretch = 1.0+1.5*stroke*(1.0-u*u)/cleft.w;
    p += axis*stroke*u*(1.5-0.5*u*u);
    normal = normalize(normal+axis*dot(axis,normal)*(1.0/stretch-1.0));
    // At constant volume the transverse optical path shrinks as the
    // streak lengthens. The rigid banks keep their full thickness.
    return inversesqrt(stretch);
}

#define HEM_PULSE
#include "res://shaders/astra/hematite.gdshaderinc"
