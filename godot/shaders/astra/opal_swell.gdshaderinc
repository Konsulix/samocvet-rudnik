// A 4-second swell in the wave's own coordinates. No CPU animation or
// screen reads. The proof camera can hold a phase without changing TIME.
uniform float surf_phase = -1.0;
float surf_clock(float seconds) {
    return surf_phase>=0.0 ? fract(surf_phase) : fract(0.25*seconds);
}
vec3 lift_crest(vec3 p, float cycle) {
    float a=6.28318530718*cycle-1.31*p.x+0.74*p.z;
    float lip=smoothstep(-0.25,0.96,p.y);
    float leading=smoothstep(0.3,1.08,p.x)*smoothstep(-0.17,0.38,p.y);
    float throw_x=(0.109*lip+0.054*leading)*sin(a);
    float throw_y=(0.092*lip+0.033*leading)*cos(a-0.31)-0.055*leading*sin(a);
    return p+vec3(throw_x,throw_y,0.042*lip*sin(a-0.84));
}
