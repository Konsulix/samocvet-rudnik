// Dormant fluorite wave from round 5e. For a future rainbow film only.
// Requires the cell varying and hi() from optics. Parameters are the
// incline, phase, family (+1 warm / -1 cool) and spacing of the layers.
uniform vec4 iridescence; // layer incline, phase, colour family, spatial frequency
// Colour centres in the older growth. A broad return of colour sweeps
// through the whole cluster with incidence. Narrower returns follow the
// refracted, nested {100} or {111} surfaces within each individual block.
vec4 schiller(vec3 pos, vec3 eye, vec3 sample_pos, float growth,
              float incidence, float grain, float grade) {
    vec3 n = vec3(iridescence.x,1.0,0.24);
    float field = dot(pos-vec3(0.0,0.62,0.0),n);
    float order = max(hi(abs(sample_pos)),dot(abs(sample_pos),vec3(1.0))/cell.w);
    float layers = order-growth;
    float turn = dot(eye,vec3(0.61*sign(n.x),0.29,0.046));
    float phase_shift = turn+field*iridescence.w+iridescence.y;
    phase_shift += 0.26*layers+0.12*(grade-0.5)+0.13*(grain-0.5)+0.09*incidence;
    // Keep broad spectral windows between deep indigo absorption bands.
    vec3 pulse = 0.5+0.5*cos(6.283185*(phase_shift+vec3(0.0,0.64,0.32)));
    pulse *= pulse;
    vec3 a = vec3(0.015,0.60,0.459);
    vec3 b = vec3(0.046,0.116,0.697);
    vec3 c = vec3(0.44,0.034,0.50);
    if (iridescence.z>0.0) {
        a = vec3(0.91,0.495,0.081);
        b = vec3(0.584,0.055,0.293);
        c = vec3(0.118,0.062,0.585);
    }
    vec3 tint = a*pulse.x + b*pulse.y + c*pulse.z;
    float band = 0.5+0.5*cos(6.283185*(2.27*phase_shift+1.31*layers+0.17*grain));
    float pulse_edge = smoothstep(0.71,0.98,band);
    float sheen = pulse_edge*(0.17+0.87*grain);
    return vec4(tint,sheen);
}
