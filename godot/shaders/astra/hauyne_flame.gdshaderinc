// Only the primary Cold fire grain uses a volume. The 112 x 144 x 64 field
// stores local emission of the reaction sheet, inner flame and mantle, in
// that order. Samples never extend beyond the glass or through a rock face.
uniform sampler3D plume : filter_linear, repeat_disable;

vec3 burn(vec3 point, vec3 ray, float reach, vec3 absorb, float roll, float hand) {
    vec3 span = vec3(1.24,1.446,1.05);
    float phase = TIME*1.72+roll*2.7;
    vec3 flicker = sin(phase*vec3(0.81,1.39,1.87)+vec3(1.27,0.2,3.56));
    float lean = 0.079*sin(roll*1.8)+0.045*flicker.z;
    vec3 s = point;
    vec3 d = ray;
    s.x = s.x*hand-lean*s.y;
    d.x = d.x*hand-lean*d.y;
    s.y += 0.377;
    s.z -= 0.053;
    float rise = 0.98+sin(roll)*0.073+0.026*flicker.x;
    s.y *= rise;
    d.y *= rise;
    s = s/span+vec3(0.5,0.0762,0.5);
    d /= span;
    vec3 inv = (step(vec3(0),d)*2.0-1.0)/max(abs(d),vec3(0.00001));
    vec3 first = -s*inv;
    vec3 last = first+inv;
    vec3 lo = min(first,last);
    vec3 hi = max(first,last);
    float a = max(0.0,max(lo.x,max(lo.y,lo.z)));
    float b = min(reach,min(hi.x,min(hi.y,hi.z)));
    if (b<=a) return vec3(0.0);
    float step_t = (b-a)/20.0;
    vec3 through = exp(-absorb*(0.78*(a+step_t*0.5)));
    vec3 through_step = exp(-absorb*(0.78*step_t));
    vec3 p = s+d*(a+0.5*step_t);
    // Advect a small curl through the volume. Advance the phase by one
    // rotation per sample, so no trig is needed inside the loop.
    float angle = 1.52*phase-9.0*p.y;
    float step_angle = 9.0*d.y*step_t;
    vec2 pulse = vec2(cos(angle),sin(angle));
    vec2 rot = vec2(cos(step_angle),sin(step_angle));
    mat2 shift = mat2(vec2(rot.x,-rot.y),vec2(rot.y,rot.x));
    vec3 color = vec3(0.0);
    for (int j=0; j<20; ++j) {
        float h = p.y;
        vec3 uvw = p;
        uvw.x += h*(0.024*flicker.x+0.052*flicker.y*(h-0.42));
        uvw.z += h*(0.046*flicker.y+0.088*flicker.x*(h-0.63));
        uvw.xz += pulse*(0.025*h);
        pulse = shift*pulse;
        vec3 gas = textureLod(plume,uvw,0.0).rgb;
        vec3 heat = vec3(0.056,3.8,14.0)*gas.x+vec3(32.0,12.0,6.1)*gas.y;
        heat += vec3(0.023,0.093,0.72)*gas.z;
        color += through*heat;
        through *= through_step;
        p += d*step_t;
    }
    return color*step_t*(0.96+0.058*flicker.x+0.037*flicker.z);
}
