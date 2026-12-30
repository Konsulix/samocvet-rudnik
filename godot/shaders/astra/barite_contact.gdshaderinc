// The satellite crystals sit directly on the measured host surface.
uniform vec4 contact_points[4];

float guest_shadow(vec3 p) {
    if (contact_points[0].w<=0.0) return 1.0;
    float coverage = 1.0;
    for (int j=0;j<4;j++) {
        vec4 tap = contact_points[j];
        vec3 u = (p-tap.xyz)/max(0.0001,tap.w);
        coverage = min(coverage,smoothstep(0.11,1.03,dot(u,u)));
    }
    return 0.27+0.73*coverage;
}
